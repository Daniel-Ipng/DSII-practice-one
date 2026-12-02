import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/db/local_database.dart';
import '../../../core/network/connectivity_service.dart';

class SyncService {
  final SupabaseClient db;
  final void Function()? onSynced;
  StreamSubscription<List<ConnectivityResult>>? _subscription;
  Timer? _timer;
  bool _sincronizando = false;

  SyncService(this.db, {this.onSynced});

  Future<void> iniciar() async {
    await sincronizar();
    _subscription ??= ConnectivityService.instance.onConnectivityChanged.listen(
      (_) {
        sincronizar();
      },
    );
    _timer ??= Timer.periodic(const Duration(seconds: 30), (_) {
      sincronizar();
    });
  }

  void detener() {
    _subscription?.cancel();
    _subscription = null;
    _timer?.cancel();
    _timer = null;
  }

  Future<int> sincronizar() async {
    if (_sincronizando) return 0;
    if (!await ConnectivityService.instance.hayConexion) return 0;
    final uid = db.auth.currentUser?.id;
    if (uid == null) return 0;

    _sincronizando = true;
    var sincronizados = 0;
    try {
      final cola = await LocalDatabase.instance.cola();
      for (final item in cola) {
        final estudianteId = item['estudiante_id'] as String;
        if (estudianteId != uid) continue;

        String? archivoSubido;
        try {
          final tipo = item['tipo'] as String;
          if (tipo == 'comprobante') {
            final bytes = Uint8List.fromList(
              (item['archivo_bytes'] as List<dynamic>).cast<int>(),
            );
            final nombre = item['archivo_nombre'] as String;
            final path =
                '$uid/${item['charla_id']}/${DateTime.now().millisecondsSinceEpoch}_${nombre.replaceAll(RegExp(r'[^a-zA-Z0-9_.-]'), '_')}';
            archivoSubido = path;
            await db.storage
                .from('comprobantes')
                .uploadBinary(
                  path,
                  bytes,
                  fileOptions: FileOptions(
                    contentType: item['archivo_mime'] as String?,
                    upsert: false,
                  ),
                );
            await db.from('asistencias').insert({
              'charla_id': item['charla_id'],
              'estudiante_id': estudianteId,
              'metodo': 'comprobante',
              'estado': 'pendiente',
              'comprobante_url': path,
              'registrada_en': item['registrada_en'],
            });
          } else if (tipo == 'qr') {
            var token = item['qr_token'] as String?;
            if (token == null || token.isEmpty) {
              final cache = await LocalDatabase.instance.charlasCache();
              final charlaJson = cache[item['charla_id'] as String];
              if (charlaJson != null) {
                final charla = jsonDecode(charlaJson) as Map<String, dynamic>;
                if (charla['qr_activo'] == true) {
                  token = charla['qr_token'] as String?;
                }
              }
            }
            if (token == null || token.isEmpty) {
              await LocalDatabase.instance.sumarIntento(item['id'] as String);
              continue;
            }
            await db.rpc(
              'registrar_asistencia_qr',
              params: {
                'p_charla_id': item['charla_id'],
                'p_qr_token': token,
                'p_registrada_en': item['registrada_en'],
              },
            );
          } else {
            await LocalDatabase.instance.sumarIntento(item['id'] as String);
            continue;
          }
          await LocalDatabase.instance.eliminarCola(item['id'] as String);
          sincronizados++;
        } on PostgrestException catch (e) {
          if (e.code == '23505') {
            if (archivoSubido != null) {
              try {
                await db.storage.from('comprobantes').remove([archivoSubido]);
              } catch (_) {}
            }
            await LocalDatabase.instance.eliminarCola(item['id'] as String);
            sincronizados++;
          } else {
            await LocalDatabase.instance.sumarIntento(item['id'] as String);
          }
        } catch (_) {
          await LocalDatabase.instance.sumarIntento(item['id'] as String);
        }
      }
    } finally {
      _sincronizando = false;
    }
    if (sincronizados > 0) onSynced?.call();
    return sincronizados;
  }
}
