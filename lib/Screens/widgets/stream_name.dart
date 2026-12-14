// 🧩 Sections are saved as A–E. Students see them as STREAMS:
//   A → "Stream E1", B → "Stream E2" … E → "Stream E5"
String streamShort(Object? section) {
  final v = (section ?? '')
      .toString()
      .replaceAll(RegExp('section|stream', caseSensitive: false), '')
      .trim()
      .toUpperCase();
  if (RegExp(r'^[A-E]$').hasMatch(v)) return 'E${v.codeUnitAt(0) - 64}';
  if (RegExp(r'^E[1-5]$').hasMatch(v)) return v;
  return v == 'NONE' ? '' : v;
}

String streamName(Object? section) {
  final s = streamShort(section);
  return s.isEmpty ? '' : 'Stream $s';
}
