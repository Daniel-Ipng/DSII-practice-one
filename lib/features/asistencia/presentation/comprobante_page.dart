import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_colors.dart';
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
      backgroundColor: AppColors.fondo,
      appBar: AppBar(
        title: const Text('Cargar comprobante'),
        backgroundColor: AppColors.azulOscuro,
        foregroundColor: Colors.white,
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          DropdownButtonFormField<String>(
            initialValue: _charlaId,
            isExpanded: true,
            decoration: const InputDecoration(
              labelText: 'Charla',
              filled: true,
              fillColor: Colors.white,
              border: OutlineInputBorder(),
            ),
            items: [
              for (final charla in charlas)
                DropdownMenuItem(
                  value: charla.id,
                  child: Text(charla.titulo, overflow: TextOverflow.ellipsis),
                ),
            ],
            onChanged: (value) => setState(() => _charlaId = value),
          ),
          const SizedBox(height: 16),
          OutlinedButton.icon(
            onPressed: _seleccionar,
            style: OutlinedButton.styleFrom(
              minimumSize: const Size.fromHeight(56),
            ),
            icon: const Icon(Icons.attach_file),
            label: Text(
              _archivo == null ? 'Seleccionar imagen o PDF' : _archivo!.name,
            ),
          ),
          if (_archivo != null) ...[
            const SizedBox(height: 8),
            Text(
              _tamano == null
                  ? 'Tamaño no disponible'
                  : '${(_tamano! / 1024).toStringAsFixed(_tamano! < 10240 ? 1 : 0)} KB',
              style: const TextStyle(color: AppColors.gris),
            ),
          ],
          const SizedBox(height: 24),
          FilledButton.icon(
            onPressed: _enviando ? null : _enviar,
            icon: _enviando
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : const Icon(Icons.cloud_upload),
            label: Text(_enviando ? 'Enviando...' : 'Enviar comprobante'),
          ),
          const SizedBox(height: 12),
          const Text(
            'El comprobante quedará pendiente hasta que un administrador lo valide.',
            textAlign: TextAlign.center,
            style: TextStyle(color: AppColors.gris),
          ),
        ],
      ),
    );
  }
}
