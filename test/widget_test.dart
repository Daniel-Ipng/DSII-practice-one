import 'package:flutter_test/flutter_test.dart';
import 'package:practica_01/features/charlas/data/csv_parser.dart';

void main() {
  test('CSV parser accepts the UNSAAC catalog format', () {
    const csv =
        'id,titulo,area,ponente,fecha,hora,lugar,horas\n'
        '1,IA para Todos,IA,Dr. Prueba,2026-12-08,16:30,Paraninfo,2';
    final charlas = CsvParser.parsear(csv);
    expect(charlas, hasLength(1));
    expect(charlas.first.titulo, 'IA para Todos');
    expect(charlas.first.horas, 2);
  });
}
