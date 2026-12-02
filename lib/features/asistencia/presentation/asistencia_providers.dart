import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../data/asistencia_repository.dart';
import '../data/sync_service.dart';
import '../domain/asistencia.dart';

final asistenciaRepositoryProvider = Provider<AsistenciaRepository>(
  (ref) => AsistenciaRepository(Supabase.instance.client),
);

final syncServiceProvider = Provider<SyncService>((ref) {
  final sync = SyncService(
    Supabase.instance.client,
    onSynced: () {
      ref.invalidate(misAsistenciasProvider);
      ref.invalidate(actividadRecienteProvider);
      ref.invalidate(adminStatsProvider);
    },
  );
  sync.iniciar();
  ref.onDispose(sync.detener);
  return sync;
});

final misAsistenciasProvider = FutureProvider.autoDispose<List<Asistencia>>((
  ref,
) {
  return ref.read(asistenciaRepositoryProvider).misAsistencias();
});

final asistentesProvider = FutureProvider.autoDispose
    .family<List<Asistencia>, String>((ref, charlaId) {
      return ref.read(asistenciaRepositoryProvider).porCharla(charlaId);
    });

final actividadRecienteProvider = FutureProvider.autoDispose<List<Asistencia>>((
  ref,
) {
  return ref.read(asistenciaRepositoryProvider).actividadReciente();
});

final adminStatsProvider = FutureProvider.autoDispose<AdminStats>((ref) {
  return ref.read(asistenciaRepositoryProvider).stats();
});
