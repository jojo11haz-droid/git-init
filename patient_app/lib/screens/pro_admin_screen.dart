import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../app_state.dart';
import '../pro_state.dart';
import '../pro_strings.dart';
import '../strings.dart';
import '../theme.dart';
import 'pro_settings_screen.dart' show ProCalendarHelp;
import 'pro_widgets.dart';

/// Opens a LinkedIn profile in the LinkedIn app when it's installed, and in the
/// browser only when it isn't, so it never opens in both.
Future<void> openLinkedIn(String url) async {
  final uri = Uri.tryParse(url);
  if (uri == null) return;
  try {
    if (await launchUrl(uri, mode: LaunchMode.externalNonBrowserApplication)) return;
  } catch (_) {}
  await launchUrl(uri, mode: LaunchMode.externalApplication);
}

// The site owner's tools, the same as on the website: overview, licence
// review, outreach, engagement, website traffic, demo requests, contact
// messages, notifications, billing check, storage and test sends. The server
// only answers these for the owner's own account.

Map<String, dynamic> _map(Object? v) =>
    v is Map ? v.cast<String, dynamic>() : <String, dynamic>{};
List<Map<String, dynamic>> _list(Object? v) =>
    v is List ? v.map(_map).toList() : <Map<String, dynamic>>[];

class ProAdminScreen extends StatelessWidget {
  const ProAdminScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>().s;
    Widget go(IconData icon, String title, Widget Function() page) => ListTile(
          leading: Icon(icon, color: BtwColors.moss),
          title: Text(title),
          trailing: const Icon(Icons.chevron_right_rounded),
          onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => page())),
        );
    Widget json(String title, String path) =>
        _JsonScreen(title: title, path: path);
    void preview(bool individual) {
      final pro = context.read<ProState>();
      // The professional's field behind the preview (the website's
      // PREVIEW_CLINICIAN): account type and discipline.
      const byField = {
        'therapy': ['therapist', null], 'recovery': ['mentor', null], 'schools': ['school', null],
        'fitness': ['trainer', null], 'sports': ['coach', 'sports'], 'physio': ['coach', 'physio'],
        'kinesiology': ['coach', 'kinesiology'], 'osteo': ['coach', 'osteo'],
        'occupational': ['coach', 'occupational'], 'neuropsych': ['coach', 'neuropsych'],
        'nutrition': ['coach', 'nutrition'], 'speech': ['coach', 'speech'],
      };
      final f = byField[pro.field] ?? const ['therapist', null];
      context.read<AppState>().startPreview(
        individual: individual,
        name: pro.myName.isEmpty ? 'You' : pro.myName,
        email: pro.me?['email'] as String?,
        clinicianAccountType: f[0],
        clinicianDiscipline: f[1],
      );
      Navigator.of(context).popUntil((r) => r.isFirst);
    }

    return ProPage(title: s.tAdmin, children: [
      ProCard(
        title: s.tPreviewLead,
        child: Column(children: [
          ListTile(
            leading: Icon(Icons.person_outline_rounded, color: BtwColors.moss),
            title: Text(s.tPreviewPatient),
            trailing: const Icon(Icons.chevron_right_rounded),
            onTap: () => preview(false),
          ),
          ListTile(
            leading: Icon(Icons.self_improvement_rounded, color: BtwColors.moss),
            title: Text(s.tPreviewIndividual),
            trailing: const Icon(Icons.chevron_right_rounded),
            onTap: () => preview(true),
          ),
        ]),
      ),
      ProCard(
        child: Column(children: [
          go(Icons.dashboard_outlined, s.tOverview, () => const _OverviewScreen()),
          go(Icons.badge_outlined, s.tLicence, () => const _LicenceScreen()),
          go(Icons.campaign_outlined, s.tOutreach, () => const ProOutreachScreen()),
          go(Icons.hub_outlined, s.tIntegrations, () => const _IntegrationsScreen()),
        ]),
      ),
      ProCard(
        child: Column(children: [
          go(Icons.show_chart_rounded, s.tEngagement, () => json(s.tEngagement, '/api/admin/engagement')),
          go(Icons.people_outline_rounded, '${s.tEngagement} · ${s.tTeam}',
              () => json('${s.tEngagement} · ${s.tTeam}', '/api/admin/engagement/by-clinician')),
          go(Icons.travel_explore_rounded, s.tSiteStats, () => json(s.tSiteStats, '/api/admin/site-stats?days=30')),
          go(Icons.event_available_outlined, s.tDemos, () => json(s.tDemos, '/api/admin/demo-requests')),
          go(Icons.mail_outline_rounded, s.tContact, () => json(s.tContact, '/api/admin/contact-messages')),
          go(Icons.notifications_none_rounded, s.tNotifications, () => json(s.tNotifications, '/api/admin/notifications')),
        ]),
      ),
      ProCard(
        child: Column(children: [
          go(Icons.receipt_long_outlined, s.tBillingCheck, () => json(s.tBillingCheck, '/api/admin/billing-check')),
          go(Icons.storage_rounded, s.tStorage, () => const _StorageScreen()),
          go(Icons.send_outlined, s.tTests, () => const _TestsScreen()),
        ]),
      ),
    ]);
  }
}

/// Any owner report, shown as label/value rows and cards.
class _JsonScreen extends StatelessWidget {
  const _JsonScreen({required this.title, required this.path});
  final String title, path;

  @override
  Widget build(BuildContext context) {
    return ProLoader<Object?>(
      pageTitle: title,
      load: () => proApi(context).get(path),
      builder: (ctx, d, reload) => ProPage(
        title: title,
        onRefresh: reload,
        children: [ProJsonView(d)],
      ),
    );
  }
}

class _OverviewScreen extends StatelessWidget {
  const _OverviewScreen();

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>().s;
    return ProLoader<Map<String, dynamic>>(
      pageTitle: s.tOverview,
      load: () async => _map(await proApi(context).get('/api/admin/overview')),
      builder: (ctx, d, reload) {
        final counts = _map(d['counts']);
        Widget stat(String k) => Container(
              width: 150,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: BtwColors.panel,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: BtwColors.line),
              ),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('${counts[k] ?? 0}',
                    style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: BtwColors.moss)),
                Text(proHumanKey(k), style: TextStyle(fontSize: 12, color: BtwColors.inkSoft)),
              ]),
            );
        return ProPage(title: s.tOverview, onRefresh: reload, children: [
          Wrap(spacing: 8, runSpacing: 8, children: [for (final k in counts.keys) stat(k)]),
          const SizedBox(height: 12),
          if (d['byType'] != null) ProCard(child: ProJsonView(d['byType'])),
        ]);
      },
    );
  }
}

class _LicenceScreen extends StatefulWidget {
  const _LicenceScreen();

  @override
  State<_LicenceScreen> createState() => _LicenceScreenState();
}

class _LicenceScreenState extends State<_LicenceScreen> {
  int _gen = 0;

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>().s;
    return ProLoader<List<Map<String, dynamic>>>(
      key: ValueKey(_gen),
      pageTitle: s.tLicence,
      load: () async => _list(await proApi(context).get('/api/admin/clinicians')),
      builder: (ctx, rows, reload) => ProPage(
        title: s.tLicence,
        onRefresh: reload,
        children: [
          if (rows.isEmpty) Text(s.tNothingYet, style: TextStyle(color: BtwColors.inkSoft)),
          for (final c in rows)
            ProCard(
              title: '${c['name'] ?? ''}',
              trailing: Text(c['licence_verified'] == true ? s.tVerified : s.tPending,
                  style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: c['licence_verified'] == true ? BtwColors.moss : BtwColors.clay)),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                for (final k in ['email', 'discipline', 'account_type', 'licence_order', 'licence_number', 'province', 'practice_name'])
                  if ('${c[k] ?? ''}'.isNotEmpty)
                    Text('${proHumanKey(k)}: ${c[k]}', style: const TextStyle(height: 1.5)),
                Align(
                  alignment: Alignment.centerRight,
                  child: c['licence_verified'] == true
                      ? TextButton(
                          onPressed: () async {
                            await proRun(ctx, () => proApi(ctx).post('/api/admin/clinicians/${c['id']}/verify', {'verified': false}));
                            setState(() => _gen++);
                          },
                          child: Text(s.tUnverify, style: TextStyle(color: BtwColors.clay)),
                        )
                      : FilledButton(
                          onPressed: () async {
                            await proRun(ctx, () => proApi(ctx).post('/api/admin/clinicians/${c['id']}/verify', {'verified': true}),
                                done: s.tVerified);
                            setState(() => _gen++);
                          },
                          child: Text(s.tVerify),
                        ),
                ),
              ]),
            ),
        ],
      ),
    );
  }
}

class _StorageScreen extends StatefulWidget {
  const _StorageScreen();

  @override
  State<_StorageScreen> createState() => _StorageScreenState();
}

class _StorageScreenState extends State<_StorageScreen> {
  int _gen = 0;
  Object? _purge;

  Future<void> _run(bool dryRun) async {
    final s = context.read<AppState>().s;
    if (!dryRun && !await proConfirm(context, title: s.tPurge, body: s.tAreYouSure, action: s.tDelete)) return;
    if (!mounted) return;
    final d = await proRun(context, () => proApi(context).post('/api/admin/purge-old-media', {'months': 12, 'dryRun': dryRun}));
    if (mounted && d != null) {
      setState(() {
        _purge = d;
        _gen++;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>().s;
    return ProPage(title: s.tStorage, children: [
      ProLoader<Object?>(
        key: ValueKey(_gen),
        load: () => proApi(context).get('/api/admin/storage'),
        builder: (ctx, d, _) => ProCard(child: ProJsonView(d)),
      ),
      Wrap(spacing: 8, runSpacing: 8, children: [
        OutlinedButton(onPressed: () => _run(true), child: Text(s.tPurgePreview)),
        TextButton(onPressed: () => _run(false), child: Text(s.tPurge, style: TextStyle(color: BtwColors.clay))),
      ]),
      if (_purge != null) ProCard(child: ProJsonView(_purge)),
    ]);
  }
}

class _TestsScreen extends StatefulWidget {
  const _TestsScreen();

  @override
  State<_TestsScreen> createState() => _TestsScreenState();
}

class _TestsScreenState extends State<_TestsScreen> {
  final _email = TextEditingController();
  final _phone = TextEditingController();
  Object? _result;

  @override
  void dispose() {
    _email.dispose();
    _phone.dispose();
    super.dispose();
  }

  Future<void> _send(String path, String to) async {
    final d = await proRun(context, () => proApi(context).post(path, {if (to.isNotEmpty) 'to': to}));
    if (mounted) setState(() => _result = d);
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>().s;
    return ProPage(title: s.tTests, children: [
      ProCard(
        title: s.tTestEmail,
        child: Column(children: [
          TextField(controller: _email, keyboardType: TextInputType.emailAddress, decoration: InputDecoration(labelText: s.tTestTo)),
          Align(
            alignment: Alignment.centerRight,
            child: FilledButton(onPressed: () => _send('/api/admin/test-email', _email.text.trim()), child: Text(s.tSend)),
          ),
        ]),
      ),
      ProCard(
        title: s.tTestSms,
        child: Column(children: [
          TextField(controller: _phone, keyboardType: TextInputType.phone, decoration: InputDecoration(labelText: s.tTestTo)),
          Align(
            alignment: Alignment.centerRight,
            child: FilledButton(onPressed: () => _send('/api/admin/test-sms', _phone.text.trim()), child: Text(s.tSend)),
          ),
        ]),
      ),
      if (_result != null) ProCard(child: ProJsonView(_result)),
    ]);
  }
}

// ---- Outreach ----

const _statuses = ['to_contact', 'emailed', 'followup1', 'followup2', 'replied', 'trial', 'customer', 'not_interested'];
const _professions = ['physio', 'psycho', 'kinesio', 'osteo', 'occupational', 'speech', 'nutrition', 'neuropsych', 'sports', 'school', 'fitness', 'other'];

/// The owner's clinic outreach list: search, filter by status, add, edit,
/// write an opening line from their website, see what Apollo sent.
class ProOutreachScreen extends StatefulWidget {
  const ProOutreachScreen({super.key});

  @override
  State<ProOutreachScreen> createState() => _ProOutreachScreenState();
}

class _ProOutreachScreenState extends State<ProOutreachScreen> {
  List<Map<String, dynamic>>? _leads;
  String? _error;
  String _status = '';
  bool _li = false; // the LinkedIn invitation list (the website's LinkedIn tab)
  // Booking software filter (from each clinic's website): '' = all, 'none', 'unchecked', or a name.
  String _sw = '';
  String? _swRun; // progress text while the website check runs

  static String _swOf(Map<String, dynamic> l) {
    final at = '${l['sched_at'] ?? ''}', v = '${l['sched'] ?? ''}';
    if (at.isEmpty) return 'unchecked';
    return (v.isEmpty || v == 'none' || v == 'error') ? 'none' : v;
  }

  // Start (or follow) the website check, then reload when it's done.
  Future<void> _detectSoftware() async {
    final s = context.read<AppState>().s;
    final api = proApi(context);
    final messenger = ScaffoldMessenger.of(context);
    final all = _leads ?? const <Map<String, dynamic>>[];
    final unchecked = all.where((l) => '${l['website'] ?? ''}'.trim().isNotEmpty && '${l['sched_at'] ?? ''}'.isEmpty).length;
    try {
      await api.post('/api/admin/outreach/detect-software', {'force': unchecked == 0});
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text('$e')));
      return;
    }
    if (mounted) setState(() => _swRun = s.tSwChecking(0, 0));
    while (mounted) {
      await Future<void>.delayed(const Duration(seconds: 3));
      if (!mounted) return;
      Map? j;
      try {
        final d = await api.get('/api/admin/outreach/detect-software');
        j = d is Map ? d : null;
      } catch (_) {}
      if (j == null || j['running'] != true) {
        if (!mounted) return;
        setState(() => _swRun = null);
        await _load();
        if (j != null) messenger.showSnackBar(SnackBar(content: Text(s.tSwDone(j['found'] as int? ?? 0, j['total'] as int? ?? 0))));
        return;
      }
      final done = j['done'] as int? ?? 0, total = j['total'] as int? ?? 0;
      setState(() => _swRun = s.tSwChecking(done, total));
    }
  }

  final _search = TextEditingController();

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final s = context.read<AppState>().s;
    try {
      final d = await proApi(context).get('/api/admin/outreach');
      if (mounted) setState(() => _leads = _list(d));
    } catch (e) {
      if (mounted) setState(() => _error = e is Exception ? '$e' : s.offlineError);
    }
  }

  // ---- LinkedIn invitations: same lists, order and note as the website ----
  static String _today() {
    final d = DateTime.now();
    return '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
  }

  String _liState(Map<String, dynamic> l) {
    String v(String k) => '${l[k] ?? ''}';
    if (v('li_ok').isNotEmpty) return 'connected';
    if (v('li_at').isNotEmpty) return 'sent';
    if (v('li_none').isNotEmpty) return 'notfound';
    return v('linkedin').isNotEmpty ? 'toinvite' : 'none';
  }

  bool _liOpen(Map<String, dynamic> l) => l['status'] != 'not_interested' && l['status'] != 'customer';
  bool _inSeq(Map<String, dynamic> l) =>
      l['status'] == 'to_contact' && '${l['notes'] ?? ''}'.contains('[Apollo sequence]');

  // Warm leads first (replied, then emailed), then the people who decide, then
  // the Montreal area, then by name.
  int _liRank(Map<String, dynamic> a, Map<String, dynamic> b) {
    int warm(Map<String, dynamic> l) => l['status'] == 'replied'
        ? 0
        : const ['emailed', 'followup1', 'followup2'].contains(l['status'])
            ? 1
            : _inSeq(l)
                ? 2
                : 3;
    final bossRe = RegExp(r'owner|propri|founder|fondat|direct|presiden|présiden|ceo|copropri|partner|associ|head|\bdg\b', caseSensitive: false);
    final nearRe = RegExp(
        r'montr[ée]al|laval|longueuil|brossard|pointe-claire|westmount|verdun|saint-laurent|outremont|ahuntsic|rosemont|plateau|lasalle|lachine|dorval|kirkland|beaconsfield|vaudreuil|boucherville|terrebonne|blainville|repentigny|saint-lambert|ndg|hochelaga|saint-henri|mont-royal|anjou|pierrefonds|candiac|chambly|mirabel|saint-j[ée]r[ôo]me|sainte-th[ée]r[èe]se|saint-constant|villeray',
        caseSensitive: false);
    int boss(Map<String, dynamic> l) => bossRe.hasMatch('${l['contact'] ?? ''}') ? 0 : 1;
    int near(Map<String, dynamic> l) => nearRe.hasMatch('${l['city'] ?? ''}') ? 0 : 1;
    final c = warm(a) - warm(b);
    if (c != 0) return c;
    final d = boss(a) - boss(b);
    if (d != 0) return d;
    final e = near(a) - near(b);
    if (e != 0) return e;
    return '${a['name']}'.compareTo('${b['name']}');
  }

  /// The connection note, word for word as the website writes it.
  String _liNote(Map<String, dynamic> l) {
    final first = '${l['contact'] ?? ''}'.split('(').first.trim().split(RegExp(r'\s+')).first.replaceAll(RegExp(r"[^\p{L}'-]", unicode: true), '');
    final mailed = _inSeq(l) || const ['emailed', 'followup1', 'followup2'].contains(l['status']);
    final hi = first.isEmpty ? '' : ' $first';
    if (l['lang'] == 'en') {
      return "Hi$hi, I'm Jack, founder of Between, a Montréal tool that helps clinics like yours see how clients are doing between sessions."
          "${mailed ? ' I sent you a short email this week; happy to connect here too.' : ' Happy to connect.'}";
    }
    return 'Bonjour$hi, je suis Jack, fondateur de Between, un outil montréalais qui aide les cliniques à suivre leurs clients entre les séances.'
        "${mailed ? ' Je vous ai écrit un court courriel cette semaine; ravi de vous suivre ici aussi.' : " Au plaisir d'échanger."}";
  }

  /// The thank-you message once they accept, word for word as the website writes it.
  String _liMsg(Map<String, dynamic> l) {
    final first = '${l['contact'] ?? ''}'.split('(').first.trim().split(RegExp(r'\s+')).first.replaceAll(RegExp(r"[^\p{L}'-]", unicode: true), '');
    const fields = {
      'physio': 'physio',
      'kinesio': 'kinesiology',
      'kinesiology': 'kinesiology',
      'osteo': 'osteopathy',
      'ot': 'occupational-therapy',
      'occupational': 'occupational-therapy',
      'speech': 'speech-therapy',
      'nutrition': 'nutrition',
      'neuropsych': 'neuropsychology',
      'sports': 'sports',
      'school': 'schools',
      'fitness': 'fitness',
    };
    final field = fields['${l['profession']}'] ?? 'therapy';
    final hi = first.isEmpty ? '' : ', $first';
    if (l['lang'] == 'en') {
      return "Thanks for connecting$hi! I built Between so clients can check in between sessions in under a minute, and you start the next one already knowing how their week went. "
          "Here's a 1-minute look: betweenpsych.com/$field#video. Happy to show you in 10 minutes if it's useful.";
    }
    return "Merci pour la connexion$hi! J'ai créé Between : entre les rencontres, les personnes suivies envoient un suivi d'une minute, et vous commencez la rencontre suivante en sachant déjà comment s'est passée leur semaine. "
        'Voici la vidéo d\'une minute : betweenpsych.com/fr/$field#video. Je vous le montre volontiers en 10 minutes.';
  }

  Future<void> _liMark(Map<String, dynamic> l, Map<String, dynamic> patch) async {
    final d = await proRun(context, () => proApi(context).patch('/api/admin/outreach/${l['id']}', patch));
    if (d != null) await _load();
  }

  List<Widget> _liSections(S s, List<Map<String, dynamic>> all) {
    final t = _today();
    final ready = all.where((l) => _liOpen(l) && _liState(l) == 'toinvite').toList()..sort(_liRank);
    final sent = all.where((l) => _liState(l) == 'sent').toList()
      ..sort((a, b) => '${a['li_at']}'.compareTo('${b['li_at']}'));
    final connected = all.where((l) => _liState(l) == 'connected').toList()
      ..sort((a, b) => '${b['li_ok']}'.compareTo('${a['li_ok']}'));
    bool messaged(Map<String, dynamic> l) => '${l['li_msg'] ?? ''}'.isNotEmpty;
    final toMessage = connected.where((l) => !messaged(l)).toList();
    final done = connected.where(messaged).toList()
      ..sort((a, b) => '${b['li_msg']}'.compareTo('${a['li_msg']}'));
    final sentToday = all.where((l) => l['li_at'] == t).length;
    Widget section(String title, String? hint, List<Map<String, dynamic>> ls) => ls.isEmpty
        ? const SizedBox.shrink()
        : Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            ProLabel('$title · ${ls.length}'),
            if (hint != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Text(hint, style: TextStyle(fontSize: 13, color: BtwColors.inkSoft)),
              ),
            for (final l in ls) _liCard(s, l, t),
          ]);
    // Accepted in the last 14 days (the website's banner): still to message first,
    // newest first; tap a name to open that clinic.
    final d14 = DateTime.now().subtract(const Duration(days: 14));
    final since = '${d14.year}-${d14.month.toString().padLeft(2, '0')}-${d14.day.toString().padLeft(2, '0')}';
    final recent = connected.where((l) => '${l['li_ok']}'.compareTo(since) >= 0).toList()
      ..sort((a, b) {
        final m = (messaged(a) ? 1 : 0) - (messaged(b) ? 1 : 0);
        return m != 0 ? m : '${b['li_ok']}'.compareTo('${a['li_ok']}');
      });
    final recentToMsg = recent.where((l) => !messaged(l)).length;
    // People who accepted but haven't had a message come first, then the day's
    // invitations (same order as the website).
    return [
      if (recent.isNotEmpty)
        Card(
          elevation: 0,
          color: BtwColors.panel,
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14), side: const BorderSide(color: Color(0xFF0A66C2))),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(s.tLiRecent(recent.length, recentToMsg),
                  style: const TextStyle(fontWeight: FontWeight.w600, color: Color(0xFF0A66C2))),
              const SizedBox(height: 8),
              Wrap(spacing: 6, runSpacing: 6, children: [
                for (final l in recent)
                  ActionChip(
                    label: Text('${messaged(l) ? '✓ ' : ''}${l['name'] ?? ''}'),
                    onPressed: () => _open(l),
                  ),
              ]),
            ]),
          ),
        ),
      section(s.tLiMessage, s.tLiMessageHint, toMessage),
      section(s.tLiToday, s.tLiTodayHint(sentToday), ready.take(20).toList()),
      section(s.tLiMore, null, ready.skip(20).toList()),
      section(s.tLiAccept, s.tLiAcceptHint, sent),
      section(s.tLiMessaged, s.tLiMessagedHint, done),
    ];
  }

  Widget _liCard(S s, Map<String, dynamic> l, String t) {
    final st = _liState(l);
    final who = [
      '${l['contact'] ?? ''}'.trim(),
      '${l['city'] ?? ''}'.trim(),
      if (st == 'sent') '${s.tLiSent} ${l['li_at']}',
      if (st == 'connected') '${s.tLiAccepted} ${l['li_ok']}',
      if (st == 'connected' && '${l['li_msg'] ?? ''}'.isNotEmpty) '${s.tLiMessagedOn} ${l['li_msg']}',
    ].where((x) => x.isNotEmpty).join(' · ');
    return Card(
      elevation: 0,
      color: BtwColors.panel,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14), side: BorderSide(color: BtwColors.line)),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 10, 10, 8),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          InkWell(
            onTap: () => _open(l),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('${l['name'] ?? ''}', style: const TextStyle(fontWeight: FontWeight.w600)),
              if (who.isNotEmpty) Text(who, style: TextStyle(fontSize: 13, color: BtwColors.inkSoft)),
            ]),
          ),
          Wrap(spacing: 4, children: [
            if (st == 'toinvite')
              TextButton.icon(
                onPressed: () async {
                  final messenger = ScaffoldMessenger.of(context);
                  if (await proCopy(_liNote(l))) messenger.showSnackBar(SnackBar(content: Text(s.tLiNoteCopied)));
                },
                icon: const Icon(Icons.copy_rounded, size: 16),
                label: Text(s.tLiCopyNote),
              ),
            if (st == 'connected' && '${l['li_msg'] ?? ''}'.isEmpty)
              TextButton.icon(
                onPressed: () async {
                  final messenger = ScaffoldMessenger.of(context);
                  if (await proCopy(_liMsg(l))) messenger.showSnackBar(SnackBar(content: Text(s.tLiMsgCopied)));
                },
                icon: const Icon(Icons.copy_rounded, size: 16),
                label: Text(s.tLiCopyMsg),
              ),
            if ('${l['linkedin'] ?? ''}'.isNotEmpty)
              TextButton.icon(
                onPressed: () => openLinkedIn('${l['linkedin']}'),
                icon: const Icon(Icons.open_in_new_rounded, size: 16),
                label: Text(s.tLiProfile),
              ),
            if (st == 'connected')
              TextButton.icon(
                onPressed: () => _liMark(l, {'li_msg': '${l['li_msg'] ?? ''}'.isEmpty ? t : ''}),
                icon: Icon('${l['li_msg'] ?? ''}'.isEmpty ? Icons.check_rounded : Icons.undo_rounded, size: 16),
                label: Text('${l['li_msg'] ?? ''}'.isEmpty ? s.tLiMessagedBtn : s.tUndo),
              ),
            if (st == 'toinvite')
              TextButton.icon(
                onPressed: () => _liMark(l, {'li_at': t}),
                icon: const Icon(Icons.send_rounded, size: 16),
                label: Text(s.tLiSent),
              ),
            if (st == 'sent')
              TextButton.icon(
                onPressed: () => _liMark(l, {'li_at': '${l['li_at']}', 'li_ok': t}),
                icon: const Icon(Icons.check_rounded, size: 16),
                label: Text(s.tLiAccepted),
              ),
          ]),
        ]),
      ),
    );
  }

  Future<void> _open(Map<String, dynamic>? lead) async {
    final changed = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => _LeadScreen(lead: lead)),
    );
    if (changed == true) await _load();
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>().s;
    final q = _search.text.trim().toLowerCase();
    final all = _leads ?? const <Map<String, dynamic>>[];
    final swCount = <String, int>{};
    for (final l in all) {
      final k = _swOf(l);
      swCount[k] = (swCount[k] ?? 0) + 1;
    }
    final swNames = swCount.keys.where((k) => k != 'none' && k != 'unchecked').toList()
      ..sort((a, b) => swCount[b]!.compareTo(swCount[a]!));
    final unchecked = all.where((l) => '${l['website'] ?? ''}'.trim().isNotEmpty && '${l['sched_at'] ?? ''}'.isEmpty).length;
    final shown = all.where((l) {
      if (_sw.isNotEmpty && _swOf(l) != _sw) return false;
      if (_status.isNotEmpty && l['status'] != _status) return false;
      if (q.isEmpty) return true;
      return ['name', 'contact', 'city', 'email'].any((k) => '${l[k] ?? ''}'.toLowerCase().contains(q));
    }).toList();
    int count(String st) => all.where((l) => l['status'] == st).length;
    return Scaffold(
      appBar: AppBar(title: Text(s.tOutreach)),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _open(null),
        backgroundColor: BtwColors.moss,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add_rounded),
        label: Text(s.tLeadAdd),
      ),
      body: SafeArea(
        child: RefreshIndicator(
          color: BtwColors.moss,
          onRefresh: _load,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(18, 8, 18, 96),
            children: [
              if (_error != null) Text(_error!, style: TextStyle(color: BtwColors.clay)),
              if (_leads == null && _error == null)
                Padding(padding: EdgeInsets.all(32), child: Center(child: CircularProgressIndicator(color: BtwColors.moss))),
              TextField(
                controller: _search,
                onChanged: (_) => setState(() {}),
                decoration: InputDecoration(hintText: s.tLeadSearch, prefixIcon: const Icon(Icons.search_rounded), isDense: true),
              ),
              const SizedBox(height: 10),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(children: [
                  Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: ChoiceChip(
                      avatar: const Icon(Icons.people_alt_outlined, size: 16),
                      label: Text('LinkedIn ${all.where((l) => _liOpen(l) && (_liState(l) == 'toinvite' || _liState(l) == 'sent')).length}'),
                      selected: _li,
                      onSelected: (_) => setState(() => _li = !_li),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: ChoiceChip(
                      label: Text('${s.tAll} ${all.length}'),
                      selected: _status.isEmpty && !_li,
                      onSelected: (_) => setState(() {
                        _status = '';
                        _li = false;
                      }),
                    ),
                  ),
                  for (final st in _statuses)
                    Padding(
                      padding: const EdgeInsets.only(right: 6),
                      child: ChoiceChip(
                        label: Text('${s.tOutreachStatus(st)} ${count(st)}'),
                        selected: _status == st && !_li,
                        onSelected: (_) => setState(() {
                          _status = st;
                          _li = false;
                        }),
                      ),
                    ),
                ]),
              ),
              const SizedBox(height: 6),
              // Booking software (from each clinic's website): one small menu, as on the
              // website's dropdown; the website check is its last item.
              Align(
                alignment: Alignment.centerLeft,
                child: PopupMenuButton<String>(
                  tooltip: s.tSwFilter,
                  onSelected: (v) {
                    if (v == '_detect') {
                      _detectSoftware();
                    } else {
                      setState(() => _sw = v);
                    }
                  },
                  itemBuilder: (_) => [
                    CheckedPopupMenuItem(value: '', checked: _sw.isEmpty, child: Text(s.tSwAny)),
                    for (final k in [...swNames, if (swCount['none'] != null) 'none', if (swCount['unchecked'] != null) 'unchecked'])
                      CheckedPopupMenuItem(
                        value: k,
                        checked: _sw == k,
                        child: Text('${k == 'none' ? s.tSwNone : k == 'unchecked' ? s.tSwUnchecked : k} (${swCount[k]})'),
                      ),
                    const PopupMenuDivider(),
                    PopupMenuItem(
                      value: '_detect',
                      enabled: _swRun == null && _leads != null,
                      child: Text(unchecked > 0 ? s.tSwDetect(unchecked) : s.tSwRecheck),
                    ),
                  ],
                  child: Chip(
                    avatar: _swRun != null
                        ? SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2, color: BtwColors.moss))
                        : const Icon(Icons.event_available_outlined, size: 16),
                    label: Text(_swRun ??
                        '${_sw.isEmpty ? s.tSwAny : _sw == 'none' ? s.tSwNone : _sw == 'unchecked' ? s.tSwUnchecked : _sw} ▾'),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              if (_li) ..._liSections(s, all),
              if (!_li)
              for (final l in shown)
                Card(
                  elevation: 0,
                  color: BtwColors.panel,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14), side: BorderSide(color: BtwColors.line)),
                  child: ListTile(
                    title: Text('${l['name'] ?? ''}', style: const TextStyle(fontWeight: FontWeight.w600)),
                    subtitle: Text([
                      s.tOutreachStatus('${l['status']}'),
                      '${l['city'] ?? ''}',
                      if (!const ['unchecked', 'none'].contains(_swOf(l))) '📅 ${_swOf(l)}',
                      if ('${l['next'] ?? ''}'.isNotEmpty) '→ ${l['next']}',
                    ].where((t) => t.isNotEmpty).join(' · ')),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () => _open(l),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _LeadScreen extends StatefulWidget {
  const _LeadScreen({required this.lead});
  final Map<String, dynamic>? lead;

  @override
  State<_LeadScreen> createState() => _LeadScreenState();
}

class _LeadScreenState extends State<_LeadScreen> {
  static const _text = ['name', 'contact', 'city', 'email', 'phone', 'website', 'linkedin', 'notes'];
  final Map<String, TextEditingController> _c = {};
  String _status = 'to_contact', _profession = 'other', _lang = 'fr', _next = '', _last = '';
  bool _changed = false;
  Map<String, dynamic>? _opener;
  List<Map<String, dynamic>>? _apollo;
  bool? _apolloOn;

  bool get _isNew => widget.lead == null;
  String get _id => '${widget.lead?['id'] ?? ''}';

  @override
  void initState() {
    super.initState();
    final l = widget.lead ?? const <String, dynamic>{};
    for (final k in _text) {
      _c[k] = TextEditingController(text: '${l[k] ?? ''}');
    }
    _status = _statuses.contains(l['status']) ? '${l['status']}' : 'to_contact';
    _profession = _professions.contains(l['profession']) ? '${l['profession']}' : 'other';
    _lang = l['lang'] == 'en' ? 'en' : 'fr';
    _next = '${l['next'] ?? ''}';
    _last = '${l['last'] ?? ''}';
  }

  @override
  void dispose() {
    for (final c in _c.values) {
      c.dispose();
    }
    super.dispose();
  }

  Map<String, dynamic> _body() => {
        for (final k in _text) k: _c[k]!.text.trim(),
        'status': _status,
        'profession': _profession,
        'lang': _lang,
        'next': _next,
        'last': _last,
      };

  Future<void> _save() async {
    final s = context.read<AppState>().s;
    final nav = Navigator.of(context);
    final d = await proRun(
        context,
        () => _isNew
            ? proApi(context).post('/api/admin/outreach', _body())
            : proApi(context).patch('/api/admin/outreach/$_id', _body()),
        done: s.tSaved);
    if (d != null) {
      _changed = true;
      if (_isNew) nav.pop(true);
    }
  }

  Future<void> _delete() async {
    final s = context.read<AppState>().s;
    if (!await proConfirm(context, title: s.tDelete, body: s.tAreYouSure, action: s.tDelete)) return;
    if (!mounted) return;
    final nav = Navigator.of(context);
    final d = await proRun(context, () => proApi(context).delete('/api/admin/outreach/$_id'));
    if (d != null) nav.pop(true);
  }

  Future<void> _writeOpener() async {
    final d = await proRun(context, () => proApi(context).post('/api/admin/outreach/$_id/opener'));
    if (d != null && mounted) setState(() => _opener = _map(d));
  }

  Future<void> _loadApollo() async {
    final d = await proRun(context, () => proApi(context).get('/api/admin/outreach/$_id/apollo'));
    if (d != null && mounted) {
      final m = _map(d);
      setState(() {
        _apolloOn = m['configured'] == true;
        _apollo = _list(m['emails']);
      });
    }
  }

  Future<void> _pickDate(bool next) async {
    final now = DateTime.now();
    final cur = DateTime.tryParse(next ? _next : _last);
    final d = await showDatePicker(
      context: context,
      initialDate: cur ?? now,
      firstDate: DateTime(now.year - 2),
      lastDate: DateTime(now.year + 2),
    );
    if (d == null) return;
    final v = '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
    setState(() {
      if (next) {
        _next = v;
      } else {
        _last = v;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>().s;
    final labels = {
      'name': s.tLeadName, 'contact': s.tLeadContact, 'city': s.tLeadCity, 'email': s.tLeadEmail,
      'phone': s.tLeadPhone, 'website': s.tLeadWebsite, 'linkedin': s.tLeadLinkedin, 'notes': s.tLeadNotes,
    };
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) Navigator.of(context).pop(_changed);
      },
      child: ProPage(
        title: _isNew ? s.tLeadAdd : '${widget.lead?['name'] ?? ''}',
        actions: [
          if (!_isNew)
            IconButton(tooltip: s.tDelete, icon: const Icon(Icons.delete_outline_rounded), onPressed: _delete),
        ],
        children: [
          ProCard(
            child: Column(children: [
              DropdownButtonFormField<String>(
                initialValue: _status,
                isExpanded: true,
                decoration: InputDecoration(labelText: s.tLeadStatus),
                items: [for (final st in _statuses) DropdownMenuItem(value: st, child: Text(s.tOutreachStatus(st)))],
                onChanged: (v) => setState(() => _status = v ?? _status),
              ),
              DropdownButtonFormField<String>(
                initialValue: _profession,
                isExpanded: true,
                decoration: InputDecoration(labelText: s.tLeadProfession),
                items: [for (final p in _professions) DropdownMenuItem(value: p, child: Text(s.tOutreachProfession(p)))],
                onChanged: (v) => setState(() => _profession = v ?? _profession),
              ),
              DropdownButtonFormField<String>(
                initialValue: _lang,
                decoration: InputDecoration(labelText: s.tLeadLang),
                items: const [
                  DropdownMenuItem(value: 'fr', child: Text('Français')),
                  DropdownMenuItem(value: 'en', child: Text('English')),
                ],
                onChanged: (v) => setState(() => _lang = v ?? _lang),
              ),
              for (final k in _text)
                TextField(
                  controller: _c[k],
                  minLines: k == 'notes' ? 3 : 1,
                  maxLines: k == 'notes' ? 10 : 1,
                  keyboardType: k == 'email'
                      ? TextInputType.emailAddress
                      : (k == 'website' || k == 'linkedin')
                          ? TextInputType.url
                          : (k == 'phone' ? TextInputType.phone : TextInputType.text),
                  decoration: InputDecoration(labelText: labels[k]),
                ),
              const SizedBox(height: 8),
              Row(children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => _pickDate(true),
                    child: Text('${s.tLeadNext}: ${_next.isEmpty ? '—' : _next}'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => _pickDate(false),
                    child: Text('${s.tLeadLast}: ${_last.isEmpty ? '—' : _last}'),
                  ),
                ),
              ]),
              const SizedBox(height: 10),
              Align(
                alignment: Alignment.centerRight,
                child: FilledButton(onPressed: _save, child: Text(s.tSave)),
              ),
            ]),
          ),
          if (!_isNew) ...[
            Wrap(spacing: 8, runSpacing: 8, children: [
              if (_c['email']!.text.isNotEmpty)
                OutlinedButton.icon(
                  onPressed: () => launchUrl(Uri(scheme: 'mailto', path: _c['email']!.text.trim())),
                  icon: const Icon(Icons.mail_outline_rounded, size: 18),
                  label: Text(s.tLeadEmail),
                ),
              if (_c['website']!.text.isNotEmpty)
                OutlinedButton.icon(
                  onPressed: () {
                    final w = _c['website']!.text.trim();
                    launchUrl(Uri.parse(w.startsWith('http') ? w : 'https://$w'), mode: LaunchMode.externalApplication);
                  },
                  icon: const Icon(Icons.language_rounded, size: 18),
                  label: Text(s.tLeadWebsite),
                ),
              if (_c['linkedin']!.text.isNotEmpty)
                OutlinedButton.icon(
                  onPressed: () => openLinkedIn(_c['linkedin']!.text.trim()),
                  icon: const Icon(Icons.link_rounded, size: 18),
                  label: Text(s.tLeadLinkedin),
                ),
              OutlinedButton.icon(
                onPressed: _writeOpener,
                icon: const Icon(Icons.auto_awesome_rounded, size: 18),
                label: Text(s.tLeadOpener),
              ),
              OutlinedButton.icon(
                onPressed: _loadApollo,
                icon: const Icon(Icons.outbox_outlined, size: 18),
                label: Text(s.tLeadApollo),
              ),
            ]),
            const SizedBox(height: 10),
            if (_opener != null)
              ProCard(
                title: s.tLeadOpener,
                trailing: ProCopyButton('${_opener!['line'] ?? ''}'),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  SelectableText('${_opener!['line'] ?? ''}', style: const TextStyle(height: 1.45)),
                  if ('${_opener!['quote'] ?? ''}'.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Text('“${_opener!['quote']}”',
                          style: TextStyle(color: BtwColors.inkSoft, fontStyle: FontStyle.italic)),
                    ),
                  if ('${_opener!['source'] ?? ''}'.isNotEmpty)
                    Text('${_opener!['source']}', style: TextStyle(color: BtwColors.inkSoft, fontSize: 12)),
                ]),
              ),
            if (_apolloOn == false) ProCard(child: Text(s.tLeadApolloOff)),
            if (_apollo != null && _apolloOn == true)
              ProCard(
                title: s.tLeadApollo,
                child: _apollo!.isEmpty
                    ? Text(s.tNothingYet, style: TextStyle(color: BtwColors.inkSoft))
                    : Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        for (final e in _apollo!)
                          ExpansionTile(
                            tilePadding: EdgeInsets.zero,
                            title: Text('${e['subject'] ?? ''}', style: const TextStyle(fontWeight: FontWeight.w600)),
                            subtitle: Text([
                              '${e['status'] ?? ''}',
                              '${e['sent_at'] ?? e['scheduled_at'] ?? ''}'.split('T').first,
                              if (e['opened'] == true) 'opened',
                              if (e['replied'] == true) 'replied',
                              if (e['bounced'] == true) 'bounced',
                            ].where((t) => t.isNotEmpty).join(' · ')),
                            children: [
                              Align(
                                alignment: Alignment.centerLeft,
                                child: SelectableText('${e['body'] ?? ''}', style: const TextStyle(height: 1.45)),
                              ),
                              if ('${e['failure'] ?? ''}'.isNotEmpty)
                                Text('${e['failure']}', style: TextStyle(color: BtwColors.clay)),
                            ],
                          ),
                      ]),
              ),
          ],
        ],
      ),
    );
  }
}

/// The website's "Integrations demo": what a clinic sees when it links its
/// calendar or sends its patient files, run on sample data. Nothing is saved.
class _IntegrationsScreen extends StatefulWidget {
  const _IntegrationsScreen();

  @override
  State<_IntegrationsScreen> createState() => _IntegrationsScreenState();
}

class _IntegrationsScreenState extends State<_IntegrationsScreen> {
  bool _files = false;
  String? _kind;
  Map<String, dynamic>? _d;
  bool _busy = false;

  Future<void> _run(String kind) async {
    setState(() {
      _kind = kind;
      _busy = true;
    });
    final d = await proRun(context, () => proApi(context).post('/api/admin/integrations/import-demo', {'kind': kind}));
    if (!mounted) return;
    setState(() {
      _busy = false;
      _d = d is Map ? d.cast<String, dynamic>() : null;
    });
  }

  Future<void> _openTest(bool fr) async {
    final d = await proRun(context, () => proApi(context).post('/api/admin/clinic-setups', {
          'test': true,
          'practice': fr ? 'Clinique démo' : 'Demo clinic',
          'lang': fr ? 'fr' : 'en',
        }));
    final link = d is Map ? '${d['link'] ?? ''}' : '';
    if (link.isNotEmpty) await launchUrl(Uri.parse(link), mode: LaunchMode.externalApplication);
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>().s;
    final fr = s.isFr;
    final soft = TextStyle(color: BtwColors.inkSoft, height: 1.4);
    final how = fr
        ? [
            'Vous créez un lien privé : Prospection → Préparer une clinique.',
            'La clinique crée son compte sur cette page.',
            'Elle choisit son logiciel : Between lui dit où est le bouton d’exportation, ou écrit pour elle la demande à envoyer au soutien du logiciel.',
            'Elle dépose l’exportation (un zip, des fichiers ou un dossier). Between classe chaque dossier sous le bon patient. Vous ne voyez que les totaux.',
          ]
        : [
            'You make a private link: Outreach → Set up a clinic.',
            'The clinic makes its account on that page.',
            'They pick their software: Between shows where its export button is, or writes the request to send to the software’s support.',
            'They drop the export (one zip, files or a folder). Between files each chart under the right patient. You only see the counts.',
          ];
    const kinds = ['jane', 'cliniko', 'folders', 'xml'];
    String kindLabel(String k) => switch (k) {
          'jane' => 'Jane',
          'cliniko' => 'Cliniko',
          'folders' => fr ? 'Un dossier par patient' : 'A folder per patient',
          _ => 'XML',
        };
    return ProPage(title: s.tIntegrations, children: [
      Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Text(
            fr
                ? 'Voyez exactement ce que voit une clinique, avec des données d’exemple. Rien n’est enregistré : vous pouvez le montrer en rencontre.'
                : 'See exactly what a clinic sees, with sample data. Nothing here is saved, so it’s safe to show in a meeting.',
            style: soft),
      ),
      SegmentedButton<bool>(
        segments: [
          ButtonSegment(value: false, icon: const Icon(Icons.calendar_month_outlined), label: Text(fr ? 'Calendrier' : 'Calendar')),
          ButtonSegment(value: true, icon: const Icon(Icons.folder_outlined), label: Text(fr ? 'Dossiers' : 'Patient files')),
        ],
        selected: {_files},
        onSelectionChanged: (v) => setState(() => _files = v.first),
      ),
      const SizedBox(height: 12),
      if (!_files) const ProCalendarHelp(),
      if (_files) ...[
        ProCard(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            for (var i = 0; i < how.length; i++)
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  SizedBox(width: 22, child: Text('${i + 1}.', style: const TextStyle(fontWeight: FontWeight.w600))),
                  Expanded(child: Text(how[i], style: const TextStyle(height: 1.4))),
                ]),
              ),
            const SizedBox(height: 6),
            Text(fr ? 'Lancer une exportation d’exemple :' : 'Run a sample export:',
                style: const TextStyle(fontWeight: FontWeight.w600)),
            const SizedBox(height: 6),
            Wrap(spacing: 8, runSpacing: 8, children: [
              for (final k in kinds)
                ChoiceChip(
                  label: Text(kindLabel(k)),
                  selected: _kind == k,
                  onSelected: _busy ? null : (_) => _run(k),
                ),
            ]),
            if (_d != null) ..._result(_d!, fr, soft),
            const SizedBox(height: 10),
            OutlinedButton.icon(
              onPressed: () => _openTest(fr),
              icon: const Icon(Icons.science_outlined),
              label: Text(fr ? 'Ouvrir la page de la clinique (test)' : 'Open the clinic’s page (test clinic)'),
            ),
          ]),
        ),
      ],
    ]);
  }

  List<Widget> _result(Map<String, dynamic> d, bool fr, TextStyle soft) {
    final files = (d['files'] as List? ?? const []).map((e) => '$e').toList();
    final patients = (d['patients'] as List? ?? const []).whereType<Map>().toList();
    final small = soft.copyWith(fontSize: 12);
    return [
      const SizedBox(height: 12),
      Container(
        width: double.infinity,
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          border: Border.all(color: BtwColors.line),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(fr ? 'L’exportation de la clinique (${files.length} fichiers)' : 'The clinic’s export (${files.length} files)',
              style: TextStyle(color: BtwColors.inkSoft, fontWeight: FontWeight.w600)),
          const SizedBox(height: 4),
          for (final f in files) Text('• $f', style: small),
          const SizedBox(height: 10),
          Text('→ Between', style: TextStyle(color: BtwColors.inkSoft, fontWeight: FontWeight.w600)),
          const SizedBox(height: 4),
          if (patients.isEmpty)
            Text(
                d['xml'] == true
                    ? (fr
                        ? 'Des fichiers XML seulement : Between ne les lit pas encore. La clinique voit un message lui demandant ses dossiers en PDF.'
                        : 'XML files only: Between can’t read these yet. The clinic sees a message asking for its charts as PDFs.')
                    : (fr ? 'Aucun dossier trouvé.' : 'No charts found.'),
                style: const TextStyle(height: 1.4)),
          for (final p in patients)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 5),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('${p['name']}',
                    style: TextStyle(
                        fontWeight: FontWeight.w600, color: p['unnamed'] == true ? BtwColors.inkSoft : BtwColors.moss)),
                for (final f in (p['files'] as List? ?? const []).whereType<Map>())
                  Text(
                      (f['notes'] as num? ?? 0) > 0
                          ? (fr
                              ? '${f['notes']} notes du tableur → 1 PDF (${f['file']})'
                              : '${f['notes']} notes from the spreadsheet → 1 PDF (${f['file']})')
                          : '${f['file']}',
                      style: small),
              ]),
            ),
          if (patients.isNotEmpty) ...[
            const SizedBox(height: 6),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(color: BtwColors.mossLight, borderRadius: BorderRadius.circular(10)),
              child: Text(
                fr
                    ? '${patients.length} patients, ${d['charts']} dossiers. ${(d['fromSheet'] as num? ?? 0) > 0 ? 'Les noms viennent de la liste dans l’exportation. ' : ''}Un fichier sans nom devient son propre patient « Sans nom » que la clinique peut renommer.'
                    : '${patients.length} patients, ${d['charts']} charts. ${(d['fromSheet'] as num? ?? 0) > 0 ? 'Names come from the list inside the export. ' : ''}A file with no name becomes its own “Unnamed” patient the clinic can rename.',
                style: const TextStyle(height: 1.4),
              ),
            ),
          ],
          const SizedBox(height: 8),
          Text(fr ? 'Ceci n’est qu’un aperçu : rien n’a été enregistré.' : 'This is only a preview: nothing was saved.', style: small),
        ]),
      ),
    ];
  }
}
