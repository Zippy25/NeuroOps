import 'package:flutter/material.dart';
import '../../core/theme/colors.dart';

class PipelineStageCard extends StatelessWidget {
  final String stageName;
  final String status;

  const PipelineStageCard({
    super.key,
    required this.stageName,
    required this.status,
  });

  Color _statusColor() {
    switch (status) {
      case "RUNNING":
        return AppColors.warning;
      case "SUCCESS":
        return AppColors.success;
      case "FAILED":
        return AppColors.danger;
      default:
        return AppColors.textMuted;
    }
  }

  IconData _statusIcon() {
    switch (status) {
      case "RUNNING":
        return Icons.autorenew;
      case "SUCCESS":
        return Icons.check_circle;
      case "FAILED":
        return Icons.error;
      default:
        return Icons.hourglass_empty;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Icon(_statusIcon(), color: _statusColor(), size: 22),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              stageName,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: AppColors.text,
              ),
            ),
          ),
          Text(
            status,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.bold,
              color: _statusColor(),
            ),
          ),
        ],
      ),
    );
  }
}
