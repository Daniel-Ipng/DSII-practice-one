import 'dart:convert';
import 'dart:typed_data';

import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';

import '../../../core/db/local_database.dart';
import '../../../core/network/connectivity_service.dart';
import '../../charlas/domain/charla.dart';
import '../domain/asistencia.dart';

class AsistenciaRepository {
  final SupabaseClient _db;
  AsistenciaRepository(this._db);

  Future<List<Asistencia>> misAsistencias() async {
    final uid = _db.auth.currentUser!.id;
    late List<Asistencia> asistencias;
    try {
      final data = await _db
          .from('asistencias')
          .select('*, charlas(*)')
          .eq('estudiante_id', uid)
          .order('registrada_en', ascending: false);
      await LocalDatabase.instance.limpiarAsistenciasCache();
      for (final m in data) {
        await LocalDatabase.instance.guardarAsistencia(
          m['id'] as String,
          jsonEncode(m),
        );
      }
      asistencias = data.map<Asistencia>((m) => Asistencia.fromMap(m)).toList();
    } catch (_) {
      final cache = await LocalDatabase.instance.asistenciasCache();
      asistencias = cache
          .map(
            (json) =>
                Asistencia.fromMap(jsonDecode(json) as Map<String, dynamic>),
          )
          .where((asistencia) => asistencia.estudianteId == uid)
          .toList();
    }

    final queued = await LocalDatabase.instance.colaDeEstudiante(uid);
    if (queued.isEmpty) return asistencias;

    final charlasCache = await LocalDatabase.instance.charlasCache();
    for (final item in queued) {
      final charlaId = item['charla_id'] as String;
      // A queued item can remain briefly after the server accepted it.
      if (asistencias.any((a) => a.charlaId == charlaId)) continue;
      final charlaJson = charlasCache[charlaId];

      asistencias.add(
        Asistencia(
          id: 'local_${item['id']}',
          charlaId: charlaId,
          estudianteId: uid,
          metodo: item['tipo'] as String,
          estado: 'pendiente',
          registradaEn: DateTime.parse(item['registrada_en'] as String)
              .toLocal(),
          charla: charlaJson == null
              ? null
              : Charla.fromMap(jsonDecode(charlaJson) as Map<String, dynamic>),
        ),
      );
    }

    asistencias.sort((a, b) => b.registradaEn.compareTo(a.registradaEn));
    return asistencias;
  }

  Future<List<Asistencia>> porCharla(String charlaId) async {
    final data = await _db
        .from('asistencias')
        .select()
        .eq('charla_id', charlaId)
        .order('registrada_en', ascending: true);
    final ids = data.map((m) => m['estudiante_id'] as String).toSet().toList();
    final List<Map<String, dynamic>> perfiles = ids.isEmpty
        ? []
        : await _db
              .from('perfiles')
              .select('id, codigo, nombres, apellidos')
              .inFilter('id', ids);
    final perfilesPorId = {for (final p in perfiles) p['id'] as String: p};
    return data
        .map<Asistencia>(
          (m) => Asistencia.fromMap({
            ...m,
            'perfiles': perfilesPorId[m['estudiante_id']],
          }),
        )
        .toList();
  }

  Future<List<Asistencia>> actividadReciente({int limite = 5}) async {
    final data = await _db
        .from('asistencias')
        .select('*, charlas(*)')
        .order('registrada_en', ascending: false)
        .limit(limite);
    return data.map<Asistencia>((m) => Asistencia.fromMap(m)).toList();
  }

  Future<void> cambiarEstado(String id, String estado) async {
    await _db.from('asistencias').update({'estado': estado}).eq('id', id);
  }

  Future<void> setQr(String charlaId, bool activo) async {
    await _db
        .from('charlas')
        .update({
          'qr_activo': activo,
          'qr_token': activo ? const Uuid().v4() : null,
          'qr_token_previo': null,
        })
        .eq('id', charlaId);
  }

  Future<String> rotarQr(String charlaId) async {
    final nuevo = await _db.rpc(
      'rotar_qr_charla',
      params: {'p_charla_id': charlaId},
    );
    return nuevo as String;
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

    final uid = _db.auth.currentUser?.id;
    if (uid == null) {
      throw const AsistenciaException(
        'Inicia sesión para registrar asistencia.',
      );
    }
    final hayConexion = await ConnectivityService.instance.hayConexion;
    Charla? charla;
    if (hayConexion) {
      try {
        final m = await _db.from('charlas').select().eq('id', id).maybeSingle();
        if (m != null) charla = Charla.fromMap(m);
      } catch (_) {}
    }
    if (charla == null) {
      final cache = await LocalDatabase.instance.charlasCache();
      final json = cache[id];
      if (json != null) {
        charla = Charla.fromMap(jsonDecode(json) as Map<String, dynamic>);
      }
    }

    if (!hayConexion) {
      await LocalDatabase.instance.encolar({
        'id': const Uuid().v4(),
        'tipo': 'qr',
        'charla_id': id,
        'estudiante_id': uid,
        'registrada_en': DateTime.now().toUtc().toIso8601String(),
        'archivo_bytes': null,
        'archivo_nombre': null,
        'archivo_mime': null,
        'qr_token': token,
        'intentos': 0,
      });
      throw const AsistenciaException(
        'Sin conexión: asistencia guardada y se sincronizará automáticamente',
      );
    }

    if (charla == null) throw const AsistenciaException('La charla no existe');

    try {
      await _db.rpc(
        'registrar_asistencia_qr',
        params: {
          'p_charla_id': id,
          'p_qr_token': token,
          'p_registrada_en': DateTime.now().toUtc().toIso8601String(),
        },
      );
    } on PostgrestException catch (e) {
      if (e.code == '23505') {
        throw const AsistenciaException(
          'Ya registraste tu asistencia en esta charla',
        );
      }
      if (e.code == '22023') {
        throw const AsistenciaException('Este QR es inválido o está inactivo');
      }
      rethrow;
    }
    return charla;
  }

  Future<Charla> registrarComprobante({
    required String charlaId,
    required List<int> bytes,
    required String nombre,
    required String mimeType,
  }) async {
    final uid = _db.auth.currentUser!.id;
    Charla? charla;
    try {
      final charlaData = await _db
          .from('charlas')
          .select()
          .eq('id', charlaId)
          .maybeSingle();
      if (charlaData != null) charla = Charla.fromMap(charlaData);
    } catch (_) {}
    if (charla == null) {
      final cache = await LocalDatabase.instance.charlasCache();
      final json = cache[charlaId];
      if (json != null) {
        charla = Charla.fromMap(jsonDecode(json) as Map<String, dynamic>);
      }
    }
    if (charla == null) {
      throw const AsistenciaException('La charla no existe');
    }

    if (!await ConnectivityService.instance.hayConexion) {
      await LocalDatabase.instance.encolar({
        'id': const Uuid().v4(),
        'tipo': 'comprobante',
        'charla_id': charlaId,
        'estudiante_id': uid,
        'registrada_en': DateTime.now().toUtc().toIso8601String(),
        'archivo_bytes': bytes,
        'archivo_nombre': nombre,
        'archivo_mime': mimeType,
        'intentos': 0,
      });
      throw const AsistenciaException(
        'Sin conexión: comprobante guardado y se sincronizará automáticamente',
      );
    }

    final safeName = nombre.replaceAll(RegExp(r'[^a-zA-Z0-9_.-]'), '_');
    final path =
        '$uid/$charlaId/${DateTime.now().millisecondsSinceEpoch}_$safeName';
    await _db.storage
        .from('comprobantes')
        .uploadBinary(
          path,
          Uint8List.fromList(bytes),
          fileOptions: FileOptions(contentType: mimeType, upsert: false),
        );
    try {
      await _db.from('asistencias').insert({
        'charla_id': charlaId,
        'estudiante_id': uid,
        'metodo': 'comprobante',
        'estado': 'pendiente',
        // Store the object path so the bucket can remain private.
        'comprobante_url': path,
        'registrada_en': DateTime.now().toUtc().toIso8601String(),
      });
    } on PostgrestException catch (e) {
      if (e.code == '23505') {
        try {
          await _db.storage.from('comprobantes').remove([path]);
        } catch (_) {}
        throw const AsistenciaException(
          'Ya registraste tu asistencia en esta charla',
        );
      }
      rethrow;
    }
    return charla;
  }

  Future<AdminStats> stats() async {
    final charlas = await _db.from('charlas').select('fecha');
    final estudiantes = await _db
        .from('perfiles')
        .select('id')
        .eq('rol', 'estudiante');
    final asist = await _db.from('asistencias').select('estado');
    final n = DateTime.now();
    final hoy = DateTime(n.year, n.month, n.day);
    final proximas = charlas
        .where((m) => !DateTime.parse(m['fecha'] as String).isBefore(hoy))
        .length;
    return AdminStats(
      totalCharlas: charlas.length,
      totalEstudiantes: estudiantes.length,
      totalAsistencias: asist.length,
      pendientes: asist.where((m) => m['estado'] == 'pendiente').length,
      proximas: proximas,
    );
  }
}
