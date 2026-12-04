import 'package:flutter/material.dart';

import '../goal_calculator/goal_calculator_factory.dart';
import '../home/home_coordinator.dart';
import '../home/home_factory.dart';
import '../maintenance_vault/maintenance_vault_factory.dart';
import '../overlay_preview/overlay_preview_factory.dart';
import '../shift_log/shift_log_factory.dart';
import '../vehicle_setup/vehicle_setup_factory.dart';

/// Scaffold principal com BottomNavigationBar conectando todas as cenas do FINDRIVE.
///
/// As cenas são montadas uma única vez: trocar de aba não descarta o que o
/// motorista está editando. Os dados se atualizam pelos `DataEvents`.
class MainNavScaffold extends StatefulWidget {
  const MainNavScaffold({super.key, this.initialIndex = 0});

  final int initialIndex;

  @override
  State<MainNavScaffold> createState() => _MainNavScaffoldState();
}

class _MainNavScaffoldState extends State<MainNavScaffold> {
  late int _currentIndex;
  late final List<Widget> _pages;

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialIndex;

    final homeCoordinator = DefaultHomeCoordinator(
      onOpenGoalCalculator: (_) => _onSelectTab(1),
      onOpenShifts: (_) => _onSelectTab(2),
      onOpenMaintenanceVault: (_) => _onSelectTab(3),
      onOpenVehicleSetup: (_) => _onSelectTab(4),
      onOpenOverlay: (context) {
        Navigator.of(context).push(
          MaterialPageRoute<void>(builder: (_) => OverlayPreviewFactory.make()),
        );
      },
    );

    _pages = <Widget>[
      HomeFactory.make(coordinator: homeCoordinator),
      GoalCalculatorFactory.make(),
      ShiftLogFactory.make(),
      MaintenanceVaultFactory.make(),
      VehicleSetupFactory.make(),
    ];
  }

  void _onSelectTab(int index) {
    setState(() => _currentIndex = index);
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      body: IndexedStack(index: _currentIndex, children: _pages),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _currentIndex,
        onDestinationSelected: _onSelectTab,
        indicatorColor: colorScheme.primary,
        destinations: [
          NavigationDestination(
            icon: const Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home, color: colorScheme.onPrimary),
            label: 'Início',
          ),
          NavigationDestination(
            icon: const Icon(Icons.calculate_outlined),
            selectedIcon: Icon(Icons.calculate, color: colorScheme.onPrimary),
            label: 'Meta',
          ),
          NavigationDestination(
            icon: const Icon(Icons.schedule_outlined),
            selectedIcon: Icon(Icons.schedule, color: colorScheme.onPrimary),
            label: 'Turnos',
          ),
          NavigationDestination(
            icon: const Icon(Icons.shield_outlined),
            selectedIcon: Icon(Icons.shield, color: colorScheme.onPrimary),
            label: 'Manutenção',
          ),
          NavigationDestination(
            icon: const Icon(Icons.directions_car_outlined),
            selectedIcon: Icon(
              Icons.directions_car,
              color: colorScheme.onPrimary,
            ),
            label: 'Veículo',
          ),
        ],
      ),
    );
  }
}
