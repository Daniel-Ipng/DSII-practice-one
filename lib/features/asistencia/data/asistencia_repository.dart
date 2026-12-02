import 'dart:convert';

import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';

import '../../charlas/domain/charla.dart';
import '../domain/asistencia.dart';

class AsistenciaRepository {
  final SupabaseClient _db;
  AsistenciaRepository(this._db);

  Future<List<Asistencia>> misAsistencias() async {
    final uid = _db.auth.currentUser!.id;
    final data = await _db
        .from('asistencias')
        .select('*, charlas(*)')
        .eq('estudiante_id', uid)
        .order('registrada_en', ascending: false);
    return data.map<Asistencia>((m) => Asistencia.fromMap(m)).toList();
  }

  Future<List<Asistencia>> porCharla(String charlaId) async {
    final data = await _db
        .from('asistencias')
        .select('*, perfiles(*)')
        .eq('charla_id', charlaId)
        .order('registrada_en', ascending: true);
    return data.map<Asistencia>((m) => Asistencia.fromMap(m)).toList();
  }

  Future<void> cambiarEstado(String id, String estado) async {
    await _db.from('asistencias').update({'estado': estado}).eq('id', id);
  }

  Future<void> setQr(String charlaId, bool activo) async {
    await _db.from('charlas').update({
      'qr_activo': activo,
      if (activo) 'qr_token': const Uuid().v4(),
    }).eq('id', charlaId);
  }

  static String contenidoQr(Charla c) =>
      jsonEncode({'c': c.id, 't': c.qrToken});

  /// Valida el QR y registra la asistencia. Devuelve la charla.
  Future<Charla> registrarPorQr(String contenido) async {
    String id;
    String token;
    try {
      final data = jsonDecode(contenido) as Map<String, dynamic>;
      id = data['c'] as String;
      token = data['t'] as String;
    } catch (_) {
      throw const AsistenciaException('Este código QR no es de AsisteUNSAAC');
    }

    final m = await _db.from('charlas').select().eq('id', id).maybeSingle();
    if (m == null) throw const AsistenciaException('La charla no existe');
    final charla = Charla.fromMap(m);
    if (!charla.qrActivo || charla.qrToken != token) {
      throw const AsistenciaException('Este QR ya no está activo');
    }

    try {
      await _db.from('asistencias').insert({
        'charla_id': charla.id,
        'estudiante_id': _db.auth.currentUser!.id,
        'metodo': 'qr',
        'estado': 'validada',
        'registrada_en': DateTime.now().toUtc().toIso8601String(),
      });
    } on PostgrestException catch (e) {
      if (e.code == '23505') {
        throw const AsistenciaException(
            'Ya registraste tu asistencia en esta charla');
      }
      rethrow;
    }
    return charla;
  }

  Future<AdminStats> stats() async {
    final charlas = await _db.from('charlas').select('fecha');
    final estudiantes =
        await _db.from('perfiles').select('id').eq('rol', 'estudiante');
    final asist = await _db.from('asistencias').select('id');
    final n = DateTime.now();
    final hoy = DateTime(n.year, n.month, n.day);
    final proximas = charlas
        .where((m) => !DateTime.parse(m['fecha'] as String).isBefore(hoy))
        .length;
    return AdminStats(
      totalCharlas: charlas.length,
      totalEstudiantes: estudiantes.length,
      totalAsistencias: asist.length,
      proximas: proximas,
    );
  }
}