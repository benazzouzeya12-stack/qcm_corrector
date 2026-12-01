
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
                    decoration: const InputDecoration(
                        labelText: 'Description (facultatif)'),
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
              child: const Text('Annuler'),
            ),
            FilledButton(
              onPressed: () {
                if (formKey.currentState!.validate()) {
                  Navigator.pop(ctx, true);
                }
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

    titleCtrl.dispose();
    descCtrl.dispose();
    versionsCtrl.dispose();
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
            child: const Text('Annuler'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Supprimer'),
          ),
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
    const navy = Color(0xFF14243A);
    const teal = Color(0xFF36B8A5);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Correcteur QCM'),
        actions: [
          IconButton(
            tooltip: 'Actualiser',
            onPressed: _load,
            icon: const Icon(Icons.refresh_rounded),
          ),
          const SizedBox(width: 6),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showExamDialog(),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Créer un examen'),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
        onRefresh: _load,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(18, 8, 18, 100),
          children: [
            Container(
              padding: const EdgeInsets.all(22),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [navy, Color(0xFF294E70)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(24),
                boxShadow: [
                  BoxShadow(
                    color: navy.withOpacity(0.16),
                    blurRadius: 22,
                    offset: const Offset(0, 10),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 11, vertical: 6),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.12),
                      borderRadius: BorderRadius.circular(30),
                    ),
                    child: const Text(
                      'ESPACE ENSEIGNANT',
                      style: TextStyle(
                        color: Color(0xFFBDEFE7),
                        fontSize: 10,
                        letterSpacing: 1.4,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  const Text(
                    'Gérez vos examens\nen toute simplicité.',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 25,
                      height: 1.2,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.5,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'Créez vos QCM, préparez les versions et corrigez les copies.',
                    style: TextStyle(
                      color: Colors.white.withOpacity(0.76),
                      fontSize: 13,
                      height: 1.45,
                    ),
                  ),
                  const SizedBox(height: 20),
                  Row(
                    children: [
                      const Icon(Icons.assignment_rounded,
                          color: teal, size: 21),
                      const SizedBox(width: 9),
                      Text(
                        '${_exams.length} examen${_exams.length > 1 ? 's' : ''} créé${_exams.length > 1 ? 's' : ''}',
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                          fontSize: 14,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 25),
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Vos examens',
                        style: TextStyle(
                          color: navy,
                          fontSize: 21,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.4,
                        ),
                      ),
                      SizedBox(height: 4),
                      Text(
                        'Accédez à vos sujets et gérez leur contenu.',
                        style: TextStyle(
                          color: Color(0xFF8290A1),
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                Text(
                  '${_exams.length} au total',
                  style: const TextStyle(
                    color: Color(0xFF8290A1),
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            if (_exams.isEmpty)
              Container(
                padding: const EdgeInsets.fromLTRB(24, 34, 24, 30),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(color: const Color(0xFFE7ECF1)),
                ),
                child: Column(
                  children: [
                    Container(
                      width: 68,
                      height: 68,
                      decoration: BoxDecoration(
                        color: teal.withOpacity(0.12),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: const Icon(
                        Icons.note_add_rounded,
                        color: teal,
                        size: 32,
                      ),
                    ),
                    const SizedBox(height: 17),
                    const Text(
                      'Aucun examen pour le moment',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: navy,
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 7),
                    const Text(
                      'Commencez par créer votre premier examen QCM.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Color(0xFF8290A1),
                        fontSize: 13,
                        height: 1.4,
                      ),
                    ),
                    const SizedBox(height: 18),
                    FilledButton.icon(
                      onPressed: () => _showExamDialog(),
                      icon: const Icon(Icons.add_rounded),
                      label: const Text('Créer mon premier examen'),
                    ),
                  ],
                ),
              )
            else
              ..._exams.map(
                    (e) => Container(
                  margin: const EdgeInsets.only(bottom: 11),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(19),
                    border: Border.all(color: const Color(0xFFE7ECF1)),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFF14243A).withOpacity(0.035),
                        blurRadius: 12,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(19),
                    onTap: () async {
                      await Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => QuestionsScreen(exam: e),
                        ),
                      );
                      _load();
                    },
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(14, 15, 8, 15),
                      child: Row(
                        children: [
                          Container(
                            width: 48,
                            height: 48,
                            decoration: BoxDecoration(
                              color: const Color(0xFFEAF7F5),
                              borderRadius: BorderRadius.circular(15),
                            ),
                            child: const Icon(
                              Icons.fact_check_rounded,
                              color: teal,
                              size: 24,
                            ),
                          ),
                          const SizedBox(width: 13),
                          Expanded(
                            child: Column(
                              crossAxisAlignment:
                              CrossAxisAlignment.start,
                              children: [
                                Text(
                                  e.title,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: navy,
                                    fontSize: 15,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                if (e.description.isNotEmpty) ...[
                                  const SizedBox(height: 4),
                                  Text(
                                    e.description,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      color: Color(0xFF8290A1),
                                      fontSize: 12,
                                    ),
                                  ),
                                ],
                                const SizedBox(height: 8),
                                Wrap(
                                  spacing: 12,
                                  runSpacing: 7,
                                  crossAxisAlignment:
                                  WrapCrossAlignment.center,
                                  children: [
                                    Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        const Icon(
                                          Icons.layers_rounded,
                                          size: 14,
                                          color: Color(0xFF8290A1),
                                        ),
                                        const SizedBox(width: 5),
                                        Text(
                                          '${e.versionsCount} version${e.versionsCount > 1 ? 's' : ''}',
                                          style: const TextStyle(
                                            color: Color(0xFF68788A),
                                            fontSize: 11,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                      ],
                                    ),
                                    Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(
                                          Icons.shuffle_rounded,
                                          size: 14,
                                          color: e.shuffleQuestions ||
                                              e.shuffleOptions
                                              ? teal
                                              : const Color(0xFFB2BBC5),
                                        ),
                                        const SizedBox(width: 4),
                                        Text(
                                          e.shuffleQuestions ||
                                              e.shuffleOptions
                                              ? 'Mélange activé'
                                              : 'Sans mélange',
                                          style: const TextStyle(
                                            color: Color(0xFF8290A1),
                                            fontSize: 11,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                          PopupMenuButton<String>(
                            tooltip: 'Options',
                            icon: const Icon(
                              Icons.more_vert_rounded,
                              color: Color(0xFF8290A1),
                            ),
                            onSelected: (v) {
                              if (v == 'edit') _showExamDialog(e);
                              if (v == 'delete') _confirmDelete(e);
                            },
                            itemBuilder: (_) => const [
                              PopupMenuItem(
                                value: 'edit',
                                child: Text('Modifier'),
                              ),
                              PopupMenuItem(
                                value: 'delete',
                                child: Text('Supprimer'),
                              ),
                            ],
                          ),
                          const Icon(
                            Icons.chevron_right_rounded,
                            color: Color(0xFFB2BBC5),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}