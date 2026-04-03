"""
Crime Predictor – AI/ML Core
Uses a Gradient Boosting Regressor for severity prediction combined with
Kernel Density Estimation (KDE) for spatial crime density modelling.

Final risk score (0-100) blends:
  1. ML model prediction  – captures temporal patterns
  2. Spatial KDE density  – captures crime clustering
  3. Recency weighting    – recent crimes carry more weight
"""

from __future__ import annotations

import numpy as np
import pandas as pd
from datetime import datetime
from sklearn.ensemble import GradientBoostingRegressor
from sklearn.neighbors import KernelDensity
from sklearn.preprocessing import StandardScaler
from sklearn.model_selection import train_test_split
import warnings

warnings.filterwarnings("ignore")


class CrimePredictor:
    """
    Hybrid predictive model combining supervised ML and spatial KDE.

    Usage:
        predictor = CrimePredictor()
        predictor.train(crime_df)
        score = predictor.predict_risk(lat, lng, hour, day_of_week, month)
    """

    CRIME_TYPE_WEIGHTS = {
        "Robbery":       1.30,
        "Assault":       1.25,
        "Burglary":      1.15,
        "Auto Theft":    1.05,
        "Drug Offense":  1.00,
        "Theft":         0.90,
        "Harassment":    0.80,
        "Vandalism":     0.70,
    }

    def __init__(self):
        self.gb_model: GradientBoostingRegressor | None = None
        self.scaler = StandardScaler()
        self.kde_overall: KernelDensity | None = None
        self.kde_by_type: dict[str, KernelDensity] = {}

        # Density normalisation constants (set during training)
        self._kde_max: float = 1.0
        self._gb_max: float = 10.0
        self.is_trained: bool = False

        # Store a lightweight snapshot for fast nearby-crime queries
        self._crime_coords: np.ndarray | None = None
        self._crime_severities: np.ndarray | None = None
        self._crime_types_arr: np.ndarray | None = None

    # ------------------------------------------------------------------
    # Feature engineering
    # ------------------------------------------------------------------

    @staticmethod
    def _cyclical(value: float, period: float) -> tuple[float, float]:
        """Encode a cyclic value as (sin, cos) pair."""
        angle = 2 * np.pi * value / period
        return np.sin(angle), np.cos(angle)

    def _build_features(
        self,
        lat: float,
        lng: float,
        hour: int,
        day_of_week: int,
        month: int,
    ) -> list[float]:
        """Return 14-dimensional feature vector."""
        h_sin, h_cos = self._cyclical(hour, 24)
        d_sin, d_cos = self._cyclical(day_of_week, 7)
        m_sin, m_cos = self._cyclical(month, 12)

        is_night   = 1 if (hour >= 20 or hour <= 5) else 0
        is_weekend = 1 if day_of_week >= 5 else 0
        is_rush    = 1 if (7 <= hour <= 9 or 17 <= hour <= 19) else 0
        is_late    = 1 if (hour >= 22 or hour <= 3) else 0

        return [
            lat, lng,
            hour, day_of_week, month,
            h_sin, h_cos,
            d_sin, d_cos,
            m_sin, m_cos,
            is_night, is_weekend, is_rush, is_late,
        ]

    # ------------------------------------------------------------------
    # Training
    # ------------------------------------------------------------------

    def train(self, df: pd.DataFrame) -> None:
        """Train all model components on crime DataFrame."""
        print("[Predictor] Training ML model…")

        # --- Supervised model -------------------------------------------
        # Weight recent crimes more heavily
        max_recency = df["recency_days"].max() if "recency_days" in df.columns else 365
        recency_weight = 1 + np.exp(-df.get("recency_days", 180) / 90)

        # Build crime-type weight column
        type_weight = df["crime_type"].map(self.CRIME_TYPE_WEIGHTS).fillna(1.0)
        sample_weights = (recency_weight * type_weight).values

        # Feature matrix
        rows = []
        for _, r in df.iterrows():
            rows.append(self._build_features(
                r["lat"], r["lng"], int(r["hour"]),
                int(r["day_of_week"]), int(r["month"])
            ))
        X = np.array(rows, dtype=float)
        y = df["severity"].values.astype(float)

        X_tr, X_val, y_tr, y_val, w_tr, _ = train_test_split(
            X, y, sample_weights, test_size=0.15, random_state=42
        )

        X_tr_s = self.scaler.fit_transform(X_tr)
        X_val_s = self.scaler.transform(X_val)

        self.gb_model = GradientBoostingRegressor(
            n_estimators=150,
            max_depth=6,
            learning_rate=0.08,
            subsample=0.8,
            random_state=42,
        )
        self.gb_model.fit(X_tr_s, y_tr, sample_weight=w_tr)

        # Calibrate max for normalisation
        all_preds = self.gb_model.predict(self.scaler.transform(X))
        self._gb_max = float(np.percentile(all_preds, 95)) or 10.0

        val_score = self.gb_model.score(X_val_s, y_val)
        print(f"[Predictor] GB model R² = {val_score:.4f}")

        # --- Spatial KDE ------------------------------------------------
        print("[Predictor] Fitting spatial KDE…")
        coords = df[["lat", "lng"]].values
        self.kde_overall = KernelDensity(kernel="gaussian", bandwidth=0.018)
        self.kde_overall.fit(coords)

        for ct in df["crime_type"].unique():
            sub = df[df["crime_type"] == ct][["lat", "lng"]].values
            if len(sub) >= 5:
                kde = KernelDensity(kernel="gaussian", bandwidth=0.018)
                kde.fit(sub)
                self.kde_by_type[ct] = kde

        # Calibrate KDE max (sample grid to find 95th percentile density)
        sample_lats = np.random.uniform(40.60, 40.85, 500)
        sample_lngs = np.random.uniform(-74.15, -73.70, 500)
        sample_pts = np.column_stack([sample_lats, sample_lngs])
        log_dens = self.kde_overall.score_samples(sample_pts)
        densities = np.exp(log_dens)
        self._kde_max = float(np.percentile(densities, 97)) or 1e-4

        # Store crime coords for fast neighbour queries
        self._crime_coords = coords
        self._crime_severities = df["severity"].values.astype(float)
        self._crime_types_arr = df["crime_type"].values

        self.is_trained = True
        print("[Predictor] Training complete ✓")

    # ------------------------------------------------------------------
    # Prediction
    # ------------------------------------------------------------------

    def predict_risk(
        self,
        lat: float,
        lng: float,
        hour: int | None = None,
        day_of_week: int | None = None,
        month: int | None = None,
    ) -> float:
        """
        Predict risk score in [0, 100] for a given location and time.

        Args:
            lat, lng     : Geographic coordinates
            hour         : 0-23 (defaults to current hour)
            day_of_week  : 0=Monday … 6=Sunday (defaults to today)
            month        : 1-12 (defaults to current month)

        Returns:
            float in [0, 100]
        """
        now = datetime.now()
        if hour        is None: hour        = now.hour
        if day_of_week is None: day_of_week = now.weekday()
        if month       is None: month       = now.month

        # --- ML component ---
        feat = self._build_features(lat, lng, hour, day_of_week, month)
        X_s = self.scaler.transform([feat])
        ml_raw = float(self.gb_model.predict(X_s)[0])
        ml_score = min(1.0, max(0.0, ml_raw / self._gb_max))  # [0, 1]

        # --- Spatial KDE component ---
        log_dens = self.kde_overall.score_samples([[lat, lng]])
        density = float(np.exp(log_dens[0]))
        kde_score = min(1.0, density / self._kde_max)          # [0, 1]

        # --- Temporal boosts ---
        time_boost = 1.0
        if hour >= 22 or hour <= 4:    time_boost *= 1.35
        elif hour >= 18:               time_boost *= 1.15
        if day_of_week >= 5:           time_boost *= 1.12

        # --- Blend: 55% ML + 45% KDE, then apply time boost ---
        blended = (0.55 * ml_score + 0.45 * kde_score) * time_boost

        risk = min(100.0, max(0.0, blended * 100))
        return round(risk, 2)

    def get_nearby_crimes(
        self,
        lat: float,
        lng: float,
        radius_km: float = 0.5,
    ) -> dict:
        """Return crime summary within radius_km of (lat, lng)."""
        if self._crime_coords is None:
            return {"count": 0, "breakdown": {}}

        # Approx degree ≈ 111 km
        lat_delta = radius_km / 111.0
        lng_delta = radius_km / (111.0 * np.cos(np.radians(lat)))

        mask = (
            (np.abs(self._crime_coords[:, 0] - lat) <= lat_delta) &
            (np.abs(self._crime_coords[:, 1] - lng) <= lng_delta)
        )
        nearby_types = self._crime_types_arr[mask]
        breakdown = {}
        for t in nearby_types:
            breakdown[t] = breakdown.get(t, 0) + 1

        return {
            "count":     int(mask.sum()),
            "breakdown": breakdown,
        }

    def get_risk_for_grid(
        self,
        lats: np.ndarray,
        lngs: np.ndarray,
        hour: int,
        day_of_week: int,
        month: int,
    ) -> np.ndarray:
        """Batch risk prediction for a grid of (lat, lng) pairs."""
        risks = []
        for la, lo in zip(lats, lngs):
            risks.append(self.predict_risk(la, lo, hour, day_of_week, month))
        return np.array(risks)
