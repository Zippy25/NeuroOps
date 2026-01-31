import 'package:flutter/material.dart';
import '../../core/theme/colors.dart';

class OutputConsole extends StatelessWidget {
  final String output;
  final String error;

  const OutputConsole({super.key, required this.output, required this.error});

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              "Output Console",
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 12),
            Container(
              height: 180,
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.black,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: AppColors.border),
              ),
              child: SingleChildScrollView(
                child: Text(
                  error.isNotEmpty ? error : output,
                  style: TextStyle(
                    color: error.isNotEmpty
                        ? AppColors.danger
                        : AppColors.secondary,
                    fontFamily: 'monospace',
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
