import 'dart:math' as math;
import 'dart:typed_data';
import 'package:image/image.dart' as img;
import 'pdf_service.dart';

class OmrException implements Exception {
  final String message;
  OmrException(this.message);
  @override
  String toString() => message;
}

class OmrResult {
  /// position (1..n) -> lettres cochees
  final Map<int, Set<String>> checked;
  /// "position:lettre" des cases ambigues
  final Set<String> ambiguous;
  OmrResult(this.checked, this.ambiguous);
}

class _Blob {
  final double cx, cy;
  final int area;
  _Blob(this.cx, this.cy, this.area);
}

class OmrService {
  static const int _maxSide = 1600;
  static const double emptyBelow = 0.12;
  static const double checkedFrom = 0.20;
  static const double sureFrom = 0.30;

  static const _letters = ['A', 'B', 'C', 'D'];

  static OmrResult analyze(Uint8List bytes, int n) {
    var im = img.decodeImage(bytes);
    if (im == null) throw OmrException('Image illisible.');
    im = img.bakeOrientation(im);
    if (math.max(im.width, im.height) > _maxSide) {
      im = im.width >= im.height
          ? img.copyResize(im, width: _maxSide)
          : img.copyResize(im, height: _maxSide);
    }
    final w = im.width, h = im.height;
    final gray = Uint8List(w * h);
    for (var y = 0; y < h; y++) {
      for (var x = 0; x < w; x++) {
        final p = im.getPixel(x, y);
        gray[y * w + x] = (0.299 * p.r + 0.587 * p.g + 0.114 * p.b).round().clamp(0, 255);
      }
    }
    final th = _otsu(gray);
    final dark = Uint8List(w * h);
    for (var i = 0; i < w * h; i++) {
      dark[i] = gray[i] <= th ? 1 : 0;
    }

    // --- 1. reperes noirs ---
    final blobs = _findBlobs(dark, w, h);
    if (blobs.isEmpty) throw OmrException('Carrés noirs introuvables. Cadre toute la grille.');
    blobs.sort((a, b) => b.area.compareTo(a.area));
    final ref = blobs.first.area;
    final cands = blobs.where((b) => b.area >= ref * 0.5).toList();

    _Blob? best(bool left, bool top) {
      _Blob? r;
      double bd = double.infinity;
      for (final b in cands) {
        if ((b.cx < w / 2) != left || (b.cy < h / 2) != top) continue;
        final dx = left ? b.cx : w - b.cx;
        final dy = top ? b.cy : h - b.cy;
        final d = dx * dx + dy * dy;
        if (d < bd) {
          bd = d;
          r = b;
        }
      }
      return r;
    }

    final tl = best(true, true);
    final tr = best(false, true);
    final bl = best(true, false);
    final br = best(false, false);
    if (tl == null || tr == null || bl == null || br == null) {
      throw OmrException('Les 4 carrés noirs ne sont pas tous visibles.');
    }

    // --- 2. calage (homographie mm -> pixels) ---
    const cw = PdfService.cellW, ch = PdfService.cellH;
    final hm = _homography(
      [
        [5.0, 5.0],
        [cw - 5, 5.0],
        [5.0, ch - 5],
        [cw - 5, ch - 5],
      ],
      [
        [tl.cx, tl.cy],
        [tr.cx, tr.cy],
        [bl.cx, bl.cy],
        [br.cx, br.cy],
      ],
    );

    bool isDark(double mx, double my) {
      final d = hm[6] * mx + hm[7] * my + 1.0;
      final u = (hm[0] * mx + hm[1] * my + hm[2]) / d;
      final v = (hm[3] * mx + hm[4] * my + hm[5]) / d;
      final xi = u.round(), yi = v.round();
      if (xi < 0 || yi < 0 || xi >= w || yi >= h) return false;
      return dark[yi * w + xi] == 1;
    }

    // --- 3. lecture des cases ---
    final checked = <int, Set<String>>{};
    final amb = <String>{};
    for (var i = 0; i < n; i++) {
      final x0 = i < 10 ? 8.0 : 52.0;
      final y0 = 33.0 + (i % 10) * 4.9;
      final set = <String>{};
      for (var k = 0; k < 4; k++) {
        final bx = x0 + 9 + k * 7.5;
        int cnt = 0;
        const steps = 7;
        for (var a = 0; a < steps; a++) {
          for (var b = 0; b < steps; b++) {
            final mx = bx + 0.9 + 2.2 * a / (steps - 1);
            final my = y0 + 0.9 + 2.2 * b / (steps - 1);
            if (isDark(mx, my)) cnt++;
          }
        }
        final ratio = cnt / (steps * steps);
        if (ratio >= checkedFrom) set.add(_letters[k]);
        if (ratio >= emptyBelow && ratio < sureFrom) {
          amb.add('${i + 1}:${_letters[k]}');
        }
      }
      checked[i + 1] = set;
    }
    return OmrResult(checked, amb);
  }

  static int _otsu(Uint8List g) {
    final hist = List<int>.filled(256, 0);
    for (final v in g) {
      hist[v]++;
    }
    final total = g.length;
    double sum = 0;
    for (var i = 0; i < 256; i++) {
      sum += i * hist[i];
    }
    double sumB = 0, wB = 0, bestV = 0;
    var th = 128;
    for (var t = 0; t < 256; t++) {
      wB += hist[t];
      if (wB == 0) continue;
      final wF = total - wB;
      if (wF == 0) break;
      sumB += t * hist[t];
      final mB = sumB / wB, mF = (sum - sumB) / wF;
      final between = wB * wF * (mB - mF) * (mB - mF);
      if (between > bestV) {
        bestV = between;
        th = t;
      }
    }
    return th;
  }

  static List<_Blob> _findBlobs(Uint8List dark, int w, int h) {
    final seen = Uint8List(w * h);
    final stack = Int32List(w * h);
    final out = <_Blob>[];
    final minArea = w * h * 0.0002;
    final maxArea = w * h * 0.02;
    for (var s = 0; s < w * h; s++) {
      if (dark[s] == 0 || seen[s] == 1) continue;
      var sp = 0;
      stack[sp++] = s;
      seen[s] = 1;
      var area = 0, minX = w, maxX = 0, minY = h, maxY = 0;
      double sx = 0, sy = 0;
      while (sp > 0) {
        final p = stack[--sp];
        final x = p % w, y = p ~/ w;
        area++;
        sx += x;
        sy += y;
        if (x < minX) minX = x;
        if (x > maxX) maxX = x;
        if (y < minY) minY = y;
        if (y > maxY) maxY = y;
        if (x > 0 && dark[p - 1] == 1 && seen[p - 1] == 0) {
          seen[p - 1] = 1;
          stack[sp++] = p - 1;
        }
        if (x < w - 1 && dark[p + 1] == 1 && seen[p + 1] == 0) {
          seen[p + 1] = 1;
          stack[sp++] = p + 1;
        }
        if (y > 0 && dark[p - w] == 1 && seen[p - w] == 0) {
          seen[p - w] = 1;
          stack[sp++] = p - w;
        }
        if (y < h - 1 && dark[p + w] == 1 && seen[p + w] == 0) {
          seen[p + w] = 1;
          stack[sp++] = p + w;
        }
      }
      if (area < minArea || area > maxArea) continue;
      final bw = maxX - minX + 1, bh = maxY - minY + 1;
      final fill = area / (bw * bh);
      final aspect = bw / bh;
      if (fill > 0.8 && aspect > 0.6 && aspect < 1.6) {
        out.add(_Blob(sx / area, sy / area, area));
      }
    }
    return out;
  }

  /// Homographie : src (mm) -> dst (pixels). Retourne 8 coeffs + 1.
  static List<double> _homography(List<List<double>> src, List<List<double>> dst) {
    final a = List.generate(8, (_) => List<double>.filled(9, 0));
    for (var i = 0; i < 4; i++) {
      final x = src[i][0], y = src[i][1], u = dst[i][0], v = dst[i][1];
      a[2 * i] = [x, y, 1, 0, 0, 0, -u * x, -u * y, u];
      a[2 * i + 1] = [0, 0, 0, x, y, 1, -v * x, -v * y, v];
    }
    for (var c = 0; c < 8; c++) {
      var piv = c;
      for (var r = c + 1; r < 8; r++) {
        if (a[r][c].abs() > a[piv][c].abs()) piv = r;
      }
      final tmp = a[c];
      a[c] = a[piv];
      a[piv] = tmp;
      if (a[c][c].abs() < 1e-12) throw OmrException('Calage impossible.');
      for (var r = 0; r < 8; r++) {
        if (r == c) continue;
        final f = a[r][c] / a[c][c];
        for (var k = c; k < 9; k++) {
          a[r][k] -= f * a[c][k];
        }
      }
    }
    return [for (var i = 0; i < 8; i++) a[i][8] / a[i][i]];
  }
}