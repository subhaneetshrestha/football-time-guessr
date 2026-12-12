/// Typed field access for decoded JSON. Every problem is a [FormatException]
/// that names the field, so a malformed payload never leaks a cast error.
extension JsonReader on Map<String, Object?> {
  String string(String key) => _read<String>(key);

  int integer(String key) => _read<int>(key);

  double number(String key) => _read<num>(key).toDouble();

  Map<String, Object?> object(String key) {
    final value = _read<Map<Object?, Object?>>(key);
    return value.cast<String, Object?>();
  }

  List<Map<String, Object?>> objectList(String key) {
    return _read<List<Object?>>(key).map((item) {
      if (item is! Map<Object?, Object?>) {
        throw FormatException('"$key" holds a non-object item');
      }
      return item.cast<String, Object?>();
    }).toList();
  }

  T enumValue<T extends Enum>(String key, List<T> values) {
    final name = string(key);
    for (final value in values) {
      if (value.name == name) return value;
    }
    throw FormatException('"$key" has unknown value "$name"');
  }

  T _read<T>(String key) {
    final value = this[key];
    if (value is! T) {
      throw FormatException('"$key" is missing or not a $T');
    }
    return value;
  }
}

Map<String, Object?> asJsonObject(Object? json) {
  if (json is! Map<Object?, Object?>) {
    throw const FormatException('The payload is not a JSON object');
  }
  return json.cast<String, Object?>();
}
