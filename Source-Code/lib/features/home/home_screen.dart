import 'package:flutter/material.dart';

import '../../app/app_routes.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/empty_state_view.dart';
import '../../core/widgets/section_header.dart';
import '../../core/widgets/state_views.dart';
import '../../core/widgets/status_badge.dart';
import '../../data/med_cabinet_store.dart';
import '../../models/app_alert.dart';
import '../../models/enums.dart';
import '../../models/first_aid_item.dart';
import '../inventory/inventory_screen.dart';

/// Home dashboard with all 5 summary cards plus loading, error, and empty states.
class HomeScreen extends StatelessWidget {
  const HomeScreen({
    super.key,
    required this.onOpenTab,
    required this.onOpenAddSheet,
  });

  final void Function(
    int tabIndex, {
    int alertsSection,
    InventoryFilter inventoryFilter,
  }) onOpenTab;
  final Future<void> Function({bool startOnManual}) onOpenAddSheet;

  @override
  Widget build(BuildContext context) {
    final MedCabinetStore store = MedCabinetScope.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('MedCabinet'),
        actions: <Widget>[
          IconButton(
            tooltip: 'Refresh dashboard',
            icon: const Icon(Icons.refresh),
            onPressed: store.isLoading ? null : () => store.refresh(),
          ),
          IconButton(
            tooltip: 'Open settings',
            icon: const Icon(Icons.settings_outlined),
            onPressed: () => onOpenTab(AppRoutes.tabSettings),
          ),
        ],
      ),
      body: SafeArea(
        child: _buildBody(context, store),
      ),
    );
  }

  Widget _buildBody(BuildContext context, MedCabinetStore store) {
    if (store.isLoading) {
      return const LoadingStateView(
        message: 'Refreshing family medicine cabinet…',
      );
    }

    if (store.hasError) {
      return ErrorStateView(
        title: 'Could not load dashboard',
        message: store.errorMessage,
        onRetry: store.clearErrorAndRetry,
        secondaryLabel: 'Add Manually',
        onSecondaryAction: () => onOpenAddSheet(startOnManual: true),
      );
    }

    if (store.isCabinetEmpty) {
      return ListView(
        padding: const EdgeInsets.only(bottom: 100),
        children: <Widget>[
          EmptyStateView(
            icon: Icons.medication_liquid_outlined,
            title: 'Your cabinet is empty',
            message:
                'Add your household medicines to track expiry dates, low stock, first-aid supplies, and safe disposal reminders.',
            actionLabel: 'Add First Medicine',
            onAction: () => onOpenAddSheet(startOnManual: false),
          ),
          Center(
            child: OutlinedButton.icon(
              onPressed: store.restoreSampleData,
              icon: const Icon(Icons.restore),
              label: const Text('Load Sample Data'),
            ),
          ),
        ],
      );
    }

    final TextTheme textTheme = Theme.of(context).textTheme;
    final ColorScheme colors = Theme.of(context).colorScheme;
    final List<AppAlert> topAlerts = store.alerts.take(3).toList();
    final int readinessPct = (store.firstAidReadiness * 100).round();

    return RefreshIndicator(
      onRefresh: () => store.refresh(),
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.lg,
          AppSpacing.sm,
          AppSpacing.lg,
          104,
        ),
        children: <Widget>[
          // Overview banner
          AppCard(
            backgroundColor: colors.primaryContainer.withAlpha(110),
            borderColor: colors.primary.withAlpha(60),
            child: Row(
              children: <Widget>[
                CircleAvatar(
                  radius: 24,
                  backgroundColor: colors.primary,
                  child: Icon(
                    Icons.health_and_safety_outlined,
                    color: colors.onPrimary,
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        store.householdName,
                        style: textTheme.titleMedium,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${store.totalActiveMedicines} medicines tracked for ${store.familyMembers.length} household members.',
                        style: textTheme.bodyMedium,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.xl),

          // 4 responsive KPI cards (zero overflow on small screens or large text)
          const SectionHeader(title: 'Cabinet Summary'),
          LayoutBuilder(
            builder: (BuildContext context, BoxConstraints constraints) {
              final Widget totalCard = _SummaryCard(
                label: 'Total Medicines',
                value: '${store.totalActiveMedicines}',
                subtitle: store.expiredCount > 0
                    ? '${store.expiredCount} expired'
                    : 'All in date',
                icon: Icons.medication_outlined,
                color: colors.primary,
                onTap: () => onOpenTab(
                  AppRoutes.tabMedicines,
                  inventoryFilter: InventoryFilter.all,
                ),
              );
              final Widget expiringCard = _SummaryCard(
                label: 'Expiring Soon',
                value: '${store.expiringSoonCount}',
                subtitle: 'Within ${store.expiryWarningDays} days',
                icon: Icons.schedule,
                color: AppColors.warning,
                onTap: () => onOpenTab(AppRoutes.tabAlerts, alertsSection: 0),
              );
              final Widget lowStockCard = _SummaryCard(
                label: 'Low-Stock Items',
                value: '${store.lowStockCount}',
                subtitle: 'At or below minimum',
                icon: Icons.inventory_2_outlined,
                color: AppColors.info,
                onTap: () => onOpenTab(
                  AppRoutes.tabMedicines,
                  inventoryFilter: InventoryFilter.lowStock,
                ),
              );
              final Widget disposalCard = _SummaryCard(
                label: 'Disposal Reminders',
                value: '${store.pendingDisposalCount}',
                subtitle: store.pendingDisposalCount == 1
                    ? '1 pending drop-off'
                    : '${store.pendingDisposalCount} pending drop-offs',
                icon: Icons.delete_outline,
                color: AppColors.danger,
                onTap: () => onOpenTab(AppRoutes.tabAlerts, alertsSection: 1),
              );

              if (constraints.maxWidth < 310) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    totalCard,
                    const SizedBox(height: AppSpacing.md),
                    expiringCard,
                    const SizedBox(height: AppSpacing.md),
                    lowStockCard,
                    const SizedBox(height: AppSpacing.md),
                    disposalCard,
                  ],
                );
              }

              return Column(
                children: <Widget>[
                  IntrinsicHeight(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: <Widget>[
                        Expanded(child: totalCard),
                        const SizedBox(width: AppSpacing.md),
                        Expanded(child: expiringCard),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  IntrinsicHeight(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: <Widget>[
                        Expanded(child: lowStockCard),
                        const SizedBox(width: AppSpacing.md),
                        Expanded(child: disposalCard),
                      ],
                    ),
                  ),
                ],
              );
            },
          ),
          const SizedBox(height: AppSpacing.md),

          // 5th required card: First-Aid Kit Status + missing/low supplies preview
          _FirstAidStatusCard(
            readiness: store.firstAidReadiness,
            readinessPercent: readinessPct,
            readyCount: store.firstAidReadyCount,
            totalCount: store.firstAidItems.length,
            expiredCount: store.firstAidExpiredCount,
            understockedCount: store.firstAidUnderstockedCount,
            missingOrLowItems: store.firstAidMissingOrLowItems,
            onTap: () => onOpenTab(AppRoutes.tabFirstAid),
          ),
          const SizedBox(height: AppSpacing.xl),

          // Quick Actions linking every primary area
          const SectionHeader(title: 'Quick Actions'),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: <Widget>[
              FilledButton.icon(
                onPressed: () => onOpenAddSheet(startOnManual: false),
                icon: const Icon(Icons.qr_code_scanner),
                label: const Text('Add / Scan'),
              ),
              OutlinedButton.icon(
                onPressed: () => onOpenTab(AppRoutes.tabMedicines),
                icon: const Icon(Icons.medication_outlined),
                label: const Text('Medicines'),
              ),
              OutlinedButton.icon(
                onPressed: () => onOpenTab(AppRoutes.tabFirstAid),
                icon: const Icon(Icons.medical_services_outlined),
                label: const Text('First Aid'),
              ),
              OutlinedButton.icon(
                onPressed: () => onOpenTab(AppRoutes.tabAlerts, alertsSection: 1),
                icon: const Icon(Icons.eco_outlined),
                label: const Text('Safe Disposal'),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xl),

          // Priority Alerts preview
          SectionHeader(
            title: 'Priority Alerts',
            subtitle: topAlerts.isEmpty
                ? 'Everything looks safe right now.'
                : '${store.urgentAlertCount} items need attention',
            actionLabel: 'See all',
            onAction: () => onOpenTab(AppRoutes.tabAlerts, alertsSection: 0),
          ),
          if (topAlerts.isEmpty)
            const AppCard(
              child: Row(
                children: <Widget>[
                  Icon(Icons.check_circle_outline, color: AppColors.success),
                  SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Text(
                      'No expired, low-stock, or disposal alerts right now.',
                    ),
                  ),
                ],
              ),
            )
          else
            ...topAlerts.map(
              (AppAlert alert) => Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                child: _AlertPreviewTile(
                  alert: alert,
                  onTap: () => onOpenTab(
                    AppRoutes.tabAlerts,
                    alertsSection: alert.type == AlertType.disposal ? 1 : 0,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({
    required this.label,
    required this.value,
    required this.subtitle,
    required this.icon,
    required this.color,
    required this.onTap,
  });

  final String label;
  final String value;
  final String subtitle;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final TextTheme textTheme = Theme.of(context).textTheme;
    return AppCard(
      onTap: onTap,
      padding: const EdgeInsets.all(AppSpacing.md),
      semanticLabel: '$label: $value. $subtitle. Tap to open.',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: <Widget>[
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: <Widget>[
              Icon(icon, color: color, size: 22),
              Icon(
                Icons.chevron_right,
                size: 18,
                color: textTheme.bodyMedium?.color,
              ),
            ],
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                value,
                style: textTheme.headlineSmall?.copyWith(color: color),
              ),
              Text(
                label,
                style: textTheme.labelLarge,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              Text(
                subtitle,
                style: textTheme.bodyMedium?.copyWith(fontSize: 12),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _FirstAidStatusCard extends StatelessWidget {
  const _FirstAidStatusCard({
    required this.readiness,
    required this.readinessPercent,
    required this.readyCount,
    required this.totalCount,
    required this.expiredCount,
    required this.understockedCount,
    required this.missingOrLowItems,
    required this.onTap,
  });

  final double readiness;
  final int readinessPercent;
  final int readyCount;
  final int totalCount;
  final int expiredCount;
  final int understockedCount;
  final List<FirstAidItem> missingOrLowItems;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final TextTheme textTheme = Theme.of(context).textTheme;
    final bool needsAttention = expiredCount > 0 || understockedCount > 0;

    return AppCard(
      onTap: onTap,
      semanticLabel:
          'First-Aid Kit Status: $readinessPercent percent ready. $readyCount of $totalCount items ready. Tap to open.',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              const Icon(
                Icons.medical_services_outlined,
                color: AppColors.success,
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  'First-Aid Kit Status',
                  style: textTheme.titleMedium,
                ),
              ),
              Text(
                '$readinessPercent%',
                style: textTheme.titleLarge?.copyWith(
                  color: needsAttention ? AppColors.warning : AppColors.success,
                ),
              ),
              const SizedBox(width: AppSpacing.xs),
              const Icon(Icons.chevron_right, size: 20),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: LinearProgressIndicator(
              value: readiness,
              minHeight: 8,
              color: needsAttention ? AppColors.warning : AppColors.success,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.xs,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: <Widget>[
              Text(
                '$readyCount of $totalCount essentials ready',
                style: textTheme.bodyMedium,
              ),
              if (expiredCount > 0)
                StatusBadge(
                  label: '$expiredCount expired',
                  icon: Icons.error_outline,
                  tone: BadgeTone.danger,
                ),
              if (understockedCount > 0)
                StatusBadge(
                  label: '$understockedCount missing/low',
                  icon: Icons.inventory_2_outlined,
                  tone: BadgeTone.warning,
                ),
            ],
          ),
          if (missingOrLowItems.isNotEmpty) ...<Widget>[
            const Divider(height: AppSpacing.lg),
            Text(
              'Supplies needing restock:',
              style: textTheme.labelLarge,
            ),
            const SizedBox(height: AppSpacing.xs),
            ...missingOrLowItems.take(3).map(
                  (FirstAidItem item) => Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Text(
                      item.isExpired()
                          ? '• ${item.name} (expired)'
                          : (item.isMissing
                              ? '• ${item.name} (missing — 0/${item.targetQuantity} ${item.unit})'
                              : '• ${item.name} (${item.quantity}/${item.targetQuantity} ${item.unit})'),
                      style: textTheme.bodyMedium,
                    ),
                  ),
                ),
            if (missingOrLowItems.length > 3)
              Padding(
                padding: const EdgeInsets.only(top: 2),
                child: Text(
                  '+${missingOrLowItems.length - 3} more in First Aid Kit',
                  style: textTheme.bodyMedium,
                ),
              ),
          ],
        ],
      ),
    );
  }
}

class _AlertPreviewTile extends StatelessWidget {
  const _AlertPreviewTile({required this.alert, required this.onTap});

  final AppAlert alert;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final bool isCritical = alert.severity == AlertSeverity.critical;
    return AppCard(
      onTap: onTap,
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          StatusBadge(
            label: isCritical ? 'Urgent' : 'Heads up',
            icon: isCritical
                ? Icons.error_outline
                : Icons.warning_amber_rounded,
            tone: isCritical ? BadgeTone.danger : BadgeTone.warning,
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  alert.title,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 2),
                Text(
                  alert.message,
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
