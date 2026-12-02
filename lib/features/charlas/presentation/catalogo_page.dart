import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/app_components.dart';
import '../../../core/widgets/page_widgets.dart';
import '../../asistencia/presentation/escanear_qr_page.dart';
import '../../auth/presentation/auth_providers.dart';
import '../domain/charla.dart';
import 'charlas_providers.dart';

class CatalogoPage extends ConsumerWidget {
  const CatalogoPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final charlas = ref.watch(charlasFiltradasProvider);
    final filtros = ref.watch(filtrosProvider);
    final todas = ref.watch(charlasProvider).value ?? [];
    final ctrl = ref.read(filtrosProvider.notifier);

    final areas = todas.map((c) => c.area).toSet().toList()..sort();
    final ponentes = todas.map((c) => c.ponente).toSet().toList()..sort();

    return Scaffold(
      body: SafeArea(
        top: false,
        child: Column(
          children: [
            PageHeader(
              title: 'Charlas',
              subtitle: 'Explora y regístrate a las charlas',
              actions: [
                CircleIconButton(
                  icon: Icons.logout_rounded,
                  tooltip: 'Cerrar sesión',
                  onPressed: () =>
                      ref.read(authControllerProvider.notifier).logout(),
                ),
              ],
            ),
            Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 900),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
                  child: SearchField(
                    hint: 'Buscar por título, área o ponente',
                    onChanged: ctrl.setBusqueda,
                  ),
                ),
              ),
            ),
            SizedBox(
              height: 40,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                children: [
                  PillChip(
                    label: 'Todas',
                    selected: filtros.area == null,
                    onTap: () => ctrl.setArea(null),
                  ),
                  for (final a in areas)
                    Padding(
                      padding: const EdgeInsets.only(left: 8),
                      child: PillChip(
                        label: a,
                        selected: filtros.area == a,
                        onTap: () => ctrl.setArea(a),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            SizedBox(
              height: 40,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                children: [
                  PillChip(
                    label: filtros.fecha == null
                        ? 'Fecha'
                        : '${filtros.fecha!.day}/${filtros.fecha!.month}/${filtros.fecha!.year}',
                    icon: Icons.event_outlined,
                    selected: filtros.fecha != null,
                    onTap: () async {
                      final d = await showDatePicker(
                        context: context,
                        initialDate: filtros.fecha ?? DateTime.now(),
                        firstDate: DateTime(2020),
                        lastDate: DateTime(2100),
                      );
                      if (d != null) ctrl.setFecha(d);
                    },
                    onClear: filtros.fecha == null
                        ? null
                        : () => ctrl.setFecha(null),
                  ),
                  const SizedBox(width: 8),
                  PillChip(
                    label: filtros.ponente ?? 'Ponente',
                    icon: Icons.person_outline,
                    selected: filtros.ponente != null,
                    onTap: () async {
                      final p = await showDialog<String>(
                        context: context,
                        builder: (dialogContext) => SimpleDialog(
                          title: const Text('Filtrar por ponente'),
                          children: [
                            for (final p in ponentes)
                              SimpleDialogOption(
                                onPressed: () =>
                                    Navigator.pop(dialogContext, p),
                                child: Text(p),
                              ),
                          ],
                        ),
                      );
                      if (p != null) ctrl.setPonente(p);
                    },
                    onClear: filtros.ponente == null
                        ? null
                        : () => ctrl.setPonente(null),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 6),
            Expanded(
              child: charlas.when(
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (e, _) => Center(
                  child: TextButton(
                    onPressed: () =>
                        ref.read(charlasProvider.notifier).recargar(),
                    child: const Text('No se pudieron cargar. Reintentar'),
                  ),
                ),
                data: (lista) => RefreshIndicator(
                  onRefresh: () =>
                      ref.read(charlasProvider.notifier).recargar(),
                  child: lista.isEmpty
                      ? ListView(
                          children: const [
                            SizedBox(height: 60),
                            EmptyState(
                              icon: Icons.event_busy_outlined,
                              titulo: 'No hay charlas para mostrar',
                              mensaje: 'Prueba quitando algún filtro.',
                            ),
                          ],
                        )
                      : Center(
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 900),
                            child: ListView.builder(
                              padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
                              itemCount: lista.length,
                              itemBuilder: (_, i) => _CharlaCard(
                                charla: lista[i],
                                onTap: () => _mostrarDetalle(context, lista[i]),
                              ),
                            ),
                          ),
                        ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _mostrarDetalle(BuildContext context, Charla charla) {
    Navigator.push(
      context,
      MaterialPageRoute<void>(
        builder: (_) => _CharlaDetalle(
          charla: charla,
          onScan: () {
            Navigator.pop(context);
            Navigator.push(
              context,
              MaterialPageRoute<void>(builder: (_) => const EscanearQrPage()),
            );
          },
        ),
      ),
    );
  }
}

class _CharlaCard extends StatelessWidget {
  const _CharlaCard({required this.charla, required this.onTap});

  final Charla charla;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = charla;
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        boxShadow: kSombraSuave,
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(18),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.softBlue,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        c.area,
                        style: const TextStyle(
                          color: AppColors.secondary,
                          fontWeight: FontWeight.w700,
                          fontSize: 12,
                        ),
                      ),
                    ),
                    const Spacer(),
                    const Icon(
                      Icons.schedule,
                      size: 15,
                      color: AppColors.textSecondary,
                    ),
                    const SizedBox(width: 4),
                    Text(formatoHoras(c.horas), style: AppTextStyles.secondary),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  c.titulo,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 10),
                _linea(Icons.person_outline, c.ponente),
                const SizedBox(height: 4),
                _linea(Icons.event_outlined, '${c.fechaCorta} • ${c.hora}'),
                if (c.lugar != null && c.lugar!.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  _linea(Icons.place_outlined, c.lugar!),
                ],
                const SizedBox(height: 10),
                Row(
                  children: const [
                    Spacer(),
                    Text(
                      'Ver detalles',
                      style: TextStyle(
                        color: AppColors.secondary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    SizedBox(width: 2),
                    Icon(
                      Icons.chevron_right_rounded,
                      color: AppColors.secondary,
                      size: 20,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _linea(IconData icono, String texto) {
    return Row(
      children: [
        Icon(icono, size: 16, color: AppColors.textSecondary),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            texto,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 13, color: AppColors.textPrimary),
          ),
        ),
      ],
    );
  }
}

class _CharlaDetalle extends StatelessWidget {
  const _CharlaDetalle({required this.charla, required this.onScan});

  final Charla charla;
  final VoidCallback onScan;

  @override
  Widget build(BuildContext context) {
    final hoy = DateTime.now();
    final pasada = charla.fecha.isBefore(
      DateTime(hoy.year, hoy.month, hoy.day),
    );
    final tieneLugar = charla.lugar != null && charla.lugar!.isNotEmpty;

    return Scaffold(
      body: ListView(
        padding: const EdgeInsets.only(bottom: 28),
        children: [
          GradientHeader(
            padding: const EdgeInsets.fromLTRB(8, 4, 20, 36),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                IconButton(
                  tooltip: 'Volver',
                  color: Colors.white,
                  icon: const Icon(Icons.arrow_back_rounded),
                  onPressed: () => Navigator.pop(context),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.16),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          charla.area,
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w700,
                            fontSize: 12,
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        charla.titulo,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 24,
                          fontWeight: FontWeight.w800,
                          height: 1.2,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 620),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 18, 16, 0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    AppCard(
                      padding: const EdgeInsets.all(18),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          DetalleFila(
                            icon: Icons.person_outline,
                            label: 'Ponente',
                            valor: charla.ponente,
                          ),
                          DetalleFila(
                            icon: Icons.event_outlined,
                            label: 'Fecha',
                            valor: charla.fechaCorta,
                          ),
                          DetalleFila(
                            icon: Icons.schedule_outlined,
                            label: 'Hora',
                            valor: charla.hora,
                          ),
                          if (tieneLugar)
                            DetalleFila(
                              icon: Icons.place_outlined,
                              label: 'Lugar',
                              valor: charla.lugar!,
                            ),
                          DetalleFila(
                            icon: Icons.timelapse_outlined,
                            label: 'Duración',
                            valor: formatoHoras(charla.horas),
                          ),
                          DetalleFila(
                            icon: pasada
                                ? Icons.check_circle_outline
                                : Icons.upcoming_outlined,
                            label: 'Estado',
                            valor: pasada ? 'Finalizada' : 'Próxima',
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),
                    AppButton(
                      text: 'Escanear asistencia',
                      icon: Icons.qr_code_scanner,
                      expanded: true,
                      onPressed: onScan,
                    ),
                    const SizedBox(height: 10),
                    SizedBox(
                      width: double.infinity,
                      child: AppSecondaryButton(
                        text: 'Cerrar',
                        icon: Icons.close_rounded,
                        onPressed: () => Navigator.pop(context),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
