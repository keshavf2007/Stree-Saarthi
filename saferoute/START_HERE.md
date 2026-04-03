# 🚀 START HERE - First Steps

## ⚡ 5-Minute Quick Start

```bash
# 1. Install packages
flutter pub get

# 2. Run the app
flutter run

# That's it! App runs with mock data
```

Done! The app works **completely offline** with mock heatmap data.

---

## 📌 If You Want Map Display (Need API Key)

### Get Google Maps API Key (5 minutes)

1. Go to https://console.cloud.google.com/
2. Click "Select a Project" → "NEW PROJECT"
3. Name it "SafeRoute"
4. Click "Enable APIs"
5. Search "Maps SDK for Android" → Enable
6. Search "Maps SDK for iOS" → Enable
7. Go to "Credentials" on left
8. Click "Create Credentials" → "API Key"
9. Copy the API key

### Add to Android

Edit: `android/app/src/main/AndroidManifest.xml`

Find the `<application>` tag and add this inside it:
```xml
<meta-data
    android:name="com.google.android.geo.API_KEY"
    android:value="YOUR_API_KEY_HERE"/>
```

Replace `YOUR_API_KEY_HERE` with your actual key.

### Add to iOS

Edit: `ios/Runner/AppDelegate.swift`

At the top, add:
```swift
import GoogleMaps
```

In the function `application(didFinishLaunchingWithOptions:)`, add this line right after `GeneratedPluginRegistrant.register(with: self)`:
```swift
GMSServices.provideAPIKey("YOUR_API_KEY_HERE")
```

Replace `YOUR_API_KEY_HERE` with your actual key.

---

## 🎮 Run & Test

```bash
# Install dependencies
flutter pub get

# Run on Android emulator
flutter run -d android-emulator

# Run on iOS simulator  
flutter run -d iphone-simulator

# Run on physical device
flutter run
```

---

## 👀 What You'll See

### Home Screen
- 4 big buttons (Emergency, Map, Route, Settings)
- Safety tips
- Current location display

### Emergency Button
- Shows countdown timer
- Simulates sending alert
- Can cancel anytime

### Map Button
- Shows Google Maps (if API key added)
- Red/Orange/Green hotspots with danger zones
- Your location marker
- Refresh button

### Settings
- Contact management
- Notifications
- Privacy settings

---

## 🔍 Exploring the Code

### Key Files to Know

1. **lib/main.dart** - App starting point
2. **lib/screens/home_screen.dart** - Dashboard
3. **lib/screens/emergency_screen.dart** - Alert system  
4. **lib/screens/map_screen.dart** - Map display
5. **lib/services/api_service.dart** - Backend integration
6. **lib/utils/constants.dart** - Configuration

### File Organization
```
lib/
├── models/        → Data structures
├── services/      → Location & API
├── screens/       → UI screens
└── utils/         → Configuration
```

---

## 📚 Documentation

- **README.md** - Full project description
- **SETUP_GUIDE.md** - Detailed setup
- **DEVELOPMENT.md** - What to build next
- **PROJECT_SUMMARY.md** - Complete overview

---

## ❓ Common Questions

**Q: Will it work without Google Maps API key?**
A: Yes! Mock data shows 3 sample hotspots. Maps won't display, but everything else works.

**Q: Do I need a backend?**
A: No! App uses mock data by default. Add backend later when ready.

**Q: Can I customize colors?**
A: Yes! Edit `lib/utils/constants.dart` file.

**Q: Is it safe to share the code?**
A: Yes, just don't commit your API key to git.

**Q: Can I add more screens?**
A: Absolutely! Follow the pattern in `screens/` folder.

---

## 🛠️ Quick Customization

### Change App Name
Edit `pubspec.yaml`:
```yaml
name: saferoute
description: "Your app description"
```

### Change Colors
Edit `lib/utils/constants.dart`:
```dart
static const Color primaryColor = Colors.deepPurple; // Change this
```

### Change API URL (When Ready)
Edit `lib/services/api_service.dart`:
```dart
static const String baseUrl = 'https://your-server.com/api'; // Change this
```

---

## 📋 First Week Development Plan

### Day 1-2: Setup & Testing
- [ ] Get Google Maps API key
- [ ] Configure Android & iOS
- [ ] Run app on emulator
- [ ] Test all 3 screens

### Day 3-4: Backend
- [ ] Create basic API server
- [ ] Implement 3 endpoints
- [ ] Connect app to real API

### Day 5: Enhancement
- [ ] Add user authentication
- [ ] Implement emergency contacts
- [ ] Test emergency flow

---

## 🎯 Next Big Task

**Build Your Backend API**

3 endpoints you need:
1. `GET /api/hotspots` - Return list of danger zones
2. `POST /api/safe-routes` - Calculate safe route
3. `POST /api/incidents/report` - Save emergency alert

See `SETUP_GUIDE.md` for exact format.

---

## 🆘 Something Not Working?

1. **Run `flutter clean`** - Clears cache
2. **Run `flutter pub get`** - Reinstall packages
3. **Check error message** - Read carefully
4. **Search SETUP_GUIDE.md** - Most issues covered
5. **Check permissions** - Grant location access

---

## 🚀 Ready?

```bash
flutter run
```

**Enjoy building! 🎉**

For detailed help → Read **SETUP_GUIDE.md**
For planning → Read **DEVELOPMENT.md**
For everything → Read **PROJECT_SUMMARY.md**

---

**Built with ❤️ for women's safety**
