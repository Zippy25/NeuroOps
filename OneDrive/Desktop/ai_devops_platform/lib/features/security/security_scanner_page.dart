import 'package:flutter/material.dart';
import '../../core/glass_container.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'dart:async';
import '../../core/tutorial_overlay.dart';

class SecurityScannerPage extends StatefulWidget {
  const SecurityScannerPage({super.key});

  @override
  State<SecurityScannerPage> createState() => _SecurityScannerPageState();
}

class _SecurityScannerPageState extends State<SecurityScannerPage> {
  bool scanning = false;
  List<dynamic> findings = [];
  List<String> scanLogs = [];
  String summary =
      "Static Application Security Testing (SAST) on your local source code to detect hardcoded secrets and API keys.";

  final ScrollController _logScrollController = ScrollController();

  Future<void> startScan() async {
    setState(() {
      scanning = true;
      findings = [];
      scanLogs = [
        "Initializing secure audit engine...",
        "Validating workspace permissions...",
        "Identifying source code files...",
      ];
    });

    try {
      final res = await http.get(
        Uri.parse('http://127.0.0.1:8000/scan-security'),
      ).timeout(const Duration(seconds: 30));
      
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body);
        setState(() {
          scanLogs = List<String>.from(data['logs'] ?? []);
          findings = data['findings'] ?? [];
          summary = data['summary'] ?? "Scan completed.";
          scanning = false;
        });
        
        // Auto-scroll to bottom of logs
        Future.delayed(const Duration(milliseconds: 100), () {
          if (_logScrollController.hasClients) {
            _logScrollController.animateTo(
              _logScrollController.position.maxScrollExtent,
              duration: const Duration(milliseconds: 300),
              curve: Curves.easeOut,
            );
          }
        });
      } else {
        setState(() {
          scanning = false;
          summary = "Scan failed with HTTP ${res.statusCode}";
          scanLogs.add("❌ ERROR: Backend returned status ${res.statusCode}");
        });
      }
    } on http.ClientException catch (e) {
      setState(() {
        scanning = false;
        summary = "Connection failed. Ensure backend is running on port 8000.";
        scanLogs.add("❌ ERROR: Cannot connect to backend server.");
        scanLogs.add("💡 TIP: Start backend with 'uvicorn main:app --reload'");
      });
    } on TimeoutException catch (e) {
      setState(() {
        scanning = false;
        summary = "Scan timed out. Backend may be overloaded.";
        scanLogs.add("❌ ERROR: Request timed out after 30 seconds.");
      });
    } catch (e) {
      setState(() {
        scanning = false;
        summary = "Scan failed: ${e.toString()}";
        scanLogs.add("❌ ERROR: ${e.toString()}");
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildInfoSection(),
          const SizedBox(height: 24),
          GlassContainer(
            padding: const EdgeInsets.all(24),
            child: Column(
              children: [
                const Icon(Icons.shield_outlined, size: 48, color: Colors.cyanAccent),
                const SizedBox(height: 16),
                const Text(
                  "SOURCE CODE SECURITY AUDIT",
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 2.0,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  summary,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.white38, fontSize: 13),
                ),
                const SizedBox(height: 24),
                ElevatedButton.icon(
                  onPressed: scanning ? null : startScan,
                  icon: scanning
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2, color: Colors.cyanAccent),
                        )
                      : const Icon(Icons.radar),
                  label: Text(
                    scanning ? "AUDIT IN PROGRESS..." : "START SYSTEM-WIDE SCAN",
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.cyanAccent.withOpacity(0.1),
                    foregroundColor: Colors.cyanAccent,
                    padding: const EdgeInsets.symmetric(horizontal: 48, vertical: 20),
                    side: BorderSide(color: Colors.cyanAccent.withOpacity(0.3)),
                  ),
                ),
              ],
            ),
          ),
          if (scanLogs.isNotEmpty || scanning) ...[
            const SizedBox(height: 32),
            _buildLogConsole(),
          ],
          if (findings.isNotEmpty) ...[
            const SizedBox(height: 32),
            const Row(
              children: [
                Icon(Icons.warning_amber_rounded, color: Colors.orangeAccent, size: 18),
                SizedBox(width: 12),
                Text(
                  "VULNERABILITIES DETECTED",
                  style: TextStyle(fontWeight: FontWeight.w900, letterSpacing: 1.2),
                ),
              ],
            ),
            const SizedBox(height: 16),
            ...findings.map((f) => _buildFindingCard(f)).toList(),
          ] else if (!scanning && summary.contains("completed") && findings.isEmpty) ...[
            const SizedBox(height: 48),
            const Center(
              child: Column(
                children: [
                  Icon(Icons.check_circle_outline, color: Colors.greenAccent, size: 64),
                  SizedBox(height: 16),
                  Text(
                    "NO THREATS DETECTED",
                    style: TextStyle(color: Colors.greenAccent, fontWeight: FontWeight.bold, fontSize: 18),
                  ),
                  Text("Your source code signatures appear secure.", style: TextStyle(color: Colors.white24, fontSize: 12)),
                ],
              ),
            ),
          ],
          const SizedBox(height: 32),
        ],
      ),
    );
  }

  Widget _buildInfoSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(Icons.info_outline, color: Colors.cyanAccent.withOpacity(0.5), size: 16),
            const SizedBox(width: 8),
            const Text(
              "AUDIT OVERVIEW",
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.cyanAccent),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Text(
          "The security scanner performs deep static analysis of your local project files to identify potential high-risk vulnerabilities including hardcoded secrets, leaked API keys, and insecure configuration patterns.",
          style: TextStyle(color: Colors.white.withOpacity(0.5), fontSize: 11, height: 1.5),
        ),
      ],
    );
  }

  Widget _buildLogConsole() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          "AUDIT CONSOLE",
          style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Colors.white38),
        ),
        const SizedBox(height: 8),
        Container(
          height: 150,
          width: double.infinity,
          decoration: BoxDecoration(
            color: Colors.black.withOpacity(0.5),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: Colors.white10),
          ),
          child: Column(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                decoration: const BoxDecoration(
                  color: Colors.white10,
                  borderRadius: BorderRadius.vertical(top: Radius.circular(8)),
                ),
                child: Row(
                  children: [
                    Container(width: 8, height: 8, decoration: const BoxDecoration(color: Colors.red, shape: BoxShape.circle)),
                    const SizedBox(width: 4),
                    Container(width: 8, height: 8, decoration: const BoxDecoration(color: Colors.amber, shape: BoxShape.circle)),
                    const SizedBox(width: 4),
                    Container(width: 8, height: 8, decoration: const BoxDecoration(color: Colors.green, shape: BoxShape.circle)),
                    const Spacer(),
                    const Text("sast-engine-v1.0", style: TextStyle(fontSize: 8, color: Colors.white24)),
                  ],
                ),
              ),
              Expanded(
                child: ListView.builder(
                  controller: _logScrollController,
                  padding: const EdgeInsets.all(12),
                  itemCount: scanLogs.length,
                  itemBuilder: (context, index) {
                    return Padding(
                      padding: const EdgeInsets.symmetric(vertical: 2),
                      child: Text(
                        scanLogs[index],
                        style: const TextStyle(
                          color: Colors.cyanAccent,
                          fontFamily: 'monospace',
                          fontSize: 10,
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildFindingCard(dynamic finding) {
    String file = finding['file'] ?? "Unknown File";
    String issue = finding['issue'] ?? "High Risk Detected";
    String severity = finding['severity'] ?? "HIGH";
    String suggestion = finding['suggestion'] ?? "No automatic resolution available.";
    int line = finding['line'] ?? 0;

    Color color = severity == "CRITICAL" ? Colors.redAccent : Colors.orangeAccent;
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      child: GlassContainer(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Row(
              children: [
                Icon(Icons.warning_amber_rounded, color: color, size: 24),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        issue,
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Colors.white),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        "$file : L$line",
                        style: const TextStyle(color: Colors.white24, fontSize: 10),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: color.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(4),
                    border: Border.all(color: color.withOpacity(0.3)),
                  ),
                  child: Text(
                    severity,
                    style: TextStyle(color: color, fontSize: 10, fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.05),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.white10),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.auto_awesome, color: Colors.cyanAccent, size: 14),
                      const SizedBox(width: 8),
                      Text(
                        "RESOLUTION GUIDE",
                        style: TextStyle(
                          fontSize: 9,
                          fontWeight: FontWeight.bold,
                          color: Colors.cyanAccent.withOpacity(0.8),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    suggestion,
                    style: const TextStyle(fontSize: 10, color: Colors.white70, height: 1.4),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
