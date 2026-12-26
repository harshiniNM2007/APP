import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/utils/date_utils.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/status_badge.dart';
import '../../data/med_cabinet_store.dart';
import '../../data/services/medicine_code_parser.dart';
import 'medicine_form_screen.dart';

/// Medicine package/label scan flow with honest fallback and pre-save review.
/// Never invents details that were not actually encoded in the scan.
class ScanMedicineScreen extends StatefulWidget {
  const ScanMedicineScreen({super.key, this.autoStartScan = true});

  final bool autoStartScan;

  @override
  State<ScanMedicineScreen> createState() => _ScanMedicineScreenState();
}

class _ScanMedicineScreenState extends State<ScanMedicineScreen> {
  final TextEditingController _codeInputController = TextEditingController();
  bool _isScanning = false;
  ScanResult? _result;
  String? _inputError;

  @override
  void initState() {
    super.initState();
    if (widget.autoStartScan) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _startCameraScan();
      });
    }
  }

  @override
  void dispose() {
    _codeInputController.dispose();
    super.dispose();
  }

  Future<void> _startCameraScan() async {
    setState(() {
      _isScanning = true;
      _inputError = null;
    });
    try {
      final ScanResult scan =
          await MedCabinetScope.of(context).scannerService.scanBarcode();
      if (!mounted) return;
      setState(() {
        _isScanning = false;
        _result = scan;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isScanning = false;
        _result = const ScanResult(
          status: ScanStatus.error,
          errorMessage:
              'Scanning failed unexpectedly. Please retry or continue manually.',
        );
      });
    }
  }

  void _parseEnteredCode() {
    final ScanResult parsed =
        MedicineCodeParser.parse(_codeInputController.text);
    setState(() {
      if (parsed.isSuccess) {
        _result = parsed;
        _inputError = null;
      } else {
        _inputError = parsed.errorMessage;
      }
    });
  }

  Future<void> _continueToForm({ScanResult? fromScan}) async {
    final NavigatorState navigator = Navigator.of(context);
    final MedicineFormResult? formResult =
        await navigator.push<MedicineFormResult>(
      MaterialPageRoute<MedicineFormResult>(
        builder: (BuildContext routeContext) => MedicineFormScreen(
          initialBarcode: fromScan?.barcode,
          initialName: fromScan?.name,
          initialStrength: fromScan?.strength,
          initialBatchNumber: fromScan?.batchNumber,
          initialExpiryDate: fromScan?.expiryDate,
          fromScan: fromScan != null && fromScan.isSuccess,
        ),
      ),
    );
    if (formResult == MedicineFormResult.saved && mounted) {
      navigator.pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final TextTheme textTheme = Theme.of(context).textTheme;
    final ScanResult? result = _result;

    return Scaffold(
      appBar: AppBar(title: const Text('Scan Medicine')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.sm,
            AppSpacing.lg,
            AppSpacing.xxl,
          ),
          children: <Widget>[
            // Viewfinder area
            _ScannerFrame(isScanning: _isScanning, result: result),
            const SizedBox(height: AppSpacing.lg),

            if (result != null && result.isSuccess) ...<Widget>[
              _ScanReviewCard(
                result: result,
                onConfirmAndEdit: () => _continueToForm(fromScan: result),
                onRescan: _startCameraScan,
              ),
              const SizedBox(height: AppSpacing.lg),
            ] else if (result != null) ...<Widget>[
              _ScanIssueCard(
                result: result,
                onRetry: _startCameraScan,
                onContinueManual: () => _continueToForm(),
              ),
              const SizedBox(height: AppSpacing.lg),
            ],

            // Handheld scanner / pasted barcode or GS1 QR label option
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  Text(
                    'Enter barcode or scanned label text',
                    style: textTheme.titleMedium,
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    'Supports EAN-13/UPC barcodes, GS1 (01)/(17)/(10) labels, or JSON QR codes. Missing fields stay blank.',
                    style: textTheme.bodyMedium,
                  ),
                  const SizedBox(height: AppSpacing.md),
                  TextField(
                    controller: _codeInputController,
                    textInputAction: TextInputAction.done,
                    onSubmitted: (_) => _parseEnteredCode(),
                    decoration: InputDecoration(
                      labelText: 'Barcode / QR payload',
                      hintText: 'e.g., 8901234567890',
                      errorText: _inputError,
                      prefixIcon: const Icon(Icons.qr_code_2),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  FilledButton.icon(
                    onPressed: _parseEnteredCode,
                    icon: const Icon(Icons.document_scanner_outlined),
                    label: const Text('Read Code'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.lg),

            Row(
              children: <Widget>[
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _isScanning ? null : _startCameraScan,
                    icon: const Icon(Icons.camera_alt_outlined),
                    label: Text(_isScanning ? 'Scanning…' : 'Try Camera'),
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _continueToForm(),
                    icon: const Icon(Icons.edit_note),
                    label: const Text('Manual Entry'),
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

class _ScannerFrame extends StatelessWidget {
  const _ScannerFrame({required this.isScanning, required this.result});

  final bool isScanning;
  final ScanResult? result;

  @override
  Widget build(BuildContext context) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final Color frameColor = isDark
        ? AppColors.darkSurface
        : AppColors.lightSurface;
    final Color borderColor = result?.isSuccess == true
        ? AppColors.success
        : (result != null && result!.status != ScanStatus.cancelled
            ? AppColors.warning
            : Theme.of(context).colorScheme.primary);

    return Semantics(
      label: isScanning
          ? 'Camera scanning in progress'
          : 'Medicine barcode scanner area',
      child: Container(
        height: 170,
        decoration: BoxDecoration(
          color: frameColor,
          borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
          border: Border.all(color: borderColor, width: 2),
        ),
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                if (isScanning)
                  const CircularProgressIndicator()
                else
                  Icon(
                    result?.isSuccess == true
                        ? Icons.check_circle_outline
                        : Icons.qr_code_scanner,
                    size: 48,
                    color: borderColor,
                  ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  isScanning
                      ? 'Opening camera scanner…'
                      : (result?.isSuccess == true
                          ? 'Code captured — review details below'
                          : 'Align barcode or QR label inside the frame'),
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodyLarge,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ScanIssueCard extends StatelessWidget {
  const _ScanIssueCard({
    required this.result,
    required this.onRetry,
    required this.onContinueManual,
  });

  final ScanResult result;
  final VoidCallback onRetry;
  final VoidCallback onContinueManual;

  @override
  Widget build(BuildContext context) {
    final bool denied = result.status == ScanStatus.permissionDenied;
    final String title = denied
        ? 'Camera access denied'
        : (result.status == ScanStatus.cancelled
            ? 'Scan cancelled'
            : 'Camera scan unavailable');
    final String message = result.errorMessage ??
        (denied
            ? 'Allow camera permission in device settings, or continue by entering medicine details manually.'
            : 'Scanning did not complete. You can try again, paste a code below, or continue manually.');

    return AppCard(
      borderColor: AppColors.warning,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          StatusBadge(
            label: title,
            icon: denied ? Icons.no_photography_outlined : Icons.info_outline,
            tone: BadgeTone.warning,
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(message, style: Theme.of(context).textTheme.bodyMedium),
          const SizedBox(height: AppSpacing.md),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: <Widget>[
              FilledButton.icon(
                onPressed: onContinueManual,
                icon: const Icon(Icons.edit_note),
                label: const Text('Continue Manually'),
              ),
              OutlinedButton.icon(
                onPressed: onRetry,
                icon: const Icon(Icons.refresh),
                label: const Text('Try Again'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ScanReviewCard extends StatelessWidget {
  const _ScanReviewCard({
    required this.result,
    required this.onConfirmAndEdit,
    required this.onRescan,
  });

  final ScanResult result;
  final VoidCallback onConfirmAndEdit;
  final VoidCallback onRescan;

  @override
  Widget build(BuildContext context) {
    final TextTheme textTheme = Theme.of(context).textTheme;
    return AppCard(
      borderColor: AppColors.success,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              const StatusBadge(
                label: 'Code Read',
                icon: Icons.check_circle_outline,
                tone: BadgeTone.success,
              ),
              const SizedBox(width: AppSpacing.sm),
              if (result.format != null)
                Expanded(
                  child: Text(
                    result.format!,
                    style: textTheme.bodyMedium,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Text('Review Scanned Details', style: textTheme.titleMedium),
          const SizedBox(height: 2),
          Text(
            'Only values present in the scan are prefilled. Blank fields must be completed manually.',
            style: textTheme.bodyMedium,
          ),
          const SizedBox(height: AppSpacing.md),
          _ExtractedFieldRow(label: 'Barcode / GTIN', value: result.barcode),
          _ExtractedFieldRow(label: 'Medicine name', value: result.name),
          _ExtractedFieldRow(label: 'Strength', value: result.strength),
          _ExtractedFieldRow(label: 'Batch number', value: result.batchNumber),
          _ExtractedFieldRow(
            label: 'Expiry date',
            value: result.expiryDate != null
                ? AppDateUtils.formatShort(result.expiryDate!)
                : null,
          ),
          const SizedBox(height: AppSpacing.lg),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: onConfirmAndEdit,
              icon: const Icon(Icons.edit_outlined),
              label: const Text('Review & Edit in Form'),
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          Center(
            child: TextButton(
              onPressed: onRescan,
              child: const Text('Scan a different code'),
            ),
          ),
        ],
      ),
    );
  }
}

class _ExtractedFieldRow extends StatelessWidget {
  const _ExtractedFieldRow({required this.label, required this.value});

  final String label;
  final String? value;

  @override
  Widget build(BuildContext context) {
    final bool hasValue = value != null && value!.trim().isNotEmpty;
    final TextTheme textTheme = Theme.of(context).textTheme;

    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.xs),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Icon(
            hasValue ? Icons.check_circle : Icons.remove_circle_outline,
            size: 16,
            color: hasValue ? AppColors.success : textTheme.bodyMedium?.color,
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              hasValue ? '$label: $value' : '$label: Not provided by scan',
              style: textTheme.bodyMedium?.copyWith(
                color: hasValue ? textTheme.bodyLarge?.color : null,
                fontWeight: hasValue ? FontWeight.w500 : FontWeight.w400,
                fontStyle: hasValue ? FontStyle.normal : FontStyle.italic,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
