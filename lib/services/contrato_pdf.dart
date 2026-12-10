import 'package:flutter/services.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import '../data/contrato_texto.dart';
import '../models/cuenta.dart';
import '../models/usuario.dart';

const _tinta = PdfColor.fromInt(0xFF1C1B19);
const _gris = PdfColor.fromInt(0xFF6F6A62);
const _acento = PdfColor.fromInt(0xFFD9734E);
const _rojo = PdfColor.fromInt(0xFFBE4B42);
const _linea = PdfColor.fromInt(0xFFE6E1D8);
const _firma = PdfColor.fromInt(0xFF1F2A5C);

String _fecha(DateTime f) {
  const meses = [
    'enero',
    'febrero',
    'marzo',
    'abril',
    'mayo',
    'junio',
    'julio',
    'agosto',
    'septiembre',
    'octubre',
    'noviembre',
    'diciembre',
  ];
  final h =
      '${f.hour.toString().padLeft(2, '0')}:${f.minute.toString().padLeft(2, '0')}';
  return '${f.day} de ${meses[f.month - 1]} de ${f.year}, $h';
}

Future<pw.ThemeData> _tema() async {
  try {
    final inter = pw.Font.ttf(await rootBundle.load('assets/fonts/Inter.ttf'));
    final lora = pw.Font.ttf(await rootBundle.load('assets/fonts/Lora.ttf'));
    final mono = pw.Font.ttf(
      await rootBundle.load('assets/fonts/JetBrainsMono.ttf'),
    );
    return pw.ThemeData.withFont(
      base: inter,
      bold: inter,
      italic: lora,
      fontFallback: [mono],
    ).copyWith(
      header0: pw.TextStyle(font: lora, fontSize: 20, color: _tinta),
      header1: pw.TextStyle(font: mono, fontSize: 9, color: _gris),
    );
  } catch (_) {
    // Si las fuentes no cargan, se usa Helvetica (sin perder el contenido).
    return pw.ThemeData.base();
  }
}

/// Contrato firmado en PDF, listo para imprimir y entregar.
Future<Uint8List> contratoPdf(Contrato c) async {
  final tema = await _tema();
  final doc = pw.Document(
    theme: tema,
    title: '${tituloContrato(c.rol)} ${c.numero}',
    author: c.nombre,
    creator: 'AbastoZona 2.0',
  );
  final clausulas = clausulasContrato(
    rol: c.rol,
    nombre: c.nombre,
    ci: c.ci,
    tienda: c.tienda,
  );
  pw.Widget dato(String k, String v) => pw.Padding(
    padding: const pw.EdgeInsets.only(bottom: 3),
    child: pw.Row(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.SizedBox(
          width: 90,
          child: pw.Text(
            k.toUpperCase(),
            style: const pw.TextStyle(fontSize: 7.5, color: _gris),
          ),
        ),
        pw.Expanded(
          child: pw.Text(
            v,
            style: const pw.TextStyle(fontSize: 10, color: _tinta),
          ),
        ),
      ],
    ),
  );

  doc.addPage(
    pw.MultiPage(
      pageFormat: PdfPageFormat.letter,
      margin: const pw.EdgeInsets.fromLTRB(56, 48, 56, 48),
      header: (ctx) => pw.Container(
        padding: const pw.EdgeInsets.only(bottom: 8),
        margin: const pw.EdgeInsets.only(bottom: 16),
        decoration: const pw.BoxDecoration(
          border: pw.Border(bottom: pw.BorderSide(color: _linea)),
        ),
        child: pw.Row(
          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
          children: [
            pw.Text(
              'abastozona_',
              style: const pw.TextStyle(fontSize: 10, color: _acento),
            ),
            pw.Text(
              'Contrato N.º ${c.numero}',
              style: const pw.TextStyle(fontSize: 9, color: _gris),
            ),
          ],
        ),
      ),
      footer: (ctx) => pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Text(
            'Huella SHA-256: ${c.huella.substring(0, 16)}…',
            style: const pw.TextStyle(fontSize: 7.5, color: _gris),
          ),
          pw.Text(
            'Página ${ctx.pageNumber} de ${ctx.pagesCount}',
            style: const pw.TextStyle(fontSize: 7.5, color: _gris),
          ),
        ],
      ),
      build: (ctx) => [
        pw.Text(tituloContrato(c.rol), style: tema.header0),
        pw.SizedBox(height: 4),
        pw.Text(
          'Versión ${c.version} · firmado el ${_fecha(c.fecha)} · Cochabamba, Bolivia',
          style: const pw.TextStyle(fontSize: 9, color: _gris),
        ),
        if (!c.vigente) ...[
          pw.SizedBox(height: 8),
          pw.Container(
            padding: const pw.EdgeInsets.all(6),
            color: const PdfColor.fromInt(0xFFF8E3E1),
            child: pw.Text(
              'CONTRATO SUSPENDIDO POR LA ADMINISTRACIÓN',
              style: const pw.TextStyle(fontSize: 9, color: _rojo),
            ),
          ),
        ],
        pw.SizedBox(height: 16),
        pw.Container(
          padding: const pw.EdgeInsets.all(12),
          decoration: pw.BoxDecoration(
            border: pw.Border.all(color: _linea),
            borderRadius: pw.BorderRadius.circular(6),
          ),
          child: pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              dato('Firmante', c.nombre),
              dato('C.I.', c.ci),
              dato('Celular', c.telefono),
              dato('Dirección', c.direccion),
              dato('Rol', Rol.etiqueta(c.rol)),
              if (c.tienda.isNotEmpty) dato('Tienda', c.tienda),
            ],
          ),
        ),
        pw.SizedBox(height: 16),
        for (final cl in clausulas)
          pw.Container(
            margin: const pw.EdgeInsets.only(bottom: 10),
            padding: cl.destacada
                ? const pw.EdgeInsets.all(10)
                : pw.EdgeInsets.zero,
            decoration: cl.destacada
                ? const pw.BoxDecoration(
                    color: PdfColor.fromInt(0xFFFBEFE9),
                    border: pw.Border(
                      left: pw.BorderSide(color: _acento, width: 3),
                    ),
                  )
                : null,
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text(
                  cl.titulo,
                  style: pw.TextStyle(
                    fontSize: 11,
                    color: cl.destacada ? _rojo : _tinta,
                  ),
                ),
                pw.SizedBox(height: 3),
                pw.Text(
                  cl.texto,
                  textAlign: pw.TextAlign.justify,
                  style: const pw.TextStyle(
                    fontSize: 9.5,
                    color: _tinta,
                    lineSpacing: 2,
                  ),
                ),
              ],
            ),
          ),
        pw.SizedBox(height: 18),
        pw.Text(
          'En señal de conformidad, el firmante declara haber leído y aceptado todas las cláusulas.',
          style: const pw.TextStyle(fontSize: 9.5, color: _tinta),
        ),
        pw.SizedBox(height: 10),
        pw.Row(
          crossAxisAlignment: pw.CrossAxisAlignment.end,
          children: [
            pw.Expanded(
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.SizedBox(
                    height: 70,
                    width: 220,
                    child: pw.CustomPaint(
                      size: const PdfPoint(220, 70),
                      painter: (canvas, size) {
                        canvas
                          ..setStrokeColor(_firma)
                          ..setLineWidth(1.4)
                          ..setLineCap(PdfLineCap.round)
                          ..setLineJoin(PdfLineJoin.round);
                        for (final t in c.firma.where((t) => t.length > 1)) {
                          // En PDF el eje Y crece hacia arriba.
                          canvas.moveTo(
                            t.first.$1 * size.x,
                            (1 - t.first.$2) * size.y,
                          );
                          for (final (x, y) in t.skip(1)) {
                            canvas.lineTo(x * size.x, (1 - y) * size.y);
                          }
                          canvas.strokePath();
                        }
                      },
                    ),
                  ),
                  pw.Container(width: 220, height: .8, color: _tinta),
                  pw.SizedBox(height: 4),
                  pw.Text(c.nombre, style: const pw.TextStyle(fontSize: 10)),
                  pw.Text(
                    'C.I. ${c.ci}',
                    style: const pw.TextStyle(fontSize: 8.5, color: _gris),
                  ),
                ],
              ),
            ),
            pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.end,
              children: [
                pw.Text(
                  'Por AbastoZona',
                  style: const pw.TextStyle(fontSize: 10),
                ),
                pw.Text(
                  'Administración de la plataforma',
                  style: const pw.TextStyle(fontSize: 8.5, color: _gris),
                ),
              ],
            ),
          ],
        ),
        pw.SizedBox(height: 18),
        pw.Container(
          padding: const pw.EdgeInsets.all(10),
          decoration: pw.BoxDecoration(
            color: const PdfColor.fromInt(0xFFF5F3EC),
            borderRadius: pw.BorderRadius.circular(6),
          ),
          child: pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Text(
                'VERIFICACIÓN',
                style: const pw.TextStyle(fontSize: 7.5, color: _gris),
              ),
              pw.SizedBox(height: 3),
              pw.Text(
                c.huella,
                style: const pw.TextStyle(fontSize: 8, color: _tinta),
              ),
              pw.SizedBox(height: 4),
              pw.Text(
                notaFirmaElectronica,
                style: const pw.TextStyle(fontSize: 7.5, color: _gris),
              ),
            ],
          ),
        ),
      ],
    ),
  );
  return doc.save();
}

/// Abre el diálogo del sistema para guardar, compartir o imprimir el PDF.
Future<void> compartirContrato(Contrato c) async {
  final bytes = await contratoPdf(c);
  await Printing.sharePdf(
    bytes: bytes,
    filename: 'Contrato_AbastoZona_${c.numero}.pdf',
  );
}

/// Abre la vista de impresión del PDF.
Future<void> imprimirContrato(Contrato c) => Printing.layoutPdf(
  name: 'Contrato_AbastoZona_${c.numero}.pdf',
  onLayout: (_) => contratoPdf(c),
);
