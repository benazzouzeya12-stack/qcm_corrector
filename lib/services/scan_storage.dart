import 'dart:io';
import 'package:path_provider/path_provider.dart';

class ScanStorage {
  static Future<Directory> _dir() async {
    final base = await getApplicationDocumentsDirectory();
    final d = Directory('${base.path}/scans');
    if (!await d.exists()) await d.create(recursive: true);
    return d;
  }

  static Future<void> save(int copyId, String srcPath) async {
    final d = await _dir();
    await File(srcPath).copy('${d.path}/copy_$copyId.jpg');
  }

  static Future<File?> existing(int copyId) async {
    final d = await _dir();
    final f = File('${d.path}/copy_$copyId.jpg');
    return await f.exists() ? f : null;
  }

  static Future<void> delete(int copyId) async {
    final d = await _dir();
    final f = File('${d.path}/copy_$copyId.jpg');
    if (await f.exists()) await f.delete();
  }
}