import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_tokens.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../l10n/l10n_context.dart';
import '../../domain/reminder_settings.dart';
import '../../domain/reminder_time.dart';
import '../controllers/reminder_controller.dart';
import '../controllers/reminder_notice.dart';

/// Offers the daily-round reminder, then lets the player move it or switch it
/// off and on. Shown once a round is finished.
class ReminderRow extends StatelessWidget {
  const ReminderRow({super.key, required this.controller});

  final ReminderController controller;

  Future<void> _pickTime(BuildContext context, ReminderTime current) async {
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: current.hour, minute: current.minute),
      helpText: context.l10n.reminderPickerHelp,
    );
    if (picked == null) return;
    await controller.setTime(
      ReminderTime(hour: picked.hour, minute: picked.minute),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final settings = controller.settings;
        final time = TimeOfDay(
          hour: settings.time.hour,
          minute: settings.time.minute,
        ).format(context);
        return Column(
          spacing: AppSpacing.space2,
          children: [
            switch (settings) {
              RemindersNotAsked() => _OptIn(
                time: time,
                onEnable: controller.enable,
              ),
              RemindersOn() || RemindersOff() => _Chosen(
                time: time,
                on: settings is RemindersOn,
                onToggle: (on) =>
                    on ? controller.enable() : controller.disable(),
                onChange: () => _pickTime(context, settings.time),
              ),
            },
            _NoticeText(controller.notice),
          ],
        );
      },
    );
  }
}

class _OptIn extends StatelessWidget {
  const _OptIn({required this.time, required this.onEnable});

  final String time;
  final VoidCallback onEnable;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Column(
      spacing: AppSpacing.space3,
      children: [
        Text(
          l10n.reminderOptInPrompt,
          style: Theme.of(context).textTheme.titleMedium,
          textAlign: TextAlign.center,
        ),
        AppButton(label: l10n.reminderEnable(time), onPressed: onEnable),
      ],
    );
  }
}

class _Chosen extends StatelessWidget {
  const _Chosen({
    required this.time,
    required this.on,
    required this.onToggle,
    required this.onChange,
  });

  final String time;
  final bool on;
  final ValueChanged<bool> onToggle;
  final VoidCallback onChange;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Wrap(
      alignment: WrapAlignment.center,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: AppSpacing.space2,
      children: [
        Semantics(
          label: l10n.reminderSwitchLabel(time),
          child: Switch(value: on, onChanged: onToggle),
        ),
        Text(time, style: Theme.of(context).textTheme.titleMedium),
        TextButton(onPressed: onChange, child: Text(l10n.reminderChange)),
      ],
    );
  }
}

class _NoticeText extends StatelessWidget {
  const _NoticeText(this.notice);

  final ReminderNotice notice;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final text = switch (notice) {
      NoReminderNotice() => null,
      ReminderPermissionDenied() => l10n.reminderPermissionDenied,
      ReminderScheduleFailed() => l10n.reminderScheduleFailed,
    };
    if (text == null) return const SizedBox.shrink();
    return Text(
      text,
      style: Theme.of(context).textTheme.bodyMedium,
      textAlign: TextAlign.center,
    );
  }
}
