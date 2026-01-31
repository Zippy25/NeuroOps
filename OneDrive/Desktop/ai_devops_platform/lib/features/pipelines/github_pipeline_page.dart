import 'package:flutter/material.dart';
import 'github_build_service.dart';

class GitHubPipelinePage extends StatefulWidget {
  const GitHubPipelinePage({super.key});

  @override
  State<GitHubPipelinePage> createState() => _GitHubPipelinePageState();
}

class _GitHubPipelinePageState extends State<GitHubPipelinePage> {
  final controller = TextEditingController();
  String logs = "";
  bool loading = false;

  void triggerBuild() async {
    setState(() {
      loading = true;
      logs = "";
    });

    final result = await GitHubBuildService.triggerBuild(controller.text);

    setState(() {
      logs = result['logs'].join("\n");
      loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("GitHub CI Pipeline")),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              controller: controller,
              decoration: const InputDecoration(
                labelText: "GitHub Repository URL",
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            ElevatedButton(
              onPressed: loading ? null : triggerBuild,
              child: const Text("Trigger Build"),
            ),
            const SizedBox(height: 16),
            const Text(
              "Build Logs",
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: Container(
                padding: const EdgeInsets.all(12),
                color: Colors.black,
                child: SingleChildScrollView(
                  child: Text(
                    logs,
                    style: const TextStyle(
                      color: Colors.greenAccent,
                      fontFamily: 'monospace',
                    ),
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
