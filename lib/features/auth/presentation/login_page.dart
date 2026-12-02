import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/app_components.dart';
import 'auth_providers.dart';
import 'register_page.dart';

class LoginPage extends ConsumerStatefulWidget {
  const LoginPage({super.key});

  @override
  ConsumerState<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends ConsumerState<LoginPage> {
  final _usuario = TextEditingController();
  final _password = TextEditingController();
  bool _cargando = false;
  bool _oculto = true;

  @override
  void dispose() {
    _usuario.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _entrar() async {
    if (_usuario.text.trim().isEmpty || _password.text.isEmpty) {
      _mensaje('Ingresa tu código universitario y contraseña.');
      return;
    }
    setState(() => _cargando = true);
    try {
      await ref
          .read(authControllerProvider.notifier)
          .login(_usuario.text, _password.text);
    } on AuthException catch (e) {
      _mensaje(e.message);
    } catch (_) {
      _mensaje('No se pudo iniciar sesión. Revisa tu conexión.');
    } finally {
      if (mounted) setState(() => _cargando = false);
    }
  }

  void _mensaje(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final verticalPadding = constraints.maxHeight < 560 ? 12.0 : 28.0;
            return SingleChildScrollView(
              padding: EdgeInsets.symmetric(
                horizontal: 20,
                vertical: verticalPadding,
              ),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 460),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Center(
                        child: Image.asset(
                          'assets/images/escudo_unsaac.png',
                          height: 72,
                          errorBuilder: (_, _, _) => const Icon(
                            Icons.account_balance_outlined,
                            size: 56,
                            color: AppColors.primary,
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      const SectionHeader(
                        title: 'AsisteUNSAAC',
                        subtitle: 'Control de asistencia a charlas académicas',
                      ),
                      const SizedBox(height: 24),
                      AppCard(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text(
                              'Iniciar sesión',
                              style: Theme.of(context).textTheme.titleLarge
                                  ?.copyWith(fontWeight: FontWeight.w700),
                            ),
                            const SizedBox(height: 16),
                            TextField(
                              controller: _usuario,
                              textInputAction: TextInputAction.next,
                              keyboardType: TextInputType.text,
                              decoration: const InputDecoration(
                                labelText: 'Código universitario',
                                prefixIcon: Icon(Icons.badge_outlined),
                              ),
                            ),
                            const SizedBox(height: 12),
                            TextField(
                              controller: _password,
                              obscureText: _oculto,
                              textInputAction: TextInputAction.done,
                              onSubmitted: (_) => _entrar(),
                              decoration: InputDecoration(
                                labelText: 'Contraseña',
                                prefixIcon: const Icon(Icons.lock_outline),
                                suffixIcon: IconButton(
                                  tooltip: _oculto
                                      ? 'Mostrar contraseña'
                                      : 'Ocultar contraseña',
                                  onPressed: () =>
                                      setState(() => _oculto = !_oculto),
                                  icon: Icon(
                                    _oculto
                                        ? Icons.visibility_outlined
                                        : Icons.visibility_off_outlined,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: 18),
                            AppButton(
                              text: 'Iniciar sesión',
                              icon: Icons.login,
                              isLoading: _cargando,
                              expanded: true,
                              onPressed: _entrar,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                      OutlinedButton.icon(
                        onPressed: () => Navigator.push(
                          context,
                          MaterialPageRoute<void>(
                            builder: (_) => const RegisterPage(),
                          ),
                        ),
                        icon: const Icon(Icons.person_add_alt_outlined),
                        label: const Text('Crear cuenta de estudiante'),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'Universidad Nacional de San Antonio Abad del Cusco',
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.bodySmall
                            ?.copyWith(color: AppColors.textSecondary),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
