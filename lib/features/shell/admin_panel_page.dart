import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_colors.dart';
import '../../core/widgets/app_components.dart';
import '../../core/widgets/page_widgets.dart';
import '../../shared/widgets/charla_widgets.dart';
import '../asistencia/domain/asistencia.dart';
import '../asistencia/presentation/asistencia_providers.dart';
import '../auth/domain/perfil.dart';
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
    final nombre = perfil?.nombres ?? 'administrador';

    return Scaffold(
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(adminStatsProvider);
          ref.invalidate(actividadRecienteProvider);
          await ref.read(charlasProvider.notifier).recargar();
        },
        child: ListView(
          padding: const EdgeInsets.only(bottom: 28),
          children: [
            GradientHeader(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Hola, $nombre',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 24,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Panel de administración · ${_fechaCorta(n)}',
                              style: const TextStyle(
                                color: Colors.white70,
                                fontSize: 13,
                              ),
                            ),
                          ],
                        ),
                      ),
                      CircleIconButton(
                        icon: Icons.account_circle_outlined,
                        tooltip: 'Mi perfil',
                        color: Colors.white,
                        background: Colors.white.withValues(alpha: 0.16),
                        onPressed: () => _mostrarPerfil(context, ref, perfil),
                      ),
                      const SizedBox(width: 8),
                      CircleIconButton(
                        icon: Icons.logout_rounded,
                        tooltip: 'Cerrar sesión',
                        color: Colors.white,
                        background: Colors.white.withValues(alpha: 0.16),
                        onPressed: () =>
                            ref.read(authControllerProvider.notifier).logout(),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  Row(
                    children: [
                      Expanded(
                        child: _Metrica(
                          icon: Icons.event_outlined,
                          etiqueta: 'Charlas',
                          valor: '${stats?.totalCharlas ?? '-'}',
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _Metrica(
                          icon: Icons.groups_outlined,
                          etiqueta: 'Estudiantes',
                          valor: '${stats?.totalEstudiantes ?? '-'}',
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            _seccion(
              Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: StatCard(
                          icono: Icons.fact_check_outlined,
                          color: AppColors.secondary,
                          etiqueta: 'Asistencias registradas',
                          valor: '${stats?.totalAsistencias ?? '-'}',
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: StatCard(
                          icono: Icons.pending_actions_outlined,
                          color: AppColors.warning,
                          etiqueta: 'Pendientes de revisión',
                          valor: '${stats?.pendientes ?? '-'}',
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 22),
                  const SectionHeader(title: 'Accesos rápidos'),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: _Acceso(
                          icon: Icons.event_outlined,
                          label: 'Charlas',
                          onTap: () => onIrA(1),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _Acceso(
                          icon: Icons.qr_code_2_rounded,
                          label: 'Generar QR',
                          onTap: () => onIrA(2),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _Acceso(
                          icon: Icons.groups_outlined,
                          label: 'Asistentes',
                          onTap: () => onIrA(3),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 22),
                  SectionHeader(
                    title: 'Próximas charlas',
                    trailing: TextButton(
                      onPressed: () => onIrA(1),
                      child: const Text('Ver todas'),
                    ),
                  ),
                  const SizedBox(height: 10),
                  if (proximas.isEmpty)
                    const AppCard(child: Text('No hay charlas programadas.')),
                  for (final c in proximas)
                    CharlaTile(charla: c, onTap: () => onIrA(1)),
                  const SizedBox(height: 22),
                  SectionHeader(
                    title: 'Actividad reciente',
                    trailing: TextButton(
                      onPressed: () => onIrA(3),
                      child: const Text('Ver asistentes'),
                    ),
                  ),
                  const SizedBox(height: 10),
                  actividad.when<Widget>(
                    loading: () => const Padding(
                      padding: EdgeInsets.all(16),
                      child: Center(child: CircularProgressIndicator()),
                    ),
                    error: (_, _) => Center(
                      child: TextButton.icon(
                        onPressed: () =>
                            ref.invalidate(actividadRecienteProvider),
                        icon: const Icon(Icons.refresh),
                        label: const Text('No se pudo cargar. Reintentar'),
                      ),
                    ),
                    data: (registros) => registros.isEmpty
                        ? const AppCard(
                            child: Text('Aún no hay asistencias registradas.'),
                          )
                        : Column(
                            children: [
                              for (final r in registros)
                                _RegistroTile(asistencia: r),
                            ],
                          ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _mostrarPerfil(BuildContext context, WidgetRef ref, Perfil? perfil) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Mi perfil'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '${perfil?.nombres ?? ''} ${perfil?.apellidos ?? ''}'.trim(),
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
          if (!ref.read(authControllerProvider.notifier).tieneGoogleVinculado)
            TextButton.icon(
              onPressed: () {
                Navigator.pop(dialogContext);
                _vincularGoogle(context, ref);
              },
              icon: const Icon(Icons.link_rounded),
              label: const Text('Vincular Google institucional'),
            ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cerrar'),
          ),
        ],
      ),
    );
  }

  Future<void> _vincularGoogle(BuildContext context, WidgetRef ref) async {
    try {
      await ref.read(authControllerProvider.notifier).vincularGoogle();
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Completa la vinculación con tu cuenta institucional.',
            ),
          ),
        );
      }
    } catch (error) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('No se pudo vincular Google: $error')),
        );
      }
    }
  }
}

Widget _seccion(Widget child) {
  return Center(
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 720),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 18, 16, 0),
        child: child,
      ),
    ),
  );
}

String _fechaCorta(DateTime n) =>
    '${n.day.toString().padLeft(2, '0')}/${n.month.toString().padLeft(2, '0')}/${n.year}';

class _Metrica extends StatelessWidget {
  const _Metrica({
    required this.icon,
    required this.etiqueta,
    required this.valor,
  });

  final IconData icon;
  final String etiqueta;
  final String valor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.white.withValues(alpha: 0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: Colors.white, size: 22),
          const SizedBox(height: 10),
          Text(
            etiqueta,
            style: const TextStyle(color: Colors.white70, fontSize: 13),
          ),
          const SizedBox(height: 2),
          Text(
            valor,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 26,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}

class _Acceso extends StatelessWidget {
  const _Acceso({required this.icon, required this.label, required this.onTap});

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        boxShadow: kSombraSuave,
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 6),
            child: Column(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppColors.softBlue,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(icon, color: AppColors.primary, size: 22),
                ),
                const SizedBox(height: 8),
                Text(
                  label,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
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

class _RegistroTile extends StatelessWidget {
  const _RegistroTile({required this.asistencia});

  final Asistencia asistencia;

  @override
  Widget build(BuildContext context) {
    final r = asistencia;
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        boxShadow: kSombraSuave,
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: AppColors.softBlue,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              r.metodo == 'qr'
                  ? Icons.qr_code_2_rounded
                  : Icons.attach_file_rounded,
              color: AppColors.secondary,
              size: 20,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  r.charla?.titulo ?? 'Asistencia registrada',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  '${r.nombre ?? 'Estudiante'} · ${fechaHora(r.registradaEn)}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.secondary,
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          EstadoBadge(r.estado),
        ],
      ),
    );
  }
}
