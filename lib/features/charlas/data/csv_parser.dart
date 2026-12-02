import '../domain/charla.dart';

class CsvParser {
  static List<Charla> parsear(String texto) {
    texto = texto.replaceFirst('\uFEFF', '');
    final primera = texto.split('\n').first;
    final sep = (primera.contains(';') && !primera.contains(',')) ? ';' : ',';

    final filas = _filas(texto, sep);
    if (filas.length < 2) throw const FormatException('El CSV está vacío');

    final cab = filas.first.map((c) => c.trim().toLowerCase()).toList();
    for (final r in ['titulo', 'area', 'ponente', 'fecha', 'hora']) {
      if (!cab.contains(r)) throw FormatException('Falta la columna "$r"');
    }

    String celda(List<String> f, String nombre) {
      final i = cab.indexOf(nombre);
      return (i < 0 || i >= f.length) ? '' : f[i].trim();
    }

    final charlas = <Charla>[];
    for (var i = 1; i < filas.length; i++) {
      final f = filas[i];
      try {
        final titulo = celda(f, 'titulo');
        final area = celda(f, 'area');
        final ponente = celda(f, 'ponente');
        if (titulo.isEmpty || area.isEmpty || ponente.isEmpty) {
          throw const FormatException(
            'titulo, area y ponente son obligatorios',
          );
        }
        final lugar = celda(f, 'lugar');
        charlas.add(
          Charla(
            titulo: titulo,
            area: area,
            ponente: ponente,
            fecha: _fecha(celda(f, 'fecha')),
            hora: _hora(celda(f, 'hora')),
            lugar: lugar.isEmpty ? null : lugar,
            horas: double.tryParse(celda(f, 'horas').replaceAll(',', '.')) ?? 1,
          ),
        );
      } on FormatException catch (e) {
        throw FormatException('Fila ${i + 1}: ${e.message}');
      }
    }
    return charlas;
  }

  static DateTime _fecha(String s) {
    final iso = RegExp(r'^(\d{4})-(\d{1,2})-(\d{1,2})$').firstMatch(s);
    if (iso != null) {
      return DateTime(
        int.parse(iso[1]!),
        int.parse(iso[2]!),
        int.parse(iso[3]!),
      );
    }
    final dmy = RegExp(r'^(\d{1,2})/(\d{1,2})/(\d{4})$').firstMatch(s);
    if (dmy != null) {
      return DateTime(
        int.parse(dmy[3]!),
        int.parse(dmy[2]!),
        int.parse(dmy[1]!),
      );
    }
    throw FormatException('fecha inválida "$s" (usa AAAA-MM-DD)');
  }

  static String _hora(String s) {
    final m = RegExp(r'^(\d{1,2}):(\d{2})').firstMatch(s);
    if (m == null) throw FormatException('hora inválida "$s" (usa HH:MM)');
    return '${m[1]!.padLeft(2, '0')}:${m[2]}';
  }

  static List<List<String>> _filas(String texto, String sep) {
    final filas = <List<String>>[];
    var fila = <String>[];
    final sb = StringBuffer();
    var comillas = false;

    for (var i = 0; i < texto.length; i++) {
      final c = texto[i];
      if (comillas) {
        if (c == '"') {
          if (i + 1 < texto.length && texto[i + 1] == '"') {
            sb.write('"');
            i++;
          } else {
            comillas = false;
          }
        } else {
          sb.write(c);
        }
      } else if (c == '"') {
        comillas = true;
      } else if (c == sep) {
        fila.add(sb.toString());
        sb.clear();
      } else if (c == '\n') {
        fila.add(sb.toString());
        sb.clear();
        filas.add(fila);
        fila = <String>[];
      } else if (c != '\r') {
        sb.write(c);
      }
    }
    if (sb.isNotEmpty || fila.isNotEmpty) {
      fila.add(sb.toString());
      filas.add(fila);
    }
    return filas.where((f) => f.any((c) => c.trim().isNotEmpty)).toList();
  }
}
