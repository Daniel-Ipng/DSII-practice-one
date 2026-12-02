import 'package:flutter_test/flutter_test.dart';
import 'package:practica_01/features/asistencia/data/certificate_service.dart';
import 'package:practica_01/features/asistencia/domain/asistencia.dart';
import 'package:practica_01/features/auth/domain/perfil.dart';
import 'package:practica_01/features/charlas/domain/charla.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const estudiante = Perfil(
    id: 'student-id',
    codigo: '20260001',
    nombres: 'Ana María',
    apellidos: 'Quispe Rojas',
    rol: 'estudiante',
  );
  final charla = Charla(
    id: 'talk-id',
    titulo: 'Introducción a la inteligencia artificial',
    area: 'IA',
    ponente: 'Dra. María Pérez',
    fecha: DateTime(2026, 12, 8),
    hora: '16:00',
    lugar: 'Paraninfo UNSAAC',
    horas: 2,
  );
  final asistenciaValidada = Asistencia(
    id: 'attendance-12345678',
    charlaId: 'talk-id',
    estudianteId: 'student-id',
    metodo: 'qr',
    estado: 'validada',
    registradaEn: DateTime(2026, 12, 8, 16),
    charla: charla,
  );

  test('genera un PDF para una asistencia validada', () async {
    final bytes = await CertificateService.generar(
      estudiante: estudiante,
      asistencia: asistenciaValidada,
    );

    expect(String.fromCharCodes(bytes.take(4)), '%PDF');
    expect(bytes.length, greaterThan(1000));
  });

  test('rechaza generar un certificado con asistencia pendiente', () async {
    final pendiente = Asistencia(
      id: 'attendance-pending',
      charlaId: charla.id,
      estudianteId: estudiante.id,
      metodo: 'comprobante',
      estado: 'pendiente',
      registradaEn: DateTime(2026, 12, 8, 16),
      charla: charla,
    );

    await expectLater(
      CertificateService.generar(estudiante: estudiante, asistencia: pendiente),
      throwsA(isA<StateError>()),
    );
  });
}
