/// One notification to schedule. It announces the round of its UTC date.
class PlannedReminder {
  const PlannedReminder({required this.id, required this.fireAtUtc});

  /// Days since 1970-01-01 of the round's UTC date, so scheduling the same
  /// round twice overwrites instead of duplicating.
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
