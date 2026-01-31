import 'package:flutter/material.dart';
import '../../core/glass_container.dart';

class PipelineGraph extends StatelessWidget {
  final List<dynamic> steps;

  const PipelineGraph({super.key, required this.steps});

  @override
  Widget build(BuildContext context) {
    if (steps.isEmpty) return const SizedBox.shrink();

    return GlassContainer(
      padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            "NEURAL TOPOLOGY VIEW",
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w900,
              color: Colors.white24,
              letterSpacing: 2,
            ),
          ),
          const SizedBox(height: 20),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: steps.asMap().entries.map((entry) {
              int idx = entry.key;
              var step = entry.value;
              bool isLast = idx == steps.length - 1;

              return Expanded(
                child: Row(
                  children: [
                    // Step Node
                    _buildStepNode(step),
                    // Connector Line
                    if (!isLast)
                      Expanded(child: _buildConnector(step['status'])),
                  ],
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  Widget _buildStepNode(Map<String, dynamic> step) {
    String status = step['status'].toString().toLowerCase();
    Color baseColor = _getStatusColor(status);

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 50,
          height: 50,
          decoration: BoxDecoration(
            color: baseColor.withOpacity(0.1),
            shape: BoxShape.circle, // Mocking a hexagon/neural node
            border: Border.all(color: baseColor.withOpacity(0.5), width: 2),
            boxShadow: [
              BoxShadow(
                color: baseColor.withOpacity(0.2),
                blurRadius: 10,
                spreadRadius: 1,
              ),
            ],
          ),
          child: Center(child: _buildStatusIcon(status)),
        ),
        const SizedBox(height: 12),
        Text(
          step['name'].toString().toUpperCase(),
          style: const TextStyle(
            fontWeight: FontWeight.w900,
            color: Colors.white,
            fontSize: 10,
            letterSpacing: 1,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          step['duration'] > 0 ? "${step['duration']}s" : "PENDING",
          style: TextStyle(
            color: baseColor.withOpacity(0.6),
            fontSize: 9,
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }

  Widget _buildStatusIcon(String status) {
    Color color = _getStatusColor(status);
    IconData icon;
    bool animate = false;

    switch (status) {
      case 'completed':
        icon = Icons.check;
        break;
      case 'running':
        icon = Icons.bolt;
        animate = true;
        break;
      case 'failed':
        icon = Icons.close;
        break;
      default:
        icon = Icons.radio_button_off;
    }

    if (animate) {
      return const Icon(
        Icons.bolt,
        color: Colors.white,
        size: 24,
      ); // Simpler animation for now
    }

    return Icon(icon, color: Colors.white, size: 24);
  }

  Widget _buildConnector(String status) {
    Color color = _getStatusColor(status.toLowerCase());
    return Container(
      height: 2,
      decoration: BoxDecoration(
        gradient: LinearGradient(colors: [color, color.withOpacity(0.1)]),
      ),
    );
  }

  Color _getStatusColor(String status) {
    switch (status.toLowerCase()) {
      case 'completed':
        return Colors.greenAccent;
      case 'running':
        return const Color(0xFFEF4444);
      case 'failed':
        return Colors.redAccent;
      default:
        return Colors.white12;
    }
  }
}
