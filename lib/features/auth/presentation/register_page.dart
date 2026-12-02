import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'auth_providers.dart';

const _azulOscuro = Color(0xFF0A2A66);
const _azulBoton = Color(0xFF0B2F6B);
const _azulMarca = Color(0xFF0B4DBB);
const _gris = Color(0xFF5A6A85);
const _bordeCampo = Color(0xFFD5E0F2);
const _fondoCampo = Color(0xFFF6F9FE);
const _circuloIcono = Color(0xFFDCE8FA);

class RegisterPage extends ConsumerStatefulWidget {
  const RegisterPage({super.key});

  @override
  ConsumerState<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends ConsumerState<RegisterPage> {
  final _codigo = TextEditingController();
  final _nombres = TextEditingController();
  final _apellidos = TextEditingController();
  final _password = TextEditingController();
  bool _cargando = false;
  bool _oculto = true;

  @override
  void dispose() {
    _codigo.dispose();
    _nombres.dispose();
    _apellidos.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _registrar() async {
    if ([
      _codigo,
      _nombres,
      _apellidos,
      _password,
    ].any((c) => c.text.trim().isEmpty)) {
      _mensaje('Completa todos los campos');
      return;
    }
    if (_password.text.length < 6) {
      _mensaje('La contraseña debe tener mínimo 6 caracteres');
      return;
    }
    setState(() => _cargando = true);
    try {
      await ref
          .read(authControllerProvider.notifier)
          .registrar(
            codigo: _codigo.text,
            nombres: _nombres.text,
            apellidos: _apellidos.text,
            password: _password.text,
          );
      if (mounted) Navigator.of(context).popUntil((r) => r.isFirst);
    } on AuthException catch (e) {
      _mensaje(e.message);
    } on PostgrestException catch (e) {
      _mensaje(e.message);
    } catch (_) {
      _mensaje('No se pudo registrar. Revisa tu conexión.');
    } finally {
      if (mounted) setState(() => _cargando = false);
    }
  }

  void _mensaje(String m) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(m)));
  }

  Widget _campo({
    required TextEditingController controller,
    required String hint,
    required IconData icono,
    bool password = false,
    TextInputAction accion = TextInputAction.next,
    TextInputType? teclado,
  }) {
    OutlineInputBorder borde(Color c, double w) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(18),
      borderSide: BorderSide(color: c, width: w),
    );
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextField(
        controller: controller,
        obscureText: password && _oculto,
        textInputAction: accion,
        keyboardType: teclado,
        onSubmitted: password ? (_) => _registrar() : null,
        style: const TextStyle(fontSize: 16),
        decoration: InputDecoration(
          hintText: hint,
          hintStyle: const TextStyle(color: _gris, fontSize: 16),
          filled: true,
          fillColor: _fondoCampo,
          contentPadding: const EdgeInsets.symmetric(vertical: 16),
          prefixIcon: Padding(
            padding: const EdgeInsets.all(8),
            child: Container(
              width: 40,
              height: 40,
              decoration: const BoxDecoration(
                color: _circuloIcono,
                shape: BoxShape.circle,
              ),
              child: Icon(icono, color: _azulOscuro, size: 22),
            ),
          ),
          suffixIcon: password
              ? IconButton(
                  icon: Icon(
                    _oculto
                        ? Icons.visibility_off_outlined
                        : Icons.visibility_outlined,
                    color: _azulOscuro,
                  ),
                  onPressed: () => setState(() => _oculto = !_oculto),
                )
              : null,
          enabledBorder: borde(_bordeCampo, 1.5),
          focusedBorder: borde(_azulMarca, 2),
          border: borde(_bordeCampo, 1.5),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final ancho = MediaQuery.of(context).size.width;

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFF),
      body: Stack(
        children: [
          // Ondas azules (arriba derecha)
          Positioned(
            top: 0,
            right: 0,
            child: CustomPaint(
              size: Size(ancho, ancho * 0.45),
              painter: _OndasPainter(),
            ),
          ),

          SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 440),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Cabecera: volver + escudo + nombre
                      Row(
                        children: [
                          Material(
                            color: _circuloIcono,
                            shape: const CircleBorder(),
                            child: InkWell(
                              customBorder: const CircleBorder(),
                              onTap: () => Navigator.pop(context),
                              child: const Padding(
                                padding: EdgeInsets.all(10),
                                child: Icon(
                                  Icons.arrow_back,
                                  color: _azulOscuro,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 14),
                          Image.asset(
                            'assets/images/escudo_unsaac.png',
                            height: 56,
                            errorBuilder: (_, _, _) => const Icon(
                              Icons.account_balance,
                              size: 48,
                              color: _azulOscuro,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Container(width: 1.5, height: 44, color: _azulOscuro),
                          const SizedBox(width: 10),
                          Flexible(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                RichText(
                                  text: const TextSpan(
                                    style: TextStyle(
                                      fontSize: 22,
                                      fontWeight: FontWeight.w800,
                                      letterSpacing: -0.5,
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
                                const Text(
                                  'Control de Asistencia a Charlas',
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    color: _gris,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 22),

                      // Título + birrete
                      Row(
                        children: [
                          const Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Crear cuenta',
                                  style: TextStyle(
                                    fontSize: 34,
                                    fontWeight: FontWeight.w800,
                                    color: _azulOscuro,
                                    letterSpacing: -0.5,
                                  ),
                                ),
                                SizedBox(height: 4),
                                Text(
                                  'Completa tus datos para continuar',
                                  style: TextStyle(fontSize: 15, color: _gris),
                                ),
                              ],
                            ),
                          ),
                          Container(
                            width: 84,
                            height: 84,
                            decoration: const BoxDecoration(
                              color: _circuloIcono,
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.school,
                              size: 48,
                              color: _azulBoton,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 18),

                      // Tarjeta del formulario
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(24),
                          boxShadow: [
                            BoxShadow(
                              color: _azulOscuro.withValues(alpha: 0.08),
                              blurRadius: 20,
                              offset: const Offset(0, 8),
                            ),
                          ],
                        ),
                        child: Column(
                          children: [
                            _campo(
                              controller: _codigo,
                              hint: 'Código universitario',
                              icono: Icons.person_outline,
                              teclado: TextInputType.number,
                            ),
                            _campo(
                              controller: _nombres,
                              hint: 'Nombres',
                              icono: Icons.person_outline,
                            ),
                            _campo(
                              controller: _apellidos,
                              hint: 'Apellidos',
                              icono: Icons.group_outlined,
                            ),
                            _campo(
                              controller: _password,
                              hint: 'Contraseña (mín. 6 caracteres)',
                              icono: Icons.lock_outline,
                              password: true,
                              accion: TextInputAction.done,
                            ),
                            const SizedBox(height: 4),
                            SizedBox(
                              width: double.infinity,
                              height: 56,
                              child: FilledButton.icon(
                                onPressed: _cargando ? null : _registrar,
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
                                        Icons.person_add_alt_1,
                                        color: Colors.white,
                                      ),
                                label: const Text(
                                  'Registrarse',
                                  style: TextStyle(
                                    fontSize: 19,
                                    fontWeight: FontWeight.w700,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 22),

                      // Pie: ya tengo cuenta
                      Row(
                        children: [
                          const Expanded(child: Divider(color: _bordeCampo)),
                          const Padding(
                            padding: EdgeInsets.symmetric(horizontal: 12),
                            child: Text(
                              '¿Ya tienes una cuenta?',
                              style: TextStyle(fontSize: 14, color: _gris),
                            ),
                          ),
                          const Expanded(child: Divider(color: _bordeCampo)),
                        ],
                      ),
                      Center(
                        child: TextButton(
                          onPressed: () => Navigator.pop(context),
                          child: const Text(
                            'Inicia sesión',
                            style: TextStyle(
                              fontSize: 17,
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
          ),
        ],
      ),
    );
  }
}

// Ondas en la esquina superior derecha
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
        ..moveTo(w, 0)
        ..lineTo(w - w * xTop, 0)
        ..cubicTo(w - w * c1x, h * c1y, w - w * c2x, h * c2y, w, h * yEnd)
        ..close();
    }

    canvas.drawPath(
      onda(0.55, 0.45, 0.40, 0.18, 0.75, 1.0),
      Paint()..color = const Color(0xFFDCE8FA),
    );
    canvas.drawPath(
      onda(0.42, 0.34, 0.36, 0.12, 0.58, 0.78),
      Paint()..color = const Color(0xFF3F72B8),
    );
    canvas.drawPath(
      onda(0.32, 0.25, 0.28, 0.08, 0.42, 0.52),
      Paint()..color = const Color(0xFF0A2F6E),
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
