import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import 'api.dart';
import 'strings.dart';

/// One person on a professional's caseload, as the dashboard lists them.
class ProClient {
  ProClient(this.raw);
  final Map<String, dynamic> raw;

  String get id => raw['id'] as String;
  String get name => (raw['display_name'] as String?) ?? '';
  String? get inviteCode => raw['invite_code'] as String?;
  bool get joined => raw['invite_status'] == 'accepted';
  bool get left => raw['left_at'] != null;
  bool get needsAttention => raw['has_recent_risk'] == true;
  int get newCount => (raw['new_check_in_count'] as num?)?.toInt() ?? 0;
  int get total => (raw['check_in_count'] as num?)?.toInt() ?? 0;
  int? get lastMood => (raw['last_mood'] as num?)?.toInt();
  String? get note => raw['clinician_note'] as String?;
  DateTime? get lastCheckIn => _date(raw['last_check_in_at']);
  DateTime? get nextSession => _date(raw['next_session_at']);
  int get unreadReplies => (raw['unread_replies'] as num?)?.toInt() ?? 0;

  /// Same traffic light as the website: 'high' needs attention now, 'mid'
  /// doing okay, 'good' doing well, 'none' no check-ins yet. For pain-scored
  /// fields (physio and similar) a higher score is worse, so the scale flips.
  String status(bool pain) {
    if (needsAttention) return 'high';
    final m = lastMood;
    if (m == null) return 'none';
    if (pain) return m >= 7 ? 'high' : (m >= 4 ? 'mid' : 'good');
    return m <= 3 ? 'high' : (m <= 6 ? 'mid' : 'good');
  }

  static DateTime? _date(Object? v) =>
      v is String ? DateTime.tryParse(v)?.toLocal() : null;
}

/// One check-in, read-only, as the professional sees it.
class ProCheckIn {
  ProCheckIn(this.raw);
  final Map<String, dynamic> raw;

  DateTime get at =>
      DateTime.tryParse(raw['submitted_at'] as String? ?? '')?.toLocal() ??
      DateTime.now();
  int? get mood => (raw['mood_score'] as num?)?.toInt();
  bool get moodInferred => raw['mood_inferred'] == true;
  bool get risk => raw['risk_flag'] == true;
  String get id => '${raw['id']}';
  bool get hasVoice => raw['audio_upload_id'] != null;
  bool get hasPhoto => raw['photo_upload_id'] != null;
  String get summary =>
      (raw['summary_text'] as String?) ?? (raw['raw_text'] as String?) ?? '';
  List<String> get tags => {
        ...((raw['manual_tags'] as List?) ?? const []).map((e) => '$e'),
        ...((raw['auto_tags'] as List?) ?? const []).map((e) => '$e'),
      }.toList();
}

/// One message between a professional and a client.
class ProMessage {
  ProMessage(this.raw);
  final Map<String, dynamic> raw;

  String get body => (raw['body'] as String?) ?? '';
  bool get fromClient => raw['sender'] == 'client';
  bool get read => raw['read_at'] != null;
  DateTime get at =>
      DateTime.tryParse(raw['created_at'] as String? ?? '')?.toLocal() ??
      DateTime.now();
}

/// The professional side of the app: a therapist, physio, coach… signs in
/// with their Between account and sees their caseload. Kept apart from the
/// patient's AppState so the two never mix.
class ProState extends ChangeNotifier {
  ProState({ApiClient? api, FlutterSecureStorage? storage, String Function()? langOf})
      : _api = api ?? ApiClient(),
        _storage = storage ?? const FlutterSecureStorage() {
    _api.langOf = langOf;
  }

  static const _sessionKey = 'between_pro_session';
  static const _tourKey = 'between_pro_tour_seen';
  static const _fieldKey = 'between_pro_field';

  /// The site owner's account (the website's "Viewing Between for…" switch).
  bool owner = false;

  /// Premium branding (clinic name, logo, accent) is on for this account.
  bool brandPremium = false;

  /// The field the owner is previewing, or null for their own account.
  /// Keys match the server's FIELD_AS.
  String? fieldAs;

  static const fieldKeys = [
    'therapy', 'physio', 'kinesiology', 'osteo', 'occupational', 'neuropsych',
    'speech', 'nutrition', 'sports', 'fitness', 'schools', 'recovery',
  ];

  Future<void> setFieldAs(String? f) async {
    if (!owner) return;
    fieldAs = fieldKeys.contains(f) ? f : null;
    _api.field = fieldAs;
    try {
      if (fieldAs == null) {
        await _storage.delete(key: _fieldKey);
      } else {
        await _storage.write(key: _fieldKey, value: fieldAs);
      }
    } catch (_) {/* best effort */}
    notifyListeners();
    await loadClients();
  }

  Future<void> _applyOwner(Object? flag, [Object? premium]) async {
    owner = flag == true;
    brandPremium = premium == true;
    if (!owner) {
      fieldAs = null;
      _api.field = null;
      return;
    }
    try {
      final f = await _storage.read(key: _fieldKey);
      fieldAs = fieldKeys.contains(f) ? f : null;
    } catch (_) {
      fieldAs = null;
    }
    _api.field = fieldAs;
  }

  /// The professional walkthrough shows once on this phone (replayable from the menu).
  bool tourSeen = true;
  Future<void> markTourSeen() async {
    tourSeen = true;
    try {
      await _storage.write(key: _tourKey, value: '1');
    } catch (_) {/* best effort */}
    if (me != null && me!['tour_seen_at'] == null) {
      try {
        await _api.post('/api/auth/tour-seen');
        me!['tour_seen_at'] = DateTime.now().toIso8601String();
      } catch (_) {/* best effort */}
    }
  }

  /// Seen on this phone, or an account that already uses Between.
  bool get tourDone => tourSeen || returningAccount(me);

  final ApiClient _api;
  final FlutterSecureStorage _storage;

  /// The signed-in professional's API client, for the tool screens (session
  /// prep, notes, program, insights, settings and the owner's tools). It
  /// carries the session and, for the owner, the previewed field.
  ApiClient get api => _api;

  /// Re-read the account (after a settings change such as two-step sign-in).
  Future<void> refreshMe() async {
    try {
      final data = (await _api.get('/api/auth/me') as Map).cast<String, dynamic>();
      me = (data['clinician'] as Map).cast<String, dynamic>();
      brandPremium = data['brandPremium'] == true;
      notifyListeners();
    } catch (_) {/* keep what we had */}
  }

  Map<String, dynamic>? me;
  bool restoring = true;
  bool get signedIn => me != null;
  String get myName => (me?['name'] as String?) ?? '';

  /// The website's field key for this account (or the owner's preview):
  /// therapy, physio, kinesiology, osteo, occupational, neuropsych, speech,
  /// nutrition, sports, fitness, schools or recovery. Drives the words used
  /// for people, the list title, the scale and the program's name.
  String? get field {
    if (fieldAs != null) return fieldAs;
    final m = me;
    if (m == null) return null;
    switch (m['account_type']) {
      case 'mentor':
        return 'recovery';
      case 'school':
        return 'schools';
      case 'trainer':
        return 'fitness';
      case 'coach':
        final d = '${m['discipline'] ?? ''}';
        return fieldKeys.contains(d) ? d : 'sports';
      default:
        final d = '${m['discipline'] ?? ''}';
        return fieldKeys.contains(d) ? d : 'therapy';
    }
  }

  // Keep the shared strings in step with the signed-in account's field.
  @override
  void notifyListeners() {
    S.proField = signedIn ? field : null;
    super.notifyListeners();
  }

  /// Physio-style fields score pain (higher = worse), as on the website.
  /// When the owner previews a field, that field decides.
  bool get painMode => const ['physio', 'kinesiology', 'osteo', 'occupational']
      .contains(field);

  /// Set after a correct password when the account has two-step sign-in on.
  String? mfaToken;

  List<ProClient> clients = [];
  bool loadingClients = false;
  String? clientsError;

  Future<void> restore() async {
    try {
      tourSeen = (await _storage.read(key: _tourKey)) == '1';
    } catch (_) {/* default: show it */}
    try {
      final tok = await _storage.read(key: _sessionKey);
      if (tok != null) {
        _api.session = tok;
        final data = await _api.get('/api/auth/me');
        me = (data['clinician'] as Map).cast<String, dynamic>();
        await _applyOwner(data['owner'], data['brandPremium']);
      }
    } on ApiException catch (e) {
      if (e.status == 401) await _clear();
    } catch (_) {
      _api.session = null; // offline: stay signed out, keep the token
    }
    restoring = false;
    notifyListeners();
    if (signedIn) await loadClients();
  }

  Future<void> _start(Map<String, dynamic> data) async {
    final tok = data['sessionToken'] as String?;
    if (tok == null) throw ApiException(500, 'Sign-in did not complete.');
    _api.session = tok;
    await _storage.write(key: _sessionKey, value: tok);
    me = (data['clinician'] as Map).cast<String, dynamic>();
    await _applyOwner(data['owner'], data['brandPremium']);
    mfaToken = null;
    notifyListeners();
    await loadClients();
  }

  /// Returns true when signed in, false when an authenticator code is needed.
  Future<bool> login(String email, String password) async {
    final data = ((await _api.post('/api/auth/login',
            {'email': email, 'password': password})) as Map)
        .cast<String, dynamic>();
    if (data['mfaRequired'] == true) {
      mfaToken = data['mfaToken'] as String?;
      return false;
    }
    await _start(data);
    return true;
  }

  /// Signs in with the app's code or a backup code. Returns how many backup
  /// codes are left when a backup code was used, otherwise null.
  Future<int?> loginCode(String code) async {
    final data = ((await _api.post('/api/auth/login/mfa',
            {'mfaToken': mfaToken, 'code': code})) as Map)
        .cast<String, dynamic>();
    final left = data['usedBackupCode'] == true ? (data['backupCodesLeft'] as num?)?.toInt() ?? 0 : null;
    await _start(data);
    return left;
  }

  Future<void> _clear() async {
    _api.session = null;
    await _storage.delete(key: _sessionKey);
  }

  Future<void> logout() async {
    try {
      await _api.post('/api/auth/logout');
    } catch (_) {/* signing out locally either way */}
    await _clear();
    me = null;
    clients = [];
    owner = false;
    fieldAs = null;
    _api.field = null;
    notifyListeners();
  }

  Future<void> loadClients() async {
    loadingClients = true;
    clientsError = null;
    notifyListeners();
    try {
      final rows = (await _api.get('/api/patients')) as List;
      clients = rows
          .map((r) => ProClient((r as Map).cast<String, dynamic>()))
          .toList();
    } on ApiException catch (e) {
      if (e.status == 401) {
        await _clear();
        me = null;
      }
      clientsError = e.message;
    } catch (_) {
      clientsError = null; // offline: keep what we had
    }
    loadingClients = false;
    notifyListeners();
    await _loadUnreadCharts();
  }

  /// Charts brought in by a clinic setup (Between's private link), still
  /// waiting for the professional to confirm their patients agreed.
  int unreadCharts = 0;
  int unreadChartPeople = 0;

  Future<void> _loadUnreadCharts() async {
    if (me == null || me!['licence_verified'] != true) return;
    try {
      final r = (await _api.get('/api/clinic-setup/unread') as Map).cast<String, dynamic>();
      unreadCharts = (r['charts'] as num?)?.toInt() ?? 0;
      unreadChartPeople = (r['patients'] as num?)?.toInt() ?? 0;
      notifyListeners();
    } catch (_) {/* best effort */}
  }

  /// Confirm the patients agreed and have the charts read; returns how many.
  Future<int> readImportedCharts() async {
    final r = (await _api.post('/api/clinic-setup/read-charts', {'confirm': true}) as Map)
        .cast<String, dynamic>();
    unreadCharts = 0;
    unreadChartPeople = 0;
    notifyListeners();
    return (r['charts'] as num?)?.toInt() ?? 0;
  }

  /// Opening someone marks their check-ins read on the server, as on the site.
  Future<List<ProCheckIn>> checkIns(String clientId) async {
    final rows = (await _api.get('/api/patients/$clientId/check-ins')) as List;
    final c = clients.where((x) => x.id == clientId);
    if (c.isNotEmpty) c.first.raw['new_check_in_count'] = 0;
    notifyListeners();
    return rows
        .map((r) => ProCheckIn((r as Map).cast<String, dynamic>()))
        .toList();
  }

  /// Add someone by first name; returns them with their one-time invite code.
  Future<ProClient> addClient(String name) async {
    final data = ((await _api.post('/api/patients', {'displayName': name}))
            as Map)
        .cast<String, dynamic>();
    await loadClients();
    return ProClient(data);
  }

  /// The message thread with one person, oldest first. Opening it marks
  /// their replies read, as on the website.
  Future<({List<ProMessage> messages, bool connected})> messages(
      String clientId) async {
    final data = ((await _api.get('/api/patients/$clientId/messages')) as Map)
        .cast<String, dynamic>();
    final list = ((data['messages'] as List?) ?? const [])
        .map((m) => ProMessage((m as Map).cast<String, dynamic>()))
        .toList()
      ..sort((a, b) => a.at.compareTo(b.at));
    return (messages: list, connected: data['connected'] == true);
  }

  Future<void> sendMessage(String clientId, String body) async {
    await _api.post('/api/patients/$clientId/messages', {'body': body});
  }

  /// Set (or clear, with null) the next-session date, as on the website.
  Future<void> setNextSession(String clientId, DateTime? day) async {
    final d = day == null
        ? null
        : '${day.year}-${day.month.toString().padLeft(2, '0')}-${day.day.toString().padLeft(2, '0')}';
    await _api.post('/api/patients/$clientId/next-session', {'date': d});
    final c = clients.where((x) => x.id == clientId);
    if (c.isNotEmpty) c.first.raw['next_session_at'] = d;
    notifyListeners();
  }

  Future<void> saveNote(String clientId, String note) async {
    await _api.put('/api/patients/$clientId/note', {'note': note});
    final c = clients.where((x) => x.id == clientId);
    if (c.isNotEmpty) c.first.raw['clinician_note'] = note;
    notifyListeners();
  }
}
