import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../api.dart' show resolveApiUri;
import '../app_state.dart';
import '../pro_state.dart';
import '../pro_strings.dart';
import '../theme.dart';
import 'pro_admin_screen.dart';
import 'pro_home_screen.dart' show pickProField;
import 'pro_insights_screen.dart';
import 'pro_widgets.dart';
import 'welcome_screen.dart' show openWebsite;

Map<String, dynamic> _map(Object? v) =>
    v is Map ? v.cast<String, dynamic>() : <String, dynamic>{};

/// The professional's settings, matching the website's: account, language,
/// welcome card, calendar link, team, two-step sign-in, password, the
/// walkthrough, insights, and for the site owner the field preview and the
/// owner tools. Billing and import/export open the website (Apple doesn't
/// allow selling inside the iPhone app, and file import is a computer task).
/// Pops with 'tour' when they ask to replay the walkthrough.
class ProSettingsScreen extends StatelessWidget {
  const ProSettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>().s;
    final pro = context.watch<ProState>();
    final email = (pro.me?['email'] as String?) ?? '';
    final mfaOn = pro.me?['mfa_enabled'] == true;

    Widget section(List<Widget> children) => Container(
          margin: const EdgeInsets.only(bottom: 12),
          decoration: BoxDecoration(
            color: BtwColors.panel,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: BtwColors.line),
          ),
          child: Column(children: children),
        );
    Widget go(IconData icon, String title, Widget Function() page, {String? subtitle}) => ListTile(
          leading: Icon(icon),
          title: Text(title),
          subtitle: subtitle == null ? null : Text(subtitle),
          trailing: const Icon(Icons.chevron_right_rounded),
          onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => page())),
        );

    return Scaffold(
      appBar: AppBar(title: Text(s.proSettings)),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(18, 8, 18, 24),
          children: [
            section([
              ListTile(
                leading: const Icon(Icons.person_outline_rounded),
                // The site owner reads as "J Haz" with an Admin badge, as on the website.
                title: Text(pro.owner ? 'J Haz' : (pro.myName.isEmpty ? s.proSettingsAccount : pro.myName)),
                subtitle: email.isEmpty ? null : Text(email),
                trailing: pro.owner
                    ? Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                        decoration: BoxDecoration(color: BtwColors.moss, borderRadius: BorderRadius.circular(999)),
                        child: const Text('ADMIN',
                            style: TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w700, letterSpacing: 0.4)),
                      )
                    : null,
              ),
            ]),
            if (pro.owner)
              section([
                go(Icons.admin_panel_settings_outlined, s.tAdmin, () => const ProAdminScreen()),
                ListTile(
                  leading: const Icon(Icons.visibility_outlined),
                  title: Text(s.proFieldMenu),
                  subtitle: Text(pro.fieldAs == null ? s.proFieldOwn : s.proFieldName(pro.fieldAs!)),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => pickProField(context),
                ),
              ]),
            section([
              go(Icons.insights_rounded, s.tInsights, () => const ProInsightsScreen()),
              go(Icons.waving_hand_outlined, s.tWelcomeCard, () => const ProBrandScreen()),
              go(Icons.calendar_month_outlined, s.tCalendar, () => const ProCalendarScreen()),
              go(Icons.groups_outlined, s.tTeam, () => const ProTeamScreen()),
            ]),
            section([
              ListTile(
                leading: const Icon(Icons.translate_rounded),
                title: Text(s.proSettingsLanguage),
                trailing: const LanguageToggle(),
              ),
              ListTile(
                leading: const Icon(Icons.dark_mode_outlined),
                title: Text(s.appearance),
                subtitle: const Padding(
                  padding: EdgeInsets.only(top: 8),
                  child: Align(alignment: Alignment.centerLeft, child: AppearanceToggle()),
                ),
              ),
              go(Icons.verified_user_outlined, s.tTwoStep, () => const ProTwoStepScreen(),
                  subtitle: mfaOn ? s.tTwoStepOn : s.tTwoStepOff),
              ListTile(
                leading: const Icon(Icons.password_rounded),
                title: Text(s.tPassword),
                onTap: email.isEmpty
                    ? null
                    : () => proRun(context,
                        () => proApi(context).post('/api/auth/password/reset-request', {'email': email}),
                        done: s.tPasswordSent),
              ),
              ListTile(
                leading: const Icon(Icons.explore_outlined),
                title: Text(s.proTourMenuItem),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () => Navigator.of(context).pop('tour'),
              ),
            ]),
            section([
              ListTile(
                leading: const Icon(Icons.credit_card_rounded),
                title: Text(s.tBillingWeb),
                trailing: const Icon(Icons.open_in_new_rounded, size: 18),
                onTap: openWebsite,
              ),
              ListTile(
                leading: const Icon(Icons.import_export_rounded),
                title: Text(s.tImportWeb),
                subtitle: Text(s.tImportWebHint),
                trailing: const Icon(Icons.open_in_new_rounded, size: 18),
                onTap: openWebsite,
              ),
              ListTile(
                leading: const Icon(Icons.open_in_new_rounded),
                title: Text(s.proOpenWebsite),
                subtitle: Text(s.proSettingsWebHint),
                onTap: openWebsite,
              ),
            ]),
            section([
              ListTile(
                leading: Icon(Icons.logout_rounded, color: BtwColors.clay),
                title: Text(s.proSignOut, style: TextStyle(color: BtwColors.clay)),
                onTap: () async {
                  Navigator.of(context).pop();
                  await pro.logout();
                },
              ),
            ]),
          ],
        ),
      ),
    );
  }
}

/// The welcome card clients see: clinic name and a welcome note.
class ProBrandScreen extends StatefulWidget {
  const ProBrandScreen({super.key});

  @override
  State<ProBrandScreen> createState() => _ProBrandScreenState();
}

class _ProBrandScreenState extends State<ProBrandScreen> {
  final _clinic = TextEditingController();
  final _welcome = TextEditingController();
  String _accent = '';

  @override
  void initState() {
    super.initState();
    final b = _map(context.read<ProState>().me?['brand']);
    _clinic.text = '${b['clinic'] ?? ''}';
    _welcome.text = '${b['welcome'] ?? ''}';
    _accent = '${b['accent'] ?? ''}';
  }

  @override
  void dispose() {
    _clinic.dispose();
    _welcome.dispose();
    super.dispose();
  }

  Future<void> _pickLogo() async {
    final pro = context.read<ProState>();
    final file = await ImagePicker().pickImage(source: ImageSource.gallery, maxWidth: 600, imageQuality: 80);
    if (file == null || !mounted) return;
    final bytes = await file.readAsBytes();
    if (!mounted) return;
    final mime = file.name.toLowerCase().endsWith('.png') ? 'image/png' : 'image/jpeg';
    final d = await proRun(context,
        () => proApi(context).postBytes('/api/clinician/brand/logo', bytes, mime, method: 'PUT'));
    if (d != null) await pro.refreshMe();
  }

  Future<void> _removeLogo() async {
    final pro = context.read<ProState>();
    final d = await proRun(context, () => proApi(context).delete('/api/clinician/brand/logo'));
    if (d != null) await pro.refreshMe();
  }

  Future<void> _save() async {
    final s = context.read<AppState>().s;
    final pro = context.read<ProState>();
    final d = await proRun(
        context,
        () => proApi(context).put('/api/clinician/brand',
            {'clinic': _clinic.text.trim(), 'welcome': _welcome.text.trim(), 'accent': _accent}),
        done: s.tSaved);
    if (d != null) await pro.refreshMe();
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>().s;
    final pro = context.watch<ProState>();
    final logoV = '${_map(pro.me?['brand'])['logo_v'] ?? ''}';
    return ProPage(title: s.tWelcomeCard, children: [
      Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Text(s.tWelcomeCardLead, style: TextStyle(color: BtwColors.inkSoft, height: 1.45)),
      ),
      ProCard(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          if (!pro.brandPremium)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text(s.tPremiumOnly, style: TextStyle(fontSize: 12.5, color: BtwColors.inkSoft)),
            ),
          ProLabel(s.tLogo),
          Row(children: [
            if (logoV.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(right: 12),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: Image.network(
                    resolveApiUri('/api/brand-logo/${pro.me?['id']}?v=$logoV').toString(),
                    height: 48,
                    errorBuilder: (_, __, ___) => const SizedBox.shrink(),
                  ),
                ),
              ),
            Expanded(
              child: Wrap(spacing: 8, children: [
                OutlinedButton(onPressed: pro.brandPremium ? _pickLogo : null, child: Text(s.tLogoChoose)),
                if (logoV.isNotEmpty)
                  TextButton(onPressed: _removeLogo, child: Text(s.tLogoRemove, style: TextStyle(color: BtwColors.clay))),
              ]),
            ),
          ]),
          Text(s.tLogoHint, style: TextStyle(fontSize: 12, color: BtwColors.inkSoft)),
          ProLabel(s.tAccent),
          Wrap(spacing: 8, runSpacing: 8, children: [
            for (final e in kAccents.entries)
              GestureDetector(
                onTap: pro.brandPremium ? () => setState(() => _accent = e.key) : null,
                child: Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    color: e.value,
                    shape: BoxShape.circle,
                    border: Border.all(color: _accent == e.key ? BtwColors.ink : Colors.transparent, width: 3),
                  ),
                ),
              ),
          ]),
          const SizedBox(height: 8),
          TextField(controller: _clinic, maxLength: 80, decoration: InputDecoration(labelText: s.tClinicName)),
          TextField(
              controller: _welcome,
              maxLength: 500,
              minLines: 3,
              maxLines: 6,
              decoration: InputDecoration(labelText: s.tWelcomeNote)),
          Align(
            alignment: Alignment.centerRight,
            child: FilledButton(onPressed: _save, child: Text(s.tSave)),
          ),
        ]),
      ),
    ]);
  }
}

/// The booking software's calendar link, which fills in next sessions.
class ProCalendarScreen extends StatefulWidget {
  const ProCalendarScreen({super.key});

  @override
  State<ProCalendarScreen> createState() => _ProCalendarScreenState();
}

class _ProCalendarScreenState extends State<ProCalendarScreen> {
  final _url = TextEditingController();
  int _gen = 0;

  @override
  void dispose() {
    _url.dispose();
    super.dispose();
  }

  Future<void> _put(String url) async {
    final pro = context.read<ProState>();
    final d = await proRun(context, () => proApi(context).put('/api/clinician/calendar-feed', {'url': url}));
    if (d is Map && '${d['error'] ?? ''}'.isNotEmpty && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('${d['error']}')));
    }
    _url.clear();
    if (mounted) setState(() => _gen++);
    await pro.loadClients();
  }

  Future<void> _sync() async {
    final pro = context.read<ProState>();
    await proRun(context, () => proApi(context).post('/api/clinician/calendar-feed/sync'));
    if (mounted) setState(() => _gen++);
    await pro.loadClients();
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>().s;
    return ProPage(title: s.tCalendar, children: [
      Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Text(s.tCalendarLead, style: TextStyle(color: BtwColors.inkSoft, height: 1.45)),
      ),
      ProLoader<Map<String, dynamic>>(
        key: ValueKey(_gen),
        load: () async => _map(await proApi(context).get('/api/clinician/calendar-feed')),
        builder: (ctx, d, _) {
          final connected = d['connected'] == true;
          return ProCard(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              if (connected) ...[
                Text(s.tCalendarStatus('${d['host'] ?? ''}', (d['matched'] as num?)?.toInt(), (d['events'] as num?)?.toInt()),
                    style: const TextStyle(fontWeight: FontWeight.w600)),
                if ('${d['error'] ?? ''}'.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text('${d['error']}', style: TextStyle(color: BtwColors.clay)),
                  ),
                const SizedBox(height: 8),
                Wrap(spacing: 8, children: [
                  OutlinedButton(onPressed: _sync, child: Text(s.tCalendarSync)),
                  TextButton(
                      onPressed: () => _put(''),
                      child: Text(s.tCalendarDisconnect, style: TextStyle(color: BtwColors.clay))),
                ]),
              ] else ...[
                TextField(
                  controller: _url,
                  keyboardType: TextInputType.url,
                  autocorrect: false,
                  decoration: const InputDecoration(hintText: 'https://… / webcal://…'),
                ),
                const SizedBox(height: 8),
                Align(
                  alignment: Alignment.centerRight,
                  child: FilledButton(
                    onPressed: () => _put(_url.text.trim()),
                    child: Text(s.tCalendarConnect),
                  ),
                ),
              ],
            ]),
          );
        },
      ),
      const SizedBox(height: 14),
      const ProCalendarHelp(),
    ]);
  }
}

/// Where each booking software keeps its calendar link, matching the website's
/// steps, and a demonstration with a sample calendar (nothing is saved).
class ProCalendarHelp extends StatefulWidget {
  const ProCalendarHelp({super.key});

  @override
  State<ProCalendarHelp> createState() => _ProCalendarHelpState();
}

class _ProCalendarHelpState extends State<ProCalendarHelp> {
  static String? _remembered; // kept while the app is open
  String? _sw = _remembered;
  bool _loading = false;
  Map<String, dynamic>? _demo;

  Future<void> _runDemo() async {
    if (_demo != null) {
      setState(() => _demo = null);
      return;
    }
    setState(() => _loading = true);
    final d = await proRun(context, () => proApi(context).post('/api/clinician/calendar-feed/demo', <String, dynamic>{}));
    if (!mounted) return;
    setState(() {
      _loading = false;
      if (d is Map) _demo = d.cast<String, dynamic>();
    });
  }

  String _day(String iso, String today, bool fr) {
    if (iso == today) return fr ? 'Aujourd’hui' : 'Today';
    final d = DateTime.tryParse(iso);
    if (d == null) return iso;
    const wEn = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    const wFr = ['lun.', 'mar.', 'mer.', 'jeu.', 'ven.', 'sam.', 'dim.'];
    const mEn = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    const mFr = ['janv.', 'févr.', 'mars', 'avr.', 'mai', 'juin', 'juil.', 'août', 'sept.', 'oct.', 'nov.', 'déc.'];
    return fr
        ? '${wFr[d.weekday - 1]} ${d.day} ${mFr[d.month - 1]}'
        : '${wEn[d.weekday - 1]}, ${mEn[d.month - 1]} ${d.day}';
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>().s;
    final fr = s.isFr;
    final soft = TextStyle(color: BtwColors.inkSoft, height: 1.4);
    final steps = s.tCalSteps(_sw);
    return ProCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(s.tCalWhere, style: const TextStyle(fontWeight: FontWeight.w600)),
        const SizedBox(height: 8),
        DropdownButtonFormField<String>(
          initialValue: _sw,
          isExpanded: true,
          hint: Text(s.tCalChoose),
          items: [
            for (final k in tCalSoftware.keys)
              DropdownMenuItem(value: k, child: Text(tCalSoftware[k]!.isEmpty ? s.tCalOther : tCalSoftware[k]!)),
          ],
          onChanged: (v) => setState(() => _sw = _remembered = v),
        ),
        if (steps.isNotEmpty) ...[
          const SizedBox(height: 10),
          for (var i = 0; i < steps.length; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                SizedBox(width: 22, child: Text('${i + 1}.', style: const TextStyle(fontWeight: FontWeight.w600))),
                Expanded(child: Text(steps[i], style: const TextStyle(height: 1.4))),
              ]),
            ),
        ],
        const SizedBox(height: 10),
        OutlinedButton.icon(
          onPressed: _loading ? null : _runDemo,
          icon: Icon(_demo == null ? Icons.play_arrow_rounded : Icons.expand_less),
          label: Text(s.tCalDemo),
        ),
        if (_demo != null) ..._demoRows(_demo!, fr, soft),
        const SizedBox(height: 6),
        Theme(
          data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
          child: ExpansionTile(
            tilePadding: EdgeInsets.zero,
            childrenPadding: const EdgeInsets.only(bottom: 8),
            title: Text(s.tCalPrivacyH, style: TextStyle(color: BtwColors.moss, fontWeight: FontWeight.w600)),
            children: [Text(s.tCalPrivacy, style: soft)],
          ),
        ),
      ]),
    );
  }

  List<Widget> _demoRows(Map<String, dynamic> d, bool fr, TextStyle soft) {
    final today = '${d['today'] ?? ''}';
    final lines = (d['lines'] as List? ?? const []).whereType<Map>().toList();
    final names = (d['todayNames'] as List? ?? const []).map((e) => '$e').toList();
    String result(Map l) {
      final r = '${l['result']}';
      if (r == 'cancelled') return fr ? 'Annulé : ignoré' : 'Cancelled: skipped';
      if (r == 'other') return fr ? 'Pas dans votre liste : ignoré' : 'Not on your list: skipped';
      final day = '${l['day']}';
      if (day == today) return '${l['who']} · ${fr ? 'En clinique aujourd’hui' : 'In clinic today'}';
      return '${l['who']} · ${fr ? 'prochaine séance' : 'next session'} ${_day(day, today, fr)}';
    }

    return [
      const SizedBox(height: 10),
      Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          border: Border.all(color: BtwColors.line),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(fr ? 'Votre calendrier de clinique → Between' : 'Your clinic calendar → Between',
              style: TextStyle(color: BtwColors.inkSoft, fontWeight: FontWeight.w600)),
          const SizedBox(height: 6),
          for (final l in lines)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('${l['title']}'),
                    Text('${_day('${l['day']}', today, fr)} · ${l['time']}', style: soft.copyWith(fontSize: 12)),
                  ]),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  child: Icon(Icons.arrow_forward, size: 16, color: BtwColors.inkSoft),
                ),
                Expanded(
                  child: Text(result(l),
                      style: l['result'] == 'matched'
                          ? TextStyle(color: BtwColors.moss, fontWeight: FontWeight.w600)
                          : soft),
                ),
              ]),
            ),
          const SizedBox(height: 6),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(color: BtwColors.mossLight, borderRadius: BorderRadius.circular(10)),
            child: Text(
              '${fr ? 'En clinique aujourd’hui : ' : 'In clinic today: '}${names.isEmpty ? '—' : names.join(', ')}\n'
              '${fr ? 'Chaque personne a sa prochaine séance réglée automatiquement, et tout se met à jour toutes les quelques heures.' : 'Each person’s next session is set for you, and it all refreshes every few hours.'}',
              style: const TextStyle(height: 1.4),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            '${d['sample'] == true ? (fr ? 'Noms d’exemple : ajoutez des personnes à votre liste pour le voir avec vos propres noms. ' : 'Sample names: add people to your list to see it with your own names. ') : ''}'
            '${fr ? 'Ceci n’est qu’un aperçu : rien n’a été modifié.' : 'This is only a preview: nothing was changed.'}',
            style: soft.copyWith(fontSize: 12),
          ),
        ]),
      ),
    ];
  }
}

/// Draws a QR code from the server's rows ('1' = dark), black on white.
class _QrPainter extends CustomPainter {
  _QrPainter(this.rows);
  final List<String> rows;

  @override
  void paint(Canvas canvas, Size size) {
    final n = rows.length;
    final cell = size.width / n;
    final paint = Paint()
      ..color = Colors.black
      ..isAntiAlias = false;
    for (var y = 0; y < n; y++) {
      final r = rows[y];
      for (var x = 0; x < r.length && x < n; x++) {
        if (r.codeUnitAt(x) == 49) {
          canvas.drawRect(Rect.fromLTWH(x * cell, y * cell, cell + 0.5, cell + 0.5), paint);
        }
      }
    }
  }

  @override
  bool shouldRepaint(_QrPainter old) => old.rows != rows;
}

/// The practice: seats, pending invites, invite a colleague.
class ProTeamScreen extends StatefulWidget {
  const ProTeamScreen({super.key});

  @override
  State<ProTeamScreen> createState() => _ProTeamScreenState();
}

class _ProTeamScreenState extends State<ProTeamScreen> {
  final _email = TextEditingController();
  int _gen = 0;

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  void _reload() => setState(() => _gen++);

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>().s;
    return ProPage(title: s.tTeam, children: [
      ProLoader<Map<String, dynamic>>(
        key: ValueKey(_gen),
        load: () async => _map(await proApi(context).get('/api/practice')),
        builder: (ctx, d, _) {
          if (d['role'] == 'member') {
            final owner = _map(d['owner']);
            return ProCard(
              child: Text([s.tTeamMember, '${owner['practice_name'] ?? owner['name'] ?? ''}']
                  .where((t) => t.isNotEmpty)
                  .join('\n')),
            );
          }
          final seats = d['seats'] is List ? (d['seats'] as List).map(_map).toList() : <Map<String, dynamic>>[];
          final pending = d['pending'] is List ? (d['pending'] as List).map(_map).toList() : <Map<String, dynamic>>[];
          final cap = (d['cap'] as num?)?.toInt();
          return Column(children: [
            ProCard(
              title: '${d['practice_name'] ?? s.tTeam}',
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(s.tTeamSeats(seats.length + pending.length, cap),
                    style: TextStyle(color: BtwColors.inkSoft)),
                for (final m in seats)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text('${m['name'] ?? ''}'),
                    subtitle: Text('${m['email'] ?? ''}'),
                    trailing: m['is_owner'] == true
                        ? null
                        : IconButton(
                            tooltip: s.tDelete,
                            icon: Icon(Icons.person_remove_outlined, color: BtwColors.inkSoft),
                            onPressed: () async {
                              if (!await proConfirm(ctx, title: s.tDelete, body: s.tAreYouSure, action: s.tDelete)) return;
                              if (!ctx.mounted) return;
                              await proRun(ctx, () => proApi(ctx).post('/api/practice/seats/${m['id']}/remove'));
                              _reload();
                            },
                          ),
                  ),
                for (final p in pending)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text('${p['email'] ?? ''}'),
                    subtitle: Text(s.tTeamPending),
                    trailing: TextButton(
                      onPressed: () async {
                        await proRun(ctx, () => proApi(ctx).post('/api/practice/invites/revoke', {'email': p['email']}));
                        _reload();
                      },
                      child: Text(s.tTeamRevoke),
                    ),
                  ),
              ]),
            ),
            if (d['canInvite'] == true)
              ProCard(
                title: s.tTeamInvite,
                child: Column(children: [
                  TextField(
                    controller: _email,
                    keyboardType: TextInputType.emailAddress,
                    autocorrect: false,
                    decoration: InputDecoration(labelText: s.tTeamEmail),
                  ),
                  const SizedBox(height: 8),
                  Align(
                    alignment: Alignment.centerRight,
                    child: FilledButton(
                      onPressed: () async {
                        final e = _email.text.trim();
                        if (e.isEmpty) return;
                        final r = await proRun(ctx, () => proApi(ctx).post('/api/practice/invite', {'email': e}),
                            done: s.tSent);
                        if (r != null) {
                          _email.clear();
                          _reload();
                        }
                      },
                      child: Text(s.tSend),
                    ),
                  ),
                ]),
              ),
          ]);
        },
      ),
    ]);
  }
}

/// Two-step sign-in with an authenticator app.
class ProTwoStepScreen extends StatefulWidget {
  const ProTwoStepScreen({super.key});

  @override
  State<ProTwoStepScreen> createState() => _ProTwoStepScreenState();
}

class _ProTwoStepScreenState extends State<ProTwoStepScreen> {
  final _code = TextEditingController();
  String? _secret, _otpauth;
  List<String>? _qr;
  int _codesGen = 0;

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  Future<void> _enroll() async {
    final d = await proRun(context, () => proApi(context).post('/api/auth/mfa/enroll'));
    if (d is Map && mounted) {
      setState(() {
        _secret = '${d['secret'] ?? ''}';
        _otpauth = '${d['otpauthUrl'] ?? ''}';
        final q = d['qr'];
        _qr = q is List ? q.map((e) => '$e').toList() : null;
      });
    }
  }

  /// Shows a new set of backup codes once, with a copy button.
  Future<void> _showCodes(Object? codes) async {
    final list = codes is List ? codes.map((e) => '$e').toList() : <String>[];
    if (list.isEmpty || !mounted) return;
    final s = context.read<AppState>().s;
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        title: Text(s.tBackupCodes),
        content: SingleChildScrollView(
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(s.tBackupCodesLead, style: TextStyle(color: BtwColors.inkSoft, height: 1.45)),
            const SizedBox(height: 12),
            for (var i = 0; i < list.length; i++)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 2),
                child: SelectableText('${i + 1}. ${list[i]}',
                    style: const TextStyle(fontFamily: 'monospace', fontSize: 15, letterSpacing: 0.5)),
              ),
          ]),
        ),
        actions: [
          ProCopyButton(list.join('\n')),
          FilledButton(onPressed: () => Navigator.pop(ctx), child: Text(s.tBackupSaved)),
        ],
      ),
    );
  }

  Future<void> _newCodes() async {
    final code = _code.text.trim();
    final d = await proRun(context, () => proApi(context).post('/api/auth/mfa/backup-codes', {'code': code}));
    if (d is Map) {
      _code.clear();
      await _showCodes(d['backupCodes']);
      if (mounted) setState(() => _codesGen++);
    }
  }

  Future<void> _submit(bool turnOn) async {
    final s = context.read<AppState>().s;
    final pro = context.read<ProState>();
    final code = turnOn ? _code.text.replaceAll(RegExp(r'\s'), '') : _code.text.trim();
    final d = await proRun(context,
        () => proApi(context).post(turnOn ? '/api/auth/mfa/verify' : '/api/auth/mfa/disable', {'code': code}),
        done: s.tSaved);
    if (d is Map && turnOn) await _showCodes(d['backupCodes']);
    if (d != null) {
      _code.clear();
      await pro.refreshMe();
      if (mounted) {
        setState(() {
          _secret = null;
          _otpauth = null;
          _qr = null;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>().s;
    final on = context.watch<ProState>().me?['mfa_enabled'] == true;
    final codeField = TextField(
      controller: _code,
      keyboardType: TextInputType.number,
      maxLength: 6,
      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
      decoration: InputDecoration(labelText: s.tCode),
    );
    // When it's on, the code can also be a backup code (letters and a dash).
    final onCodeField = TextField(
      controller: _code,
      autocorrect: false,
      maxLength: 11,
      decoration: InputDecoration(labelText: s.tCodeOrBackup),
    );
    return ProPage(title: s.tTwoStep, children: [
      ProCard(
        title: '${s.tTwoStep}: ${on ? s.tTwoStepOn : s.tTwoStepOff}',
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          if (on) ...[
            ProLoader<Map<String, dynamic>>(
              key: ValueKey(_codesGen),
              load: () async => _map(await proApi(context).get('/api/auth/mfa/backup-codes')),
              builder: (ctx, d, _) => Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text(s.tBackupLeft((d['left'] as num?)?.toInt() ?? 0),
                    style: TextStyle(color: BtwColors.inkSoft, height: 1.4)),
              ),
            ),
            onCodeField,
            Wrap(alignment: WrapAlignment.end, spacing: 8, children: [
              OutlinedButton(onPressed: _newCodes, child: Text(s.tBackupNew)),
              TextButton(
                onPressed: () => _submit(false),
                child: Text(s.tTurnOff, style: TextStyle(color: BtwColors.clay)),
              ),
            ]),
          ] else if (_secret == null)
            FilledButton(onPressed: _enroll, child: Text(s.tTurnOn))
          else ...[
            Text(s.tTwoStepSetup, style: const TextStyle(height: 1.45)),
            if ((_otpauth ?? '').isNotEmpty) ...[
              const SizedBox(height: 8),
              FilledButton.tonalIcon(
                onPressed: () => launchUrl(Uri.parse(_otpauth!), mode: LaunchMode.externalApplication),
                icon: const Icon(Icons.open_in_new_rounded, size: 18),
                label: Text(s.tOpenAuthenticator),
              ),
            ],
            if (_qr != null && _qr!.isNotEmpty) ...[
              const SizedBox(height: 12),
              Text(s.tTwoStepScan, style: TextStyle(color: BtwColors.inkSoft, height: 1.4)),
              const SizedBox(height: 8),
              Center(
                child: Container(
                  width: 200,
                  height: 200,
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: BtwColors.line),
                  ),
                  child: CustomPaint(painter: _QrPainter(_qr!)),
                ),
              ),
            ],
            const SizedBox(height: 12),
            Text(s.tTwoStepKey, style: TextStyle(color: BtwColors.inkSoft, height: 1.4)),
            const SizedBox(height: 6),
            Row(children: [
              Expanded(
                child: SelectableText(_secret!,
                    style: const TextStyle(fontWeight: FontWeight.w700, letterSpacing: 1.2)),
              ),
              ProCopyButton(_secret!),
            ]),
            codeField,
            Align(
              alignment: Alignment.centerRight,
              child: FilledButton(onPressed: () => _submit(true), child: Text(s.tTurnOn)),
            ),
          ],
        ]),
      ),
    ]);
  }
}
