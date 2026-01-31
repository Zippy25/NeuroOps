import 'dart:convert';
import 'package:http/http.dart' as http;

class PipelineService {
  static const String baseUrl = 'http://127.0.0.1:8000';

  static Future<void> trigger(String repoUrl, String branch) async {
    await http.post(
      Uri.parse('$baseUrl/start-pipeline'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'repo_url': repoUrl, 'branch': branch}),
    );
  }

  static Future<Map<String, dynamic>> status() async {
    final res = await http.get(Uri.parse('$baseUrl/pipeline-status'));
    return jsonDecode(res.body);
  }
}
