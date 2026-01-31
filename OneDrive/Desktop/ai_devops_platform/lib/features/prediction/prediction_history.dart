import 'package:flutter/material.dart';
import 'prediction_service.dart';
import 'prediction_result_card_v2.dart';

class PredictionHistory extends StatefulWidget {
  const PredictionHistory({super.key});

  @override
  State<PredictionHistory> createState() => _PredictionHistoryState();
}

class _PredictionHistoryState extends State<PredictionHistory> with SingleTickerProviderStateMixin {
  List<Map<String, dynamic>> _items = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final items = await PredictionService.fetchHistory(limit: 30);
    setState(() {
      _items = items;
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const Center(child: CircularProgressIndicator());
    if (_items.isEmpty) return const SizedBox();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 24),
        const Text('Recent Predictions', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
        const SizedBox(height: 12),
        AnimatedList(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          initialItemCount: _items.length,
          itemBuilder: (context, index, animation) {
            final item = _items[index];
            return SizeTransition(
              sizeFactor: animation,
              child: Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: _buildHistoryCard(item),
              ),
            );
          },
        ),
      ],
    );
  }

  Widget _buildHistoryCard(Map<String, dynamic> item) {
    // The backend stored result_json; ensure it's a string
    final resultStr = item['result_json'] ?? item.toString();
    return PredictionResultCardV2(result: resultStr);
  }
}
