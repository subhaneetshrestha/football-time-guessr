/// The localized words on a reminder notification.
class ReminderMessage {
  const ReminderMessage({
    required this.channelName,
    required this.title,
    required this.body,
  });

  final String channelName;
  final String title;
  final String body;
}
