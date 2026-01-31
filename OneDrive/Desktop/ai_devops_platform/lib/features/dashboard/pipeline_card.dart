import 'package:flutter/material.dart';
import '../../core/glass_container.dart';

class PipelineCard extends StatelessWidget {
  final String name;
  final String status;
  final Widget? trailing;

  const PipelineCard({
    super.key,
    required this.name,
    required this.status,
    this.trailing,
  });

  Color _statusColor() {
    switch (status.toLowerCase()) {
      case "success":
      case "completed":
        return Colors.greenAccent;
      case "failed":
        return Colors.redAccent;
      case "running":
        return Colors.blueAccent;
      default:
        return Colors.white54;
    }
  }

  @override
  Widget build(BuildContext context) {
    final statusColor = _statusColor();

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      child: GlassContainer(
        padding: const EdgeInsets.all(16),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
                Text(
                  "Last updated: Just now",
                  style: TextStyle(
                    color: Colors.white.withOpacity(0.3),
                    fontSize: 10,
                  ),
                ),
              ],
            ),
            const Spacer(),
            if (trailing != null) ...[trailing!, const SizedBox(width: 16)],
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: statusColor.withOpacity(0.1),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: statusColor.withOpacity(0.3)),
              ),
              child: Text(
                status.toUpperCase(),
                style: TextStyle(
                  color: statusColor,
                  fontWeight: FontWeight.bold,
                  fontSize: 12,
                  letterSpacing: 1,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
