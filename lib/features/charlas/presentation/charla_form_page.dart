import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_colors.dart';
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

  String get _fechaTexto =>
      '${_fecha.day.toString().padLeft(2, '0')}/${_fecha.month.toString().padLeft(2, '0')}/${_fecha.year}';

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
    final editando = widget.charla != null;

    return Scaffold(
      appBar: AppBar(title: Text(editando ? 'Editar charla' : 'Nueva charla')),
      body: SafeArea(
        top: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 680),
            child: Form(
              key: _formKey,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
                children: [
                  _Seccion(
                    icono: Icons.article_outlined,
                    titulo: 'Información general',
                    children: [
                      AppTextField(
                        label: 'Título',
                        controller: _titulo,
                        textCapitalization: TextCapitalization.sentences,
                        validator: (value) =>
                            value == null || value.trim().isEmpty
                            ? 'Ingresa el título de la charla.'
                            : null,
                      ),
                      const SizedBox(height: 14),
                      DropdownButtonFormField<String>(
                        initialValue: _area,
                        decoration: const InputDecoration(
                          labelText: 'Área temática',
                          prefixIcon: Icon(Icons.category_outlined),
                        ),
                        items: [
                          for (final a in areas)
                            DropdownMenuItem(value: a, child: Text(a)),
                        ],
                        onChanged: (v) => setState(() => _area = v ?? _area),
                      ),
                    ],
                  ),
                  _Seccion(
                    icono: Icons.record_voice_over_outlined,
                    titulo: 'Ponente',
                    children: [
                      AppTextField(
                        label: 'Nombre del ponente',
                        controller: _ponente,
                        textCapitalization: TextCapitalization.words,
                        validator: (value) =>
                            value == null || value.trim().isEmpty
                            ? 'Ingresa el nombre del ponente.'
                            : null,
                      ),
                    ],
                  ),
                  _Seccion(
                    icono: Icons.event_outlined,
                    titulo: 'Fecha y hora',
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: _SelectorTiempo(
                              icono: Icons.calendar_today_outlined,
                              titulo: 'Fecha',
                              valor: _fechaTexto,
                              onTap: () async {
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
                            child: _SelectorTiempo(
                              icono: Icons.schedule_outlined,
                              titulo: 'Hora',
                              valor: _horaTexto,
                              onTap: () async {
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
                    ],
                  ),
                  _Seccion(
                    icono: Icons.place_outlined,
                    titulo: 'Lugar y duración',
                    children: [
                      AppTextField(
                        label: 'Lugar (opcional)',
                        controller: _lugar,
                        textCapitalization: TextCapitalization.sentences,
                        prefixIcon: const Icon(Icons.location_on_outlined),
                      ),
                      const SizedBox(height: 14),
                      AppTextField(
                        label: 'Horas que acredita',
                        controller: _horas,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        prefixIcon: const Icon(Icons.timelapse_outlined),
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
                  const SizedBox(height: 8),
                  AppButton(
                    text: editando ? 'Guardar cambios' : 'Crear charla',
                    icon: Icons.check_rounded,
                    expanded: true,
                    isLoading: _guardando,
                    onPressed: _guardar,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Seccion extends StatelessWidget {
  const _Seccion({
    required this.icono,
    required this.titulo,
    required this.children,
  });

  final IconData icono;
  final String titulo;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: AppCard(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: AppColors.softBlue,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(icono, size: 18, color: AppColors.primary),
                ),
                const SizedBox(width: 10),
                Text(
                  titulo,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            ...children,
          ],
        ),
      ),
    );
  }
}

class _SelectorTiempo extends StatelessWidget {
  const _SelectorTiempo({
    required this.icono,
    required this.titulo,
    required this.valor,
    required this.onTap,
  });

  final IconData icono;
  final String titulo;
  final String valor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.border),
          ),
          child: Row(
            children: [
              Icon(icono, size: 20, color: AppColors.secondary),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(titulo, style: AppTextStyles.secondary),
                    const SizedBox(height: 2),
                    Text(
                      valor,
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
