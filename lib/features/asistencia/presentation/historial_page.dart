import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:printing/printing.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/app_components.dart';
import '../../../core/widgets/page_widgets.dart';
import '../../../shared/widgets/charla_widgets.dart';
import '../../auth/domain/perfil.dart';
import '../../auth/presentation/auth_providers.dart';
import '../data/certificate_service.dart';
import '../domain/asistencia.dart';
import 'asistencia_providers.dart';
import 'comprobante_page.dart';

class HistorialPage extends ConsumerWidget {
  const HistorialPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final asist = ref.watch(misAsistenciasProvider);
    final perfil = ref.watch(authControllerProvider).value;
    final lista = asist.value ?? const <Asistencia>[];
    final validadas = lista.where((a) => a.estado == 'validada').toList();
    final guardadasOffline = lista
        .where((a) => a.id.startsWith('local_'))
        .length;
    final horas = validadas.fold<double>(
      0,
      (s, a) => s + (a.charla?.horas ?? 0),
    );

    return Scaffold(
      body: RefreshIndicator(
        onRefresh: () async => ref.invalidate(misAsistenciasProvider),
        child: ListView(
          padding: const EdgeInsets.only(bottom: 28),
          children: [
            GradientHeader(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Expanded(
                        child: Text(
                          'Mi historial',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 24,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      CircleIconButton(
                        icon: Icons.attach_file_rounded,
                        tooltip: 'Cargar comprobante',
                        color: Colors.white,
                        background: Colors.white.withValues(alpha: 0.16),
                        onPressed: () => Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => const ComprobantePage(),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Tus charlas, horas y certificados',
                    style: TextStyle(color: Colors.white70, fontSize: 13),
                  ),
                  const SizedBox(height: 20),
                  Row(
                    children: [
                      Expanded(
                        child: _Metrica(
                          icon: Icons.schedule,
                          etiqueta: 'Horas acumuladas',
                          valor: formatoHoras(horas),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _Metrica(
                          icon: Icons.verified_outlined,
                          etiqueta: 'Charlas validadas',
                          valor: '${validadas.length}',
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            if (guardadasOffline > 0)
              _seccion(
                AppCard(
                  padding: const EdgeInsets.all(12),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.cloud_off_outlined,
                        color: AppColors.warning,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          '$guardadasOffline asistencias guardadas en este dispositivo y pendientes de sincronización.',
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ...asist.when<List<Widget>>(
              loading: () => [
                _seccion(
                  const Padding(
                    padding: EdgeInsets.all(40),
                    child: Center(child: CircularProgressIndicator()),
                  ),
                ),
              ],
              error: (_, _) => [
                _seccion(
                  Center(
                    child: TextButton(
                      onPressed: () => ref.invalidate(misAsistenciasProvider),
                      child: const Text('No se pudo cargar. Reintentar'),
                    ),
                  ),
                ),
              ],
              data: (items) => items.isEmpty
                  ? [
                      _seccion(
                        const EmptyState(
                          icon: Icons.history_rounded,
                          titulo: 'Aún no tienes asistencias',
                          mensaje: 'Escanea el QR de una charla para registrarla aquí.',
                        ),
                      ),
                    ]
                  : [
                      _seccion(
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            for (final a in items)
                              _AsistenciaTile(
                                asistencia: a,
                                onCertificado: perfil == null
                                    ? null
                                    : () => _descargarCertificado(
                                        context,
                                        perfil,
                                        a,
                                      ),
                              ),
                          ],
                        ),
                      ),
                    ],
            ),
          ],
        ),
      ),
    );
  }
}

Widget _seccion(Widget child) {
  return Center(
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 720),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 18, 16, 0),
        child: child,
      ),
    ),
  );
}

Future<void> _descargarCertificado(
  BuildContext context,
  Perfil perfil,
  Asistencia asistencia,
) async {
  try {
    final bytes = await CertificateService.generar(
      estudiante: perfil,
      asistencia: asistencia,
    );
    final charla = asistencia.charla!;
    final nombreSeguro = charla.titulo
        .trim()
        .replaceAll(RegExp(r'[^a-zA-Z0-9]+'), '_')
        .replaceAll(RegExp(r'^_|_$'), '');
    await Printing.sharePdf(
      bytes: bytes,
      filename:
          'certificado_${nombreSeguro.isEmpty ? 'charla' : nombreSeguro}.pdf',
    );
  } catch (error) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('No se pudo generar el certificado: $error')),
      );
    }
  }
}

String _horasReconocidas(String estado, double? horas) {
  if (estado == 'validada') {
    return 'Horas reconocidas: ${formatoHoras(horas ?? 0)}';
  }
  return estado == 'rechazada'
      ? 'Horas no reconocidas'
      : 'Pendiente de validación';
}

class _Metrica extends StatelessWidget {
  const _Metrica({
    required this.icon,
    required this.etiqueta,
    required this.valor,
  });

  final IconData icon;
  final String etiqueta;
  final String valor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.white.withValues(alpha: 0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: Colors.white, size: 22),
          const SizedBox(height: 10),
          Text(
            etiqueta,
            style: const TextStyle(color: Colors.white70, fontSize: 13),
          ),
          const SizedBox(height: 2),
          Text(
            valor,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 26,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}

class _AsistenciaTile extends StatelessWidget {
  const _AsistenciaTile({required this.asistencia, this.onCertificado});

  final Asistencia asistencia;
  final VoidCallback? onCertificado;

  @override
  Widget build(BuildContext context) {
    final a = asistencia;
    final charla = a.charla;
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        boxShadow: kSombraSuave,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AreaAvatar(area: charla?.area ?? '', size: 44),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  charla?.titulo ?? 'Charla',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 15,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              EstadoBadge(a.estado),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              InfoPill(
                icon: Icons.event_outlined,
                texto: '${charla?.fechaCorta ?? ''} • ${charla?.hora ?? ''}',
              ),
              InfoPill(
                icon: a.metodo == 'qr'
                    ? Icons.qr_code_2_rounded
                    : Icons.attach_file_rounded,
                texto: a.metodo == 'qr' ? 'Código QR' : 'Comprobante',
              ),
              InfoPill(
                icon: Icons.schedule,
                texto: _horasReconocidas(a.estado, charla?.horas),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: Text(
                  'Registrada: ${fechaHora(a.registradaEn)}',
                  style: AppTextStyles.secondary,
                ),
              ),
              if (onCertificado != null && a.estado == 'validada')
                TextButton.icon(
                  onPressed: onCertificado,
                  icon: const Icon(Icons.workspace_premium_outlined, size: 18),
                  label: const Text('Certificado'),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
