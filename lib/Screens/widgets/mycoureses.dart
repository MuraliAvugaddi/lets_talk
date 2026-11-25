// 🌐 Which course(s) a student studies — ONE rule for the whole app
//   • has English / Hindi stages (current or finished) → those courses
//   • no stages yet (new student) → the language chosen at sign-up
//   • the admin opens the other course too → both
bool _anyOn(dynamic m) => m is Map && m.values.any((v) => v == true);

/// ['English'], ['Hindi'] or ['English', 'Hindi']
List<String> myCourses(Map u) {
  final english = _anyOn(u['englishAccess']) || _anyOn(u['englishDone']);
  final hindi = _anyOn(u['hindiAccess']) || _anyOn(u['hindiDone']);
  if (english || hindi) return [if (english) 'English', if (hindi) 'Hindi'];
  final chosen = (u['language'] ?? '').toString().toLowerCase();
  return [chosen == 'hindi' ? 'Hindi' : 'English'];
}