import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../../../core/theme/app_colors.dart';
import '../domain/asistencia.dart';
import 'asistencia_providers.dart';

class EscanearQrPage extends ConsumerStatefulWidget {
  const EscanearQrPage({super.key});

  @override
  ConsumerState<EscanearQrPage> createState() => _EscanearQrPageState();
}

class _EscanearQrPageState extends ConsumerState<EscanearQrPage> {
  final _controller = MobileScannerController();
  bool _procesando = false;
  String? _mensaje;
  bool _ok = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _procesar(String contenido) async {
    if (_procesando) return;
    setState(() {
      _procesando = true;
      _mensaje = null;
    });
    try {
      final charla = await ref
          .read(asistenciaRepositoryProvider)
          .registrarPorQr(contenido);
      ref.invalidate(misAsistenciasProvider);
      _ok = true;
      _mensaje = 'Asistencia registrada: ${charla.titulo}';
    } on AsistenciaException catch (e) {
      _ok = false;
      _mensaje = e.mensaje;
    } catch (_) {
      _ok = false;
      _mensaje = 'No se pudo registrar. Revisa tu conexión.';
    }
    if (mounted) setState(() {});
    await Future.delayed(const Duration(seconds: 3));
    if (mounted) {
      setState(() {
        _procesando = false;
        _mensaje = null;
      });
    }
  }

  Future<void> _pegarManual() async {
    final c = TextEditingController();
    final texto = await showDialog<String>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Contenido del QR (pruebas)'),
        content: TextField(controller: c, maxLines: 3),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, c.text),
            child: const Text('Enviar'),
          ),
        ],
      ),
    );
    if (texto != null && texto.trim().isNotEmpty) _procesar(texto.trim());
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: AppColors.azulOscuro,
        foregroundColor: Colors.white,
        title: const Text('Escanear QR'),
        actions: [
          if (kDebugMode)
            IconButton(
              icon: const Icon(Icons.keyboard),
              onPressed: _pegarManual,
            ),
        ],
      ),
      body: Stack(
        fit: StackFit.expand,
        children: [
          MobileScanner(
            controller: _controller,
            onDetect: (capture) {
              final raw = capture.barcodes.isEmpty
                  ? null
                  : capture.barcodes.first.rawValue;
              if (raw != null) _procesar(raw);
            },
          ),
          Center(
            child: Container(
              width: 250,
              height: 250,
              decoration: BoxDecoration(
                border: Border.all(color: Colors.lightBlueAccent, width: 3),
                borderRadius: BorderRadius.circular(20),
              ),
            ),
          ),
          Positioned(
            left: 16,
            right: 16,
            bottom: 24,
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 200),
              child: _mensaje == null
                  ? Container(
                      key: const ValueKey('hint'),
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: Colors.black54,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: const Text(
                        'Apunta la cámara al QR de la charla',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: Colors.white),
                      ),
                    )
                  : Container(
                      key: ValueKey(_mensaje),
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            _ok ? Icons.check_circle : Icons.error,
                            color: _ok ? AppColors.verde : AppColors.rojo,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              _mensaje!,
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
            ),
          ),
        ],
      ),
    );
  }
}
