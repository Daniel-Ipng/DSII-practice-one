import 'dart:convert';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/db/local_database.dart';
import '../domain/charla.dart';

class CharlasRepository {
  final SupabaseClient _db;
  CharlasRepository(this._db);

  Future<List<Charla>> listar() async {
    try {
      final data = await _db
          .from('charlas')
          .select()
          .order('fecha', ascending: true)
          .order('hora', ascending: true);
      final lista = data.map<Charla>((m) => Charla.fromMap(m)).toList();
      for (final charla in lista) {
        await LocalDatabase.instance.guardarCharla(
          charla.id,
          jsonEncode({
            'id': charla.id,
            'titulo': charla.titulo,
            'area': charla.area,
            'ponente': charla.ponente,
            'fecha': charla.fechaIso,
            'hora': charla.hora,
            'lugar': charla.lugar,
            'horas': charla.horas,
            'qr_token': charla.qrToken,
            'qr_token_previo': charla.qrTokenPrevio,
            'qr_activo': charla.qrActivo,
          }),
        );
      }
      return lista;
    } catch (_) {
      final cache = await LocalDatabase.instance.charlasCache();
      return cache.values
          .map(
            (json) => Charla.fromMap(jsonDecode(json) as Map<String, dynamic>),
          )
          .toList()
        ..sort(
          (a, b) =>
              '${a.fechaIso}${a.hora}'.compareTo('${b.fechaIso}${b.hora}'),
        );
    }
  }

  Future<void> crear(Charla c) async {
    await _db.from('charlas').insert({
      ...c.toInsert(),
      'created_by': _db.auth.currentUser?.id,
    });
  }

  Future<void> actualizar(Charla c) async {
    await _db.from('charlas').update(c.toInsert()).eq('id', c.id);
  }

  Future<void> eliminar(String id) async {
    await _db.from('charlas').delete().eq('id', id);
  }

  /// Inserta solo las charlas nuevas (mismo título + fecha = duplicado).
  /// Devuelve cuántas se insertaron.
  Future<int> importar(List<Charla> nuevas) async {
    final existentes = (await listar())
        .map((c) => '${c.titulo.toLowerCase()}|${c.fechaIso}')
        .toSet();
    final aInsertar = nuevas
        .where(
          (c) =>
              !existentes.contains('${c.titulo.toLowerCase()}|${c.fechaIso}'),
        )
        .toList();
    if (aInsertar.isEmpty) return 0;

    final uid = _db.auth.currentUser?.id;
    await _db
        .from('charlas')
        .insert(
          aInsertar.map((c) => {...c.toInsert(), 'created_by': uid}).toList(),
        );
    return aInsertar.length;
  }
}
