import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'auth_providers.dart';
import 'register_page.dart';

const _azulOscuro = Color(0xFF0A2A66);
const _azulBoton = Color(0xFF0B2F6B);
const _azulMarca = Color(0xFF0B4DBB);
const _gris = Color(0xFF5A6A85);
const _bordeCampo = Color(0xFFB7C6E0);
const _fondoCampo = Color(0xFFF4F7FD);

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
      _mensaje('Ingresa tu código y contraseña');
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

  void _mensaje(String m) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(m)));
  }

  InputDecoration _decoracion(String hint, IconData icono, {Widget? sufijo}) {
    OutlineInputBorder borde(Color c, double w) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(22),
      borderSide: BorderSide(color: c, width: w),
    );
    return InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(color: _gris, fontSize: 17),
      prefixIcon: Icon(icono, color: _azulOscuro, size: 28),
      suffixIcon: sufijo,
      filled: true,
      fillColor: _fondoCampo,
      contentPadding: const EdgeInsets.symmetric(vertical: 20),
      enabledBorder: borde(_bordeCampo, 1.5),
      focusedBorder: borde(_azulMarca, 2),
      border: borde(_bordeCampo, 1.5),
    );
  }

  @override
  Widget build(BuildContext context) {
    final ancho = MediaQuery.of(context).size.width;

    return Scaffold(
      backgroundColor: const Color(0xFFFAFBFF),
      body: Stack(
        children: [
          // Ondas azules (arriba izquierda)
          Positioned(
            top: 0,
            left: 0,
            child: CustomPaint(
              size: Size(ancho, 230),
              painter: _OndasPainter(),
            ),
          ),

          // Contenido
          SafeArea(
            child: Column(
              children: [
                Expanded(
                  child: Center(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.fromLTRB(28, 16, 28, 16),
                      child: Column(
                        children: [
                          Image.asset(
                            'assets/images/escudo_unsaac.png',
                            height: 130,
                            errorBuilder: (_, _, _) => const Icon(
                              Icons.account_balance,
                              size: 90,
                              color: _azulOscuro,
                            ),
                          ),
                          const SizedBox(height: 14),
                          RichText(
                            text: const TextSpan(
                              style: TextStyle(
                                fontSize: 40,
                                fontWeight: FontWeight.w800,
                                letterSpacing: -1,
                              ),
                              children: [
                                TextSpan(
                                  text: 'Asiste',
                                  style: TextStyle(color: _azulOscuro),
                                ),
                                TextSpan(
                                  text: 'UNSAAC',
                                  style: TextStyle(color: _azulMarca),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 4),
                          const Text(
                            'Control de Asistencia a Charlas',
                            style: TextStyle(fontSize: 17, color: _gris),
                          ),
                          const SizedBox(height: 10),
                          Container(
                            width: 120,
                            height: 1,
                            color: const Color(0xFFE1E8F4),
                          ),
                          const SizedBox(height: 18),
                          const Icon(
                            Icons.school,
                            size: 56,
                            color: _azulOscuro,
                          ),
                          const SizedBox(height: 6),
                          const Text(
                            'Bienvenido',
                            style: TextStyle(
                              fontSize: 32,
                              fontWeight: FontWeight.w800,
                              color: _azulOscuro,
                            ),
                          ),
                          const SizedBox(height: 2),
                          const Text(
                            'Inicia sesión para continuar',
                            style: TextStyle(fontSize: 17, color: _gris),
                          ),
                          const SizedBox(height: 24),
                          TextField(
                            controller: _usuario,
                            textInputAction: TextInputAction.next,
                            decoration: _decoracion(
                              'Código Universitario',
                              Icons.person_outline,
                            ),
                          ),
                          const SizedBox(height: 16),
                          TextField(
                            controller: _password,
                            obscureText: _oculto,
                            onSubmitted: (_) => _entrar(),
                            decoration: _decoracion(
                              'Contraseña',
                              Icons.lock_outline,
                              sufijo: IconButton(
                                icon: Icon(
                                  _oculto
                                      ? Icons.visibility_off_outlined
                                      : Icons.visibility_outlined,
                                  color: _azulOscuro,
                                ),
                                onPressed: () =>
                                    setState(() => _oculto = !_oculto),
                              ),
                            ),
                          ),
                          const SizedBox(height: 22),
                          SizedBox(
                            width: double.infinity,
                            height: 58,
                            child: FilledButton.icon(
                              onPressed: _cargando ? null : _entrar,
                              style: FilledButton.styleFrom(
                                backgroundColor: _azulBoton,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(30),
                                ),
                              ),
                              icon: _cargando
                                  ? const SizedBox(
                                      height: 20,
                                      width: 20,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: Colors.white,
                                      ),
                                    )
                                  : const Icon(
                                      Icons.login,
                                      color: Colors.white,
                                    ),
                              label: const Text(
                                'Iniciar Sesión',
                                style: TextStyle(
                                  fontSize: 20,
                                  fontWeight: FontWeight.w700,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 14),
                          Row(
                            children: [
                              const Expanded(
                                child: Divider(color: _bordeCampo),
                              ),
                              Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                ),
                                child: Text(
                                  'o',
                                  style: TextStyle(
                                    fontSize: 18,
                                    color: Colors.grey[600],
                                  ),
                                ),
                              ),
                              const Expanded(
                                child: Divider(color: _bordeCampo),
                              ),
                            ],
                          ),
                          const SizedBox(height: 14),
                          SizedBox(
                            width: double.infinity,
                            height: 54,
                            child: OutlinedButton.icon(
                              onPressed: () => Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => const RegisterPage(),
                                ),
                              ),
                              style: OutlinedButton.styleFrom(
                                side: const BorderSide(
                                  color: _azulMarca,
                                  width: 2,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(30),
                                ),
                              ),
                              icon: const Icon(
                                Icons.person_add_alt_1,
                                color: _azulMarca,
                              ),
                              label: const Text(
                                'Registrarse',
                                style: TextStyle(
                                  fontSize: 19,
                                  fontWeight: FontWeight.w700,
                                  color: _azulMarca,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),

                // Pie de página
                const Padding(
                  padding: EdgeInsets.only(bottom: 14, left: 24, right: 24),
                  child: Text(
                    'Universidad Nacional de San Antonio Abad del Cusco',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 13, color: _gris),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// Tres ondas en la esquina superior izquierda
class _OndasPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    Path onda(
      double xTop,
      double c1x,
      double c1y,
      double c2x,
      double c2y,
      double yEnd,
    ) {
      return Path()
        ..moveTo(0, 0)
        ..lineTo(w * xTop, 0)
        ..cubicTo(w * c1x, h * c1y, w * c2x, h * c2y, 0, h * yEnd)
        ..close();
    }

    canvas.drawPath(
      onda(0.52, 0.42, 0.45, 0.16, 0.78, 1.0),
      Paint()..color = const Color(0xFFD9E6F8),
    );
    canvas.drawPath(
      onda(0.42, 0.33, 0.40, 0.12, 0.62, 0.80),
      Paint()..color = const Color(0xFF3F72B8),
    );
    canvas.drawPath(
      onda(0.36, 0.27, 0.30, 0.08, 0.45, 0.56),
      Paint()..color = const Color(0xFF0A2F6E),
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
