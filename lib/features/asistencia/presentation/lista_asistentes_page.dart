import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/theme/app_colors.dart';
import '../../../shared/widgets/charla_widgets.dart';
import '../../charlas/presentation/charlas_providers.dart';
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

  String _rutaComprobante(String referencia) {
    final uri = Uri.tryParse(referencia);
    if (uri == null || !uri.hasScheme) return referencia;
    final indice = uri.pathSegments.indexOf('comprobantes');
    if (indice < 0 || indice + 1 >= uri.pathSegments.length) {
      throw const FormatException(
        'La referencia del comprobante no es válida.',
      );
    }
    return uri.pathSegments.skip(indice + 1).join('/');
  }

  @override
  Widget build(BuildContext context) {
    final charlas = ref.watch(charlasProvider).value ?? [];
    if (_id == null && charlas.isNotEmpty) _id = charlas.first.id;

    return Scaffold(
      backgroundColor: AppColors.fondo,
      appBar: AppBar(
        backgroundColor: AppColors.fondo,
        title: const Text(
          'Asistentes',
          style: TextStyle(
            fontWeight: FontWeight.w800,
            color: AppColors.azulOscuro,
          ),
        ),
      ),
      body: charlas.isEmpty
          ? const Center(child: Text('Aún no hay charlas'))
          : Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                  child: DropdownButtonFormField<String>(
                    initialValue: _id,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      filled: true,
                      fillColor: Colors.white,
                      border: OutlineInputBorder(),
                    ),
                    items: [
                      for (final c in charlas)
                        DropdownMenuItem(
                          value: c.id,
                          child: Text(
                            c.titulo,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                    ],
                    onChanged: (v) => setState(() => _id = v),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final search = TextField(
                        onChanged: (v) =>
                            setState(() => _q = v.trim().toLowerCase()),
                        decoration: const InputDecoration(
                          hintText: 'Buscar estudiante',
                          prefixIcon: Icon(Icons.search),
                        ),
                      );
                      final filter = DropdownButtonFormField<String>(
                        initialValue: _estado,
                        decoration: const InputDecoration(labelText: 'Estado'),
                        items: const [
                          DropdownMenuItem(
                            value: 'todos',
                            child: Text('Todos'),
                          ),
                          DropdownMenuItem(
                            value: 'pendiente',
                            child: Text('Pendientes'),
                          ),
                          DropdownMenuItem(
                            value: 'validada',
                            child: Text('Validadas'),
                          ),
                          DropdownMenuItem(
                            value: 'rechazada',
                            child: Text('Rechazadas'),
                          ),
                        ],
                        onChanged: (value) =>
                            setState(() => _estado = value ?? 'todos'),
                      );
                      if (constraints.maxWidth >= 560) {
                        return Row(
                          children: [
                            Expanded(flex: 2, child: search),
                            const SizedBox(width: 12),
                            Expanded(child: filter),
                          ],
                        );
                      }
                      return Column(
                        children: [search, const SizedBox(height: 8), filter],
                      );
                    },
                  ),
                ),
                Expanded(
                  child: ref
                      .watch(asistentesProvider(_id!))
                      .when(
                        loading: () =>
                            const Center(child: CircularProgressIndicator()),
                        error: (e, _) => Center(
                          child: TextButton(
                            onPressed: () =>
                                ref.invalidate(asistentesProvider(_id!)),
                            child: const Text('Error. Reintentar'),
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
                            return const Center(
                              child: Text(
                                'No hay asistentes para estos filtros',
                              ),
                            );
                          }
                          return LayoutBuilder(
                            builder: (context, constraints) {
                              final side = constraints.maxWidth >= 600
                                  ? 32.0
                                  : 16.0;
                              return Center(
                                child: ConstrainedBox(
                                  constraints: const BoxConstraints(
                                    maxWidth: 1000,
                                  ),
                                  child: ListView.builder(
                                    padding: EdgeInsets.symmetric(
                                      horizontal: side,
                                      vertical: 8,
                                    ),
                                    itemCount: f.length,
                                    itemBuilder: (_, i) {
                                      final a = f[i];
                                      return Card(
                                        margin: const EdgeInsets.only(
                                          bottom: 8,
                                        ),
                                        child: Padding(
                                          padding: const EdgeInsets.all(14),
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Row(
                                                children: [
                                                  const CircleAvatar(
                                                    radius: 19,
                                                    child: Icon(
                                                      Icons.person_outline,
                                                      size: 20,
                                                    ),
                                                  ),
                                                  const SizedBox(width: 10),
                                                  Expanded(
                                                    child: Text(
                                                      a.nombre ?? 'Estudiante',
                                                      maxLines: 2,
                                                      overflow:
                                                          TextOverflow.ellipsis,
                                                      style: const TextStyle(
                                                        fontWeight:
                                                            FontWeight.w700,
                                                      ),
                                                    ),
                                                  ),
                                                  const SizedBox(width: 8),
                                                  EstadoBadge(a.estado),
                                                ],
                                              ),
                                              const SizedBox(height: 8),
                                              Text(
                                                'Código: ${a.codigo ?? '-'}',
                                                style: const TextStyle(
                                                  color:
                                                      AppColors.textSecondary,
                                                ),
                                              ),
                                              Text(
                                                'Método: ${a.metodo == 'qr' ? 'Código QR' : 'Comprobante'}',
                                                style: const TextStyle(
                                                  color:
                                                      AppColors.textSecondary,
                                                ),
                                              ),
                                              if (a.comprobanteUrl != null ||
                                                  a.estado == 'pendiente')
                                                Padding(
                                                  padding:
                                                      const EdgeInsets.only(
                                                        top: 8,
                                                      ),
                                                  child: Wrap(
                                                    spacing: 8,
                                                    runSpacing: 4,
                                                    children: [
                                                      if (a.comprobanteUrl !=
                                                          null)
                                                        OutlinedButton.icon(
                                                          onPressed: () async {
                                                            try {
                                                              final path =
                                                                  _rutaComprobante(
                                                                    a.comprobanteUrl!,
                                                                  );
                                                              final url =
                                                                  await Supabase
                                                                      .instance
                                                                      .client
                                                                      .storage
                                                                      .from(
                                                                        'comprobantes',
                                                                      )
                                                                      .createSignedUrl(
                                                                        path,
                                                                        300,
                                                                      );
                                                              if (!await launchUrl(
                                                                Uri.parse(url),
                                                                mode: LaunchMode
                                                                    .externalApplication,
                                                              )) {
                                                                throw Exception(
                                                                  'El sistema no pudo abrir el archivo.',
                                                                );
                                                              }
                                                            } catch (error) {
                                                              if (context
                                                                  .mounted) {
                                                                ScaffoldMessenger.of(
                                                                  context,
                                                                ).showSnackBar(
                                                                  SnackBar(
                                                                    content: Text(
                                                                      'No se pudo abrir el comprobante: $error',
                                                                    ),
                                                                  ),
                                                                );
                                                              }
                                                            }
                                                          },
                                                          icon: const Icon(
                                                            Icons
                                                                .visibility_outlined,
                                                          ),
                                                          label: const Text(
                                                            'Ver comprobante',
                                                          ),
                                                        ),
                                                      if (a.estado ==
                                                          'pendiente') ...[
                                                        FilledButton.tonalIcon(
                                                          onPressed: () =>
                                                              _cambiar(
                                                                a.id,
                                                                'validada',
                                                              ),
                                                          icon: const Icon(
                                                            Icons
                                                                .check_circle_outline,
                                                          ),
                                                          label: const Text(
                                                            'Validar',
                                                          ),
                                                        ),
                                                        OutlinedButton.icon(
                                                          onPressed: () =>
                                                              _cambiar(
                                                                a.id,
                                                                'rechazada',
                                                              ),
                                                          icon: const Icon(
                                                            Icons
                                                                .cancel_outlined,
                                                          ),
                                                          label: const Text(
                                                            'Rechazar',
                                                          ),
                                                        ),
                                                      ],
                                                    ],
                                                  ),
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
                          );
                        },
                      ),
                ),
              ],
            ),
    );
  }
}
