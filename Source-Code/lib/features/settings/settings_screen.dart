import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/section_header.dart';
import '../../core/widgets/status_badge.dart';
import '../../data/med_cabinet_store.dart';
import '../../data/services/service_contracts.dart';

/// Full Settings screen: household name, language, alert lead time, low-stock
/// default threshold, local notification toggle/time with permission fallback,
/// JSON backup/export, and privacy-first note.
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key, this.onReturnHome});

  final VoidCallback? onReturnHome;

  static const List<MapEntry<String, String>> _languages =
      <MapEntry<String, String>>[
    MapEntry<String, String>('en', 'English'),
    MapEntry<String, String>('ta', 'தமிழ் (Tamil)'),
    MapEntry<String, String>('hi', 'हिन्दी (Hindi)'),
    MapEntry<String, String>('es', 'Español'),
  ];

  String _formatTime(BuildContext context, TimeOfDay time) {
    return MaterialLocalizations.of(context).formatTimeOfDay(time);
  }

  Future<void> _editHouseholdName(
    BuildContext context,
    MedCabinetStore store,
  ) async {
    final TextEditingController controller =
        TextEditingController(text: store.householdName);
    final String? saved = await showDialog<String>(
      context: context,
      builder: (BuildContext dialogContext) => AlertDialog(
        title: const Text('Household Name'),
        content: TextField(
          controller: controller,
          autofocus: true,
          textCapitalization: TextCapitalization.words,
          decoration: const InputDecoration(
            labelText: 'Household label',
            hintText: 'e.g., Kumar Family Home',
          ),
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () =>
                Navigator.of(dialogContext).pop(controller.text.trim()),
            child: const Text('Save'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (saved != null && saved.isNotEmpty) {
      store.setHouseholdName(saved);
    }
  }

  Future<void> _pickReminderTime(
    BuildContext context,
    MedCabinetStore store,
  ) async {
    final TimeOfDay? picked = await showTimePicker(
      context: context,
      initialTime: store.preferredReminderTime,
      helpText: 'Preferred daily reminder time',
    );
    if (picked != null) {
      await store.setPreferredReminderTime(picked);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Reminder time set to ${_formatTime(context, picked)}.',
            ),
          ),
        );
      }
    }
  }

  Future<void> _toggleNotifications(
    BuildContext context,
    MedCabinetStore store,
    bool value,
  ) async {
    final NotificationPermissionStatus status =
        await store.setNotificationsEnabled(value);
    if (!context.mounted) return;
    if (value && status != NotificationPermissionStatus.granted) {
      final String detail = status == NotificationPermissionStatus.denied
          ? 'Notification permission denied. You can still view all alerts inside the Alerts tab.'
          : 'Device notifications are unavailable on this build. All alerts remain visible inside the Alerts tab.';
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(detail)),
      );
    }
  }

  Future<void> _openExportSheet(
    BuildContext context,
    MedCabinetStore store,
  ) async {
    final String json = store.exportBackupJson();
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (BuildContext sheetContext) => Padding(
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
            Text(
              'Export Backup (JSON)',
              style: Theme.of(sheetContext).textTheme.headlineSmall,
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              'Copy and save this JSON backup in a secure personal location.',
              style: Theme.of(sheetContext).textTheme.bodyMedium,
            ),
            const SizedBox(height: AppSpacing.md),
            ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 240),
              child: Container(
                padding: const EdgeInsets.all(AppSpacing.md),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
                  border: Border.all(
                    color: Theme.of(sheetContext).dividerColor,
                  ),
                ),
                child: SingleChildScrollView(
                  child: SelectableText(
                    json,
                    style: const TextStyle(
                      fontFamily: 'monospace',
                      fontSize: 12,
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            FilledButton.icon(
              onPressed: () async {
                await Clipboard.setData(ClipboardData(text: json));
                if (sheetContext.mounted) {
                  Navigator.of(sheetContext).pop();
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Backup JSON copied to clipboard.'),
                    ),
                  );
                }
              },
              icon: const Icon(Icons.copy),
              label: const Text('Copy Backup JSON'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _openImportDialog(
    BuildContext context,
    MedCabinetStore store,
  ) async {
    final TextEditingController controller = TextEditingController();
    String? errorText;

    await showDialog<void>(
      context: context,
      builder: (BuildContext dialogContext) => StatefulBuilder(
        builder: (BuildContext ctx, StateSetter setState) => AlertDialog(
          title: const Text('Import Backup (JSON)'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              TextField(
                controller: controller,
                maxLines: 6,
                decoration: InputDecoration(
                  labelText: 'Paste MedCabinet backup JSON',
                  errorText: errorText,
                  alignLabelWithHint: true,
                ),
              ),
            ],
          ),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () {
                try {
                  store.importBackupJson(controller.text);
                  Navigator.of(dialogContext).pop();
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Backup restored successfully.'),
                    ),
                  );
                } on FormatException catch (e) {
                  setState(() => errorText = e.message);
                } catch (_) {
                  setState(
                    () => errorText = 'Could not parse backup JSON.',
                  );
                }
              },
              child: const Text('Restore'),
            ),
          ],
        ),
      ),
    );
    controller.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final MedCabinetStore store = MedCabinetScope.of(context);
    final TextTheme textTheme = Theme.of(context).textTheme;
    final NotificationPermissionStatus permission =
        store.notificationPermission;
    final bool notificationsBlocked =
        permission == NotificationPermissionStatus.denied ||
            permission == NotificationPermissionStatus.unavailable;

    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.sm,
            AppSpacing.lg,
            104,
          ),
          children: <Widget>[
            // Household profile (privacy-minimal)
            const SectionHeader(title: 'Household Profile'),
            AppCard(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.md,
                vertical: AppSpacing.xs,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const CircleAvatar(
                      child: Icon(Icons.home_outlined),
                    ),
                    title: Text(store.householdName),
                    subtitle: Text(
                      '${store.familyMembers.length} member label(s) · Tap to rename',
                    ),
                    trailing: const Icon(Icons.edit_outlined),
                    onTap: () => _editHouseholdName(context, store),
                  ),
                  const Divider(),
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: AppSpacing.sm),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Icon(Icons.privacy_tip_outlined, size: 18),
                        SizedBox(width: AppSpacing.sm),
                        Expanded(
                          child: Text(
                            'Privacy-first: MedCabinet only stores household labels and inventory records — no diagnoses or unnecessary personal medical information.',
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.xl),

            // Appearance & Language
            const SectionHeader(title: 'Appearance & Language'),
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text('Theme', style: textTheme.titleMedium),
                  const SizedBox(height: AppSpacing.sm),
                  SizedBox(
                    width: double.infinity,
                    child: SegmentedButton<ThemeMode>(
                      segments: const <ButtonSegment<ThemeMode>>[
                        ButtonSegment<ThemeMode>(
                          value: ThemeMode.system,
                          icon: Icon(Icons.brightness_auto_outlined),
                          label: Text('Auto'),
                        ),
                        ButtonSegment<ThemeMode>(
                          value: ThemeMode.light,
                          icon: Icon(Icons.light_mode_outlined),
                          label: Text('Light'),
                        ),
                        ButtonSegment<ThemeMode>(
                          value: ThemeMode.dark,
                          icon: Icon(Icons.dark_mode_outlined),
                          label: Text('Dark'),
                        ),
                      ],
                      selected: <ThemeMode>{store.themeMode},
                      onSelectionChanged: (Set<ThemeMode> selected) {
                        store.setThemeMode(selected.first);
                      },
                    ),
                  ),
                  const Divider(height: AppSpacing.xl),
                  Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: AppSpacing.md,
                    runSpacing: AppSpacing.xs,
                    children: <Widget>[
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text('Language', style: textTheme.titleMedium),
                          Text(
                            'Preferred display language',
                            style: textTheme.bodyMedium,
                          ),
                        ],
                      ),
                      DropdownButton<String>(
                        value: store.languageCode,
                        underline: const SizedBox.shrink(),
                        items: _languages
                            .map(
                              (MapEntry<String, String> entry) =>
                                  DropdownMenuItem<String>(
                                value: entry.key,
                                child: Text(entry.value),
                              ),
                            )
                            .toList(),
                        onChanged: (String? value) {
                          if (value != null) store.setLanguageCode(value);
                        },
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.xl),

            // Alerts & Local Notifications
            const SectionHeader(title: 'Alerts & Reminders'),
            if (notificationsBlocked)
              Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                child: AppCard(
                  borderColor: AppColors.warning,
                  padding: const EdgeInsets.all(AppSpacing.md),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      StatusBadge(
                        label: permission == NotificationPermissionStatus.denied
                            ? 'Permission Denied'
                            : 'Notifications Unavailable',
                        icon: Icons.notifications_off_outlined,
                        tone: BadgeTone.warning,
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        'In-app alerts are still fully available inside the Alerts tab.',
                        style: textTheme.bodyMedium,
                      ),
                    ],
                  ),
                ),
              ),
            AppCard(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.sm,
                vertical: AppSpacing.xs,
              ),
              child: Column(
                children: <Widget>[
                  SwitchListTile(
                    title: const Text('Local notifications'),
                    subtitle: const Text(
                      'Send expiry, low-stock, and disposal reminders',
                    ),
                    value: store.notificationsEnabled,
                    onChanged: (bool val) =>
                        _toggleNotifications(context, store, val),
                  ),
                  const Divider(),
                  ListTile(
                    title: const Text('Preferred reminder time'),
                    subtitle: Text(
                      _formatTime(context, store.preferredReminderTime),
                    ),
                    trailing: const Icon(Icons.access_time_outlined),
                    onTap: () => _pickReminderTime(context, store),
                  ),
                  const Divider(),
                  SwitchListTile(
                    title: const Text('Expiry alerts'),
                    subtitle: const Text(
                      'Warn before household medicines expire',
                    ),
                    value: store.enableExpiryAlerts,
                    onChanged: store.setEnableExpiryAlerts,
                  ),
                  const Divider(),
                  ListTile(
                    title: const Text('Expiry warning lead time'),
                    subtitle: Text(
                      'Alert ${store.expiryWarningDays} days before expiry',
                    ),
                    trailing: DropdownButton<int>(
                      value: store.expiryWarningDays,
                      underline: const SizedBox.shrink(),
                      items: const <int>[7, 14, 30, 60, 90]
                          .map(
                            (int days) => DropdownMenuItem<int>(
                              value: days,
                              child: Text('$days days'),
                            ),
                          )
                          .toList(),
                      onChanged: (int? value) {
                        if (value != null) store.setExpiryWarningDays(value);
                      },
                    ),
                  ),
                  const Divider(),
                  SwitchListTile(
                    title: const Text('Low-stock alerts'),
                    subtitle: const Text(
                      'Alert when quantities reach the threshold',
                    ),
                    value: store.enableLowStockAlerts,
                    onChanged: store.setEnableLowStockAlerts,
                  ),
                  const Divider(),
                  ListTile(
                    title: const Text('Default low-stock threshold'),
                    subtitle: Text(
                      'Used when a medicine does not set a custom limit (≤ ${store.defaultLowStockThreshold})',
                    ),
                    trailing: DropdownButton<int>(
                      value: store.defaultLowStockThreshold,
                      underline: const SizedBox.shrink(),
                      items: const <int>[1, 2, 3, 4, 5, 6, 8, 10, 15, 20]
                          .map(
                            (int count) => DropdownMenuItem<int>(
                              value: count,
                              child: Text('≤ $count'),
                            ),
                          )
                          .toList(),
                      onChanged: (int? value) {
                        if (value != null) {
                          store.setDefaultLowStockThreshold(value);
                        }
                      },
                    ),
                  ),
                  const Divider(),
                  SwitchListTile(
                    title: const Text('Disposal reminders'),
                    subtitle: const Text(
                      'Remind to check local disposal options for expired items',
                    ),
                    value: store.enableDisposalReminders,
                    onChanged: store.setEnableDisposalReminders,
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.xl),

            // Data Backup & Export
            const SectionHeader(
              title: 'Data Backup & Export',
              subtitle: 'Keep an offline JSON copy of your household inventory',
            ),
            AppCard(
              child: Wrap(
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.sm,
                children: <Widget>[
                  FilledButton.icon(
                    onPressed: () => _openExportSheet(context, store),
                    icon: const Icon(Icons.download_outlined),
                    label: const Text('Export JSON'),
                  ),
                  OutlinedButton.icon(
                    onPressed: () => _openImportDialog(context, store),
                    icon: const Icon(Icons.upload_outlined),
                    label: const Text('Import JSON'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.xl),

            // State previews
            const SectionHeader(
              title: 'Data & State Preview',
              subtitle: 'Quickly verify loading, error, and empty views on Home',
            ),
            AppCard(
              child: Wrap(
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.sm,
                children: <Widget>[
                  OutlinedButton.icon(
                    onPressed: () {
                      store.setLoadState(LoadState.loading);
                      onReturnHome?.call();
                    },
                    icon: const Icon(Icons.hourglass_top),
                    label: const Text('Preview Loading'),
                  ),
                  OutlinedButton.icon(
                    onPressed: () {
                      store.simulateError();
                      onReturnHome?.call();
                    },
                    icon: const Icon(Icons.error_outline),
                    label: const Text('Preview Error'),
                  ),
                  OutlinedButton.icon(
                    onPressed: () {
                      store.clearAllMedicinesForPreview();
                      onReturnHome?.call();
                    },
                    icon: const Icon(Icons.inbox_outlined),
                    label: const Text('Preview Empty'),
                  ),
                  FilledButton.tonalIcon(
                    onPressed: () {
                      store.restoreSampleData();
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Sample family cabinet data restored.'),
                        ),
                      );
                    },
                    icon: const Icon(Icons.restore),
                    label: const Text('Restore Sample Data'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.xl),

            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text('About MedCabinet', style: textTheme.titleMedium),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    'Version 0.3.0 · Built for accessible, privacy-first family medicine management.',
                    style: textTheme.bodyMedium,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
