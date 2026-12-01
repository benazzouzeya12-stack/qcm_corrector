import 'package:flutter/material.dart';
import '../database/repository.dart';
import '../models/exam.dart';
import '../models/question.dart';
import '../services/version_generator.dart';

class _QStat {
  final int index;
  final Question q;
  int total = 0;
  int ok = 0;
  _QStat(this.index, this.q);
  double get rate => total == 0 ? 0 : ok / total;
}

class StatsScreen extends StatefulWidget {
  final Exam exam;
  const StatsScreen({super.key, required this.exam});

  @override
  State<StatsScreen> createState() => _StatsScreenState();
}

class _StatsScreenState extends State<StatsScreen> {
  List<_QStat> _stats = [];
  int _copies = 0;
  bool _loading = true;
  bool _byDifficulty = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final id = widget.exam.id!;
    final copies = await Repository.getCopies(id);
    final versions = await Repository.getVersions(id);
    final questions = await Repository.getQuestions(id);

    final byCode = {for (final v in versions) v.code: v};
    final stats = <int, _QStat>{
      for (var i = 0; i < questions.length; i++)
        questions[i].id!: _QStat(i + 1, questions[i]),
    };

    for (final c in copies) {
      final v = byCode[c.versionCode];
      if (v == null) continue;
      final items = VersionGenerator.resolve(v, questions);
      for (final r in items) {
        final s = stats[r.question.id];
        if (s == null) continue;
        s.total++;
        final given = (c.answers[r.position] ?? '').split('')..sort();
        final expected = r.correct.split('')..sort();
        if (given.join() == expected.join()) s.ok++;
      }
    }

    if (!mounted) return;
    setState(() {
      _stats = stats.values.toList();
      _copies = copies.length;
      _loading = false;
    });
  }

  Color _color(double r) {
    if (r < 0.4) return Colors.red;
    if (r < 0.7) return Colors.orange;
    return Colors.green;
  }

  @override
  Widget build(BuildContext context) {
    final list = [..._stats];
    if (_byDifficulty) {
      list.sort((a, b) => a.rate.compareTo(b.rate));
    } else {
      list.sort((a, b) => a.index.compareTo(b.index));
    }
    final answered = _stats.where((s) => s.total > 0).toList();
    final avg = answered.isEmpty
        ? 0.0
        : answered.map((s) => s.rate).reduce((a, b) => a + b) / answered.length;

    return Scaffold(
      appBar: AppBar(
        title: Text('Analyse • ${widget.exam.title}'),
        actions: [
          IconButton(
            tooltip: _byDifficulty ? 'Trier par ordre' : 'Trier par difficulté',
            icon: Icon(_byDifficulty ? Icons.format_list_numbered : Icons.trending_down),
            onPressed: () => setState(() => _byDifficulty = !_byDifficulty),
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _copies == 0
              ? const Center(child: Text('Aucune copie corrigée pour le moment.'))
              : Column(
                  children: [
                    Container(
                      width: double.infinity,
                      color: Theme.of(context).colorScheme.primaryContainer,
                      padding: const EdgeInsets.all(10),
                      child: Text(
                        '$_copies copie(s) • Réussite moyenne par question : ${(avg * 100).round()} %\n'
                        '${_byDifficulty ? "Tri : les plus difficiles d\'abord" : "Tri : ordre de l\'examen"}',
                        textAlign: TextAlign.center,
                      ),
                    ),
                    Expanded(
                      child: ListView.builder(
                        padding: const EdgeInsets.all(12),
                        itemCount: list.length,
                        itemBuilder: (_, i) {
                          final s = list[i];
                          final pct = (s.rate * 100).round();
                          return Card(
                            child: Padding(
                              padding: const EdgeInsets.all(12),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text('Q${s.index}. ${s.q.text}',
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(fontWeight: FontWeight.w600)),
                                  const SizedBox(height: 8),
                                  LinearProgressIndicator(
                                    value: s.rate,
                                    minHeight: 8,
                                    color: _color(s.rate),
                                    backgroundColor: Colors.grey.shade300,
                                  ),
                                  const SizedBox(height: 6),
                                  Text('${s.ok} / ${s.total} correcte(s) • $pct %'),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                ),
    );
  }
}