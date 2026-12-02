import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/widgets/app_components.dart';
import '../../../core/theme/app_colors.dart';
import '../../../shared/widgets/charla_widgets.dart';
import 'comprobante_page.dart';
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
        actions: [
          IconButton(
            tooltip: 'Cargar comprobante',
            icon: const Icon(Icons.attach_file),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => const ComprobantePage()),
            ),
          ),
        ],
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
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1000),
                child: ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    AppCard(
                      child: Wrap(
                        alignment: WrapAlignment.spaceBetween,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: 12,
                        runSpacing: 6,
                        children: [
                          const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.schedule, color: AppColors.azulMarca),
                              SizedBox(width: 8),
                              Text('Horas acumuladas'),
                            ],
                          ),
                          Text(
                            '${horas % 1 == 0 ? horas.toInt() : horas} h',
                            style: Theme.of(context).textTheme.headlineSmall
                                ?.copyWith(
                                  fontWeight: FontWeight.w700,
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
                        child: Center(
                          child: Text('Aún no registras asistencias'),
                        ),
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
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                          subtitle: Text(
                            '${a.charla?.fechaCorta ?? ''} • ${a.charla?.hora ?? ''}\n'
                            'Registrada: ${_fechaHora(a.registradaEn)} • ${a.metodo == 'qr' ? 'QR' : 'Comprobante'}\n'
                            '${_horasReconocidas(a.estado, a.charla?.horas)}',
                            maxLines: 3,
                            overflow: TextOverflow.ellipsis,
                          ),
                          isThreeLine: true,
                          trailing: EstadoBadge(a.estado),
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 4,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          );
        },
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

  String _horasReconocidas(String estado, double? horas) {
    if (estado == 'validada') {
      final total = horas ?? 0;
      final valor = total % 1 == 0 ? total.toInt() : total;
      return 'Horas reconocidas: $valor h';
    }
    return estado == 'rechazada'
        ? 'Horas no reconocidas'
        : 'Horas pendientes de validación';
  }
}
