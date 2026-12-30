import 'dart:io';

import 'package:cross_file/cross_file.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_doc_scanner/flutter_doc_scanner.dart';
import 'package:share_plus/share_plus.dart';

import 'services/document_export_service.dart';

void main() {
  runApp(const ScanPdfApp());
}

class ScanPdfApp extends StatelessWidget {
  const ScanPdfApp({super.key});

  @override
  Widget build(BuildContext context) {
    const green = Color(0xFF287456);
    const ink = Color(0xFF18342A);

    return MaterialApp(
      title: 'ScanPDF',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        scaffoldBackgroundColor: const Color(0xFFF7F8F5),
        colorScheme: ColorScheme.fromSeed(
          seedColor: green,
          primary: green,
          onPrimary: Colors.white,
          surface: Colors.white,
        ),
        textTheme: ThemeData.light().textTheme.apply(
          bodyColor: ink,
          displayColor: ink,
        ),
      ),
      home: const ScannerHomePage(),
    );
  }
}

class ScannerHomePage extends StatefulWidget {
  const ScannerHomePage({super.key});

  @override
  State<ScannerHomePage> createState() => _ScannerHomePageState();
}

class _ScannerHomePageState extends State<ScannerHomePage> {
  static const _contentUriChannel = MethodChannel('to_pdf/content_uri');
  final _exporter = DocumentExportService();
  bool _busy = false;

  Future<void> _scanAndShare() async {
    if (_busy) return;
    setState(() => _busy = true);

    try {
      final result = await FlutterDocScanner().getScannedDocumentAsImages(
        page: 30,
        quality: 1.0,
      );
      if (result == null) return;
      if (result.images.isEmpty) return;

      final pages = <File>[];
      for (var index = 0; index < result.images.length; index++) {
        final path = await _resolveScannedImage(result.images[index], index);
        pages.add(File(path));
      }
      final pdf = await _exporter.createPdf(pages);
      await SharePlus.instance.share(
        ShareParams(
          title: 'Enviar documento',
          files: [XFile(pdf.path, mimeType: 'application/pdf')],
        ),
      );
    } on DocScanException catch (error) {
      if (mounted && error.code != DocScanException.codeCancelled) {
        _showMessage(error.message);
      }
    } on PlatformException catch (error) {
      if (mounted) {
        _showMessage(error.message ?? 'Não foi possível abrir o scanner.');
      }
    } on FileSystemException catch (error) {
      if (mounted) {
        _showMessage(error.message ?? 'Não foi possível preparar o PDF.');
      }
    } catch (_) {
      if (mounted) {
        _showMessage('Não foi possível concluir. Tente novamente.');
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<String> _resolveScannedImage(String rawUri, int index) async {
    final uri = Uri.tryParse(rawUri);
    if (uri?.scheme == 'content') {
      final path = await _contentUriChannel.invokeMethod<String>(
        'copyToCache',
        <String, Object>{
          'uri': rawUri,
          'fileName':
              'scan_${DateTime.now().millisecondsSinceEpoch}_$index.jpg',
        },
      );
      if (path == null || path.isEmpty) {
        throw const FileSystemException('Não foi possível abrir uma página.');
      }
      return path;
    }
    if (uri?.scheme == 'file') return uri!.toFilePath();
    return rawUri;
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(28, 28, 28, 24),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  width: 78,
                  height: 78,
                  decoration: BoxDecoration(
                    color: const Color(0xFFE3EFE8),
                    borderRadius: BorderRadius.circular(26),
                  ),
                  child: const Icon(
                    Icons.document_scanner_rounded,
                    color: Color(0xFF287456),
                    size: 40,
                  ),
                ),
                const SizedBox(height: 22),
                const Text(
                  'ScanPDF',
                  style: TextStyle(fontSize: 28, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Digitalize seus documentos e envie em PDF.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 16,
                    height: 1.4,
                    color: Color(0xFF65746C),
                  ),
                ),
                const SizedBox(height: 42),
                SizedBox(
                  width: 230,
                  height: 64,
                  child: FilledButton.icon(
                    onPressed: _busy ? null : _scanAndShare,
                    icon: _busy
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Icon(Icons.camera_alt_rounded, size: 23),
                    label: Text(_busy ? 'Preparando...' : 'Escanear documento'),
                    style: FilledButton.styleFrom(
                      backgroundColor: const Color(0xFF287456),
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(20),
                      ),
                      textStyle: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 310),
                  child: Text(
                    'Tire a foto ou importe da galeria. Adicione outras páginas se quiser; ao concluir, o PDF abre para envio.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 13,
                      height: 1.5,
                      color: Color(0xFF78857E),
                    ),
                  ),
                ),
                const SizedBox(height: 40),
                if (_busy)
                  const Text(
                    'A câmera do scanner está abrindo…',
                    style: TextStyle(color: Color(0xFF78857E), fontSize: 13),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
