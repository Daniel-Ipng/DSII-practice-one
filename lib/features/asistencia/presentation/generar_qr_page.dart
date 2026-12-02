import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/app_components.dart';
import '../../../core/widgets/page_widgets.dart';
import '../../charlas/domain/charla.dart';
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
      body: SafeArea(
        top: false,
        child: Column(
          children: [
            const PageHeader(
              title: 'Generar QR',
              subtitle: 'Activa el código para registrar asistencias',
            ),
            Expanded(
              child: lista.isEmpty
                  ? const EmptyState(
                      icon: Icons.qr_code_2_rounded,
                      titulo: 'No hay charlas',
                      mensaje:
                          'Crea o importa charlas para generar códigos QR.',
                    )
                  : Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 560),
                        child: ListView(
                          padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
                          children: [
                            DropdownButtonFormField<String>(
                              initialValue: _id,
                              isExpanded: true,
                              decoration: const InputDecoration(
                                labelText: 'Charla',
                                prefixIcon: Icon(Icons.event_outlined),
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
                            if (charla != null) _tarjetaQr(charla),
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

  Widget _tarjetaQr(Charla charla) {
    final activo = charla.qrActivo && charla.qrToken != null;
    final colorEstado = activo ? AppColors.success : AppColors.textSecondary;

    return AppCard(
      padding: const EdgeInsets.all(20),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: colorEstado.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  activo
                      ? Icons.check_circle_rounded
                      : Icons.pause_circle_outline,
                  size: 16,
                  color: colorEstado,
                ),
                const SizedBox(width: 6),
                Text(
                  activo ? 'QR activo' : 'QR inactivo',
                  style: TextStyle(
                    color: colorEstado,
                    fontWeight: FontWeight.w700,
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Text(
            charla.titulo,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 8,
            runSpacing: 8,
            children: [
              InfoPill(icon: Icons.person_outline, texto: charla.ponente),
              InfoPill(
                icon: Icons.event_outlined,
                texto: '${charla.fechaCorta} • ${charla.hora}',
              ),
              InfoPill(icon: Icons.schedule, texto: formatoHoras(charla.horas)),
              if (charla.lugar != null && charla.lugar!.isNotEmpty)
                InfoPill(icon: Icons.place_outlined, texto: charla.lugar!),
            ],
          ),
          const SizedBox(height: 20),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: AppColors.border),
            ),
            child: activo
                ? LayoutBuilder(
                    builder: (context, constraints) {
                      final side = math.min(240.0, constraints.maxWidth);
                      return QrImageView(
                        data: AsistenciaRepository.contenidoQr(charla),
                        size: side,
                        backgroundColor: Colors.white,
                      );
                    },
                  )
                : SizedBox(
                    width: 240,
                    height: 240,
                    child: Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.qr_code_2_rounded,
                            size: 72,
                            color: AppColors.border,
                          ),
                          const SizedBox(height: 8),
                          Text(
                            charla.qrActivo
                                ? 'Sin token disponible'
                                : 'Activa el QR para mostrarlo',
                            style: AppTextStyles.secondary,
                          ),
                        ],
                      ),
                    ),
                  ),
          ),
          const SizedBox(height: 20),
          SizedBox(
            width: double.infinity,
            child: activo
                ? OutlinedButton.icon(
                    onPressed: _trabajando
                        ? null
                        : () => _toggle(charla.id, !charla.qrActivo),
                    icon: const Icon(Icons.pause_circle_outline),
                    label: const Text('Desactivar QR'),
                  )
                : FilledButton.icon(
                    onPressed: _trabajando
                        ? null
                        : () => _toggle(charla.id, !charla.qrActivo),
                    icon: _trabajando
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Icon(Icons.qr_code_2_rounded),
                    label: const Text('Activar QR'),
                  ),
          ),
        ],
      ),
    );
  }
}
