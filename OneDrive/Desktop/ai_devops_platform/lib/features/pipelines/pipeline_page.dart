import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import '../../core/glass_container.dart';
import '../../core/tutorial_overlay.dart';
import 'pipeline_service.dart';
import 'pipeline_graph.dart';

class PipelinePage extends StatefulWidget {
  const PipelinePage({super.key});

  @override
  State<PipelinePage> createState() => _PipelinePageState();
}

class _PipelinePageState extends State<PipelinePage> {
  final TextEditingController _repoController = TextEditingController();
  final TextEditingController _branchController = TextEditingController(
    text: "main",
  );
  final TextEditingController _emailController = TextEditingController();
  String status = "IDLE";
  List<String> logs = [];
  List<dynamic> steps = [];
  Timer? _pollingTimer;
  bool isTriggering = false;
  final ScrollController _scrollController = ScrollController();
  List<dynamic> savedRepos = [];
  bool isTestingEmail = false;

  @override
  void initState() {
    super.initState();
    _fetchSavedRepos();
  }

  @override
  void dispose() {
    _pollingTimer?.cancel();
    _repoController.dispose();
    _branchController.dispose();
    _emailController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Map? suggestedFix;
  String? errorDetails;

  void pollStatus() {
    _pollingTimer?.cancel();
    _pollingTimer = Timer.periodic(const Duration(seconds: 1), (timer) async {
      try {
        final data = await PipelineService.status();
        if (mounted) {
          setState(() {
            status = data['status'];
            logs = List<String>.from(data['logs'] ?? []);
            steps = List<dynamic>.from(data['steps'] ?? []);
            suggestedFix = data['suggested_fix'];
            errorDetails = data['error_details'];
          });
          if (_scrollController.hasClients) {
            _scrollController.jumpTo(
              _scrollController.position.maxScrollExtent,
            );
          }
          if (status == "COMPLETED" || status == "FAILED") {
            timer.cancel();
          }
        }
      } catch (e) {
        print("Polling error: $e");
      }
    });
  }

  void _openFixDialog() async {
    try {
      final st = await PipelineService.status();
      if (st['status'] != 'AWAITING_OVERRIDE') return;
      final repoUrl = st['current_repo'] ?? st['repo_url'] ?? '';
      final files = st['error_files'] ?? [];

      showDialog(
        context: context,
        builder: (context) => AlertDialog(
          backgroundColor: const Color(0xFF0F172A),
          title: const Text(
            'Pipeline requires operator fix',
            style: TextStyle(color: Colors.white),
          ),
          content: SizedBox(
            width: double.maxFinite,
            child: files.isEmpty
                ? const Text(
                    'No file info available',
                    style: TextStyle(color: Colors.white60),
                  )
                : ListView.builder(
                    shrinkWrap: true,
                    itemCount: files.length,
                    itemBuilder: (context, idx) {
                      final f = files[idx];
                      final filename =
                          f['file'] ?? f['path']?.split('\\').last ?? f['path'];
                      return ListTile(
                        title: Text(
                          filename,
                          style: const TextStyle(color: Colors.white),
                        ),
                        subtitle: Text(
                          f['error'] ?? '',
                          style: const TextStyle(
                            color: Colors.white54,
                            fontSize: 12,
                          ),
                        ),
                        trailing: TextButton(
                          onPressed: () async {
                            Navigator.of(context).pop();
                            await _editAndApplyFix(repoUrl, filename);
                          },
                          child: const Text(
                            'Edit & Apply',
                            style: TextStyle(color: Colors.cyanAccent),
                          ),
                        ),
                      );
                    },
                  ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text(
                'Close',
                style: TextStyle(color: Colors.white70),
              ),
            ),
          ],
        ),
      );
    } catch (e) {
      print('Error opening fix dialog: $e');
    }
  }

  Future<void> _editAndApplyFix(String repoUrl, String filename) async {
    final repoName = repoUrl.split('/').last;
    try {
      final res = await http.get(
        Uri.parse('http://127.0.0.1:8000/repo/$repoName/file?path=$filename'),
      );
      final body = jsonDecode(res.body);
      final content = body['content'] ?? '';

      final controller = TextEditingController(text: content);
      await showDialog(
        context: context,
        builder: (context) => AlertDialog(
          backgroundColor: const Color(0xFF0F172A),
          title: Text(
            'Edit $filename',
            style: const TextStyle(color: Colors.white),
          ),
          content: SizedBox(
            width: double.maxFinite,
            child: TextField(
              controller: controller,
              maxLines: 20,
              style: const TextStyle(color: Colors.white),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text(
                'Cancel',
                style: TextStyle(color: Colors.white70),
              ),
            ),
            TextButton(
              onPressed: () async {
                final newContent = controller.text;
                Navigator.pop(context);
                final applyRes = await http.post(
                  Uri.parse('http://127.0.0.1:8000/pipeline/apply-fix'),
                  headers: {'Content-Type': 'application/json'},
                  body: jsonEncode({
                    'repo_url': repoUrl,
                    'file': filename,
                    'content': newContent,
                  }),
                );
                final data = jsonDecode(applyRes.body);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text(data['message'] ?? 'Applied fix')),
                );
                // resume polling
                pollStatus();
              },
              child: const Text(
                'Apply Fix',
                style: TextStyle(color: Colors.cyanAccent),
              ),
            ),
          ],
        ),
      );
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Error fetching file: $e')));
    }
  }

  Future<void> _sendTestEmail() async {
    final email = _emailController.text;
    if (email.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Please enter an email address first")),
      );
      return;
    }

    setState(() => isTestingEmail = true);
    try {
      final res = await http.post(
        Uri.parse('http://127.0.0.1:8000/test-email'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'email': email}),
      );
      final data = jsonDecode(res.body);
      if (data['status'] == 'success') {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text("✅ ${data['message']}"),
            backgroundColor: Colors.green,
          ),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text("❌ ${data['message']}"),
            backgroundColor: Colors.red,
          ),
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text("❌ Connection loss: $e"),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      setState(() => isTestingEmail = false);
    }
  }

  Future<void> _applyAction(String action) async {
    try {
      final res = await http.post(
        Uri.parse('http://127.0.0.1:8000/pipeline/action'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'action': action}),
      );
      if (res.statusCode == 200) {
        if (action == "APPROVE") {
          pollStatus(); // Resume polling
        } else {
          setState(() => status = "FAILED");
        }
      }
    } catch (e) {}
  }

  void _fetchSavedRepos() async {
    try {
      final res = await http.get(
        Uri.parse('http://127.0.0.1:8000/saved-repos'),
      );
      if (res.statusCode == 200) {
        setState(() => savedRepos = jsonDecode(res.body));
      }
    } catch (e) {
      print("Error fetching repos: $e");
    }
  }

  Future<void> _gitPush(String url) async {
    setState(() {
      logs.add("🚀 Pushing local changes to $url...");
    });
    try {
      final res = await http.post(
        Uri.parse("http://127.0.0.1:8000/git/push"),
        headers: {"Content-Type": "application/json"},
        body: jsonEncode({"url": url, "action": "push"}),
      );
      final data = jsonDecode(res.body);
      setState(() {
        logs.add("✅ ${data['log']}");
      });
    } catch (e) {
      setState(() {
        logs.add("❌ Push failed: $e");
      });
    }
  }

  Future<List<dynamic>> _fetchBuilds(String repoName) async {
    try {
      final res = await http.get(
        Uri.parse('http://127.0.0.1:8000/repo/$repoName/builds'),
      );
      if (res.statusCode == 200) {
        return jsonDecode(res.body);
      }
    } catch (e) {
      print('Error fetching builds: $e');
    }
    return [];
  }

  void _showBuildsForRepo(String repoUrl) async {
    final repoName = repoUrl.split('/').last;
    final builds = await _fetchBuilds(repoName);
    if (!mounted) return;

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF0F172A),
        title: Text(
          'Builds for $repoName',
          style: const TextStyle(color: Colors.white),
        ),
        content: SizedBox(
          width: double.maxFinite,
          child: builds.isEmpty
              ? const Text(
                  'No builds found.',
                  style: TextStyle(color: Colors.white60),
                )
              : ListView.builder(
                  shrinkWrap: true,
                  itemCount: builds.length,
                  itemBuilder: (context, idx) {
                    final b = builds[idx];
                    return ListTile(
                      title: Text(
                        '${b['artifact']}',
                        style: const TextStyle(color: Colors.white),
                      ),
                      subtitle: Text(
                        '${b['timestamp']} • ${b['status']}',
                        style: const TextStyle(
                          color: Colors.white54,
                          fontSize: 12,
                        ),
                      ),
                      trailing: TextButton(
                        onPressed: () async {
                          Navigator.of(context).pop();
                          await _showArtifactContent(repoName, b['artifact']);
                        },
                        child: const Text(
                          'View',
                          style: TextStyle(color: Colors.cyanAccent),
                        ),
                      ),
                    );
                  },
                ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close', style: TextStyle(color: Colors.white70)),
          ),
        ],
      ),
    );
  }

  Future<void> _showArtifactContent(String repoName, String artifact) async {
    try {
      final res = await http.get(
        Uri.parse('http://127.0.0.1:8000/repo/$repoName/builds/$artifact'),
      );
      final content = res.statusCode == 200
          ? res.body
          : 'Unable to fetch artifact.';
      if (!mounted) return;
      showDialog(
        context: context,
        builder: (context) => AlertDialog(
          backgroundColor: const Color(0xFF0F172A),
          title: Text(artifact, style: const TextStyle(color: Colors.white)),
          content: SingleChildScrollView(
            child: SelectableText(
              content,
              style: const TextStyle(color: Colors.white70),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text(
                'Close',
                style: TextStyle(color: Colors.white70),
              ),
            ),
            TextButton(
              onPressed: () async {
                Navigator.of(context).pop();
                // Save artifact content to backend workspace
                final filename = '$repoName' + '_' + artifact;
                try {
                  final resp = await http.post(
                    Uri.parse('http://127.0.0.1:8000/workspace/write-file'),
                    headers: {'Content-Type': 'application/json'},
                    body: jsonEncode({
                      'filename': filename,
                      'content': content,
                    }),
                  );
                  if (resp.statusCode == 200) {
                    final msg =
                        jsonDecode(resp.body)['message'] ??
                        'Saved to workspace';
                    ScaffoldMessenger.of(
                      context,
                    ).showSnackBar(SnackBar(content: Text(msg)));
                  } else {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Failed to save artifact to workspace'),
                      ),
                    );
                  }
                } catch (e) {
                  ScaffoldMessenger.of(
                    context,
                  ).showSnackBar(SnackBar(content: Text('Error: $e')));
                }
              },
              child: const Text(
                'Save to Workspace',
                style: TextStyle(color: Colors.cyanAccent),
              ),
            ),
          ],
        ),
      );
    } catch (e) {
      print('Error fetching artifact: $e');
    }
  }

  void runPipeline({String? url, String? branch}) async {
    final repoUrl = url ?? _repoController.text;
    final repoBranch = branch ?? _branchController.text;
    final email = _emailController.text;

    if (repoUrl.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Please enter a Repository URL")),
      );
      return;
    }

    setState(() {
      isTriggering = true;
      logs = ["⚡ INITIALIZING NEURAL UPLINK..."];
      steps = [];
    });

    try {
      final res = await http.post(
        Uri.parse('http://127.0.0.1:8000/start-pipeline'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'repo_url': repoUrl,
          'branch': repoBranch,
          'email': email.isNotEmpty ? email : null,
        }),
      );

      final data = jsonDecode(res.body);
      if (res.statusCode != 200) {
        final errorMsg =
            data['message'] ?? data['detail']?.toString() ?? res.body;
        setState(() {
          logs.add("❌ UPLINK FAILURE: $errorMsg");
        });
      } else if (data['status'] == 'error') {
        setState(() {
          logs.add("⚠ PROTOCOL WARNING: ${data['message']}");
        });
      } else {
        setState(() {
          logs.add(
            "🔥 IGNITION CONFIRMED: ${data['message'] ?? 'Executing...'}",
          );
        });
        pollStatus();
        _fetchSavedRepos();
      }
    } catch (e) {
      setState(() {
        logs.add("❌ SIGNAL LOSS: $e");
      });
    } finally {
      setState(() {
        isTriggering = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      physics: const BouncingScrollPhysics(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Interactive Tutorial
          TutorialOverlay(
            featureName: "Neural Pipeline Orchestrator",
            description:
                "The heart of your CI/CD automation with visual DAG representation.",
            steps: const [
              TutorialStep(
                title: "Enter Repository",
                description:
                    "Paste a GitHub URL (e.g., https://github.com/user/repo) in the Git Repository Target field.",
              ),
              TutorialStep(
                title: "Ignite Pipeline",
                description:
                    "Click the red 'IGNITE PIPELINE' button to start the build process.",
              ),
              TutorialStep(
                title: "Watch Progress",
                description:
                    "The Neural Topology View shows each build stage as a glowing node. Green = passed, Red = failed.",
              ),
              TutorialStep(
                title: "Review Logs",
                description:
                    "Real-time build logs stream in the terminal below. Errors are highlighted in red.",
              ),
            ],
          ),

          const SizedBox(height: 16),

          _buildHeader(context),

          const SizedBox(height: 32),

          LayoutBuilder(
            builder: (context, constraints) {
              bool isWide = constraints.maxWidth > 900;

              if (isWide) {
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(flex: 2, child: _buildMainColumn()),
                    const SizedBox(width: 24),
                    Expanded(flex: 1, child: _buildHistorySidebar()),
                  ],
                );
              } else {
                return Column(
                  children: [
                    _buildMainColumn(),
                    const SizedBox(height: 32),
                    _buildHistorySidebar(),
                  ],
                );
              }
            },
          ),
        ],
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                "NEURAL PIPELINE ORCHESTRATOR",
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w900,
                  color: Color(0xFFEF4444),
                  letterSpacing: 2,
                ),
              ),
              const Text(
                "MULTI-STAGE CI/CD AUTOMATION ENGINE",
                style: TextStyle(
                  fontSize: 10,
                  color: Colors.white24,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ),
        IconButton(
          icon: const Icon(Icons.info_outline, color: Colors.white24, size: 20),
          tooltip: "Pipeline Guide",
          onPressed: () => _showInfoDialog(context),
        ),
      ],
    );
  }

  void _showInfoDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF0F172A),
        title: const Text(
          "Neural Pipeline Orchestrator",
          style: TextStyle(color: Colors.white),
        ),
        content: const Text(
          "This is the heart of your automation. \n\n"
          "• Neural Nodes: Each hexagon represents an isolated Docker container running a build step.\n"
          "• Gradient Flow: Connectors visualize the data transfer between stages.\n"
          "• Real-time Logs: The terminal below streams stdout/stderr directly from the runner.",
          style: TextStyle(color: Colors.white70),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("UNDERSTOOD"),
          ),
        ],
      ),
    );
  }

  Widget _buildMainColumn() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // 1. Inputs Section
        GlassContainer(
          child: Column(
            children: [
              Row(
                children: [
                  Expanded(
                    flex: 3,
                    child: _buildTextField(
                      "Git Repository Target",
                      _repoController,
                      Icons.link,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    flex: 1,
                    child: _buildTextField(
                      "Target Branch",
                      _branchController,
                      Icons.call_split,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: _buildTextField(
                      "Execution Results Email",
                      _emailController,
                      Icons.alternate_email_rounded,
                    ),
                  ),
                  const SizedBox(width: 12),
                  SizedBox(
                    height: 55,
                    child: ElevatedButton.icon(
                      onPressed: isTestingEmail ? null : _sendTestEmail,
                      icon: isTestingEmail
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.cyanAccent,
                              ),
                            )
                          : const Icon(Icons.send_rounded, size: 18),
                      label: Text(
                        isTestingEmail ? "TESTING..." : "SEND TEST MAIL",
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 1.0,
                        ),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.cyanAccent.withOpacity(0.1),
                        foregroundColor: Colors.cyanAccent,
                        side: const BorderSide(color: Colors.cyanAccent, width: 0.5),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                height: 55,
                child: Container(
                  decoration: BoxDecoration(
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFFEF4444).withOpacity(0.2),
                        blurRadius: 15,
                        spreadRadius: -5,
                      ),
                    ],
                  ),
                  child: ElevatedButton.icon(
                    onPressed: isTriggering || status == "RUNNING"
                        ? null
                        : () => runPipeline(),
                    icon: isTriggering
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Icon(Icons.bolt, size: 24),
                    label: Text(
                      isTriggering
                          ? "IGNITING..."
                          : (status == "RUNNING"
                                ? "NEURAL FLOW ACTIVE"
                                : "IGNITE PIPELINE"),
                      style: const TextStyle(
                        fontWeight: FontWeight.w900,
                        letterSpacing: 1.5,
                      ),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFEF4444),
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),

        const SizedBox(height: 24),

        // 2. Visualization Graph
        if (steps.isNotEmpty) ...[
          PipelineGraph(steps: steps),
          const SizedBox(height: 16),
          if (status == "AWAITING_OVERRIDE") _buildHealingConsole(),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _legendItem("ACTIVE CONTAINER", const Color(0xFFEF4444)),
              const SizedBox(width: 16),
              _legendItem("PASSED", Colors.greenAccent),
              const SizedBox(width: 16),
              _legendItem("FAILED", Colors.redAccent),
              const SizedBox(width: 16),
              _legendItem("PENDING", Colors.white12),
            ],
          ),
          const SizedBox(height: 24),

          if (status == "AWAITING_OVERRIDE") ...[
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.orangeAccent.withOpacity(0.06),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.orangeAccent.withOpacity(0.2)),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.warning_amber_outlined,
                    color: Colors.orangeAccent,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Pipeline paused: operator approval required to apply fixes.',
                      style: const TextStyle(color: Colors.white70),
                    ),
                  ),
                  TextButton(
                    onPressed: _openFixDialog,
                    child: const Text(
                      'Open Fixes',
                      style: TextStyle(color: Colors.cyanAccent),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
          ],
        ],

        // 3. Terminal / Logs
        Container(
          height: 300,
          width: double.infinity,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFFEF4444).withOpacity(0.1)),
          ),
          child: GlassContainer(
            color: Colors.black,
            opacity: 0.5,
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Text(
                      "Build Logs",
                      style: TextStyle(
                        color: Colors.white70,
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
                      ),
                    ),
                    const Spacer(),
                    const Icon(Icons.terminal, color: Colors.white24, size: 14),
                  ],
                ),
                const Divider(color: Colors.white10),
                Expanded(
                  child: logs.isEmpty
                      ? const Center(
                          child: Text(
                            "Waiting for neural uplink...",
                            style: TextStyle(
                              color: Colors.white24,
                              fontSize: 11,
                            ),
                          ),
                        )
                      : ListView.builder(
                          controller: _scrollController,
                          physics: const BouncingScrollPhysics(),
                          itemCount: logs.length,
                          itemBuilder: (context, index) {
                            return Padding(
                              padding: const EdgeInsets.symmetric(vertical: 1),
                              child: Text(
                                logs[index],
                                style: const TextStyle(
                                  fontFamily: 'Consolas',
                                  color: Colors.greenAccent,
                                  fontSize: 12,
                                ),
                              ),
                            );
                          },
                        ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildHistorySidebar() {
    return GlassContainer(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              const Icon(Icons.history, color: Colors.white70),
              const SizedBox(width: 8),
              const Text(
                "Saved Repositories",
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              const Spacer(),
              IconButton(
                icon: const Icon(Icons.refresh, size: 16),
                onPressed: _fetchSavedRepos,
              ),
            ],
          ),
          const Divider(color: Colors.white10),
          // Constrain list height in sidebar
          ConstrainedBox(
            constraints: const BoxConstraints(maxHeight: 500),
            child: ListView.builder(
              shrinkWrap: true,
              itemCount: savedRepos.length,
              itemBuilder: (context, idx) {
                final repo = savedRepos[idx];
                return Container(
                  margin: const EdgeInsets.only(bottom: 12),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.03),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.white10),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        repo['url'].split('/').last,
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      Text(
                        repo['url'],
                        style: const TextStyle(
                          fontSize: 10,
                          color: Colors.white38,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 8),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _statusBadge(repo['status']),
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              Expanded(
                                child: TextButton.icon(
                                  onPressed: () => _gitPush(repo['url']),
                                  icon: const Icon(Icons.upload, size: 12),
                                  label: const Text(
                                    "Push",
                                    style: TextStyle(fontSize: 10),
                                  ),
                                  style: TextButton.styleFrom(
                                    padding: EdgeInsets.zero,
                                    alignment: Alignment.centerLeft,
                                    foregroundColor: Colors.cyanAccent,
                                  ),
                                ),
                              ),
                              Expanded(
                                child: TextButton.icon(
                                  onPressed: () => runPipeline(
                                    url: repo['url'],
                                    branch: repo['branch'],
                                  ),
                                  icon: const Icon(Icons.refresh, size: 12),
                                  label: const Text(
                                    "Re-build",
                                    style: TextStyle(fontSize: 10),
                                  ),
                                  style: TextButton.styleFrom(
                                    padding: EdgeInsets.zero,
                                    alignment: Alignment.centerLeft,
                                  ),
                                ),
                              ),
                              Expanded(
                                child: TextButton.icon(
                                  onPressed: () =>
                                      _showBuildsForRepo(repo['url']),
                                  icon: const Icon(Icons.archive, size: 12),
                                  label: const Text(
                                    "Artifacts",
                                    style: TextStyle(fontSize: 10),
                                  ),
                                  style: TextButton.styleFrom(
                                    padding: EdgeInsets.zero,
                                    alignment: Alignment.centerLeft,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _statusBadge(String status) {
    Color color = Colors.grey;
    if (status == "COMPLETED") color = Colors.greenAccent;
    if (status == "FAILED") color = Colors.redAccent;
    if (status == "RUNNING") color = Colors.blueAccent;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withOpacity(0.5)),
      ),
      child: Text(
        status,
        style: TextStyle(
          color: color,
          fontSize: 10,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  Widget _buildHealingConsole() {
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 24),
      child: GlassContainer(
        color: const Color(0xFF1E1B4B).withOpacity(0.8), // Deep indigo
        padding: const EdgeInsets.all(32),
        border: Border.all(color: Colors.orangeAccent.withOpacity(0.5)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(
                  Icons.shield_outlined,
                  color: Colors.orangeAccent,
                  size: 28,
                ),
                const SizedBox(width: 16),
                const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      "GOVERNANCE OVERRIDE REQUIRED",
                      style: TextStyle(
                        fontWeight: FontWeight.w900,
                        fontSize: 16,
                        color: Colors.orangeAccent,
                        letterSpacing: 2,
                      ),
                    ),
                    Text(
                      "PIPELINE PAUSED — AI DIAGNOSTIC COMPLETE",
                      style: TextStyle(
                        fontSize: 8,
                        color: Colors.white24,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                const Spacer(),
                _buildLivePulseBadge(),
              ],
            ),
            const SizedBox(height: 32),
            const Text(
              "ERROR SUMMARY",
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.bold,
                color: Colors.white38,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              errorDetails ??
                  "A critical syntax error was detected in the source code analysis phase.",
              style: const TextStyle(
                fontSize: 15,
                color: Colors.white,
                height: 1.4,
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 32),
            if (suggestedFix != null) ...[
              Container(
                padding: const EdgeInsets.all(24),
                width: double.infinity,
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.03),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: Colors.white10),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(
                          Icons.auto_fix_high,
                          color: Colors.cyanAccent,
                          size: 16,
                        ),
                        const SizedBox(width: 12),
                        Text(
                          "PROPOSED REPAIR: ${suggestedFix!['action']}",
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 12,
                            color: Colors.cyanAccent,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Text(
                      suggestedFix!['proposal'] ?? "",
                      style: const TextStyle(
                        fontSize: 13,
                        color: Colors.white60,
                        height: 1.5,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 32),
            ],
            Row(
              children: [
                Expanded(
                  flex: 2,
                  child: SizedBox(
                    height: 55,
                    child: ElevatedButton.icon(
                      onPressed: () => _applyAction("APPROVE"),
                      icon: const Icon(Icons.check_circle, size: 20),
                      label: const Text(
                        "APPROVE & RESUME",
                        style: TextStyle(
                          fontWeight: FontWeight.w900,
                          letterSpacing: 1,
                        ),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.greenAccent,
                        foregroundColor: Colors.black,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  flex: 1,
                  child: SizedBox(
                    height: 55,
                    child: OutlinedButton.icon(
                      onPressed: () => _applyAction("OVERRIDE"),
                      icon: const Icon(Icons.block, size: 20),
                      label: const Text(
                        "REJECT FIX",
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                      style: OutlinedButton.styleFrom(
                        side: const BorderSide(
                          color: Colors.redAccent,
                          width: 2,
                        ),
                        foregroundColor: Colors.redAccent,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLivePulseBadge() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.orangeAccent.withOpacity(0.1),
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: Colors.orangeAccent.withOpacity(0.3)),
      ),
      child: const Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.lock_clock, size: 12, color: Colors.orangeAccent),
          SizedBox(width: 6),
          Text(
            "URGENT",
            style: TextStyle(
              color: Colors.orangeAccent,
              fontSize: 10,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Widget _legendItem(String label, Color color) {
    return Row(
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 4),
        Text(
          label,
          style: const TextStyle(
            fontSize: 9,
            color: Colors.white38,
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }

  Widget _buildTextField(
    String label,
    TextEditingController controller,
    IconData icon,
  ) {
    return TextField(
      controller: controller,
      style: const TextStyle(color: Colors.white),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: const TextStyle(color: Colors.white60),
        prefixIcon: Icon(icon, color: Colors.white60),
        filled: true,
        fillColor: Colors.white.withOpacity(0.05),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: Colors.white10),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: Colors.cyanAccent),
        ),
      ),
    );
  }
}
