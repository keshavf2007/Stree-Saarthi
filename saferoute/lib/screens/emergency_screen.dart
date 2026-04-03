import 'package:flutter/material.dart';
import 'dart:async';
import '../services/location_service.dart';
import '../services/api_service.dart';
import '../models/models.dart';

class EmergencyScreen extends StatefulWidget {
  const EmergencyScreen({Key? key}) : super(key: key);

  @override
  State<EmergencyScreen> createState() => _EmergencyScreenState();
}

class _EmergencyScreenState extends State<EmergencyScreen> {
  late LocationService _locationService;
  late ApiService _apiService;

  bool _isAlertActive = false;
  int _countdownSeconds = 10;
  late Timer _countdownTimer;
  UserLocation? _currentLocation;
  String _selectedIncidentType = 'Harassment';

  final List<String> _incidentTypes = [
    'Harassment',
    'Theft',
    'Assault',
    'Traffic Violation',
    'Suspicious Activity',
    'Other',
  ];

  @override
  void initState() {
    super.initState();
    _locationService = LocationService();
    _apiService = ApiService();
  }

  @override
  void dispose() {
    if (_countdownTimer.isActive) {
      _countdownTimer.cancel();
    }
    super.dispose();
  }

  Future<void> _getCurrentLocation() async {
    final location = await _locationService.getCurrentLocation();
    if (mounted) {
      setState(() => _currentLocation = location);
    }
  }

  void _startEmergencyAlert() async {
    await _getCurrentLocation();
    
    if (_currentLocation == null) {
      _showErrorSnackbar('Could not get current location');
      return;
    }

    setState(() {
      _isAlertActive = true;
      _countdownSeconds = 10;
    });

    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      setState(() => _countdownSeconds--);

      if (_countdownSeconds == 0) {
        timer.cancel();
        _triggerEmergencyAlert();
      }
    });
  }

  void _cancelEmergencyAlert() {
    if (_countdownTimer.isActive) {
      _countdownTimer.cancel();
    }
    setState(() => _isAlertActive = false);
  }

  Future<void> _triggerEmergencyAlert() async {
    if (_currentLocation == null) return;

    _cancelEmergencyAlert();

    // Show progress
    if (mounted) {
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (context) => AlertDialog(
          title: const Text('Emergency Alert'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const CircularProgressIndicator(),
              const SizedBox(height: 16),
              const Text('Sending alert...'),
              const SizedBox(height: 16),
              Text(
                'Location: ${_currentLocation!.coordinates.latitude.toStringAsFixed(4)}, '
                '${_currentLocation!.coordinates.longitude.toStringAsFixed(4)}',
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 12),
              ),
            ],
          ),
        ),
      );
    }

    // Report incident
    final success = await _apiService.reportIncident(
      latitude: _currentLocation!.coordinates.latitude,
      longitude: _currentLocation!.coordinates.longitude,
      incidentType: _selectedIncidentType,
      description: 'Emergency alert triggered',
    );

    if (mounted) {
      Navigator.pop(context); // Close dialog
      if (success) {
        _showSuccessDialog();
      } else {
        _showErrorSnackbar('Failed to send alert. Please try again.');
      }
    }
  }

  void _showSuccessDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Alert Sent Successfully'),
        content: const Text('Your emergency alert has been sent to authorities and emergency contacts.'),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              Navigator.pop(context); // Go back to home
            },
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  void _showErrorSnackbar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: Colors.red),
    );
  }

  @override
  Widget build(BuildContext context) {
    return WillPopScope(
      onWillPop: () async {
        if (_isAlertActive) {
          _cancelEmergencyAlert();
        }
        return true;
      },
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Emergency Alert'),
          automaticallyImplyLeading: !_isAlertActive,
        ),
        body: Column(
          children: [
            // Header
            Container(
              color: Colors.red.shade100,
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  const Icon(Icons.warning_rounded, size: 48, color: Colors.red),
                  const SizedBox(height: 8),
                  const Text(
                    'Emergency Alert System',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: Colors.red,
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Press the button below to send an emergency alert to authorities and your emergency contacts.',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 14),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 32),
            // Main Content
            if (!_isAlertActive)
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: [
                      // Incident Type Selection
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Type of Incident',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(height: 12),
                              DropdownButton<String>(
                                value: _selectedIncidentType,
                                isExpanded: true,
                                items: _incidentTypes
                                    .map((type) => DropdownMenuItem(
                                  value: type,
                                  child: Text(type),
                                ))
                                    .toList(),
                                onChanged: (value) {
                                  if (value != null) {
                                    setState(() => _selectedIncidentType = value);
                                  }
                                },
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 24),
                      // Information
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'What happens when you alert?',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(height: 12),
                              _buildInfoRow(
                                Icons.location_on,
                                'Your location is recorded',
                              ),
                              const SizedBox(height: 8),
                              _buildInfoRow(
                                Icons.phone,
                                'Emergency contacts are notified',
                              ),
                              const SizedBox(height: 8),
                              _buildInfoRow(
                                Icons.security,
                                'Authorities are alerted',
                              ),
                              const SizedBox(height: 8),
                              _buildInfoRow(
                                Icons.people,
                                'Community is updated',
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              )
            else
              Expanded(
                child: Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(
                        width: 120,
                        height: 120,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: Colors.red.shade100,
                        ),
                        child: Center(
                          child: Text(
                            _countdownSeconds.toString(),
                            style: TextStyle(
                              fontSize: 48,
                              fontWeight: FontWeight.bold,
                              color: Colors.red.shade900,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 24),
                      const Text(
                        'Alert will be sent in',
                        style: TextStyle(fontSize: 16),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        _countdownSeconds == 1
                            ? '1 second'
                            : '$_countdownSeconds seconds',
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: Colors.red,
                        ),
                      ),
                      const SizedBox(height: 32),
                      ElevatedButton(
                        onPressed: _cancelEmergencyAlert,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.grey,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 32,
                            vertical: 12,
                          ),
                        ),
                        child: const Text('Cancel Alert'),
                      ),
                    ],
                  ),
                ),
              ),
            const SizedBox(height: 32),
            // Emergency Button
            Padding(
              padding: const EdgeInsets.all(16),
              child: SizedBox(
                width: double.infinity,
                height: 80,
                child: ElevatedButton.icon(
                  onPressed: _isAlertActive ? null : _startEmergencyAlert,
                  icon: const Icon(Icons.warning_rounded, size: 32),
                  label: Text(
                    _isAlertActive ? 'ALERT ACTIVATING...' : 'SEND EMERGENCY ALERT',
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.red,
                    foregroundColor: Colors.white,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoRow(IconData icon, String text) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 20, color: Colors.deepPurple),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            text,
            style: const TextStyle(fontSize: 14),
          ),
        ),
      ],
    );
  }
}
