import 'dart:io';
import 'package:flutter/material.dart';
import '../database/repository.dart';
import '../models/copy_row.dart';
import '../models/exam.dart';
import '../services/grading_service.dart';
import '../services/scan_storage.dart';

class CopiesScreen extends StatefulWidget {
  final Exam exam;
  const CopiesScreen({super.key, required this.exam});

  @override
  State<CopiesScreen> createState() => _CopiesScreenState();
}

class _CopiesScreenState extends State<CopiesScreen> {
  List<CopyRow> _all = [];
  double _total = 0;
  bool _loading = true;
  final _search = TextEditingController();

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final rows = await Repository.getCopies(widget.exam.id!);
    final qs = await Repository.getQuestions(widget.exam.id!);
    if (!mounted) return;
    setState(() {
      _all = rows;
      _total = qs.fold<double>(0, (s, q) => s + q.points);
      _loading = false;
    });
  }

  List<CopyRow> get _filtered {
    final q = _search.text.trim().toLowerCase();
    if (q.isEmpty) return _all;
    return _all
        .where((c) =>
            '${c.lastName} ${c.firstName} ${c.className} ${c.groupName}'
                .toLowerCase()
                .contains(q))
        .toList();
  }

  void _showScan(File f) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => Scaffold(
          backgroundColor: Colors.black,
          appBar: AppBar(title: const Text('Copie scannée')),
          body: Center(
            child: InteractiveViewer(
              maxScale: 6,
              child: Image.file(f),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _delete(CopyRow c) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Supprimer la copie ?'),
        content: Text('${c.fullName} • Version ${c.versionCode}'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Annuler')),
          FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Supprimer')),
        ],
      ),
    );
    if (ok == true) {
      await Repository.deleteCopy(c.id);
      await ScanStorage.delete(c.id);
      _load();
    }
  }

  Future<void> _details(CopyRow c) async {
    final scan = await ScanStorage.existing(c.id);
    if (!mounted) return;
    final keys = c.answers.keys.toList()..sort();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(c.fullName),
        content: SizedBox(
          width: double.maxFinite,
          child: ListView(
            shrinkWrap: true,
            children: [
              Text('Classe : ${c.className.isEmpty ? "-" : c.className}'
                  '   Groupe : ${c.groupName.isEmpty ? "-" : c.groupName}'),
              Text('Version ${c.versionCode}'),
              Text('Note : ${GradingService.fmt(c.score)} / ${GradingService.fmt(_total)}',
                  style: const TextStyle(fontWeight: FontWeight.bold)),
              const Divider(),
              if (keys.isEmpty) const Text('Aucune réponse cochée.'),
              for (final k in keys) Text('Q$k : ${c.answers[k]!.split("").join(", ")}'),
            ],
          ),
        ),
        actions: [
          if (scan != null)
            TextButton.icon(
              onPressed: () => _showScan(scan),
              icon: const Icon(Icons.image),
              label: const Text('Copie scannée'),
            ),
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Fermer')),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final list = _filtered;
    double avg = 0, mn = 0, mx = 0;
    if (list.isNotEmpty) {
      final s = list.map((c) => c.score).toList();
      avg = s.reduce((a, b) => a + b) / s.length;
      mn = s.reduce((a, b) => a < b ? a : b);
      mx = s.reduce((a, b) => a > b ? a : b);
    }
    return Scaffold(
      appBar: AppBar(title: Text('Copies • ${widget.exam.title}')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 12, 12, 4),
                  child: TextField(
                    controller: _search,
                    onChanged: (_) => setState(() {}),
                    decoration: const InputDecoration(
                      prefixIcon: Icon(Icons.search),
                      hintText: 'Rechercher (nom, prénom, classe, groupe)',
                      border: OutlineInputBorder(),
                    ),
                  ),
                ),
                Container(
                  width: double.infinity,
                  color: Theme.of(context).colorScheme.primaryContainer,
                  padding: const EdgeInsets.all(10),
                  child: Text(
                    list.isEmpty
                        ? '0 copie'
                        : '${list.length} copie(s) • Moyenne ${GradingService.fmt(double.parse(avg.toStringAsFixed(2)))}'
                            ' / ${GradingService.fmt(_total)}'
                            ' • Min ${GradingService.fmt(mn)} • Max ${GradingService.fmt(mx)}',
                    textAlign: TextAlign.center,
                  ),
                ),
                Expanded(
                  child: list.isEmpty
                      ? const Center(child: Text('Aucune copie.'))
                      : ListView.builder(
                          itemCount: list.length,
                          itemBuilder: (_, i) {
                            final c = list[i];
                            return Card(
                              margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                              child: ListTile(
                                onTap: () => _details(c),
                                leading: CircleAvatar(child: Text(c.versionCode)),
                                title: Text(c.fullName),
                                subtitle: Text(
                                    '${c.className.isEmpty ? "-" : c.className}'
                                    '${c.groupName.isEmpty ? "" : " • G${c.groupName}"}'),
                                trailing: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      '${GradingService.fmt(c.score)} / ${GradingService.fmt(_total)}',
                                      style: const TextStyle(fontWeight: FontWeight.bold),
                                    ),
                                    IconButton(
                                      icon: const Icon(Icons.delete_outline),
                                      onPressed: () => _delete(c),
                                    ),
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