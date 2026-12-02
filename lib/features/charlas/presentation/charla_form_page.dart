import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/charla.dart';
import 'charlas_providers.dart';

class CharlaFormPage extends ConsumerStatefulWidget {
  final Charla? charla; // null = crear
  const CharlaFormPage({super.key, this.charla});

  @override
  ConsumerState<CharlaFormPage> createState() => _CharlaFormPageState();
}

class _CharlaFormPageState extends ConsumerState<CharlaFormPage> {
  static const _areasBase = [
    'IA',
    'Software',
    'Seguridad',
    'Gráfica',
    'Datos',
    'Redes',
  ];

  late final TextEditingController _titulo;
  late final TextEditingController _ponente;
  late final TextEditingController _lugar;
  late final TextEditingController _horas;
  late String _area;
  late DateTime _fecha;
  late TimeOfDay _hora;
  bool _guardando = false;

  @override
  void initState() {
    super.initState();
    final c = widget.charla;
    _titulo = TextEditingController(text: c?.titulo ?? '');
    _ponente = TextEditingController(text: c?.ponente ?? '');
    _lugar = TextEditingController(text: c?.lugar ?? '');
    _horas = TextEditingController(text: (c?.horas ?? 1).toString());
    _area = c?.area ?? _areasBase.first;
    _fecha = c?.fecha ?? DateTime.now();
    final p = (c?.hora ?? '16:00').split(':');
    _hora = TimeOfDay(hour: int.parse(p[0]), minute: int.parse(p[1]));
  }

  @override
  void dispose() {
    _titulo.dispose();
    _ponente.dispose();
    _lugar.dispose();
    _horas.dispose();
    super.dispose();
  }

  String get _horaTexto =>
      '${_hora.hour.toString().padLeft(2, '0')}:${_hora.minute.toString().padLeft(2, '0')}';

  Future<void> _guardar() async {
    if (_titulo.text.trim().isEmpty || _ponente.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Título y ponente son obligatorios')),
      );
      return;
    }
    setState(() => _guardando = true);
    final lugar = _lugar.text.trim();
    final nueva = Charla(
      id: widget.charla?.id ?? '',
      titulo: _titulo.text.trim(),
      area: _area,
      ponente: _ponente.text.trim(),
      fecha: _fecha,
      hora: _horaTexto,
      lugar: lugar.isEmpty ? null : lugar,
      horas: double.tryParse(_horas.text.replaceAll(',', '.')) ?? 1,
    );
    try {
      final ctrl = ref.read(charlasProvider.notifier);
      if (widget.charla == null) {
        await ctrl.crear(nueva);
      } else {
        await ctrl.actualizar(nueva);
      }
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) {
        setState(() => _guardando = false);
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('No se pudo guardar: $e')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final areas = {..._areasBase, _area}.toList();

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.charla == null ? 'Nueva charla' : 'Editar charla'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            TextField(
              controller: _titulo,
              decoration: const InputDecoration(
                labelText: 'Título',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<String>(
              initialValue: _area,
              decoration: const InputDecoration(
                labelText: 'Área',
                border: OutlineInputBorder(),
              ),
              items: [
                for (final a in areas)
                  DropdownMenuItem(value: a, child: Text(a)),
              ],
              onChanged: (v) => setState(() => _area = v ?? _area),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _ponente,
              decoration: const InputDecoration(
                labelText: 'Ponente',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    icon: const Icon(Icons.event),
                    label: Text('${_fecha.day}/${_fecha.month}/${_fecha.year}'),
                    onPressed: () async {
                      final d = await showDatePicker(
                        context: context,
                        initialDate: _fecha,
                        firstDate: DateTime(2020),
                        lastDate: DateTime(2100),
                      );
                      if (d != null) setState(() => _fecha = d);
                    },
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: OutlinedButton.icon(
                    icon: const Icon(Icons.schedule),
                    label: Text(_horaTexto),
                    onPressed: () async {
                      final t = await showTimePicker(
                        context: context,
                        initialTime: _hora,
                      );
                      if (t != null) setState(() => _hora = t);
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _lugar,
              decoration: const InputDecoration(
                labelText: 'Lugar',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _horas,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              decoration: const InputDecoration(
                labelText: 'Horas que acredita',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              height: 52,
              child: FilledButton(
                onPressed: _guardando ? null : _guardar,
                child: _guardando
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Text('Guardar'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
