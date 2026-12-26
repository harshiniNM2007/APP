import 'package:flutter/material.dart';

import '../data/med_cabinet_store.dart';
import '../features/add_medicine/add_medicine_sheet.dart';
import '../features/add_medicine/medicine_form_screen.dart';
import '../features/alerts/alerts_disposal_screen.dart';
import '../features/first_aid/first_aid_screen.dart';
import '../features/home/home_screen.dart';
import '../features/inventory/inventory_screen.dart';
import '../features/settings/settings_screen.dart';
import 'app_routes.dart';

/// Main Material 3 navigation shell connecting Home, Medicines, Add Medicine, First Aid, Alerts, and Settings.
class AppShell extends StatefulWidget {
  const AppShell({super.key});

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  int _selectedIndex = AppRoutes.tabHome;
  int _alertsInitialSection = 0;
  int _alertsRequestCounter = 0;
  InventoryFilter _inventoryInitialFilter = InventoryFilter.all;
  int _inventoryRequestCounter = 0;

  void _navigateToTab(
    int index, {
    int alertsSection = 0,
    InventoryFilter inventoryFilter = InventoryFilter.all,
  }) {
    setState(() {
      _selectedIndex = index;
      if (index == AppRoutes.tabAlerts) {
        _alertsInitialSection = alertsSection;
        _alertsRequestCounter++;
      } else if (index == AppRoutes.tabMedicines) {
        _inventoryInitialFilter = inventoryFilter;
        _inventoryRequestCounter++;
      }
    });
  }

  Future<void> _openAddSheet({bool startOnManual = false}) async {
    if (startOnManual) {
      await Navigator.of(context).push<MedicineFormResult>(
        MaterialPageRoute<MedicineFormResult>(
          builder: (BuildContext routeContext) => const MedicineFormScreen(),
        ),
      );
      return;
    }
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (BuildContext sheetContext) => const AddMedicineSheet(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final MedCabinetStore store = MedCabinetScope.of(context);
    final int alertCount = store.urgentAlertCount;

    final List<Widget> screens = <Widget>[
      HomeScreen(
        onOpenTab: _navigateToTab,
        onOpenAddSheet: _openAddSheet,
      ),
      InventoryScreen(
        key: ValueKey<String>(
          'inv_${_inventoryInitialFilter.name}_$_inventoryRequestCounter',
        ),
        initialFilter: _inventoryInitialFilter,
        onOpenAddSheet: () => _openAddSheet(startOnManual: true),
      ),
      const FirstAidScreen(),
      AlertsDisposalScreen(
        key: ValueKey<String>('alerts_${_alertsInitialSection}_$_alertsRequestCounter'),
        initialSection: _alertsInitialSection,
        onOpenFirstAid: () => _navigateToTab(AppRoutes.tabFirstAid),
      ),
      SettingsScreen(
        onReturnHome: () => _navigateToTab(AppRoutes.tabHome),
      ),
    ];

    return Scaffold(
      body: IndexedStack(
        index: _selectedIndex,
        children: screens,
      ),
      floatingActionButton: _selectedIndex == AppRoutes.tabSettings
          ? null
          : FloatingActionButton.extended(
              onPressed: _openAddSheet,
              tooltip: 'Add or scan a medicine',
              icon: const Icon(Icons.add_circle_outline),
              label: const Text('Add Med'),
            ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: (int index) => _navigateToTab(index),
        destinations: <NavigationDestination>[
          const NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home),
            label: 'Home',
          ),
          const NavigationDestination(
            icon: Icon(Icons.medication_outlined),
            selectedIcon: Icon(Icons.medication),
            label: 'Medicines',
          ),
          const NavigationDestination(
            icon: Icon(Icons.medical_services_outlined),
            selectedIcon: Icon(Icons.medical_services),
            label: 'First Aid',
          ),
          NavigationDestination(
            icon: Badge(
              isLabelVisible: alertCount > 0,
              label: Text('$alertCount'),
              child: const Icon(Icons.notifications_outlined),
            ),
            selectedIcon: Badge(
              isLabelVisible: alertCount > 0,
              label: Text('$alertCount'),
              child: const Icon(Icons.notifications),
            ),
            label: 'Alerts',
          ),
          const NavigationDestination(
            icon: Icon(Icons.settings_outlined),
            selectedIcon: Icon(Icons.settings),
            label: 'Settings',
          ),
        ],
      ),
    );
  }
}
