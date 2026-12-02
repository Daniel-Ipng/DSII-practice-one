import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/app_components.dart';
import '../../charlas/presentation/charlas_providers.dart';
import '../data/asistencia_repository.dart';
import 'asistencia_providers.dart';

class GenerarQrPage extends ConsumerStatefulWidget {
  const GenerarQrPage({super.key});

  @override
  ConsumerState<GenerarQrPage> createState() => _GenerarQrPageState();
}

class _GenerarQrPageState extends ConsumerState<GenerarQrPage> {
  String? _id;
  bool _trabajando = false;

  Future<void> _toggle(String id, bool activar) async {
    setState(() => _trabajando = true);
    try {
      await ref.read(asistenciaRepositoryProvider).setQr(id, activar);
      await ref.read(charlasProvider.notifier).recargar();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Error: $e')));
      }
    } finally {
      if (mounted) setState(() => _trabajando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final lista = ref.watch(charlasProvider).value ?? [];
    if (_id == null && lista.isNotEmpty) _id = lista.first.id;
    final charla = lista.where((c) => c.id == _id).firstOrNull;

    return Scaffold(
      backgroundColor: AppColors.fondo,
      appBar: AppBar(title: const Text('Generar QR')),
      body: SafeArea(
        top: false,
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 680),
            child: lista.isEmpty
                ? const Center(child: Text('Primero crea o importa charlas'))
                : ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      DropdownButtonFormField<String>(
                        initialValue: _id,
                        isExpanded: true,
                        decoration: const InputDecoration(
                          labelText: 'Charla',
                          filled: true,
                          fillColor: Colors.white,
                          border: OutlineInputBorder(),
                        ),
                        items: [
                          for (final c in lista)
                            DropdownMenuItem(
                              value: c.id,
                              child: Text(
                                c.titulo,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                        ],
                        onChanged: (v) => setState(() => _id = v),
                      ),
                      const SizedBox(height: 16),
                      if (charla != null)
                        AppCard(
                          padding: const EdgeInsets.all(18),
                          child: Column(
                            children: [
                              Text(
                                charla.titulo,
                                textAlign: TextAlign.center,
                                maxLines: 3,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 17,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                '${charla.area} • ${charla.ponente}',
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  color: AppColors.textSecondary,
                                ),
                              ),
                              Text(
                                '${charla.fechaCorta} • ${charla.hora}',
                                style: const TextStyle(color: AppColors.gris),
                              ),
                              Text(
                                '${charla.horas} h'
                                '${charla.lugar == null || charla.lugar!.isEmpty ? '' : ' • ${charla.lugar}'}',
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  color: AppColors.textSecondary,
                                ),
                              ),
                              const SizedBox(height: 16),
                              if (charla.qrActivo &&
                                  charla.qrToken != null) ...[
                                LayoutBuilder(
                                  builder: (context, constraints) {
                                    final side = math.min(
                                      280.0,
                                      constraints.maxWidth - 24,
                                    );
                                    return QrImageView(
                                      data: AsistenciaRepository.contenidoQr(
                                        charla,
                                      ),
                                      size: side,
                                      backgroundColor: Colors.white,
                                    );
                                  },
                                ),
                                const SizedBox(height: 8),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 14,
                                    vertical: 6,
                                  ),
                                  decoration: BoxDecoration(
                                    color: AppColors.verde.withValues(
                                      alpha: 0.12,
                                    ),
                                    borderRadius: BorderRadius.circular(20),
                                  ),
                                  child: const Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        Icons.check_circle,
                                        color: AppColors.verde,
                                        size: 18,
                                      ),
                                      SizedBox(width: 6),
                                      Text(
                                        'QR Activo',
                                        style: TextStyle(
                                          color: AppColors.verde,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ] else
                                Padding(
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 40,
                                  ),
                                  child: Text(
                                    charla.qrActivo
                                        ? 'El QR está activo, pero no tiene un token disponible.'
                                        : 'El QR está desactivado',
                                    textAlign: TextAlign.center,
                                    style: TextStyle(color: AppColors.gris),
                                  ),
                                ),
                              const SizedBox(height: 12),
                              Align(
                                alignment: Alignment.center,
                                child: charla.qrActivo
                                    ? OutlinedButton.icon(
                                        onPressed: _trabajando
                                            ? null
                                            : () => _toggle(
                                                charla.id,
                                                !charla.qrActivo,
                                              ),
                                        icon: const Icon(
                                          Icons.pause_circle_outline,
                                        ),
                                        label: const Text('Desactivar QR'),
                                      )
                                    : AppButton(
                                        text: 'Activar QR',
                                        icon: Icons.qr_code_2,
                                        isLoading: _trabajando,
                                        onPressed: () => _toggle(
                                          charla.id,
                                          !charla.qrActivo,
                                        ),
                                      ),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
          ),
        ),
      ),
    );
  }
}
