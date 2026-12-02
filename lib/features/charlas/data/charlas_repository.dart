import 'package:supabase_flutter/supabase_flutter.dart';

import '../domain/charla.dart';

class CharlasRepository {
  final SupabaseClient _db;
  CharlasRepository(this._db);

  Future<List<Charla>> listar() async {
    final data = await _db
        .from('charlas')
        .select()
        .order('fecha', ascending: true)
        .order('hora', ascending: true);
    return data.map<Charla>((m) => Charla.fromMap(m)).toList();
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
        .where((c) => !existentes.contains('${c.titulo.toLowerCase()}|${c.fechaIso}'))
        .toList();
    if (aInsertar.isEmpty) return 0;

    final uid = _db.auth.currentUser?.id;
    await _db.from('charlas').insert(
          aInsertar.map((c) => {...c.toInsert(), 'created_by': uid}).toList(),
        );
    return aInsertar.length;
  }
}