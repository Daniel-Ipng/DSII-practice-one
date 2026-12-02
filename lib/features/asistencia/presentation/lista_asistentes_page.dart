import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/app_components.dart';
import '../../../core/widgets/page_widgets.dart';
import '../../../shared/widgets/charla_widgets.dart';
import '../../charlas/domain/charla.dart';
import '../../charlas/presentation/charlas_providers.dart';
import '../domain/asistencia.dart';
import 'asistencia_providers.dart';

class ListaAsistentesPage extends ConsumerStatefulWidget {
  const ListaAsistentesPage({super.key});

  @override
  ConsumerState<ListaAsistentesPage> createState() =>
      _ListaAsistentesPageState();
}

class _ListaAsistentesPageState extends ConsumerState<ListaAsistentesPage> {
  String? _id;
  String _q = '';
  String _estado = 'todos';

  static const _filtros = [
    ('todos', 'Todos'),
    ('pendiente', 'Pendientes'),
    ('validada', 'Validadas'),
    ('rechazada', 'Rechazadas'),
  ];

  Future<void> _cambiar(String asistenciaId, String estado) async {
    try {
      await ref
          .read(asistenciaRepositoryProvider)
          .cambiarEstado(asistenciaId, estado);
      ref.invalidate(asistentesProvider(_id!));
      ref.invalidate(adminStatsProvider);
      ref.invalidate(actividadRecienteProvider);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Error: $e')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final charlas = ref.watch(charlasProvider).value ?? [];
    if (_id == null && charlas.isNotEmpty) _id = charlas.first.id;

    return Scaffold(
      body: SafeArea(
        top: false,
        child: Column(
          children: [
            const PageHeader(
              title: 'Asistentes',
              subtitle: 'Revisa y valida las asistencias',
            ),
            Expanded(
              child: charlas.isEmpty
                  ? const EmptyState(
                      icon: Icons.groups_outlined,
                      titulo: 'Aún no hay charlas',
                      mensaje: 'Cuando existan charlas, verás aquí a sus asistentes.',
                    )
                  : _contenido(charlas),
            ),
          ],
        ),
      ),
    );
  }

  Widget _contenido(List<Charla> charlas) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 900),
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
              child: DropdownButtonFormField<String>(
                initialValue: _id,
                isExpanded: true,
                decoration: const InputDecoration(
                  labelText: 'Charla',
                  prefixIcon: Icon(Icons.event_outlined),
                ),
                items: [
                  for (final c in charlas)
                    DropdownMenuItem(
                      value: c.id,
                      child: Text(c.titulo, overflow: TextOverflow.ellipsis),
                    ),
                ],
                onChanged: (v) => setState(() => _id = v),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: SearchField(
                hint: 'Buscar por nombre o código',
                onChanged: (v) => setState(() => _q = v.trim().toLowerCase()),
              ),
            ),
            const SizedBox(height: 10),
            SizedBox(
              height: 40,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                children: [
                  for (final f in _filtros)
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: PillChip(
                        label: f.$2,
                        selected: _estado == f.$1,
                        onTap: () => setState(() => _estado = f.$1),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: ref
                  .watch(asistentesProvider(_id!))
                  .when<Widget>(
                    loading: () =>
                        const Center(child: CircularProgressIndicator()),
                    error: (e, _) => Center(
                      child: TextButton(
                        onPressed: () =>
                            ref.invalidate(asistentesProvider(_id!)),
                        child: const Text('Error al cargar. Reintentar'),
                      ),
                    ),
                    data: (lista) {
                      final f = lista
                          .where(
                            (a) =>
                                '${a.nombre} ${a.codigo}'
                                    .toLowerCase()
                                    .contains(_q) &&
                                (_estado == 'todos' || a.estado == _estado),
                          )
                          .toList();
                      if (f.isEmpty) {
                        return const EmptyState(
                          icon: Icons.person_search_outlined,
                          titulo: 'Sin asistentes',
                          mensaje: 'No hay registros para estos filtros.',
                        );
                      }
                      return ListView.builder(
                        padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
                        itemCount: f.length,
                        itemBuilder: (_, i) => _AsistenteCard(
                          asistencia: f[i],
                          onCambiar: (estado) => _cambiar(f[i].id, estado),
                        ),
                      );
                    },
                  ),
            ),
          ],
        ),
      ),
    );
  }
}

String _iniciales(String? nombre) {
  final partes = (nombre ?? '').trim().split(RegExp(r'\s+'));
  if (partes.isEmpty || partes.first.isEmpty) return '?';
  final primera = partes.first[0];
  final segunda = partes.length > 1 ? partes[1][0] : '';
  return (primera + segunda).toUpperCase();
}

String _rutaComprobante(String referencia) {
  final uri = Uri.tryParse(referencia);
  if (uri != null && uri.hasScheme) {
    final indice = uri.pathSegments.indexOf('comprobantes');
    if (indice < 0 || indice + 1 >= uri.pathSegments.length) {
      throw const FormatException(
        'La referencia del comprobante no es válida.',
      );
    }
    return uri.pathSegments.skip(indice + 1).join('/');
  }
  return referencia;
}

Future<void> _abrirComprobante(BuildContext context, String referencia) async {
  try {
    final path = _rutaComprobante(referencia);
    final signedUrl = await Supabase.instance.client.storage
        .from('comprobantes')
        .createSignedUrl(path, 300);
    if (!context.mounted) return;

    if (path.toLowerCase().endsWith('.pdf')) {
      final opened = await launchUrl(
        Uri.parse(signedUrl),
        mode: LaunchMode.externalApplication,
      );
      if (!opened) throw Exception('El sistema no pudo abrir el PDF.');
      return;
    }

    await showDialog<void>(
      context: context,
      builder: (dialogContext) => Dialog(
        insetPadding: const EdgeInsets.all(12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              height: MediaQuery.sizeOf(dialogContext).height * 0.7,
              child: InteractiveViewer(
                maxScale: 5,
                child: Center(
                  child: Image.network(
                    signedUrl,
                    loadingBuilder: (_, child, progress) => progress == null
                        ? child
                        : const Center(child: CircularProgressIndicator()),
                    errorBuilder: (_, _, _) => const Padding(
                      padding: EdgeInsets.all(24),
                      child: Text('No se pudo mostrar la imagen.'),
                    ),
                  ),
                ),
              ),
            ),
            TextButton.icon(
              onPressed: () => launchUrl(
                Uri.parse(signedUrl),
                mode: LaunchMode.externalApplication,
              ),
              icon: const Icon(Icons.open_in_new, size: 18),
              label: const Text('Abrir fuera de la app'),
            ),
          ],
        ),
      ),
    );
  } catch (error) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('No se pudo abrir el comprobante: $error')),
      );
    }
  }
}

class _AsistenteCard extends StatelessWidget {
  const _AsistenteCard({required this.asistencia, required this.onCambiar});

  final Asistencia asistencia;
  final void Function(String estado) onCambiar;

  @override
  Widget build(BuildContext context) {
    final a = asistencia;
    final pendiente = a.estado == 'pendiente';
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
            children: [
              CircleAvatar(
                radius: 20,
                backgroundColor: AppColors.softBlue,
                child: Text(
                  _iniciales(a.nombre),
                  style: const TextStyle(
                    color: AppColors.primary,
                    fontWeight: FontWeight.w800,
                    fontSize: 13,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      a.nombre ?? 'Estudiante',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Código ${a.codigo ?? '-'}',
                      style: AppTextStyles.secondary,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              EstadoBadge(a.estado),
            ],
          ),
          const SizedBox(height: 12),
          InfoPill(
            icon: a.metodo == 'qr'
                ? Icons.qr_code_2_rounded
                : Icons.attach_file_rounded,
            texto: a.metodo == 'qr' ? 'Código QR' : 'Comprobante',
          ),
          if (a.comprobanteUrl != null || pendiente) ...[
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [
                if (a.comprobanteUrl != null)
                  TextButton.icon(
                    onPressed: () =>
                        _abrirComprobante(context, a.comprobanteUrl!),
                    icon: const Icon(Icons.visibility_outlined, size: 18),
                    label: const Text('Ver comprobante'),
                  ),
                if (pendiente) ...[
                  FilledButton.tonalIcon(
                    onPressed: () => onCambiar('validada'),
                    icon: const Icon(Icons.check_circle_outline, size: 18),
                    label: const Text('Validar'),
                  ),
                  TextButton.icon(
                    onPressed: () => onCambiar('rechazada'),
                    icon: const Icon(Icons.cancel_outlined, size: 18),
                    label: const Text('Rechazar'),
                  ),
                ],
              ],
            ),
          ],
        ],
      ),
    );
  }
}
