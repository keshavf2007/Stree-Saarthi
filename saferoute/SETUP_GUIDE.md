# SafeRoute Setup & Development Guide

## 📋 Quick Start

### Step 1: Install Dependencies
```bash
cd c:\Users\HP\OneDrive\Desktop\hackathon\saferoute
flutter pub get
```

### Step 2: Get Google Maps API Key

1. Go to [Google Cloud Console](https://console.cloud.google.com/)
2. Create a new project called "SafeRoute"
3. Enable these APIs:
   - Maps SDK for Android
   - Maps SDK for iOS
   - Maps JavaScript API

4. Create an API key (Application restrictions: Android and iOS)
5. Keep this key secure

### Step 3: Configure Android

**File: `android/app/src/main/AndroidManifest.xml`**

Add this meta-data tag inside the `<application>` tag:
```xml
<meta-data
    android:name="com.google.android.geo.API_KEY"
    android:value="YOUR_GOOGLE_MAPS_API_KEY_HERE"/>
```

### Step 4: Configure iOS

**File: `ios/Runner/GeneratedPluginRegistrant.m`** - Already configured by Flutter

**File: `ios/Runner/AppDelegate.swift`**

```swift
import GoogleMaps

@UIApplicationMain
@objc class AppDelegate: FlutterAppDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    GMSServices.provideAPIKey("YOUR_GOOGLE_MAPS_API_KEY_HERE")
    GeneratedPluginRegistrant.register(with: self)
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }
}
```

### Step 5: Configure Location Permissions

**Android (`android/app/src/main/AndroidManifest.xml`)**
Already configured with necessary permissions.

**iOS (`ios/Runner/Info.plist`)**
Already configured with necessary permission descriptions.

### Step 6: Run the App

```bash
# For Android emulator
flutter run -d android-emulator

# For iOS simulator
flutter run -d iphone-simulator

# For physical device
flutter run
```

## 🏗️ Project Architecture

### File Structure
```
lib/
├── main.dart                  # App entry point & theme setup
├── models/
│   └── models.dart           # Data models
│       ├── Hotspot           # Danger zone data
│       ├── SafeRoute         # Route suggestion model
│       ├── UserLocation      # Current location data
│       └── EmergencyContact  # Emergency contact data
├── services/
│   ├── location_service.dart # GPS & location operations
│   └── api_service.dart      # Backend API calls
├── screens/
│   ├── home_screen.dart      # Main dashboard
│   ├── map_screen.dart       # Heatmap visualization
│   └── emergency_screen.dart # Emergency alert interface
└── utils/
    └── constants.dart        # UI themes and constants
```

## 🔧 Backend Setup (Optional)

The app can work with mock data, but for full functionality, create a backend API.

### Required Endpoints

**1. Get Hotspots**
```
GET /api/hotspots
Query Parameters:
  - latitude: double
  - longitude: double
  - radius: double (in km)

Response:
[
  {
    "id": "1",
    "latitude": 37.7749,
    "longitude": -122.4194,
    "name": "Downtown District",
    "description": "Moderate risk area",
    "incident_count": 12,
    "last_updated": "2024-03-28T10:00:00Z",
    "risk_level": 0.6
  }
]
```

**2. Calculate Safe Route**
```
POST /api/safe-routes
Body:
{
  "start_latitude": 37.7749,
  "start_longitude": -122.4194,
  "end_latitude": 37.8049,
  "end_longitude": -122.4394
}

Response:
{
  "id": "route_123",
  "start_latitude": 37.7749,
  "start_longitude": -122.4194,
  "end_latitude": 37.8049,
  "end_longitude": -122.4394,
  "route_points": [...],
  "safety_score": 0.85,
  "distance": 5.2,
  "estimated_minutes": 15
}
```

**3. Report Incident**
```
POST /api/incidents/report
Body:
{
  "latitude": 37.7749,
  "longitude": -122.4194,
  "incident_type": "Harassment",
  "description": "Emergency alert triggered",
  "timestamp": "2024-03-28T10:00:00Z"
}

Response:
{
  "success": true,
  "incident_id": "inc_123"
}
```

## 🎨 Customization

### Colors
Edit `lib/utils/constants.dart` in the `SafeRouteTheme` class:
```dart
static const Color primaryColor = Colors.deepPurple;
static const Color dangerColor = Colors.red;
```

### API Base URL
Change in `lib/services/api_service.dart`:
```dart
static const String baseUrl = 'https://your-api.com/api';
```

### Emergency Alert Countdown
Change in `lib/utils/constants.dart`:
```dart
static const int emergencyAlertCountdown = 10; // seconds
```

## 🐛 Troubleshooting

### Issue: "Failed to initialize Google Map"
- Verify API key is correct
- Ensure location permissions are granted
- Check internet connection

### Issue: "Location permission denied"
- App requires location permission at runtime
- Grant permission when prompted or in settings

### Issue: "Cannot connect to API"
- Ensure backend server is running
- Check if URL matches configuration
- App will use mock data if backend fails

### Issue: "Hotspots not showing on map"
- Verify location is within the search radius
- Check if backend returns valid data
- Try refreshing map with refresh button

## 📱 Testing

### Test Emergency Feature
1. Navigate to Emergency Alert screen
2. Select incident type
3. Press Emergency Alert button
4. Verify countdown appears
5. Cancel or wait for alert to send

### Test Map Feature
1. Grant location permission
2. Navigate to Map screen
3. Verify current location is shown
4. Verify hotspots appear with color coding

### Test Location Services
1. Enable location on device
2. Navigate anywhere in app
3. Verify location updates

## 🚀 Building for Release

### Android APK
```bash
flutter build apk --release
# Output: build/app/outputs/flutter-apk/app-release.apk
```

### iOS App
```bash
flutter build ios --release
# Follow iOS app distribution steps
```

### Web (Future)
```bash
flutter build web --release
# Output: build/web/
```

## 📊 Performance Optimization

### Location Tracking
- Uses distance filter (10m) to reduce updates
- Streams locations efficiently
- Handles permission errors gracefully

### Map Rendering
- Circles limited to visible hotspots
- Markers clustered on zoom out (future)
- Only renders what's in viewport

### API Calls
- 10-second timeout to prevent hanging
- Mock data fallback
- Error handling built-in

## 🔐 Security Considerations

- Never commit API keys to git
- Use environment variables for secrets
- Validate all user input
- Use HTTPS for API calls
- Encrypt stored sensitive data
- Implement rate limiting on backend

## 📝 Next Steps

1. **Backend Development**: Create API endpoints
2. **Testing**: Write unit and widget tests
3. **Database**: Implement incident storage
4. **Analytics**: Add user behavior tracking
5. **Notifications**: Set up push notifications
6. **Distribution**: Prepare for app stores

## 🆘 Getting Help

- Check [Flutter Documentation](https://flutter.dev/docs)
- Review [Google Maps Flutter Plugin](https://pub.dev/packages/google_maps_flutter)
- Check [Geolocator Package](https://pub.dev/packages/geolocator)

---

**Happy coding! Stay safe! 🛡️**
