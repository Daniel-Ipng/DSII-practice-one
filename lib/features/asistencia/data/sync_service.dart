import 'dart:async';
import 'dart:typed_data';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/db/local_database.dart';
import '../../../core/network/connectivity_service.dart';

class SyncService {
  final SupabaseClient db;
  StreamSubscription<List<ConnectivityResult>>? _subscription;
  Timer? _timer;
  bool _sincronizando = false;

  SyncService(this.db);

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
        try {
          final tipo = item['tipo'] as String;
          String? comprobanteUrl;
          if (tipo == 'comprobante') {
            final bytes = Uint8List.fromList(
              (item['archivo_bytes'] as List<dynamic>).cast<int>(),
            );
            final nombre = item['archivo_nombre'] as String;
            final path =
                '$uid/${item['charla_id']}/${DateTime.now().millisecondsSinceEpoch}_${nombre.replaceAll(RegExp(r'[^a-zA-Z0-9_.-]'), '_')}';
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
            comprobanteUrl = db.storage.from('comprobantes').getPublicUrl(path);
          }

          await db.from('asistencias').insert({
            'charla_id': item['charla_id'],
            'estudiante_id': uid,
            'metodo': tipo,
            'estado': tipo == 'qr' ? 'validada' : 'pendiente',
            'comprobante_url': comprobanteUrl,
            'registrada_en': item['registrada_en'],
          });
          await LocalDatabase.instance.eliminarCola(item['id'] as String);
          sincronizados++;
        } catch (_) {
          await LocalDatabase.instance.sumarIntento(item['id'] as String);
        }
      }
    } finally {
      _sincronizando = false;
    }
    return sincronizados;
  }
}
