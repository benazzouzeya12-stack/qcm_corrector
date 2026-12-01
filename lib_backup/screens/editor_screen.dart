import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';

class EditorScreen extends StatefulWidget {
  const EditorScreen({super.key});

  @override
  State<EditorScreen> createState() => _EditorScreenState();
}

class _EditorScreenState extends State<EditorScreen> {
  late final WebViewController _c;

  @override
  void initState() {
    super.initState();
    _c = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..addJavaScriptChannel('Flutter', onMessageReceived: (m) {
        if (mounted) Navigator.pop(context, m.message);
      })
      ..loadFlutterAsset('assets/html/qcm_editor.html');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Éditeur de QCM')),
      body: WebViewWidget(controller: _c),
    );
  }
}