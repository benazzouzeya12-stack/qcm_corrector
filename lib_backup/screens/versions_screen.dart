import 'package:flutter/material.dart';
import '../database/repository.dart';
import '../models/exam.dart';
import '../models/exam_version.dart';
import '../models/question.dart';
import '../services/version_generator.dart';

class VersionsScreen extends StatefulWidget {
  final Exam exam;
  const VersionsScreen({super.key, required this.exam});

  @override
  State<VersionsScreen> createState() => _VersionsScreenState();
}

class _VersionsScreenState extends State<VersionsScreen> {
  List<ExamVersion> _versions = [];
  List<Question> _questions = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final v = await Repository.getVersions(widget.exam.id!);
    final q = await Repository.getQuestions(widget.exam.id!);
    if (!mounted) return;
    setState(() {
      _versions = v;
      _questions = q;
      _loading = false;
    });
  }

  // true si les questions ont change depuis la derniere generation
  bool get _stale {
    if (_versions.isEmpty) return false;
    final a = _versions.first.questionOrder.toSet();
    final b = _questions.map((q) => q.id!).toSet();
    return a.length != b.length || !a.containsAll(b);
  }

  Future<void> _generate() async {
    final used = await Repository.countCopies(widget.exam.id!);
    if (used > 0) {
      if (!mounted) return;
      await showDialog(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Régénération impossible'),
          content: Text('$used copie(s) déjà corrigée(s) avec ces versions. '
              'Régénérer les versions rendrait leur correction incohérente.'),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('OK')),
          ],
        ),
      );
      return;
    }
    if (_questions.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Ajoute d\'abord des questions.')),
      );
      return;
    }
    if (_versions.isNotEmpty) {
      final ok = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Régénérer les versions ?'),
          content: const Text(
              'Les versions actuelles seront remplacées par de nouvelles. '
              'Ne le fais pas si des grilles sont déjà imprimées.'),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: const Text('Annuler')),
            FilledButton(
                onPressed: () => Navigator.pop(ctx, true),
                child: const Text('Régénérer')),
          ],
        ),
      );
      if (ok != true) return;
    }
    final versions = VersionGenerator.generate(widget.exam, _questions);
    await Repository.replaceVersions(widget.exam.id!, versions);
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    final e = widget.exam;
    final noShuffle = !e.shuffleQuestions && !e.shuffleOptions && e.versionsCount > 1;
    return Scaffold(
      appBar: AppBar(title: Text('Versions • ${e.title}')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(12),
              children: [
                Card(
                  color: Theme.of(context).colorScheme.primaryContainer,
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Text(
                      '${_questions.length} question(s) • ${e.versionsCount} version(s) à générer\n'
                      'Mélange questions : ${e.shuffleQuestions ? "oui" : "non"} • '
                      'propositions : ${e.shuffleOptions ? "oui" : "non"}'
                      '${_questions.length == 20 ? "" : "\n⚠ Les grilles PDF prévoient 20 questions"}'
                      '${noShuffle ? "\n⚠ Mélange désactivé : les versions seront identiques" : ""}',
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                FilledButton.icon(
                  onPressed: _generate,
                  icon: const Icon(Icons.shuffle),
                  label: Text(_versions.isEmpty
                      ? 'Générer les versions'
                      : 'Régénérer les versions'),
                ),
                if (_stale)
                  const Padding(
                    padding: EdgeInsets.only(top: 8),
                    child: Text(
                      '⚠ Les questions ont changé depuis la dernière génération : régénère les versions.',
                      style: TextStyle(color: Colors.red),
                    ),
                  ),
                const SizedBox(height: 12),
                if (_versions.isEmpty)
                  const Padding(
                    padding: EdgeInsets.all(24),
                    child: Center(child: Text('Aucune version générée.')),
                  ),
                for (final v in _versions)
                  Card(
                    child: ListTile(
                      leading: CircleAvatar(child: Text(v.code)),
                      title: Text('Version ${v.code}'),
                      subtitle: Text(
                          'Ordre : ${VersionGenerator.resolve(v, _questions).map((r) => _questions.indexWhere((q) => q.id == r.question.id) + 1).join(", ")}'),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => VersionPreviewScreen(
                              version: v, questions: _questions),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
    );
  }
}

class VersionPreviewScreen extends StatelessWidget {
  final ExamVersion version;
  final List<Question> questions;
  const VersionPreviewScreen(
      {super.key, required this.version, required this.questions});

  @override
  Widget build(BuildContext context) {
    final items = VersionGenerator.resolve(version, questions);
    const letters = ['A', 'B', 'C', 'D'];
    return Scaffold(
      appBar: AppBar(title: Text('Version ${version.code}')),
      body: ListView(
        padding: const EdgeInsets.all(12),
        children: [
          Card(
            color: Theme.of(context).colorScheme.secondaryContainer,
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Corrigé',
                      style: TextStyle(fontWeight: FontWeight.bold)),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      for (final r in items)
                        Chip(label: Text('${r.position} : ${r.correct}')),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text('QR : ${version.qrData}',
                      style: const TextStyle(fontSize: 12)),
                ],
              ),
            ),
          ),
          for (final r in items)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('${r.position}. ${r.question.text}',
                        style: const TextStyle(fontWeight: FontWeight.bold)),
                    const SizedBox(height: 6),
                    for (var j = 0; j < 4; j++)
                      Row(
                        children: [
                          Icon(
                            r.correct.contains(letters[j])
                                ? Icons.check_circle
                                : Icons.circle_outlined,
                            size: 18,
                            color: r.correct.contains(letters[j])
                                ? Colors.green
                                : Colors.grey,
                          ),
                          const SizedBox(width: 8),
                          Expanded(child: Text('${letters[j]}. ${r.options[j]}')),
                        ],
                      ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}