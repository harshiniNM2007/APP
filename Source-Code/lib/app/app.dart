import 'package:flutter/material.dart';

import '../core/theme/app_theme.dart';
import '../data/med_cabinet_store.dart';
import '../data/seed_data.dart';
import 'app_shell.dart';

/// Root MedCabinet application widget.
class MedCabinetApp extends StatefulWidget {
  const MedCabinetApp({super.key, this.store});

  /// Optional injected store for tests or alternative repositories.
  final MedCabinetStore? store;

  @override
  State<MedCabinetApp> createState() => _MedCabinetAppState();
}

class _MedCabinetAppState extends State<MedCabinetApp> {
  late final MedCabinetStore _store;
  late final bool _ownsStore;

  @override
  void initState() {
    super.initState();
    if (widget.store != null) {
      _store = widget.store!;
      _ownsStore = false;
    } else {
      _store = MedCabinetStore(repository: SeedMedCabinetRepository());
      _ownsStore = true;
    }
  }

  @override
  void dispose() {
    if (_ownsStore) {
      _store.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MedCabinetScope(
      store: _store,
      child: ListenableBuilder(
        listenable: _store,
        builder: (BuildContext context, Widget? _) {
          return MaterialApp(
            title: 'MedCabinet',
            debugShowCheckedModeBanner: false,
            theme: AppTheme.light,
            darkTheme: AppTheme.dark,
            themeMode: _store.themeMode,
            home: const AppShell(),
          );
        },
      ),
    );
  }
}
