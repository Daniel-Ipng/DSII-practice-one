import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_colors.dart';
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
      appBar: AppBar(
        title: const Text('Charlas'),
        actions: [
          IconButton(
            tooltip: 'Cerrar sesión',
            icon: const Icon(Icons.logout),
            onPressed: () => ref.read(authControllerProvider.notifier).logout(),
          ),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1000),
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                child: TextField(
                  onChanged: ctrl.setBusqueda,
                  decoration: const InputDecoration(
                    hintText: 'Buscar por título, área o ponente',
                    prefixIcon: Icon(Icons.search),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  children: [
                    _chipArea(
                      'Todas',
                      filtros.area == null,
                      () => ctrl.setArea(null),
                    ),
                    for (final a in areas)
                      _chipArea(a, filtros.area == a, () => ctrl.setArea(a)),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 2, 16, 8),
                child: Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  children: [
                    InputChip(
                      avatar: const Icon(Icons.event_outlined, size: 18),
                      label: Text(
                        filtros.fecha == null
                            ? 'Fecha'
                            : '${filtros.fecha!.day}/${filtros.fecha!.month}/${filtros.fecha!.year}',
                      ),
                      selected: filtros.fecha != null,
                      onPressed: () async {
                        final d = await showDatePicker(
                          context: context,
                          initialDate: filtros.fecha ?? DateTime.now(),
                          firstDate: DateTime(2020),
                          lastDate: DateTime(2100),
                        );
                        if (d != null) ctrl.setFecha(d);
                      },
                      onDeleted: filtros.fecha == null
                          ? null
                          : () => ctrl.setFecha(null),
                    ),
                    InputChip(
                      avatar: const Icon(Icons.person_outline, size: 18),
                      label: Text(filtros.ponente ?? 'Ponente'),
                      selected: filtros.ponente != null,
                      onPressed: () async {
                        final p = await showDialog<String>(
                          context: context,
                          builder: (_) => SimpleDialog(
                            title: const Text('Filtrar por ponente'),
                            children: [
                              for (final p in ponentes)
                                SimpleDialogOption(
                                  onPressed: () => Navigator.pop(context, p),
                                  child: Text(p),
                                ),
                            ],
                          ),
                        );
                        if (p != null) ctrl.setPonente(p);
                      },
                      onDeleted: filtros.ponente == null
                          ? null
                          : () => ctrl.setPonente(null),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: charlas.when(
                  loading: () =>
                      const Center(child: CircularProgressIndicator()),
                  error: (e, _) => Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Text('No se pudieron cargar las charlas'),
                        TextButton(
                          onPressed: () =>
                              ref.read(charlasProvider.notifier).recargar(),
                          child: const Text('Reintentar'),
                        ),
                      ],
                    ),
                  ),
                  data: (lista) => RefreshIndicator(
                    onRefresh: () =>
                        ref.read(charlasProvider.notifier).recargar(),
                    child: lista.isEmpty
                        ? ListView(
                            children: const [
                              SizedBox(height: 120),
                              Center(
                                child: Text('No hay charlas para mostrar'),
                              ),
                            ],
                          )
                        : ListView.builder(
                            padding: const EdgeInsets.all(16),
                            itemCount: lista.length,
                            itemBuilder: (_, i) => _CharlaCard(
                              charla: lista[i],
                              onTap: () => _mostrarDetalle(context, lista[i]),
                            ),
                          ),
                  ),
                ),
              ),
            ],
          ),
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

  Widget _chipArea(String texto, bool activo, VoidCallback onTap) => Padding(
    padding: const EdgeInsets.only(right: 8),
    child: ChoiceChip(
      label: Text(texto),
      selected: activo,
      onSelected: (_) => onTap(),
    ),
  );
}

class _CharlaCard extends StatelessWidget {
  final Charla charla;
  final VoidCallback onTap;
  const _CharlaCard({required this.charla, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Chip(
                    label: Text(charla.area),
                    visualDensity: VisualDensity.compact,
                  ),
                  const Spacer(),
                  Text(
                    '${charla.horas.toStringAsFixed(charla.horas % 1 == 0 ? 0 : 1)} h',
                    style: t.textTheme.labelLarge,
                  ),
                ],
              ),
              Text(
                charla.titulo,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                style: t.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 6),
              _linea(Icons.person_outline, charla.ponente),
              _linea(Icons.event, '${charla.fechaCorta} • ${charla.hora}'),
              if (charla.lugar != null)
                _linea(Icons.place_outlined, charla.lugar!),
              const SizedBox(height: 8),
              const Align(
                alignment: Alignment.centerRight,
                child: Text(
                  'Ver detalles',
                  style: TextStyle(
                    color: AppColors.secondary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _linea(IconData i, String s) => Padding(
    padding: const EdgeInsets.only(top: 2),
    child: Row(
      children: [
        Icon(i, size: 16),
        const SizedBox(width: 6),
        Expanded(child: Text(s, maxLines: 2, overflow: TextOverflow.ellipsis)),
      ],
    ),
  );
}

class _CharlaDetalle extends StatelessWidget {
  const _CharlaDetalle({required this.charla, required this.onScan});

  final Charla charla;
  final VoidCallback onScan;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Detalle de charla')),
      body: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 620),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    charla.titulo,
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      color: AppColors.textPrimary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Chip(
                    avatar: const Icon(Icons.category_outlined, size: 18),
                    label: Text(charla.area),
                  ),
                  const SizedBox(height: 8),
                  _detalle(Icons.person_outline, 'Ponente', charla.ponente),
                  _detalle(
                    Icons.event_outlined,
                    'Fecha y hora',
                    '${charla.fechaCorta} • ${charla.hora}',
                  ),
                  if (charla.lugar != null)
                    _detalle(Icons.place_outlined, 'Lugar', charla.lugar!),
                  _detalle(
                    Icons.schedule_outlined,
                    'Duración',
                    '${charla.horas} h',
                  ),
                  const SizedBox(height: 16),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      FilledButton.icon(
                        onPressed: onScan,
                        icon: const Icon(Icons.qr_code_scanner),
                        label: const Text('Escanear asistencia'),
                      ),
                      OutlinedButton.icon(
                        onPressed: () => Navigator.of(context).pop(),
                        icon: const Icon(Icons.close),
                        label: const Text('Cerrar'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _detalle(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: AppColors.textSecondary),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(color: AppColors.textSecondary),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
