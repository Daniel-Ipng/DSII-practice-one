import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/widgets/app_components.dart';
import 'auth_providers.dart';
import 'register_page.dart';

class LoginPage extends ConsumerStatefulWidget {
  const LoginPage({super.key, this.onVolver});

  final VoidCallback? onVolver;

  @override
  ConsumerState<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends ConsumerState<LoginPage> {
  final _usuario = TextEditingController();
  final _password = TextEditingController();
  bool _cargando = false;
  bool _googleCargando = false;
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

  Future<void> _iniciarSesionGoogle() async {
    setState(() => _googleCargando = true);
    try {
      await ref.read(authControllerProvider.notifier).iniciarSesionGoogle();
    } on AuthException catch (e) {
      _mensaje(e.message);
    } catch (_) {
      _mensaje('No se pudo iniciar con Google. Inténtalo nuevamente.');
    } finally {
      if (mounted) setState(() => _googleCargando = false);
    }
  }

  void _mensaje(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  void _recuperarContrasena() => showDialog<void>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Text('Recuperar contraseña'),
      content: const Text(
        'Comunícate con tu administrador o con soporte para restablecer tu contraseña.',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx),
          child: const Text('Entendido'),
        ),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SingleChildScrollView(
        child: Column(
          children: [
            GradientHeader(
              padding: const EdgeInsets.fromLTRB(8, 4, 8, 40),
              child: Column(
                children: [
                  Align(
                    alignment: Alignment.centerLeft,
                    child: widget.onVolver == null
                        ? const SizedBox(height: 48)
                        : IconButton(
                            tooltip: 'Volver',
                            color: Colors.white,
                            icon: const Icon(Icons.arrow_back_rounded),
                            onPressed: widget.onVolver,
                          ),
                  ),
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: const BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                    ),
                    child: const EscudoUnsaac(size: 54),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'AsisteUNSAAC',
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Tu asistencia, nuestra prioridad',
                    style: TextStyle(color: Colors.white70, fontSize: 13),
                  ),
                ],
              ),
            ),
            Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 460),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      AppCard(
                        padding: const EdgeInsets.all(22),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text(
                              'Bienvenido a AsisteUNSAAC',
                              style: Theme.of(context).textTheme.titleLarge
                                  ?.copyWith(fontWeight: FontWeight.w700),
                            ),
                            const SizedBox(height: 4),
                            const Text(
                              'Accede con tu cuenta universitaria',
                              style: AppTextStyles.secondary,
                            ),
                            const SizedBox(height: 16),
                            AppTextField(
                              label: 'Código universitario',
                              controller: _usuario,
                              textInputAction: TextInputAction.next,
                              keyboardType: TextInputType.text,
                              prefixIcon: const Icon(Icons.badge_outlined),
                            ),
                            const SizedBox(height: 12),
                            AppTextField(
                              label: 'Contraseña',
                              controller: _password,
                              obscureText: _oculto,
                              textInputAction: TextInputAction.done,
                              onFieldSubmitted: (_) => _entrar(),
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
                            Align(
                              alignment: Alignment.centerRight,
                              child: TextButton(
                                onPressed: _recuperarContrasena,
                                child: const Text('¿Olvidaste tu contraseña?'),
                              ),
                            ),
                            const SizedBox(height: 18),
                            AppButton(
                              text: 'Ingresar',
                              icon: Icons.login,
                              isLoading: _cargando,
                              expanded: true,
                              onPressed: _googleCargando ? null : _entrar,
                            ),
                            const Padding(
                              padding: EdgeInsets.symmetric(vertical: 14),
                              child: Row(
                                children: [
                                  Expanded(child: Divider()),
                                  Padding(
                                    padding: EdgeInsets.symmetric(
                                      horizontal: 12,
                                    ),
                                    child: Text(
                                      'o continúa con',
                                      style: AppTextStyles.secondary,
                                    ),
                                  ),
                                  Expanded(child: Divider()),
                                ],
                              ),
                            ),
                            SizedBox(
                              width: double.infinity,
                              child: OutlinedButton.icon(
                                onPressed: _cargando || _googleCargando
                                    ? null
                                    : _iniciarSesionGoogle,
                                icon: _googleCargando
                                    ? const SizedBox(
                                        width: 18,
                                        height: 18,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                        ),
                                      )
                                    : const Text(
                                        'G',
                                        style: TextStyle(
                                          fontSize: 19,
                                          fontWeight: FontWeight.w800,
                                          color: Color(0xFF4285F4),
                                        ),
                                      ),
                                label: const Text('Continuar con Google'),
                              ),
                            ),
                            const SizedBox(height: 8),
                            const Text(
                              'Usa tu correo institucional de 6 dígitos@unsaac.edu.pe',
                              textAlign: TextAlign.center,
                              style: AppTextStyles.secondary,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Text(
                            '¿No tienes cuenta?',
                            style: AppTextStyles.secondary,
                          ),
                          TextButton(
                            onPressed: () => Navigator.push(
                              context,
                              MaterialPageRoute<void>(
                                builder: (_) => const RegisterPage(),
                              ),
                            ),
                            child: const Text('Regístrate'),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
