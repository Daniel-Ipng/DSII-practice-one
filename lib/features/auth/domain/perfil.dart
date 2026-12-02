class Perfil {
  final String id;
  final String? codigo;
  final String nombres;
  final String apellidos;
  final String rol;
  final String? fotoUrl;

  const Perfil({
    required this.id,
    this.codigo,
    required this.nombres,
    required this.apellidos,
    required this.rol,
    this.fotoUrl,
  });

  bool get esAdmin => rol == 'admin';

  factory Perfil.fromMap(Map<String, dynamic> m) => Perfil(
        id: m['id'],
        codigo: m['codigo'],
        nombres: m['nombres'] ?? '',
        apellidos: m['apellidos'] ?? '',
        rol: m['rol'] ?? 'estudiante',
        fotoUrl: m['foto_url'],
      );
}