import 'package:flutter/material.dart';

import '../../core/theme/app_spacing.dart';
import '../../core/utils/date_utils.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/empty_state_view.dart';
import '../../core/widgets/state_views.dart';
import '../../core/widgets/status_badge.dart';
import '../../data/med_cabinet_store.dart';
import '../../models/app_alert.dart';
import '../../models/disposal_reminder.dart';
import '../../models/enums.dart';
import '../inventory/medicine_details_screen.dart';
import 'disposal_reminder_sheet.dart';

enum _DisposalFilter { all, needsDisposal, disposed }

/// Combined screen for deduplicated expiry/low-stock alerts and safe disposal reminders.
class AlertsDisposalScreen extends StatefulWidget {
  const AlertsDisposalScreen({
    super.key,
    this.initialSection = 0,
    this.onOpenFirstAid,
  });

  /// `0` = Alerts, `1` = Disposal.
  final int initialSection;
  final VoidCallback? onOpenFirstAid;

  @override
  State<AlertsDisposalScreen> createState() => _AlertsDisposalScreenState();
}

class _AlertsDisposalScreenState extends State<AlertsDisposalScreen> {
  late int _section;
  _DisposalFilter _disposalFilter = _DisposalFilter.all;

  @override
  void initState() {
    super.initState();
    _section = widget.initialSection;
  }

  void _handleAlertAction(BuildContext context, AppAlert alert) {
    if (alert.type == AlertType.disposal || alert.reason == 'Expired') {
      setState(() => _section = 1);
      return;
    }
    if (alert.type == AlertType.firstAid) {
      widget.onOpenFirstAid?.call();
      return;
    }
    if (alert.medicineId != null) {
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (BuildContext routeContext) => MedicineDetailsScreen(
            medicineId: alert.medicineId!,
          ),
        ),
      );
    }
  }

  Future<void> _openReminderSheet(
    BuildContext context,
    DisposalReminder reminder, {
    bool initialDisposed = false,
  }) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (BuildContext sheetContext) => DisposalReminderSheet(
        medicineId: reminder.medicineId,
        medicineName: reminder.medicineName,
        existingReminder: reminder,
        initialDisposed: initialDisposed,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final MedCabinetStore store = MedCabinetScope.of(context);
    final List<AppAlert> alerts = store.alerts;
    final List<DisposalReminder> reminders = store.disposalReminders;

    return Scaffold(
      appBar: AppBar(title: const Text('Alerts & Disposal')),
      body: SafeArea(
        child: store.isLoading
            ? const LoadingStateView(message: 'Loading alerts and reminders…')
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
                AppSpacing.md,
              ),
              child: SizedBox(
                width: double.infinity,
                child: SegmentedButton<int>(
                  segments: <ButtonSegment<int>>[
                    ButtonSegment<int>(
                      value: 0,
                      icon: const Icon(Icons.notifications_active_outlined),
                      label: Text('Alerts (${alerts.length})'),
                    ),
                    ButtonSegment<int>(
                      value: 1,
                      icon: const Icon(Icons.delete_outline),
                      label: Text('Disposal (${store.pendingDisposalCount})'),
                    ),
                  ],
                  selected: <int>{_section},
                  onSelectionChanged: (Set<int> selected) {
                    setState(() => _section = selected.first);
                  },
                ),
              ),
            ),
            Expanded(
              child: _section == 0
                  ? _buildAlertsList(context, alerts)
                  : _buildDisposalList(context, store, reminders),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAlertsList(BuildContext context, List<AppAlert> alerts) {
    if (alerts.isEmpty) {
      return const EmptyStateView(
        icon: Icons.verified_outlined,
        title: 'All clear!',
        message: 'No expiry, low-stock, or first-aid alerts right now.',
      );
    }

    final TextTheme textTheme = Theme.of(context).textTheme;
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        0,
        AppSpacing.lg,
        104,
      ),
      itemCount: alerts.length,
      separatorBuilder: (_, __) => const SizedBox(height: AppSpacing.md),
      itemBuilder: (BuildContext context, int index) {
        final AppAlert alert = alerts[index];
        final bool isCritical = alert.severity == AlertSeverity.critical;
        final DateTime displayDate = alert.relevantDate ?? alert.createdAt;
        final String dateLabel = alert.type == AlertType.expiry ||
                alert.type == AlertType.firstAid
            ? 'Expiry date'
            : (alert.type == AlertType.disposal
                ? 'Reminder date'
                : 'Checked on');

        return AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Wrap(
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.xs,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: <Widget>[
                  StatusBadge(
                    label: alert.reason,
                    icon: isCritical
                        ? Icons.error_outline
                        : Icons.warning_amber_rounded,
                    tone: isCritical
                        ? BadgeTone.danger
                        : (alert.type == AlertType.lowStock
                            ? BadgeTone.info
                            : BadgeTone.warning),
                  ),
                  Text(
                    '$dateLabel: ${AppDateUtils.formatShort(displayDate)}',
                    style: textTheme.bodyMedium,
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                alert.medicineName ?? alert.title,
                style: textTheme.titleMedium,
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(alert.message, style: textTheme.bodyMedium),
              const SizedBox(height: AppSpacing.md),
              Align(
                alignment: Alignment.centerRight,
                child: FilledButton.tonalIcon(
                  onPressed: () => _handleAlertAction(context, alert),
                  icon: Icon(
                    alert.type == AlertType.disposal ||
                            alert.reason == 'Expired'
                        ? Icons.delete_outline
                        : Icons.arrow_forward,
                    size: 18,
                  ),
                  label: Text(alert.actionLabel),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildDisposalList(
    BuildContext context,
    MedCabinetStore store,
    List<DisposalReminder> reminders,
  ) {
    final TextTheme textTheme = Theme.of(context).textTheme;
    final int disposedCount =
        reminders.where((DisposalReminder r) => r.isCompleted).length;
    final List<DisposalReminder> filtered = reminders.where((DisposalReminder r) {
      switch (_disposalFilter) {
        case _DisposalFilter.all:
          return true;
        case _DisposalFilter.needsDisposal:
          return !r.isCompleted;
        case _DisposalFilter.disposed:
          return r.isCompleted;
      }
    }).toList();

    return ListView(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        0,
        AppSpacing.lg,
        104,
      ),
      children: <Widget>[
        // Location-neutral general disposal guidance (no blanket trash/flush advice)
        AppCard(
          backgroundColor:
              Theme.of(context).colorScheme.secondaryContainer.withAlpha(110),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              const Icon(Icons.local_pharmacy_outlined),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text('General Disposal Guidance', style: textTheme.titleMedium),
                    const SizedBox(height: 2),
                    Text(
                      'Disposal guidance varies by location. Please check with a local pharmacy or your local medicine-waste program for safe disposal options.',
                      style: textTheme.bodyMedium,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        SizedBox(
          height: 44,
          child: ListView(
            scrollDirection: Axis.horizontal,
            children: <Widget>[
              ChoiceChip(
                label: Text('All (${reminders.length})'),
                selected: _disposalFilter == _DisposalFilter.all,
                onSelected: (_) =>
                    setState(() => _disposalFilter = _DisposalFilter.all),
              ),
              const SizedBox(width: AppSpacing.sm),
              ChoiceChip(
                label: Text('Needs disposal (${store.pendingDisposalCount})'),
                selected: _disposalFilter == _DisposalFilter.needsDisposal,
                onSelected: (_) => setState(
                  () => _disposalFilter = _DisposalFilter.needsDisposal,
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              ChoiceChip(
                label: Text('Disposed ($disposedCount)'),
                selected: _disposalFilter == _DisposalFilter.disposed,
                onSelected: (_) =>
                    setState(() => _disposalFilter = _DisposalFilter.disposed),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        if (filtered.isEmpty)
          const EmptyStateView(
            icon: Icons.check_circle_outline,
            title: 'Nothing in this list',
            message:
                'Expired medicines or items you mark as "Needs disposal" appear here.',
          )
        else
          ...filtered.map(
            (DisposalReminder reminder) => Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.md),
              child: AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Expanded(
                          child: Text(
                            reminder.medicineName,
                            style: textTheme.titleMedium,
                          ),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        StatusBadge(
                          label: reminder.statusLabel,
                          icon: reminder.isCompleted
                              ? Icons.check_circle_outline
                              : Icons.schedule,
                          tone: reminder.isCompleted
                              ? BadgeTone.success
                              : BadgeTone.danger,
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      reminder.isCompleted && reminder.completedAt != null
                          ? 'Disposed on: ${AppDateUtils.formatShort(reminder.completedAt!)}'
                          : 'Expiry: ${AppDateUtils.formatShort(reminder.expiryDate)} · Reminder: ${AppDateUtils.formatShort(reminder.scheduledDate)}',
                      style: textTheme.bodyMedium,
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      reminder.disposalMethod,
                      style: textTheme.bodyLarge,
                    ),
                    if (reminder.notes != null &&
                        reminder.notes!.isNotEmpty) ...<Widget>[
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        'Note: ${reminder.notes}',
                        style: textTheme.bodyMedium,
                      ),
                    ],
                    const SizedBox(height: AppSpacing.md),
                    Wrap(
                      alignment: WrapAlignment.end,
                      spacing: AppSpacing.sm,
                      runSpacing: AppSpacing.sm,
                      children: <Widget>[
                        OutlinedButton.icon(
                          onPressed: () => _openReminderSheet(context, reminder),
                          icon: const Icon(Icons.edit_calendar_outlined, size: 18),
                          label: const Text('Edit Date / Note'),
                        ),
                        if (!reminder.isCompleted)
                          FilledButton.icon(
                            onPressed: () {
                              store.completeDisposalReminder(reminder.id);
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    '${reminder.medicineName} marked as Disposed.',
                                  ),
                                ),
                              );
                            },
                            icon: const Icon(Icons.check, size: 18),
                            label: const Text('Mark Disposed'),
                          )
                        else
                          OutlinedButton.icon(
                            onPressed: () =>
                                store.reopenDisposalReminder(reminder.id),
                            icon: const Icon(Icons.undo, size: 18),
                            label: const Text('Needs disposal'),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }
}
