import 'package:flutter/material.dart';
import '../database/repository.dart';
import '../models/exam.dart';
import '../models/question.dart';
import '../services/import_actions.dart';
import 'copies_screen.dart';
import 'grids_screen.dart';
import 'stats_screen.dart';
import 'scan_screen.dart';
import 'manual_entry_screen.dart';
import 'question_form_screen.dart';
import 'versions_screen.dart';

class QuestionsScreen extends StatefulWidget {
  final Exam exam;
  const QuestionsScreen({super.key, required this.exam});

  @override
  State<QuestionsScreen> createState() => _QuestionsScreenState();
}

class _QuestionsScreenState extends State<QuestionsScreen> {
  List<Question> _questions = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final data = await Repository.getQuestions(widget.exam.id!);
    if (!mounted) return;
    setState(() => _questions = data);
  }

  Future<void> _openForm([Question? q]) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) =>
            QuestionFormScreen(examId: widget.exam.id!, question: q),
      ),
    );
    _load();
  }

  Future<void> _onMenu(String v) async {
    final id = widget.exam.id!;
    switch (v) {
      case 'manual':
        await Navigator.push(context,
            MaterialPageRoute(builder: (_) => ManualEntryScreen(exam: widget.exam)));
        break;
      case 'scan':
        await Navigator.push(context,
            MaterialPageRoute(builder: (_) => ScanScreen(exam: widget.exam)));
        break;
      case 'copies':
        await Navigator.push(context,
            MaterialPageRoute(builder: (_) => CopiesScreen(exam: widget.exam)));
        break;
      case 'stats':
        await Navigator.push(context,
            MaterialPageRoute(builder: (_) => StatsScreen(exam: widget.exam)));
        break;
      case 'versions':
        await Navigator.push(context,
            MaterialPageRoute(builder: (_) => VersionsScreen(exam: widget.exam)));
        break;
      case 'pdf':
        await Navigator.push(context,
            MaterialPageRoute(builder: (_) => GridsScreen(exam: widget.exam)));
        break;
      case 'web':
        await ImportActions.fromWeb(context, id);
        break;
      case 'import':
        await ImportActions.fromFile(context, id);
        break;
    }
    _load();
  }

  PopupMenuItem<String> _item(String value, IconData icon, String label) =>
      PopupMenuItem(
        value: value,
        child: Row(
          children: [Icon(icon), const SizedBox(width: 12), Text(label)],
        ),
      );

  @override
  Widget build(BuildContext context) {
    final total = _questions.fold<double>(0, (s, q) => s + q.points);
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.exam.title),
        actions: [
          PopupMenuButton<String>(
            onSelected: _onMenu,
            itemBuilder: (_) => [
              _item('manual', Icons.fact_check, 'Saisie manuelle'),
              _item('scan', Icons.document_scanner, 'Scanner une copie'),
              _item('copies', Icons.list_alt, 'Copies corrigées'),
              _item('stats', Icons.bar_chart, 'Analyse des questions'),
              _item('versions', Icons.shuffle, 'Versions'),
              _item('pdf', Icons.picture_as_pdf, 'Grilles PDF'),
              _item('web', Icons.cloud_download, 'Importer depuis le web'),
              _item('import', Icons.file_upload, 'Importer JSON'),
            ],
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openForm(),
        icon: const Icon(Icons.add),
        label: const Text('Question'),
      ),
      body: Column(
        children: [
          Container(
            width: double.infinity,
            color: Theme.of(context).colorScheme.primaryContainer,
            padding: const EdgeInsets.all(12),
            child: Text(
              '${_questions.length} question(s) • Total : $total point(s)'
              '${_questions.length == 20 ? '' : '\n⚠ Les grilles PDF prévoient 20 questions'}',
              textAlign: TextAlign.center,
            ),
          ),
          Expanded(
            child: _questions.isEmpty
                ? const Center(child: Text('Aucune question pour le moment.'))
                : ListView.builder(
                    padding: const EdgeInsets.all(12),
                    itemCount: _questions.length,
                    itemBuilder: (_, i) {
                      final q = _questions[i];
                      return Dismissible(
                        key: ValueKey(q.id),
                        direction: DismissDirection.endToStart,
                        background: Container(
                          color: Colors.red,
                          alignment: Alignment.centerRight,
                          padding: const EdgeInsets.only(right: 20),
                          child: const Icon(Icons.delete, color: Colors.white),
                        ),
                        onDismissed: (_) async {
                          await Repository.deleteQuestion(q.id!);
                          _load();
                        },
                        child: Card(
                          child: ListTile(
                            onTap: () => _openForm(q),
                            leading: CircleAvatar(child: Text('${i + 1}')),
                            title: Text(q.text,
                                maxLines: 2, overflow: TextOverflow.ellipsis),
                            subtitle: Text(
                                'Bonne(s) réponse(s) : ${q.correct.split('').join(', ')}'
                                ' • ${q.points} pt'),
                            trailing: const Icon(Icons.edit),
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