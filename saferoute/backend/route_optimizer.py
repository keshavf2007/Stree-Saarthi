"""
Route Optimizer
Finds the safest pedestrian route between two points using a multi-path
scoring approach.  Generates several candidate paths (direct + lateral
deviations), scores each by average risk along the route, and returns
the top-3 sorted by safety / distance trade-off.
"""

from __future__ import annotations

import numpy as np
from utils import haversine_distance, path_total_distance


class RouteOptimizer:
    """
    Multi-path route safety optimiser.

    Generates N candidate routes between start and end by varying the
    midpoint laterally, then ranks them by a composite score that
    balances safety (risk) and walking distance.
    """

    def __init__(self, predictor, n_waypoints: int = 12):
        self.predictor = predictor
        self.n_waypoints = n_waypoints

    # ------------------------------------------------------------------
    # Public API
    # ------------------------------------------------------------------

    def find_safe_route(
        self,
        start: tuple,
        end: tuple,
        hour: int,
        day: int,
        month: int = 3,
    ) -> dict:
        """
        Find safe routes from start to end.

        Returns dict with:
            routes      – list of route objects (safest first)
            safest_route – the best route
            start / end  – endpoint coords
        """
        candidates = self._generate_candidates(start, end)

        scored = []
        for meta in candidates:
            wps = meta["waypoints"]
            risks = [
                self.predictor.predict_risk(
                    wp[0], wp[1], hour, day, month
                )
                for wp in wps
            ]
            avg_risk = float(np.mean(risks))
            max_risk = float(np.max(risks))
            dist     = path_total_distance(wps)
            walk_min = round(dist / 5.0 * 60, 1)  # walking 5 km/h

            # Composite: prioritise safety but penalise excessive detour
            # dist_penalty applies only if >50 % longer than direct route
            direct_dist = haversine_distance(start, end)
            detour_ratio = dist / max(direct_dist, 0.001)
            dist_penalty = max(0.0, (detour_ratio - 1.5) * 15)

            composite = avg_risk + dist_penalty

            scored.append({
                "route_id":       meta["route_id"],
                "label":          meta["label"],
                "waypoints":      [[wp[0], wp[1]] for wp in wps],
                "risk_profile":   [
                    {"lat": wp[0], "lng": wp[1], "risk": round(r, 1)}
                    for wp, r in zip(wps, risks)
                ],
                "avg_risk":       round(avg_risk, 1),
                "max_risk":       round(max_risk, 1),
                "distance_km":    round(dist, 2),
                "walk_minutes":   walk_min,
                "composite":      round(composite, 2),
            })

        # Sort: safest composite first
        scored.sort(key=lambda x: x["composite"])

        # Annotate top-3
        labels = ["🟢 Safest Route", "🟡 Balanced Route", "🔵 Fastest Route"]
        for i, route in enumerate(scored[:3]):
            route["recommended_label"] = labels[i]
            route["is_recommended"] = (i == 0)
            del route["composite"]   # Internal field; don't expose

        return {
            "routes":       scored[:3],
            "safest_route": scored[0],
            "start":        {"lat": start[0], "lng": start[1]},
            "end":          {"lat": end[0],   "lng": end[1]},
            "summary": {
                "best_avg_risk":   scored[0]["avg_risk"],
                "direct_distance": round(haversine_distance(start, end), 2),
            },
        }

    # ------------------------------------------------------------------
    # Path generation helpers
    # ------------------------------------------------------------------

    def _interpolate(self, a: tuple, b: tuple, n: int) -> list[tuple]:
        lats = np.linspace(a[0], b[0], n)
        lngs = np.linspace(a[1], b[1], n)
        return list(zip(lats.tolist(), lngs.tolist()))

    def _perpendicular_offset(self, start, end, frac: float = 0.5, scale: float = 0.0):
        """Shift midpoint perpendicular to the route direction."""
        mid_lat = start[0] + frac * (end[0] - start[0])
        mid_lng = start[1] + frac * (end[1] - start[1])

        dx = end[0] - start[0]
        dy = end[1] - start[1]
        length = np.sqrt(dx ** 2 + dy ** 2) or 1e-9

        # Perpendicular unit vector
        px = -dy / length
        py =  dx / length

        return (mid_lat + px * scale, mid_lng + py * scale)

    def _build_path(self, start, via, end) -> list[tuple]:
        first  = self._interpolate(start, via, self.n_waypoints // 2 + 1)
        second = self._interpolate(via, end, self.n_waypoints // 2 + 1)
        return first + second[1:]   # Remove duplicated midpoint

    def _generate_candidates(self, start, end) -> list[dict]:
        """Generate 6 candidate paths with varying lateral offsets."""
        direct_dist = haversine_distance(start, end)
        max_offset  = min(0.025, direct_dist * 0.018)  # cap detour

        candidates = []

        # 1. Direct (straight-line)
        wps = self._interpolate(start, end, self.n_waypoints)
        candidates.append({
            "route_id": "direct",
            "label":    "Direct",
            "waypoints": wps,
        })

        # 2–5. Lateral deviations at various fractions and sides
        configs = [
            (0.40,  max_offset,       "north-left-early"),
            (0.40, -max_offset,       "south-right-early"),
            (0.55,  max_offset * 0.7, "north-left-late"),
            (0.55, -max_offset * 0.7, "south-right-late"),
            (0.50,  max_offset * 1.4, "wide-north"),
        ]
        for frac, scale, rid in configs:
            via  = self._perpendicular_offset(start, end, frac=frac, scale=scale)
            wps  = self._build_path(start, via, end)
            candidates.append({"route_id": rid, "label": rid.replace("-", " ").title(), "waypoints": wps})

        return candidates
