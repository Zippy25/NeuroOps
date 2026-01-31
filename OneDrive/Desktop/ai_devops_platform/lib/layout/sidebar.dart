import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'dart:async';
import '../main.dart';

class Sidebar extends StatefulWidget {
  final int selectedIndex;
  final Function(int) onSelect;

  const Sidebar({
    super.key,
    required this.selectedIndex,
    required this.onSelect,
  });

  @override
  State<Sidebar> createState() => _SidebarState();
}

class _SidebarState extends State<Sidebar> with SingleTickerProviderStateMixin {
  String pipelineStatus = "IDLE";
  Timer? _timer;
  late AnimationController _pulseController;

  @override
  void initState() {
    super.initState();
    _fetchStatus();
    _timer = Timer.periodic(const Duration(seconds: 5), (_) => _fetchStatus());

    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 1),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _timer?.cancel();
    _pulseController.dispose();
    super.dispose();
  }

  Future<void> _fetchStatus() async {
    try {
      final res = await http.get(
        Uri.parse('http://127.0.0.1:8000/pipeline-status'),
      );
      if (res.statusCode == 200 && mounted) {
        setState(() => pipelineStatus = jsonDecode(res.body)['status']);
      }
    } catch (e) {}
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 260,
      decoration: BoxDecoration(
        color: Colors.black.withOpacity(0.3),
        border: Border(
          right: BorderSide(color: const Color(0xFFEF4444).withOpacity(0.1)),
        ),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 50),
            // Logo Section
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: const Color(0xFFEF4444).withOpacity(0.1),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: const Color(0xFFEF4444).withOpacity(0.3),
                    ),
                  ),
                  child: const Icon(
                    Icons.bolt,
                    color: Color(0xFFEF4444),
                    size: 28,
                  ),
                ),
                  const SizedBox(width: 12),
                  const Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        "NEUROOPS",
                        style: TextStyle(
                          fontWeight: FontWeight.w900,
                          letterSpacing: 3,
                          fontSize: 18,
                          color: Colors.white,
                        ),
                      ),
                    Text(
                      "AI DEVOPS PRO",
                      style: TextStyle(
                        fontSize: 8,
                        color: Color(0xFFEF4444),
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 40),
            _sectionHeader("SYSTEM CORE"),
            _item("Overview", Icons.grid_view_rounded, 0),
            _item("Command Workspace", Icons.terminal_rounded, 1),

            // Pulsing item for Governance
            _buildSpecialItem(
              "AI Neural Pipelines",
              Icons.hub_rounded,
              2,
              pipelineStatus == "AWAITING_OVERRIDE",
            ),

            _item("Success Predictor", Icons.auto_awesome_rounded, 3),

            const SizedBox(height: 24),
            _sectionHeader("INFRASTRUCTURE"),
            _item("Cloud Monitoring", Icons.analytics_rounded, 4),
            _item("Service Mesh", Icons.lan_rounded, 5),
            _item("Kubernetes Fleet", Icons.window_rounded, 6),

            const SizedBox(height: 24),
            _sectionHeader("SECURITY & OPS"),
            _item("Security Scanner", Icons.shield_moon_rounded, 7),
            _item("Audit Logs", Icons.history_rounded, 8),
            _item("Artifact Hub", Icons.inventory_2_rounded, 9),

            const SizedBox(height: 40),
            _item("About Us", Icons.info_outline, 10),
            _item("Global Settings", Icons.tune_rounded, 11),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  Widget _sectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.only(left: 12, bottom: 12),
      child: Text(
        title,
        style: TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w900,
          color: Colors.white.withOpacity(0.3),
          letterSpacing: 1.5,
        ),
      ),
    );
  }

  Widget _buildSpecialItem(String title, IconData icon, int index, bool pulse) {
    return AnimatedBuilder(
      animation: _pulseController,
      builder: (context, child) {
        Color baseColor = widget.selectedIndex == index
            ? const Color(0xFFEF4444)
            : Colors.white24;
        if (pulse) {
          baseColor = Color.lerp(
            Colors.orangeAccent,
            Colors.redAccent,
            _pulseController.value,
          )!;
        }

        return Container(
          margin: const EdgeInsets.only(bottom: 4),
          child: ListTile(
            dense: true,
            leading: Stack(
              children: [
                Icon(icon, color: baseColor, size: 20),
                if (pulse)
                  Positioned(
                    right: 0,
                    top: 0,
                    child: Container(
                      width: 8,
                      height: 8,
                      decoration: const BoxDecoration(
                        color: Colors.orangeAccent,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
              ],
            ),
            title: Text(
              title,
              style: TextStyle(
                fontSize: 13,
                color: widget.selectedIndex == index || pulse
                    ? Colors.white
                    : Colors.white24,
                fontWeight: widget.selectedIndex == index || pulse
                    ? FontWeight.w700
                    : FontWeight.w400,
              ),
            ),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
            ),
            tileColor: widget.selectedIndex == index
                ? const Color(0xFFEF4444).withOpacity(0.1)
                : (pulse
                      ? Colors.orangeAccent.withOpacity(0.05)
                      : Colors.transparent),
            onTap: () => widget.onSelect(index),
            trailing: pulse
                ? const Text(
                    "ACTION",
                    style: TextStyle(
                      color: Colors.orangeAccent,
                      fontSize: 8,
                      fontWeight: FontWeight.bold,
                    ),
                  )
                : null,
          ),
        );
      },
    );
  }

  Widget _item(String title, IconData icon, int index) {
    return _buildSpecialItem(title, icon, index, false);
  }
}
