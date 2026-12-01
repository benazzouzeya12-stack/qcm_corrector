import 'dart:convert';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import '../database/repository.dart';
import 'json_import_service.dart';

class ImportActions {
  static Future<void> fromFile(BuildContext context, int examId) async {
    final res = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['json'],
      withData: true,
    );
    final bytes = res?.files.single.bytes;
    if (bytes == null || !context.mounted) return;
    await fromText(context, examId, _clean(utf8.decode(bytes)));
  }

  static Future<void> fromWeb(BuildContext context, int examId) async {
    final choice = await showDialog<String>(
      context: context,
      builder: (ctx) => SimpleDialog(
        title: const Text('Importer depuis le web'),
        children: [
          SimpleDialogOption(
            onPressed: () => Navigator.pop(ctx, 'url'),
            child: const ListTile(
              leading: Icon(Icons.link),
              title: Text('À partir d\'un lien (URL)'),
              subtitle: Text('GitHub, Google Drive public, ...'),
            ),
          ),
          SimpleDialogOption(
            onPressed: () => Navigator.pop(ctx, 'paste'),
            child: const ListTile(
              leading: Icon(Icons.content_paste),
              title: Text('Coller le JSON'),
            ),
          ),
        ],
      ),
    );
    if (choice == null || !context.mounted) return;

    if (choice == 'url') {
      final url = await _ask(context, 'Lien du fichier JSON',
          'https://raw.githubusercontent.com/.../qcm.json', 1);
      if (url == null || url.trim().isEmpty || !context.mounted) return;
      await fromUrl(context, examId, url.trim());
    } else {
      final text = await _ask(context, 'Coller le JSON', '{ "questions": [ ... ] }', 10);
      if (text == null || text.trim().isEmpty || !context.mounted) return;
      await fromText(context, examId, _clean(text));
    }
  }

  static Future<void> fromUrl(
      BuildContext context, int examId, String url) async {
    final uri = Uri.tryParse(_normalize(url));
    if (uri == null || !(uri.scheme == 'http' || uri.scheme == 'https') || uri.host.isEmpty) {
      await _dialog(context, 'Lien invalide',
          'Le lien doit commencer par http:// ou https://');
      return;
    }
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => const Center(child: CircularProgressIndicator()),
    );
    String? text;
    String? error;
    try {
      final resp = await http.get(uri).timeout(const Duration(seconds: 15));
      if (resp.statusCode != 200) {
        error = 'Le serveur a répondu ${resp.statusCode}. Vérifie que le lien est public.';
      } else {
        text = _clean(utf8.decode(resp.bodyBytes, allowMalformed: true));
      }
    } catch (e) {
      error = 'Téléchargement impossible (internet ou lien). $e';
    }
    if (!context.mounted) return;
    Navigator.pop(context);
    if (error != null) {
      await _dialog(context, 'Échec', error);
      return;
    }
    final t = text!.trimLeft();
    if (t.startsWith('<')) {
      await _dialog(context, 'Ce n\'est pas du JSON',
          'Le lien renvoie une page web. Utilise un lien direct vers le fichier (raw).');
      return;
    }
    await fromText(context, examId, text);
  }

  static Future<void> fromText(
      BuildContext context, int examId, String text) async {
    final r = JsonImportService.parse(text, examId);
    if (r.errors.isNotEmpty) {
      await _dialog(context, 'Import refusé',
          r.errors.take(10).join('\n') +
              (r.errors.length > 10 ? '\n... (${r.errors.length} erreurs)' : ''));
      return;
    }
    for (final q in r.questions) {
      await Repository.saveQuestion(q);
    }
    if (!context.mounted) return;
    await _dialog(context, 'Import réussi',
        '${r.questions.length} question(s) importée(s).');
  }

  static String _clean(String s) =>
      s.startsWith('\uFEFF') ? s.substring(1) : s;

  static String _normalize(String url) {
    final gh = RegExp(r'^https://github\.com/([^/]+)/([^/]+)/blob/(.+)$')
        .firstMatch(url);
    if (gh != null) {
      return 'https://raw.githubusercontent.com/${gh.group(1)}/${gh.group(2)}/${gh.group(3)}';
    }
    final dr = RegExp(r'drive\.google\.com/file/d/([^/]+)').firstMatch(url);
    if (dr != null) {
      return 'https://drive.google.com/uc?export=download&id=${dr.group(1)}';
    }
    return url;
  }

  static Future<String?> _ask(
      BuildContext c, String title, String hint, int lines) {
    final ctrl = TextEditingController();
    return showDialog<String>(
      context: c,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          minLines: lines,
          maxLines: lines == 1 ? 1 : 14,
          decoration: InputDecoration(
              hintText: hint, border: const OutlineInputBorder()),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Annuler')),
          FilledButton(
              onPressed: () => Navigator.pop(ctx, ctrl.text),
              child: const Text('Importer')),
        ],
      ),
    );
  }

  static Future<void> _dialog(BuildContext c, String t, String m) {
    return showDialog(
      context: c,
      builder: (_) => AlertDialog(
        title: Text(t),
        content: Text(m),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c), child: const Text('OK'))
        ],
      ),
    );
  }
}