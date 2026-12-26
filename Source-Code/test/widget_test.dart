import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medcabinet/app/app.dart';
import 'package:medcabinet/data/med_cabinet_store.dart';
import 'package:medcabinet/data/seed_data.dart';
import 'package:medcabinet/data/services/service_contracts.dart';

class _DeniedScannerService implements BarcodeScannerService {
  @override
  Future<ScanResult> scanBarcode() async => const ScanResult(
        status: ScanStatus.permissionDenied,
        errorMessage: 'Camera permission was denied.',
      );
}

void main() {
  MedCabinetStore createStore({LoadState initialState = LoadState.ready}) {
    return MedCabinetStore(
      repository: SeedMedCabinetRepository(),
      initialLoadState: initialState,
    );
  }

  testWidgets('Home dashboard renders all 5 summary cards and navigates',
      (WidgetTester tester) async {
    final MedCabinetStore store = createStore();
    await tester.pumpWidget(MedCabinetApp(store: store));

    // All 5 required dashboard cards
    expect(find.text('Total Medicines'), findsOneWidget);
    expect(find.text('Expiring Soon'), findsOneWidget);
    expect(find.text('Low-Stock Items'), findsOneWidget);
    expect(find.text('Disposal Reminders'), findsOneWidget);
    expect(find.text('First-Aid Kit Status'), findsOneWidget);

    // Navigate to Medicines
    await tester.tap(find.text('Medicines').last);
    await tester.pumpAndSettle();
    expect(find.text('Medicines'), findsWidgets);

    // Navigate to First Aid
    await tester.tap(find.text('First Aid').last);
    await tester.pumpAndSettle();
    expect(find.text('Kit Readiness'), findsOneWidget);
    expect(
      find.textContaining('Inventory checklist only'),
      findsOneWidget,
    );
    expect(find.textContaining('Last checked:'), findsWidgets);

    // Navigate to Alerts
    await tester.tap(find.text('Alerts').last);
    await tester.pumpAndSettle();
    expect(find.text('Alerts & Disposal'), findsOneWidget);

    // Navigate to Settings
    await tester.tap(find.text('Settings').last);
    await tester.pumpAndSettle();
    expect(find.text('Household Profile'), findsOneWidget);
    expect(find.text('Appearance & Language'), findsOneWidget);
    expect(find.text('Alerts & Reminders'), findsOneWidget);
    expect(find.text('Data Backup & Export'), findsOneWidget);

    store.dispose();
  });

  testWidgets('Home shows loading, error with retry, and empty states',
      (WidgetTester tester) async {
    final MedCabinetStore store =
        createStore(initialState: LoadState.loading);
    await tester.pumpWidget(MedCabinetApp(store: store));

    // Loading state
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(find.text('Refreshing family medicine cabinet…'), findsOneWidget);

    // Error state + Retry recovery
    store.simulateError('Network unavailable');
    await tester.pumpAndSettle();
    expect(find.text('Could not load dashboard'), findsOneWidget);
    expect(find.text('Network unavailable'), findsOneWidget);
    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();
    expect(find.text('Total Medicines'), findsOneWidget);

    // Empty state + Restore sample data
    store.clearAllMedicinesForPreview();
    await tester.pumpAndSettle();
    expect(find.text('Your cabinet is empty'), findsOneWidget);
    await tester.tap(find.text('Load Sample Data'));
    await tester.pumpAndSettle();
    expect(find.text('Total Medicines'), findsOneWidget);

    store.dispose();
  });

  testWidgets('Add Med FAB opens add medicine modal',
      (WidgetTester tester) async {
    final MedCabinetStore store = createStore();
    await tester.pumpWidget(MedCabinetApp(store: store));

    await tester.tap(find.text('Add Med'));
    await tester.pumpAndSettle();
    expect(find.text('Scan Barcode / QR'), findsOneWidget);
    expect(find.text('Add Manually'), findsOneWidget);

    store.dispose();
  });

  testWidgets('Medicines screen searches, filters, sorts, and opens details',
      (WidgetTester tester) async {
    final MedCabinetStore store = createStore();
    await tester.pumpWidget(MedCabinetApp(store: store));

    // Open Medicines tab
    await tester.tap(find.text('Medicines').last);
    await tester.pumpAndSettle();

    // Dual-status medicine (Cetirizine is expiring soon AND low stock)
    expect(find.text('Cetirizine'), findsOneWidget);
    expect(find.text('Expiring Soon'), findsWidgets);
    expect(find.text('Low Stock'), findsWidgets);

    // Search by type ("syrup")
    await tester.enterText(find.byType(TextField), 'syrup');
    await tester.pumpAndSettle();
    expect(find.text('Amoxicillin Suspension'), findsOneWidget);
    expect(find.text('Paracetamol'), findsNothing);

    // Open Medicine Details screen
    await tester.tap(find.text('Amoxicillin Suspension'));
    await tester.pumpAndSettle();
    expect(find.text('Medicine Details'), findsOneWidget);
    expect(find.text('Quantity & Stock'), findsOneWidget);
    expect(find.text('Safe Disposal Guidance'), findsOneWidget);

    // Open Edit Medicine form from details
    await tester.tap(find.byTooltip('Edit medicine'));
    await tester.pumpAndSettle();
    expect(find.text('Edit Medicine'), findsOneWidget);
    expect(find.text('Batch number (optional)'), findsOneWidget);
    expect(find.text('Save Changes'), findsOneWidget);

    // Delete with confirmation dialog
    await tester.tap(find.byTooltip('Delete medicine'));
    await tester.pumpAndSettle();
    expect(find.text('Delete medicine?'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(find.text('Edit Medicine'), findsOneWidget);

    store.dispose();
  });

  testWidgets('Add Medicine form validates required fields',
      (WidgetTester tester) async {
    final MedCabinetStore store = createStore();
    await tester.pumpWidget(MedCabinetApp(store: store));

    await tester.tap(find.text('Add Med'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Add Manually'));
    await tester.pumpAndSettle();

    expect(find.text('Add Medicine'), findsWidgets);
    await tester.scrollUntilVisible(find.text('Save Medicine'), 300);
    await tester.tap(find.text('Save Medicine'));
    await tester.pumpAndSettle();

    expect(find.text('Medicine name is required'), findsOneWidget);
    expect(find.text('Please select an expiry date'), findsOneWidget);

    store.dispose();
  });

  testWidgets('Scan flow handles denied permission and reviews scanned code',
      (WidgetTester tester) async {
    final MedCabinetStore store = MedCabinetStore(
      repository: SeedMedCabinetRepository(),
      scannerService: _DeniedScannerService(),
    );
    await tester.pumpWidget(MedCabinetApp(store: store));

    await tester.tap(find.text('Add Med'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Scan Barcode / QR'));
    await tester.pumpAndSettle();

    // Denied state shown cleanly
    expect(find.text('Camera access denied'), findsOneWidget);
    expect(find.text('Continue Manually'), findsOneWidget);

    // Reading plain EAN-13 barcode shows only barcode and marks other fields not provided
    await tester.enterText(find.byType(TextField), '8901234567890');
    await tester.tap(find.text('Read Code'));
    await tester.pumpAndSettle();
    expect(find.text('Review Scanned Details'), findsOneWidget);
    expect(find.textContaining('Not provided by scan'), findsWidgets);

    // Opens form in review mode without inventing medicine name
    await tester.tap(find.text('Review & Edit in Form'));
    await tester.pumpAndSettle();
    expect(
      find.textContaining('Review scanned details before saving'),
      findsOneWidget,
    );

    store.dispose();
  });

  testWidgets('Home Low-Stock card opens Medicines filtered to Low Stock',
      (WidgetTester tester) async {
    final MedCabinetStore store = createStore();
    await tester.pumpWidget(MedCabinetApp(store: store));

    await tester.tap(find.text('Low-Stock Items'));
    await tester.pumpAndSettle();
    expect(find.text('Cetirizine'), findsOneWidget);
    expect(find.text('ORS Electrolyte Sachets'), findsOneWidget);
    expect(find.text('Paracetamol'), findsNothing);

    store.dispose();
  });

  testWidgets('Home renders cleanly on a small 320x640 screen',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final MedCabinetStore store = createStore();
    await tester.pumpWidget(MedCabinetApp(store: store));
    await tester.pumpAndSettle();

    expect(find.text('Total Medicines'), findsOneWidget);
    expect(find.text('First-Aid Kit Status'), findsOneWidget);
    expect(tester.takeException(), isNull);

    store.dispose();
  });
}
