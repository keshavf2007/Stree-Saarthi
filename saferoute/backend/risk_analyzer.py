"""
Risk Analyzer
Provides high-level analytics on top of the CrimePredictor:
  - Risk level classification and recommendations
  - Crime heatmap data for Leaflet.heat
  - Hotspot prediction for a given time window
  - Safe-zone discovery
  - Hourly risk analysis for a location
  - Aggregate crime statistics
"""

from __future__ import annotations

import numpy as np
import pandas as pd
from datetime import datetime
from utils import haversine_distance


RISK_LEVELS = [
    (30,  "SAFE",        "#10b981", "Low risk – generally safe to travel."),
    (55,  "CAUTION",     "#f59e0b", "Moderate risk – stay aware of surroundings."),
    (75,  "HIGH RISK",   "#ef4444", "High risk – avoid if possible, travel in groups."),
    (101, "DANGER",      "#7c3aed", "Danger zone – strongly advised to avoid this area."),
]

RECOMMENDATIONS = {
    "SAFE":      ["Area appears safe at this time.", "Enjoy your journey!", "Normal precautions apply."],
    "CAUTION":   ["Stay on well-lit main streets.", "Keep valuables out of sight.", "Be aware of your surroundings.", "Avoid isolated areas."],
    "HIGH RISK": ["Avoid this area if possible.", "Travel in groups or use a taxi/rideshare.", "Share your live location with someone you trust.", "Keep emergency contacts ready.", "Stay on busy streets only."],
    "DANGER":    ["STRONGLY advise avoiding this area.", "If you must travel, use a rideshare/taxi.", "Call 911 immediately if you feel threatened.", "Share your location with a trusted contact.", "Have your phone charged and accessible."],
}

SAFE_HOURS_LABEL = {
    range(6, 9):   "Early morning",
    range(9, 12):  "Morning",
    range(12, 15): "Afternoon",
    range(15, 18): "Late afternoon",
    range(18, 21): "Evening",
    range(21, 24): "Night",
    range(0, 6):   "Late night",
}


class RiskAnalyzer:
    def __init__(self, predictor, crime_df: pd.DataFrame):
        self.predictor = predictor
        self.df = crime_df.copy()
        self._precompute_stats()

    # ------------------------------------------------------------------
    # Pre-computation
    # ------------------------------------------------------------------

    def _precompute_stats(self):
        """Cache aggregate statistics for fast API responses."""
        self._total_crimes = len(self.df)
        self._type_counts = self.df["crime_type"].value_counts().to_dict()
        self._hourly_counts = self.df["hour"].value_counts().sort_index().to_dict()
        self._daily_counts = self.df["day_of_week"].value_counts().sort_index().to_dict()
        self._monthly_counts = self.df["month"].value_counts().sort_index().to_dict()

    # ------------------------------------------------------------------
    # Risk classification
    # ------------------------------------------------------------------

    def get_risk_level(self, score: float) -> dict:
        for threshold, label, colour, description in RISK_LEVELS:
            if score < threshold:
                return {"label": label, "color": colour, "description": description, "score": round(score, 1)}
        return {"label": "DANGER", "color": "#7c3aed", "description": "Extreme risk.", "score": round(score, 1)}

    def get_recommendations(self, lat: float, lng: float, score: float) -> list[str]:
        level_info = self.get_risk_level(score)
        base = RECOMMENDATIONS.get(level_info["label"], [])

        extras = []
        now_hour = datetime.now().hour
        if now_hour >= 22 or now_hour <= 5:
            extras.append("⚠️  Night-time travel – extra caution advised.")
        if score > 60:
            nearby = self.predictor.get_nearby_crimes(lat, lng, radius_km=0.5)
            if nearby["count"] > 10:
                top_type = max(nearby["breakdown"], key=nearby["breakdown"].get, default=None)
                if top_type:
                    extras.append(f"📊 Most common crime nearby: {top_type}")
        return base + extras

    # ------------------------------------------------------------------
    # Heatmap data
    # ------------------------------------------------------------------

    def get_heatmap_data(
        self,
        hour: int,
        day: int,
        crime_type: str = "all",
        grid_step: float = 0.006,
    ) -> list[list[float]]:
        """
        Return list of [lat, lng, intensity] for Leaflet.heat.
        Filters by crime_type if specified.
        """
        df = self.df
        if crime_type != "all":
            df = df[df["crime_type"] == crime_type]

        # Filter by hour window (±3 hours)
        hour_min = (hour - 3) % 24
        hour_max = (hour + 3) % 24
        if hour_min < hour_max:
            df = df[df["hour"].between(hour_min, hour_max)]
        else:
            df = df[(df["hour"] >= hour_min) | (df["hour"] <= hour_max)]

        if df.empty:
            return []

        # Aggregate by grid cell
        df = df.copy()
        df["grid_lat"] = (df["lat"] / grid_step).round() * grid_step
        df["grid_lng"] = (df["lng"] / grid_step).round() * grid_step

        grouped = (
            df.groupby(["grid_lat", "grid_lng"])
            .agg(count=("severity", "count"), avg_sev=("severity", "mean"))
            .reset_index()
        )

        if grouped.empty:
            return []

        max_count = grouped["count"].max() or 1
        result = []
        for _, row in grouped.iterrows():
            intensity = float(row["count"]) / max_count * float(row["avg_sev"]) / 10.0
            result.append([
                round(float(row["grid_lat"]), 5),
                round(float(row["grid_lng"]), 5),
                round(min(1.0, intensity), 4),
            ])
        return result

    # ------------------------------------------------------------------
    # Hotspot prediction
    # ------------------------------------------------------------------

    def predict_hotspots(self, hour: int, day: int, top_n: int = 12) -> list[dict]:
        """Predict top-N crime hotspots for a given time."""
        grid_step = 0.012
        lats = np.arange(40.62, 40.84, grid_step)
        lngs = np.arange(-74.13, -73.72, grid_step)

        hotspots = []
        for la in lats:
            for lo in lngs:
                risk = self.predictor.predict_risk(
                    float(la), float(lo), hour, day, datetime.now().month
                )
                if risk > 45:
                    hotspots.append({
                        "lat":  round(float(la), 4),
                        "lng":  round(float(lo), 4),
                        "risk": round(risk, 1),
                    })

        hotspots.sort(key=lambda x: -x["risk"])
        return hotspots[:top_n]

    # ------------------------------------------------------------------
    # Safe zones
    # ------------------------------------------------------------------

    def find_safe_zones_near(self, lat: float, lng: float, radius_km: float = 3.0) -> list[dict]:
        """Find low-risk areas within radius_km of a location."""
        grid_step = 0.008
        hour = datetime.now().hour
        day  = datetime.now().weekday()
        month = datetime.now().month

        dlat = radius_km / 111.0
        dlng = radius_km / (111.0 * np.cos(np.radians(lat)))

        lats = np.arange(lat - dlat, lat + dlat, grid_step)
        lngs = np.arange(lng - dlng, lng + dlng, grid_step)

        safe = []
        for la in lats:
            for lo in lngs:
                dist = haversine_distance((lat, lng), (la, lo))
                if dist > radius_km:
                    continue
                risk = self.predictor.predict_risk(float(la), float(lo), hour, day, month)
                if risk < 30:
                    safe.append({
                        "lat":      round(float(la), 4),
                        "lng":      round(float(lo), 4),
                        "risk":     round(risk, 1),
                        "distance": round(dist, 2),
                    })

        safe.sort(key=lambda x: x["risk"])
        return safe[:8]

    def get_all_safe_zones(self) -> list[dict]:
        """Return pre-defined safe areas across the city."""
        known_safe = [
            {"name": "Upper East Side",    "lat": 40.7736, "lng": -73.9566},
            {"name": "Battery Park City",  "lat": 40.7037, "lng": -74.0170},
            {"name": "Forest Hills",       "lat": 40.7182, "lng": -73.8448},
            {"name": "Riverdale Bronx",    "lat": 40.8905, "lng": -73.9126},
            {"name": "Howard Beach",       "lat": 40.6548, "lng": -73.8383},
            {"name": "Tottenville",        "lat": 40.5106, "lng": -74.2460},
        ]
        hour  = datetime.now().hour
        day   = datetime.now().weekday()
        month = datetime.now().month
        result = []
        for zone in known_safe:
            risk = self.predictor.predict_risk(
                zone["lat"], zone["lng"], hour, day, month
            )
            result.append({**zone, "risk": round(risk, 1)})
        return result

    # ------------------------------------------------------------------
    # Time analysis
    # ------------------------------------------------------------------

    def get_safer_hours(self, lat: float, lng: float) -> list[dict]:
        """Return hourly risk profile for a location."""
        day   = datetime.now().weekday()
        month = datetime.now().month
        profile = []
        for h in range(24):
            risk = self.predictor.predict_risk(lat, lng, h, day, month)
            profile.append({"hour": h, "risk": round(risk, 1)})
        return profile

    def get_time_analysis(self, lat: float, lng: float) -> dict:
        """Full time-based analysis for a location."""
        hourly   = self.get_safer_hours(lat, lng)
        risks    = [x["risk"] for x in hourly]
        min_risk = min(risks)
        safest_h = risks.index(min_risk)

        return {
            "hourly_risk":   hourly,
            "safest_hour":   safest_h,
            "riskiest_hour": risks.index(max(risks)),
            "avg_daily_risk": round(float(np.mean(risks)), 1),
            "current_risk":  risks[datetime.now().hour],
        }

    # ------------------------------------------------------------------
    # Statistics
    # ------------------------------------------------------------------

    def get_crime_statistics(self) -> dict:
        """Return aggregate crime statistics for the dashboard."""
        day_names = ["Mon", "Tue", "Wed", "Thu", "Fri", "Sat", "Sun"]
        daily = {day_names[k]: int(v) for k, v in self._daily_counts.items()}

        month_names = ["Jan", "Feb", "Mar", "Apr", "May", "Jun",
                       "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"]
        monthly = {month_names[k - 1]: int(v) for k, v in self._monthly_counts.items()}

        hourly = {str(k): int(v) for k, v in self._hourly_counts.items()}

        return {
            "total_incidents":      self._total_crimes,
            "crime_type_breakdown": {k: int(v) for k, v in self._type_counts.items()},
            "hourly_distribution":  hourly,
            "daily_distribution":   daily,
            "monthly_distribution": monthly,
            "night_crime_pct":      round(
                len(self.df[(self.df["hour"] >= 20) | (self.df["hour"] <= 5)])
                / max(self._total_crimes, 1) * 100, 1
            ),
            "weekend_crime_pct":    round(
                len(self.df[self.df["is_weekend"] == 1])
                / max(self._total_crimes, 1) * 100, 1
            ),
        }
