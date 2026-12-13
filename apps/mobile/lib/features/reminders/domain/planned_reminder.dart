class PlannedReminder {
  const PlannedReminder({required this.id, required this.fireAtUtc});

  final int id;
  final DateTime fireAtUtc;

  @override
  bool operator ==(Object other) =>
      other is PlannedReminder &&
      other.id == id &&
      other.fireAtUtc == fireAtUtc;

  @override
  int get hashCode => Object.hash(id, fireAtUtc);

  @override
  String toString() => 'PlannedReminder($id, $fireAtUtc)';
}
