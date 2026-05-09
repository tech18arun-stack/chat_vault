bool parseBool(dynamic v) {
  if (v == null) return false;
  if (v is bool) return v;
  if (v is int) return v != 0;
  if (v is String) return v.toLowerCase() == 'true';
  return false;
}

DateTime? parseDate(dynamic v) {
  if (v == null) return null;

  try {
    return DateTime.parse(v.toString());
  } catch (_) {
    return null;
  }
}

List<String> parseStringList(dynamic v) {
  if (v == null) return const [];
  if (v is List) return v.map((e) => e.toString()).toList();
  return const [];
}
