import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'features/shell/admin_shell.dart';
import 'features/shell/estudiante_shell.dart';
import 'features/auth/presentation/auth_providers.dart';
import 'features/auth/presentation/login_page.dart';
import 'features/auth/presentation/welcome_page.dart';
import 'features/auth/presentation/register_page.dart';
import 'features/asistencia/presentation/asistencia_providers.dart';
import 'core/theme/app_theme.dart';
import 'core/widgets/app_components.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Supabase.initialize(
    url: 'https://syltfcljcnexlqasunqf.supabase.co',
    publishableKey: 'sb_publishable_oul__N4_wrz9MdUEdRg-Vg_JZ6gekva',
  );
  runApp(const ProviderScope(child: MyApp()));
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'AsisteUNSAAC',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      builder: (context, child) =>
          AppWindowBackground(child: child ?? const SizedBox.shrink()),
      home: const AuthGate(),
    );
  }
}

class AuthGate extends ConsumerStatefulWidget {
  const AuthGate({super.key});

  @override
  ConsumerState<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends ConsumerState<AuthGate> {
  bool _verLogin = false;

  @override
  Widget build(BuildContext context) {
    final auth = ref.watch(authControllerProvider);
    ref.watch(syncServiceProvider);
    return auth.when(
      loading: () =>
          const Scaffold(body: Center(child: CircularProgressIndicator())),
      error: (_, _) => _pantallaInicial(),
      data: (perfil) {
        if (perfil == null) return _pantallaInicial();
        return perfil.esAdmin ? const AdminShell() : const EstudianteShell();
      },
    );
  }

  Widget _pantallaInicial() => _verLogin
      ? LoginPage(onVolver: () => setState(() => _verLogin = false))
      : WelcomePage(
          onIniciarSesion: () => setState(() => _verLogin = true),
          onRegistrarse: () => Navigator.of(
            context,
          ).push(MaterialPageRoute<void>(builder: (_) => const RegisterPage())),
        );
}
