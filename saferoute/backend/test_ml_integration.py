"""
Test script to verify ML risk_analyzer integration
"""

import urllib.request
import json
import time

def test_health():
    """Test health endpoint"""
    print("\n" + "="*60)
    print("TEST 1: Health Check (Verify ML Models Trained)")
    print("="*60)
    try:
        time.sleep(2)
        response = urllib.request.urlopen('http://localhost:8000/api/health')
        data = json.loads(response.read().decode())
        
        print("\n✅ Health Endpoint Response:")
        print(json.dumps(data, indent=2))
        
        if data.get('ml_models', {}).get('trained'):
            print("\n✅ ML MODELS TRAINED AND ACTIVE")
            print(f"   - Models: {', '.join(data['ml_models']['models'])}")
        else:
            print("\n❌ ML Models not trained")
        
        return data.get('ml_models', {}).get('trained')
    except Exception as e:
        print(f"❌ Error: {e}")
        return False

def test_risk_assessment():
    """Test risk assessment endpoint"""
    print("\n" + "="*60)
    print("TEST 2: Risk Assessment (ML Prediction)")
    print("="*60)
    try:
        url = "http://localhost:8000/api/risk-assessment?latitude=40.7128&longitude=-74.0060&hour=20&day_of_week=5"
        response = urllib.request.urlopen(url)
        data = json.loads(response.read().decode())
        
        print("\n✅ Risk Assessment Response:")
        print(f"   Risk Score: {data['risk_score']}/100")
        print(f"   Risk Level: {data['risk_level']}")
        print(f"   Color: {data['color']}")
        print(f"   Description: {data['description']}")
        print(f"   Recommendations: {len(data['recommendations'])} items")
        print(f"   Nearby Crimes: {data['nearby_crimes']['count']}")
        
        print("\n✅ RISK ASSESSMENT WORKING")
        return True
    except Exception as e:
        print(f"❌ Error: {e}")
        return False

def test_optimized_routes():
    """Test optimized routes endpoint"""
    print("\n" + "="*60)
    print("TEST 3: Optimized Routes (ML Route Selection)")
    print("="*60)
    try:
        url = "http://localhost:8000/api/safe-routes-optimized?start_lat=40.7128&start_lng=-74.0060&end_lat=40.7580&end_lng=-73.9855&hour=20&day_of_week=5"
        response = urllib.request.urlopen(url)
        data = json.loads(response.read().decode())
        
        print("\n✅ Optimized Routes Response:")
        print(f"   Number of Routes: {len(data['routes'])}")
        for i, route in enumerate(data['routes'][:3], 1):
            print(f"\n   Route {i}: {route['recommended_label']}")
            print(f"      - Avg Risk: {route['avg_risk']}/100")
            print(f"      - Max Risk: {route['max_risk']}/100")
            print(f"      - Distance: {route['distance_km']} km")
            print(f"      - Walk Time: {route['walk_minutes']} min")
            print(f"      - Waypoints: {len(route['waypoints'])}")
        
        print("\n✅ OPTIMIZED ROUTES WORKING")
        return True
    except Exception as e:
        print(f"❌ Error: {e}")
        return False

if __name__ == "__main__":
    print("\n" + "="*60)
    print("SAFEROUTE ML INTEGRATION VERIFICATION")
    print("="*60)
    
    results = {
        "Health Check": test_health(),
        "Risk Assessment": test_risk_assessment(),
        "Optimized Routes": test_optimized_routes(),
    }
    
    print("\n" + "="*60)
    print("VERIFICATION SUMMARY")
    print("="*60)
    for test_name, passed in results.items():
        status = "✅ PASS" if passed else "❌ FAIL"
        print(f"{status}: {test_name}")
    
    all_passed = all(results.values())
    print("\n" + ("="*60))
    if all_passed:
        print("✅ ALL TESTS PASSED - ML INTEGRATION VERIFIED")
    else:
        print("❌ SOME TESTS FAILED - CHECK ERRORS ABOVE")
    print("="*60 + "\n")
