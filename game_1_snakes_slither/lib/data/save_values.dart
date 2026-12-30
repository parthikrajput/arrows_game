/// Tolerant reads from a save section. A damaged value counts as missing, so
/// one bad entry falls back to its default instead of stopping the app.
extension SaveValues on Map<String, dynamic> {
  int? intAt(String key) => switch (this[key]) {
    final int v => v,
    final double v when v.isFinite => v.toInt(),
    _ => null,
  };

  bool? boolAt(String key) => switch (this[key]) {
    final bool v => v,
    _ => null,
  };

  String? stringAt(String key) => switch (this[key]) {
    final String v => v,
    _ => null,
  };

  DateTime? dateAt(String key) => DateTime.tryParse(stringAt(key) ?? '');

  /// Entries of type [T]; anything else in the list is skipped.
  Iterable<T> listAt<T>(String key) => switch (this[key]) {
    final List<dynamic> v => v.whereType<T>(),
    _ => const [],
  };
}
