import 'package:flutter/material.dart';

class RunButton extends StatelessWidget {
  final bool loading;
  final VoidCallback onRun;

  const RunButton({super.key, required this.loading, required this.onRun});

  @override
  Widget build(BuildContext context) {
    return ElevatedButton.icon(
      onPressed: loading ? null : onRun,
      icon: const Icon(Icons.play_arrow),
      label: Text(loading ? "Running..." : "Run Code"),
    );
  }
}
