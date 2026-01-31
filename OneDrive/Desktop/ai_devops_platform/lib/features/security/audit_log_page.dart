import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import '../../core/glass_container.dart';
import '../../core/feature_guide_card.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';

class AuditLogPage extends StatefulWidget {
  const AuditLogPage({super.key});

  @override
  State<AuditLogPage> createState() => _AuditLogPageState();
}

class _AuditLogPageState extends State<AuditLogPage> {
  final List<Map<String, dynamic>> logs = [
    {
      "type": "AUTH",
      "user": "admin@nexus.ai",
      "action": "LOGIN SUCCESS",
      "time": "2 mins ago",
    },
    {
      "type": "PIPELINE",
      "user": "siva.dev",
      "action": "TRIGGER BUILD #902",
      "time": "4 mins ago",
    },
    {
      "type": "SECURITY",
      "user": "system",
      "action": "BLOCKED IP 192.168.x.x",
      "time": "12 mins ago",
    },
    {
      "type": "GIT",
      "user": "bot",
      "action": "PR MERGE #88",
      "time": "1 hour ago",
    },
  ];

  List<String> securityScanLogs = [];
  bool loadingSecurityLogs = false;
  String? securityLogsError;

  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _startLiveStream();
    _loadSecurityScanLogs();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _loadSecurityScanLogs() async {
    setState(() {
      loadingSecurityLogs = true;
      securityLogsError = null;
    });
    try {
      final res = await http.get(Uri.parse('http://127.0.0.1:8000/scan-security')).timeout(const Duration(seconds: 30));
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body);
        setState(() {
          securityScanLogs = List<String>.from(data['logs'] ?? []);
          // Add security scan event to main logs
          if (securityScanLogs.isNotEmpty) {
            logs.insert(0, {
              "type": "SECURITY",
              "user": "sast-engine",
              "action": "SECURITY SCAN COMPLETED - ${data['findings']?.length ?? 0} findings",
              "time": "Just now",
            });
          }
        });
      } else {
        setState(() {
          securityLogsError = "Backend returned HTTP ${res.statusCode}";
        });
      }
    } catch (e) {
      setState(() {
        securityLogsError = "Cannot connect to backend. Ensure it's running on port 8000.";
      });
    } finally {
      setState(() => loadingSecurityLogs = false);
    }
  }

  void _startLiveStream() {
    _timer = Timer.periodic(const Duration(seconds: 4), (timer) {
      if (mounted) {
        setState(() {
          final newLog = _generateRandomLog();
          logs.insert(0, newLog);
          if (logs.length > 50) logs.removeLast();
        });
      }
    });
  }

  Map<String, dynamic> _generateRandomLog() {
    final actions = [
      {
        "type": "PIPELINE",
        "action": "ARTIFACT UPLOADED",
        "user": "build-runner",
      },
      {"type": "AUTH", "action": "TOKEN REFRESH", "user": "admin@nexus.ai"},
      {"type": "K8S", "action": "POD SCALING UP", "user": "cluster-autoscaler"},
      {"type": "GIT", "action": "COMMIT RECEIVED", "user": "siva.dev"},
    ];
    final random = Random();
    final item = actions[random.nextInt(actions.length)];
    return {
      "type": item['type'],
      "user": item['user'],
      "action": item['action'],
      "time": "Just now",
    };
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      physics: const BouncingScrollPhysics(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    "SYSTEM COMPLIANCE LOGS",
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w900,
                      color: Color(0xFFEF4444),
                      letterSpacing: 1.5,
                    ),
                  ),
                  Text(
                    "IMMUTABLE AUDIT TRAIL RECORDING",
                    style: TextStyle(
                      fontSize: 10,
                      color: Colors.white24,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: Colors.greenAccent.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: Colors.greenAccent.withOpacity(0.3),
                  ),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 6,
                      height: 6,
                      decoration: const BoxDecoration(
                        color: Colors.greenAccent,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 8),
                    const Text(
                      "LIVE STREAM",
                      style: TextStyle(
                        color: Colors.greenAccent,
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),

          FeatureGuideCard(
            title: "Immutable Event Ledger",
            description:
                "A tamper-proof record of every interaction within the platform. Essential for SOC2 and ISO compliance.",
            ciCdContext:
                "Tracks who deployed what and when, ensuring total accountability for production changes.",
          ),

          if (securityScanLogs.isNotEmpty || loadingSecurityLogs || securityLogsError != null) ...[
            const SizedBox(height: 32),
            Row(
              children: [
                const Icon(Icons.security, color: Colors.orangeAccent, size: 16),
                const SizedBox(width: 8),
                const Text(
                  "SECURITY SCAN AUDIT TRAIL",
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: Colors.orangeAccent,
                    letterSpacing: 1.2,
                  ),
                ),
                const Spacer(),
                if (!loadingSecurityLogs)
                  IconButton(
                    icon: const Icon(Icons.refresh, size: 16),
                    color: Colors.orangeAccent,
                    onPressed: _loadSecurityScanLogs,
                    tooltip: "Refresh security scan logs",
                  ),
              ],
            ),
            const SizedBox(height: 12),
            GlassContainer(
              padding: const EdgeInsets.all(16),
              child: loadingSecurityLogs
                  ? const Center(
                      child: Padding(
                        padding: EdgeInsets.all(24.0),
                        child: CircularProgressIndicator(color: Colors.orangeAccent),
                      ),
                    )
                  : securityLogsError != null
                      ? Column(
                          children: [
                            const Icon(Icons.error_outline, color: Colors.redAccent, size: 32),
                            const SizedBox(height: 12),
                            Text(
                              securityLogsError!,
                              textAlign: TextAlign.center,
                              style: const TextStyle(color: Colors.redAccent, fontSize: 12),
                            ),
                            const SizedBox(height: 16),
                            ElevatedButton.icon(
                              onPressed: _loadSecurityScanLogs,
                              icon: const Icon(Icons.refresh, size: 16),
                              label: const Text("RETRY"),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.orangeAccent.withOpacity(0.2),
                                foregroundColor: Colors.orangeAccent,
                              ),
                            ),
                          ],
                        )
                      : Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            ...securityScanLogs.take(10).map((log) => Padding(
                              padding: const EdgeInsets.symmetric(vertical: 4),
                              child: Text(
                                log,
                                style: const TextStyle(
                                  fontSize: 10,
                                  color: Colors.white70,
                                  fontFamily: 'monospace',
                                ),
                              ),
                            )),
                            if (securityScanLogs.length > 10)
                              Padding(
                                padding: const EdgeInsets.only(top: 8),
                                child: Text(
                                  "... and ${securityScanLogs.length - 10} more log entries",
                                  style: const TextStyle(
                                    fontSize: 9,
                                    color: Colors.white38,
                                    fontStyle: FontStyle.italic,
                                  ),
                                ),
                              ),
                          ],
                        ),
            ),
          ],

          const SizedBox(height: 24),
          const Text(
            "LIVE SYSTEM EVENTS",
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.bold,
              color: Colors.cyanAccent,
              letterSpacing: 1.2,
            ),
          ),
          const SizedBox(height: 12),

          ListView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: logs.length,
            itemBuilder: (context, index) {
              final log = logs[index];
              return AnimatedContainer(
                duration: const Duration(milliseconds: 500),
                margin: const EdgeInsets.only(bottom: 12),
                child: GlassContainer(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 80,
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.05),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text(
                          log['type'],
                          style: const TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                            color: Colors.cyanAccent,
                          ),
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              log['action'],
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 13,
                                color: Colors.white,
                              ),
                            ),
                            Text(
                              log['user'],
                              style: const TextStyle(
                                fontSize: 11,
                                color: Colors.white38,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Text(
                        log['time'],
                        style: const TextStyle(
                          fontSize: 11,
                          color: Colors.white24,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}
