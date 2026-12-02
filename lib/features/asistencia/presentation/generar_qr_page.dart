import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../../core/theme/app_colors.dart';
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
      appBar: AppBar(
        backgroundColor: AppColors.azulOscuro,
        foregroundColor: Colors.white,
        title: const Text('Generar QR'),
      ),
      body: lista.isEmpty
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
                        child: Text(c.titulo, overflow: TextOverflow.ellipsis),
                      ),
                  ],
                  onChanged: (v) => setState(() => _id = v),
                ),
                const SizedBox(height: 16),
                if (charla != null)
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Column(
                      children: [
                        Text(
                          charla.titulo,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        Text(
                          '${charla.fechaCorta} • ${charla.hora}',
                          style: const TextStyle(color: AppColors.gris),
                        ),
                        const SizedBox(height: 16),
                        if (charla.qrActivo && charla.qrToken != null) ...[
                          QrImageView(
                            data: AsistenciaRepository.contenidoQr(charla),
                            size: 240,
                            backgroundColor: Colors.white,
                          ),
                          const SizedBox(height: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.verde.withValues(alpha: 0.12),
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
                          const Padding(
                            padding: EdgeInsets.symmetric(vertical: 40),
                            child: Text(
                              'El QR está desactivado',
                              style: TextStyle(color: AppColors.gris),
                            ),
                          ),
                        const SizedBox(height: 16),
                        SizedBox(
                          width: double.infinity,
                          height: 50,
                          child: FilledButton(
                            style: FilledButton.styleFrom(
                              backgroundColor: charla.qrActivo
                                  ? AppColors.rojo
                                  : AppColors.azulOscuro,
                            ),
                            onPressed: _trabajando
                                ? null
                                : () => _toggle(charla.id, !charla.qrActivo),
                            child: Text(
                              charla.qrActivo ? 'Desactivar QR' : 'Activar QR',
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
    );
  }
}
