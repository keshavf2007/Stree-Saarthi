import 'package:flutter/material.dart';

class SafeRouteTheme {
  // Colors
  static const Color primaryColor = Colors.deepPurple;
  static const Color accentColor = Colors.purple;
  static const Color successColor = Colors.green;
  static const Color warningColor = Colors.orange;
  static const Color dangerColor = Colors.red;
  static const Color infoColor = Colors.blue;

  // Risk level colors
  static const Color lowRiskColor = Colors.green;
  static const Color mediumRiskColor = Colors.orange;
  static const Color highRiskColor = Colors.red;

  // Spacing
  static const double paddingSmall = 8.0;
  static const double paddingMedium = 16.0;
  static const double paddingLarge = 24.0;
  static const double paddingXLarge = 32.0;

  // Border radius
  static const double borderRadiusSmall = 4.0;
  static const double borderRadiusMedium = 8.0;
  static const double borderRadiusLarge = 16.0;

  // Font sizes
  static const double fontSizeSmall = 12.0;
  static const double fontSizeMedium = 14.0;
  static const double fontSizeLarge = 16.0;
  static const double fontSizeXLarge = 20.0;
  static const double fontSizeXXLarge = 24.0;
}

class SafeRouteConstants {
  // API Configuration - Use ApiService.baseUrl for platform-aware URL
  // This constant is kept for reference but should not be used directly
  static const String apiBaseUrl = 'http://10.32.132.18:8000/api';
  static const Duration apiTimeout = Duration(seconds: 15);

  // Map Configuration
  static const double defaultMapZoom = 14.0;
  static const double defaultHotspotRadius = 500.0; // meters

  // Emergency Alert
  static const int emergencyAlertCountdown = 10; // seconds

  // Location Services
  static const double locationUpdateDistanceFilter = 10.0; // meters
  static const double defaultMapSearchRadius = 5.0; // kilometers

  // Incident Types
  static const List<String> incidentTypes = [
    'Harassment',
    'Theft',
    'Assault',
    'Traffic Violation',
    'Suspicious Activity',
    'Other',
  ];

  // Risk Level Thresholds
  static const double lowRiskThreshold = 0.33;
  static const double mediumRiskThreshold = 0.66;
  
  // Status Messages
  static const String permissionDeniedMsg = 'Location permission denied';
  static const String locationUnavailableMsg = 'Location service unavailable';
  static const String networkErrorMsg = 'Network error. Please check your connection';
  static const String mapInitErrorMsg = 'Failed to initialize map';
  static const String alertSuccessMsg = 'Emergency alert sent successfully';
  static const String alertFailureMsg = 'Failed to send emergency alert';
}

// Extension methods for Color
extension RiskColorExtension on double {
  Color toRiskColor() {
    if (this < SafeRouteConstants.lowRiskThreshold) {
      return SafeRouteTheme.lowRiskColor;
    } else if (this < SafeRouteConstants.mediumRiskThreshold) {
      return SafeRouteTheme.mediumRiskColor;
    } else {
      return SafeRouteTheme.highRiskColor;
    }
  }

  String toRiskLabel() {
    if (this < SafeRouteConstants.lowRiskThreshold) {
      return 'Low Risk';
    } else if (this < SafeRouteConstants.mediumRiskThreshold) {
      return 'Medium Risk';
    } else {
      return 'High Risk';
    }
  }
}
