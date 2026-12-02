import '../../charlas/domain/charla.dart';

class Asistencia {
  final String id;
  final String charlaId;
  final String estudianteId;
  final String metodo; // qr | comprobante
  final String? comprobanteUrl;
  final String estado; // pendiente | validada | rechazada
  final DateTime registradaEn;
  final Charla? charla;
  final String? nombre;
  final String? codigo;

  const Asistencia({
    required this.id,
    required this.charlaId,
    required this.estudianteId,
    required this.metodo,
    this.comprobanteUrl,
    required this.estado,
    required this.registradaEn,
    this.charla,
    this.nombre,
    this.codigo,
  });

  factory Asistencia.fromMap(Map<String, dynamic> m) {
    final ch = m['charlas'];
    final pf = m['perfiles'];
    return Asistencia(
      id: m['id'] as String,
      charlaId: m['charla_id'] as String,
      estudianteId: m['estudiante_id'] as String,
      metodo: m['metodo'] as String,
      comprobanteUrl: m['comprobante_url'] as String?,
      estado: m['estado'] as String,
      registradaEn: DateTime.parse(m['registrada_en'] as String).toLocal(),
      charla: ch is Map<String, dynamic> ? Charla.fromMap(ch) : null,
      nombre: pf is Map<String, dynamic>
          ? '${pf['nombres']} ${pf['apellidos']}'.trim()
          : null,
      codigo: pf is Map<String, dynamic> ? pf['codigo'] as String? : null,
    );
  }
}

class AdminStats {
  final int totalCharlas;
  final int totalEstudiantes;
  final int totalAsistencias;
  final int pendientes;
  final int proximas;
  const AdminStats({
    required this.totalCharlas,
    required this.totalEstudiantes,
    required this.totalAsistencias,
    required this.pendientes,
    required this.proximas,
  });
}

class AsistenciaException implements Exception {
  final String mensaje;
  const AsistenciaException(this.mensaje);
  @override
  String toString() => mensaje;
}
