import 'package:flutter/material.dart';
import '../core/theme/colors.dart';
import '../main.dart'; // To access themeNotifier

import 'package:http/http.dart' as http;
import 'dart:convert';
import 'dart:async';

class TopBar extends StatefulWidget {
  final Function(String) onNavigate;

  const TopBar({super.key, required this.onNavigate});

  @override
  State<TopBar> createState() => _TopBarState();
}

class _TopBarState extends State<TopBar> {
  String _buildStatus = "UNKNOWN";
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _fetchStatus();
    _timer = Timer.periodic(const Duration(seconds: 10), (_) => _fetchStatus());
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _fetchStatus() async {
    try {
      final res = await http.get(Uri.parse('http://127.0.0.1:8000/pipeline-status'));
      if (res.statusCode == 200 && mounted) {
        final status = jsonDecode(res.body)['status'];
        if (_buildStatus != status) {
          setState(() => _buildStatus = status);
        }
      } else {
        debugPrint("TopBar Fetch Error: ${res.statusCode}");
      }
    } catch (e) {
       debugPrint("TopBar Fetch Exception: $e");
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    
    Color badgeColor = Colors.white54;
    if (_buildStatus == "SUCCESS") badgeColor = const Color(0xFF10B981); // Emerald
    if (_buildStatus == "FAILED") badgeColor = const Color(0xFFEF4444); // Red
    if (_buildStatus == "RUNNING") badgeColor = const Color(0xFF3B82F6); // Blue
    if (_buildStatus == "IDLE") badgeColor = Colors.amber; // Amber for Idle/Ready

    return Container(
      height: 75,
      padding: const EdgeInsets.symmetric(horizontal: 24),
      decoration: BoxDecoration(
        color: Colors.black.withOpacity(0.2),
        border: Border(
          bottom: BorderSide(color: const Color(0xFFEF4444).withOpacity(0.1)),
        ),
      ),
      child: Row(
        children: [
          const Icon(Icons.security, color: Color(0xFFEF4444), size: 20),
          const SizedBox(width: 12),
          const Text(
            "CORE REGION: TAMIL NADU",
            style: TextStyle(
              fontSize: 10,
              color: Colors.white24,
              fontWeight: FontWeight.bold,
              letterSpacing: 1,
            ),
          ),
          const SizedBox(width: 24),
          // Search Command Palette
          GestureDetector(
            onTap: () => _showCommandPalette(context),
            child: Container(
              width: 400,
              height: 40,
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.03),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.white.withOpacity(0.05)),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: [
                  const Icon(Icons.search, size: 18, color: Colors.white24),
                  const SizedBox(width: 12),
                  const Text(
                    "Quick Search (CMD+K)",
                    style: TextStyle(color: Colors.white24, fontSize: 13),
                  ),
                  const Spacer(),
                  Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.05),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: const Text(
                      "/",
                      style: TextStyle(color: Colors.white24, fontSize: 10),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const Spacer(),
          // System Pulse
          const Icon(
            Icons.radio_button_checked,
            size: 12,
            color: Color(0xFFEF4444),
          ),
          const SizedBox(width: 8),
          const Text(
            "SYSTEM PULSE: NOMINAL",
            style: TextStyle(
              fontSize: 10,
              color: Color(0xFFEF4444),
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(width: 24),
          IconButton(
            icon: Badge(
              backgroundColor: badgeColor,
              smallSize: 8,
              child: Icon(
                Icons.notifications_none_outlined,
                color: _buildStatus == "UNKNOWN" ? Colors.white54 : badgeColor,
              ),
            ),
            onPressed: () => _showNotificationPanel(context),
          ),
          const SizedBox(width: 12),
          IconButton(
            icon: Icon(
              isDark ? Icons.light_mode_outlined : Icons.dark_mode_outlined,
              color: Colors.white54,
            ),
            onPressed: () {
              themeNotifier.value = isDark ? ThemeMode.light : ThemeMode.dark;
            },
          ),
          const SizedBox(width: 12),
          PopupMenuButton<String>(
            onSelected: (value) {
              if (value == 'logout') {
                authNotifier.value = false;
              } else if (value == 'settings') {
                widget.onNavigate('settings');
              }
            },
            offset: const Offset(0, 50),
            color: const Color(0xFF1A0000),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
              side: BorderSide(color: const Color(0xFFEF4444).withOpacity(0.2)),
            ),
            child: Container(
              padding: const EdgeInsets.all(2),
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(
                  colors: [Color(0xFFEF4444), Color(0xFFB91C1C)],
                ),
              ),
              child: CircleAvatar(
                radius: 16,
                backgroundColor: Colors.black,
                child: const Icon(Icons.person, size: 18, color: Colors.white),
              ),
            ),
            itemBuilder: (context) => [
              const PopupMenuItem(
                value: 'settings',
                child: Row(
                  children: [
                    Icon(Icons.person_outline, size: 20),
                    SizedBox(width: 8),
                    Text("Super Admin"),
                  ],
                ),
              ),
              const PopupMenuItem(
                value: 'logout',
                child: Row(
                  children: [
                    Icon(Icons.logout, size: 20, color: Color(0xFFEF4444)),
                    SizedBox(width: 8),
                    Text(
                      "Terminate Session",
                      style: TextStyle(color: Color(0xFFEF4444)),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  void _showCommandPalette(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => _CommandPaletteDialog(onNavigate: widget.onNavigate),
    );
  }

  void _showNotificationPanel(BuildContext context) {
    showDialog(
      context: context,
      barrierColor: Colors.transparent, // Non-blocking feel
      builder: (context) => Stack(
        children: [
          Positioned(
            top: 70,
            right: 80,
            child: Material(
              color: Colors.transparent,
              child: Container(
                width: 320,
                decoration: BoxDecoration(
                  color: const Color(0xFF1E293B),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.white24),
                  boxShadow: [
                    BoxShadow(color: Colors.black.withOpacity(0.5), blurRadius: 20, spreadRadius: 5),
                  ],
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: const BoxDecoration(
                        border: Border(bottom: BorderSide(color: Colors.white10)),
                      ),
                      child: const Row(
                        children: [
                          Icon(Icons.notifications_active, color: Colors.white, size: 16),
                          SizedBox(width: 8),
                          Text("Active Notifications", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                        ],
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.all(16),
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: _getStatusColor().withOpacity(0.1),
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              _buildStatus == "RUNNING" ? Icons.sync : Icons.circle,
                              color: _getStatusColor(),
                              size: 20,
                            ),
                          ),
                          const SizedBox(width: 16),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                "System Status",
                                style: TextStyle(color: Colors.white.withOpacity(0.5), fontSize: 10),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                _buildStatus,
                                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    if (_buildStatus == "RUNNING")
                      const Padding(
                        padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                        child: LinearProgressIndicator(
                          backgroundColor: Colors.white10,
                          color: Color(0xFF3B82F6),
                        ),
                      ),
                    const SizedBox(height: 8),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Color _getStatusColor() {
    if (_buildStatus == "SUCCESS") return const Color(0xFF10B981);
    if (_buildStatus == "FAILED") return const Color(0xFFEF4444);
    if (_buildStatus == "RUNNING") return const Color(0xFF3B82F6);
    return Colors.amber;
  }
}

class _CommandPaletteDialog extends StatefulWidget {
  final Function(String) onNavigate;
  const _CommandPaletteDialog({required this.onNavigate});

  @override
  State<_CommandPaletteDialog> createState() => _CommandPaletteDialogState();
}

class _CommandPaletteDialogState extends State<_CommandPaletteDialog> {
  final List<Map<String, dynamic>> _commands = [
    {'title': 'Go to Dashboard', 'icon': Icons.grid_view, 'action': 'dashboard'},
    {'title': 'Open Workspace', 'icon': Icons.terminal, 'action': 'workspace'},
    {'title': 'Manage Pipelines', 'icon': Icons.hub, 'action': 'pipelines'},
    {'title': 'View Cloud Monitoring', 'icon': Icons.analytics, 'action': 'monitoring'},
    {'title': 'Security Scanner', 'icon': Icons.shield, 'action': 'security'},
    {'title': 'Artifact Hub', 'icon': Icons.inventory_2, 'action': 'artifacts'},
    {'title': 'Global Settings', 'icon': Icons.tune, 'action': 'settings'},
  ];
  String _query = "";

  @override
  Widget build(BuildContext context) {
    // Only show results if query is not empty
    final filtered = _query.isEmpty 
        ? <Map<String, dynamic>>[] 
        : _commands
            .where((cmd) => cmd['title'].toString().toLowerCase().contains(_query.toLowerCase()))
            .toList();

    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.only(top: 100, left: 200, right: 200),
      alignment: Alignment.topCenter,
      child: Container(
        height: 400,
        decoration: BoxDecoration(
          color: const Color(0xFF1E1E1E),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.white24),
          boxShadow: [
            BoxShadow(color: Colors.black.withOpacity(0.5), blurRadius: 20, spreadRadius: 5),
          ],
        ),
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(12),
              child: TextField(
                autofocus: true,
                style: const TextStyle(color: Colors.white, fontSize: 16),
                decoration: const InputDecoration(
                  prefixIcon: Icon(Icons.search, color: Colors.white54),
                  hintText: "Type to search...",
                  hintStyle: TextStyle(color: Colors.white24),
                  border: InputBorder.none,
                ),
                onChanged: (val) => setState(() => _query = val),
              ),
            ),
            const Divider(height: 1, color: Colors.white10),
            
            if (filtered.isEmpty && _query.isNotEmpty)
               const Padding(
                 padding: EdgeInsets.all(20),
                 child: Text("No commands found.", style: TextStyle(color: Colors.white24)),
               )
            else if (filtered.isEmpty && _query.isEmpty)
               const Expanded(
                 child: Center(
                   child: Column(
                     mainAxisAlignment: MainAxisAlignment.center,
                     children: [
                       Icon(Icons.keyboard_command_key, size: 48, color: Colors.white10),
                       SizedBox(height: 12),
                       Text("Type to find commands", style: TextStyle(color: Colors.white24)),
                     ],
                   ),
                 ),
               )
            else
              Expanded(
                child: ListView.builder(
                  itemCount: filtered.length,
                  itemBuilder: (context, index) {
                    final item = filtered[index];
                    return ListTile(
                      leading: Icon(item['icon'], color: Colors.white70, size: 20),
                      title: Text(item['title'], style: const TextStyle(color: Colors.white)),
                      hoverColor: Colors.white.withOpacity(0.1),
                      onTap: () {
                        widget.onNavigate(item['action']);
                        Navigator.pop(context);
                      },
                    );
                  },
                ),
              ),

            const Padding(
              padding: EdgeInsets.all(8.0),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                   Text("ESC to close", style: TextStyle(color: Colors.white24, fontSize: 10)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
