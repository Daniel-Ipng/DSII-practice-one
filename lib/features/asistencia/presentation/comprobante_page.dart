import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/app_components.dart';
import '../../charlas/presentation/charlas_providers.dart';
import '../domain/asistencia.dart';
import 'asistencia_providers.dart';

class ComprobantePage extends ConsumerStatefulWidget {
  const ComprobantePage({super.key});

  @override
  ConsumerState<ComprobantePage> createState() => _ComprobantePageState();
}

class _ComprobantePageState extends ConsumerState<ComprobantePage> {
  String? _charlaId;
  PlatformFile? _archivo;
  int? _tamano;
  bool _enviando = false;

  Future<void> _seleccionar() async {
    final resultado = await FilePicker.pickFile(
      type: FileType.custom,
      allowedExtensions: const ['jpg', 'jpeg', 'png', 'pdf'],
    );
    if (resultado != null) {
      final tamano = await resultado.length();
      if (mounted) {
        setState(() {
          _archivo = resultado;
          _tamano = tamano;
        });
      }
    }
  }

  Future<void> _enviar() async {
    if (_charlaId == null || _archivo == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Selecciona la charla y el comprobante')),
      );
      return;
    }
    List<int> bytes;
    try {
      bytes = await _archivo!.readAsBytes();
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('No se pudo leer el archivo')),
        );
      }
      return;
    }

    if (!mounted) return;
    setState(() => _enviando = true);
    try {
      final extension = (_archivo!.extension ?? '').toLowerCase();
      final mime = extension == 'pdf'
          ? 'application/pdf'
          : 'image/${extension == 'jpg' ? 'jpeg' : extension}';
      final charla = await ref
          .read(asistenciaRepositoryProvider)
          .registrarComprobante(
            charlaId: _charlaId!,
            bytes: bytes,
            nombre: _archivo!.name,
            mimeType: mime,
          );
      ref.invalidate(misAsistenciasProvider);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Comprobante enviado para ${charla.titulo}. Pendiente de validación',
            ),
          ),
        );
      }
    } on AsistenciaException catch (e) {
      ref.invalidate(misAsistenciasProvider);
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(e.mensaje)));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('No se pudo enviar el comprobante: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _enviando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final charlas = ref.watch(charlasProvider).value ?? [];
    if (_charlaId == null && charlas.isNotEmpty) _charlaId = charlas.first.id;

    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(title: const Text('Cargar comprobante')),
      body: SafeArea(
        top: false,
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 620),
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                const SectionHeader(
                  title: 'Enviar un comprobante',
                  subtitle:
                      'Adjunta una imagen o un archivo PDF para revisión.',
                ),
                const SizedBox(height: 16),
                AppCard(
                  child: DropdownButtonFormField<String>(
                    initialValue: _charlaId,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      labelText: 'Selecciona la charla',
                    ),
                    items: [
                      for (final charla in charlas)
                        DropdownMenuItem(
                          value: charla.id,
                          child: Text(
                            charla.titulo,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                    ],
                    onChanged: (value) => setState(() => _charlaId = value),
                  ),
                ),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  onPressed: _seleccionar,
                  icon: const Icon(Icons.attach_file),
                  label: Text(
                    _archivo == null
                        ? 'Seleccionar imagen o PDF'
                        : _archivo!.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                if (_archivo != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    _tamano == null
                        ? 'Tamaño no disponible'
                        : '${(_tamano! / 1024).toStringAsFixed(_tamano! < 10240 ? 1 : 0)} KB',
                    style: const TextStyle(color: AppColors.textSecondary),
                  ),
                ],
                const SizedBox(height: 16),
                AppCard(
                  padding: const EdgeInsets.all(14),
                  child: const Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(Icons.info_outline, color: AppColors.primary),
                      SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'El comprobante quedará pendiente hasta que un administrador lo valide.',
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                Align(
                  alignment: Alignment.centerLeft,
                  child: AppButton(
                    text: _enviando ? 'Enviando...' : 'Enviar comprobante',
                    icon: Icons.cloud_upload_outlined,
                    isLoading: _enviando,
                    onPressed: _enviar,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
