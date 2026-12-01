import 'dart:typed_data';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import '../models/exam.dart';
import '../models/exam_version.dart';
import '../models/question.dart';

/// Genere les grilles de reponses : A4, 2 colonnes x 3 lignes = 6 grilles/page.
/// Toutes les positions sont en millimetres et FIXES (utile pour l'OMR plus tard).
class PdfService {
  static const double cellW = 97.0;
  static const double cellH = 93.6;
  static const double margin = 8.0;
  static const int maxQuestions = 20;

  static double _m(double v) => v * PdfPageFormat.mm;

  static pw.Widget _at(double x, double y, pw.Widget child) =>
      pw.Positioned(left: _m(x), top: _m(y), child: child);

  static pw.Widget _txt(String s,
          {double size = 7, bool bold = false, int? maxLines}) =>
      pw.Text(
        s,
        maxLines: maxLines,
        style: pw.TextStyle(
          fontSize: size,
          fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal,
        ),
      );

  static pw.Widget _underline() => pw.Expanded(
        child: pw.Container(
          height: _m(3.6),
          decoration: pw.BoxDecoration(
            border: pw.Border(bottom: pw.BorderSide(width: 0.5)),
          ),
        ),
      );

  static pw.Widget _field(String label, double w) => pw.SizedBox(
        width: _m(w),
        height: _m(4.2),
        child: pw.Row(
          crossAxisAlignment: pw.CrossAxisAlignment.end,
          children: [
            _txt(label, size: 6.5),
            pw.SizedBox(width: _m(1)),
            _underline(),
          ],
        ),
      );

  static pw.Widget _marker() =>
      pw.Container(width: _m(5), height: _m(5), color: PdfColors.black);

  static pw.Widget _box() => pw.Container(
        width: _m(4),
        height: _m(4),
        decoration: pw.BoxDecoration(border: pw.Border.all(width: 0.7)),
      );

  static String _fmt(double v) =>
      v == v.roundToDouble() ? v.toInt().toString() : v.toString();

  static pw.Widget _grid(
      ExamVersion v, String examTitle, int n, String total) {
    const letters = ['A', 'B', 'C', 'D'];
    final c = <pw.Widget>[
      // cadre de decoupe
      _at(
        0,
        0,
        pw.Container(
          width: _m(cellW),
          height: _m(cellH),
          decoration: pw.BoxDecoration(
            border: pw.Border.all(color: PdfColors.grey500, width: 0.4),
          ),
        ),
      ),
      // 4 reperes d'angle (pour l'OMR)
      _at(2.5, 2.5, _marker()),
      _at(cellW - 7.5, 2.5, _marker()),
      _at(2.5, cellH - 7.5, _marker()),
      _at(cellW - 7.5, cellH - 7.5, _marker()),
      // en-tete
      _at(10, 3.8, _txt('GRILLE DE RÉPONSES - QCM', size: 9, bold: true)),
      _at(10, 8.2,
          pw.SizedBox(width: _m(58), height: _m(3.6), child: _txt(examTitle, size: 6.5, maxLines: 1))),
      _at(
        70,
        3,
        pw.BarcodeWidget(
          barcode: pw.Barcode.qrCode(),
          data: v.qrData,
          width: _m(17),
          height: _m(17),
          drawText: false,
        ),
      ),
      _at(10, 12, _field('Nom et prénom :', 57)),
      _at(10, 17.5, _field('Classe / groupe :', 57)),
      _at(10, 23, _field('Date :', 57)),
      _at(
        70,
        21.5,
        pw.Container(
          width: _m(17),
          height: _m(6),
          alignment: pw.Alignment.center,
          decoration: pw.BoxDecoration(border: pw.Border.all(width: 0.8)),
          child: _txt('Version ${v.code}', size: 8, bold: true),
        ),
      ),
    ];

    // lettres A B C D au-dessus des colonnes
    for (var b = 0; b < 2; b++) {
      if (b == 1 && n <= 10) continue;
      final x0 = b == 0 ? 8.0 : 52.0;
      for (var k = 0; k < 4; k++) {
        c.add(_at(
          x0 + 9 + k * 7.5,
          29.5,
          pw.Container(
            width: _m(4),
            height: _m(3),
            alignment: pw.Alignment.center,
            child: _txt(letters[k], size: 6.5, bold: true),
          ),
        ));
      }
    }

    // questions : 10 par colonne
    for (var i = 0; i < n; i++) {
      final x0 = i < 10 ? 8.0 : 52.0;
      final y = 33.0 + (i % 10) * 4.9;
      c.add(_at(
        x0,
        y,
        pw.Container(
          width: _m(7),
          height: _m(4),
          alignment: pw.Alignment.centerRight,
          child: _txt('${i + 1}', size: 7),
        ),
      ));
      for (var k = 0; k < 4; k++) {
        c.add(_at(x0 + 9 + k * 7.5, y, _box()));
      }
    }

    // note + signature
    c.add(_at(
      10,
      83.5,
      pw.SizedBox(
        width: _m(38),
        height: _m(4.2),
        child: pw.Row(
          crossAxisAlignment: pw.CrossAxisAlignment.end,
          children: [
            _txt('Note :', size: 6.5),
            pw.SizedBox(width: _m(1)),
            _underline(),
            pw.SizedBox(width: _m(1)),
            _txt('/ $total', size: 6.5),
          ],
        ),
      ),
    ));
    c.add(_at(52, 83.5, _field('Signature :', 34)));

    return pw.SizedBox(
      width: _m(cellW),
      height: _m(cellH),
      child: pw.Stack(children: c),
    );
  }

  /// [count] = nombre total de grilles ; les versions tournent A, B, C, A, B, C...
  static Future<Uint8List> buildGrids({
    required Exam exam,
    required List<Question> questions,
    required List<ExamVersion> versions,
    required int count,
  }) async {
    final doc = pw.Document(title: 'Grilles QCM - ${exam.title}');
    final n = questions.length > maxQuestions ? maxQuestions : questions.length;
    final total = _fmt(questions.fold<double>(0, (s, q) => s + q.points));
    const perPage = 6;
    final pages = (count / perPage).ceil();

    for (var p = 0; p < pages; p++) {
      final children = <pw.Widget>[];
      for (var slot = 0; slot < perPage; slot++) {
        final idx = p * perPage + slot;
        if (idx >= count) break;
        final v = versions[idx % versions.length];
        final col = slot % 2;
        final row = slot ~/ 2;
        children.add(_at(
          margin + col * cellW,
          margin + row * cellH,
          _grid(v, exam.title, n, total),
        ));
      }
      doc.addPage(
        pw.Page(
          pageFormat: PdfPageFormat.a4,
          margin: pw.EdgeInsets.zero,
          build: (ctx) => pw.SizedBox(
            width: PdfPageFormat.a4.width,
            height: PdfPageFormat.a4.height,
            child: pw.Stack(children: children),
          ),
        ),
      );
    }
    return doc.save();
  }
}