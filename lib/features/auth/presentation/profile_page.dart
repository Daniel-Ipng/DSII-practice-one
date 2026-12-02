import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/app_components.dart';
import '../../asistencia/presentation/asistencia_providers.dart';
import '../domain/perfil.dart';
import 'auth_providers.dart';

class ProfilePage extends ConsumerWidget {
  const ProfilePage({super.key, required this.perfil});

  final Perfil perfil;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = Supabase.instance.client.auth.currentUser;
    final auth = ref.watch(authControllerProvider.notifier);
    final esAdmin = perfil.esAdmin;
    final nombre = '${perfil.nombres} ${perfil.apellidos}'.trim();
    final googleVinculado = auth.tieneGoogleVinculado;

    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(title: const Text('Mi perfil')),
      body: AppWindowBackground(
        imagePath: 'assets/fondos/fondo2.jpg',
        overlayOpacity: .88,
        child: SafeArea(
          top: false,
          child: LayoutBuilder(
            builder: (context, constraints) => ListView(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
              children: [
                Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 600),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _IdentityHeader(
                          nombre: nombre.isEmpty ? 'Usuario' : nombre,
                          rol: esAdmin ? 'Administrador' : 'Estudiante',
                          fotoUrl: perfil.fotoUrl,
                          codigo: perfil.codigo,
                        ),
                        const SizedBox(height: 24),
                        if (esAdmin)
                          const _AdminOverview()
                        else
                          const _StudentOverview(),
                        const SizedBox(height: 24),
                        const SectionHeader(
                          title: 'Datos de la cuenta',
                          subtitle: 'Información asociada a tu acceso.',
                        ),
                        const SizedBox(height: 12),
                        AppCard(
                          padding: EdgeInsets.zero,
                          child: Column(
                            children: [
                              _InfoRow(
                                icon: Icons.person_outline_rounded,
                                label: 'Nombre completo',
                                value: nombre.isEmpty ? 'Sin nombre' : nombre,
                              ),
                              const Divider(height: 1, indent: 56),
                              _InfoRow(
                                icon: esAdmin
                                    ? Icons.admin_panel_settings_outlined
                                    : Icons.badge_outlined,
                                label: esAdmin
                                    ? 'Rol de acceso'
                                    : 'Código universitario',
                                value: esAdmin
                                    ? 'Administrador'
                                    : perfil.codigo ?? 'No disponible',
                                copyValue: esAdmin ? null : perfil.codigo,
                              ),
                              const Divider(height: 1, indent: 56),
                              _InfoRow(
                                icon: Icons.mail_outline_rounded,
                                label: 'Correo de acceso',
                                value: user?.email ?? 'No disponible',
                                copyValue: user?.email,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 24),
                        const SectionHeader(
                          title: 'Métodos de acceso',
                          subtitle: 'Administra cómo inicias sesión.',
                        ),
                        const SizedBox(height: 12),
                        AppCard(
                          child: Row(
                            children: [
                              Container(
                                width: 42,
                                height: 42,
                                decoration: BoxDecoration(
                                  color: googleVinculado
                                      ? const Color(0xFFEAF5F1)
                                      : AppColors.softBlue,
                                  borderRadius: BorderRadius.circular(13),
                                ),
                                child: Icon(
                                  Icons.g_mobiledata_rounded,
                                  size: 30,
                                  color: googleVinculado
                                      ? AppColors.success
                                      : AppColors.primary,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Text(
                                      'Google institucional',
                                      style: AppTextStyles.body,
                                    ),
                                    const SizedBox(height: 3),
                                    Text(
                                      googleVinculado
                                          ? 'Cuenta vinculada'
                                          : 'Acceso todavía no vinculado',
                                      style: AppTextStyles.secondary,
                                    ),
                                  ],
                                ),
                              ),
                              if (googleVinculado)
                                const Icon(
                                  Icons.check_circle_rounded,
                                  color: AppColors.success,
                                  size: 21,
                                )
                              else
                                TextButton(
                                  onPressed: () =>
                                      _vincularGoogle(context, ref),
                                  child: const Text('Vincular'),
                                ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 28),
                        OutlinedButton.icon(
                          onPressed: () => _cerrarSesion(context, ref),
                          icon: const Icon(Icons.logout_rounded),
                          label: const Text('Cerrar sesión'),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppColors.error,
                            side: const BorderSide(color: AppColors.border),
                            padding: const EdgeInsets.symmetric(vertical: 14),
                          ),
                        ),
                        const SizedBox(height: 16),
                        Center(
                          child: Text(
                            'AsisteUNSAAC · ${esAdmin ? 'Administración' : 'Comunidad estudiantil'}',
                            textAlign: TextAlign.center,
                            style: AppTextStyles.secondary,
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
      ),
    );
  }

  Future<void> _vincularGoogle(BuildContext context, WidgetRef ref) async {
    try {
      await ref.read(authControllerProvider.notifier).vincularGoogle();
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Completa la vinculación con tu cuenta institucional.',
            ),
          ),
        );
      }
    } catch (error) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('No se pudo vincular Google: $error')),
        );
      }
    }
  }

  Future<void> _cerrarSesion(BuildContext context, WidgetRef ref) async {
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('¿Cerrar sesión?'),
        content: const Text('Tendrás que volver a iniciar sesión para entrar.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Cerrar sesión'),
          ),
        ],
      ),
    );
    if (confirmar == true) {
      await ref.read(authControllerProvider.notifier).logout();
    }
  }
}

class _IdentityHeader extends StatelessWidget {
  const _IdentityHeader({
    required this.nombre,
    required this.rol,
    required this.fotoUrl,
    required this.codigo,
  });

  final String nombre;
  final String rol;
  final String? fotoUrl;
  final String? codigo;

  @override
  Widget build(BuildContext context) {
    final iniciales = nombre
        .split(RegExp(r'\s+'))
        .where((parte) => parte.isNotEmpty)
        .take(2)
        .map((parte) => parte[0].toUpperCase())
        .join();
    return AppCard(
      padding: const EdgeInsets.all(20),
      child: Row(
        children: [
          Container(
            width: 72,
            height: 72,
            padding: const EdgeInsets.all(3),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: AppColors.softBlue, width: 2),
            ),
            child: ClipOval(
              child: fotoUrl == null || fotoUrl!.isEmpty
                  ? _InitialAvatar(initiales: iniciales)
                  : Image.network(
                      fotoUrl!,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) =>
                          _InitialAvatar(initiales: iniciales),
                    ),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  nombre,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.sectionTitle,
                ),
                const SizedBox(height: 7),
                Wrap(
                  spacing: 7,
                  runSpacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    _RoleBadge(label: rol),
                    if (codigo != null && codigo!.isNotEmpty)
                      Text(codigo!, style: AppTextStyles.secondary),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _InitialAvatar extends StatelessWidget {
  const _InitialAvatar({required this.initiales});
  final String initiales;

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: AppColors.softBlue,
    child: Center(
      child: Text(
        initiales.isEmpty ? 'A' : initiales,
        style: const TextStyle(
          color: AppColors.primary,
          fontSize: 24,
          fontWeight: FontWeight.w700,
        ),
      ),
    ),
  );
}

class _RoleBadge extends StatelessWidget {
  const _RoleBadge({required this.label});
  final String label;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: AppColors.softBlue,
      borderRadius: BorderRadius.circular(20),
    ),
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      child: Text(
        label,
        style: const TextStyle(
          color: AppColors.primary,
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
      ),
    ),
  );
}

class _StudentOverview extends ConsumerWidget {
  const _StudentOverview();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(misAsistenciasProvider);
    return data.when(
      loading: () => const LinearProgressIndicator(),
      error: (_, _) => const SizedBox.shrink(),
      data: (asistencias) {
        final validadas = asistencias
            .where((asistencia) => asistencia.estado == 'validada')
            .toList();
        final horas = validadas.fold<double>(
          0,
          (total, asistencia) => total + (asistencia.charla?.horas ?? 0),
        );
        final pendientes = asistencias
            .where((asistencia) => asistencia.estado == 'pendiente')
            .length;
        return _OverviewCard(
          titulo: 'Tu participación',
          items: [
            _OverviewItem(
              icono: Icons.schedule_outlined,
              valor: '${_numero(horas)} h',
              etiqueta: 'Horas reconocidas',
            ),
            _OverviewItem(
              icono: Icons.event_available_outlined,
              valor: '${validadas.length}',
              etiqueta: 'Charlas asistidas',
            ),
            _OverviewItem(
              icono: Icons.pending_actions_outlined,
              valor: '$pendientes',
              etiqueta: 'Por validar',
            ),
          ],
        );
      },
    );
  }
}

class _AdminOverview extends ConsumerWidget {
  const _AdminOverview();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(adminStatsProvider);
    return data.when(
      loading: () => const LinearProgressIndicator(),
      error: (_, _) => const SizedBox.shrink(),
      data: (stats) => _OverviewCard(
        titulo: 'Resumen de gestión',
        items: [
          _OverviewItem(
            icono: Icons.event_outlined,
            valor: '${stats.totalCharlas}',
            etiqueta: 'Charlas',
          ),
          _OverviewItem(
            icono: Icons.groups_outlined,
            valor: '${stats.totalEstudiantes}',
            etiqueta: 'Estudiantes',
          ),
          _OverviewItem(
            icono: Icons.fact_check_outlined,
            valor: '${stats.pendientes}',
            etiqueta: 'Por revisar',
          ),
        ],
      ),
    );
  }
}

class _OverviewCard extends StatelessWidget {
  const _OverviewCard({required this.titulo, required this.items});
  final String titulo;
  final List<_OverviewItem> items;

  @override
  Widget build(BuildContext context) => AppCard(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(titulo, style: AppTextStyles.sectionTitle),
        const SizedBox(height: 16),
        Row(
          children: [
            for (var i = 0; i < items.length; i++) ...[
              if (i > 0) const SizedBox(width: 8),
              Expanded(child: items[i]),
            ],
          ],
        ),
      ],
    ),
  );
}

class _OverviewItem extends StatelessWidget {
  const _OverviewItem({
    required this.icono,
    required this.valor,
    required this.etiqueta,
  });
  final IconData icono;
  final String valor;
  final String etiqueta;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Icon(icono, color: AppColors.secondary, size: 19),
      const SizedBox(height: 9),
      Text(
        valor,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(
          color: AppColors.textPrimary,
          fontSize: 20,
          fontWeight: FontWeight.w700,
        ),
      ),
      const SizedBox(height: 3),
      Text(
        etiqueta,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        style: AppTextStyles.secondary,
      ),
    ],
  );
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({
    required this.icon,
    required this.label,
    required this.value,
    this.copyValue,
  });

  final IconData icon;
  final String label;
  final String value;
  final String? copyValue;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
    child: Row(
      children: [
        Icon(icon, color: AppColors.textSecondary, size: 20),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: AppTextStyles.secondary),
              const SizedBox(height: 3),
              SelectableText(value, style: AppTextStyles.body),
            ],
          ),
        ),
        if (copyValue != null && copyValue!.isNotEmpty)
          IconButton(
            tooltip: 'Copiar',
            visualDensity: VisualDensity.compact,
            onPressed: () async {
              await Clipboard.setData(ClipboardData(text: copyValue!));
              if (context.mounted) {
                ScaffoldMessenger.of(context)
                    .showSnackBar(SnackBar(content: Text('$label copiado')));
              }
            },
            icon: const Icon(Icons.copy_rounded, size: 18),
          ),
      ],
    ),
  );
}

String _numero(double valor) =>
    valor % 1 == 0 ? valor.toInt().toString() : valor.toStringAsFixed(1);
