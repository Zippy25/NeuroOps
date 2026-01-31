import 'package:flutter/material.dart';
import '../../core/glass_container.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'dart:async';

class ServiceMeshPage extends StatefulWidget {
  const ServiceMeshPage({super.key});

  @override
  State<ServiceMeshPage> createState() => _ServiceMeshPageState();
}

class _ServiceMeshPageState extends State<ServiceMeshPage> {
  List meshData = [];
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    fetchMesh();
    _timer = Timer.periodic(const Duration(seconds: 10), (_) => fetchMesh());
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void fetchMesh() async {
    try {
      final res = await http.get(
        Uri.parse('http://127.0.0.1:8000/infrastructure/mesh'),
      );
      if (res.statusCode == 200 && mounted) {
        setState(() => meshData = jsonDecode(res.body));
      }
    } catch (e) {}
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            "SERVICE MESH VISUALIZER",
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w900,
              color: Color(0xFFEF4444),
              letterSpacing: 1.5,
            ),
          ),
          const Text(
            "REAL-TIME PROCESS NETWORK TOPOLOGY",
            style: TextStyle(
              fontSize: 10,
              color: Colors.white24,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 32),
          Expanded(
            child: meshData.isEmpty
                ? const Center(
                    child: CircularProgressIndicator(color: Color(0xFFEF4444)),
                  )
                : ListView.builder(
                    itemCount: meshData.length,
                    itemBuilder: (context, index) {
                      final node = meshData[index];
                      return _buildMeshLink(
                        node['source'],
                        node['target'],
                        node['status'],
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildMeshLink(String source, String target, String status) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      child: GlassContainer(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  source,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    color: Colors.cyanAccent,
                  ),
                ),
                const Text(
                  "LOCAL PROCESS",
                  style: TextStyle(fontSize: 8, color: Colors.white24),
                ),
              ],
            ),
            const Expanded(
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: 24),
                child: Divider(color: Colors.white10),
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  target,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    color: Colors.orangeAccent,
                  ),
                ),
                const Text(
                  "REMOTE ENDPOINT",
                  style: TextStyle(fontSize: 8, color: Colors.white24),
                ),
              ],
            ),
            const SizedBox(width: 24),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: Colors.greenAccent.withOpacity(0.1),
                borderRadius: BorderRadius.circular(4),
              ),
              child: const Text(
                "CONNECTED",
                style: TextStyle(
                  color: Colors.greenAccent,
                  fontSize: 9,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
