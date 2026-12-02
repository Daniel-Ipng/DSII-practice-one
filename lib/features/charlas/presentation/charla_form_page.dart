import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/widgets/app_components.dart';
import '../domain/charla.dart';
import 'charlas_providers.dart';

class CharlaFormPage extends ConsumerStatefulWidget {
  final Charla? charla; // null = crear
  const CharlaFormPage({super.key, this.charla});

  @override
  ConsumerState<CharlaFormPage> createState() => _CharlaFormPageState();
}

class _CharlaFormPageState extends ConsumerState<CharlaFormPage> {
  final _formKey = GlobalKey<FormState>();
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
    if (!_formKey.currentState!.validate()) return;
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
      horas: double.parse(_horas.text.replaceAll(',', '.')),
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
      body: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 680),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SectionHeader(
                      title: 'Información general',
                      subtitle: 'Completa los datos de la actividad.',
                    ),
                    const SizedBox(height: 14),
                    AppCard(
                      child: Column(
                        children: [
                          TextFormField(
                            controller: _titulo,
                            textCapitalization: TextCapitalization.sentences,
                            decoration: const InputDecoration(
                              labelText: 'Título',
                            ),
                            validator: (value) =>
                                value == null || value.trim().isEmpty
                                ? 'Ingresa el título de la charla.'
                                : null,
                          ),
                          const SizedBox(height: 12),
                          DropdownButtonFormField<String>(
                            initialValue: _area,
                            decoration: const InputDecoration(
                              labelText: 'Área temática',
                            ),
                            items: [
                              for (final a in areas)
                                DropdownMenuItem(value: a, child: Text(a)),
                            ],
                            onChanged: (v) =>
                                setState(() => _area = v ?? _area),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 18),
                    const SectionHeader(title: 'Ponente'),
                    const SizedBox(height: 10),
                    AppCard(
                      child: TextFormField(
                        controller: _ponente,
                        textCapitalization: TextCapitalization.words,
                        decoration: const InputDecoration(
                          labelText: 'Nombre del ponente',
                        ),
                        validator: (value) =>
                            value == null || value.trim().isEmpty
                            ? 'Ingresa el nombre del ponente.'
                            : null,
                      ),
                    ),
                    const SizedBox(height: 18),
                    const SectionHeader(title: 'Fecha y hora'),
                    const SizedBox(height: 10),
                    LayoutBuilder(
                      builder: (context, constraints) {
                        final fecha = OutlinedButton.icon(
                          icon: const Icon(Icons.event_outlined),
                          label: Text(
                            '${_fecha.day}/${_fecha.month}/${_fecha.year}',
                          ),
                          onPressed: () async {
                            final d = await showDatePicker(
                              context: context,
                              initialDate: _fecha,
                              firstDate: DateTime(2020),
                              lastDate: DateTime(2100),
                            );
                            if (d != null) setState(() => _fecha = d);
                          },
                        );
                        final hora = OutlinedButton.icon(
                          icon: const Icon(Icons.schedule_outlined),
                          label: Text(_horaTexto),
                          onPressed: () async {
                            final t = await showTimePicker(
                              context: context,
                              initialTime: _hora,
                            );
                            if (t != null) setState(() => _hora = t);
                          },
                        );
                        if (constraints.maxWidth < 420) {
                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [fecha, const SizedBox(height: 8), hora],
                          );
                        }
                        return Row(
                          children: [
                            Expanded(child: fecha),
                            const SizedBox(width: 12),
                            Expanded(child: hora),
                          ],
                        );
                      },
                    ),
                    const SizedBox(height: 18),
                    const SectionHeader(title: 'Lugar y duración'),
                    const SizedBox(height: 10),
                    AppCard(
                      child: Column(
                        children: [
                          TextFormField(
                            controller: _lugar,
                            textCapitalization: TextCapitalization.sentences,
                            decoration: const InputDecoration(
                              labelText: 'Lugar (opcional)',
                            ),
                          ),
                          const SizedBox(height: 12),
                          TextFormField(
                            controller: _horas,
                            keyboardType: const TextInputType.numberWithOptions(
                              decimal: true,
                            ),
                            decoration: const InputDecoration(
                              labelText: 'Horas que acredita',
                            ),
                            validator: (value) {
                              final horas = double.tryParse(
                                (value ?? '').replaceAll(',', '.'),
                              );
                              if (horas == null || horas <= 0) {
                                return 'Ingresa una duración mayor que cero.';
                              }
                              return null;
                            },
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: AppButton(
                        text: widget.charla == null
                            ? 'Crear charla'
                            : 'Guardar cambios',
                        icon: Icons.check,
                        isLoading: _guardando,
                        onPressed: _guardar,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
