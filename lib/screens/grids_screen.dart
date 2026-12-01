import 'package:flutter/material.dart';
import '../database/repository.dart';
import '../models/exam.dart';
import '../models/exam_version.dart';
import '../models/question.dart';
import '../services/pdf_service.dart';
import 'pdf_preview_screen.dart';

class GridsScreen extends StatefulWidget {
  final Exam exam;
  const GridsScreen({super.key, required this.exam});

  @override
  State<GridsScreen> createState() => _GridsScreenState();
}

class _GridsScreenState extends State<GridsScreen> {
  List<ExamVersion> _versions = [];
  List<Question> _questions = [];
  bool _loading = true;
  bool _busy = false;
  final _count = TextEditingController(text: '30');

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _count.dispose();
    super.dispose();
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

  bool get _stale {
    if (_versions.isEmpty) return false;
    final a = _versions.first.questionOrder.toSet();
    final b = _questions.map((q) => q.id!).toSet();
    return a.length != b.length || !a.containsAll(b);
  }

  List<String> get _problems {
    final p = <String>[];
    if (_questions.isEmpty) p.add('Ajoute d\'abord des questions.');
    if (_questions.length > PdfService.maxQuestions) {
      p.add('Maximum ${PdfService.maxQuestions} questions par grille '
          '(tu en as ${_questions.length}).');
    }
    if (_versions.isEmpty) {
      p.add('Génère d\'abord les versions (icône 🔀 dans l\'écran des questions).');
    } else if (_stale) {
      p.add('Les questions ont changé : régénère les versions (🔀).');
    }
    return p;
  }

  Future<void> _generate() async {
    final n = int.tryParse(_count.text.trim());
    if (n == null || n < 1 || n > 600) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Nombre de grilles : entre 1 et 600.')),
      );
      return;
    }
    setState(() => _busy = true);
    try {
      final bytes = await PdfService.buildGrids(
        exam: widget.exam,
        questions: _questions,
        versions: _versions,
        count: n,
      );
      if (!mounted) return;
      final safe = widget.exam.title.replaceAll(RegExp(r'[^A-Za-z0-9_-]+'), '_');
      await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) =>
              PdfPreviewScreen(bytes: bytes, fileName: 'grilles_$safe.pdf'),
        ),
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erreur PDF : $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final problems = _loading ? <String>[] : _problems;
    final n = int.tryParse(_count.text.trim()) ?? 0;
    final pages = n > 0 ? (n / 6).ceil() : 0;
    return Scaffold(
      appBar: AppBar(title: Text('Grilles PDF • ${widget.exam.title}')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Card(
                  color: Theme.of(context).colorScheme.primaryContainer,
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Text(
                      '${_questions.length} question(s) • ${_versions.length} version(s)\n'
                      'A4 • 6 grilles par page (2 colonnes × 3 lignes)',
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                for (final p in problems)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Text('⚠ $p', style: const TextStyle(color: Colors.red)),
                  ),
                TextField(
                  controller: _count,
                  keyboardType: TextInputType.number,
                  onChanged: (_) => setState(() {}),
                  decoration: const InputDecoration(
                    labelText: 'Nombre total de grilles (étudiants)',
                    helperText:
                        'Les versions sont réparties en rotation : A, B, C, A, B, C...',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 8),
                Text('≈ $pages page(s) A4'),
                const SizedBox(height: 16),
                FilledButton.icon(
                  onPressed: (problems.isEmpty && !_busy) ? _generate : null,
                  icon: _busy
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2))
                      : const Icon(Icons.picture_as_pdf),
                  label: const Text('Générer le PDF'),
                ),
              ],
            ),
    );
  }
}