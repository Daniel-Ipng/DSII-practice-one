import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:supabase_flutter/supabase_flutter.dart';

import '../domain/perfil.dart';

class AuthRepository {
  static final _correoInstitucional = RegExp(
    r'^[0-9]{6}@unsaac\.edu\.pe$',
    caseSensitive: false,
  );

  static bool esCorreoGoogleInstitucional(String? email) =>
      _correoInstitucional.hasMatch(email?.trim() ?? '');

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

  Future<void> iniciarSesionGoogle() async {
    await _db.auth.signInWithOAuth(
      OAuthProvider.google,
      redirectTo: kIsWeb ? null : 'asisteunsaac://login-callback',
      authScreenLaunchMode: kIsWeb
          ? LaunchMode.platformDefault
          : LaunchMode.externalApplication,
      queryParams: const {'hd': 'unsaac.edu.pe', 'prompt': 'select_account'},
    );
  }

  bool get tieneGoogleVinculado =>
      _db.auth.currentUser?.identities?.any((i) => i.provider == 'google') ??
      false;

  Future<void> vincularGoogle() async {
    await _db.auth.linkIdentity(
      OAuthProvider.google,
      redirectTo: kIsWeb ? null : 'asisteunsaac://login-callback',
      authScreenLaunchMode: kIsWeb
          ? LaunchMode.platformDefault
          : LaunchMode.externalApplication,
      queryParams: const {'hd': 'unsaac.edu.pe', 'prompt': 'select_account'},
    );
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
