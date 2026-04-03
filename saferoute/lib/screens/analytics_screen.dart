import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';

class AnalyticsScreen extends StatefulWidget {
  const AnalyticsScreen({Key? key}) : super(key: key);

  @override
  State<AnalyticsScreen> createState() => _AnalyticsScreenState();
}

class _AnalyticsScreenState extends State<AnalyticsScreen> {
  int _selectedHour = 12;
  String _selectedDay = 'Saturday';
  String _selectedCrimeType = 'All Types';
  
  bool _showCrimeHeatmap = true;
  bool _showHotspots = true;
  bool _showSafeZones = true;

  final List<String> _days = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'];
  final List<String> _crimeTypes = ['All Types', 'Assault', 'Theft', 'Harassment', 'Robbery', 'Others'];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('SafeRoute AI - Predictive Safety Alert System'),
        elevation: 0,
        actions: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Center(
              child: Row(
                children: [
                  const Text('02:27 PM', style: TextStyle(fontSize: 12)),
                  const SizedBox(width: 16),
                  Container(
                    decoration: BoxDecoration(
                      color: Colors.green,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    child: const Row(
                      children: [
                        Icon(Icons.check_circle, size: 14, color: Colors.white),
                        SizedBox(width: 6),
                        Text('AI Model Active', style: TextStyle(fontSize: 11, color: Colors.white)),
                      ],
                    ),
                  ),
                  const SizedBox(width: 16),
                  Container(
                    decoration: BoxDecoration(
                      color: Colors.red,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    child: const Row(
                      children: [
                        Icon(Icons.emergency, size: 14, color: Colors.white),
                        SizedBox(width: 6),
                        Text('SOS', style: TextStyle(fontSize: 11, color: Colors.white, fontWeight: FontWeight.bold)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              // Time Controls Row
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'TIME CONTROLS',
                        style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.grey),
                      ),
                      const SizedBox(height: 12),
                      const Text('Hour of Day: 7:00 AM'),
                      Slider(
                        value: _selectedHour.toDouble(),
                        min: 0,
                        max: 23,
                        divisions: 23,
                        label: '$_selectedHour:00',
                        onChanged: (value) {
                          setState(() => _selectedHour = value.toInt());
                        },
                      ),
                      const SizedBox(height: 16),
                      const Text('Day of Week'),
                      DropdownButton<String>(
                        value: _selectedDay,
                        isExpanded: true,
                        items: _days.map((day) => DropdownMenuItem(value: day, child: Text(day))).toList(),
                        onChanged: (value) {
                          if (value != null) setState(() => _selectedDay = value);
                        },
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // Crime Type Filter
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Crime Type Filter',
                        style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.grey),
                      ),
                      const SizedBox(height: 12),
                      DropdownButton<String>(
                        value: _selectedCrimeType,
                        isExpanded: true,
                        items: _crimeTypes.map((type) => DropdownMenuItem(value: type, child: Text(type))).toList(),
                        onChanged: (value) {
                          if (value != null) setState(() => _selectedCrimeType = value);
                        },
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // Update Heatmap Button
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: () => _showSnackbar('Heatmap updated!'),
                  icon: const Icon(Icons.refresh),
                  label: const Text('Update Heatmap'),
                  style: ElevatedButton.styleFrom(backgroundColor: Colors.blue),
                ),
              ),
              const SizedBox(height: 24),

              // Statistics Row
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  _buildStatCard('8,000', 'Total Incidents', Colors.blue),
                  _buildStatCard('48%', 'Night Crime', Colors.orange),
                  _buildStatCard('28.1%', 'Weekend Crime', Colors.red),
                  _buildStatCard('12', 'Active Hotspots', Colors.green),
                ],
              ),
              const SizedBox(height: 24),

              // 24H Risk Profile Chart
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        '24H RISK PROFILE',
                        style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.grey),
                      ),
                      const SizedBox(height: 16),
                      SizedBox(
                        height: 200,
                        child: LineChart(
                          LineChartData(
                            gridData: FlGridData(show: true),
                            titlesData: FlTitlesData(
                              bottomTitles: AxisTitles(
                                sideTitles: SideTitles(
                                  showTitles: true,
                                  getTitlesWidget: (value, meta) {
                                    return Text('${value.toInt()}', style: const TextStyle(fontSize: 10));
                                  },
                                ),
                              ),
                            ),
                            borderData: FlBorderData(show: false),
                            lineBarsData: [
                              LineChartBarData(
                                spots: _generateRiskData(),
                                isCurved: true,
                                color: Colors.blue,
                                barWidth: 2,
                                dotData: FlDotData(show: false),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceAround,
                        children: [
                          const Text('0', style: TextStyle(fontSize: 10)),
                          const Text('6', style: TextStyle(fontSize: 10)),
                          const Text('12', style: TextStyle(fontSize: 10)),
                          const Text('18', style: TextStyle(fontSize: 10)),
                          const Text('24', style: TextStyle(fontSize: 10)),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 24),

              // Crime Type Distribution (Pie Chart)
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'CRIME TYPE DISTRIBUTION',
                        style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.grey),
                      ),
                      const SizedBox(height: 16),
                      SizedBox(
                        height: 200,
                        child: PieChart(
                          PieChartData(
                            sections: [
                              PieChartSectionData(
                                value: 35,
                                color: Colors.red,
                                title: 'Assault\n35%',
                                titleStyle: const TextStyle(fontSize: 9, color: Colors.white, fontWeight: FontWeight.bold),
                              ),
                              PieChartSectionData(
                                value: 25,
                                color: Colors.orange,
                                title: 'Auto Theft\n25%',
                                titleStyle: const TextStyle(fontSize: 9, color: Colors.white, fontWeight: FontWeight.bold),
                              ),
                              PieChartSectionData(
                                value: 20,
                                color: Colors.yellow,
                                title: 'Burglary\n20%',
                                titleStyle: const TextStyle(fontSize: 9, color: Colors.black, fontWeight: FontWeight.bold),
                              ),
                              PieChartSectionData(
                                value: 12,
                                color: Colors.green,
                                title: 'Drug\n12%',
                                titleStyle: const TextStyle(fontSize: 9, color: Colors.white, fontWeight: FontWeight.bold),
                              ),
                              PieChartSectionData(
                                value: 8,
                                color: Colors.purple,
                                title: 'Theft\n8%',
                                titleStyle: const TextStyle(fontSize: 9, color: Colors.white, fontWeight: FontWeight.bold),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      Wrap(
                        spacing: 8,
                        children: [
                          _buildLegendItem(Colors.red, 'Assault'),
                          _buildLegendItem(Colors.orange, 'Auto Theft'),
                          _buildLegendItem(Colors.yellow, 'Burglary'),
                          _buildLegendItem(Colors.green, 'Drug Offense'),
                          _buildLegendItem(Colors.purple, 'Theft'),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 24),

              // Hourly Incident Distribution (Bar Chart)
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'HOURLY INCIDENT DISTRIBUTION',
                        style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.grey),
                      ),
                      const SizedBox(height: 16),
                      SizedBox(
                        height: 200,
                        child: BarChart(
                          BarChartData(
                            gridData: FlGridData(show: true),
                            titlesData: FlTitlesData(
                              bottomTitles: AxisTitles(
                                sideTitles: SideTitles(
                                  showTitles: true,
                                  getTitlesWidget: (value, meta) {
                                    final hours = ['0', '2', '4', '6', '8', '10', '12', '14', '16', '18', '20', '22'];
                                    return Text(hours[value.toInt() % hours.length], style: const TextStyle(fontSize: 9));
                                  },
                                ),
                              ),
                            ),
                            borderData: FlBorderData(show: false),
                            barGroups: _generateIncidentData(),
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      const Text('Time (Hours)', style: TextStyle(fontSize: 10, color: Colors.grey)),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 24),

              // Map Layers
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'MAP LAYERS',
                        style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.grey),
                      ),
                      const SizedBox(height: 12),
                      CheckboxListTile(
                        title: const Text('Crime Heatmap'),
                        value: _showCrimeHeatmap,
                        onChanged: (value) => setState(() => _showCrimeHeatmap = value ?? false),
                      ),
                      CheckboxListTile(
                        title: const Text('Hotspots'),
                        value: _showHotspots,
                        onChanged: (value) => setState(() => _showHotspots = value ?? false),
                      ),
                      CheckboxListTile(
                        title: const Text('Safe Zones'),
                        value: _showSafeZones,
                        onChanged: (value) => setState(() => _showSafeZones = value ?? false),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 24),

              // Risk Level Info
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'RISK LEVEL',
                        style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.grey),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          _buildRiskLevel('Safe (0-30)', Colors.green),
                          _buildRiskLevel('Caution (30-55)', Colors.orange),
                          _buildRiskLevel('High (55-75)', Colors.deepOrange),
                          _buildRiskLevel('Danger (75+)', Colors.red),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 32),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStatCard(String value, String label, Color color) {
    return Expanded(
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: color.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Center(
                  child: Text(
                    value.split('')[0],
                    style: TextStyle(color: color, fontWeight: FontWeight.bold),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Text(value, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold)),
              const SizedBox(height: 4),
              Text(label, style: const TextStyle(fontSize: 10, color: Colors.grey)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildLegendItem(Color color, String label) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 12,
          height: 12,
          decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(2)),
        ),
        const SizedBox(width: 6),
        Text(label, style: const TextStyle(fontSize: 10)),
      ],
    );
  }

  Widget _buildRiskLevel(String label, Color color) {
    return Expanded(
      child: Column(
        children: [
          Container(
            width: 20,
            height: 20,
            decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(3)),
          ),
          const SizedBox(height: 6),
          Text(label, style: const TextStyle(fontSize: 9), textAlign: TextAlign.center),
        ],
      ),
    );
  }

  List<FlSpot> _generateRiskData() {
    return [
      const FlSpot(0, 20),
      const FlSpot(2, 25),
      const FlSpot(4, 15),
      const FlSpot(6, 30),
      const FlSpot(8, 45),
      const FlSpot(10, 55),
      const FlSpot(12, 65),
      const FlSpot(14, 70),
      const FlSpot(16, 60),
      const FlSpot(18, 75),
      const FlSpot(20, 80),
      const FlSpot(22, 70),
      const FlSpot(24, 50),
    ];
  }

  List<BarChartGroupData> _generateIncidentData() {
    final data = [320, 280, 150, 200, 280, 350, 420, 480, 420, 350, 280, 200];
    return List.generate(
      data.length,
      (index) => BarChartGroupData(
        x: index,
        barRods: [
          BarChartRodData(
            toY: data[index].toDouble(),
            color: Colors.purple,
            width: 8,
          ),
        ],
      ),
    );
  }

  void _showSnackbar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }
}
