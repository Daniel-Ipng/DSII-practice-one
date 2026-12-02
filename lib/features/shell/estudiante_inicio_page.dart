import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_colors.dart';
import '../../core/widgets/app_components.dart';
import '../../shared/widgets/charla_widgets.dart';
import '../asistencia/presentation/asistencia_providers.dart';
import '../auth/presentation/auth_providers.dart';
import '../charlas/presentation/charlas_providers.dart';

class EstudianteInicioPage extends ConsumerWidget {
  final void Function(int) onIrA;
  const EstudianteInicioPage({super.key, required this.onIrA});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final perfil = ref.watch(authControllerProvider).value;
    final asist = ref.watch(misAsistenciasProvider).value ?? [];
    final charlas = ref.watch(charlasProvider).value ?? [];

    final validadas = asist.where((a) => a.estado == 'validada').toList();
    final horas = validadas.fold<double>(
      0,
      (s, a) => s + (a.charla?.horas ?? 0),
    );
    final pendientes = asist.where((a) => a.estado == 'pendiente').length;
    final ultimasAsistencias = [...asist]
      ..sort((a, b) => b.registradaEn.compareTo(a.registradaEn));

    final n = DateTime.now();
    final hoy = DateTime(n.year, n.month, n.day);
    final proximas = charlas
        .where((c) => !c.fecha.isBefore(hoy))
        .take(3)
        .toList();

    return Scaffold(
      backgroundColor: AppColors.fondo,
      appBar: AppBar(
        backgroundColor: AppColors.fondo,
        title: const Text(
          'AsisteUNSAAC',
          style: TextStyle(
            fontWeight: FontWeight.w800,
            color: AppColors.azulOscuro,
          ),
        ),
        actions: [
          IconButton(
            tooltip: 'Mi perfil',
            icon: const Icon(Icons.account_circle_outlined),
            onPressed: () => showDialog<void>(
              context: context,
              builder: (dialogContext) => AlertDialog(
                title: const Text('Mi perfil'),
                content: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${perfil?.nombres ?? ''} ${perfil?.apellidos ?? ''}'
                          .trim(),
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Código universitario: ${perfil?.codigo ?? '-'}',
                      style: const TextStyle(color: AppColors.textSecondary),
                    ),
                  ],
                ),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(dialogContext),
                    child: const Text('Cerrar'),
                  ),
                  TextButton.icon(
                    onPressed: () {
                      Navigator.pop(dialogContext);
                      ref.read(authControllerProvider.notifier).logout();
                    },
                    icon: const Icon(Icons.logout),
                    label: const Text('Cerrar sesión'),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
      body: SafeArea(
        top: false,
        child: RefreshIndicator(
          onRefresh: () async {
            ref.invalidate(misAsistenciasProvider);
            await ref.read(charlasProvider.notifier).recargar();
          },
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 20, 16, 24),
            children: [
              Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 920),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Hola, ${perfil?.nombres ?? 'estudiante'}',
                        style: AppTextStyles.pageTitle,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Este es tu resumen de participación.',
                        style: AppTextStyles.secondary,
                      ),
                      const SizedBox(height: 16),
                      AppCard(
                        child: Row(
                          children: [
                            const Icon(
                              Icons.schedule_outlined,
                              color: AppColors.primary,
                              size: 28,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                'Horas acumuladas',
                                style: Theme.of(context).textTheme.bodyLarge,
                              ),
                            ),
                            Text(
                              '${horas % 1 == 0 ? horas.toInt() : horas} h',
                              style: Theme.of(context).textTheme.headlineSmall
                                  ?.copyWith(
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.primary,
                                  ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                      LayoutBuilder(
                        builder: (context, constraints) {
                          final columns = constraints.maxWidth < 340 ? 1 : 2;
                          final width = columns == 1
                              ? constraints.maxWidth
                              : (constraints.maxWidth - 12) / 2;
                          return Wrap(
                            spacing: 12,
                            runSpacing: 12,
                            children: [
                              SizedBox(
                                width: width,
                                child: StatCard(
                                  icono: Icons.event_available_outlined,
                                  color: AppColors.secondary,
                                  etiqueta: 'Charlas asistidas',
                                  valor: '${validadas.length}',
                                ),
                              ),
                              SizedBox(
                                width: width,
                                child: StatCard(
                                  icono: pendientes == 0
                                      ? Icons.check_circle_outline
                                      : Icons.schedule_outlined,
                                  color: pendientes == 0
                                      ? AppColors.success
                                      : AppColors.warning,
                                  etiqueta: pendientes == 0
                                      ? 'Estado'
                                      : 'Por validar',
                                  valor: pendientes == 0
                                      ? 'Al día'
                                      : '$pendientes',
                                ),
                              ),
                            ],
                          );
                        },
                      ),
                      const SizedBox(height: 24),
                      SectionHeader(
                        title: 'Próximas charlas',
                        trailing: TextButton(
                          onPressed: () => onIrA(1),
                          child: const Text('Ver todas'),
                        ),
                      ),
                      const SizedBox(height: 12),
                      if (proximas.isEmpty)
                        const AppCard(
                          child: Text('No hay charlas programadas.'),
                        ),
                      for (final c in proximas)
                        CharlaTile(charla: c, onTap: () => onIrA(1)),
                      const SizedBox(height: 12),
                      const SectionHeader(title: 'Últimas asistencias'),
                      const SizedBox(height: 8),
                      if (ultimasAsistencias.isEmpty)
                        const AppCard(
                          child: Text('Aún no registras asistencias.'),
                        ),
                      for (final asistencia in ultimasAsistencias.take(3))
                        if (asistencia.charla != null)
                          CharlaTile(
                            charla: asistencia.charla!,
                            trailing: EstadoBadge(asistencia.estado),
                          ),
                      const SizedBox(height: 8),
                      Align(
                        alignment: Alignment.centerLeft,
                        child: AppButton(
                          text: 'Escanear código QR',
                          icon: Icons.qr_code_scanner,
                          onPressed: () => onIrA(2),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
