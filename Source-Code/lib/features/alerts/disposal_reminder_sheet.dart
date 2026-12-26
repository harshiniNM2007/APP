import 'package:flutter/material.dart';

import '../../core/theme/app_spacing.dart';
import '../../core/utils/date_utils.dart';
import '../../core/widgets/app_card.dart';
import '../../data/med_cabinet_store.dart';
import '../../models/disposal_reminder.dart';

/// Modal sheet to mark a medicine as "Needs disposal" or "Disposed",
/// set a reminder date, and record a note.
class DisposalReminderSheet extends StatefulWidget {
  const DisposalReminderSheet({
    super.key,
    required this.medicineId,
    required this.medicineName,
    this.existingReminder,
    this.initialDisposed = false,
  });

  final String medicineId;
  final String medicineName;
  final DisposalReminder? existingReminder;
  final bool initialDisposed;

  @override
  State<DisposalReminderSheet> createState() => _DisposalReminderSheetState();
}

class _DisposalReminderSheetState extends State<DisposalReminderSheet> {
  late bool _isDisposed;
  late DateTime _reminderDate;
  late final TextEditingController _noteController;

  @override
  void initState() {
    super.initState();
    final DisposalReminder? r = widget.existingReminder;
    _isDisposed = r?.isCompleted ?? widget.initialDisposed;
    _reminderDate = r?.scheduledDate ??
        DateTime.now().add(const Duration(days: 3));
    _noteController = TextEditingController(text: r?.notes ?? '');
  }

  @override
  void dispose() {
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _pickReminderDate() async {
    final DateTime now = DateTime.now();
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _reminderDate,
      firstDate: DateTime(now.year - 1),
      lastDate: DateTime(now.year + 5),
      helpText: 'Select disposal reminder date',
    );
    if (picked != null) {
      setState(() => _reminderDate = AppDateUtils.dateOnly(picked));
    }
  }

  void _save() {
    final MedCabinetStore store = MedCabinetScope.of(context);
    final String rawNote = _noteController.text.trim();
    final String? note = rawNote.isEmpty ? null : rawNote;

    if (_isDisposed) {
      store.markMedicineDisposed(widget.medicineId, note: note);
    } else {
      store.markMedicineNeedsDisposal(
        widget.medicineId,
        reminderDate: _reminderDate,
        note: note,
      );
    }

    Navigator.of(context).pop();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          _isDisposed
              ? '${widget.medicineName} marked as Disposed.'
              : '${widget.medicineName} marked as Needs disposal.',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final double bottomInset = MediaQuery.of(context).viewInsets.bottom;
    final TextTheme textTheme = Theme.of(context).textTheme;

    return Padding(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.lg,
        0,
        AppSpacing.lg,
        bottomInset + AppSpacing.xl,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Text('Disposal Status', style: textTheme.headlineSmall),
            const SizedBox(height: 2),
            Text(widget.medicineName, style: textTheme.bodyMedium),
            const SizedBox(height: AppSpacing.md),

            // Location-neutral guidance (no blanket trash or flush instructions)
            const AppCard(
              padding: EdgeInsets.all(AppSpacing.md),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Icon(Icons.info_outline, size: 20),
                  SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Text(
                      'Disposal guidance varies by location. Please check with a local pharmacy or local medicine-waste guidance for safe disposal options.',
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.lg),

            SizedBox(
              width: double.infinity,
              child: SegmentedButton<bool>(
                segments: const <ButtonSegment<bool>>[
                  ButtonSegment<bool>(
                    value: false,
                    icon: Icon(Icons.schedule),
                    label: Text('Needs disposal'),
                  ),
                  ButtonSegment<bool>(
                    value: true,
                    icon: Icon(Icons.check_circle_outline),
                    label: Text('Disposed'),
                  ),
                ],
                selected: <bool>{_isDisposed},
                onSelectionChanged: (Set<bool> selected) {
                  setState(() => _isDisposed = selected.first);
                },
              ),
            ),
            const SizedBox(height: AppSpacing.lg),

            if (!_isDisposed) ...<Widget>[
              Text('Reminder date', style: textTheme.labelLarge),
              const SizedBox(height: AppSpacing.xs),
              OutlinedButton.icon(
                onPressed: _pickReminderDate,
                icon: const Icon(Icons.event_outlined),
                label: Text(AppDateUtils.formatShort(_reminderDate)),
              ),
              const SizedBox(height: AppSpacing.md),
            ],

            TextField(
              controller: _noteController,
              maxLines: 3,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                labelText: 'Note (optional)',
                hintText: 'e.g., Ask local pharmacy about take-back hours',
                alignLabelWithHint: true,
              ),
            ),
            const SizedBox(height: AppSpacing.xl),

            FilledButton.icon(
              onPressed: _save,
              icon: const Icon(Icons.check),
              label: const Text('Save Disposal Status'),
            ),
            const SizedBox(height: AppSpacing.xs),
            OutlinedButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Cancel'),
            ),
          ],
        ),
      ),
    );
  }
}
