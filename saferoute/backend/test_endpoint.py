import requests
import json

# Test the emergency contact endpoint
url = "http://localhost:8000/api/emergency-contacts"
payload = {
    "user_id": "test_user",
    "name": "Test Contact",
    "phone": "+1-555-0123",
    "relation": "Friend"
}

try:
    print(f"Testing endpoint: {url}")
    print(f"Payload: {json.dumps(payload)}")
    response = requests.post(url, json=payload, timeout=5)
    print(f"Status: {response.status_code}")
    print(f"Response: {response.text}")
except Exception as e:
    print(f"Error: {e}")

# Also try to list the contacts we just added
try:
    print("\nListing emergency contacts...")
    url_get = "http://localhost:8000/api/emergency-contacts?user_id=test_user"
    response = requests.get(url_get, timeout=5)
    print(f"Status: {response.status_code}")
    print(f"Response: {response.text}")
except Exception as e:
    print(f"Error: {e}")
