import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../auth/presentation/auth_providers.dart';
import '../data/csv_parser.dart';
import 'charla_form_page.dart';
import 'charlas_providers.dart';

class AdminCharlasPage extends ConsumerStatefulWidget {
  const AdminCharlasPage({super.key});

  @override
  ConsumerState<AdminCharlasPage> createState() => _AdminCharlasPageState();
}

class _AdminCharlasPageState extends ConsumerState<AdminCharlasPage> {
  String _busqueda = '';
  String? _area;

  void _msg(BuildContext c, String m) =>
      ScaffoldMessenger.of(c).showSnackBar(SnackBar(content: Text(m)));

  Future<void> _importar(BuildContext context, WidgetRef ref) async {
    try {
      final texto = await rootBundle.loadString('assets/charlas_cc_unsaac.csv');
      final lista = CsvParser.parsear(texto);
      final n = await ref.read(charlasProvider.notifier).importar(lista);
      if (context.mounted) {
        _msg(
          context,
          n == 0
              ? 'Todas las charlas del CSV ya existían'
              : '$n charlas importadas (${lista.length - n} ya existían)',
        );
      }
    } on FormatException catch (e) {
      if (context.mounted) _msg(context, 'CSV inválido: ${e.message}');
    } catch (e) {
      if (context.mounted) _msg(context, 'No se pudo importar: $e');
    }
  }

  Future<void> _eliminar(
    BuildContext context,
    WidgetRef ref,
    String id,
    String titulo,
  ) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Eliminar charla'),
        content: Text(
          '¿Eliminar "$titulo"? También se borrarán sus asistencias.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );
    if (ok == true) {
      try {
        await ref.read(charlasProvider.notifier).eliminar(id);
      } catch (e) {
        if (context.mounted) _msg(context, 'No se pudo eliminar: $e');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final charlas = ref.watch(charlasProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Charlas'),
        actions: [
          IconButton(
            tooltip: 'Importar desde CSV',
            icon: const Icon(Icons.file_upload_outlined),
            onPressed: () => _importar(context, ref),
          ),
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () => ref.read(authControllerProvider.notifier).logout(),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        tooltip: 'Crear charla',
        mini: true,
        onPressed: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const CharlaFormPage()),
        ),
        child: const Icon(Icons.add),
      ),
      body: charlas.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(
          child: TextButton(
            onPressed: () => ref.read(charlasProvider.notifier).recargar(),
            child: const Text('Error al cargar. Reintentar'),
          ),
        ),
        data: (lista) {
          final areas = lista.map((c) => c.area).toSet().toList()..sort();
          final q = _busqueda.trim().toLowerCase();
          final visibles = lista.where((c) {
            final coincideArea = _area == null || c.area == _area;
            final texto = '${c.titulo} ${c.ponente} ${c.area}'.toLowerCase();
            return coincideArea && (q.isEmpty || texto.contains(q));
          }).toList();

          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    'Administra el calendario académico y sus ponentes.',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 1000),
                    child: TextField(
                      onChanged: (value) => setState(() => _busqueda = value),
                      decoration: const InputDecoration(
                        hintText: 'Buscar por charla, área o ponente',
                        prefixIcon: Icon(Icons.search),
                      ),
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 1000),
                    child: Wrap(
                      spacing: 8,
                      runSpacing: 4,
                      children: [
                        ChoiceChip(
                          label: const Text('Todas'),
                          selected: _area == null,
                          onSelected: (_) => setState(() => _area = null),
                        ),
                        for (final area in areas)
                          ChoiceChip(
                            label: Text(area),
                            selected: _area == area,
                            onSelected: (_) => setState(() => _area = area),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
              Expanded(
                child: RefreshIndicator(
                  onRefresh: () =>
                      ref.read(charlasProvider.notifier).recargar(),
                  child: visibles.isEmpty
                      ? ListView(
                          children: [
                            const SizedBox(height: 80),
                            Center(
                              child: Text(
                                lista.isEmpty
                                    ? 'Aún no hay charlas. Crea una o importa el CSV.'
                                    : 'No se encontraron charlas con esos filtros.',
                                textAlign: TextAlign.center,
                              ),
                            ),
                          ],
                        )
                      : LayoutBuilder(
                          builder: (context, constraints) {
                            final side = constraints.maxWidth >= 600
                                ? 32.0
                                : 16.0;
                            return Center(
                              child: ConstrainedBox(
                                constraints: const BoxConstraints(
                                  maxWidth: 1000,
                                ),
                                child: ListView.separated(
                                  padding: EdgeInsets.fromLTRB(
                                    side,
                                    12,
                                    side,
                                    90,
                                  ),
                                  itemCount: visibles.length,
                                  separatorBuilder: (_, _) =>
                                      const SizedBox(height: 8),
                                  itemBuilder: (_, i) {
                                    final c = visibles[i];
                                    return Card(
                                      child: Padding(
                                        padding: const EdgeInsets.all(14),
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              c.titulo,
                                              maxLines: 3,
                                              overflow: TextOverflow.ellipsis,
                                              style: Theme.of(context)
                                                  .textTheme
                                                  .titleMedium
                                                  ?.copyWith(
                                                    fontWeight: FontWeight.w700,
                                                  ),
                                            ),
                                            const SizedBox(height: 6),
                                            Text(
                                              '${c.area} • ${c.fechaCorta} • ${c.hora}',
                                            ),
                                            if (c.lugar != null &&
                                                c.lugar!.isNotEmpty)
                                              Text('Lugar: ${c.lugar}'),
                                            Text(
                                              c.ponente,
                                              style: const TextStyle(
                                                color: Colors.blueGrey,
                                              ),
                                            ),
                                            const SizedBox(height: 8),
                                            Wrap(
                                              spacing: 4,
                                              children: [
                                                TextButton.icon(
                                                  onPressed: () =>
                                                      Navigator.push(
                                                        context,
                                                        MaterialPageRoute(
                                                          builder: (_) =>
                                                              CharlaFormPage(
                                                                charla: c,
                                                              ),
                                                        ),
                                                      ),
                                                  icon: const Icon(
                                                    Icons.edit_outlined,
                                                  ),
                                                  label: const Text('Editar'),
                                                ),
                                                TextButton.icon(
                                                  onPressed: () => _eliminar(
                                                    context,
                                                    ref,
                                                    c.id,
                                                    c.titulo,
                                                  ),
                                                  icon: const Icon(
                                                    Icons.delete_outline,
                                                  ),
                                                  label: const Text('Eliminar'),
                                                ),
                                              ],
                                            ),
                                          ],
                                        ),
                                      ),
                                    );
                                  },
                                ),
                              ),
                            );
                          },
                        ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
