import 'package:flutter/material.dart';

import '../../core/theme/app_spacing.dart';
import '../../core/utils/date_utils.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/empty_state_view.dart';
import '../../core/widgets/state_views.dart';
import '../../core/widgets/status_badge.dart';
import '../../data/med_cabinet_store.dart';
import '../../models/medicine.dart';
import 'medicine_details_screen.dart';

enum InventoryFilter { all, expired, expiringSoon, lowStock, inStock }

enum _InventorySort {
  expirySoonest('Expiry: Soonest'),
  expiryLatest('Expiry: Latest'),
  quantityLowest('Quantity: Lowest'),
  quantityHighest('Quantity: Highest'),
  nameAZ('Name: A–Z');

  const _InventorySort(this.label);
  final String label;
}

/// Searchable, filterable, sortable medicine list linking to MedicineDetailsScreen.
class InventoryScreen extends StatefulWidget {
  const InventoryScreen({
    super.key,
    required this.onOpenAddSheet,
    this.initialFilter = InventoryFilter.all,
  });

  final VoidCallback onOpenAddSheet;
  final InventoryFilter initialFilter;

  @override
  State<InventoryScreen> createState() => _InventoryScreenState();
}

class _InventoryScreenState extends State<InventoryScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _query = '';
  late InventoryFilter _filter;
  _InventorySort _sort = _InventorySort.expirySoonest;

  @override
  void initState() {
    super.initState();
    _filter = widget.initialFilter;
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _resetFilters() {
    _searchController.clear();
    setState(() {
      _query = '';
      _filter = InventoryFilter.all;
    });
  }

  List<Medicine> _applyFilterAndSort(
    List<Medicine> source,
    int warningDays,
    int defaultLowStockThreshold,
  ) {
    final String q = _query.trim().toLowerCase();
    final List<Medicine> list = source.where((Medicine med) {
      final bool matchesQuery = q.isEmpty ||
          med.name.toLowerCase().contains(q) ||
          (med.genericName?.toLowerCase().contains(q) ?? false) ||
          med.form.label.toLowerCase().contains(q) ||
          med.category.label.toLowerCase().contains(q) ||
          (med.strength?.toLowerCase().contains(q) ?? false) ||
          med.storageLocation.toLowerCase().contains(q);

      if (!matchesQuery) return false;
      final bool low = med.isLowStockWithDefault(defaultLowStockThreshold);

      switch (_filter) {
        case InventoryFilter.all:
          return true;
        case InventoryFilter.expired:
          return med.isExpired();
        case InventoryFilter.expiringSoon:
          return med.isExpiringSoon(thresholdDays: warningDays);
        case InventoryFilter.lowStock:
          return low || med.isOutOfStock;
        case InventoryFilter.inStock:
          return !med.isExpired() &&
              !med.isExpiringSoon(thresholdDays: warningDays) &&
              !low &&
              !med.isOutOfStock;
      }
    }).toList();

    list.sort((Medicine a, Medicine b) {
      switch (_sort) {
        case _InventorySort.expirySoonest:
          return a.expiryDate.compareTo(b.expiryDate);
        case _InventorySort.expiryLatest:
          return b.expiryDate.compareTo(a.expiryDate);
        case _InventorySort.quantityLowest:
          final int qtyCompare = a.quantity.compareTo(b.quantity);
          return qtyCompare != 0
              ? qtyCompare
              : a.expiryDate.compareTo(b.expiryDate);
        case _InventorySort.quantityHighest:
          final int qtyCompare = b.quantity.compareTo(a.quantity);
          return qtyCompare != 0
              ? qtyCompare
              : a.expiryDate.compareTo(b.expiryDate);
        case _InventorySort.nameAZ:
          return a.name.toLowerCase().compareTo(b.name.toLowerCase());
      }
    });

    return list;
  }

  @override
  Widget build(BuildContext context) {
    final MedCabinetStore store = MedCabinetScope.of(context);
    final int warningDays = store.expiryWarningDays;
    final int defaultThreshold = store.defaultLowStockThreshold;
    final List<Medicine> allActive = store.activeMedicines;
    final List<Medicine> filtered =
        _applyFilterAndSort(allActive, warningDays, defaultThreshold);

    final int inStockCount = allActive
        .where((Medicine m) =>
            !m.isExpired() &&
            !m.isExpiringSoon(thresholdDays: warningDays) &&
            !m.isLowStockWithDefault(defaultThreshold) &&
            !m.isOutOfStock)
        .length;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Medicines'),
        actions: <Widget>[
          PopupMenuButton<_InventorySort>(
            tooltip: 'Sort medicines',
            icon: const Icon(Icons.sort),
            initialValue: _sort,
            onSelected: (_InventorySort selected) {
              setState(() => _sort = selected);
            },
            itemBuilder: (BuildContext context) => _InventorySort.values
                .map(
                  (_InventorySort option) => PopupMenuItem<_InventorySort>(
                    value: option,
                    child: Row(
                      children: <Widget>[
                        Icon(
                          option == _sort ? Icons.check : Icons.circle_outlined,
                          size: 16,
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Text(option.label),
                      ],
                    ),
                  ),
                )
                .toList(),
          ),
        ],
      ),
      body: SafeArea(
        child: store.isLoading
            ? const LoadingStateView(message: 'Loading medicines…')
            : store.hasError
                ? ErrorStateView(
                    message: store.errorMessage,
                    onRetry: store.clearErrorAndRetry,
                  )
                : Column(
          children: <Widget>[
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg,
                AppSpacing.sm,
                AppSpacing.lg,
                AppSpacing.sm,
              ),
              child: TextField(
                controller: _searchController,
                onChanged: (String value) => setState(() => _query = value),
                textInputAction: TextInputAction.search,
                decoration: InputDecoration(
                  hintText: 'Search by name, type, strength, or location…',
                  prefixIcon: const Icon(Icons.search),
                  suffixIcon: _query.isEmpty
                      ? null
                      : IconButton(
                          tooltip: 'Clear search',
                          icon: const Icon(Icons.close),
                          onPressed: () {
                            _searchController.clear();
                            setState(() => _query = '');
                          },
                        ),
                ),
              ),
            ),
            SizedBox(
              height: 48,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
                children: <Widget>[
                  _buildFilterChip(
                    'All (${allActive.length})',
                    InventoryFilter.all,
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  _buildFilterChip(
                    'Expired (${store.expiredCount})',
                    InventoryFilter.expired,
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  _buildFilterChip(
                    'Expiring (${store.expiringSoonCount})',
                    InventoryFilter.expiringSoon,
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  _buildFilterChip(
                    'Low Stock (${store.lowStockCount})',
                    InventoryFilter.lowStock,
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  _buildFilterChip(
                    'In Stock ($inStockCount)',
                    InventoryFilter.inStock,
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg,
                AppSpacing.xs,
                AppSpacing.lg,
                AppSpacing.xs,
              ),
              child: Row(
                children: <Widget>[
                  Expanded(
                    child: Text(
                      'Showing ${filtered.length} of ${allActive.length} · ${_sort.label}',
                      style: Theme.of(context).textTheme.bodyMedium,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  if (_query.isNotEmpty || _filter != InventoryFilter.all)
                    TextButton(
                      onPressed: _resetFilters,
                      child: const Text('Clear'),
                    ),
                ],
              ),
            ),
            Expanded(
              child: filtered.isEmpty
                  ? EmptyStateView(
                      icon: Icons.medication_outlined,
                      title: allActive.isEmpty
                          ? 'No medicines yet'
                          : 'No medicines match',
                      message: allActive.isEmpty
                          ? 'Start building your family medicine cabinet by adding your first medicine.'
                          : 'Try clearing your search or choosing a different status filter.',
                      actionLabel: allActive.isEmpty
                          ? 'Add Medicine'
                          : 'Clear Filters',
                      onAction: allActive.isEmpty
                          ? widget.onOpenAddSheet
                          : _resetFilters,
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.fromLTRB(
                        AppSpacing.lg,
                        AppSpacing.xs,
                        AppSpacing.lg,
                        104,
                      ),
                      itemCount: filtered.length,
                      separatorBuilder: (_, __) =>
                          const SizedBox(height: AppSpacing.md),
                      itemBuilder: (BuildContext context, int index) {
                        final Medicine med = filtered[index];
                        return _MedicineTile(
                          medicine: med,
                          store: store,
                          onOpenDetails: () => _openDetails(context, med),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }

  void _openDetails(BuildContext context, Medicine medicine) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (BuildContext routeContext) => MedicineDetailsScreen(
          medicineId: medicine.id,
        ),
      ),
    );
  }

  Widget _buildFilterChip(String label, InventoryFilter value) {
    return ChoiceChip(
      label: Text(label),
      selected: _filter == value,
      onSelected: (_) => setState(() => _filter = value),
    );
  }
}

class _MedicineTile extends StatelessWidget {
  const _MedicineTile({
    required this.medicine,
    required this.store,
    required this.onOpenDetails,
  });

  final Medicine medicine;
  final MedCabinetStore store;
  final VoidCallback onOpenDetails;

  @override
  Widget build(BuildContext context) {
    final TextTheme textTheme = Theme.of(context).textTheme;
    final bool isExpired = medicine.isExpired();
    final bool isExpiringSoon =
        medicine.isExpiringSoon(thresholdDays: store.expiryWarningDays);
    final bool isOutOfStock = medicine.isOutOfStock;
    final int threshold = store.effectiveThresholdFor(medicine);
    final bool isLowStock =
        medicine.isLowStockWithDefault(store.defaultLowStockThreshold);
    final member = store.findMember(medicine.assignedMemberId);

    final String typeAndStrength =
        medicine.strength == null || medicine.strength!.isEmpty
            ? '${medicine.form.label} · ${medicine.category.label}'
            : '${medicine.strength} · ${medicine.form.label} · ${medicine.category.label}';

    return AppCard(
      onTap: onOpenDetails,
      semanticLabel:
          '${medicine.name}, $typeAndStrength, expires ${AppDateUtils.formatShort(medicine.expiryDate)}, ${medicine.quantity} ${medicine.unit}, stored at ${medicine.storageLocation}. Tap for details.',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(medicine.name, style: textTheme.titleMedium),
                    const SizedBox(height: 2),
                    Text(typeAndStrength, style: textTheme.bodyMedium),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right, size: 20),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),

          // Show ALL relevant status badges so dual-flagged meds stay clear
          Wrap(
            spacing: AppSpacing.xs,
            runSpacing: AppSpacing.xs,
            children: <Widget>[
              if (medicine.markedForDisposal)
                const StatusBadge(
                  label: 'Needs disposal',
                  icon: Icons.delete_outline,
                  tone: BadgeTone.danger,
                ),
              if (isExpired)
                const StatusBadge(
                  label: 'Expired',
                  icon: Icons.error_outline,
                  tone: BadgeTone.danger,
                ),
              if (isExpiringSoon)
                const StatusBadge(
                  label: 'Expiring Soon',
                  icon: Icons.schedule,
                  tone: BadgeTone.warning,
                ),
              if (isOutOfStock)
                const StatusBadge(
                  label: 'Out of Stock',
                  icon: Icons.inventory_2_outlined,
                  tone: BadgeTone.danger,
                ),
              if (isLowStock)
                const StatusBadge(
                  label: 'Low Stock',
                  icon: Icons.trending_down,
                  tone: BadgeTone.info,
                ),
              if (!isExpired && !isExpiringSoon && !isOutOfStock && !isLowStock)
                const StatusBadge(
                  label: 'In Stock',
                  icon: Icons.check_circle_outline,
                  tone: BadgeTone.success,
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Wrap(
            spacing: AppSpacing.lg,
            runSpacing: AppSpacing.xs,
            children: <Widget>[
              _InfoLine(
                icon: Icons.event_outlined,
                text:
                    '${AppDateUtils.formatShort(medicine.expiryDate)} (${AppDateUtils.formatExpiryCountdown(medicine.expiryDate)})',
              ),
              _InfoLine(
                icon: Icons.place_outlined,
                text: medicine.storageLocation,
              ),
              if (member != null)
                _InfoLine(
                  icon: Icons.person_outline,
                  text: 'For ${member.name}',
                ),
            ],
          ),
          const Divider(height: AppSpacing.xl),
          Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  '${medicine.quantity} ${medicine.unit} (min $threshold)',
                  style: textTheme.labelLarge,
                ),
              ),
              IconButton(
                tooltip: 'Decrease quantity of ${medicine.name}',
                onPressed: medicine.quantity > 0
                    ? () => store.adjustMedicineQuantity(medicine.id, -1)
                    : null,
                icon: const Icon(Icons.remove_circle_outline),
              ),
              IconButton(
                tooltip: 'Increase quantity of ${medicine.name}',
                onPressed: () => store.adjustMedicineQuantity(medicine.id, 1),
                icon: const Icon(Icons.add_circle_outline),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _InfoLine extends StatelessWidget {
  const _InfoLine({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Icon(
          icon,
          size: 16,
          color: Theme.of(context).textTheme.bodyMedium?.color,
        ),
        const SizedBox(width: 4),
        Flexible(
          child: Text(
            text,
            style: Theme.of(context).textTheme.bodyMedium,
          ),
        ),
      ],
    );
  }
}
