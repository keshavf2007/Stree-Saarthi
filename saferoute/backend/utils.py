"""
Geospatial utility functions for SafeRoute
"""

import math


def haversine_distance(start: tuple, end: tuple) -> float:
    """
    Calculate the great-circle distance between two points on Earth.
    
    Args:
        start: (latitude, longitude) tuple
        end: (latitude, longitude) tuple
    
    Returns:
        Distance in kilometers
    """
    lat1, lng1 = start
    lat2, lng2 = end
    
    R = 6371  # Earth's radius in km
    lat1_rad = math.radians(lat1)
    lat2_rad = math.radians(lat2)
    delta_lat = math.radians(lat2 - lat1)
    delta_lng = math.radians(lng2 - lng1)
    
    a = math.sin(delta_lat/2)**2 + math.cos(lat1_rad) * math.cos(lat2_rad) * math.sin(delta_lng/2)**2
    c = 2 * math.asin(math.sqrt(a))
    return R * c


def path_total_distance(waypoints: list) -> float:
    """
    Calculate total distance along a path of waypoints.
    
    Args:
        waypoints: List of (latitude, longitude) tuples
    
    Returns:
        Total distance in kilometers
    """
    if len(waypoints) < 2:
        return 0.0
    
    total = 0.0
    for i in range(len(waypoints) - 1):
        total += haversine_distance(waypoints[i], waypoints[i + 1])
    
    return total
