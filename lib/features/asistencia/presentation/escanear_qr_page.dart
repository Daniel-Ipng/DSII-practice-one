import 'dart:math' as math;

import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/app_components.dart';
import '../../../core/widgets/page_widgets.dart';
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
      builder: (dialogContext) => AlertDialog(
        title: const Text('Contenido del QR (pruebas)'),
        content: TextField(controller: c, maxLines: 3),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, c.text),
            child: const Text('Enviar'),
          ),
        ],
      ),
    );
    c.dispose();
    if (texto != null && texto.trim().isNotEmpty) _procesar(texto.trim());
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        top: false,
        child: Column(
          children: [
            PageHeader(
              title: 'Escanear QR',
              subtitle: 'Apunta la cámara al código de la charla',
              actions: [
                if (kDebugMode)
                  CircleIconButton(
                    icon: Icons.keyboard_alt_outlined,
                    tooltip: 'Pegar contenido (pruebas)',
                    onPressed: _pegarManual,
                  ),
              ],
            ),
            Expanded(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final frame = math.min(
                    300.0,
                    math.min(
                      constraints.maxWidth * 0.72,
                      constraints.maxHeight * 0.6,
                    ),
                  );
                  return Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(24),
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
                            placeholderBuilder: (_) => const ColoredBox(
                              color: Colors.black,
                              child: Center(child: CircularProgressIndicator()),
                            ),
                            errorBuilder: (context, error) {
                              final denegado =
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
                                          size: 40,
                                          color: AppColors.textSecondary,
                                        ),
                                        const SizedBox(height: 12),
                                        Text(
                                          denegado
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
                              child: SizedBox(
                                width: frame,
                                height: frame,
                                child: const CustomPaint(
                                  painter: _MarcoPainter(Colors.white),
                                ),
                              ),
                            ),
                          ),
                          Positioned(
                            left: 0,
                            right: 0,
                            bottom: 16,
                            child: Center(
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 8,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.black.withValues(alpha: 0.5),
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: const Text(
                                  'Mantén el código dentro del marco',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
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
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color:
                              (_mensaje == null
                                      ? AppColors.primary
                                      : (_ok
                                            ? AppColors.success
                                            : AppColors.error))
                                  .withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Icon(
                          _mensaje == null
                              ? Icons.qr_code_scanner_rounded
                              : (_ok
                                    ? Icons.check_circle_outline
                                    : Icons.error_outline),
                          color: _mensaje == null
                              ? AppColors.primary
                              : (_ok ? AppColors.success : AppColors.error),
                          size: 20,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          _mensaje ?? 'Mantén el teléfono estable y evita reflejos sobre el código.',
                          style: const TextStyle(
                            fontSize: 13,
                            color: AppColors.textPrimary,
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
      ),
    );
  }
}

/// Dibuja las cuatro esquinas del marco de escaneo.
class _MarcoPainter extends CustomPainter {
  const _MarcoPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round;
    const c = 36.0;
    const r = 24.0;
    final w = size.width;
    final h = size.height;
    final path = Path()
      ..moveTo(0, c)
      ..lineTo(0, r)
      ..arcToPoint(const Offset(r, 0), radius: const Radius.circular(r))
      ..lineTo(c, 0)
      ..moveTo(w - c, 0)
      ..lineTo(w - r, 0)
      ..arcToPoint(Offset(w, r), radius: const Radius.circular(r))
      ..lineTo(w, c)
      ..moveTo(w, h - c)
      ..lineTo(w, h - r)
      ..arcToPoint(Offset(w - r, h), radius: const Radius.circular(r))
      ..lineTo(w - c, h)
      ..moveTo(c, h)
      ..lineTo(r, h)
      ..arcToPoint(Offset(0, h - r), radius: const Radius.circular(r))
      ..lineTo(0, h - c);
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _MarcoPainter oldDelegate) =>
      oldDelegate.color != color;
}
