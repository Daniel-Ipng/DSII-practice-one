import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_colors.dart';
import '../../../shared/widgets/charla_widgets.dart';
import 'asistencia_providers.dart';

class HistorialPage extends ConsumerWidget {
  const HistorialPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final asist = ref.watch(misAsistenciasProvider);

    return Scaffold(
      backgroundColor: AppColors.fondo,
      appBar: AppBar(
        backgroundColor: AppColors.fondo,
        title: const Text(
          'Mi Historial',
          style: TextStyle(
            fontWeight: FontWeight.w800,
            color: AppColors.azulOscuro,
          ),
        ),
      ),
      body: asist.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(
          child: TextButton(
            onPressed: () => ref.invalidate(misAsistenciasProvider),
            child: const Text('Error al cargar. Reintentar'),
          ),
        ),
        data: (lista) {
          final horas = lista
              .where((a) => a.estado == 'validada')
              .fold<double>(0, (s, a) => s + (a.charla?.horas ?? 0));
          return RefreshIndicator(
            onRefresh: () async => ref.invalidate(misAsistenciasProvider),
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppColors.azulMarca.withValues(alpha: 0.10),
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.emoji_events,
                        color: AppColors.azulMarca,
                        size: 36,
                      ),
                      const SizedBox(width: 12),
                      const Text(
                        'Total de horas',
                        style: TextStyle(color: AppColors.gris),
                      ),
                      const Spacer(),
                      Text(
                        '${horas % 1 == 0 ? horas.toInt() : horas} h',
                        style: const TextStyle(
                          fontSize: 28,
                          fontWeight: FontWeight.w800,
                          color: AppColors.azulOscuro,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                if (lista.isEmpty)
                  const Padding(
                    padding: EdgeInsets.all(32),
                    child: Center(child: Text('Aún no registras asistencias')),
                  ),
                for (final a in lista)
                  Card(
                    elevation: 0,
                    color: Colors.white,
                    margin: const EdgeInsets.only(bottom: 10),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: ListTile(
                      leading: AreaAvatar(area: a.charla?.area ?? ''),
                      title: Text(
                        a.charla?.titulo ?? 'Charla',
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      subtitle: Text(
                        '${a.charla?.fechaCorta ?? ''} • ${a.metodo == 'qr' ? 'QR' : 'Comprobante'}',
                      ),
                      trailing: EstadoBadge(a.estado),
                    ),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }
}
