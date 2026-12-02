import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../auth/presentation/auth_providers.dart';
import '../data/csv_parser.dart';
import 'charla_form_page.dart';
import 'charlas_providers.dart';

class AdminCharlasPage extends ConsumerWidget {
  const AdminCharlasPage({super.key});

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
  Widget build(BuildContext context, WidgetRef ref) {
    final charlas = ref.watch(charlasProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Charlas'),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () => ref.read(authControllerProvider.notifier).logout(),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const CharlaFormPage()),
        ),
        child: const Icon(Icons.add),
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: FilledButton.icon(
            onPressed: () => _importar(context, ref),
            icon: const Icon(Icons.download),
            label: const Text('Importar CSV'),
          ),
        ),
      ),
      body: charlas.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(
          child: TextButton(
            onPressed: () => ref.read(charlasProvider.notifier).recargar(),
            child: const Text('Error al cargar. Reintentar'),
          ),
        ),
        data: (lista) => RefreshIndicator(
          onRefresh: () => ref.read(charlasProvider.notifier).recargar(),
          child: lista.isEmpty
              ? ListView(
                  children: const [
                    SizedBox(height: 120),
                    Center(
                      child: Text(
                        'Aún no hay charlas. Crea una o importa el CSV.',
                      ),
                    ),
                  ],
                )
              : ListView.separated(
                  padding: const EdgeInsets.only(bottom: 90),
                  itemCount: lista.length,
                  separatorBuilder: (_, _) => const Divider(height: 1),
                  itemBuilder: (_, i) {
                    final c = lista[i];
                    return ListTile(
                      title: Text(c.titulo),
                      subtitle: Text(
                        '${c.area} • ${c.fechaCorta} ${c.hora}\n${c.ponente}',
                      ),
                      isThreeLine: true,
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            icon: const Icon(Icons.edit_outlined),
                            onPressed: () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => CharlaFormPage(charla: c),
                              ),
                            ),
                          ),
                          IconButton(
                            icon: const Icon(
                              Icons.delete_outline,
                              color: Colors.red,
                            ),
                            onPressed: () =>
                                _eliminar(context, ref, c.id, c.titulo),
                          ),
                        ],
                      ),
                    );
                  },
                ),
        ),
      ),
    );
  }
}
