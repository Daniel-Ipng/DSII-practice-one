import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_colors.dart';
import '../../core/widgets/app_components.dart';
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
    final actividad = ref.watch(actividadRecienteProvider);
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
                      'Rol: ${perfil?.rol ?? 'administrador'}',
                      style: const TextStyle(color: AppColors.textSecondary),
                    ),
                  ],
                ),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(dialogContext),
                    child: const Text('Cerrar'),
                  ),
                ],
              ),
            ),
          ),
          IconButton(
            tooltip: 'Cerrar sesión',
            icon: const Icon(Icons.logout),
            onPressed: () => ref.read(authControllerProvider.notifier).logout(),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(adminStatsProvider);
          ref.invalidate(actividadRecienteProvider);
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
                      style: AppTextStyles.pageTitle.copyWith(fontSize: 27),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${n.day.toString().padLeft(2, '0')}/${n.month.toString().padLeft(2, '0')}/${n.year} · Resumen de actividad',
                      style: AppTextStyles.secondary,
                    ),
                    const SizedBox(height: 16),
                    LayoutBuilder(
                      builder: (context, constraints) {
                        final columns = constraints.maxWidth < 340
                            ? 1
                            : constraints.maxWidth < 980
                            ? 2
                            : 3;
                        return GridView.count(
                          crossAxisCount: columns,
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          mainAxisSpacing: 10,
                          crossAxisSpacing: 10,
                          childAspectRatio: columns == 1
                              ? 3.0
                              : columns == 2
                              ? 1.65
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
                    const SizedBox(height: 12),
                    SectionHeader(
                      title: 'Actividad reciente',
                      trailing: TextButton(
                        onPressed: () => onIrA(3),
                        child: const Text('Ver asistentes'),
                      ),
                    ),
                    const SizedBox(height: 8),
                    actividad.when(
                      loading: () => const Padding(
                        padding: EdgeInsets.all(16),
                        child: Center(child: CircularProgressIndicator()),
                      ),
                      error: (error, _) => TextButton.icon(
                        onPressed: () =>
                            ref.invalidate(actividadRecienteProvider),
                        icon: const Icon(Icons.refresh),
                        label: const Text('No se pudo cargar la actividad'),
                      ),
                      data: (registros) => registros.isEmpty
                          ? const AppCard(
                              child: Text('Aún no hay asistencias registradas'),
                            )
                          : Column(
                              children: [
                                for (final registro in registros)
                                  Card(
                                    margin: const EdgeInsets.only(bottom: 8),
                                    child: ListTile(
                                      leading: Icon(
                                        registro.metodo == 'qr'
                                            ? Icons.qr_code_2
                                            : Icons.attach_file,
                                        color: AppColors.secondary,
                                      ),
                                      title: Text(
                                        registro.charla?.titulo ??
                                            'Asistencia registrada',
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                        style: AppTextStyles.body.copyWith(
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                      subtitle: Text(
                                        '${registro.metodo == 'qr' ? 'Código QR' : 'Comprobante'} • '
                                        '${_fechaHora(registro.registradaEn)}',
                                      ),
                                      trailing: EstadoBadge(registro.estado),
                                    ),
                                  ),
                              ],
                            ),
                    ),
                    const SizedBox(height: 16),
                    const SectionHeader(title: 'Accesos rápidos'),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        OutlinedButton.icon(
                          onPressed: () => onIrA(1),
                          icon: const Icon(Icons.event_outlined),
                          label: const Text('Charlas'),
                        ),
                        OutlinedButton.icon(
                          onPressed: () => onIrA(2),
                          icon: const Icon(Icons.qr_code_2_outlined),
                          label: const Text('Generar QR'),
                        ),
                        OutlinedButton.icon(
                          onPressed: () => onIrA(3),
                          icon: const Icon(Icons.groups_outlined),
                          label: const Text('Asistentes'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _fechaHora(DateTime fecha) {
    final dia = fecha.day.toString().padLeft(2, '0');
    final mes = fecha.month.toString().padLeft(2, '0');
    final hora = fecha.hour.toString().padLeft(2, '0');
    final minuto = fecha.minute.toString().padLeft(2, '0');
    return '$dia/$mes/${fecha.year} $hora:$minuto';
  }
}
