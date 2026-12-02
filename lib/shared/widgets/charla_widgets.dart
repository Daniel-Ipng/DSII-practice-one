import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../features/charlas/domain/charla.dart';

(Color, IconData) estiloArea(String area) {
  switch (area.toLowerCase()) {
    case 'ia':
      return (const Color(0xFF6C4DD6), Icons.psychology);
    case 'software':
      return (const Color(0xFF1E88E5), Icons.code);
    case 'seguridad':
      return (const Color(0xFF2E7D32), Icons.shield);
    case 'datos':
      return (const Color(0xFFEF6C00), Icons.bar_chart);
    case 'redes':
      return (const Color(0xFF00897B), Icons.cloud);
    case 'gráfica':
    case 'grafica':
      return (const Color(0xFFD81B60), Icons.view_in_ar);
    default:
      return (AppColors.azulMarca, Icons.school);
  }
}

class AreaAvatar extends StatelessWidget {
  final String area;
  final double size;
  const AreaAvatar({super.key, required this.area, this.size = 48});

  @override
  Widget build(BuildContext context) {
    final (color, icono) = estiloArea(area);
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Icon(icono, color: color, size: size * 0.55),
    );
  }
}

class EstadoBadge extends StatelessWidget {
  final String estado;
  const EstadoBadge(this.estado, {super.key});

  @override
  Widget build(BuildContext context) {
    final (color, texto) = switch (estado) {
      'validada' => (AppColors.verde, 'Validada'),
      'rechazada' => (AppColors.rojo, 'Rechazada'),
      _ => (AppColors.naranja, 'Pendiente'),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        texto,
        style: TextStyle(
          color: color,
          fontSize: 12,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class CharlaTile extends StatelessWidget {
  final Charla charla;
  final Widget? trailing;
  final VoidCallback? onTap;
  const CharlaTile({
    super.key,
    required this.charla,
    this.trailing,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 0,
      color: Colors.white,
      margin: const EdgeInsets.only(bottom: 10),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              AreaAvatar(area: charla.area),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      charla.titulo,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 15,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        const Icon(
                          Icons.event,
                          size: 14,
                          color: AppColors.gris,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          '${charla.fechaCorta} • ${charla.hora}',
                          style: const TextStyle(
                            fontSize: 12.5,
                            color: AppColors.gris,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              trailing ??
                  const Icon(Icons.chevron_right, color: AppColors.gris),
            ],
          ),
        ),
      ),
    );
  }
}

class StatCard extends StatelessWidget {
  final IconData icono;
  final Color color;
  final String etiqueta;
  final String valor;
  const StatCard({
    super.key,
    required this.icono,
    required this.color,
    required this.etiqueta,
    required this.valor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icono, color: color, size: 30),
          const SizedBox(height: 6),
          Text(
            etiqueta,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 12, color: AppColors.gris),
          ),
          const SizedBox(height: 2),
          Text(
            valor,
            style: const TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.w800,
              color: AppColors.azulOscuro,
            ),
          ),
        ],
      ),
    );
  }
}
