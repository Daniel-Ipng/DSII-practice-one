import 'package:flutter/material.dart';

import '../../core/widgets/app_components.dart';
import '../asistencia/presentation/generar_qr_page.dart';
import '../asistencia/presentation/lista_asistentes_page.dart';
import '../charlas/presentation/admin_charlas_page.dart';
import 'admin_panel_page.dart';

class AdminShell extends StatefulWidget {
  const AdminShell({super.key});

  @override
  State<AdminShell> createState() => _AdminShellState();
}

class _AdminShellState extends State<AdminShell> {
  int _i = 0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _i,
        children: [
          AdminPanelPage(onIrA: (i) => setState(() => _i = i)),
          const AdminCharlasPage(),
          GenerarQrPage(isActive: _i == 2),
          const ListaAsistentesPage(),
        ],
      ),
      bottomNavigationBar: AppBottomNavigation(
        selectedIndex: _i,
        onDestinationSelected: (i) => setState(() => _i = i),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.dashboard_outlined),
            selectedIcon: Icon(Icons.dashboard),
            label: 'Panel',
          ),
          NavigationDestination(
            icon: Icon(Icons.event_outlined),
            selectedIcon: Icon(Icons.event),
            label: 'Charlas',
          ),
          NavigationDestination(
            icon: Icon(Icons.qr_code_2_outlined),
            selectedIcon: Icon(Icons.qr_code_2),
            label: 'Generar QR',
          ),
          NavigationDestination(
            icon: Icon(Icons.groups_outlined),
            selectedIcon: Icon(Icons.groups),
            label: 'Asistentes',
          ),
        ],
      ),
    );
  }
}
