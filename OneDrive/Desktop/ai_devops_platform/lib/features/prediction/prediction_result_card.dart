import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../core/glass_container.dart';

class PredictionResultCard extends StatelessWidget {
  final String result;

  const PredictionResultCard({super.key, required this.result});

  @override
  Widget build(BuildContext context) {
    Map<String, dynamic> data;
    try {
      data = jsonDecode(result);
    } catch (e) {
      return GlassContainer(child: Text('Error: $result'));
    }

    if (data.containsKey('error')) {
      return GlassContainer(child: Text(data['error'], style: const TextStyle(color: Colors.redAccent)));
    }

    final int prob = (data['success_probability'] ?? 0).clamp(0, 100) as int;
    final List explanation = List.from(data['explanation'] ?? []);
    final String risk = (data['risk_level'] ?? 'Unknown').toString();

    return GlassContainer(
      margin: const EdgeInsets.only(top: 24),
      padding: const EdgeInsets.all(18),
      border: Border.all(color: _getRiskColor(risk).withOpacity(0.18)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.analytics_outlined, color: Colors.cyanAccent),
              const SizedBox(width: 12),
              const Text('Build Success Prediction', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
              const Spacer(),
              _statusBadge(risk),
            ],
          ),
          const SizedBox(height: 16),

          // Top metrics and animated gauge
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              SizedBox(
                width: 120,
                height: 120,
                child: TweenAnimationBuilder<double>(
                  tween: Tween(begin: 0.0, end: prob / 100),
                  duration: const Duration(milliseconds: 800),
                  builder: (context, value, child) => Stack(
                    fit: StackFit.expand,
                    children: [
                      CircularProgressIndicator(
                        value: value,
                        strokeWidth: 10,
                        backgroundColor: Colors.white12,
                        color: _getRiskColor(risk),
                      ),
                      Center(child: Text('${(value * 100).round()}%', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18))),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 20),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Success Probability', style: TextStyle(color: Colors.white70)),
                    const SizedBox(height: 6),
                    Text(
                      prob >= 80 ? 'Highly Likely Success' : (prob >= 60 ? 'Moderate Build Risk' : 'High Failure Risk'),
                      style: TextStyle(color: _getRiskColor(risk), fontWeight: FontWeight.bold, fontSize: 14),
                    ),
                    const SizedBox(height: 8),
                    Text('AI Confidence: ${data['ai_confidence'] ?? "${(prob * 0.9).toStringAsFixed(1)}%"}', style: const TextStyle(color: Colors.white54, fontSize: 12)),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      children: [
                        ElevatedButton.icon(icon: const Icon(Icons.file_download_outlined, size: 16), label: const Text('Export'), onPressed: () => _exportReport(context, data)),
                        OutlinedButton.icon(icon: const Icon(Icons.copy, size: 16), label: const Text('Copy Summary'), onPressed: () => _copySummary(data)),
                      ],
                    )
                  ],
                ),
              )
            ],
          ),

          const SizedBox(height: 16),
          const Divider(color: Colors.white10),
          const SizedBox(height: 12),
          const Text('AI Logic Summary', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white70)),
          const SizedBox(height: 10),
          ...explanation.map((item) => Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(
                  children: [
                    const Icon(Icons.check_circle_outline, size: 14, color: Colors.cyanAccent),
                    const SizedBox(width: 10),
                    Expanded(child: Text(item.toString(), style: const TextStyle(fontSize: 13, color: Colors.white70))),
                  ],
                ),
              )),
        ],
      ),
    );
  }

  Color _getRiskColor(String risk) {
    if (risk == 'Low') return Colors.greenAccent;
    if (risk == 'Medium') return Colors.orangeAccent;
    return Colors.redAccent;
  }

  Widget _statusBadge(String risk) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: _getRiskColor(risk).withOpacity(0.1),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _getRiskColor(risk).withOpacity(0.3)),
      ),
      child: Text(risk.toUpperCase(), style: TextStyle(color: _getRiskColor(risk), fontSize: 10, fontWeight: FontWeight.bold)),
    );
  }

  void _copySummary(Map<String, dynamic> data) {
    final summary = StringBuffer();
    summary.writeln('Build Success Prediction: ${data['success_probability'] ?? ''}%');
    if (data['explanation'] != null) {
      summary.writeln('\nKey Points:');
      for (var e in data['explanation']) summary.writeln('- $e');
    }
    Clipboard.setData(ClipboardData(text: summary.toString()));
  }

  void _exportReport(BuildContext context, Map<String, dynamic> data) {
    final jsonText = const JsonEncoder.withIndent('  ').convert(data);
    Clipboard.setData(ClipboardData(text: jsonText));
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Report copied to clipboard')));
  }
}
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../core/glass_container.dart';

class PredictionResultCard extends StatelessWidget {
  final String result;

  const PredictionResultCard({super.key, required this.result});

  @override
  Widget build(BuildContext context) {
    Map<String, dynamic> data;
    try {
      data = jsonDecode(result);
    } catch (e) {
      return GlassContainer(child: Text("Error: $result"));
    }

    if (data.containsKey('error')) {
      return GlassContainer(child: Text(data['error'], style: const TextStyle(color: Colors.redAccent)));
    }

    final int prob = (data['success_probability'] ?? 0).clamp(0, 100);
    final List explanation = data['explanation'] ?? [];
    final String risk = data['risk_level'] ?? "Unknown";

    return GlassContainer(
      margin: const EdgeInsets.only(top: 24),
      padding: const EdgeInsets.all(18),
      border: Border.all(color: _getRiskColor(risk).withOpacity(0.18)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.analytics_outlined, color: Colors.cyanAccent),
              const SizedBox(width: 12),
              const Text("Build Success Prediction", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
              const Spacer(),
              _statusBadge(risk),
            ],
          ),
          const SizedBox(height: 16),

          // Top metrics and animated gauge
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              SizedBox(
                width: 120,
                height: 120,
                child: TweenAnimationBuilder<double>(
                  tween: Tween(begin: 0, end: prob / 100),
                  duration: const Duration(milliseconds: 800),
                  builder: (context, value, child) => Stack(
                    fit: StackFit.expand,
                    children: [
                      CircularProgressIndicator(
                        value: value,
                        strokeWidth: 10,
                        backgroundColor: Colors.white12,
                        color: _getRiskColor(risk),
                      ),
                      Center(child: Text('${(value * 100).round()}%', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18))),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 20),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Success Probability', style: TextStyle(color: Colors.white70)),
                    const SizedBox(height: 6),
                    Text(
                      prob >= 80 ? 'Highly Likely Success' : (prob >= 60 ? 'Moderate Build Risk' : 'High Failure Risk'),
                      style: TextStyle(color: _getRiskColor(risk), fontWeight: FontWeight.bold, fontSize: 14),
                    ),
                    const SizedBox(height: 8),
                    Text('AI Confidence: ${data['ai_confidence'] ?? "${(prob * 0.9).toStringAsFixed(1)}%"}', style: const TextStyle(color: Colors.white54, fontSize: 12)),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      children: [
                        ElevatedButton.icon(icon: const Icon(Icons.file_download_outlined, size: 16), label: const Text('Export'), onPressed: () => _exportReport(context, data)),
                        OutlinedButton.icon(icon: const Icon(Icons.copy, size: 16), label: const Text('Copy Summary'), onPressed: () => _copySummary(data)),
                      ],
                    )
                  ],
                ),
              )
            ],
          ),

          const SizedBox(height: 16),
          const Divider(color: Colors.white10),
          const SizedBox(height: 12),
          const Text('AI Logic Summary', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white70)),
          const SizedBox(height: 10),
          ...explanation.map((item) => Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Row(
              children: [
                const Icon(Icons.check_circle_outline, size: 14, color: Colors.cyanAccent),
                const SizedBox(width: 10),
                Expanded(child: Text(item, style: const TextStyle(fontSize: 13, color: Colors.white70))),
              ],
            ),
          )),
        ],
      ),
    );
  }

  Color _getRiskColor(String risk) {
    if (risk == 'Low') return Colors.greenAccent;
    if (risk == 'Medium') return Colors.orangeAccent;
    return Colors.redAccent;
  }

  Widget _statusBadge(String risk) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: _getRiskColor(risk).withOpacity(0.1),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _getRiskColor(risk).withOpacity(0.3)),
      ),
      child: Text(risk.toUpperCase(), style: TextStyle(color: _getRiskColor(risk), fontSize: 10, fontWeight: FontWeight.bold)),
    );
  }

  void _copySummary(Map<String, dynamic> data) {
    final summary = StringBuffer();
    summary.writeln('Build Success Prediction: ${data['success_probability'] ?? ''}%');
    if (data['explanation'] != null) {
      summary.writeln('\nKey Points:');
      for (var e in data['explanation']) summary.writeln('- $e');
    }
    Clipboard.setData(ClipboardData(text: summary.toString()));
  }

  void _exportReport(BuildContext context, Map<String, dynamic> data) {
    final jsonText = const JsonEncoder.withIndent('  ').convert(data);
    Clipboard.setData(ClipboardData(text: jsonText));
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Report copied to clipboard')));
  }
}
import 'dart:convert';
import 'package:flutter/material.dart';
import '../../core/glass_container.dart';

class PredictionResultCard extends StatelessWidget {
  final String result;

  const PredictionResultCard({super.key, required this.result});

  @override
  Widget build(BuildContext context) {
    Map<String, dynamic> data;
    try {
      data = jsonDecode(result);
    } catch (e) {
      return GlassContainer(child: Text("Error: $result"));
    }

    if (data.containsKey('error')) {
      return GlassContainer(child: Text(data['error'], style: const TextStyle(color: Colors.redAccent)));
    }

    final int prob = data['success_probability'] ?? 0;
    final List explanation = data['explanation'] ?? [];
    final String risk = data['risk_level'] ?? "Unknown";

    return GlassContainer(
      margin: const EdgeInsets.only(top: 24),
      padding: const EdgeInsets.all(24),
      border: Border.all(color: _getRiskColor(risk).withOpacity(0.3)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
      final int prob = (data['success_probability'] ?? 0).clamp(0, 100);
      final List explanation = data['explanation'] ?? [];
      final String risk = data['risk_level'] ?? "Unknown";

      return GlassContainer(
        margin: const EdgeInsets.only(top: 24),
        padding: const EdgeInsets.all(18),
        border: Border.all(color: _getRiskColor(risk).withOpacity(0.18)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.analytics_outlined, color: Colors.cyanAccent),
                const SizedBox(width: 12),
                const Text("Build Success Prediction", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
                const Spacer(),
                _statusBadge(risk),
              ],
            ),
            const SizedBox(height: 16),

            // Top metrics and animated gauge
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                SizedBox(
                  width: 120,
                  height: 120,
                  child: TweenAnimationBuilder<double>(
                    tween: Tween(begin: 0, end: prob / 100),
                    duration: const Duration(milliseconds: 800),
                    builder: (context, value, child) => Stack(
                      fit: StackFit.expand,
                      children: [
                        CircularProgressIndicator(
                          value: value,
                          strokeWidth: 10,
                          backgroundColor: Colors.white12,
                          color: _getRiskColor(risk),
                        ),
                        Center(child: Text('${(value * 100).round()}%', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18))),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 20),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Success Probability', style: TextStyle(color: Colors.white70)),
                      const SizedBox(height: 6),
                      Text(
                        prob >= 80 ? 'Highly Likely Success' : (prob >= 60 ? 'Moderate Build Risk' : 'High Failure Risk'),
                        style: TextStyle(color: _getRiskColor(risk), fontWeight: FontWeight.bold, fontSize: 14),
                      ),
                      const SizedBox(height: 8),
                      Text('AI Confidence: ${data['ai_confidence'] ?? "${(prob * 0.9).toStringAsFixed(1)}%"}', style: const TextStyle(color: Colors.white54, fontSize: 12)),
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 8,
                        children: [
                          ElevatedButton.icon(icon: const Icon(Icons.file_download_outlined, size: 16), label: const Text('Export'), onPressed: () => _exportReport(context, data)),
                          OutlinedButton.icon(icon: const Icon(Icons.copy, size: 16), label: const Text('Copy Summary'), onPressed: () => _copySummary(data)),
                        ],
                      )
                    ],
                  ),
                )
              ],
            ),

            const SizedBox(height: 16),
            const Divider(color: Colors.white10),
            const SizedBox(height: 12),
            const Text('AI Logic Summary', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white70)),
            const SizedBox(height: 10),
            ...explanation.map((item) => Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                children: [
                  const Icon(Icons.check_circle_outline, size: 14, color: Colors.cyanAccent),
                  const SizedBox(width: 10),
                  Expanded(child: Text(item, style: const TextStyle(fontSize: 13, color: Colors.white70))),
                ],
              ),
            )),
          ],
        ),
      );
        borderRadius: BorderRadius.circular(20),

    void _copySummary(Map<String, dynamic> data) {
      final summary = StringBuffer();
      summary.writeln('Build Success Prediction: ${data['success_probability'] ?? ''}%');
      if (data['explanation'] != null) {
        summary.writeln('\nKey Points:');
        for (var e in data['explanation']) summary.writeln('- $e');
      }
      Clipboard.setData(ClipboardData(text: summary.toString()));
    }

    void _exportReport(BuildContext context, Map<String, dynamic> data) {
      final jsonText = const JsonEncoder.withIndent('  ').convert(data);
      // For now copy to clipboard as a simple export in-browser. Desktop integration can save to file.
      Clipboard.setData(ClipboardData(text: jsonText));
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Report copied to clipboard')));
    }
        border: Border.all(color: _getRiskColor(risk).withOpacity(0.3)),
      ),
      child: Text(risk.toUpperCase(), style: TextStyle(color: _getRiskColor(risk), fontSize: 10, fontWeight: FontWeight.bold)),
    );
  }
}

