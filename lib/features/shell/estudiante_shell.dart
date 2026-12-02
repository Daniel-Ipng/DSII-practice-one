import 'package:flutter/material.dart';

import '../asistencia/presentation/escanear_qr_page.dart';
import '../asistencia/presentation/comprobante_page.dart';
import '../asistencia/presentation/historial_page.dart';
import '../charlas/presentation/catalogo_page.dart';
import 'estudiante_inicio_page.dart';

class EstudianteShell extends StatefulWidget {
  const EstudianteShell({super.key});

  @override
  State<EstudianteShell> createState() => _EstudianteShellState();
}

class _EstudianteShellState extends State<EstudianteShell> {
  int _i = 0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _i,
        children: [
          EstudianteInicioPage(onIrA: (i) => setState(() => _i = i)),
          const CatalogoPage(),
          // La cámara solo se enciende en su pestaña
          _i == 2 ? const EscanearQrPage() : const SizedBox.shrink(),
          const ComprobantePage(),
          const HistorialPage(),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _i,
        onDestinationSelected: (i) => setState(() => _i = i),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home),
            label: 'Inicio',
          ),
          NavigationDestination(
            icon: Icon(Icons.event_outlined),
            selectedIcon: Icon(Icons.event),
            label: 'Charlas',
          ),
          NavigationDestination(
            icon: Icon(Icons.qr_code_scanner),
            label: 'Escanear',
          ),
          NavigationDestination(
            icon: Icon(Icons.attach_file),
            label: 'Comprobante',
          ),
          NavigationDestination(icon: Icon(Icons.history), label: 'Historial'),
        ],
      ),
    );
  }
}
