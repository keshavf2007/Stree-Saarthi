#!/usr/bin/env python
"""Quick integration test for ML models"""

from risk_service import risk_service
import pandas as pd
import numpy as np

# Create sample crime data
np.random.seed(42)
data = []
for _ in range(500):
    data.append({
        'lat': np.random.uniform(40.60, 40.85),
        'lng': np.random.uniform(-74.15, -73.70),
        'hour': np.random.randint(0, 24),
        'day_of_week': np.random.randint(0, 7),
        'month': np.random.randint(1, 13),
        'severity': np.random.uniform(2, 10),
        'crime_type': np.random.choice(['Robbery', 'Assault', 'Burglary', 'Auto Theft', 'Drug Offense', 'Theft', 'Harassment', 'Vandalism']),
        'recency_days': np.random.randint(1, 180),
    })

df = pd.DataFrame(data)
print('[Integration Test] Initializing ML models with sample data...')
risk_service.initialize_with_data(df)

if risk_service.is_trained:
    print('[Integration Test] ✓ Models trained successfully')
    
    # Test risk prediction
    risk = risk_service.predict_risk_score(40.7128, -74.0060, hour=14, day_of_week=2)
    print(f'[Integration Test] ✓ Risk prediction works: {risk["risk_level"]} ({risk["risk_score"]})')
    
    # Test route optimization  
    routes = risk_service.find_safe_routes(40.7128, -74.0060, 40.7580, -73.9855, hour=14, day_of_week=2)
    print(f'[Integration Test] ✓ Route optimization works: {len(routes["routes"])} routes generated')
    
    print('\n[Integration Test] ✅ ALL ML MODELS SUCCESSFULLY INTEGRATED AND WORKING')
else:
    print('[Integration Test] ✗ Model training failed')
