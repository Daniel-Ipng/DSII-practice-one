import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../data/charlas_repository.dart';
import '../domain/charla.dart';

final charlasRepositoryProvider = Provider<CharlasRepository>(
  (ref) => CharlasRepository(Supabase.instance.client),
);

class CharlasController extends AsyncNotifier<List<Charla>> {
  CharlasRepository get _repo => ref.read(charlasRepositoryProvider);

  @override
  Future<List<Charla>> build() => _repo.listar();

  Future<void> recargar() async {
    state = await AsyncValue.guard(_repo.listar);
  }

  Future<void> crear(Charla c) async {
    await _repo.crear(c);
    await recargar();
  }

  Future<void> actualizar(Charla c) async {
    await _repo.actualizar(c);
    await recargar();
  }

  Future<void> eliminar(String id) async {
    await _repo.eliminar(id);
    await recargar();
  }

  Future<int> importar(List<Charla> nuevas) async {
    final n = await _repo.importar(nuevas);
    await recargar();
    return n;
  }
}

final charlasProvider = AsyncNotifierProvider<CharlasController, List<Charla>>(
  CharlasController.new,
);

// ---------- Filtros del catálogo ----------

class FiltrosState {
  final String busqueda;
  final String? area;
  final String? ponente;
  final DateTime? fecha;

  const FiltrosState({this.busqueda = '', this.area, this.ponente, this.fecha});
}

class FiltrosController extends Notifier<FiltrosState> {
  @override
  FiltrosState build() => const FiltrosState();

  void setBusqueda(String v) => state = FiltrosState(
    busqueda: v,
    area: state.area,
    ponente: state.ponente,
    fecha: state.fecha,
  );

  void setArea(String? v) => state = FiltrosState(
    busqueda: state.busqueda,
    area: v,
    ponente: state.ponente,
    fecha: state.fecha,
  );

  void setPonente(String? v) => state = FiltrosState(
    busqueda: state.busqueda,
    area: state.area,
    ponente: v,
    fecha: state.fecha,
  );

  void setFecha(DateTime? v) => state = FiltrosState(
    busqueda: state.busqueda,
    area: state.area,
    ponente: state.ponente,
    fecha: v,
  );
}

final filtrosProvider = NotifierProvider<FiltrosController, FiltrosState>(
  FiltrosController.new,
);

final charlasFiltradasProvider = Provider<AsyncValue<List<Charla>>>((ref) {
  final f = ref.watch(filtrosProvider);
  return ref.watch(charlasProvider).whenData((lista) {
    final q = f.busqueda.trim().toLowerCase();
    return lista.where((c) {
      if (f.area != null && c.area != f.area) return false;
      if (f.ponente != null && c.ponente != f.ponente) return false;
      if (f.fecha != null &&
          (c.fecha.year != f.fecha!.year ||
              c.fecha.month != f.fecha!.month ||
              c.fecha.day != f.fecha!.day)) {
        return false;
      }
      if (q.isNotEmpty &&
          !('${c.titulo} ${c.ponente} ${c.area}'.toLowerCase().contains(q))) {
        return false;
      }
      return true;
    }).toList();
  });
});
