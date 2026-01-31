import 'dart:convert';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import '../../core/glass_container.dart';

class PredictionResultCardV2 extends StatelessWidget {
  final String result;

  const PredictionResultCardV2({super.key, required this.result});

  @override
  Widget build(BuildContext context) {
    Map<String, dynamic> data;
    try {
      data = jsonDecode(result);
    } catch (_) {
      return GlassContainer(child: const Text('Invalid prediction result'));
    }

    final int prob = (data['success_probability'] ?? 0).clamp(0, 100) as int;
    final List explanation = List.from(data['explanation'] ?? []);
    final String risk = (data['risk_level'] ?? 'High').toString();

    // Classy red theme
    final baseRed = Colors.red.shade700;

    final suggestions = _generateSuggestions(prob, explanation);
    final weeks = _estimateTimelineWeeks(prob);
    final completionDate = DateTime.now().add(Duration(days: (7 * weeks)));
    final df = DateFormat('MMM d, yyyy');

    return GlassContainer(
      padding: const EdgeInsets.all(18),
      margin: const EdgeInsets.only(top: 20),
      border: Border.all(color: baseRed.withOpacity(0.18)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text('Build Success Prediction', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: baseRed)),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(color: baseRed.withOpacity(0.08), borderRadius: BorderRadius.circular(16)),
                child: Text(risk.toUpperCase(), style: TextStyle(color: baseRed, fontWeight: FontWeight.bold)),
              )
            ],
          ),

          const SizedBox(height: 12),

          Row(
            children: [
              // Gauge
              Container(
                width: 120,
                height: 120,
                decoration: BoxDecoration(
                  gradient: LinearGradient(colors: [baseRed.withOpacity(0.06), baseRed.withOpacity(0.02)], begin: Alignment.topLeft, end: Alignment.bottomRight),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Center(
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      SizedBox(
                        width: 92,
                        height: 92,
                        child: CircularProgressIndicator(value: prob / 100, strokeWidth: 10, color: baseRed, backgroundColor: Colors.white12),
                      ),
                      Column(mainAxisSize: MainAxisSize.min, children: [Text('$prob%', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)), const SizedBox(height: 4), Text(_summaryText(prob), style: const TextStyle(fontSize: 11))])
                    ],
                  ),
                ),
              ),

              const SizedBox(width: 18),

              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Estimated completion', style: TextStyle(color: Colors.white70)),
                    const SizedBox(height: 6),
                    Row(children: [Icon(Icons.timeline, color: baseRed, size: 18), const SizedBox(width: 8), Text('${weeks} weeks — by ${df.format(completionDate)}', style: const TextStyle(fontWeight: FontWeight.w600))]),
                    const SizedBox(height: 12),
                    LinearProgressIndicator(value: prob / 100, color: baseRed, backgroundColor: Colors.white12, minHeight: 8),
                    const SizedBox(height: 12),
                    Row(children: [ElevatedButton.icon(onPressed: () => _copy(result), icon: const Icon(Icons.copy), label: const Text('Copy')), const SizedBox(width: 8), ElevatedButton.icon(style: ElevatedButton.styleFrom(backgroundColor: baseRed), onPressed: () => _export(context, data), icon: const Icon(Icons.save), label: const Text('Save Report'))])
                  ],
                ),
              )
            ],
          ),

          const SizedBox(height: 16),
          const Divider(color: Colors.white10),
          const SizedBox(height: 12),

          // Suggestions
          Text('Recommended Actions', style: TextStyle(fontWeight: FontWeight.bold, color: baseRed)),
          const SizedBox(height: 8),
          ...suggestions.map((s) => Padding(padding: const EdgeInsets.only(bottom: 8), child: Row(children: [Icon(Icons.bolt, size: 14, color: baseRed), const SizedBox(width: 8), Expanded(child: Text(s))]))),

          const SizedBox(height: 12),
          const Text('Details & Rationale', style: TextStyle(fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          ...explanation.map((e) => Padding(padding: const EdgeInsets.only(bottom: 6), child: Row(children: [const Icon(Icons.info_outline, size: 14, color: Colors.white54), const SizedBox(width: 8), Expanded(child: Text(e.toString(), style: const TextStyle(color: Colors.white70)))]))),
        ],
      ),
    );
  }

  List<String> _generateSuggestions(int prob, List explanation) {
    final List<String> s = [];
    if (prob >= 80) {
      s.add('Proceed with MVP; prioritize integration tests and CI pipeline.');
      s.add('Automate deployments and set up monitoring/alerts.');
      s.add('Plan a phased rollout with feature flags.');
    } else if (prob >= 60) {
      s.add('Increase test coverage and add unit/integration tests.');
      s.add('Harden CI with linting and build gates.');
      s.add('Allocate time for end-to-end testing and QA.');
    } else {
      s.add('Refactor complex modules to reduce coupling.');
      s.add('Add a basic CI pipeline and run static analysis early.');
      s.add('Increase developer reviews and write integration tests.');
    }
    for (var e in explanation.take(2)) {
      s.add('Investigate: ${e.toString()}');
    }
    return s;
  }

  int _estimateTimelineWeeks(int prob) {
    if (prob >= 80) return 6;
    if (prob >= 60) return 10;
    return 20;
  }

  String _summaryText(int prob) {
    if (prob >= 80) return 'Very likely';
    if (prob >= 60) return 'Moderate';
    return 'At risk';
  }

  void _copy(String text) {
    Clipboard.setData(ClipboardData(text: text));
  }

  void _export(BuildContext context, Map<String, dynamic> data) {
    final js = const JsonEncoder.withIndent('  ').convert(data);
    Clipboard.setData(ClipboardData(text: js));
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Report copied to clipboard')));
  }
}

