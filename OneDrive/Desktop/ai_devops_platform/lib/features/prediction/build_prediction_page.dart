import 'package:flutter/material.dart';
import 'idea_input_form.dart';
import 'prediction_result_card_v2.dart';
import 'prediction_history.dart';

class BuildPredictionPage extends StatefulWidget {
  const BuildPredictionPage({super.key});

  @override
  State<BuildPredictionPage> createState() => _BuildPredictionPageState();
}

class _BuildPredictionPageState extends State<BuildPredictionPage> {
  String result = '';

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Build Success Prediction',
              style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 24),

            IdeaInputForm(onResult: (res) => setState(() => result = res)),

            if (result.isNotEmpty) PredictionResultCardV2(result: result),
            const SizedBox(height: 8),
            PredictionHistory(key: ValueKey(result)),
          ],
        ),
      ),
    );
  }
}
