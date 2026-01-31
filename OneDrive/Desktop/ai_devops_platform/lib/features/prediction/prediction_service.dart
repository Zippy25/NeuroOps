import 'dart:convert';
import 'package:http/http.dart' as http;

class PredictionService {
  static Future<String> predict({
    required String idea,
    required String language,
    required String framework,
    required String cicd,
  }) async {
    final uri = Uri.parse('http://127.0.0.1:8000/predict-build-idea');

    final response = await http.post(
      uri,
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'idea': idea,
        'language': language,
        'framework': framework,
        'cicd': cicd,
      }),
    );

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      // Backend returns a Dict with success_probability, risk_level, explanation
      // We return the raw map as a string for now, or the explanation
      return jsonEncode(data);
    } else {
      return '{"error": "Prediction failed (server error)"}';
    }
  }

  static Future<bool> savePrediction({
    required String idea,
    required String language,
    required String framework,
    required String cicd,
    required Map<String, dynamic> result,
  }) async {
    // The backend auto-saves predictions on /predict-build-idea, so this is a local no-op.
    return true;
  }

  static Future<List<Map<String, dynamic>>> fetchHistory({int limit = 50}) async {
    final uri = Uri.parse('http://127.0.0.1:8000/predictions?limit=$limit');
    final response = await http.get(uri);
    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      if (data is List) return List<Map<String, dynamic>>.from(data);
    }
    return [];
  }
}
