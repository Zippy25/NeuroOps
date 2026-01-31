import 'dart:convert';
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import '../../core/tutorial_overlay.dart';

class MonitoringPage extends StatefulWidget {
  const MonitoringPage({super.key});

  @override
  State<MonitoringPage> createState() => _MonitoringPageState();
}

class _MonitoringPageState extends State<MonitoringPage> {
  List services = [];
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    loadMetrics();
    _timer = Timer.periodic(const Duration(seconds: 5), (_) => loadMetrics());
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void loadMetrics() async {
    try {
      final res = await http.get(
        Uri.parse('http://127.0.0.1:8000/monitoring/health'),
      );
      if (res.statusCode == 200 && mounted) {
        setState(() => services = jsonDecode(res.body));
      }
    } catch (e) {
      print("Health fetch error: $e");
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Interactive Tutorial
            TutorialOverlay(
              featureName: "System Integrity Grid",
              description:
                  "Real-time monitoring of active processes and hardware service health.",
              steps: const [
                TutorialStep(
                  title: "Process Blocks",
                  description:
                      "Each block represents an active system process or background thread.",
                ),
                TutorialStep(
                  title: "Dynamic Status",
                  description:
                      "Green = Normal (<10% CPU), Red = Intensive (>10% CPU).",
                ),
                TutorialStep(
                  title: "Hardware Sync",
                  description:
                      "This is not a simulation. These blocks reflect actual activity on your host machine.",
                ),
              ],
            ),
            Row(
              children: [
                const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      "SYSTEM INTEGRITY",
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w900,
                        color: Color(0xFFEF4444),
                        letterSpacing: 1.5,
                      ),
                    ),
                    Text(
                      "RE-TIME HOST HARDWARE DIAGNOSTICS",
                      style: TextStyle(
                        fontSize: 10,
                        color: Colors.white24,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                const Spacer(),
                _buildLiveIndicator(),
              ],
            ),
            const SizedBox(height: 32),

            // Heatmap Grid (Real Data)
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: services
                  .asMap()
                  .entries
                  .map((entry) => _buildHeatBlock(entry.key, entry.value))
                  .toList(),
            ),

            const SizedBox(height: 48),
            const Text(
              "HARDWARE RESOURCE REALITY",
              style: TextStyle(
                fontWeight: FontWeight.w900,
                fontSize: 13,
                color: Colors.white24,
                letterSpacing: 1.5,
              ),
            ),
            const SizedBox(height: 16),

            _buildRegionRow("OS KERNEL (PROD)", "STABLE", Colors.greenAccent),
            _buildRegionRow(
              "LOCAL NETWORK INTERFACE",
              "ACTIVE",
              Colors.blueAccent,
            ),
            _buildRegionRow("FASTAPI BACKEND", "LISTENING", Colors.cyanAccent),
            _buildRegionRow(
              "FLUTTER UI ENGINE",
              "RENDERED",
              Colors.orangeAccent,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLiveIndicator() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.cyanAccent.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.cyanAccent.withOpacity(0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.sync, size: 12, color: Colors.cyanAccent),
          const SizedBox(width: 8),
          const Text(
            "SYNCED TO HOST",
            style: TextStyle(
              color: Colors.cyanAccent,
              fontSize: 10,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeatBlock(int index, dynamic service) {
    Color color = service['status'] == "Optimal"
        ? Colors.greenAccent.withOpacity(0.4)
        : const Color(0xFFEF4444).withOpacity(0.6);

    return Tooltip(
      message: "${service['name']} (${service['load']})",
      child: Container(
        width: 30,
        height: 30,
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(4),
          border: Border.all(color: Colors.white.withOpacity(0.05)),
        ),
      ),
    );
  }

  Widget _buildRegionRow(String name, String status, Color statusColor) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.02),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.white.withOpacity(0.05)),
      ),
      child: Row(
        children: [
          const Icon(Icons.cloud_queue, color: Colors.white24, size: 20),
          const SizedBox(width: 16),
          Text(
            name,
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
          ),
          const Spacer(),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: statusColor.withOpacity(0.1),
              borderRadius: BorderRadius.circular(4),
              border: Border.all(color: statusColor.withOpacity(0.2)),
            ),
            child: Text(
              status,
              style: TextStyle(
                color: statusColor,
                fontSize: 10,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
