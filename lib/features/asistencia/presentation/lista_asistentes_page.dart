import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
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

  Future<void> _cambiar(String asistenciaId, String estado) async {
    try {
      await ref
          .read(asistenciaRepositoryProvider)
          .cambiarEstado(asistenciaId, estado);
      ref.invalidate(asistentesProvider(_id!));
      ref.invalidate(adminStatsProvider);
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
                  child: TextField(
                    onChanged: (v) => setState(() => _q = v.toLowerCase()),
                    decoration: InputDecoration(
                      hintText: 'Buscar estudiante...',
                      prefixIcon: const Icon(Icons.search),
                      filled: true,
                      fillColor: Colors.white,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: BorderSide.none,
                      ),
                    ),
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
                                (a) => '${a.nombre} ${a.codigo}'
                                    .toLowerCase()
                                    .contains(_q),
                              )
                              .toList();
                          if (f.isEmpty) {
                            return const Center(
                              child: Text('Sin asistentes todavía'),
                            );
                          }
                          return ListView.builder(
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                            itemCount: f.length,
                            itemBuilder: (_, i) {
                              final a = f[i];
                              return Card(
                                elevation: 0,
                                color: Colors.white,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(16),
                                ),
                                child: ListTile(
                                  leading: const CircleAvatar(
                                    child: Icon(Icons.person),
                                  ),
                                  title: Text(
                                    a.nombre ?? 'Estudiante',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  subtitle: Text(
                                    'Código: ${a.codigo ?? '-'} • ${a.metodo == 'qr' ? 'QR' : 'Comprobante'}',
                                  ),
                                  trailing: a.estado == 'pendiente'
                                      ? Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            if (a.comprobanteUrl != null)
                                              IconButton(
                                                tooltip: 'Ver comprobante',
                                                icon: const Icon(
                                                  Icons.visibility,
                                                  color: AppColors.azulMarca,
                                                ),
                                                onPressed: () async {
                                                  final uri = Uri.parse(
                                                    a.comprobanteUrl!,
                                                  );
                                                  if (!await launchUrl(
                                                    uri,
                                                    mode: LaunchMode
                                                        .externalApplication,
                                                  )) {
                                                    if (context.mounted) {
                                                      ScaffoldMessenger.of(
                                                        context,
                                                      ).showSnackBar(
                                                        const SnackBar(
                                                          content: Text(
                                                            'No se pudo abrir el comprobante',
                                                          ),
                                                        ),
                                                      );
                                                    }
                                                  }
                                                },
                                              ),
                                            IconButton(
                                              icon: const Icon(
                                                Icons.check_circle,
                                                color: AppColors.verde,
                                              ),
                                              onPressed: () =>
                                                  _cambiar(a.id, 'validada'),
                                            ),
                                            IconButton(
                                              icon: const Icon(
                                                Icons.cancel,
                                                color: AppColors.rojo,
                                              ),
                                              onPressed: () =>
                                                  _cambiar(a.id, 'rechazada'),
                                            ),
                                          ],
                                        )
                                      : EstadoBadge(a.estado),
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
