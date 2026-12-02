import 'dart:async';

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
    final subscription = Supabase.instance.client.auth.onAuthStateChange.listen(
      (change) => _actualizarSesion(change),
    );
    ref.onDispose(subscription.cancel);
    try {
      final user = Supabase.instance.client.auth.currentUser;
      if (user == null) return null;
      if (!_esGoogleValido(user)) {
        await _repo.logout();
        return null;
      }
      return await _repo.perfilActual();
    } catch (_) {
      return null;
    }
  }

  bool _esGoogleValido(User user) {
    final googleIdentities =
        user.identities?.where((identity) => identity.provider == 'google') ??
        const <UserIdentity>[];
    if (googleIdentities.isNotEmpty) {
      return googleIdentities.every(
        (identity) => AuthRepository.esCorreoGoogleInstitucional(
          identity.identityData?['email'] as String?,
        ),
      );
    }
    return user.appMetadata['provider'] != 'google' ||
        AuthRepository.esCorreoGoogleInstitucional(user.email);
  }

  Future<void> _actualizarSesion(AuthState change) async {
    if (change.event == AuthChangeEvent.signedOut) {
      state = const AsyncData(null);
      return;
    }
    final user = change.session?.user;
    if (user == null) return;
    if (!_esGoogleValido(user)) {
      if (user.appMetadata['provider'] == 'google') {
        await _repo.logout();
        state = const AsyncData(null);
        return;
      }
      final invalidGoogle =
          user.identities
              ?.where(
                (identity) =>
                    identity.provider == 'google' &&
                    !AuthRepository.esCorreoGoogleInstitucional(
                      identity.identityData?['email'] as String?,
                    ),
              )
              .toList() ??
          const <UserIdentity>[];
      for (final identity in invalidGoogle) {
        await Supabase.instance.client.auth.unlinkIdentity(identity);
      }
    }
    try {
      state = AsyncData(await _repo.perfilActual());
    } catch (error, stackTrace) {
      state = AsyncError(error, stackTrace);
    }
  }

  Future<void> login(String usuario, String password) async {
    final perfil = await _repo.login(usuario, password);
    state = AsyncData(perfil);
  }

  Future<void> iniciarSesionGoogle() => _repo.iniciarSesionGoogle();

  bool get tieneGoogleVinculado => _repo.tieneGoogleVinculado;

  Future<void> vincularGoogle() => _repo.vincularGoogle();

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
