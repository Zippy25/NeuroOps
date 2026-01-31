import 'dart:async';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:flutter/material.dart';
import '../../core/glass_container.dart';
import '../../core/tutorial_overlay.dart';
import 'stat_card.dart';
import 'pipeline_card.dart';
import 'success_rate_chart.dart';

class DashboardPage extends StatefulWidget {
  final Function(int) onSelect;
  const DashboardPage({super.key, required this.onSelect});

  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> {
  Map<String, dynamic>? metrics;
  Timer? _timer;
  Timer? _pipelineTimer;
  Timer? _reposTimer;

  @override
  void initState() {
    super.initState();
    _fetchMetrics();
    _timer = Timer.periodic(const Duration(seconds: 5), (_) => _fetchMetrics());
    // Poll pipeline status frequently for near-real-time UI updates
    _fetchPipelineStatus();
    _pipelineTimer = Timer.periodic(
      const Duration(seconds: 1),
      (_) => _fetchPipelineStatus(),
    );
    // Poll saved repos to update project count
    _fetchSavedRepos();
    _reposTimer = Timer.periodic(
      const Duration(seconds: 5),
      (_) => _fetchSavedRepos(),
    );
  }

  @override
  void dispose() {
    _timer?.cancel();
    _pipelineTimer?.cancel();
    _reposTimer?.cancel();
    super.dispose();
  }

  Future<void> _fetchMetrics() async {
    try {
      final res = await http.get(Uri.parse('http://127.0.0.1:8000/metrics'));
      if (res.statusCode == 200 && mounted) {
        setState(() => metrics = jsonDecode(res.body));
      }
    } catch (e) {
      print("Metrics fetch error: $e");
    }
  }

  Future<void> _fetchPipelineStatus() async {
    try {
      final res = await http.get(
        Uri.parse('http://127.0.0.1:8000/pipeline-status'),
      );
      if (res.statusCode == 200 && mounted) {
        final data = jsonDecode(res.body);
        final current = metrics ?? {};
        current['last_status'] = data['status'];
        current['active_pipelines'] = (data['status'] == 'RUNNING') ? 1 : 0;
        setState(() => metrics = Map<String, dynamic>.from(current));
      }
    } catch (e) {
      // ignore
    }
  }

  Future<void> _fetchSavedRepos() async {
    try {
      final res = await http.get(
        Uri.parse('http://127.0.0.1:8000/saved-repos'),
      );
      if (res.statusCode == 200 && mounted) {
        final repos = jsonDecode(res.body) as List<dynamic>;
        final current = metrics ?? {};
        current['total_projects'] = repos.length;
        setState(() => metrics = Map<String, dynamic>.from(current));
      }
    } catch (e) {
      // ignore
    }
  }

  void _showDetail(BuildContext context, String title, String detail) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: Colors.transparent,
        contentPadding: EdgeInsets.zero,
        content: GlassContainer(
          width: 400,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  const Icon(Icons.insights, color: Colors.cyanAccent),
                  const SizedBox(width: 8),
                  Text(
                    title,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 18,
                    ),
                  ),
                  const Spacer(),
                  IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
              const Divider(color: Colors.white10),
              const SizedBox(height: 16),
              Text(detail, style: const TextStyle(color: Colors.white70)),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () => Navigator.pop(context),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.cyanAccent,
                    foregroundColor: Colors.black,
                  ),
                  child: const Text("CLOSE"),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Interactive Tutorial
            TutorialOverlay(
              featureName: "Mission Control",
              description:
                  "Your central command hub for monitoring the entire DevOps ecosystem.",
              steps: const [
                TutorialStep(
                  title: "Resource Gauges",
                  description:
                      "The CPU, Memory, and Network gauges show real-time usage of your build runners.",
                ),
                TutorialStep(
                  title: "Stat Cards",
                  description:
                      "Click any stat card (Projects, Pipelines, Success Rate) to see detailed breakdowns.",
                ),
                TutorialStep(
                  title: "Neural Trend Chart",
                  description:
                      "This chart shows a 7-day rolling average of build success probability.",
                ),
                TutorialStep(
                  title: "Deployment Stream",
                  description:
                      "The live feed at the bottom shows successful production deployments in real-time.",
                ),
              ],
            ),
            Row(
              children: [
                const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      "MISSION CONTROL",
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.w900,
                        color: Color(0xFFEF4444),
                        letterSpacing: 2,
                      ),
                    ),
                    Text(
                      "GLOBAL INFRASTRUCTURE MONITORING",
                      style: TextStyle(
                        fontSize: 10,
                        color: Colors.white24,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                IconButton(
                  icon: const Icon(
                    Icons.info_outline,
                    color: Colors.white24,
                    size: 20,
                  ),
                  tooltip: "Dashboard Guide",
                  onPressed: () => _showDetail(
                    context,
                    "Mission Control Center",
                    "This is the central command hub for your DevOps ecosystem. \n\n"
                        "• Real-time Gauges: Monitor the physical resources (CPU/RAM) consumed by your build runners.\n"
                        "• Reliability Score: An AI-predicted metric based on the success rate of the last 50 builds.\n"
                        "• Deployment Stream: A live feed of successful deployments to production environments.",
                  ),
                ),
                const Spacer(),
                Row(
                  children: [
                    ElevatedButton.icon(
                      onPressed: () {},
                      icon: const Icon(Icons.refresh, size: 16),
                      label: const Text(
                        "RESTAGE",
                        style: TextStyle(fontSize: 12),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(
                          0xFFEF4444,
                        ).withOpacity(0.1),
                        foregroundColor: const Color(0xFFEF4444),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    _buildLiveChip(),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 32),

            // ---- NEW: Governance Emergency Banner (Total Clarity) ----
            if (metrics?['governance_banner'] != null)
              Container(
                margin: const EdgeInsets.only(bottom: 24),
                child: GlassContainer(
                  color: Colors.orangeAccent.withOpacity(0.15),
                  border: Border.all(color: Colors.orangeAccent),
                  padding: const EdgeInsets.all(24),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.warning_amber_rounded,
                        color: Colors.orangeAccent,
                        size: 32,
                      ),
                      const SizedBox(width: 20),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              metrics!['governance_banner']['title'],
                              style: const TextStyle(
                                fontWeight: FontWeight.w900,
                                color: Colors.orangeAccent,
                                fontSize: 16,
                                letterSpacing: 1,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              metrics!['governance_banner']['message'],
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 13,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 20),
                      Column(
                        children: [
                          ElevatedButton.icon(
                            onPressed: () =>
                                widget.onSelect(2), // Navigate to Pipelines
                            icon: const Icon(Icons.open_in_new, size: 16),
                            label: const Text("OPEN CONSOLE"),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.orangeAccent,
                              foregroundColor: Colors.black,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 12,
                              ),
                            ),
                          ),
                          const SizedBox(height: 8),
                          TextButton(
                            onPressed: () async {
                              await http.post(
                                Uri.parse(
                                  'http://127.0.0.1:8000/pipeline/action',
                                ),
                                headers: {'Content-Type': 'application/json'},
                                body: jsonEncode({'action': 'APPROVE'}),
                              );
                              _fetchMetrics(); // Refresh dashboard
                            },
                            child: const Text(
                              "DIRECT APPROVE",
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 10,
                                decoration: TextDecoration.underline,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),

            // ---- Human Intelligence Briefing (Total Clarity) ----
            if (metrics?['briefing'] != null)
              Container(
                margin: const EdgeInsets.only(bottom: 32),
                child: GlassContainer(
                  color: Colors.cyanAccent.withOpacity(0.05),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 16,
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.bolt_rounded,
                        color: Colors.cyanAccent,
                        size: 24,
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              "HUMAN INTELLIGENCE BRIEFING",
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                                color: Colors.cyanAccent,
                                letterSpacing: 1.5,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              metrics!['briefing'],
                              style: const TextStyle(
                                color: Colors.white70,
                                fontSize: 13,
                                height: 1.4,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),

            // ---- Specialized Usage Gauges ----
            Row(
              children: [
                Expanded(
                  child: _buildUsageGauge(
                    "CPU COMPUTE",
                    metrics?['cpu_used'] ?? "18%",
                    const Color(0xFFEF4444),
                    "High CPU usage may indicate inefficient build scripts or parallel job saturation.",
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: _buildUsageGauge(
                    "NEURAL MEMORY",
                    metrics?['memory_used'] ?? "1.1Gi",
                    const Color(0xFFF43F5E),
                    "Memory footprint of the active Docker containers running your pipelines.",
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: _buildUsageGauge(
                    "NETWORK IO",
                    "420 Mbps",
                    const Color(0xFFFDA4AF),
                    "Real-time bandwidth usage for artifact upload/download.",
                  ),
                ),
              ],
            ),
            const SizedBox(height: 32),

            // ---- Stats Grid ----
            Wrap(
              spacing: 16,
              runSpacing: 16,
              children: [
                StatCard(
                  title: "Total Projects",
                  value: metrics?['total_projects']?.toString() ?? "0",
                  icon: Icons.folder,
                  color: const Color(0xFFEF4444),
                  onTap: () => _showDetail(
                    context,
                    "Projects Details",
                    "Total active integrated repositories in the workspace.",
                  ),
                ),
                StatCard(
                  title: "Active Pipelines",
                  value: metrics?['active_pipelines']?.toString() ?? "0",
                  icon: Icons.timeline,
                  color: const Color(0xFFEF4444),
                  onTap: () => _showDetail(
                    context,
                    "Pipeline Status",
                    "Current running background jobs awaiting completion.",
                  ),
                ),
                StatCard(
                  title: "System Success",
                  value: "${metrics?['success_rate'] ?? '0'}%",
                  icon: Icons.bolt,
                  color: const Color(0xFFEF4444),
                  onTap: () => _showDetail(
                    context,
                    "Reliability Score",
                    "The probability of a build passing based on historical data.",
                  ),
                ),
                StatCard(
                  title: "Cloud Regions",
                  value: metrics?['cloud_regions_count']?.toString() ?? "2",
                  icon: Icons.public,
                  color: const Color(0xFFEF4444),
                  onTap: () => _showDetail(
                    context,
                    "Clouds",
                    "Distributed deployment nodes across AWS, GCP, and Azure.",
                  ),
                ),
              ],
            ),

            const SizedBox(height: 32),

            // ---- NEW: Global Infrastructure Map Section ----
            Row(
              children: [
                Container(
                  width: 4,
                  height: 16,
                  decoration: BoxDecoration(
                    color: Colors.cyanAccent,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                const SizedBox(width: 12),
                const Text(
                  "GLOBAL INFRASTRUCTURE MAP",
                  style: TextStyle(
                    fontWeight: FontWeight.w900,
                    fontSize: 13,
                    color: Colors.white24,
                    letterSpacing: 1.5,
                  ),
                ),
                const Spacer(),
                const Text(
                  "LIVE REGION STATUS",
                  style: TextStyle(
                    fontSize: 10,
                    color: Colors.white24,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            if (metrics?['cloud_regions'] != null)
              Wrap(
                spacing: 16,
                runSpacing: 16,
                children: (metrics!['cloud_regions'] as List)
                    .map((region) => _buildRegionCard(region))
                    .toList(),
              ),

            const SizedBox(height: 32),

            // ---- Chart Section ----
            if (metrics?['history'] != null) ...[
              Row(
                children: [
                  Container(
                    width: 4,
                    height: 16,
                    decoration: BoxDecoration(
                      color: const Color(0xFFEF4444),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  const SizedBox(width: 12),
                  const Text(
                    "NEURAL TREND ANALYSIS",
                    style: TextStyle(
                      fontWeight: FontWeight.w900,
                      fontSize: 13,
                      color: Colors.white24,
                      letterSpacing: 1.5,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Tooltip(
                    message:
                        "A rolling 7-day average of build stability based on system activity.",
                    child: Icon(
                      Icons.help_outline,
                      size: 14,
                      color: Colors.white10,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              GlassContainer(
                child: SuccessRateChart(data: metrics!['history']),
              ),
              const SizedBox(height: 32),
            ],

            Row(
              children: [
                const Icon(
                  Icons.rocket_launch,
                  color: Color(0xFFEF4444),
                  size: 18,
                ),
                const SizedBox(width: 8),
                const Text(
                  "LIVE DEPLOYMENT STREAM",
                  style: TextStyle(
                    fontWeight: FontWeight.w900,
                    fontSize: 16,
                    color: Colors.white,
                    letterSpacing: 1,
                  ),
                ),
                const Spacer(),
                const Text(
                  "STABLE OOPS",
                  style: TextStyle(
                    fontSize: 10,
                    color: Colors.white24,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // ---- Successful Builds (Dynamic) ----
            if (metrics?['deployments'] != null) ...[
              ...(metrics!['deployments'] as List)
                  .map(
                    (d) => PipelineCard(
                      name: d['name'],
                      status: d['status'],
                      trailing: Text(
                        d['time'] ?? "",
                        style: const TextStyle(
                          color: Colors.white24,
                          fontSize: 10,
                        ),
                      ),
                    ),
                  )
                  .toList(),
            ] else ...[
              const PipelineCard(
                name: "frontend-prod-ingress",
                status: "Success",
              ),
              const PipelineCard(name: "auth-gateway-proxy", status: "Success"),
              const PipelineCard(name: "nexus-agent-brain", status: "Success"),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildRegionCard(dynamic region) {
    Color statusColor = region['status'] == "Optimal"
        ? Colors.greenAccent
        : Colors.orangeAccent;

    return GlassContainer(
      width: 280,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.cloud_queue, size: 16, color: statusColor),
              const SizedBox(width: 8),
              Text(
                region['provider'],
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 10,
                  color: Colors.cyanAccent,
                ),
              ),
              const Spacer(),
              Text(
                region['latency'],
                style: const TextStyle(fontSize: 10, color: Colors.white24),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            region['name'],
            style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 14),
          ),
          const SizedBox(height: 4),
          Text(
            region['id'].toUpperCase(),
            style: const TextStyle(
              fontSize: 9,
              color: Colors.white38,
              letterSpacing: 1,
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Container(
                width: 6,
                height: 6,
                decoration: BoxDecoration(
                  color: statusColor,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 8),
              Text(
                region['status'].toUpperCase(),
                style: TextStyle(
                  color: statusColor,
                  fontSize: 9,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 1,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildUsageGauge(
    String label,
    String value,
    Color color,
    String tooltip,
  ) {
    return GlassContainer(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                label,
                style: const TextStyle(
                  fontSize: 10,
                  color: Colors.white38,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 1,
                ),
              ),
              const Spacer(),
              Tooltip(
                message: tooltip,
                child: const Icon(
                  Icons.info_outline,
                  size: 12,
                  color: Colors.white24,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Text(
                value,
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w900,
                  color: Colors.white,
                ),
              ),
              const Spacer(),
              Icon(Icons.arrow_upward, size: 14, color: color),
            ],
          ),
          const SizedBox(height: 12),
          LinearProgressIndicator(
            value: 0.65,
            backgroundColor: color.withOpacity(0.1),
            color: color,
            minHeight: 4,
          ),
        ],
      ),
    );
  }

  Widget _buildLiveChip() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.greenAccent.withOpacity(0.1),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.greenAccent.withOpacity(0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: const BoxDecoration(
              color: Colors.greenAccent,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 8),
          const Text(
            "SERVER LIVE",
            style: TextStyle(
              color: Colors.greenAccent,
              fontSize: 10,
              fontWeight: FontWeight.bold,
              letterSpacing: 1,
            ),
          ),
        ],
      ),
    );
  }
}
