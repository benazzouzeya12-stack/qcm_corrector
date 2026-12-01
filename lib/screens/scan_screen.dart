import 'dart:typed_data';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:google_mlkit_barcode_scanning/google_mlkit_barcode_scanning.dart';
import 'package:image_picker/image_picker.dart';
import '../database/repository.dart';
import '../models/exam.dart';
import '../models/exam_version.dart';
import '../models/question.dart';
import '../services/grading_service.dart';
import '../services/omr_service.dart';
import '../services/pdf_service.dart';
import '../services/scan_storage.dart';
import '../services/version_generator.dart';

class _Job {
  final Uint8List bytes;
  final int n;
  _Job(this.bytes, this.n);
}

OmrResult _runOmr(_Job j) => OmrService.analyze(j.bytes, j.n);

class ScanScreen extends StatefulWidget {
  final Exam exam;
  const ScanScreen({super.key, required this.exam});

  @override
  State<ScanScreen> createState() => _ScanScreenState();
}

class _ScanScreenState extends State<ScanScreen> {
  static const _letters = ['A', 'B', 'C', 'D'];

  List<ExamVersion> _versions = [];
  List<Question> _questions = [];
  ExamVersion? _version;
  List<ResolvedQuestion> _items = [];
  final Map<int, Set<String>> _answers = {};
  final Set<String> _amb = {};
  bool _loading = true;
  bool _busy = false;
  String? _imagePath;
  bool _scanned = false;
  bool _qrFound = false;
  String? _error;

  final _last = TextEditingController();
  final _first = TextEditingController();
  final _cls = TextEditingController();
  final _group = TextEditingController();

  int get _n => _questions.length > PdfService.maxQuestions
      ? PdfService.maxQuestions
      : _questions.length;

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

  void _snack(String m) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(m)));

  void _setVersion(ExamVersion v) {
    var items = VersionGenerator.resolve(v, _questions);
    if (items.length > PdfService.maxQuestions) {
      items = items.take(PdfService.maxQuestions).toList();
    }
    _version = v;
    _items = items;
  }

  Future<ExamVersion?> _tryQr(String path) async {
    try {
      final scanner = BarcodeScanner(formats: [BarcodeFormat.qrCode]);
      final codes = await scanner.processImage(InputImage.fromFilePath(path)).timeout(const Duration(seconds: 8));
      await scanner.close();
      final raw = codes.isEmpty ? null : codes.first.rawValue;
      if (raw == null) return null;
      final m = _versions.where((v) => v.qrData == raw).toList();
      return m.isEmpty ? null : m.first;
    } catch (_) {
      return null;
    }
  }

  Future<void> _pick(ImageSource src) async {
    final x = await ImagePicker().pickImage(source: src, imageQuality: 90, maxWidth: 1400, maxHeight: 1400);
    if (x == null) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      _imagePath = x.path;
      final qrVersion = await _tryQr(x.path);
      final bytes = await x.readAsBytes();
      final res = await compute(_runOmr, _Job(bytes, _n)).timeout(const Duration(seconds: 60));
      if (!mounted) return;
      setState(() {
        _scanned = true;
        _qrFound = qrVersion != null;
        _version = null;
        _items = [];
        if (qrVersion != null) _setVersion(qrVersion);
        _answers
          ..clear()
          ..addAll({for (final e in res.checked.entries) e.key: {...e.value}});
        _amb
          ..clear()
          ..addAll(res.ambiguous);
        _busy = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = e is OmrException ? e.message : 'Erreur : $e';
      });
    }
  }

  Map<int, String> _answerMap() => {
        for (final e in _answers.entries)
          if (e.value.isNotEmpty) e.key: (e.value.toList()..sort()).join(),
      };

  void _reset() {
    setState(() {
      _scanned = false;
      _qrFound = false;
      _imagePath = null;
      _version = null;
      _items = [];
      _answers.clear();
      _amb.clear();
      _last.clear();
      _first.clear();
    });
  }

  Future<void> _save() async {
    final v = _version;
    if (v == null) return;
    final last = _last.text.trim();
    final first = _first.text.trim();
    if (last.isEmpty || first.isEmpty) {
      _snack('Pour enregistrer, saisis le nom et le prénom.');
      return;
    }
    final answers = _answerMap();
    final res = GradingService.grade(_items, answers);
    final copyId = await Repository.saveCopy(
      lastName: last,
      firstName: first,
      className: _cls.text.trim(),
      groupName: _group.text.trim(),
      versionId: v.id!,
      answers: answers,
      score: res.score,
    );
    if (!mounted) return;
    if (_imagePath != null) {
      try {
        await ScanStorage.save(copyId, _imagePath!);
      } catch (_) {}
    }
    _snack('Copie enregistrée : $first $last');
    _reset();
  }

  @override
  Widget build(BuildContext context) {
    final problems = <String>[];
    if (!_loading) {
      if (_questions.isEmpty) problems.add('Ajoute d\'abord des questions.');
      if (_versions.isEmpty) problems.add('Génère d\'abord les versions.');
    }

    GradeResult? res;
    final byPos = <int, ResolvedQuestion>{};
    if (_version != null) {
      res = GradingService.grade(_items, _answerMap());
      for (final r in _items) {
        byPos[r.position] = r;
      }
    }
    final total = _questions.fold<double>(0, (s, q) => s + q.points);

    return Scaffold(
      appBar: AppBar(title: Text('Scanner • ${widget.exam.title}')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : problems.isNotEmpty
              ? Center(child: Text('⚠ ${problems.join("\n")}', style: const TextStyle(color: Colors.red)))
              : ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: FilledButton.icon(
                            onPressed: _busy ? null : () => _pick(ImageSource.camera),
                            icon: const Icon(Icons.photo_camera),
                            label: const Text('Caméra'),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: _busy ? null : () => _pick(ImageSource.gallery),
                            icon: const Icon(Icons.photo_library),
                            label: const Text('Galerie'),
                          ),
                        ),
                      ],
                    ),
                    if (_busy)
                      const Padding(
                        padding: EdgeInsets.all(24),
                        child: Center(child: CircularProgressIndicator()),
                      ),
                    if (_error != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 12),
                        child: Text('⚠ $_error', style: const TextStyle(color: Colors.red)),
                      ),
                    if (_scanned) ...[
                      const SizedBox(height: 16),
                      if (_qrFound)
                        Text('Version ${_version!.code} détectée (QR)',
                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16))
                      else ...[
                        const Text('QR non lu : choisis la version écrite sur la grille',
                            style: TextStyle(fontWeight: FontWeight.bold, color: Colors.deepOrange)),
                        const SizedBox(height: 6),
                        Wrap(
                          spacing: 8,
                          children: [
                            for (final v in _versions)
                              ChoiceChip(
                                label: Text('Version ${v.code}'),
                                selected: _version?.id == v.id,
                                onSelected: (_) => setState(() => _setVersion(v)),
                              ),
                          ],
                        ),
                      ],
                      if (res != null) ...[
                        const SizedBox(height: 12),
                        Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: Theme.of(context).colorScheme.primaryContainer,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Column(
                            children: [
                              Text(
                                'Note : ${GradingService.fmt(res.score)} / ${GradingService.fmt(total)}',
                                style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                              ),
                              const SizedBox(height: 4),
                              Text('${res.correctCount} juste(s) • ${res.wrongPositions.length} fausse(s) '
                                  'sur ${res.questionCount}'),
                            ],
                          ),
                        ),
                      ],
                      if (_amb.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(top: 8),
                          child: Text(
                            '⚠ ${_amb.length} case(s) ambiguë(s) en orange. '
                            'Touche une case pour la corriger.',
                            style: const TextStyle(color: Colors.deepOrange),
                          ),
                        ),
                      const SizedBox(height: 12),
                      if (res != null)
                        for (var p = 1; p <= _n; p++)
                          Builder(builder: (_) {
                            final wrong = res!.wrongPositions.contains(p);
                            final r = byPos[p];
                            final answered = (_answers[p] ?? <String>{}).isNotEmpty;
                            return Container(
                              margin: const EdgeInsets.symmetric(vertical: 3),
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: wrong ? Colors.red.withOpacity(0.08) : Colors.green.withOpacity(0.10),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      SizedBox(
                                        width: 34,
                                        child: Text('$p.', style: const TextStyle(fontWeight: FontWeight.bold)),
                                      ),
                                      for (final l in _letters)
                                        Padding(
                                          padding: const EdgeInsets.only(right: 6),
                                          child: FilterChip(
                                            label: Text(l),
                                            selected: (_answers[p] ?? <String>{}).contains(l),
                                            side: _amb.contains('$p:$l')
                                                ? const BorderSide(color: Colors.deepOrange, width: 2.5)
                                                : null,
                                            onSelected: (s) => setState(() {
                                              final set = _answers.putIfAbsent(p, () => <String>{});
                                              s ? set.add(l) : set.remove(l);
                                              _amb.remove('$p:$l');
                                            }),
                                          ),
                                        ),
                                      const Spacer(),
                                      Icon(wrong ? Icons.cancel : Icons.check_circle,
                                          color: wrong ? Colors.red : Colors.green),
                                    ],
                                  ),
                                  if (wrong && r != null)
                                    Padding(
                                      padding: const EdgeInsets.only(left: 34, top: 2),
                                      child: Text(
                                        answered
                                            ? 'Bonne réponse : ${r.correct.split("").join(", ")}'
                                            : 'Sans réponse • Bonne réponse : ${r.correct.split("").join(", ")}',
                                        style: const TextStyle(color: Colors.red, fontSize: 13),
                                      ),
                                    ),
                                ],
                              ),
                            );
                          })
                      else
                        const Text('Choisis la version pour voir la correction.'),
                      if (res != null) ...[
                        const SizedBox(height: 16),
                        const Text('Enregistrer cette copie (optionnel)',
                            style: TextStyle(fontWeight: FontWeight.bold)),
                        const SizedBox(height: 8),
                        TextField(
                          controller: _last,
                          textCapitalization: TextCapitalization.words,
                          decoration: const InputDecoration(labelText: 'Nom', border: OutlineInputBorder()),
                        ),
                        const SizedBox(height: 8),
                        TextField(
                          controller: _first,
                          textCapitalization: TextCapitalization.words,
                          decoration: const InputDecoration(labelText: 'Prénom', border: OutlineInputBorder()),
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            Expanded(
                              child: TextField(
                                controller: _cls,
                                decoration: const InputDecoration(labelText: 'Classe', border: OutlineInputBorder()),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: TextField(
                                controller: _group,
                                decoration: const InputDecoration(labelText: 'Groupe', border: OutlineInputBorder()),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: OutlinedButton(
                                onPressed: _reset,
                                child: const Text('Nouveau scan'),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: FilledButton.icon(
                                onPressed: _save,
                                icon: const Icon(Icons.save),
                                label: const Text('Enregistrer'),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ],
                ),
    );
  }
}