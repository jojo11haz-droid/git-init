// The words a professional's field uses for the people they work with, the
// same as the website (fieldNoun in public/index.html): physiotherapy says
// patient, sports player (athlète), recovery member (membre), schools student
// (élève), every other field client. Applied to the professional side's text.

const Map<String, String> _nounEn = {
  'physio': 'patient', 'therapy': 'client', 'neuropsych': 'client', 'speech': 'client',
  'kinesiology': 'client', 'osteo': 'client', 'occupational': 'client', 'nutrition': 'client',
  'fitness': 'client', 'sports': 'player', 'recovery': 'member', 'schools': 'student',
};

// French: [masculine, feminine].
const Map<String, List<String>> _nounFr = {
  'physio': ['patient', 'patiente'], 'therapy': ['client', 'cliente'],
  'neuropsych': ['client', 'cliente'], 'speech': ['client', 'cliente'],
  'kinesiology': ['client', 'cliente'], 'osteo': ['client', 'cliente'],
  'occupational': ['client', 'cliente'], 'nutrition': ['client', 'cliente'],
  'fitness': ['client', 'cliente'], 'sports': ['athlète', 'athlète'],
  'recovery': ['membre', 'membre'], 'schools': ['élève', 'élève'],
};

String _cap(String w, String p) =>
    (p == 'P' || p == 'C') ? w[0].toUpperCase() + w.substring(1) : w;

/// Swap "patient"/"client" in [str] for the [field]'s own word.
String fieldNoun(String str, String? field, bool fr) {
  if (field == null || !RegExp(r'atient|lient').hasMatch(str)) return str;
  if (fr) {
    final f = _nounFr[field];
    if (f == null) return str;
    const cl = {
      'schools': ['la classe', 'de la classe', 'classe'],
      'sports': ["l'équipe", "de l'équipe", 'équipe'],
      'recovery': ['le groupe', 'du groupe', 'groupe'],
    };
    final c = cl[field];
    if (c != null && RegExp('clientèle', caseSensitive: false).hasMatch(str)) {
      String capw(String m, String w) =>
          m[0] == m[0].toUpperCase() ? w[0].toUpperCase() + w.substring(1) : w;
      str = str
          .replaceAllMapped(RegExp(r'\b[Dd]e la clientèle'), (m) => capw(m[0]!, c[1]))
          .replaceAllMapped(RegExp(r'\b[Ll]a clientèle'), (m) => capw(m[0]!, c[0]))
          .replaceAllMapped(RegExp('[Cc]lientèle'), (m) => capw(m[0]!, c[2]));
    }
    if (RegExp(r'^[aeiouéèêh]', caseSensitive: false).hasMatch(f[0])) {
      final w = f[0];
      str = str.replaceAllMapped(
          RegExp(r'\b(ce|le|du|au|Ce|Le|Du|Au) (patient|client)(e?)(?![\wÀ-ÿ])'), (m) {
        final art = m[1]!;
        final a = art.toLowerCase();
        final up = art[0] == art[0].toUpperCase();
        final r = a == 'ce'
            ? 'cet $w'
            : a == 'le'
                ? "l'$w"
                : a == 'du'
                    ? "de l'$w"
                    : "à l'$w";
        return up ? r[0].toUpperCase() + r.substring(1) : r;
      });
    }
    return str.replaceAllMapped(
        RegExp(r'\b(P|p|C|c)(?:atient|lient)(e?)(s?)(?![\wÀ-ÿ-])'),
        (m) => _cap((m[2] ?? '').isNotEmpty ? f[1] : f[0], m[1]!) + (m[3] ?? ''));
  }
  final n = _nounEn[field];
  if (n == null) return str;
  return str.replaceAllMapped(RegExp(r'\b(P|p|C|c)(?:atient|lient)(s?)(?![\wÀ-ÿ-])'),
      (m) => _cap(n, m[1]!) + (m[2] ?? ''));
}

/// What the list of people is called in each field ("Your caseload",
/// "Your roster"…), as the website's dashboard titles it.
String caseloadTitle(String? field, bool fr) {
  const en = {'sports': 'Your roster', 'recovery': 'Your people', 'schools': 'Your students', 'fitness': 'Your clients'};
  const frm = {'sports': 'Votre équipe', 'recovery': 'Vos personnes', 'schools': 'Vos élèves', 'fitness': 'Vos clients'};
  return (fr ? frm : en)[field] ?? (fr ? 'Vos suivis' : 'Your caseload');
}

/// "on your caseload" in the field's words (used inside sentences).
String caseloadPhrase(String? field, bool fr) {
  const en = {'sports': 'on your roster', 'recovery': 'in your group', 'schools': 'in your class', 'fitness': 'on your client list'};
  const frm = {'sports': 'dans votre équipe', 'recovery': 'dans votre groupe', 'schools': 'dans votre classe', 'fitness': 'dans votre liste de clients'};
  return (fr ? frm : en)[field] ?? (fr ? 'dans vos suivis' : 'on your caseload');
}
