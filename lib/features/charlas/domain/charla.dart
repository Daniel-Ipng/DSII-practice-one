const _meses = [
  'Ene',
  'Feb',
  'Mar',
  'Abr',
  'May',
  'Jun',
  'Jul',
  'Ago',
  'Sep',
  'Oct',
  'Nov',
  'Dic',
];

class Charla {
  final String id;
  final String titulo;
  final String area;
  final String ponente;
  final DateTime fecha;
  final String hora; // HH:mm
  final String? lugar;
  final double horas;
  final String? qrToken;
  final String? qrTokenPrevio;
  final bool qrActivo;

  const Charla({
    this.id = '',
    required this.titulo,
    required this.area,
    required this.ponente,
    required this.fecha,
    required this.hora,
    this.lugar,
    this.horas = 1,
    this.qrToken,
    this.qrTokenPrevio,
    this.qrActivo = false,
  });

  factory Charla.fromMap(Map<String, dynamic> m) {
    final h = (m['hora'] as String? ?? '00:00');
    return Charla(
      id: m['id'] as String,
      titulo: m['titulo'] as String,
      area: m['area'] as String,
      ponente: m['ponente'] as String,
      fecha: DateTime.parse(m['fecha'] as String),
      hora: h.length >= 5 ? h.substring(0, 5) : h,
      lugar: m['lugar'] as String?,
      horas: (m['horas'] as num?)?.toDouble() ?? 1,
      qrToken: m['qr_token'] as String?,
      qrTokenPrevio: m['qr_token_previo'] as String?,
      qrActivo: m['qr_activo'] as bool? ?? false,
    );
  }

  String get fechaIso =>
      '${fecha.year.toString().padLeft(4, '0')}-'
      '${fecha.month.toString().padLeft(2, '0')}-'
      '${fecha.day.toString().padLeft(2, '0')}';

  String get fechaCorta =>
      '${fecha.day} ${_meses[fecha.month - 1]} ${fecha.year}';

  Map<String, dynamic> toInsert() => {
    'titulo': titulo,
    'area': area,
    'ponente': ponente,
    'fecha': fechaIso,
    'hora': hora,
    'lugar': lugar,
    'horas': horas,
  };
}
