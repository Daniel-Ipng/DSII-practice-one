import 'dart:math' as math;

import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/app_components.dart';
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

  Future<void> _reanudarCamara() async {
    try {
      await _controller.start();
    } catch (e) {
      if (mounted) {
        setState(() {
          _ok = false;
          _mensaje = 'No se pudo iniciar la cámara: $e';
        });
      }
    }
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
      ref.invalidate(misAsistenciasProvider);
      _ok = e.mensaje.startsWith('Sin conexión:');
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
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Escanear QR'),
        actions: [
          if (kDebugMode)
            IconButton(
              icon: const Icon(Icons.keyboard),
              onPressed: _pegarManual,
            ),
        ],
      ),
      body: SafeArea(
        top: false,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final frameSide = math.min(
              320.0,
              math.min(
                constraints.maxWidth * 0.72,
                constraints.maxHeight * 0.48,
              ),
            );
            return Column(
              children: [
                const Padding(
                  padding: EdgeInsets.fromLTRB(20, 12, 20, 8),
                  child: Text(
                    'Centra el código dentro del marco para registrar tu asistencia.',
                    textAlign: TextAlign.center,
                  ),
                ),
                Expanded(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(16),
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        MobileScanner(
                          controller: _controller,
                          fit: BoxFit.cover,
                          onDetect: (capture) {
                            final raw = capture.barcodes.isEmpty
                                ? null
                                : capture.barcodes.first.rawValue;
                            if (raw != null) _procesar(raw);
                          },
                          placeholderBuilder: (_) =>
                              const Center(child: CircularProgressIndicator()),
                          errorBuilder: (context, error) {
                            final permissionDenied =
                                error.errorCode ==
                                MobileScannerErrorCode.permissionDenied;
                            return ColoredBox(
                              color: AppColors.surface,
                              child: Center(
                                child: Padding(
                                  padding: const EdgeInsets.all(24),
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      const Icon(
                                        Icons.no_photography_outlined,
                                        size: 36,
                                        color: AppColors.textSecondary,
                                      ),
                                      const SizedBox(height: 12),
                                      Text(
                                        permissionDenied
                                            ? 'Permite el acceso a la cámara para escanear.'
                                            : 'No se pudo iniciar la cámara.',
                                        textAlign: TextAlign.center,
                                      ),
                                      const SizedBox(height: 8),
                                      TextButton.icon(
                                        onPressed: _reanudarCamara,
                                        icon: const Icon(Icons.refresh),
                                        label: const Text('Reintentar'),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                        IgnorePointer(
                          child: Center(
                            child: Container(
                              width: frameSide,
                              height: frameSide,
                              decoration: BoxDecoration(
                                border: Border.all(
                                  color: Colors.white,
                                  width: 2,
                                ),
                                borderRadius: BorderRadius.circular(16),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 720),
                      child: AnimatedSwitcher(
                        duration: const Duration(milliseconds: 200),
                        child: AppCard(
                          key: ValueKey(_mensaje ?? 'hint'),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 12,
                          ),
                          child: Row(
                            children: [
                              Icon(
                                _mensaje == null
                                    ? Icons.qr_code_scanner
                                    : (_ok
                                          ? Icons.check_circle_outline
                                          : Icons.error_outline),
                                color: _mensaje == null
                                    ? AppColors.primary
                                    : (_ok
                                          ? AppColors.success
                                          : AppColors.error),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  _mensaje ?? 'Mantén el teléfono estable y evita reflejos sobre el código.',
                                  textAlign: TextAlign.start,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
