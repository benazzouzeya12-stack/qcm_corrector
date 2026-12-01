import 'dart:io';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import '../models/copy_row.dart';
import 'grading_service.dart';

class ExportService {
  static String _esc(String s) {
    if (s.contains(';') || s.contains('"') || s.contains('\n')) {
      return '"${s.replaceAll('"', '""')}"';
    }
    return s;
  }

  static String _num(double v) => GradingService.fmt(double.parse(v.toStringAsFixed(2))).replaceAll('.', ',');

  static String buildCsv(List<CopyRow> rows, double total, int qCount) {
    final b = StringBuffer();
    final head = <String>[
      'Nom', 'Prénom', 'Classe', 'Groupe', 'Version', 'Note', 'Sur',
      for (var i = 1; i <= qCount; i++) 'Q$i',
    ];
    b.writeln(head.join(';'));
    for (final c in rows) {
      final line = <String>[
        _esc(c.lastName),
        _esc(c.firstName),
        _esc(c.className),
        _esc(c.groupName),
        _esc(c.versionCode),
        _num(c.score),
        _num(total),
        for (var i = 1; i <= qCount; i++) c.answers[i] ?? '',
      ];
      b.writeln(line.join(';'));
    }
    return b.toString();
  }

  static Future<void> shareCsv({
    required String examTitle,
    required List<CopyRow> rows,
    required double total,
    required int qCount,
  }) async {
    final csv = '\uFEFF${buildCsv(rows, total, qCount)}';
    final dir = await getTemporaryDirectory();
    final safe = examTitle.replaceAll(RegExp(r'[^A-Za-z0-9_\-]+'), '_');
    final file = File('${dir.path}/notes_$safe.csv');
    await file.writeAsString(csv, flush: true);
    await Share.shareXFiles(
      [XFile(file.path, mimeType: 'text/csv')],
      subject: 'Notes - $examTitle',
    );
  }
}