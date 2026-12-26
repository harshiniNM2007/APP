import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/utils/date_utils.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/empty_state_view.dart';
import '../../core/widgets/section_header.dart';
import '../../core/widgets/state_views.dart';
import '../../core/widgets/status_badge.dart';
import '../../data/med_cabinet_store.dart';
import '../../models/enums.dart';
import '../../models/first_aid_item.dart';

enum _FirstAidFilter { all, needed, inStock, expired }

/// First-aid supply inventory checklist with add/edit/remove, quantity tracking,
/// and last-checked dates. Contains no medical treatment instructions.
class FirstAidScreen extends StatefulWidget {
  const FirstAidScreen({super.key});

  @override
  State<FirstAidScreen> createState() => _FirstAidScreenState();
}

class _FirstAidScreenState extends State<FirstAidScreen> {
  _FirstAidFilter _filter = _FirstAidFilter.all;

  @override
  Widget build(BuildContext context) {
    final MedCabinetStore store = MedCabinetScope.of(context);
    final TextTheme textTheme = Theme.of(context).textTheme;
    final List<FirstAidItem> allItems = store.firstAidItems;
    final List<FirstAidItem> visibleItems = allItems.where((FirstAidItem item) {
      switch (_filter) {
        case _FirstAidFilter.all:
          return true;
        case _FirstAidFilter.needed:
          return item.isNeeded();
        case _FirstAidFilter.inStock:
          return item.isInStock();
        case _FirstAidFilter.expired:
          return item.isExpired();
      }
    }).toList();

    final int readyCount = store.firstAidReadyCount;
    final double progress = store.firstAidReadiness;

    return Scaffold(
      appBar: AppBar(
        title: const Text('First Aid Kit'),
        actions: <Widget>[
          IconButton(
            tooltip: 'Add first-aid supply',
            icon: const Icon(Icons.add),
            onPressed: () => _openItemEditor(context, store),
          ),
        ],
      ),
      body: SafeArea(
        child: store.isLoading
            ? const LoadingStateView(message: 'Loading first-aid kit…')
            : store.hasError
                ? ErrorStateView(
                    message: store.errorMessage,
                    onRetry: store.clearErrorAndRetry,
                  )
                : ListView(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.sm,
            AppSpacing.lg,
            104,
          ),
          children: <Widget>[
            // Clear scope notice (inventory only, no medical advice)
            const AppCard(
              padding: EdgeInsets.all(AppSpacing.md),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Icon(Icons.fact_check_outlined, size: 20),
                  SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Text(
                      'Inventory checklist only — tracks supplies, quantities, and check dates. Does not provide medical treatment instructions.',
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.md),

            // Readiness summary card
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: <Widget>[
                      Text('Kit Readiness', style: textTheme.titleMedium),
                      Text(
                        '${(progress * 100).round()}%',
                        style: textTheme.titleLarge,
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Semantics(
                    label:
                        '$readyCount of ${allItems.length} first-aid items checked and in stock',
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(999),
                      child: LinearProgressIndicator(
                        value: progress,
                        minHeight: 10,
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Wrap(
                    spacing: AppSpacing.sm,
                    runSpacing: AppSpacing.xs,
                    children: <Widget>[
                      StatusBadge(
                        label: '${store.firstAidInStockCount} In Stock',
                        icon: Icons.check_circle_outline,
                        tone: BadgeTone.success,
                      ),
                      StatusBadge(
                        label: '${store.firstAidNeededCount} Needed',
                        icon: Icons.shopping_cart_outlined,
                        tone: store.firstAidNeededCount > 0
                            ? BadgeTone.warning
                            : BadgeTone.neutral,
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Wrap(
                    spacing: AppSpacing.sm,
                    runSpacing: AppSpacing.sm,
                    children: <Widget>[
                      FilledButton.tonalIcon(
                        onPressed: () {
                          store.markAllFirstAidChecked();
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text(
                                'Marked all first-aid items checked today.',
                              ),
                            ),
                          );
                        },
                        icon: const Icon(Icons.done_all),
                        label: const Text('Mark All Checked'),
                      ),
                      OutlinedButton.icon(
                        onPressed: () => _openItemEditor(context, store),
                        icon: const Icon(Icons.add),
                        label: const Text('Add Supply'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.md),

            // Filter bar
            SizedBox(
              height: 44,
              child: ListView(
                scrollDirection: Axis.horizontal,
                children: <Widget>[
                  _buildFilterChip(
                    'All (${allItems.length})',
                    _FirstAidFilter.all,
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  _buildFilterChip(
                    'Needed (${store.firstAidNeededCount})',
                    _FirstAidFilter.needed,
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  _buildFilterChip(
                    'In Stock (${store.firstAidInStockCount})',
                    _FirstAidFilter.inStock,
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  _buildFilterChip(
                    'Expired (${store.firstAidExpiredCount})',
                    _FirstAidFilter.expired,
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.lg),

            if (visibleItems.isEmpty)
              EmptyStateView(
                icon: Icons.medical_services_outlined,
                title: allItems.isEmpty
                    ? 'No first-aid supplies yet'
                    : 'No supplies match filter',
                message: allItems.isEmpty
                    ? 'Add common household supplies to start tracking your kit.'
                    : 'Switch filter tabs or add a new supply item.',
                actionLabel: 'Add Supply',
                onAction: () => _openItemEditor(context, store),
              )
            else
              ...FirstAidCategory.values.map((FirstAidCategory category) {
                final List<FirstAidItem> group = visibleItems
                    .where((FirstAidItem item) => item.category == category)
                    .toList();
                if (group.isEmpty) return const SizedBox.shrink();

                return Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.xl),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      SectionHeader(title: category.label),
                      ...group.map(
                        (FirstAidItem item) => Padding(
                          padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                          child: _FirstAidTile(
                            item: item,
                            onToggle: () => store.toggleFirstAidItem(item.id),
                            onIncrement: () =>
                                store.adjustFirstAidQuantity(item.id, 1),
                            onDecrement: () =>
                                store.adjustFirstAidQuantity(item.id, -1),
                            onEdit: () =>
                                _openItemEditor(context, store, existing: item),
                            onRemove: () =>
                                _confirmRemove(context, store, item),
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              }),
          ],
        ),
      ),
    );
  }

  Widget _buildFilterChip(String label, _FirstAidFilter value) {
    return ChoiceChip(
      label: Text(label),
      selected: _filter == value,
      onSelected: (_) => setState(() => _filter = value),
    );
  }

  Future<void> _confirmRemove(
    BuildContext context,
    MedCabinetStore store,
    FirstAidItem item,
  ) async {
    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext dialogContext) => AlertDialog(
        title: const Text('Remove supply?'),
        content: Text('Remove ${item.name} from your first-aid checklist?'),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            style: FilledButton.styleFrom(backgroundColor: AppColors.danger),
            child: const Text('Remove'),
          ),
        ],
      ),
    );
    if (confirmed == true && context.mounted) {
      store.deleteFirstAidItem(item.id);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Removed ${item.name}.')),
      );
    }
  }

  Future<void> _openItemEditor(
    BuildContext context,
    MedCabinetStore store, {
    FirstAidItem? existing,
  }) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (BuildContext sheetContext) => _FirstAidItemEditorSheet(
        existing: existing,
        onSave: (FirstAidItem item) {
          if (existing != null) {
            store.updateFirstAidItem(item);
          } else {
            store.addFirstAidItem(item);
          }
        },
      ),
    );
  }
}

class _FirstAidTile extends StatelessWidget {
  const _FirstAidTile({
    required this.item,
    required this.onToggle,
    required this.onIncrement,
    required this.onDecrement,
    required this.onEdit,
    required this.onRemove,
  });

  final FirstAidItem item;
  final VoidCallback onToggle;
  final VoidCallback onIncrement;
  final VoidCallback onDecrement;
  final VoidCallback onEdit;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final TextTheme textTheme = Theme.of(context).textTheme;
    final bool expired = item.isExpired();
    final bool missing = item.isMissing;
    final bool understocked = item.isUnderstocked;
    final bool inStock = item.isInStock();

    return AppCard(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Semantics(
                label: 'Mark ${item.name} as checked',
                checked: item.isChecked,
                child: Checkbox(
                  value: item.isChecked,
                  onChanged: (_) => onToggle(),
                ),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(item.name, style: textTheme.titleMedium),
                    const SizedBox(height: AppSpacing.xs),
                    Wrap(
                      spacing: AppSpacing.xs,
                      runSpacing: AppSpacing.xs,
                      children: <Widget>[
                        if (inStock)
                          const StatusBadge(
                            label: 'In Stock',
                            icon: Icons.check_circle_outline,
                            tone: BadgeTone.success,
                          ),
                        if (missing)
                          const StatusBadge(
                            label: 'Missing · Needed',
                            icon: Icons.error_outline,
                            tone: BadgeTone.danger,
                          ),
                        if (understocked)
                          const StatusBadge(
                            label: 'Low Stock · Needed',
                            icon: Icons.shopping_cart_outlined,
                            tone: BadgeTone.warning,
                          ),
                        if (expired)
                          const StatusBadge(
                            label: 'Expired · Needed',
                            icon: Icons.event_busy_outlined,
                            tone: BadgeTone.danger,
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Edit ${item.name}',
                icon: const Icon(Icons.edit_outlined),
                onPressed: onEdit,
              ),
              IconButton(
                tooltip: 'Remove ${item.name}',
                icon: const Icon(Icons.delete_outline),
                onPressed: onRemove,
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Padding(
            padding: const EdgeInsets.only(left: 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  item.lastCheckedAt != null
                      ? 'Last checked: ${AppDateUtils.formatShort(item.lastCheckedAt!)}'
                      : 'Last checked: Not checked yet',
                  style: textTheme.bodyMedium,
                ),
                if (item.expiryDate != null)
                  Text(
                    'Expiry: ${AppDateUtils.formatShort(item.expiryDate!)}',
                    style: textTheme.bodyMedium,
                  ),
                if (item.notes != null && item.notes!.isNotEmpty)
                  Text(item.notes!, style: textTheme.bodyMedium),
              ],
            ),
          ),
          const Divider(height: AppSpacing.lg),
          Row(
            children: <Widget>[
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  '${item.quantity} / ${item.targetQuantity} ${item.unit}',
                  style: textTheme.labelLarge,
                ),
              ),
              IconButton(
                tooltip: 'Decrease quantity of ${item.name}',
                onPressed: item.quantity > 0 ? onDecrement : null,
                icon: const Icon(Icons.remove_circle_outline),
              ),
              IconButton(
                tooltip: 'Increase quantity of ${item.name}',
                onPressed: onIncrement,
                icon: const Icon(Icons.add_circle_outline),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _FirstAidItemEditorSheet extends StatefulWidget {
  const _FirstAidItemEditorSheet({
    required this.existing,
    required this.onSave,
  });

  final FirstAidItem? existing;
  final void Function(FirstAidItem item) onSave;

  @override
  State<_FirstAidItemEditorSheet> createState() =>
      _FirstAidItemEditorSheetState();
}

class _FirstAidItemEditorSheetState extends State<_FirstAidItemEditorSheet> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _quantityController;
  late final TextEditingController _targetController;
  late final TextEditingController _unitController;
  late final TextEditingController _notesController;
  late FirstAidCategory _category;
  DateTime? _expiryDate;

  @override
  void initState() {
    super.initState();
    final FirstAidItem? e = widget.existing;
    _nameController = TextEditingController(text: e?.name ?? '');
    _quantityController =
        TextEditingController(text: e != null ? '${e.quantity}' : '1');
    _targetController =
        TextEditingController(text: e != null ? '${e.targetQuantity}' : '1');
    _unitController = TextEditingController(text: e?.unit ?? 'pcs');
    _notesController = TextEditingController(text: e?.notes ?? '');
    _category = e?.category ?? FirstAidCategory.woundCare;
    _expiryDate = e?.expiryDate;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _quantityController.dispose();
    _targetController.dispose();
    _unitController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _pickExpiry() async {
    final DateTime now = DateTime.now();
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _expiryDate ?? now.add(const Duration(days: 180)),
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
      helpText: 'Optional expiry date',
    );
    if (picked != null) {
      setState(() => _expiryDate = AppDateUtils.dateOnly(picked));
    }
  }

  void _save() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final FirstAidItem? e = widget.existing;
    final String notes = _notesController.text.trim();
    final FirstAidItem item = FirstAidItem(
      id: e?.id ?? 'fa_${DateTime.now().microsecondsSinceEpoch}',
      name: _nameController.text.trim(),
      category: _category,
      quantity: int.parse(_quantityController.text.trim()),
      targetQuantity: int.parse(_targetController.text.trim()),
      unit: _unitController.text.trim(),
      expiryDate: _expiryDate,
      lastCheckedAt: DateTime.now(),
      isChecked: e?.isChecked ?? true,
      notes: notes.isEmpty ? null : notes,
    );
    widget.onSave(item);
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final double bottomInset = MediaQuery.of(context).viewInsets.bottom;
    final bool editing = widget.existing != null;

    return Padding(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.lg,
        0,
        AppSpacing.lg,
        bottomInset + AppSpacing.xl,
      ),
      child: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Text(
                editing ? 'Edit Supply' : 'Add First-Aid Supply',
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              const SizedBox(height: AppSpacing.md),
              TextFormField(
                controller: _nameController,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(
                  labelText: 'Supply name *',
                  hintText: 'e.g., Elastic Bandage Roll',
                ),
                validator: (String? value) =>
                    value == null || value.trim().isEmpty
                        ? 'Supply name is required'
                        : null,
              ),
              const SizedBox(height: AppSpacing.md),
              DropdownButtonFormField<FirstAidCategory>(
                value: _category,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'Category'),
                items: FirstAidCategory.values
                    .map(
                      (FirstAidCategory c) => DropdownMenuItem<FirstAidCategory>(
                        value: c,
                        child: Text(c.label),
                      ),
                    )
                    .toList(),
                onChanged: (FirstAidCategory? value) {
                  if (value != null) setState(() => _category = value);
                },
              ),
              const SizedBox(height: AppSpacing.md),
              Row(
                children: <Widget>[
                  Expanded(
                    child: TextFormField(
                      controller: _quantityController,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(labelText: 'In stock *'),
                      validator: (String? value) {
                        final int? n = int.tryParse(value?.trim() ?? '');
                        if (n == null || n < 0) return 'Enter 0+';
                        return null;
                      },
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: TextFormField(
                      controller: _targetController,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(labelText: 'Target *'),
                      validator: (String? value) {
                        final int? n = int.tryParse(value?.trim() ?? '');
                        if (n == null || n < 1) return 'Enter 1+';
                        return null;
                      },
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: TextFormField(
                      controller: _unitController,
                      decoration: const InputDecoration(labelText: 'Unit *'),
                      validator: (String? value) =>
                          value == null || value.trim().isEmpty
                              ? 'Required'
                              : null,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              OutlinedButton.icon(
                onPressed: _pickExpiry,
                icon: const Icon(Icons.event_outlined),
                label: Text(
                  _expiryDate == null
                      ? 'Add expiry date (optional)'
                      : 'Expiry: ${AppDateUtils.formatShort(_expiryDate!)}',
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              TextFormField(
                controller: _notesController,
                decoration: const InputDecoration(
                  labelText: 'Inventory note (optional)',
                  hintText: 'e.g., Size M/L, keep spare roll',
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              FilledButton.icon(
                onPressed: _save,
                icon: const Icon(Icons.check),
                label: Text(editing ? 'Save Changes' : 'Add Supply'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
