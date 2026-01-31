import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import '../../core/glass_container.dart';
import '../../core/tutorial_overlay.dart';

import 'code_editor.dart';
import 'output_console.dart';
import 'run_button.dart';

class ProjectWorkspacePage extends StatefulWidget {
  final void Function(String)? onNavigate;
  const ProjectWorkspacePage({super.key, this.onNavigate});

  @override
  State<ProjectWorkspacePage> createState() => _ProjectWorkspacePageState();
}

class _ProjectWorkspacePageState extends State<ProjectWorkspacePage> {
  // Collaborative Session State
  List<CodeSession> sessions = [
    CodeSession("main.py", "python", "print('Hello from AI DevOps Platform')"),
  ];
  int activeIndex = 0;

  final repoUrlController = TextEditingController();
  final commandController = TextEditingController();
  bool loading = false;
  bool gitLoading = false;
  String globalLog = "";

  void _addNewTab() {
    setState(() {
      sessions.add(
        CodeSession(
          "module_${sessions.length}.py",
          "python",
          "# New module\ndef logic():\n    pass",
        ),
      );
      activeIndex = sessions.length - 1;
    });
  }

  void _closeTab(int index) {
    if (sessions.length <= 1) return;
    setState(() {
      sessions.removeAt(index);
      if (activeIndex >= sessions.length) activeIndex = sessions.length - 1;
    });
  }

  void _renameTab(int index) {
    final controller = TextEditingController(text: sessions[index].filename);
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF1E293B),
        title: const Text("Rename File", style: TextStyle(color: Colors.white)),
        content: TextField(
          controller: controller,
          style: const TextStyle(color: Colors.white),
          decoration: const InputDecoration(
             enabledBorder: UnderlineInputBorder(borderSide: BorderSide(color: Colors.white24)),
             focusedBorder: UnderlineInputBorder(borderSide: BorderSide(color: Colors.cyanAccent)),
          ),
          autofocus: true,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("CANCEL", style: TextStyle(color: Colors.white54)),
          ),
          TextButton(
            onPressed: () {
              setState(() {
                sessions[index].filename = controller.text;
              });
              Navigator.pop(context);
            },
            child: const Text("RENAME", style: TextStyle(color: Colors.cyanAccent)),
          ),
        ],
      ),
    );
  }

  Future<void> runCode() async {
    final session = sessions[activeIndex];
    setState(() {
      loading = true;
      session.output = "";
      session.error = "";
    });
    try {
      final res = await http.post(
        Uri.parse("http://127.0.0.1:8000/execute-code"),
        headers: {"Content-Type": "application/json"},
        body: jsonEncode({
          "code": session.controller.text,
          "language": session.language,
        }),
      );
      final data = jsonDecode(res.body);
      setState(() {
        session.output = data["output"] ?? "";
        session.error = data["error"] ?? "";
      });
    } catch (e) {
      setState(() {
        session.error = "Failed to connect to backend execution engine.";
      });
    }
    setState(() => loading = false);
  }

  Future<void> syncRepo() async {
    final url = repoUrlController.text;
    if (url.isEmpty) return;

    setState(() {
      gitLoading = true;
      globalLog = "Syncing repository...";
    });
    try {
      final res = await http.post(
        Uri.parse("http://127.0.0.1:8000/sync-repo"),
        headers: {"Content-Type": "application/json"},
        body: jsonEncode({"url": url, "action": "sync"}),
      );

      final data = jsonDecode(res.body);
      if (res.statusCode == 200 && data["status"] == "success") {
        setState(() {
          sessions.add(
            CodeSession(url.split('/').last, "python", data["content"]),
          );
          activeIndex = sessions.length - 1;
          globalLog = data["log"];
        });
      } else {
        setState(() {
          globalLog = "Sync Error: ${data['message']}";
        });
      }
    } catch (e) {
      setState(() {
        globalLog = "Sync failed: $e";
      });
    }
    setState(() => gitLoading = false);
  }

  Future<void> _createRepoFromWorkspace() async {
    final repoUrl = repoUrlController.text.trim();
    if (repoUrl.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Please enter a repository URL (e.g. https://github.com/user/repo)',
          ),
        ),
      );
      return;
    }

    final files = sessions
        .map((s) => {'filename': s.filename, 'content': s.controller.text})
        .toList();

    setState(() {
      loading = true;
      globalLog = 'Creating repository...';
    });
    try {
      final res = await http.post(
        Uri.parse('http://127.0.0.1:8000/workspace/create-repo'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'repo_url': repoUrl, 'files': files}),
      );
      final data = jsonDecode(res.body);
      if (res.statusCode == 200 && data['status'] == 'success') {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(data['message'] ?? 'Repo created')),
        );
        // navigate to pipelines tab so user can build
        widget.onNavigate?.call('pipelines');
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed: ${data['message'] ?? res.body}')),
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Error: $e')));
    }
    setState(() {
      loading = false;
    });
  }

  Future<void> _handleCommand(String cmd) async {
    final text = cmd.trim();
    if (text.isEmpty) return;

    // Simple command parser: build <repo_url>
    if (text.toLowerCase().startsWith('build')) {
      // extract repo URL after the keyword
      final parts = text.split(RegExp(r"\s+"));
      String? repoUrl;
      if (parts.length >= 2) repoUrl = parts.sublist(1).join(' ');
      repoUrl = (repoUrl == null || repoUrl.isEmpty)
          ? repoUrlController.text
          : repoUrl;

      if (repoUrl == null || repoUrl.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Please provide a repository URL to build.'),
          ),
        );
        return;
      }

      setState(() {
        loading = true;
        globalLog = 'Triggering build for $repoUrl';
      });
      try {
        final res = await http.post(
          Uri.parse('http://127.0.0.1:8000/start-pipeline'),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({'repo_url': repoUrl, 'branch': 'main'}),
        );
        final data = jsonDecode(res.body);
        if (res.statusCode == 200) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(data['message'] ?? 'Pipeline started')),
          );
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'Failed to start pipeline: ${data['message'] ?? res.body}',
              ),
            ),
          );
        }
      } catch (e) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Error: $e')));
      }
      setState(() {
        loading = false;
        commandController.clear();
      });
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Unknown command. Try: build <repo-url>')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final activeSession = sessions[activeIndex];

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      physics: const BouncingScrollPhysics(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Interactive Tutorial
          TutorialOverlay(
            featureName: "Collaborative Workspace",
            description:
                "A polyglot code editor for scripting CI/CD logic directly in the browser.",
            steps: const [
              TutorialStep(
                title: "Multi-Tab Editing",
                description:
                    "Click the + button to create new code files. Work on multiple scripts simultaneously.",
              ),
              TutorialStep(
                title: "Language Selection",
                description:
                    "Use the dropdown at the bottom of the editor to switch between Python, JavaScript, and Shell.",
              ),
              TutorialStep(
                title: "Run Code",
                description:
                    "Click the Run button to execute your script. Output appears in the console below.",
              ),
              TutorialStep(
                title: "Git Sync",
                description:
                    "Paste a GitHub URL in the sidebar and click 'Pull Remote Repo' to import code.",
              ),
            ],
          ),
          Row(
            children: [
              const Icon(Icons.hub, color: Color(0xFFEF4444)),
              const SizedBox(width: 12),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    "COLLABORATIVE WORKSPACE",
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w900,
                      letterSpacing: 1.5,
                    ),
                  ),
                  const Text(
                    "REAL-TIME CI/CD SCRIPTING & LOGIC",
                    style: TextStyle(
                      fontSize: 10,
                      color: Colors.white38,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
              const Spacer(),
              _buildExplainButton(context),
            ],
          ),
          const SizedBox(height: 24),

          // File Tab Bar (VS Code Style)
          SizedBox(
            height: 40,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              itemCount: sessions.length + 1,
              itemBuilder: (context, index) {
                if (index == sessions.length) {
                  return IconButton(
                    icon: const Icon(
                      Icons.add_box_rounded,
                      color: Colors.cyanAccent,
                    ),
                    onPressed: _addNewTab,
                    tooltip: "New Code Space",
                  );
                }
                final isActive = index == activeIndex;
                return GestureDetector(
                  onTap: () => setState(() => activeIndex = index),
                  onDoubleTap: () => _renameTab(index),
                  child: Container(
                    margin: const EdgeInsets.only(right: 4),
                    padding: const EdgeInsets.only(left: 16, right: 8, top: 8, bottom: 8),
                    decoration: BoxDecoration(
                      color: isActive
                          ? Colors.white.withOpacity(0.1)
                          : Colors.transparent,
                      border: Border(
                        top: BorderSide(
                          color: isActive
                              ? const Color(0xFFEF4444)
                              : Colors.transparent,
                          width: 2,
                        ),
                      ),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.code,
                          size: 14,
                          color: isActive ? Colors.white : Colors.white24,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          sessions[index].filename,
                          style: TextStyle(
                            color: isActive ? Colors.white : Colors.white38,
                            fontWeight: isActive
                                ? FontWeight.bold
                                : FontWeight.normal,
                          ),
                        ),
                        const SizedBox(width: 4),
                        // Rename Button
                        InkWell(
                          onTap: () => _renameTab(index),
                          child: Padding(
                            padding: const EdgeInsets.all(4),
                            child: Icon(
                              Icons.edit,
                              size: 10,
                              color: isActive ? Colors.cyanAccent : Colors.white12,
                            ),
                          ),
                        ),
                        const SizedBox(width: 4),
                        // Close Button
                        InkWell(
                          onTap: () => _closeTab(index),
                          child: Padding(
                            padding: const EdgeInsets.all(4),
                            child: Icon(
                              Icons.close,
                              size: 12,
                              color: isActive
                                  ? Colors.white54
                                  : Colors.transparent,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),

          const SizedBox(height: 16),

          LayoutBuilder(
            builder: (context, constraints) {
              bool isWide = constraints.maxWidth > 900;

              if (isWide) {
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(flex: 3, child: _buildEditorArea(activeSession)),
                    const SizedBox(width: 24),
                    Expanded(flex: 1, child: _buildSidebar(activeSession)),
                  ],
                );
              } else {
                return Column(
                  children: [
                    _buildEditorArea(activeSession),
                    const SizedBox(height: 24),
                    _buildSidebar(activeSession),
                  ],
                );
              }
            },
          ),
        ],
      ),
    );
  }

  Widget _buildEditorArea(CodeSession activeSession) {
    return GlassContainer(
      height: 600, // Fixed height for editor area within scrollview
      padding: const EdgeInsets.all(0),
      child: Column(
        children: [
          Expanded(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: CodeEditor(controller: activeSession.controller),
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            color: Colors.black12,
            child: Row(
              children: [
                const Text(
                  "Ln 1, Col 1",
                  style: TextStyle(color: Colors.white24, fontSize: 10),
                ),
                const Spacer(),
                DropdownButton<String>(
                  value: activeSession.language,
                  dropdownColor: Colors.black,
                  style: const TextStyle(
                    color: Colors.cyanAccent,
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                  ),
                  underline: Container(),
                  icon: const Icon(
                    Icons.arrow_drop_down,
                    color: Colors.cyanAccent,
                    size: 14,
                  ),
                  items: ["python", "javascript", "shell"].map((String value) {
                    return DropdownMenuItem<String>(
                      value: value,
                      child: Text(value.toUpperCase()),
                    );
                  }).toList(),
                  onChanged: (newValue) {
                    if (newValue != null) {
                      setState(() {
                        activeSession.language = newValue;
                      });
                    }
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSidebar(CodeSession activeSession) {
    return Column(
      children: [
        GlassContainer(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                "EXECUTION ENGINE",
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 12,
                  color: Colors.white38,
                ),
              ),
              const SizedBox(height: 16),
              RunButton(loading: loading, onRun: runCode),
              const SizedBox(height: 16),
              const Divider(color: Colors.white10),
              const Text(
                "OUTPUT STREAM",
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 10,
                  color: Colors.white24,
                ),
              ),
              const SizedBox(height: 8),
              Container(
                height: 150,
                width: double.infinity,
                padding: const EdgeInsets.all(8),
                color: Colors.black38,
                child: SingleChildScrollView(
                  child: OutputConsole(
                    output: activeSession.output.isEmpty
                        ? globalLog
                        : activeSession.output,
                    error: activeSession.error,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        GlassContainer(
          child: Column(
            children: [
              TextField(
                controller: repoUrlController,
                style: const TextStyle(fontSize: 12),
                decoration: const InputDecoration(
                  hintText: "https://github.com/...",
                  prefixIcon: Icon(Icons.link, size: 16),
                  border: InputBorder.none,
                ),
              ),
              const Divider(height: 1),
              TextButton.icon(
                onPressed: gitLoading ? null : syncRepo,
                icon: gitLoading
                    ? const SizedBox(
                        width: 12,
                        height: 12,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.sync, size: 16),
                label: const Text("PULL REMOTE REPO"),
                style: TextButton.styleFrom(foregroundColor: Colors.white),
              ),
              const SizedBox(height: 12),
              // Command input: e.g. "build https://github.com/user/repo"
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: commandController,
                      style: const TextStyle(fontSize: 12),
                      decoration: const InputDecoration(
                        hintText: "Type command: build <repo-url>",
                        prefixIcon: Icon(Icons.terminal, size: 16),
                        border: InputBorder.none,
                      ),
                      onSubmitted: (v) => _handleCommand(v),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(
                      Icons.play_arrow,
                      color: Colors.cyanAccent,
                    ),
                    tooltip: 'Run Command',
                    onPressed: () => _handleCommand(commandController.text),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: loading ? null : _createRepoFromWorkspace,
                      icon: const Icon(Icons.create_new_folder, size: 14),
                      label: const Text('Create Repo from Workspace'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFFEF4444),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildExplainButton(BuildContext context) {
    return IconButton(
      icon: const Icon(Icons.help_outline, color: Colors.white54),
      tooltip: "What is this feature?",
      onPressed: () {
        showDialog(
          context: context,
          builder: (context) => AlertDialog(
            backgroundColor: const Color(0xFF0F172A),
            title: const Text(
              "Collaborative Workspace",
              style: TextStyle(color: Colors.white),
            ),
            content: const Text(
              "This module allows DevOps engineers to script pipeline logic in real-time. \n\n"
              "• Multi-Tab Support: Work on multiple microservices simultaneously.\n"
              "• Live Execution Box: Test Python/Shell scripts before deploying.\n"
              "• Git Sync: Pull directly from remote repositories for hotfixes.",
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
      },
    );
  }
}

class CodeSession {
  String filename;
  String language;
  TextEditingController controller;
  String output = "";
  String error = "";

  CodeSession(this.filename, this.language, String content)
    : controller = TextEditingController(text: content);
}
