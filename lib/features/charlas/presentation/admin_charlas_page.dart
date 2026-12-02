import 'dart:convert';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/app_components.dart';
import '../../../core/widgets/page_widgets.dart';
import '../../../shared/widgets/charla_widgets.dart';
import '../../auth/presentation/auth_providers.dart';
import '../data/csv_parser.dart';
import '../domain/charla.dart';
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
      final archivo = await FilePicker.pickFile(
        type: FileType.custom,
        allowedExtensions: const ['csv'],
      );
      if (archivo == null) return;
      final texto = utf8.decode(
        await archivo.readAsBytes(),
        allowMalformed: true,
      );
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

  Future<void> _importarCatalogoIncluido(
    BuildContext context,
    WidgetRef ref,
  ) async {
    try {
      final texto = await rootBundle.loadString('assets/charlas_cc_unsaac.csv');
      final lista = CsvParser.parsear(texto);
      final n = await ref.read(charlasProvider.notifier).importar(lista);
      if (context.mounted) {
        _msg(
          context,
          n == 0
              ? 'Todas las charlas del catálogo ya existían'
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
      builder: (dialogContext) => AlertDialog(
        title: const Text('Eliminar charla'),
        content: Text(
          '¿Eliminar "$titulo"? También se borrarán sus asistencias.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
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
      floatingActionButton: FloatingActionButton.extended(
        tooltip: 'Crear charla',
        onPressed: () => Navigator.push(
          context,
          MaterialPageRoute<void>(builder: (_) => const CharlaFormPage()),
        ),
        icon: const Icon(Icons.add),
        label: const Text('Nueva charla'),
      ),
      body: SafeArea(
        top: false,
        child: Column(
          children: [
            PageHeader(
              title: 'Charlas',
              subtitle: 'Calendario académico y ponentes',
              actions: [
                CircleIconButton(
                  icon: Icons.upload_file_outlined,
                  tooltip: 'Seleccionar archivo CSV',
                  onPressed: () => _importar(context, ref),
                ),
                CircleIconButton(
                  icon: Icons.library_add_outlined,
                  tooltip: 'Importar catálogo UNSAAC incluido',
                  onPressed: () => _importarCatalogoIncluido(context, ref),
                ),
                CircleIconButton(
                  icon: Icons.logout_rounded,
                  tooltip: 'Cerrar sesión',
                  onPressed: () =>
                      ref.read(authControllerProvider.notifier).logout(),
                ),
              ],
            ),
            Expanded(
              child: charlas.when(
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (e, _) => Center(
                  child: TextButton(
                    onPressed: () =>
                        ref.read(charlasProvider.notifier).recargar(),
                    child: const Text('Error al cargar. Reintentar'),
                  ),
                ),
                data: (lista) => _contenido(context, lista),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _contenido(BuildContext context, List<Charla> lista) {
    final areas = lista.map((c) => c.area).toSet().toList()..sort();
    final q = _busqueda.trim().toLowerCase();
    final visibles = lista.where((c) {
      final coincideArea = _area == null || c.area == _area;
      final texto = '${c.titulo} ${c.ponente} ${c.area}'.toLowerCase();
      return coincideArea && (q.isEmpty || texto.contains(q));
    }).toList();

    return Column(
      children: [
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 900),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
              child: SearchField(
                hint: 'Buscar por título, área o ponente',
                onChanged: (v) => setState(() => _busqueda = v),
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
                selected: _area == null,
                onTap: () => setState(() => _area = null),
              ),
              for (final a in areas)
                Padding(
                  padding: const EdgeInsets.only(left: 8),
                  child: PillChip(
                    label: a,
                    selected: _area == a,
                    onTap: () => setState(() => _area = a),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        Expanded(
          child: RefreshIndicator(
            onRefresh: () => ref.read(charlasProvider.notifier).recargar(),
            child: visibles.isEmpty
                ? ListView(
                    children: [
                      const SizedBox(height: 60),
                      EmptyState(
                        icon: Icons.event_busy_outlined,
                        titulo: lista.isEmpty
                            ? 'Aún no hay charlas'
                            : 'Sin resultados',
                        mensaje: lista.isEmpty
                            ? 'Crea una nueva o importa el catálogo desde CSV.'
                            : 'Prueba con otro filtro o búsqueda.',
                      ),
                    ],
                  )
                : Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 900),
                      child: ListView.builder(
                        padding: const EdgeInsets.fromLTRB(16, 4, 16, 100),
                        itemCount: visibles.length,
                        itemBuilder: (_, i) {
                          final c = visibles[i];
                          return _CharlaAdminCard(
                            charla: c,
                            onEditar: () => Navigator.push(
                              context,
                              MaterialPageRoute<void>(
                                builder: (_) => CharlaFormPage(charla: c),
                              ),
                            ),
                            onEliminar: () =>
                                _eliminar(context, ref, c.id, c.titulo),
                          );
                        },
                      ),
                    ),
                  ),
          ),
        ),
      ],
    );
  }
}

class _CharlaAdminCard extends StatelessWidget {
  const _CharlaAdminCard({
    required this.charla,
    required this.onEditar,
    required this.onEliminar,
  });

  final Charla charla;
  final VoidCallback onEditar;
  final VoidCallback onEliminar;

  @override
  Widget build(BuildContext context) {
    final c = charla;
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        boxShadow: kSombraSuave,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AreaAvatar(area: c.area, size: 44),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  c.titulo,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 15,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
              PopupMenuButton<String>(
                tooltip: 'Opciones',
                icon: const Icon(
                  Icons.more_vert,
                  color: AppColors.textSecondary,
                ),
                onSelected: (v) => v == 'editar' ? onEditar() : onEliminar(),
                itemBuilder: (_) => const [
                  PopupMenuItem(
                    value: 'editar',
                    child: Row(
                      children: [
                        Icon(Icons.edit_outlined, size: 18),
                        SizedBox(width: 10),
                        Text('Editar'),
                      ],
                    ),
                  ),
                  PopupMenuItem(
                    value: 'eliminar',
                    child: Row(
                      children: [
                        Icon(
                          Icons.delete_outline,
                          size: 18,
                          color: AppColors.error,
                        ),
                        SizedBox(width: 10),
                        Text(
                          'Eliminar',
                          style: TextStyle(color: AppColors.error),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              InfoPill(
                icon: Icons.event_outlined,
                texto: '${c.fechaCorta} • ${c.hora}',
              ),
              InfoPill(icon: Icons.person_outline, texto: c.ponente),
              if (c.lugar != null && c.lugar!.isNotEmpty)
                InfoPill(icon: Icons.place_outlined, texto: c.lugar!),
              InfoPill(icon: Icons.schedule, texto: formatoHoras(c.horas)),
            ],
          ),
        ],
      ),
    );
  }
}
