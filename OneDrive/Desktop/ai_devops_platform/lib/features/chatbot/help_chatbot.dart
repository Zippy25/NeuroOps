import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import '../../core/glass_container.dart';

class HelpChatbot extends StatefulWidget {
  final Function(String)? onNavigate;
  const HelpChatbot({super.key, this.onNavigate});

  @override
  State<HelpChatbot> createState() => _HelpChatbotState();
}

class _HelpChatbotState extends State<HelpChatbot> {
  bool _isOpen = false;
  final List<Map<String, String>> _messages = [
    {
      "role": "bot",
      "text": "Hello! I am your AI DevOps Assistant. How can I help you today?",
    },
  ];
  final TextEditingController _controller = TextEditingController();
  bool _isLoading = false;

  final List<String> _suggestions = [
    "System Health?",
    "How to trigger a pipeline?",
    "Sync a GitHub repo",
    "Open Code Editor",
    "Go to Monitoring",
  ];

  void _onSuggestionTap(String suggestion) {
    _controller.text = suggestion;
    _sendMessage();
  }

  void _sendMessage() async {
    if (_controller.text.isEmpty) return;

    final userText = _controller.text;
    setState(() {
      _messages.add({"role": "user", "text": userText});
      _isLoading = true;
      _controller.clear();
    });

    // If the user pasted a code block (```), execute it directly via backend
    final codeFenceStart = userText.indexOf('```');
    if (codeFenceStart != -1) {
      final codeFenceEnd = userText.indexOf('```', codeFenceStart + 3);
      String code = '';
      String lang = 'python';
      if (codeFenceEnd != -1) {
        final header = userText
            .substring(codeFenceStart + 3, codeFenceStart + 10)
            .split('\n')
            .first
            .trim();
        if (header.isNotEmpty && !header.contains('\n')) lang = header;
        code = userText.substring(codeFenceStart + 3, codeFenceEnd).trim();
      } else {
        // fallback: take entire message after fence
        code = userText.substring(codeFenceStart + 3).trim();
      }

      try {
        final execRes = await http.post(
          Uri.parse('http://127.0.0.1:8000/execute-code'),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({"code": code, "language": lang}),
        );
        if (execRes.statusCode == 200) {
          final out = jsonDecode(execRes.body);
          setState(() {
            _messages.add({
              "role": "bot",
              "text": "🧾 Execution result:\n${out.toString()}",
            });
          });
        } else {
          setState(() {
            _messages.add({
              "role": "bot",
              "text": "❌ Execution failed: ${execRes.statusCode}",
            });
          });
        }
      } catch (e) {
        setState(() {
          _messages.add({"role": "bot", "text": "❌ Execution error: $e"});
        });
      } finally {
        setState(() => _isLoading = false);
      }

      return;
    }

    try {
      final res = await http.post(
        Uri.parse('http://127.0.0.1:8000/chatbot'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({"query": userText}),
      );

      if (res.statusCode == 200) {
        final data = jsonDecode(res.body);

        // Simulate thinking for common questions
        if (userText.toLowerCase().contains("what is") ||
            userText.toLowerCase().contains("how to")) {
          setState(
            () => _messages.add({
              "role": "bot",
              "text": "🔍 Searching project knowledge base...",
            }),
          );
          await Future.delayed(const Duration(milliseconds: 800));
        }

        setState(() {
          _messages.add({"role": "bot", "text": data['reply']});
        });

        // Additional action handlers from Ignis
        final action = data['action'];

        // Trigger pipeline action: send request to /start-pipeline
        if (action == "TRIGGER_PIPELINE" &&
            data['data'] != null &&
            data['data']['repo_url'] != null) {
          final repo = data['data']['repo_url'];
          try {
            await http.post(
              Uri.parse('http://127.0.0.1:8000/start-pipeline'),
              headers: {'Content-Type': 'application/json'},
              body: jsonEncode({"repo_url": repo}),
            );
            setState(() {
              _messages.add({
                "role": "bot",
                "text":
                    "🔥 Pipeline start requested for $repo. Check Pipelines tab.",
              });
            });
          } catch (e) {
            setState(() {
              _messages.add({
                "role": "bot",
                "text": "❌ Failed to request pipeline start: $e",
              });
            });
          }
        }

        // Sync repository action: call /sync-repo to clone and persist
        if (action == "SYNC_REPO" ||
            (data['reply'] != null &&
                (userText.toLowerCase().contains('sync') ||
                    userText.toLowerCase().contains('clone')))) {
          String repoUrl = '';
          if (data['data'] != null && data['data']['path'] != null) {
            repoUrl = data['data']['path'];
          }
          // fallback: try to parse URL from user text
          if (repoUrl.isEmpty) {
            final urlMatch = RegExp(
              r"https?://[\w\-./]+\.[\w]+[\w\-./]*",
            ).firstMatch(userText);
            if (urlMatch != null)
              repoUrl = urlMatch.group(0)!;
            else {
              final slugMatch = RegExp(
                r"([\w\-]+/[\w\-]+)",
              ).firstMatch(userText);
              if (slugMatch != null)
                repoUrl = 'https://github.com/${slugMatch.group(1)}';
            }
          }

          if (repoUrl.isNotEmpty) {
            try {
              final syncRes = await http.post(
                Uri.parse('http://127.0.0.1:8000/sync-repo'),
                headers: {'Content-Type': 'application/json'},
                body: jsonEncode({"url": repoUrl, "action": "clone"}),
              );
              if (syncRes.statusCode == 200) {
                final body = jsonDecode(syncRes.body);
                setState(() {
                  _messages.add({
                    "role": "bot",
                    "text": "📥 Sync result: ${body['message'] ?? 'OK'}",
                  });
                });
              } else {
                setState(() {
                  _messages.add({
                    "role": "bot",
                    "text": "❌ Sync failed: ${syncRes.statusCode}",
                  });
                });
              }
            } catch (e) {
              setState(() {
                _messages.add({"role": "bot", "text": "❌ Sync error: $e"});
              });
            }
          }
        }

        // Show metrics: navigate to dashboard
        if (action == "SHOW_METRICS") {
          Future.delayed(const Duration(milliseconds: 300), () {
            if (mounted) widget.onNavigate?.call('dashboard');
          });
        }

        // Code snippet action: display code block
        if (action == "CODE_SNIPPET" &&
            data['data'] != null &&
            data['data']['code'] != null) {
          final code = data['data']['code'] as String;
          setState(() {
            _messages.add({"role": "bot", "text": "```\n${code}\n```"});
          });
        }

        // Handle navigation action with a slight delay for better UX
        if (action == "NAVIGATE" &&
            data['data'] != null &&
            data['data']['target'] != null) {
          final target = data['data']['target'];
          print("🧭 IGNIS NAVIGATION TRIGGERED: Switching to $target");

          Future.delayed(const Duration(milliseconds: 500), () {
            if (mounted) {
              widget.onNavigate?.call(target);
            }
          });
        }

        // If user explicitly asked to write the last shown code into the command workspace
        if (userText.toLowerCase().contains('write') &&
            userText.toLowerCase().contains('workspace')) {
          // find last bot message containing a code fence
          String? lastCode;
          String lang = 'py';
          for (var i = _messages.length - 1; i >= 0; i--) {
            final m = _messages[i];
            if (m['role'] == 'bot' &&
                m['text'] != null &&
                m['text']!.contains('```')) {
              final txt = m['text']!;
              final start = txt.indexOf('```');
              final end = txt.indexOf('```', start + 3);
              if (end != -1) {
                final inside = txt.substring(start + 3, end).trim();
                // possible header on first line
                final firstLine = inside.split('\n').first;
                if (firstLine.trim().length <= 10 && !firstLine.contains(' ')) {
                  lang = firstLine.trim();
                  lastCode = inside.substring(firstLine.length).trim();
                } else {
                  lastCode = inside;
                }
                break;
              }
            }
          }

          if (lastCode != null) {
            // choose filename based on language
            String filename = 'ignis_snippet.py';
            if (lang.contains('java'))
              filename = 'IgnisSnippet.java';
            else if (lang == 'c' ||
                lang.contains('c++') ||
                lang.contains('cpp'))
              filename = 'ignis_snippet.c';

            try {
              final writeRes = await http.post(
                Uri.parse('http://127.0.0.1:8000/workspace/write-file'),
                headers: {'Content-Type': 'application/json'},
                body: jsonEncode({'filename': filename, 'content': lastCode}),
              );
              if (writeRes.statusCode == 200) {
                final b = jsonDecode(writeRes.body);
                setState(() {
                  _messages.add({
                    "role": "bot",
                    "text":
                        "💾 Wrote ${b['path'] ?? filename} to Command Workspace.",
                  });
                });
                Future.delayed(const Duration(milliseconds: 400), () {
                  if (mounted) widget.onNavigate?.call('workspace');
                });
              } else {
                setState(() {
                  _messages.add({
                    "role": "bot",
                    "text":
                        "❌ Failed to write to workspace: ${writeRes.statusCode}",
                  });
                });
              }
            } catch (e) {
              setState(() {
                _messages.add({
                  "role": "bot",
                  "text": "❌ Workspace write error: $e",
                });
              });
            }
          } else {
            setState(() {
              _messages.add({
                "role": "bot",
                "text":
                    "I couldn't find a recent code snippet to write. Reply with the code block and ask me to write it.",
              });
            });
          }
        }
      }
    } catch (e) {
      setState(() {
        _messages.add({
          "role": "bot",
          "text": "Sorry, I am having trouble connecting to the brain.",
        });
      });
    } finally {
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        if (_isOpen)
          Positioned(
            bottom: 90,
            right: 20,
            child: GlassContainer(
              width: 380,
              height:
                  MediaQuery.of(context).size.height *
                  0.7, // 70% of screen height
              padding: EdgeInsets.zero,
              child: Column(
                children: [
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFFEF4444), Color(0xFFB91C1C)],
                      ),
                      borderRadius: const BorderRadius.vertical(
                        top: Radius.circular(16),
                      ),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.bolt, color: Colors.white),
                        const SizedBox(width: 8),
                        const Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              "IGNIS AGENT",
                              style: TextStyle(
                                fontWeight: FontWeight.w900,
                                color: Colors.white,
                                letterSpacing: 1.5,
                              ),
                            ),
                            Text(
                              "AUTONOMOUS DEV OPS",
                              style: TextStyle(
                                fontSize: 9,
                                color: Colors.white70,
                              ),
                            ),
                          ],
                        ),
                        const Spacer(),
                        IconButton(
                          icon: const Icon(
                            Icons.close,
                            size: 20,
                            color: Colors.white,
                          ),
                          onPressed: () => setState(() => _isOpen = false),
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: Container(
                      color: Colors.black.withOpacity(0.4),
                      child: ListView.builder(
                        padding: const EdgeInsets.all(16),
                        itemCount: _messages.length,
                        itemBuilder: (context, idx) {
                          final msg = _messages[idx];
                          final isBot = msg['role'] == 'bot';
                          return Align(
                            alignment: isBot
                                ? Alignment.centerLeft
                                : Alignment.centerRight,
                            child: Container(
                              margin: const EdgeInsets.only(bottom: 12),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 10,
                              ),
                              constraints: BoxConstraints(
                                maxWidth:
                                    MediaQuery.of(context).size.width * 0.25,
                              ),
                              decoration: BoxDecoration(
                                color: isBot
                                    ? Colors.white.withOpacity(0.05)
                                    : const Color(0xFFEF4444).withOpacity(0.2),
                                border: Border.all(
                                  color: isBot
                                      ? Colors.white10
                                      : const Color(
                                          0xFFEF4444,
                                        ).withOpacity(0.3),
                                ),
                                borderRadius: BorderRadius.only(
                                  topLeft: const Radius.circular(12),
                                  topRight: const Radius.circular(12),
                                  bottomLeft: isBot
                                      ? Radius.zero
                                      : const Radius.circular(12),
                                  bottomRight: isBot
                                      ? const Radius.circular(12)
                                      : Radius.zero,
                                ),
                              ),
                              child: Text(
                                msg['text']!,
                                style: TextStyle(
                                  fontSize: 13,
                                  color: isBot
                                      ? Colors.white
                                      : const Color(0xFFFDA4AF),
                                  height: 1.4,
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ),

                  // Suggested Questions
                  Container(
                    height: 60,
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    decoration: BoxDecoration(
                      border: Border(
                        top: BorderSide(color: Colors.white.withOpacity(0.05)),
                      ),
                    ),
                    child: ListView(
                      scrollDirection: Axis.horizontal,
                      children: _suggestions
                          .map(
                            (s) => Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 4,
                              ),
                              child: ActionChip(
                                label: Text(
                                  s,
                                  style: const TextStyle(
                                    fontSize: 11,
                                    color: Color(0xFFEF4444),
                                  ),
                                ),
                                backgroundColor: Colors.white.withOpacity(0.03),
                                side: BorderSide(
                                  color: const Color(
                                    0xFFEF4444,
                                  ).withOpacity(0.3),
                                ),
                                onPressed: () => _onSuggestionTap(s),
                              ),
                            ),
                          )
                          .toList(),
                    ),
                  ),

                  if (_isLoading)
                    const LinearProgressIndicator(
                      minHeight: 2,
                      color: Color(0xFFEF4444),
                      backgroundColor: Colors.transparent,
                    ),
                  Padding(
                    padding: const EdgeInsets.all(12),
                    child: Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _controller,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 13,
                            ),
                            decoration: const InputDecoration(
                              hintText: "Issue a command to Ignis...",
                              hintStyle: TextStyle(
                                color: Colors.white24,
                                fontSize: 13,
                              ),
                              border: InputBorder.none,
                            ),
                            onSubmitted: (_) => _sendMessage(),
                          ),
                        ),
                        IconButton(
                          icon: const Icon(
                            Icons.send_rounded,
                            color: Color(0xFFEF4444),
                          ),
                          onPressed: _sendMessage,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        Positioned(
          bottom: 25,
          right: 25,
          child: Container(
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFFEF4444).withOpacity(0.4),
                  blurRadius: 20,
                  spreadRadius: 2,
                ),
              ],
            ),
            child: FloatingActionButton(
              backgroundColor: const Color(0xFFEF4444),
              elevation: 0,
              onPressed: () => setState(() => _isOpen = !_isOpen),
              child: Icon(
                _isOpen ? Icons.close : Icons.bolt,
                color: Colors.white,
                size: 28,
              ),
            ),
          ),
        ),
      ],
    );
  }
}
