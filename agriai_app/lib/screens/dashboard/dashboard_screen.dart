import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';

import '../../models/history_model.dart';
import '../../services/history_service.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
 State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  List<HistoryModel> history = [];

  int totalScans = 0;
  double avgConfidence = 0;

  String topCrop = "-";
  String topDisease = "-";

  @override
  void initState() {
    super.initState();
    loadDashboard();
  }

  Future<void> loadDashboard() async {
    history = await HistoryService.getHistory();

    totalScans = history.length;

    if (history.isNotEmpty) {
      avgConfidence = history
              .map((e) => e.confidence)
              .reduce((a, b) => a + b) /
          history.length;

      Map<String, int> cropCount = {};
      Map<String, int> diseaseCount = {};

      for (var item in history) {
        cropCount[item.crop] = (cropCount[item.crop] ?? 0) + 1;
        diseaseCount[item.disease] =
            (diseaseCount[item.disease] ?? 0) + 1;
      }

      topCrop = cropCount.entries
          .reduce((a, b) => a.value > b.value ? a : b)
          .key;

      topDisease = diseaseCount.entries
          .reduce((a, b) => a.value > b.value ? a : b)
          .key;
    }

    setState(() {});
  }

  Widget statCard(String title, String value, IconData icon) {
    return Card(
      elevation: 5,
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              color: Colors.green,
              size: 35,
            ),
            const SizedBox(height: 10),
            Text(
              value,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              title,
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Widget buildPieChart() {
    if (history.isEmpty) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(20),
          child: Text(
            "No data available",
            style: TextStyle(fontSize: 18),
          ),
        ),
      );
    }

    Map<String, int> cropCount = {};

    for (var item in history) {
      cropCount[item.crop] = (cropCount[item.crop] ?? 0) + 1;
    }

    final colors = [
      Colors.green,
      Colors.blue,
      Colors.orange,
      Colors.red,
      Colors.purple,
      Colors.teal,
    ];

    int colorIndex = 0;

    return SizedBox(
      height: 320,
      child: PieChart(
        PieChartData(
          centerSpaceRadius: 40,
          sectionsSpace: 3,
          sections: cropCount.entries.map((entry) {
            final section = PieChartSectionData(
              value: entry.value.toDouble(),
              title: "${entry.value}",
              radius: 90,
              color: colors[colorIndex % colors.length],
              titleStyle: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
              ),
            );

            colorIndex++;

            return section;
          }).toList(),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Dashboard"),
        backgroundColor: Colors.green,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [

            GridView.count(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisCount: 2,
              childAspectRatio: 1.1,
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
              children: [

                statCard(
                  "Total Scans",
                  totalScans.toString(),
                  Icons.camera_alt,
                ),

                statCard(
                  "Average Confidence",
                  "${avgConfidence.toStringAsFixed(1)}%",
                  Icons.analytics,
                ),

                statCard(
                  "Most Scanned Crop",
                  topCrop,
                  Icons.grass,
                ),

                statCard(
                  "Common Disease",
                  topDisease,
                  Icons.bug_report,
                ),
              ],
            ),

            const SizedBox(height: 30),

            const Text(
              "Crop Distribution",
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
              ),
            ),

            const SizedBox(height: 20),

            buildPieChart(),
          ],
        ),
      ),
    );
  }
}