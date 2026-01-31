import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'dart:ui';
import '../../main.dart';

class GlobalSettingsPage extends StatefulWidget {
  const GlobalSettingsPage({super.key});

  @override
  State<GlobalSettingsPage> createState() => _GlobalSettingsPageState();
}

class _GlobalSettingsPageState extends State<GlobalSettingsPage> {
  // State
  String _themeMode = "Dark (Cyberpunk)";
  double _animationSpeed = 1.0;
  bool _securityGatesEnabled = true;
  bool _autoRemediationEnabled = false;
  bool _chaosModeEnabled = false;
  bool _systemNotifications = true;
  bool _autoUpdate = false;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _fetchSettings();
  }

  Future<void> _fetchSettings() async {
    try {
      final res = await http.get(Uri.parse('http://127.0.0.1:8000/settings'));
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body);
        if (mounted) {
          setState(() {
            _themeMode = data['theme_mode'] ?? "Dark (Cyberpunk)";
            _animationSpeed = (data['animation_speed'] ?? 1.0).toDouble();
            _securityGatesEnabled = data['security_gates_enabled'] ?? true;
            _autoRemediationEnabled = data['auto_remediation_enabled'] ?? false;
            _chaosModeEnabled = data['chaos_mode_enabled'] ?? false;
            _systemNotifications = data['system_notifications'] ?? true;
            _autoUpdate = data['auto_update'] ?? false;
            _isLoading = false;
          });
        }
      }
    } catch (e) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _saveSettings() async {
    setState(() => _isLoading = true);
    final settings = {
      "theme_mode": _themeMode,
      "animation_speed": _animationSpeed,
      "security_gates_enabled": _securityGatesEnabled,
      "auto_remediation_enabled": _autoRemediationEnabled,
      "chaos_mode_enabled": _chaosModeEnabled,
      "system_notifications": _systemNotifications,
      "auto_update": _autoUpdate,
    };

    try {
      final res = await http.post(
        Uri.parse('http://127.0.0.1:8000/settings'),
        headers: {"Content-Type": "application/json"},
        body: jsonEncode(settings),
      );

      if (res.statusCode == 200 && mounted) {
        if (_themeMode.contains("Light")) {
          themeNotifier.value = ThemeMode.light;
        } else if (_themeMode.contains("Dark")) {
          themeNotifier.value = ThemeMode.dark;
        } else {
          themeNotifier.value = ThemeMode.system;
        }

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Row(
              children: [
                Icon(Icons.check_circle, color: Colors.white, size: 20),
                SizedBox(width: 12),
                Text("Configuration synced to core."),
              ],
            ),
            backgroundColor: const Color(0xFF10B981),
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            margin: const EdgeInsets.all(24),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text("Sync Failed: $e"),
            backgroundColor: const Color(0xFFEF4444),
            behavior: SnackBarBehavior.floating,
            margin: const EdgeInsets.all(24),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator(color: Color(0xFFEF4444)));
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.all(40),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildHeader(),
          const SizedBox(height: 48),
          
          _buildSectionHeader("DEVOPS AUTOMATION", Icons.precision_manufacturing),
          const SizedBox(height: 16),
          _buildGlassCard(
            children: [
              _buildSwitchRow(
                "Security Gates",
                "Block deployment pipelines if Critical or High vulnerabilities are detected.",
                _securityGatesEnabled,
                (v) => setState(() => _securityGatesEnabled = v),
                icon: Icons.shield,
                activeColor: const Color(0xFF10B981),
              ),
              const Divider(color: Colors.white12, height: 32),
              _buildSwitchRow(
                "Auto-Remediation",
                "Allow AI agents to autonomously commit fixes for linter errors.",
                _autoRemediationEnabled,
                (v) => setState(() => _autoRemediationEnabled = v),
                icon: Icons.auto_fix_high,
                activeColor: const Color(0xFF3B82F6),
              ),
              const Divider(color: Colors.white12, height: 32),
              _buildSwitchRow(
                "Chaos Mode",
                "Randomly terminate pods to validate system resilience (Test Only).",
                _chaosModeEnabled,
                (v) => setState(() => _chaosModeEnabled = v),
                icon: Icons.warning_amber_rounded,
                isDangerous: true,
              ),
            ],
          ),

          const SizedBox(height: 40),
          _buildSectionHeader("SYSTEM & EXPERIENCE", Icons.settings_suggest),
          const SizedBox(height: 16),
          _buildGlassCard(
            children: [
               _buildDropdownRow(
                "Theme Mode",
                "Select the active visual theme.",
                _themeMode,
                (v) => setState(() => _themeMode = v!),
                ["Dark (Cyberpunk)", "Light (Minimal)", "System"],
                Icons.palette,
              ),
              const Divider(color: Colors.white12, height: 32),
               _buildSliderRow(
                "Animation Speed",
                "Control the fluidity of UI transitions.",
                _animationSpeed,
                (v) => setState(() => _animationSpeed = v),
                Icons.speed,
              ),
              const Divider(color: Colors.white12, height: 32),
              _buildSwitchRow(
                "System Notifications",
                "Push alerts for build status and security events.",
                _systemNotifications,
                (v) => setState(() => _systemNotifications = v),
                icon: Icons.notifications_active,
              ),
            ],
          ),

          const SizedBox(height: 48),
          Center(
            child: MouseRegion(
              cursor: SystemMouseCursors.click,
              child: GestureDetector(
                onTap: _saveSettings,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 48, vertical: 16),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFFEF4444), Color(0xFFB91C1C)],
                    ),
                    borderRadius: BorderRadius.circular(30),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFFEF4444).withOpacity(0.4),
                        blurRadius: 20,
                        offset: const Offset(0, 8),
                      ),
                    ],
                  ),
                  child: const Text(
                    "APPLY CONFIGURATION",
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 1.5,
                      fontSize: 14,
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 80),
        ],
      ),
    );
  }

  Widget _buildHeader() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          "PLATFORM CONFIGURATION",
          style: TextStyle(
            fontSize: 32,
            fontWeight: FontWeight.w900,
            letterSpacing: 1.5,
            color: Colors.white.withOpacity(0.9),
            height: 1.0,
          ),
        ),
        const SizedBox(height: 12),
        Text(
          "Manage security policies, autonomous agent behaviors, and system-wide preferences.",
          style: TextStyle(
            color: Colors.white.withOpacity(0.5),
            fontSize: 16,
            height: 1.5,
          ),
        ),
      ],
    );
  }

  Widget _buildSectionHeader(String title, IconData icon) {
    return Row(
      children: [
        Icon(icon, color: const Color(0xFFEF4444), size: 20),
        const SizedBox(width: 12),
        Text(
          title,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.bold,
            color: const Color(0xFFEF4444).withOpacity(0.8),
            letterSpacing: 1.5,
          ),
        ),
      ],
    );
  }

  Widget _buildGlassCard({required List<Widget> children}) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(24),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
        child: Container(
          padding: const EdgeInsets.all(32),
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.03),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: Colors.white.withOpacity(0.08)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: children,
          ),
        ),
      ),
    );
  }

  Widget _buildSwitchRow(String title, String subtitle, bool value, Function(bool) onChanged, {required IconData icon, bool isDangerous = false, Color? activeColor}) {
    final color = isDangerous ? const Color(0xFFEF4444) : (activeColor ?? const Color(0xFFEF4444));
    
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: color.withOpacity(0.1),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon, color: color, size: 24),
        ),
        const SizedBox(width: 20),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                subtitle,
                style: TextStyle(
                  fontSize: 13,
                  color: Colors.white.withOpacity(0.5),
                  height: 1.4,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 16),
        Switch(
          value: value,
          activeColor: color,
          onChanged: onChanged,
        ),
      ],
    );
  }

  Widget _buildDropdownRow(String title, String subtitle, String value, Function(String?) onChanged, List<String> items, IconData icon) {
    return Row(
       crossAxisAlignment: CrossAxisAlignment.center,
       children: [
         Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.05),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon, color: Colors.white70, size: 24),
        ),
        const SizedBox(width: 20),
         Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: Colors.white)),
              const SizedBox(height: 4),
              Text(subtitle, style: TextStyle(fontSize: 13, color: Colors.white.withOpacity(0.5))),
            ],
          ),
        ),
         DropdownButton<String>(
          value: value,
          dropdownColor: const Color(0xFF1E1E1E),
          style: const TextStyle(color: Colors.white),
          underline: Container(), // Hide underline
          icon: const Icon(Icons.keyboard_arrow_down, color: Colors.white54),
          onChanged: onChanged,
          items: items.map((e) => DropdownMenuItem(value: e, child: Text(e))).toList(),
        ),
       ],
    );
  }

  Widget _buildSliderRow(String title, String subtitle, double value, Function(double) onChanged, IconData icon) {
    return Row(
      children: [
         Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.05),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon, color: Colors.white70, size: 24),
        ),
        const SizedBox(width: 20),
         Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: Colors.white)),
              const SizedBox(height: 4),
              Text(subtitle, style: TextStyle(fontSize: 13, color: Colors.white.withOpacity(0.5))),
            ],
          ),
        ),
        SizedBox(
          width: 150,
          child: Slider(
            value: value,
            min: 0.5,
            max: 2.0,
            activeColor: const Color(0xFFEF4444),
            inactiveColor: Colors.white10,
            onChanged: onChanged,
          ),
        ),
      ],
    );
  }
}
