import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_colors.dart';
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
            icon: const Icon(Icons.logout),
            onPressed: () => ref.read(authControllerProvider.notifier).logout(),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(misAsistenciasProvider);
          await ref.read(charlasProvider.notifier).recargar();
        },
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text(
              'Hola, ${perfil?.nombres ?? ''} 👋',
              style: const TextStyle(
                fontSize: 26,
                fontWeight: FontWeight.w800,
                color: AppColors.azulOscuro,
              ),
            ),
            const Text(
              'Bienvenido a AsisteUNSAAC',
              style: TextStyle(color: AppColors.gris),
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [AppColors.azulOscuro, AppColors.azul],
                ),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Row(
                children: [
                  const Icon(Icons.schedule, color: Colors.white, size: 44),
                  const SizedBox(width: 16),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Horas acumuladas',
                        style: TextStyle(color: Colors.white70),
                      ),
                      Text(
                        '${horas % 1 == 0 ? horas.toInt() : horas} h',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 34,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: StatCard(
                    icono: Icons.event_available,
                    color: AppColors.azulMarca,
                    etiqueta: 'Charlas asistidas',
                    valor: '${validadas.length}',
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: StatCard(
                    icono: pendientes == 0
                        ? Icons.check_circle
                        : Icons.hourglass_bottom,
                    color: pendientes == 0
                        ? AppColors.verde
                        : AppColors.naranja,
                    etiqueta: pendientes == 0 ? 'Estado' : 'Por validar',
                    valor: pendientes == 0 ? 'Al día' : '$pendientes',
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                const Text(
                  'Próximas charlas',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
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
            const SizedBox(height: 8),
            SizedBox(
              height: 54,
              child: FilledButton.icon(
                onPressed: () => onIrA(2),
                icon: const Icon(Icons.qr_code_scanner),
                label: const Text(
                  'Escanear QR',
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
