import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/app_components.dart';

class WelcomePage extends StatelessWidget {
  const WelcomePage({
    super.key,
    required this.onIniciarSesion,
    required this.onRegistrarse,
  });
  final VoidCallback onIniciarSesion;
  final VoidCallback onRegistrarse;

  @override
  Widget build(BuildContext context) {
    final height = MediaQuery.sizeOf(context).height;
    return Scaffold(
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final compact = constraints.maxHeight < 650;
            return SingleChildScrollView(
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: constraints.maxHeight),
                child: Column(
                  children: [
                    ClipPath(
                      clipper: const CurvedBottomClipper(profundidad: 34),
                      child: Container(
                        height: (height * (compact ? .42 : .48)).clamp(
                          230,
                          390,
                        ),
                        width: double.infinity,
                        decoration: const BoxDecoration(
                          gradient: AppColors.gradientHeader,
                        ),
                        child: Stack(
                          children: [
                            const Positioned(
                              top: -55,
                              right: -45,
                              child: _Bubble(180),
                            ),
                            const Positioned(
                              bottom: 5,
                              left: -55,
                              child: _Bubble(150),
                            ),
                            Center(
                              child: Padding(
                                padding: const EdgeInsets.all(24),
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.all(12),
                                      decoration: const BoxDecoration(
                                        color: Colors.white,
                                        shape: BoxShape.circle,
                                      ),
                                      child: const EscudoUnsaac(size: 62),
                                    ),
                                    const SizedBox(height: 16),
                                    Text(
                                      'AsisteUNSAAC',
                                      style: Theme.of(context)
                                          .textTheme
                                          .headlineMedium
                                          ?.copyWith(
                                            color: Colors.white,
                                            fontWeight: FontWeight.w700,
                                          ),
                                    ),
                                    const SizedBox(height: 6),
                                    const Text(
                                      'Control de asistencia a charlas académicas',
                                      textAlign: TextAlign.center,
                                      style: TextStyle(
                                        color: Colors.white70,
                                        fontSize: 14,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(24, 12, 24, 24),
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 480),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              'Participa, aprende y crece',
                              textAlign: TextAlign.center,
                              style: Theme.of(context).textTheme.titleLarge
                                  ?.copyWith(
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.textPrimary,
                                  ),
                            ),
                            const SizedBox(height: 8),
                            const Text(
                              'Registra tu asistencia a las charlas académicas de forma rápida y segura.',
                              textAlign: TextAlign.center,
                              style: AppTextStyles.secondary,
                            ),
                            SizedBox(height: compact ? 20 : 36),
                            AppButton(
                              text: 'Iniciar sesión',
                              icon: Icons.login,
                              expanded: true,
                              onPressed: onIniciarSesion,
                            ),
                            const SizedBox(height: 10),
                            SizedBox(
                              width: double.infinity,
                              child: AppSecondaryButton(
                                text: 'Registrarse',
                                icon: Icons.person_add_alt_outlined,
                                onPressed: onRegistrarse,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _Bubble extends StatelessWidget {
  const _Bubble(this.size);
  final double size;
  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      color: Colors.white.withValues(alpha: .06),
    ),
  );
}
