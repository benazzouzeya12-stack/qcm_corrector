import 'package:flutter/material.dart';
import '../database/repository.dart';
import '../models/exam.dart';
import '../models/exam_version.dart';
import '../models/question.dart';
import '../services/grading_service.dart';
import '../services/version_generator.dart';

class ManualEntryScreen extends StatefulWidget {
  final Exam exam;
  const ManualEntryScreen({super.key, required this.exam});

  @override
  State<ManualEntryScreen> createState() => _ManualEntryScreenState();
}

class _ManualEntryScreenState extends State<ManualEntryScreen> {
  static const _letters = ['A', 'B', 'C', 'D'];

  List<ExamVersion> _versions = [];
  List<Question> _questions = [];
  List<ResolvedQuestion> _items = [];
  ExamVersion? _version;
  bool _loading = true;

  final _last = TextEditingController();
  final _first = TextEditingController();
  final _cls = TextEditingController();
  final _group = TextEditingController();
  final Map<int, Set<String>> _answers = {};
  final _scroll = ScrollController();

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _last.dispose();
    _first.dispose();
    _cls.dispose();
    _group.dispose();
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final v = await Repository.getVersions(widget.exam.id!);
    final q = await Repository.getQuestions(widget.exam.id!);
    if (!mounted) return;
    setState(() {
      _versions = v;
      _questions = q;
      _version = v.isNotEmpty ? v.first : null;
      _items = _version == null ? [] : VersionGenerator.resolve(_version!, q);
      _loading = false;
    });
  }

  bool get _stale {
    if (_versions.isEmpty) return false;
    final a = _versions.first.questionOrder.toSet();
    final b = _questions.map((q) => q.id!).toSet();
    return a.length != b.length || !a.containsAll(b);
  }

  void _snack(String m) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(m)));

  Future<void> _validate() async {
    final v = _version;
    if (v == null) return;
    final last = _last.text.trim();
    final first = _first.text.trim();
    if (last.isEmpty || first.isEmpty) {
      _snack('Saisis le nom et le prénom de l\'étudiant.');
      return;
    }

    final missing =
        _items.where((r) => (_answers[r.position] ?? <String>{}).isEmpty).length;
    if (missing > 0) {
      final ok = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Questions sans réponse'),
          content: Text(
              '$missing question(s) sans réponse (elles auront 0 point). Valider quand même ?'),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: const Text('Revenir')),
            FilledButton(
                onPressed: () => Navigator.pop(ctx, true),
                child: const Text('Valider')),
          ],
        ),
      );
      if (ok != true) return;
    }

    final answers = <int, String>{
      for (final e in _answers.entries)
        if (e.value.isNotEmpty) e.key: (e.value.toList()..sort()).join(),
    };
    final res = GradingService.grade(_items, answers);

    await Repository.saveCopy(
      lastName: last,
      firstName: first,
      className: _cls.text.trim(),
      groupName: _group.text.trim(),
      versionId: v.id!,
      answers: answers,
      score: res.score,
    );
    if (!mounted) return;

    final again = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        title: const Text('Copie enregistrée'),
        content: Text(
          '$first $last • Version ${v.code}\n\n'
          'Note : ${GradingService.fmt(res.score)} / ${GradingService.fmt(res.total)}\n'
          'Bonnes réponses : ${res.correctCount} / ${res.questionCount}'
          '${res.wrongPositions.isEmpty ? "" : "\nErreurs : " + res.wrongPositions.map((p) => "Q$p").join(", ")}',
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Terminer')),
          FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Nouvelle copie')),
        ],
      ),
    );
    if (!mounted) return;
    if (again == true) {
      setState(() {
        _last.clear();
        _first.clear();
        _answers.clear();
      });
      if (_scroll.hasClients) {
        _scroll.animateTo(0,
            duration: const Duration(milliseconds: 250), curve: Curves.easeOut);
      }
    } else {
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final problems = <String>[];
    if (!_loading) {
      if (_questions.isEmpty) problems.add('Ajoute d\'abord des questions.');
      if (_versions.isEmpty) {
        problems.add('Génère d\'abord les versions (menu ⋮ > Versions).');
      } else if (_stale) {
        problems.add('Les questions ont changé : régénère les versions.');
      }
    }
    final ready = !_loading && problems.isEmpty;

    return Scaffold(
      appBar: AppBar(title: Text('Saisie • ${widget.exam.title}')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : problems.isNotEmpty
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text('⚠ ${problems.join("\n")}',
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: Colors.red)),
                  ),
                )
              : ListView(
                  controller: _scroll,
                  padding: const EdgeInsets.all(16),
                  children: [
                    const Text('Version de la copie',
                        style: TextStyle(fontWeight: FontWeight.bold)),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 8,
                      children: [
                        for (final v in _versions)
                          ChoiceChip(
                            label: Text('Version ${v.code}'),
                            selected: _version?.id == v.id,
                            onSelected: (_) => setState(() {
                              _version = v;
                              _items = VersionGenerator.resolve(v, _questions);
                            }),
                          ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: _last,
                      textCapitalization: TextCapitalization.words,
                      decoration: const InputDecoration(
                          labelText: 'Nom *', border: OutlineInputBorder()),
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: _first,
                      textCapitalization: TextCapitalization.words,
                      decoration: const InputDecoration(
                          labelText: 'Prénom *', border: OutlineInputBorder()),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _cls,
                            decoration: const InputDecoration(
                                labelText: 'Classe',
                                border: OutlineInputBorder()),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: TextField(
                            controller: _group,
                            decoration: const InputDecoration(
                                labelText: 'Groupe',
                                border: OutlineInputBorder()),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    const Text('Réponses cochées par l\'étudiant',
                        style: TextStyle(fontWeight: FontWeight.bold)),
                    const SizedBox(height: 6),
                    for (final r in _items)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 2),
                        child: Row(
                          children: [
                            SizedBox(
                              width: 34,
                              child: Text('${r.position}.',
                                  style: const TextStyle(
                                      fontWeight: FontWeight.bold)),
                            ),
                            for (final l in _letters)
                              Padding(
                                padding: const EdgeInsets.only(right: 8),
                                child: FilterChip(
                                  label: Text(l),
                                  selected: (_answers[r.position] ?? <String>{})
                                      .contains(l),
                                  onSelected: (s) => setState(() {
                                    final set = _answers.putIfAbsent(
                                        r.position, () => <String>{});
                                    s ? set.add(l) : set.remove(l);
                                  }),
                                ),
                              ),
                          ],
                        ),
                      ),
                    const SizedBox(height: 12),
                  ],
                ),
      bottomNavigationBar: ready
          ? SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: FilledButton.icon(
                  onPressed: _validate,
                  icon: const Icon(Icons.check),
                  label: const Text('Valider la copie'),
                ),
              ),
            )
          : null,
    );
  }
}