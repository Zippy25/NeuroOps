import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import '../features/dashboard/dashboard_page.dart';
import '../features/workspace/project_workspace_page.dart';
import '../features/prediction/build_prediction_page.dart';
import '../features/pipelines/pipeline_page.dart';
import '../features/monitoring/monitoring_page.dart';
import '../features/monitoring/service_mesh_page.dart';
import '../features/monitoring/kubernetes_fleet_page.dart';
import '../features/security/security_scanner_page.dart';
import '../features/security/audit_log_page.dart';
import '../features/security/artifact_hub_page.dart';
import 'sidebar.dart';
import 'topbar.dart';
import '../features/chatbot/help_chatbot.dart';
import '../features/settings/global_settings_page.dart';
import '../features/about/about_us_page.dart';

class MainLayout extends StatefulWidget {
  const MainLayout({super.key});

  @override
  State<MainLayout> createState() => _MainLayoutState();
}

class _MainLayoutState extends State<MainLayout> {
  int _selectedIndex = 0;

  late final List<Widget> _pages;

  @override
  void initState() {
    super.initState();
    _pages = [
      DashboardPage(onSelect: onMenuSelect),
      ProjectWorkspacePage(onNavigate: onAgentNavigate),
      const PipelinePage(),
      const BuildPredictionPage(),
      const MonitoringPage(),
      const ServiceMeshPage(),
      const KubernetesFleetPage(),
      const SecurityScannerPage(),
      const AuditLogPage(),
      const ArtifactHubPage(),
      const AboutUsPage(),
      const GlobalSettingsPage(),
    ];
  }

  void onMenuSelect(int index) {
    setState(() {
      _selectedIndex = index;
    });
  }

  void onAgentNavigate(String target) {
    int newIndex = _selectedIndex;
    switch (target.toLowerCase()) {
      case "dashboard":
        newIndex = 0;
        break;
      case "workspace":
        newIndex = 1;
        break;
      case "pipelines":
        newIndex = 2;
        break;
      case "monitoring":
        newIndex = 4;
        break;
      case "security":
        newIndex = 7;
        break;
      case "audit":
        newIndex = 8;
        break;
      case "artifacts":
        newIndex = 9;
        break;
      case "settings":
        newIndex = 11;
        break;
      case "about":
        newIndex = 10;
        break;
    }
    if (newIndex != _selectedIndex) {
      setState(() => _selectedIndex = newIndex);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          // Dynamic Background (Project Inferno)
          Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Color(0xFF030000),
                  Color(0xFF1A0000),
                  Color(0xFF2D0000),
                ],
              ),
            ),
          ),

          // Main Content
          Row(
            children: [
              Sidebar(selectedIndex: _selectedIndex, onSelect: onMenuSelect),
              Expanded(
                child: Column(
                  children: [
                    TopBar(onNavigate: onAgentNavigate),
                    Expanded(child: _pages[_selectedIndex]),
                    _buildStatusBar(),
                  ],
                ),
              ),
            ],
          ),
          HelpChatbot(onNavigate: onAgentNavigate),
        ],
      ),
    );
  }

  Widget _buildStatusBar() {
    return StreamBuilder<http.Response>(
      stream: Stream.periodic(const Duration(seconds: 15))
          .asyncMap(
            (_) => http.get(
              Uri.parse('http://127.0.0.1:8000/infrastructure/nodes'),
            ),
          )
          .asBroadcastStream(),
      builder: (context, snapshot) {
        String region = "PROD-TAMIL-NADU (CONNECTED)";
        String latency = "8ms";

        if (snapshot.hasData && snapshot.data!.statusCode == 200) {
          try {
            final nodes = jsonDecode(snapshot.data!.body) as List;
            if (nodes.isNotEmpty) {
              final first = nodes.first;
              region =
                  "${first['name'].toUpperCase()} (${first['status'].toUpperCase()})";
              latency = first['latency'];
            }
          } catch (e) {}
        }

        return Container(
          height: 28,
          decoration: BoxDecoration(
            color: Colors.black,
            border: Border(
              top: BorderSide(color: const Color(0xFFEF4444).withOpacity(0.1)),
            ),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            children: [
              const Icon(
                Icons.cloud_done_outlined,
                size: 14,
                color: Colors.greenAccent,
              ),
              const SizedBox(width: 8),
              Text(
                region,
                style: const TextStyle(
                  fontSize: 9,
                  color: Colors.white38,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(width: 24),
              const Icon(Icons.speed, size: 14, color: Colors.white24),
              const SizedBox(width: 8),
              Text(
                "LATENCY: $latency",
                style: const TextStyle(fontSize: 9, color: Colors.white38),
              ),
              const Spacer(),
              const Text(
                "UTF-8",
                style: TextStyle(fontSize: 9, color: Colors.white38),
              ),
              const SizedBox(width: 16),
              const Text(
                "IGNIS ENGINE v2.4.0",
                style: TextStyle(
                  fontSize: 9,
                  color: Color(0xFFEF4444),
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
