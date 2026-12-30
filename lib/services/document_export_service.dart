import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/foundation.dart';
import 'package:image/image.dart' as img;
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

class DocumentExportService {
  Future<File> createPdf(List<File> pages) async {
    if (pages.isEmpty) {
      throw StateError('Nenhuma página foi digitalizada.');
    }

    final document = pw.Document();
    for (final page in pages) {
      final sourceBytes = await page.readAsBytes();
      final enhancedBytes = await compute(_enhanceForReading, sourceBytes);
      final image = pw.MemoryImage(enhancedBytes);
      document.addPage(
        pw.Page(
          pageFormat: PdfPageFormat.a4,
          margin: const pw.EdgeInsets.all(18),
          build: (_) =>
              pw.Center(child: pw.Image(image, fit: pw.BoxFit.contain)),
        ),
      );
    }

    final directory = await getTemporaryDirectory();
    final pdf = File(
      '${directory.path}/scan_${DateTime.now().millisecondsSinceEpoch}.pdf',
    );
    await pdf.writeAsBytes(await document.save(), flush: true);
    return pdf;
  }
}

Uint8List _enhanceForReading(Uint8List sourceBytes) {
  final decoded = img.decodeImage(sourceBytes);
  if (decoded == null) {
    throw const FormatException('Uma das páginas não pôde ser processada.');
  }

  final page = img.bakeOrientation(decoded);
  final sharpened = img.convolution(
    page,
    filter: const <num>[0, -1, 0, -1, 5, -1, 0, -1, 0],
    amount: 0.22,
  );
  return Uint8List.fromList(img.encodePng(sharpened));
}
