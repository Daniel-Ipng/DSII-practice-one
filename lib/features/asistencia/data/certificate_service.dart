import 'package:flutter/services.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../../auth/domain/perfil.dart';
import '../domain/asistencia.dart';

class CertificateService {
  const CertificateService._();

  static Future<Uint8List> generar({
    required Perfil estudiante,
    required Asistencia asistencia,
  }) async {
    final charla = asistencia.charla;
    if (asistencia.estado != 'validada' || charla == null) {
      throw StateError(
        'Solo se puede emitir un certificado por asistencia validada.',
      );
    }

    final regularData = await rootBundle.load('assets/fonts/Inter-Regular.ttf');
    final boldData = await rootBundle.load('assets/fonts/Inter-Bold.ttf');
    final regularFont = pw.Font.ttf(regularData);
    final boldFont = pw.Font.ttf(boldData);
    final document = pw.Document(
      theme: pw.ThemeData.withFont(base: regularFont, bold: boldFont),
      title: 'Certificado de participación - ${charla.titulo}',
      author: 'AsisteUNSAAC',
      subject: 'Participación en charla académica',
    );
    pw.MemoryImage? escudo;
    try {
      final image = await rootBundle.load('assets/images/escudo_unsaac.png');
      escudo = pw.MemoryImage(image.buffer.asUint8List());
    } catch (_) {
      // El certificado conserva su identidad aunque el escudo no esté disponible.
    }

    const navy = PdfColor(0.078, 0.176, 0.306);
    const blue = PdfColor(0.141, 0.333, 0.541);
    const muted = PdfColor(0.40, 0.45, 0.52);
    const gold = PdfColor(0.78, 0.54, 0.21);
    const pale = PdfColor(0.91, 0.94, 0.97);
    final nombre = '${estudiante.nombres} ${estudiante.apellidos}'.trim();
    final codigo = estudiante.codigo ?? '—';
    final referencia = asistencia.id.length > 8
        ? asistencia.id.substring(asistencia.id.length - 8).toUpperCase()
        : asistencia.id.toUpperCase();
    final horas = charla.horas % 1 == 0
        ? charla.horas.toInt().toString()
        : charla.horas.toString();

    document.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4.landscape,
        margin: const pw.EdgeInsets.all(28),
        build: (context) => pw.Container(
          decoration: pw.BoxDecoration(
            color: PdfColors.white,
            border: pw.Border.all(color: gold, width: 2),
          ),
          child: pw.Padding(
            padding: const pw.EdgeInsets.symmetric(
              horizontal: 42,
              vertical: 25,
            ),
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.stretch,
              children: [
                pw.Row(
                  crossAxisAlignment: pw.CrossAxisAlignment.center,
                  children: [
                    if (escudo != null)
                      pw.SizedBox(
                        width: 52,
                        height: 58,
                        child: pw.Image(escudo),
                      ),
                    pw.SizedBox(width: escudo == null ? 0 : 15),
                    pw.Expanded(
                      child: pw.Column(
                        crossAxisAlignment: pw.CrossAxisAlignment.start,
                        children: [
                          pw.Text(
                            'UNIVERSIDAD NACIONAL DE SAN ANTONIO ABAD DEL CUSCO',
                            style: pw.TextStyle(
                              color: navy,
                              fontSize: 12,
                              fontWeight: pw.FontWeight.bold,
                            ),
                          ),
                          pw.SizedBox(height: 4),
                          pw.Text(
                            'Escuela Profesional de Ingeniería Informática y de Sistemas',
                            style: const pw.TextStyle(
                              color: muted,
                              fontSize: 10,
                            ),
                          ),
                        ],
                      ),
                    ),
                    pw.Container(
                      padding: const pw.EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 7,
                      ),
                      decoration: pw.BoxDecoration(
                        color: pale,
                        borderRadius: pw.BorderRadius.circular(4),
                      ),
                      child: pw.Text(
                        'PARTICIPACIÓN ACADÉMICA',
                        style: pw.TextStyle(
                          color: blue,
                          fontSize: 9,
                          fontWeight: pw.FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
                pw.SizedBox(height: 18),
                pw.Divider(color: gold, thickness: 1.2),
                pw.Spacer(),
                pw.Center(
                  child: pw.Text(
                    'CERTIFICADO',
                    style: pw.TextStyle(
                      color: navy,
                      fontSize: 30,
                      letterSpacing: 2,
                      fontWeight: pw.FontWeight.bold,
                    ),
                  ),
                ),
                pw.SizedBox(height: 4),
                pw.Center(
                  child: pw.Text(
                    'DE PARTICIPACIÓN',
                    style: pw.TextStyle(
                      color: blue,
                      fontSize: 13,
                      letterSpacing: 3,
                    ),
                  ),
                ),
                pw.SizedBox(height: 20),
                pw.Center(
                  child: pw.Text(
                    'Se otorga el presente certificado a',
                    style: const pw.TextStyle(color: muted, fontSize: 12),
                  ),
                ),
                pw.SizedBox(height: 8),
                pw.Center(
                  child: pw.Text(
                    nombre.isEmpty ? 'Estudiante UNSAAC' : nombre,
                    textAlign: pw.TextAlign.center,
                    style: pw.TextStyle(
                      color: navy,
                      fontSize: 24,
                      fontWeight: pw.FontWeight.bold,
                    ),
                  ),
                ),
                pw.SizedBox(height: 8),
                pw.Center(
                  child: pw.Text(
                    'Por su participación en la charla académica',
                    style: const pw.TextStyle(color: muted, fontSize: 12),
                  ),
                ),
                pw.SizedBox(height: 5),
                pw.Center(
                  child: pw.Text(
                    charla.titulo,
                    textAlign: pw.TextAlign.center,
                    style: pw.TextStyle(
                      color: navy,
                      fontSize: 17,
                      fontWeight: pw.FontWeight.bold,
                    ),
                  ),
                ),
                pw.SizedBox(height: 12),
                pw.Center(
                  child: pw.Text(
                    '${charla.area}  ·  ${charla.fechaCorta}  ·  ${charla.horas == 1 ? '1 hora reconocida' : '$horas horas reconocidas'}',
                    style: const pw.TextStyle(color: muted, fontSize: 11),
                  ),
                ),
                pw.SizedBox(height: 4),
                pw.Center(
                  child: pw.Text(
                    'Ponente: ${charla.ponente}${charla.lugar == null || charla.lugar!.isEmpty ? '' : '  ·  ${charla.lugar}'}',
                    textAlign: pw.TextAlign.center,
                    style: const pw.TextStyle(color: muted, fontSize: 10),
                  ),
                ),
                pw.Spacer(),
                pw.Divider(color: gold, thickness: 1.2),
                pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: pw.CrossAxisAlignment.end,
                  children: [
                    pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        pw.Text(
                          'Código universitario: $codigo',
                          style: const pw.TextStyle(color: muted, fontSize: 9),
                        ),
                        pw.SizedBox(height: 3),
                        pw.Text(
                          'Registro: $referencia',
                          style: const pw.TextStyle(color: muted, fontSize: 9),
                        ),
                      ],
                    ),
                    pw.Column(
                      children: [
                        pw.Container(width: 180, height: 1, color: muted),
                        pw.SizedBox(height: 5),
                        pw.Text(
                          'AsisteUNSAAC · Validación digital',
                          style: const pw.TextStyle(color: muted, fontSize: 9),
                        ),
                      ],
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );

    return document.save();
  }
}
