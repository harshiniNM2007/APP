import 'package:flutter/material.dart';

import '../../core/theme/app_spacing.dart';
import '../../core/widgets/app_card.dart';
import 'medicine_form_screen.dart';
import 'scan_medicine_screen.dart';

/// Accessible modal hub to choose Barcode Scan or opening the full Add Medicine form.
class AddMedicineSheet extends StatelessWidget {
  const AddMedicineSheet({super.key});

  Future<void> _openManualForm(BuildContext context) async {
    final NavigatorState navigator = Navigator.of(context);
    navigator.pop();
    await navigator.push<MedicineFormResult>(
      MaterialPageRoute<MedicineFormResult>(
        builder: (BuildContext routeContext) => const MedicineFormScreen(),
      ),
    );
  }

  Future<void> _openScanner(BuildContext context) async {
    final NavigatorState navigator = Navigator.of(context);
    navigator.pop();
    await navigator.push<void>(
      MaterialPageRoute<void>(
        builder: (BuildContext routeContext) => const ScanMedicineScreen(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final TextTheme textTheme = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        0,
        AppSpacing.lg,
        AppSpacing.xl,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Text('Add Medicine', style: textTheme.headlineSmall),
          const SizedBox(height: AppSpacing.xs),
          Text(
            'Scan the pack barcode or open the full manual entry form.',
            style: textTheme.bodyMedium,
          ),
          const SizedBox(height: AppSpacing.lg),
          AppCard(
            onTap: () => _openScanner(context),
            child: Row(
              children: <Widget>[
                const Icon(Icons.qr_code_scanner, size: 32),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text('Scan Barcode / QR', style: textTheme.titleMedium),
                      Text(
                        'Prefill only the details found on the package code and review before saving.',
                        style: textTheme.bodyMedium,
                      ),
                    ],
                  ),
                ),
                const Icon(Icons.chevron_right),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          AppCard(
            onTap: () => _openManualForm(context),
            child: Row(
              children: <Widget>[
                const Icon(Icons.edit_note, size: 32),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text('Add Manually', style: textTheme.titleMedium),
                      Text(
                        'Enter name, type, strength, quantity, expiry date, batch, and location.',
                        style: textTheme.bodyMedium,
                      ),
                    ],
                  ),
                ),
                const Icon(Icons.chevron_right),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
