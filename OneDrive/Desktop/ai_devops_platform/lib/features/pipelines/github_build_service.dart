import 'dart:convert';
import 'package:http/http.dart' as http;

class GitHubBuildService {
  static Future<Map<String, dynamic>> triggerBuild(String repoUrl) async {
    final res = await http.post(
      Uri.parse('http://127.0.0.1:8000/trigger-github-build'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'repo_url': repoUrl}),
    );

    return jsonDecode(res.body);
  }
}
