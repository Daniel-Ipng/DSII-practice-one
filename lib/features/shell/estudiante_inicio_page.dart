import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_colors.dart';
import '../../core/widgets/app_components.dart';
import '../../shared/widgets/charla_widgets.dart';
import '../asistencia/presentation/asistencia_providers.dart';
import '../auth/domain/perfil.dart';
import '../auth/presentation/auth_providers.dart';
import '../charlas/presentation/charlas_providers.dart';

class EstudianteInicioPage extends ConsumerWidget {
  const EstudianteInicioPage({super.key, required this.onIrA});
  final void Function(int) onIrA;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final perfil = ref.watch(authControllerProvider).value;
    final asistencias = ref.watch(misAsistenciasProvider).value ?? [];
    final charlas = ref.watch(charlasProvider).value ?? [];
    final validadas = asistencias.where((a) => a.estado == 'validada').toList();
    final pendientes = asistencias.where((a) => a.estado == 'pendiente').length;
    final horas = validadas.fold<double>(
      0,
      (total, a) => total + (a.charla?.horas ?? 0),
    );
    final recientes = [...asistencias]
      ..sort((a, b) => b.registradaEn.compareTo(a.registradaEn));
    final ahora = DateTime.now();
    final hoy = DateTime(ahora.year, ahora.month, ahora.day);
    final proximas = charlas
        .where((c) => !c.fecha.isBefore(hoy))
        .take(3)
        .toList();
    final horasLabel = '${horas % 1 == 0 ? horas.toInt() : horas} h';

    return Scaffold(
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(misAsistenciasProvider);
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
                              'Hola, ${perfil?.nombres ?? 'estudiante'}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 24,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 4),
                            const Text(
                              'Bienvenido a AsisteUNSAAC',
                              style: TextStyle(
                                color: Colors.white70,
                                fontSize: 13,
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        tooltip: 'Mi perfil',
                        color: Colors.white,
                        icon: const Icon(Icons.account_circle_outlined),
                        onPressed: () => _mostrarPerfil(context, ref, perfil),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: .12),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: .18),
                      ),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.schedule_outlined,
                          color: Colors.white,
                          size: 24,
                        ),
                        const SizedBox(width: 12),
                        const Expanded(
                          child: Text(
                            'Horas acumuladas',
                            style: TextStyle(
                              color: Colors.white70,
                              fontSize: 13,
                            ),
                          ),
                        ),
                        Text(
                          horasLabel,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 27,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            _content(
              Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  LayoutBuilder(
                    builder: (context, c) {
                      final gap = 12.0;
                      final width = (c.maxWidth - gap) / 2;
                      return Wrap(
                        spacing: gap,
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
                              valor: pendientes == 0 ? 'Al día' : '$pendientes',
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                  const SizedBox(height: 14),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: AppButton(
                      text: 'Escanear código QR',
                      icon: Icons.qr_code_scanner,
                      onPressed: () => onIrA(2),
                    ),
                  ),
                  const SizedBox(height: 24),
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
                  for (final charla in proximas)
                    CharlaTile(charla: charla, onTap: () => onIrA(1)),
                  const SizedBox(height: 12),
                  const SectionHeader(title: 'Últimas asistencias'),
                  const SizedBox(height: 10),
                  if (recientes.isEmpty)
                    const AppCard(child: Text('Aún no registras asistencias.')),
                  for (final asistencia in recientes.take(3))
                    if (asistencia.charla != null)
                      CharlaTile(
                        charla: asistencia.charla!,
                        trailing: EstadoBadge(asistencia.estado),
                      ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

Widget _content(Widget child) => Center(
  child: ConstrainedBox(
    constraints: const BoxConstraints(maxWidth: 640),
    child: Padding(
      padding: const EdgeInsets.fromLTRB(16, 18, 16, 0),
      child: child,
    ),
  ),
);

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
            'Código universitario: ${perfil?.codigo ?? '-'}',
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
  );
}

Future<void> _vincularGoogle(BuildContext context, WidgetRef ref) async {
  try {
    await ref.read(authControllerProvider.notifier).vincularGoogle();
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Completa la vinculación con tu cuenta institucional.'),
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
