# saferoute

# SafeRoute - Women's Safety App

A comprehensive Flutter application designed to enhance women's safety by providing real-time location tracking, emergency alerts, and safety heatmaps with hotspot identification.

## Features

### 🚨 Emergency Alert System
- One-tap emergency alert activation with 10-second countdown
- Automatic location capture when alert is triggered
- Notification of emergency contacts and authorities
- Incident type classification

### 🗺️ Safety Maps & Heatmaps
- Real-time visualization of high-risk areas
- Color-coded hotspots (Green: Low Risk, Orange: Medium Risk, Red: High Risk)
- Risk levels based on incident data
- Interactive map with zoom and navigation
- Current location tracking

### 📍 Location Services
- Accurate GPS-based location tracking
- Location permission management
- Real-time location stream for continuous tracking
- Distance calculations between points

### 🛣️ Safe Route Planning
- Algorithm to find safer routes
- Risk-level scoring for routes
- Estimated travel time and distance
- Integration with heatmap data

### 📱 User Management
- Emergency contact management
- User profile settings
- Privacy controls
- Notification preferences

## Project Structure

```
lib/
├── main.dart                 # App entry point
├── models/
│   └── models.dart          # Data models (Hotspot, SafeRoute, UserLocation, etc.)
├── services/
│   ├── location_service.dart # Location tracking & GPS services
│   └── api_service.dart     # Backend API communication
└── screens/
    ├── home_screen.dart     # Main home screen with quick actions
    ├── map_screen.dart      # Heatmap and hotspot visualization
    └── emergency_screen.dart # Emergency alert interface
```

## Getting Started

### Prerequisites
- Flutter SDK (v3.11.3 or higher)
- Android Studio / Xcode for emulator
- API keys for Google Maps

### Installation

1. **Clone the repository**
   ```bash
   cd saferoute
   ```

2. **Install dependencies**
   ```bash
   flutter pub get
   ```

3. **Configure Google Maps API**
   
   **For Android:**
   - Go to `android/app/src/main/AndroidManifest.xml`
   - Add your Google Maps API key:
   ```xml
   <meta-data
       android:name="com.google.android.geo.API_KEY"
       android:value="YOUR_API_KEY_HERE"/>
   ```

   **For iOS:**
   - Go to `ios/Runner/GeneratedPluginRegistrant.m`
   - Add your Google Maps API key in `AppDelegate.swift`:
   ```swift
   GMSServices.provideAPIKey("YOUR_API_KEY_HERE")
   ```

4. **Configure Location Permissions**

   **For Android (`android/app/src/main/AndroidManifest.xml`):**
   ```xml
   <uses-permission android:name="android.permission.ACCESS_FINE_LOCATION" />
   <uses-permission android:name="android.permission.ACCESS_COARSE_LOCATION" />
   <uses-permission android:name="android.permission.INTERNET" />
   ```

   **For iOS (`ios/Runner/Info.plist`):**
   ```xml
   <key>NSLocationWhenInUseUsageDescription</key>
   <string>This app needs your location for safety features</string>
   <key>NSLocationAlwaysUsageDescription</key>
   <string>This app needs continuous location access for emergency features</string>
   ```

5. **Run the app**
   ```bash
   flutter run
   ```

## Backend Integration

The app expects a backend API at `http://localhost:8000/api` (configurable in [services/api_service.dart](services/api_service.dart)).

### Required API Endpoints

- **GET `/api/hotspots`** - Fetch hotspots by location
  - Query params: `latitude`, `longitude`, `radius`
  - Returns: List of hotspots with risk levels

- **POST `/api/safe-routes`** - Calculate safe route
  - Body: Start and end coordinates
  - Returns: Route with safety score

- **POST `/api/incidents/report`** - Report incident
  - Body: Location, incident type, description
  - Returns: Confirmation

### Mock Data
During development, the app uses mock data if the backend is unavailable.

## Dependencies

- `google_maps_flutter` - Map integration and visualization
- `geolocator` - GPS and location services
- `provider` - State management
- `http` - HTTP requests
- `shared_preferences` - Local data storage
- `flutter_secure_storage` - Secure storage for sensitive data
- `intl` - Internationalization

## Development

### Running Tests
```bash
flutter test
```

### Build for Release
```bash
# Android
flutter build apk

# iOS
flutter build ios
```

## Safety Features

✅ One-tap emergency alerts
✅ Real-time location tracking
✅ Risk-level visualization
✅ Hotspot identification
✅ Safe route suggestions
✅ Emergency contact notifications
✅ Incident reporting

## Privacy & Security

- Location data is only accessed with explicit user permission
- Emergency contacts are stored securely
- Incident reports are anonymized
- No data is shared without user consent
- Regular security audits recommended

## Future Enhancements

- [ ] Crowdsourced safety reporting
- [ ] Real-time chat with emergency services
- [ ] Integration with local law enforcement
- [ ] Machine learning for predictive hotspots
- [ ] Audio/video recording during emergencies
- [ ] SOS button widget
- [ ] Community safety circles
- [ ] Route sharing with trusted contacts

## Contributing

Contributions are welcome! Please follow these guidelines:
1. Fork the repository
2. Create a feature branch
3. Make your changes
4. Submit a pull request

## License

This project is licensed under the MIT License - see LICENSE file for details.

## Support

For support, issues, or feature requests, please open an issue on GitHub or contact the development team.

---

**Stay Safe! 🛡️**

## Getting Started

This project is a starting point for a Flutter application.

A few resources to get you started if this is your first Flutter project:

- [Learn Flutter](https://docs.flutter.dev/get-started/learn-flutter)
- [Write your first Flutter app](https://docs.flutter.dev/get-started/codelab)
- [Flutter learning resources](https://docs.flutter.dev/reference/learning-resources)

For help getting started with Flutter development, view the
[online documentation](https://docs.flutter.dev/), which offers tutorials,
samples, guidance on mobile development, and a full API reference.
