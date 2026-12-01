import 'package:flutter/material.dart';
import '../database/repository.dart';
import '../models/question.dart';

class QuestionFormScreen extends StatefulWidget {
  final int examId;
  final Question? question;
  const QuestionFormScreen({super.key, required this.examId, this.question});

  @override
  State<QuestionFormScreen> createState() => _QuestionFormScreenState();
}

class _QuestionFormScreenState extends State<QuestionFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _text;
  late final List<TextEditingController> _opts;
  late final TextEditingController _points;
  final Set<String> _correct = {};
  static const _letters = ['A', 'B', 'C', 'D'];

  @override
  void initState() {
    super.initState();
    final q = widget.question;
    _text = TextEditingController(text: q?.text ?? '');
    _opts = List.generate(
        4, (i) => TextEditingController(text: q?.options[i] ?? ''));
    _points = TextEditingController(text: '${q?.points ?? 1}');
    if (q != null) _correct.addAll(q.correct.split(''));
  }

  @override
  void dispose() {
    _text.dispose();
    for (final c in _opts) {
      c.dispose();
    }
    _points.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    if (_correct.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Coche au moins une bonne réponse.')),
      );
      return;
    }
    final sorted = _correct.toList()..sort();
    await Repository.saveQuestion(Question(
      id: widget.question?.id,
      examId: widget.examId,
      text: _text.text.trim(),
      options: _opts.map((c) => c.text.trim()).toList(),
      correct: sorted.join(),
      points: double.parse(_points.text.replaceAll(',', '.')),
    ));
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.question == null ? 'Nouvelle question' : 'Modifier'),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TextFormField(
              controller: _text,
              maxLines: 3,
              decoration: const InputDecoration(
                  labelText: 'Énoncé *', border: OutlineInputBorder()),
              validator: (v) =>
                  (v == null || v.trim().isEmpty) ? 'Énoncé obligatoire' : null,
            ),
            const SizedBox(height: 16),
            const Text('Propositions (coche les bonnes réponses)',
                style: TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            for (int i = 0; i < 4; i++)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(
                  children: [
                    Checkbox(
                      value: _correct.contains(_letters[i]),
                      onChanged: (v) => setState(() {
                        v == true
                            ? _correct.add(_letters[i])
                            : _correct.remove(_letters[i]);
                      }),
                    ),
                    Expanded(
                      child: TextFormField(
                        controller: _opts[i],
                        decoration: InputDecoration(
                            labelText: 'Proposition ${_letters[i]} *',
                            border: const OutlineInputBorder()),
                        validator: (v) => (v == null || v.trim().isEmpty)
                            ? 'Obligatoire'
                            : null,
                      ),
                    ),
                  ],
                ),
              ),
            const SizedBox(height: 8),
            TextFormField(
              controller: _points,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(
                  labelText: 'Points', border: OutlineInputBorder()),
              validator: (v) {
                final n = double.tryParse((v ?? '').replaceAll(',', '.'));
                return (n == null || n <= 0) ? 'Nombre > 0' : null;
              },
            ),
            const SizedBox(height: 24),
            FilledButton.icon(
              onPressed: _save,
              icon: const Icon(Icons.save),
              label: const Text('Enregistrer la question'),
            ),
          ],
        ),
      ),
    );
  }
}