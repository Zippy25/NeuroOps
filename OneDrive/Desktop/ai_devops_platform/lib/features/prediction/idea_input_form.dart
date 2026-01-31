import 'package:flutter/material.dart';
import 'prediction_service.dart';

class IdeaInputForm extends StatefulWidget {
  final Function(String) onResult;

  const IdeaInputForm({super.key, required this.onResult});

  @override
  State<IdeaInputForm> createState() => _IdeaInputFormState();
}

class _IdeaInputFormState extends State<IdeaInputForm> {
  final ideaController = TextEditingController();
  final cicdController = TextEditingController();

  String language = 'Dart';
  String framework = 'Flutter';

  bool loading = false;

  final _languages = ['Dart', 'Python', 'JavaScript', 'Java', 'Go'];
  final _frameworks = ['Flutter', 'React', 'Angular', 'Spring', 'None'];

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 6,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      color: Theme.of(context).cardColor,
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Project Inputs',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 12),
            _textField(
              'Project Idea',
              ideaController,
              hint: 'Describe the project in one sentence',
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: _dropdownField(
                    'Language',
                    language,
                    _languages,
                    (v) => setState(() => language = v!),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _dropdownField(
                    'Framework',
                    framework,
                    _frameworks,
                    (v) => setState(() => framework = v!),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            _textField(
              'CI/CD Stack (optional)',
              cicdController,
              hint: 'e.g. GitHub Actions, Jenkins, GitLab CI',
            ),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton(
                  onPressed: loading ? null : _reset,
                  child: const Text('Reset'),
                ),
                const SizedBox(width: 8),
                ElevatedButton.icon(
                  icon: loading
                      ? const SizedBox(
                          width: 14,
                          height: 14,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.analytics_outlined),
                  label: const Text('Predict Build Success'),
                  onPressed: loading ? null : _predict,
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 18,
                      vertical: 12,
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

  Widget _textField(
    String label,
    TextEditingController controller, {
    String? hint,
  }) {
    return TextField(
      controller: controller,
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        prefixIcon: const Icon(Icons.edit, size: 18),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
      ),
      minLines: 1,
      maxLines: 3,
    );
  }

  Widget _dropdownField(
    String label,
    String value,
    List<String> options,
    ValueChanged<String?> onChanged,
  ) {
    return DropdownButtonFormField<String>(
      value: value,
      decoration: InputDecoration(
        labelText: label,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
      ),
      items: options
          .map((o) => DropdownMenuItem(value: o, child: Text(o)))
          .toList(),
      onChanged: onChanged,
    );
  }

  Future<void> _predict() async {
    setState(() => loading = true);

    final result = await PredictionService.predict(
      idea: ideaController.text,
      language: language,
      framework: framework,
      cicd: cicdController.text,
    );

    widget.onResult(result);

    setState(() => loading = false);
  }

  void _reset() {
    ideaController.clear();
    cicdController.clear();
    setState(() {
      language = 'Dart';
      framework = 'Flutter';
    });
  }
}
