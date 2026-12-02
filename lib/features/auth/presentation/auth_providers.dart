import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../data/auth_repository.dart';
import '../domain/perfil.dart';

final authRepositoryProvider = Provider<AuthRepository>(
  (ref) => AuthRepository(Supabase.instance.client),
);

class AuthController extends AsyncNotifier<Perfil?> {
  AuthRepository get _repo => ref.read(authRepositoryProvider);

  @override
  Future<Perfil?> build() async {
    try {
      return await _repo.perfilActual();
    } catch (_) {
      return null;
    }
  }

  Future<void> login(String usuario, String password) async {
    final perfil = await _repo.login(usuario, password);
    state = AsyncData(perfil);
  }

  Future<void> registrar({
    required String codigo,
    required String nombres,
    required String apellidos,
    required String password,
  }) async {
    final perfil = await _repo.registrar(
      codigo: codigo,
      nombres: nombres,
      apellidos: apellidos,
      password: password,
    );
    state = AsyncData(perfil);
  }

  Future<void> logout() async {
    await _repo.logout();
    state = const AsyncData(null);
  }
}

final authControllerProvider = AsyncNotifierProvider<AuthController, Perfil?>(
  AuthController.new,
);
