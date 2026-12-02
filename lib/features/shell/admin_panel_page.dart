import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_colors.dart';
import '../../shared/widgets/charla_widgets.dart';
import '../asistencia/presentation/asistencia_providers.dart';
import '../auth/presentation/auth_providers.dart';
import '../charlas/presentation/charlas_providers.dart';

class AdminPanelPage extends ConsumerWidget {
  final void Function(int) onIrA;
  const AdminPanelPage({super.key, required this.onIrA});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final stats = ref.watch(adminStatsProvider).value;
    final perfil = ref.watch(authControllerProvider).value;
    final charlas = ref.watch(charlasProvider).value ?? [];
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
          'Panel Principal',
          style: TextStyle(
            fontWeight: FontWeight.w800,
            color: AppColors.azulOscuro,
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () => ref.read(authControllerProvider.notifier).logout(),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(adminStatsProvider);
          await ref.read(charlasProvider.notifier).recargar();
        },
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1000),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Hola, ${perfil?.nombres ?? 'administrador'}',
                      style: Theme.of(context).textTheme.headlineSmall
                          ?.copyWith(
                            color: AppColors.textPrimary,
                            fontWeight: FontWeight.w700,
                          ),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'Resumen de actividad de AsisteUNSAAC.',
                      style: TextStyle(color: AppColors.textSecondary),
                    ),
                    const SizedBox(height: 16),
                    LayoutBuilder(
                      builder: (context, constraints) {
                        final columns = constraints.maxWidth < 390
                            ? 1
                            : constraints.maxWidth < 760
                            ? 2
                            : 3;
                        return GridView.count(
                          crossAxisCount: columns,
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          mainAxisSpacing: 10,
                          crossAxisSpacing: 10,
                          childAspectRatio: columns == 1
                              ? 3.4
                              : columns == 2
                              ? 1.9
                              : 2.4,
                          children: [
                            StatCard(
                              icono: Icons.event,
                              color: AppColors.azulMarca,
                              etiqueta: 'Total Charlas',
                              valor: '${stats?.totalCharlas ?? '-'}',
                            ),
                            StatCard(
                              icono: Icons.groups,
                              color: AppColors.verde,
                              etiqueta: 'Total Estudiantes',
                              valor: '${stats?.totalEstudiantes ?? '-'}',
                            ),
                            StatCard(
                              icono: Icons.fact_check,
                              color: AppColors.secondary,
                              etiqueta: 'Asistencias Registradas',
                              valor: '${stats?.totalAsistencias ?? '-'}',
                            ),
                            StatCard(
                              icono: Icons.pending_actions_outlined,
                              color: AppColors.warning,
                              etiqueta: 'Pendientes de revisión',
                              valor: '${stats?.pendientes ?? '-'}',
                            ),
                            StatCard(
                              icono: Icons.upcoming,
                              color: AppColors.naranja,
                              etiqueta: 'Próximas Charlas',
                              valor: '${stats?.proximas ?? '-'}',
                            ),
                          ],
                        );
                      },
                    ),
                    const SizedBox(height: 20),
                    Row(
                      children: [
                        const Text(
                          'Próximas charlas',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const Spacer(),
                        TextButton(
                          onPressed: () => onIrA(1),
                          child: const Text('Ver todas'),
                        ),
                      ],
                    ),
                    if (proximas.isEmpty)
                      const Padding(
                        padding: EdgeInsets.all(16),
                        child: Text('No hay charlas programadas'),
                      ),
                    for (final c in proximas)
                      CharlaTile(charla: c, onTap: () => onIrA(1)),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
