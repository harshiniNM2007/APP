import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/utils/date_utils.dart';
import '../../core/widgets/app_card.dart';
import '../../data/med_cabinet_store.dart';
import '../../models/enums.dart';
import '../../models/family_member.dart';
import '../../models/medicine.dart';

/// Result returned when closing [MedicineFormScreen].
enum MedicineFormResult { saved, deleted, cancelled }

/// Full Add/Edit Medicine form with validation, safe disposal warning, and delete confirmation.
class MedicineFormScreen extends StatefulWidget {
  const MedicineFormScreen({
    super.key,
    this.existingMedicine,
    this.initialBarcode,
    this.initialName,
    this.initialStrength,
    this.initialBatchNumber,
    this.initialExpiryDate,
    this.initialForm,
    this.initialCategory,
    this.fromScan = false,
  });

  /// When non-null, the form opens in Edit mode for this medicine.
  final Medicine? existingMedicine;

  /// Optional prefilled values (only fields actually extracted from scan).
  final String? initialBarcode;
  final String? initialName;
  final String? initialStrength;
  final String? initialBatchNumber;
  final DateTime? initialExpiryDate;
  final MedicineForm? initialForm;
  final MedicineCategory? initialCategory;
  final bool fromScan;

  bool get isEditing => existingMedicine != null;

  @override
  State<MedicineFormScreen> createState() => _MedicineFormScreenState();
}

class _MedicineFormScreenState extends State<MedicineFormScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  bool _submittedOnce = false;

  late final TextEditingController _nameController;
  late final TextEditingController _strengthController;
  late final TextEditingController _quantityController;
  late final TextEditingController _unitController;
  late final TextEditingController _minStockController;
  late final TextEditingController _batchController;
  late final TextEditingController _locationController;
  late final TextEditingController _notesController;
  late final TextEditingController _barcodeController;

  late MedicineForm _type;
  late MedicineCategory _category;
  DateTime? _expiryDate;
  String? _expiryError;
  String? _assignedMemberId;
  late bool _isPrescription;
  late bool _useDefaultThreshold;

  static const List<String> _unitSuggestions = <String>[
    'tablets',
    'capsules',
    'ml',
    'bottle',
    'sachets',
    'tube',
    'strips',
  ];

  @override
  void initState() {
    super.initState();
    final Medicine? med = widget.existingMedicine;
    _nameController =
        TextEditingController(text: med?.name ?? widget.initialName ?? '');
    _strengthController = TextEditingController(
      text: med?.strength ?? widget.initialStrength ?? '',
    );
    _quantityController = TextEditingController(
      text: med != null ? '${med.quantity}' : '10',
    );
    _unitController = TextEditingController(text: med?.unit ?? 'tablets');
    _minStockController = TextEditingController(
      text: med != null ? '${med.minStockThreshold}' : '4',
    );
    _batchController = TextEditingController(
      text: med?.batchNumber ?? widget.initialBatchNumber ?? '',
    );
    _locationController = TextEditingController(
      text: med?.storageLocation ?? 'Main Cabinet',
    );
    _notesController = TextEditingController(text: med?.notes ?? '');
    _barcodeController = TextEditingController(
      text: med?.barcode ?? widget.initialBarcode ?? '',
    );

    _type = med?.form ?? widget.initialForm ?? MedicineForm.tablet;
    _category =
        med?.category ?? widget.initialCategory ?? MedicineCategory.painRelief;
    _expiryDate = med?.expiryDate ?? widget.initialExpiryDate;
    _assignedMemberId = med?.assignedMemberId;
    _isPrescription = med?.isPrescription ?? false;
    _useDefaultThreshold = med?.useDefaultThreshold ?? true;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _strengthController.dispose();
    _quantityController.dispose();
    _unitController.dispose();
    _minStockController.dispose();
    _batchController.dispose();
    _locationController.dispose();
    _notesController.dispose();
    _barcodeController.dispose();
    super.dispose();
  }

  String? _validateExpiryDate(DateTime? date) {
    if (date == null) {
      return 'Please select an expiry date';
    }
    if (date.year < 2000 || date.year > 2100) {
      return 'Enter a valid expiry year between 2000 and 2100';
    }
    return null;
  }

  Future<void> _pickExpiryDate() async {
    final DateTime now = DateTime.now();
    final DateTime initial = _expiryDate ?? now.add(const Duration(days: 180));
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
      helpText: 'Select expiry date',
    );
    if (picked != null) {
      setState(() {
        _expiryDate = AppDateUtils.dateOnly(picked);
        _expiryError = _validateExpiryDate(_expiryDate);
      });
    }
  }

  void _save() {
    setState(() {
      _submittedOnce = true;
      _expiryError = _validateExpiryDate(_expiryDate);
    });

    final bool formValid = _formKey.currentState?.validate() ?? false;
    if (!formValid || _expiryError != null || _expiryDate == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please fix the highlighted fields before saving.'),
        ),
      );
      return;
    }

    final MedCabinetStore store = MedCabinetScope.of(context);
    final Medicine? existing = widget.existingMedicine;

    final String trimmedStrength = _strengthController.text.trim();
    final String trimmedBatch = _batchController.text.trim();
    final String trimmedNotes = _notesController.text.trim();
    final String trimmedBarcode = _barcodeController.text.trim();

    final Medicine record = Medicine(
      id: existing?.id ?? 'med_${DateTime.now().microsecondsSinceEpoch}',
      name: _nameController.text.trim(),
      genericName: existing?.genericName,
      category: _category,
      form: _type,
      strength: trimmedStrength.isEmpty ? null : trimmedStrength,
      quantity: int.parse(_quantityController.text.trim()),
      unit: _unitController.text.trim(),
      minStockThreshold: _useDefaultThreshold
          ? store.defaultLowStockThreshold
          : int.parse(_minStockController.text.trim()),
      useDefaultThreshold: _useDefaultThreshold,
      expiryDate: _expiryDate!,
      openedDate: existing?.openedDate,
      storageLocation: _locationController.text.trim(),
      assignedMemberId: _assignedMemberId,
      barcode: trimmedBarcode.isEmpty ? null : trimmedBarcode,
      batchNumber: trimmedBatch.isEmpty ? null : trimmedBatch,
      notes: trimmedNotes.isEmpty ? null : trimmedNotes,
      isPrescription: _isPrescription,
      disposedAt: existing?.disposedAt,
    );

    if (widget.isEditing) {
      store.updateMedicine(record);
    } else {
      store.addMedicine(record);
    }

    Navigator.of(context).pop(MedicineFormResult.saved);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          widget.isEditing
              ? 'Updated ${record.name}.'
              : 'Added ${record.name} to MedCabinet.',
        ),
      ),
    );
  }

  Future<void> _confirmDelete() async {
    final Medicine? existing = widget.existingMedicine;
    if (existing == null) return;

    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext dialogContext) => AlertDialog(
        title: const Text('Delete medicine?'),
        content: Text(
          'Permanently remove ${existing.name} from your family medicine cabinet?',
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            style: FilledButton.styleFrom(backgroundColor: AppColors.danger),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      MedCabinetScope.of(context).deleteMedicine(existing.id);
      Navigator.of(context).pop(MedicineFormResult.deleted);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Deleted ${existing.name}.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final MedCabinetStore store = MedCabinetScope.of(context);
    final TextTheme textTheme = Theme.of(context).textTheme;
    final bool isSelectedExpired = _expiryDate != null &&
        AppDateUtils.daysUntil(_expiryDate!) < 0;

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.isEditing ? 'Edit Medicine' : 'Add Medicine'),
        actions: <Widget>[
          if (widget.isEditing)
            IconButton(
              tooltip: 'Delete medicine',
              icon: const Icon(Icons.delete_outline),
              onPressed: _confirmDelete,
            ),
        ],
      ),
      body: SafeArea(
        child: Form(
          key: _formKey,
          autovalidateMode: _submittedOnce
              ? AutovalidateMode.onUserInteraction
              : AutovalidateMode.disabled,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.sm,
              AppSpacing.lg,
              AppSpacing.xxl,
            ),
            children: <Widget>[
              if (widget.fromScan)
                const Padding(
                  padding: EdgeInsets.only(bottom: AppSpacing.md),
                  child: AppCard(
                    borderColor: AppColors.info,
                    padding: EdgeInsets.all(AppSpacing.md),
                    child: Row(
                      children: <Widget>[
                        Icon(Icons.qr_code_scanner, color: AppColors.info),
                        SizedBox(width: AppSpacing.sm),
                        Expanded(
                          child: Text(
                            'Review scanned details before saving. Blank fields were not provided by the scan.',
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              // Basic info
              TextFormField(
                controller: _nameController,
                textCapitalization: TextCapitalization.words,
                textInputAction: TextInputAction.next,
                decoration: const InputDecoration(
                  labelText: 'Medicine name *',
                  hintText: 'e.g., Paracetamol',
                  prefixIcon: Icon(Icons.medication_outlined),
                ),
                validator: (String? value) {
                  final String trimmed = value?.trim() ?? '';
                  if (trimmed.isEmpty) return 'Medicine name is required';
                  if (trimmed.length < 2) return 'Enter at least 2 characters';
                  return null;
                },
              ),
              const SizedBox(height: AppSpacing.md),

              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Expanded(
                    child: DropdownButtonFormField<MedicineForm>(
                      value: _type,
                      isExpanded: true,
                      decoration: const InputDecoration(labelText: 'Type *'),
                      items: MedicineForm.values
                          .map(
                            (MedicineForm f) => DropdownMenuItem<MedicineForm>(
                              value: f,
                              child: Text(
                                f.label,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          )
                          .toList(),
                      onChanged: (MedicineForm? value) {
                        if (value != null) setState(() => _type = value);
                      },
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: TextFormField(
                      controller: _strengthController,
                      textInputAction: TextInputAction.next,
                      decoration: const InputDecoration(
                        labelText: 'Strength',
                        hintText: 'e.g., 500 mg',
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),

              DropdownButtonFormField<MedicineCategory>(
                value: _category,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'Category'),
                items: MedicineCategory.values
                    .map(
                      (MedicineCategory c) =>
                          DropdownMenuItem<MedicineCategory>(
                        value: c,
                        child: Text(c.label, overflow: TextOverflow.ellipsis),
                      ),
                    )
                    .toList(),
                onChanged: (MedicineCategory? value) {
                  if (value != null) setState(() => _category = value);
                },
              ),
              const SizedBox(height: AppSpacing.xl),

              // Quantity & Unit
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Expanded(
                    child: TextFormField(
                      controller: _quantityController,
                      keyboardType: TextInputType.number,
                      textInputAction: TextInputAction.next,
                      decoration: const InputDecoration(
                        labelText: 'Quantity *',
                        hintText: 'e.g., 10',
                      ),
                      validator: (String? value) {
                        final String trimmed = value?.trim() ?? '';
                        if (trimmed.isEmpty) return 'Quantity is required';
                        final int? parsed = int.tryParse(trimmed);
                        if (parsed == null) return 'Enter a whole number';
                        if (parsed < 0) return 'Cannot be negative';
                        if (parsed > 10000) return 'Value looks too large';
                        return null;
                      },
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: TextFormField(
                      controller: _unitController,
                      textInputAction: TextInputAction.next,
                      decoration: const InputDecoration(
                        labelText: 'Unit *',
                        hintText: 'tablets, ml',
                      ),
                      validator: (String? value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'Unit is required';
                        }
                        return null;
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.sm),
              Wrap(
                spacing: AppSpacing.xs,
                runSpacing: AppSpacing.xs,
                children: _unitSuggestions
                    .map(
                      (String unit) => ActionChip(
                        label: Text(unit),
                        onPressed: () {
                          _unitController.text = unit;
                          setState(() {});
                        },
                      ),
                    )
                    .toList(),
              ),
              const SizedBox(height: AppSpacing.md),

              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Use default low-stock threshold'),
                subtitle: Text(
                  'Uses Settings default (≤ ${store.defaultLowStockThreshold})',
                ),
                value: _useDefaultThreshold,
                onChanged: (bool value) {
                  setState(() => _useDefaultThreshold = value);
                },
              ),
              if (!_useDefaultThreshold) ...<Widget>[
                const SizedBox(height: AppSpacing.xs),
                TextFormField(
                  controller: _minStockController,
                  keyboardType: TextInputType.number,
                  textInputAction: TextInputAction.next,
                  decoration: const InputDecoration(
                    labelText: 'Custom low-stock threshold',
                    hintText: 'Alert when quantity reaches this number',
                  ),
                  validator: (String? value) {
                    if (_useDefaultThreshold) return null;
                    final String trimmed = value?.trim() ?? '';
                    if (trimmed.isEmpty) return 'Enter 0 or more';
                    final int? parsed = int.tryParse(trimmed);
                    if (parsed == null || parsed < 0) return 'Enter 0 or more';
                    return null;
                  },
                ),
              ],
              const SizedBox(height: AppSpacing.xl),

              // Expiry date picker with validation and expired warning
              Text('Expiry date *', style: textTheme.labelLarge),
              const SizedBox(height: AppSpacing.xs),
              AppCard(
                onTap: _pickExpiryDate,
                borderColor: _expiryError != null
                    ? AppColors.danger
                    : (isSelectedExpired ? AppColors.warning : null),
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.lg,
                  vertical: AppSpacing.md,
                ),
                semanticLabel: _expiryDate == null
                    ? 'Select expiry date. Required.'
                    : 'Expiry date ${AppDateUtils.formatShort(_expiryDate!)}. Tap to change.',
                child: Row(
                  children: <Widget>[
                    const Icon(Icons.event_outlined),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            _expiryDate == null
                                ? 'Tap to select expiry date'
                                : AppDateUtils.formatShort(_expiryDate!),
                            style: textTheme.bodyLarge,
                          ),
                          if (_expiryDate != null)
                            Text(
                              AppDateUtils.formatExpiryCountdown(_expiryDate!),
                              style: textTheme.bodyMedium,
                            ),
                        ],
                      ),
                    ),
                    const Icon(Icons.calendar_today_outlined, size: 18),
                  ],
                ),
              ),
              if (_expiryError != null)
                Padding(
                  padding: const EdgeInsets.only(
                    left: AppSpacing.md,
                    top: AppSpacing.xs,
                  ),
                  child: Text(
                    _expiryError!,
                    style: const TextStyle(
                      color: AppColors.danger,
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              if (isSelectedExpired)
                const Padding(
                  padding: EdgeInsets.only(top: AppSpacing.sm),
                  child: AppCard(
                    borderColor: AppColors.warning,
                    padding: EdgeInsets.all(AppSpacing.md),
                    child: Row(
                      children: <Widget>[
                        Icon(
                          Icons.warning_amber_rounded,
                          color: AppColors.warning,
                        ),
                        SizedBox(width: AppSpacing.sm),
                        Expanded(
                          child: Text(
                            'This expiry date is in the past. Saving will create a safe disposal reminder.',
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              const SizedBox(height: AppSpacing.xl),

              // Batch & storage
              TextFormField(
                controller: _batchController,
                textInputAction: TextInputAction.next,
                decoration: const InputDecoration(
                  labelText: 'Batch number (optional)',
                  hintText: 'e.g., B2026-44A',
                  prefixIcon: Icon(Icons.confirmation_number_outlined),
                ),
              ),
              const SizedBox(height: AppSpacing.md),

              TextFormField(
                controller: _barcodeController,
                textInputAction: TextInputAction.next,
                decoration: const InputDecoration(
                  labelText: 'Barcode (optional)',
                  hintText: 'e.g., 8901234567890',
                  prefixIcon: Icon(Icons.qr_code_2_outlined),
                ),
              ),
              const SizedBox(height: AppSpacing.md),

              TextFormField(
                controller: _locationController,
                textInputAction: TextInputAction.next,
                decoration: const InputDecoration(
                  labelText: 'Storage location *',
                  hintText: 'e.g., Living Room Cabinet · Top Shelf',
                  prefixIcon: Icon(Icons.place_outlined),
                ),
                validator: (String? value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Storage location is required';
                  }
                  return null;
                },
              ),
              const SizedBox(height: AppSpacing.md),

              DropdownButtonFormField<String?>(
                value: _assignedMemberId,
                isExpanded: true,
                decoration: const InputDecoration(
                  labelText: 'Assigned family member (optional)',
                  prefixIcon: Icon(Icons.person_outline),
                ),
                items: <DropdownMenuItem<String?>>[
                  const DropdownMenuItem<String?>(
                    value: null,
                    child: Text('Shared / Household'),
                  ),
                  ...store.familyMembers.map(
                    (FamilyMember member) => DropdownMenuItem<String?>(
                      value: member.id,
                      child: Text(member.name),
                    ),
                  ),
                ],
                onChanged: (String? value) {
                  setState(() => _assignedMemberId = value);
                },
              ),
              const SizedBox(height: AppSpacing.sm),

              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Prescription medicine'),
                subtitle: const Text(
                  'Prioritizes pharmacy take-back disposal instructions',
                ),
                value: _isPrescription,
                onChanged: (bool value) {
                  setState(() => _isPrescription = value);
                },
              ),
              const SizedBox(height: AppSpacing.sm),

              TextFormField(
                controller: _notesController,
                maxLines: 3,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(
                  labelText: 'Notes (optional)',
                  hintText: 'Dosage reminders, precautions, or doctor instructions',
                  alignLabelWithHint: true,
                ),
              ),
              const SizedBox(height: AppSpacing.xl),

              // Primary Save / Cancel actions
              FilledButton.icon(
                onPressed: _save,
                icon: const Icon(Icons.check),
                label: Text(widget.isEditing ? 'Save Changes' : 'Save Medicine'),
              ),
              const SizedBox(height: AppSpacing.sm),
              OutlinedButton(
                onPressed: () =>
                    Navigator.of(context).pop(MedicineFormResult.cancelled),
                child: const Text('Cancel'),
              ),
              if (widget.isEditing) ...<Widget>[
                const SizedBox(height: AppSpacing.sm),
                TextButton.icon(
                  onPressed: _confirmDelete,
                  style: TextButton.styleFrom(
                    foregroundColor: AppColors.danger,
                    minimumSize: const Size(0, AppSpacing.minTouchTarget),
                  ),
                  icon: const Icon(Icons.delete_forever_outlined),
                  label: const Text('Delete Medicine'),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
