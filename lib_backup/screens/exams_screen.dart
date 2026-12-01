import 'package:flutter/material.dart';
import '../database/repository.dart';
import '../models/exam.dart';
import 'questions_screen.dart';

class ExamsScreen extends StatefulWidget {
  const ExamsScreen({super.key});

  @override
  State<ExamsScreen> createState() => _ExamsScreenState();
}

class _ExamsScreenState extends State<ExamsScreen> {
  List<Exam> _exams = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final data = await Repository.getExams();
    if (!mounted) return;
    setState(() {
      _exams = data;
      _loading = false;
    });
  }

  Future<void> _showExamDialog([Exam? exam]) async {
    final titleCtrl = TextEditingController(text: exam?.title ?? '');
    final descCtrl = TextEditingController(text: exam?.description ?? '');
    final versionsCtrl =
        TextEditingController(text: '${exam?.versionsCount ?? 2}');
    bool shuffleQ = exam?.shuffleQuestions ?? true;
    bool shuffleO = exam?.shuffleOptions ?? true;
    final formKey = GlobalKey<FormState>();

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setD) => AlertDialog(
          title: Text(exam == null ? 'Nouvel examen' : 'Modifier l\'examen'),
          content: SingleChildScrollView(
            child: Form(
              key: formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextFormField(
                    controller: titleCtrl,
                    decoration: const InputDecoration(labelText: 'Titre *'),
                    validator: (v) =>
                        (v == null || v.trim().isEmpty) ? 'Titre obligatoire' : null,
                  ),
                  TextFormField(
                    controller: descCtrl,
                    decoration:
                        const InputDecoration(labelText: 'Description (facultatif)'),
                  ),
                  TextFormField(
                    controller: versionsCtrl,
                    keyboardType: TextInputType.number,
                    decoration:
                        const InputDecoration(labelText: 'Nombre de versions'),
                    validator: (v) {
                      final n = int.tryParse(v ?? '');
                      if (n == null || n < 1 || n > 26) return 'Entre 1 et 26';
                      return null;
                    },
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Mélanger les questions'),
                    value: shuffleQ,
                    onChanged: (v) => setD(() => shuffleQ = v),
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Mélanger les propositions'),
                    value: shuffleO,
                    onChanged: (v) => setD(() => shuffleO = v),
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: const Text('Annuler')),
            FilledButton(
              onPressed: () {
                if (formKey.currentState!.validate()) Navigator.pop(ctx, true);
              },
              child: const Text('Enregistrer'),
            ),
          ],
        ),
      ),
    );

    if (saved == true) {
      await Repository.saveExam(Exam(
        id: exam?.id,
        title: titleCtrl.text.trim(),
        description: descCtrl.text.trim(),
        versionsCount: int.parse(versionsCtrl.text),
        shuffleQuestions: shuffleQ,
        shuffleOptions: shuffleO,
      ));
      _load();
    }
  }

  Future<void> _confirmDelete(Exam e) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Supprimer l\'examen ?'),
        content: Text('« ${e.title} » et toutes ses questions seront supprimés.'),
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
      await Repository.deleteExam(e.id!);
      _load();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Mes examens QCM')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showExamDialog(),
        icon: const Icon(Icons.add),
        label: const Text('Nouvel examen'),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _exams.isEmpty
              ? const Center(
                  child: Text('Aucun examen.\nAppuie sur « Nouvel examen ».',
                      textAlign: TextAlign.center))
              : ListView.builder(
                  padding: const EdgeInsets.all(12),
                  itemCount: _exams.length,
                  itemBuilder: (_, i) {
                    final e = _exams[i];
                    return Card(
                      child: ListTile(
                        leading: const CircleAvatar(child: Icon(Icons.quiz)),
                        title: Text(e.title,
                            style: const TextStyle(fontWeight: FontWeight.bold)),
                        subtitle: Text(
                            '${e.versionsCount} version(s)'
                            '${e.description.isEmpty ? '' : '\n${e.description}'}'),
                        isThreeLine: e.description.isNotEmpty,
                        onTap: () async {
                          await Navigator.push(
                            context,
                            MaterialPageRoute(
                                builder: (_) => QuestionsScreen(exam: e)),
                          );
                          _load();
                        },
                        trailing: PopupMenuButton<String>(
                          onSelected: (v) {
                            if (v == 'edit') _showExamDialog(e);
                            if (v == 'delete') _confirmDelete(e);
                          },
                          itemBuilder: (_) => const [
                            PopupMenuItem(value: 'edit', child: Text('Modifier')),
                            PopupMenuItem(
                                value: 'delete', child: Text('Supprimer')),
                          ],
                        ),
                      ),
                    );
                  },
                ),
    );
  }
}