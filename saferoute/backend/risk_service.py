"""
Risk Service - ML Model Integration Layer
Bridges CrimePredictor, RiskAnalyzer, and RouteOptimizer with FastAPI backend
"""

import numpy as np
import pandas as pd
from datetime import datetime
import logging

# Import ML models
try:
    from crime_predictor import CrimePredictor
    from risk_analyzer import RiskAnalyzer
    from route_optimizer import RouteOptimizer
    HAS_ML_MODELS = True
except Exception as e:
    logging.warning(f"ML models not fully loaded: {e}")
    HAS_ML_MODELS = False

logger = logging.getLogger(__name__)


class RiskService:
    """Manages ML-based risk prediction and route optimization."""
    
    def __init__(self):
        self.predictor = None
        self.analyzer = None
        self.optimizer = None
        self.is_trained = False
        
    def initialize_with_data(self, crime_df: pd.DataFrame):
        """
        Initialize ML models with training data.
        
        Args:
            crime_df: DataFrame with columns:
                - lat, lng (coordinates)
                - hour (0-23)
                - day_of_week (0-6, Monday=0)
                - month (1-12)
                - severity (0-10)
                - crime_type (str)
                - recency_days (optional)
        """
        if not HAS_ML_MODELS:
            logger.warning("ML models not available - falling back to distance-based scoring")
            return False
            
        try:
            # Initialize and train predictor
            self.predictor = CrimePredictor()
            self.predictor.train(crime_df)
            
            # Initialize analyzer
            self.analyzer = RiskAnalyzer(self.predictor, crime_df)
            
            # Initialize optimizer
            self.optimizer = RouteOptimizer(self.predictor)
            
            self.is_trained = True
            logger.info("✓ Risk Service initialized with ML models")
            return True
        except Exception as e:
            logger.error(f"Error initializing risk service: {e}")
            return False
    
    def predict_risk_score(
        self,
        latitude: float,
        longitude: float,
        hour: int = None,
        day_of_week: int = None,
        month: int = None,
    ) -> dict:
        """
        Predict risk score for a location at a given time.
        
        Returns:
            {
                "risk_score": 0-100,
                "risk_level": "SAFE" | "CAUTION" | "HIGH RISK" | "DANGER",
                "color": "#hex",
                "description": str,
                "recommendations": [str],
                "nearby_crimes": {
                    "count": int,
                    "breakdown": {"crime_type": count}
                }
            }
        """
        if not self.is_trained or not self.predictor:
            # Fallback: return neutral score
            return self._fallback_risk_score(latitude, longitude)
        
        try:
            now = datetime.now()
            if hour is None:
                hour = now.hour
            if day_of_week is None:
                day_of_week = now.weekday()
            if month is None:
                month = now.month
            
            # Get ML prediction (0-100)
            risk_score = self.predictor.predict_risk(
                latitude, longitude, hour, day_of_week, month
            )
            
            # Get risk level classification
            risk_level = self.analyzer.get_risk_level(risk_score)
            
            # Get context-aware recommendations
            recommendations = self.analyzer.get_recommendations(
                latitude, longitude, risk_score
            )
            
            # Get nearby crimes
            nearby_crimes = self.predictor.get_nearby_crimes(
                latitude, longitude, radius_km=0.5
            )
            
            return {
                "risk_score": risk_score,
                "risk_level": risk_level["label"],
                "color": risk_level["color"],
                "description": risk_level["description"],
                "recommendations": recommendations,
                "nearby_crimes": nearby_crimes,
                "timestamp": datetime.now().isoformat(),
            }
        except Exception as e:
            logger.error(f"Error in risk prediction: {e}")
            return self._fallback_risk_score(latitude, longitude)
    
    def find_safe_routes(
        self,
        start_lat: float,
        start_lng: float,
        end_lat: float,
        end_lng: float,
        hour: int = None,
        day_of_week: int = None,
        month: int = None,
    ) -> dict:
        """
        Find 3 safest routes between start and end points.
        
        Returns:
            {
                "routes": [
                    {
                        "route_id": str,
                        "label": str,
                        "recommended_label": "🟢 Safest Route" | "🟡 Balanced" | "🔵 Fastest",
                        "is_recommended": bool,
                        "waypoints": [[lat, lng], ...],
                        "avg_risk": 0-100,
                        "max_risk": 0-100,
                        "distance_km": float,
                        "walk_minutes": float,
                    },
                    ...
                ],
                "safest_route": {...},
                "start": {"lat": float, "lng": float},
                "end": {"lat": float, "lng": float},
                "summary": {...}
            }
        """
        if not self.is_trained or not self.optimizer:
            # Fallback: return direct route
            return self._fallback_route(start_lat, start_lng, end_lat, end_lng)
        
        try:
            now = datetime.now()
            if hour is None:
                hour = now.hour
            if day_of_week is None:
                day_of_week = now.weekday()
            if month is None:
                month = now.month
            
            result = self.optimizer.find_safe_route(
                (start_lat, start_lng),
                (end_lat, end_lng),
                hour, day_of_week, month
            )
            
            return result
        except Exception as e:
            logger.error(f"Error in route optimization: {e}")
            return self._fallback_route(start_lat, start_lng, end_lat, end_lng)
    
    def get_heatmap_data(
        self,
        hour: int = None,
        day_of_week: int = None,
        crime_type: str = "all",
    ) -> list:
        """
        Get heatmap data for Leaflet.heat visualization.
        
        Returns:
            [[lat, lng, intensity], ...]
        """
        if not self.is_trained or not self.analyzer:
            return []
        
        try:
            now = datetime.now()
            if hour is None:
                hour = now.hour
            if day_of_week is None:
                day_of_week = now.weekday()
            
            return self.analyzer.get_heatmap_data(hour, day_of_week, crime_type)
        except Exception as e:
            logger.error(f"Error getting heatmap data: {e}")
            return []
    
    def _fallback_risk_score(self, latitude: float, longitude: float) -> dict:
        """Fallback when ML models are not available."""
        return {
            "risk_score": 50.0,
            "risk_level": "CAUTION",
            "color": "#f59e0b",
            "description": "Risk data unavailable - using default assessment.",
            "recommendations": [
                "Stay aware of your surroundings.",
                "Keep valuables out of sight.",
                "Travel during busy hours when possible.",
            ],
            "nearby_crimes": {"count": 0, "breakdown": {}},
            "timestamp": datetime.now().isoformat(),
        }
    
    def _fallback_route(
        self,
        start_lat: float,
        start_lng: float,
        end_lat: float,
        end_lng: float,
    ) -> dict:
        """Fallback when route optimization is not available."""
        from math import radians, cos, sin, asin, sqrt
        
        def haversine(lon1, lat1, lon2, lat2):
            lon1, lat1, lon2, lat2 = map(radians, [lon1, lat1, lon2, lat2])
            dlon = lon2 - lon1
            dlat = lat2 - lat1
            a = sin(dlat/2)**2 + cos(lat1) * cos(lat2) * sin(dlon/2)**2
            c = 2 * asin(sqrt(a))
            r = 6371
            return c * r
        
        distance = haversine(start_lng, start_lat, end_lng, end_lat)
        walk_minutes = round((distance / 5.0) * 60, 1)
        
        return {
            "routes": [
                {
                    "route_id": "direct",
                    "label": "Direct",
                    "recommended_label": "🟢 Direct Route",
                    "is_recommended": True,
                    "waypoints": [[start_lat, start_lng], [end_lat, end_lng]],
                    "avg_risk": 50.0,
                    "max_risk": 50.0,
                    "distance_km": round(distance, 2),
                    "walk_minutes": walk_minutes,
                }
            ],
            "safest_route": {
                "route_id": "direct",
                "label": "Direct",
                "recommended_label": "🟢 Direct Route",
                "is_recommended": True,
                "waypoints": [[start_lat, start_lng], [end_lat, end_lng]],
                "avg_risk": 50.0,
                "max_risk": 50.0,
                "distance_km": round(distance, 2),
                "walk_minutes": walk_minutes,
            },
            "start": {"lat": start_lat, "lng": start_lng},
            "end": {"lat": end_lat, "lng": end_lng},
            "summary": {
                "best_avg_risk": 50.0,
                "direct_distance": round(distance, 2),
            },
        }


# Global instance
risk_service = RiskService()
