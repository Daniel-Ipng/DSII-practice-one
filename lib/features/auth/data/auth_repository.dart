import 'package:supabase_flutter/supabase_flutter.dart';

import '../domain/perfil.dart';

class AuthRepository {
  final SupabaseClient _db;
  AuthRepository(this._db);

  // Código universitario -> correo interno.
  // Si ya es un correo (admin), se usa tal cual.
  String _email(String usuario) {
    final u = usuario.trim();
    return u.contains('@') ? u : '$u@asiste-unsaac.com';
  }

  Future<Perfil?> perfilActual() async {
    final user = _db.auth.currentUser;
    if (user == null) return null;
    return _perfil(user.id);
  }

  Future<Perfil> login(String usuario, String password) async {
    final res = await _db.auth.signInWithPassword(
      email: _email(usuario),
      password: password,
    );
    return _perfil(res.user!.id);
  }

  Future<Perfil> registrar({
    required String codigo,
    required String nombres,
    required String apellidos,
    required String password,
  }) async {
    final res = await _db.auth.signUp(
      email: _email(codigo),
      password: password,
      data: {
        'codigo': codigo.trim(),
        'nombres': nombres.trim(),
        'apellidos': apellidos.trim(),
      },
    );
    return _perfil(res.user!.id);
  }

  Future<Perfil> _perfil(String id) async {
    final m = await _db.from('perfiles').select().eq('id', id).single();
    return Perfil.fromMap(m);
  }

  Future<void> logout() => _db.auth.signOut();
}
