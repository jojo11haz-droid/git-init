import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../api.dart';
import '../app_state.dart';
import '../pro_state.dart';
import '../strings.dart';
import '../theme.dart';
import '../body_map.dart' show painSummary;
import '../message_ideas.dart';
import '../voice_player.dart';
import 'checkin_detail_screen.dart';
import 'coach_tour.dart';
import 'pro_settings_screen.dart';
import 'pro_admin_screen.dart';
import 'pro_client_tools.dart';
import 'pro_insights_screen.dart';
import 'pro_widgets.dart';
import '../pro_strings.dart';
import 'welcome_screen.dart' show openWebsite;

String _ago(S s, DateTime? d) {
  if (d == null) return '';
  final now = DateTime.now();
  final days = DateTime(now.year, now.month, now.day)
      .difference(DateTime(d.year, d.month, d.day))
      .inDays;
  if (days <= 0) return s.proToday;
  if (days == 1) return s.proYesterday;
  return s.proDaysAgo(days);
}

String _day(DateTime d) =>
    '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

/// Owner only: preview another field, as the website's "Viewing Between for…".
Future<void> pickProField(BuildContext context) async {
  final s = context.read<AppState>().s;
  final pro = context.read<ProState>();
  final picked = await showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (ctx) => SafeArea(
      child: ConstrainedBox(
        constraints:
            BoxConstraints(maxHeight: MediaQuery.of(ctx).size.height * 0.8),
        child: ListView(
          shrinkWrap: true,
          padding: const EdgeInsets.fromLTRB(8, 0, 8, 16),
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 4),
              child: Text(s.proFieldMenu,
                  style: const TextStyle(
                      fontSize: 18, fontWeight: FontWeight.w700)),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: Text(s.proFieldHint,
                  style: TextStyle(
                      fontSize: 13, height: 1.4, color: BtwColors.inkSoft)),
            ),
            for (final k in ['', ...ProState.fieldKeys])
              ListTile(
                title: Text(k.isEmpty ? s.proFieldOwn : s.proFieldName(k)),
                trailing: (pro.fieldAs ?? '') == k
                    ? Icon(Icons.check_rounded, color: BtwColors.moss)
                    : null,
                onTap: () => Navigator.of(ctx).pop(k),
              ),
          ],
        ),
      ),
    ),
  );
  if (picked == null || !context.mounted) return;
  await pro.setFieldAs(picked.isEmpty ? null : picked);
}

/// A professional's caseload: who needs them, who has new check-ins, everyone.
class ProHomeScreen extends StatefulWidget {
  const ProHomeScreen({super.key});

  @override
  State<ProHomeScreen> createState() => _ProHomeScreenState();
}

enum _Filter { all, mid, good, high }

class _ProHomeScreenState extends State<ProHomeScreen>
    with WidgetsBindingObserver {
  final _search = TextEditingController();
  _Filter _filter = _Filter.all;
  // Walkthrough targets.
  final _kHello = GlobalKey();
  final _kFilter = GlobalKey();
  final _kFirst = GlobalKey();
  final _kAdd = GlobalKey();
  final _kMenu = GlobalKey();
  final _kInsights = GlobalKey();
  bool _tourOn = false;

  void _startTour() {
    if (_tourOn) return;
    _tourOn = true;
    final s = context.read<AppState>().s;
    startCoachTour(
      context,
      strings: s,
      steps: [
        CoachStep(title: s.proTourHiTitle, body: s.proTourHiBody),
        CoachStep(targetKey: _kHello, title: s.proTourDayTitle, body: s.proTourDayBody),
        CoachStep(targetKey: _kFilter, title: s.proTourSortTitle, body: s.proTourSortBody),
        CoachStep(targetKey: _kFirst, title: s.proTourOpenTitle, body: s.proTourOpenBody),
        CoachStep(targetKey: _kAdd, title: s.proTourAddTitle, body: s.proTourAddBody),
        CoachStep(targetKey: _kInsights, title: s.proTourInsightsTitle, body: s.proTourInsightsBody),
        CoachStep(targetKey: _kMenu, title: s.proTourMenuTitle, body: s.proTourMenuBody),
        CoachStep(title: s.proTourDoneTitle, body: s.proTourDoneBody),
      ],
      onDone: () {
        _tourOn = false;
        if (mounted) context.read<ProState>().markTourSeen();
      },
    );
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      context.read<ProState>().loadClients();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _search.dispose();
    super.dispose();
  }

  Future<void> _pickField() => pickProField(context);

  Future<void> _openSettings() async {
    final r = await Navigator.of(context).push<String>(
      MaterialPageRoute(builder: (_) => const ProSettingsScreen()),
    );
    if (r == 'tour' && mounted) _startTour();
  }

  /// How to add: one person, a photo of a list, or a pasted list (the
  /// website's "Add patients from a photo or list").
  Future<void> _addMenu() async {
    final s = context.read<AppState>().s;
    final v = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          ListTile(
            leading: const Icon(Icons.person_add_alt_1_rounded),
            title: Text(s.proAdd),
            onTap: () => Navigator.of(ctx).pop('one'),
          ),
          ListTile(
            leading: const Icon(Icons.photo_camera_outlined),
            title: Text(s.tAddFromPhoto),
            subtitle: Text(s.tAddFromPhotoSub),
            onTap: () => Navigator.of(ctx).pop('photo'),
          ),
          ListTile(
            leading: const Icon(Icons.list_alt_rounded),
            title: Text(s.tAddFromList),
            onTap: () => Navigator.of(ctx).pop('list'),
          ),
          ListTile(
            leading: const Icon(Icons.folder_open_outlined),
            title: Text(s.tImportChartsWeb),
            subtitle: Text(s.tImportChartsWebSub),
            trailing: const Icon(Icons.open_in_new_rounded, size: 18),
            onTap: () => Navigator.of(ctx).pop('web'),
          ),
        ]),
      ),
    );
    if (!mounted || v == null) return;
    if (v == 'web') return openWebsite();
    if (v == 'one') return _add();
    List<String> names = [];
    if (v == 'photo') {
      final src = await showModalBottomSheet<ImageSource>(
        context: context,
        builder: (ctx) => SafeArea(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            ListTile(
              leading: const Icon(Icons.photo_camera_outlined),
              title: Text(s.tTakePhoto),
              onTap: () => Navigator.of(ctx).pop(ImageSource.camera),
            ),
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: Text(s.tChoosePhoto),
              onTap: () => Navigator.of(ctx).pop(ImageSource.gallery),
            ),
          ]),
        ),
      );
      if (src == null || !mounted) return;
      final file = await ImagePicker().pickImage(source: src, maxWidth: 2000, imageQuality: 85);
      if (file == null || !mounted) return;
      final bytes = await file.readAsBytes();
      if (!mounted) return;
      final d = await proRun(context,
          () => proApi(context).postBytes('/api/patients/scan-file', bytes, 'image/jpeg'));
      if (d is Map && d['names'] is List) {
        names = (d['names'] as List).map((e) => '$e').where((e) => e.trim().isNotEmpty).toList();
      }
      if (d != null && names.isEmpty && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(s.tNoNamesFound)));
        return;
      }
    } else {
      final ctrl = TextEditingController();
      final text = await showDialog<String>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text(s.tAddFromList),
          content: TextField(
            controller: ctrl,
            autofocus: true,
            minLines: 5,
            maxLines: 12,
            textCapitalization: TextCapitalization.words,
            decoration: InputDecoration(hintText: s.tListHint),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.of(ctx).pop(), child: Text(s.cancel)),
            FilledButton(onPressed: () => Navigator.of(ctx).pop(ctrl.text), child: Text(s.tContinue)),
          ],
        ),
      );
      ctrl.dispose();
      if (text == null) return;
      names = text
          .split(RegExp(r'[\n,;]+'))
          .map((e) => e.trim().split(RegExp(r'\s+')).first)
          .where((e) => e.isNotEmpty)
          .toSet()
          .toList();
    }
    if (names.isEmpty || !mounted) return;
    await _reviewNames(names);
  }

  /// Check the names (first names only, as on the website), then add them all.
  Future<void> _reviewNames(List<String> found) async {
    final s = context.read<AppState>().s;
    final pro = context.read<ProState>();
    final keep = {for (final n in found) n: true};
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setD) => AlertDialog(
          title: Text(s.tReviewNames(found.length)),
          content: SizedBox(
            width: double.maxFinite,
            child: ListView(shrinkWrap: true, children: [
              Text(s.tReviewNamesLead, style: TextStyle(fontSize: 13, color: BtwColors.inkSoft)),
              for (final n in found)
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  value: keep[n],
                  title: Text(n),
                  onChanged: (v) => setD(() => keep[n] = v == true),
                ),
            ]),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.of(ctx).pop(false), child: Text(s.cancel)),
            FilledButton(onPressed: () => Navigator.of(ctx).pop(true), child: Text(s.proAddBtn)),
          ],
        ),
      ),
    );
    if (ok != true || !mounted) return;
    final names = keep.entries.where((e) => e.value).map((e) => e.key).toList();
    if (names.isEmpty) return;
    final d = await proRun(context, () => proApi(context).post('/api/patients/import', {'names': names}));
    if (d is Map) {
      await pro.loadClients();
      if (!mounted) return;
      final n = (d['createdCount'] as num?)?.toInt() ?? 0;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(d['capped'] == true ? s.tAddedCapped(n) : s.tAddedN(n))));
    }
  }

  Future<void> _add() async {
    final s = context.read<AppState>().s;
    final pro = context.read<ProState>();
    final ctrl = TextEditingController();
    final name = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: BtwColors.cream,
        shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: Text(s.proAdd),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          textCapitalization: TextCapitalization.words,
          decoration: InputDecoration(labelText: s.proAddHint),
          onSubmitted: (v) => Navigator.of(ctx).pop(v.trim()),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: Text(s.cancel)),
          FilledButton(
              onPressed: () => Navigator.of(ctx).pop(ctrl.text.trim()),
              child: Text(s.proAddBtn)),
        ],
      ),
    );
    ctrl.dispose();
    if (name == null || name.isEmpty || !mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    try {
      final c = await pro.addClient(name);
      if (!mounted) return;
      await showDialog<void>(
        context: context,
        builder: (ctx) => _InviteDialog(name: name, code: c.inviteCode ?? ''),
      );
    } on ApiException catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(e.message)));
    } catch (_) {
      messenger.showSnackBar(SnackBar(content: Text(s.offlineError)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>().s;
    final pro = context.watch<ProState>();
    final q = _search.text.trim().toLowerCase();
    final active = pro.clients.where((c) => !c.left).toList();
    // First sign-in on this phone: the walkthrough, once the list is in.
    if (!pro.tourDone && !pro.loadingClients && !_tourOn) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && !context.read<ProState>().tourDone) _startTour();
      });
    }
    final pain = pro.painMode;
    int countOf(String st) => active.where((c) => c.status(pain) == st).length;
    final fresh = active.where((c) => c.newCount > 0).length;
    final flaggedList = active.where((c) => c.needsAttention).toList();
    final String? flaggedFirst =
        flaggedList.isEmpty ? null : flaggedList.first.name.split(' ').first;
    var list = pro.clients.where((c) {
      if (q.isNotEmpty && !c.name.toLowerCase().contains(q)) return false;
      if (_filter == _Filter.all) return true;
      return !c.left && c.status(pain) == _filter.name;
    }).toList();
    // Who needs you first, then new check-ins, then most recent; those who left last.
    list.sort((a, b) {
      int rank(ProClient c) =>
          c.left ? 3 : (c.needsAttention ? 0 : (c.newCount > 0 ? 1 : 2));
      final r = rank(a).compareTo(rank(b));
      if (r != 0) return r;
      final la = a.lastCheckIn, lb = b.lastCheckIn;
      if (la == null && lb == null) return a.name.compareTo(b.name);
      if (la == null) return 1;
      if (lb == null) return -1;
      return lb.compareTo(la);
    });

    Widget chip(_Filter f, String label, int? n) => Padding(
          padding: const EdgeInsets.only(right: 8),
          child: ChoiceChip(
            avatar: f == _Filter.all ? null : _Dot(f.name),
            label: Text(n == null ? label : '$label · $n'),
            selected: _filter == f,
            onSelected: (_) => setState(() => _filter = f),
            selectedColor: BtwColors.mossLight,
            labelStyle: TextStyle(
                fontSize: 13,
                color: _filter == f ? BtwColors.moss : BtwColors.ink,
                fontWeight: _filter == f ? FontWeight.w700 : FontWeight.w500),
          ),
        );

    return Scaffold(
      appBar: AppBar(
        title: Text(s.proCaseload),
        actions: [
          const Center(child: LanguageToggle()),
          IconButton(
            key: _kInsights,
            tooltip: s.tInsights,
            icon: const Icon(Icons.insights_rounded),
            onPressed: () => Navigator.of(context).push(MaterialPageRoute(
                builder: (_) => const ProInsightsScreen())),
          ),
          IconButton(
            tooltip: s.proSettings,
            icon: const Icon(Icons.settings_outlined),
            onPressed: _openSettings,
          ),
          PopupMenuButton<String>(
            key: _kMenu,
            onSelected: (v) {
              if (v == 'settings') _openSettings();
              if (v == 'admin') {
                Navigator.of(context).push(MaterialPageRoute(
                    builder: (_) => const ProAdminScreen()));
              }
              if (v == 'field') _pickField();
              if (v == 'tour') _startTour();
              if (v == 'web') openWebsite();
              if (v == 'out') context.read<ProState>().logout();
            },
            itemBuilder: (_) => [
              PopupMenuItem(value: 'settings', child: Text(s.proSettings)),
              if (pro.owner)
                PopupMenuItem(value: 'admin', child: Text(s.tAdmin)),
              if (pro.owner)
                PopupMenuItem(value: 'field', child: Text(s.proFieldMenu)),
              PopupMenuItem(value: 'tour', child: Text(s.proTourMenuItem)),
              PopupMenuItem(value: 'web', child: Text(s.proOpenWebsite)),
              PopupMenuItem(value: 'out', child: Text(s.proSignOut)),
            ],
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        key: _kAdd,
        onPressed: _addMenu,
        backgroundColor: BtwColors.moss,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.person_add_alt_1_rounded),
        label: Text(s.proAdd),
      ),
      body: SafeArea(
        child: RefreshIndicator(
          color: BtwColors.moss,
          onRefresh: () => context.read<ProState>().loadClients(),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(18, 8, 18, 96),
            children: [
              Text(
                  key: _kHello,
                  s.proHello(pro.myName
                      .replaceFirst(
                          RegExp(r'^(dr\.?|dre\.?|docteure?)\s+',
                              caseSensitive: false),
                          '')
                      .split(' ')
                      .first),
                  style: const TextStyle(
                      fontSize: 22, fontWeight: FontWeight.w700)),
              if (active.isNotEmpty) ...[
                const SizedBox(height: 4),
                Text(
                    s.proBrief(
                        active.fold<int>(0, (a, c) => a + c.newCount),
                        fresh,
                        flaggedFirst),
                    style: TextStyle(
                        fontSize: 14, height: 1.45, color: BtwColors.inkSoft)),
              ],
              // The website's "In clinic today": who has a session today,
              // most in need first.
              ...() {
                final now = DateTime.now();
                final todays = active.where((c) {
                  final n = c.nextSession;
                  return n != null && n.year == now.year && n.month == now.month && n.day == now.day;
                }).toList();
                if (todays.isEmpty) return const <Widget>[];
                const rank = {'high': 0, 'mid': 1, 'good': 2, 'none': 3};
                todays.sort((a, b) {
                  final r = (rank[a.status(pain)] ?? 3).compareTo(rank[b.status(pain)] ?? 3);
                  return r != 0 ? r : a.name.compareTo(b.name);
                });
                return <Widget>[
                  const SizedBox(height: 12),
                  ProCard(
                    title: s.tInClinicToday,
                    trailing: Text(s.tPeopleCount(todays.length),
                        style: TextStyle(color: BtwColors.inkSoft, fontSize: 12.5)),
                    child: Column(children: [
                      for (final c in todays)
                        ListTile(
                          dense: true,
                          contentPadding: EdgeInsets.zero,
                          leading: _Dot(c.status(pain)),
                          title: Text(c.name, style: const TextStyle(fontWeight: FontWeight.w600)),
                          subtitle: Text(c.needsAttention
                              ? s.proFlagged
                              : (c.newCount > 0
                                  ? s.proNewN(c.newCount)
                                  : (c.lastCheckIn != null ? s.proLast(_ago(s, c.lastCheckIn)) : s.proNoCheckIns))),
                          onTap: () => Navigator.of(context).push(MaterialPageRoute(
                              builder: (_) => ProClientScreen(clientId: c.id))),
                        ),
                    ]),
                  ),
                ];
              }(),
              if (pro.unreadCharts > 0) ...[
                const SizedBox(height: 12),
                const _ImportedChartsCard(),
              ],
              if (pro.owner && pro.fieldAs != null) ...[
                const SizedBox(height: 10),
                Align(
                  alignment: Alignment.centerLeft,
                  child: ActionChip(
                    avatar: const Icon(Icons.visibility_outlined, size: 18),
                    label: Text(s.proViewingAs(s.proFieldName(pro.fieldAs!))),
                    onPressed: _pickField,
                  ),
                ),
              ],
              const SizedBox(height: 14),
              if (pro.clients.length > 1) ...[
                TextField(
                  controller: _search,
                  onChanged: (_) => setState(() {}),
                  decoration: InputDecoration(
                    hintText: s.proSearch,
                    prefixIcon: const Icon(Icons.search_rounded),
                    isDense: true,
                  ),
                ),
                const SizedBox(height: 12),
              ],
              if (pro.clients.isNotEmpty)
                SingleChildScrollView(
                  key: _kFilter,
                  scrollDirection: Axis.horizontal,
                  child: Row(children: [
                    chip(_Filter.all, s.proAll, null),
                    chip(_Filter.high, s.proNeedsNow, countOf('high')),
                    chip(_Filter.mid, s.proDoingOkay, countOf('mid')),
                    chip(_Filter.good, s.proDoingWell, countOf('good')),
                  ]),
                ),
              const SizedBox(height: 10),
              if (pro.clientsError != null)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  child: Text(pro.clientsError!,
                      style: TextStyle(color: BtwColors.clay)),
                ),
              if (pro.loadingClients && pro.clients.isEmpty)
                Padding(
                  padding: EdgeInsets.all(32),
                  child: Center(
                      child: CircularProgressIndicator(color: BtwColors.moss)),
                )
              else if (pro.clients.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 24),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(s.proEmpty,
                        style: TextStyle(
                            fontSize: 15, height: 1.5, color: BtwColors.inkSoft)),
                    const SizedBox(height: 14),
                    // First thing a new professional sees: bring their people in.
                    FilledButton.icon(
                      onPressed: _addMenu,
                      icon: const Icon(Icons.group_add_rounded, size: 18),
                      label: Text(s.proBringIn),
                    ),
                  ]),
                )
              else if (list.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 24),
                  child: Text(s.proNoMatch,
                      style: TextStyle(color: BtwColors.inkSoft)),
                )
              else
                for (var i = 0; i < list.length; i++)
                  i == 0
                      ? KeyedSubtree(key: _kFirst, child: _ClientCard(client: list[i]))
                      : _ClientCard(client: list[i]),
              const SizedBox(height: 18),
              Text(s.proMoreOnWeb,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                      fontSize: 12.5, height: 1.45, color: BtwColors.inkSoft)),
              Center(
                child: TextButton(
                  onPressed: openWebsite,
                  child: Text(s.proOpenWebsite,
                      style: TextStyle(
                          fontWeight: FontWeight.w600, color: BtwColors.moss)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ClientCard extends StatelessWidget {
  const _ClientCard({required this.client});
  final ProClient client;

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>().s;
    final pain = context.watch<ProState>().painMode;
    final c = client;
    final sub = c.left
        ? s.proLeft
        : !c.joined && c.total == 0
            ? s.proInvited
            : c.lastCheckIn == null
                ? s.proNoCheckIns
                : s.proLast(_ago(s, c.lastCheckIn));
    return Opacity(
      opacity: c.left ? 0.6 : 1,
      child: Card(
        elevation: 0,
        margin: const EdgeInsets.only(bottom: 10),
        color: BtwColors.panel,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(
              color: c.needsAttention ? BtwColors.clay : BtwColors.line,
              width: c.needsAttention ? 1.5 : 1),
        ),
        child: ListTile(
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
          leading: CircleAvatar(
            backgroundColor: BtwColors.moss,
            foregroundColor: Colors.white,
            child: Text(c.name.isEmpty ? '?' : c.name[0].toUpperCase()),
          ),
          title: Row(children: [
            _Dot(c.status(pain)),
            const SizedBox(width: 6),
            Flexible(
              child: Text(c.name,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontWeight: FontWeight.w700)),
            ),
            if (c.unreadReplies > 0) ...[
              const SizedBox(width: 6),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                decoration: BoxDecoration(
                    color: BtwColors.mossLight,
                    borderRadius: BorderRadius.circular(10)),
                child: Text(s.proReplied,
                    style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: BtwColors.moss)),
              ),
            ],
          ]),
          subtitle: Text(
              [
                sub,
                if (c.lastMood != null && !c.left)
                  pain ? s.proPain(c.lastMood!) : s.proMood(c.lastMood!),
              ].join(' · '),
              style: TextStyle(fontSize: 12.5, color: BtwColors.inkSoft)),
          trailing: c.needsAttention
              ? Icon(Icons.priority_high_rounded, color: BtwColors.clay)
              : c.newCount > 0
                  ? Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 9, vertical: 4),
                      decoration: BoxDecoration(
                          color: BtwColors.mossLight,
                          borderRadius: BorderRadius.circular(20)),
                      child: Text(s.proNewN(c.newCount),
                          style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: BtwColors.moss)),
                    )
                  : Icon(Icons.chevron_right_rounded,
                      color: BtwColors.inkSoft),
          onTap: () => Navigator.of(context).push(MaterialPageRoute(
              builder: (_) => ProClientScreen(clientId: c.id))),
        ),
      ),
    );
  }
}

class _InviteDialog extends StatelessWidget {
  const _InviteDialog({required this.name, required this.code});
  final String name;
  final String code;

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>().s;
    return AlertDialog(
      backgroundColor: BtwColors.cream,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      title: Text(s.proAdded(name)),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(s.proInviteLead,
              style: TextStyle(height: 1.5, color: BtwColors.inkSoft)),
          const SizedBox(height: 14),
          if (code.isNotEmpty)
            SelectableText(code,
                style: TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 2,
                    color: BtwColors.moss)),
        ],
      ),
      actions: [
        if (code.isNotEmpty)
          TextButton(
            onPressed: () async {
              final messenger = ScaffoldMessenger.of(context);
              await proCopy(code);
              messenger.showSnackBar(SnackBar(content: Text(s.proCodeCopied)));
            },
            child: Text(s.proCopyCode),
          ),
        if (code.isNotEmpty)
          TextButton(
            onPressed: () async {
              final messenger = ScaffoldMessenger.of(context);
              await proCopy(s.inviteMessage(code));
              messenger.showSnackBar(SnackBar(content: Text(s.proCodeCopied)));
            },
            child: Text(s.tCopyInvite),
          ),
        FilledButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(s.gotIt)),
      ],
    );
  }
}

/// One person: their invite (if they haven't joined), next session, your
/// private note, and their check-ins newest first.
class ProClientScreen extends StatefulWidget {
  const ProClientScreen({super.key, required this.clientId});
  final String clientId;

  @override
  State<ProClientScreen> createState() => _ProClientScreenState();
}

class _ProClientScreenState extends State<ProClientScreen> {
  List<ProCheckIn>? _items;
  String? _error;
  final _note = TextEditingController();
  bool _savingNote = false;

  @override
  void initState() {
    super.initState();
    final c = _client(context.read<ProState>());
    _note.text = c?.note ?? '';
    _load();
  }

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  ProClient? _client(ProState pro) {
    for (final c in pro.clients) {
      if (c.id == widget.clientId) return c;
    }
    return null;
  }

  Future<void> _load() async {
    final s = context.read<AppState>().s;
    try {
      final items = await context.read<ProState>().checkIns(widget.clientId);
      if (mounted) setState(() => _items = items);
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (_) {
      if (mounted) setState(() => _error = s.offlineError);
    }
  }

  Future<void> _pickNext(DateTime? current) async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: current ?? now,
      firstDate: DateTime(now.year - 1),
      lastDate: DateTime(now.year + 2),
    );
    if (picked != null) await _saveNext(picked);
  }

  Future<void> _saveNext(DateTime? day) async {
    final s = context.read<AppState>().s;
    final messenger = ScaffoldMessenger.of(context);
    try {
      await context.read<ProState>().setNextSession(widget.clientId, day);
    } on ApiException catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(e.message)));
    } catch (_) {
      messenger.showSnackBar(SnackBar(content: Text(s.offlineError)));
    }
  }

  /// Record (or withdraw) the client's consent to AI summaries, as the
  /// website's "Patient consent" dialog does.
  Future<void> _consent(ProClient c) async {
    final s = context.read<AppState>().s;
    final on = c.raw['ai_consent_enabled'] == true;
    var agreed = false;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setD) => AlertDialog(
          title: Text(s.tConsentTitle),
          content: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Text(s.tConsentBody, style: const TextStyle(height: 1.45)),
              if (!on)
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  value: agreed,
                  onChanged: (v) => setD(() => agreed = v == true),
                  title: Text(s.tConsentConfirm, style: const TextStyle(fontSize: 13)),
                ),
            ]),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.of(ctx).pop(false), child: Text(s.tCancel)),
            TextButton(
              onPressed: (on || agreed) ? () => Navigator.of(ctx).pop(true) : null,
              child: Text(on ? s.tDisableAi : s.tEnableAi),
            ),
          ],
        ),
      ),
    );
    if (ok != true || !mounted) return;
    final d = await proRun(context,
        () => proApi(context).post('/api/patients/${c.id}/consent', {'enabled': !on}),
        done: s.tSaved);
    if (d is Map && mounted) {
      setState(() => c.raw['ai_consent_enabled'] = d['ai_consent_enabled'] == true);
    }
  }

  Future<void> _option(String v, ProClient c) async {
    final s = context.read<AppState>().s;
    final api = proApi(context);
    final pro = context.read<ProState>();
    if (v == 'emr') {
      final items = _items ?? const <ProCheckIn>[];
      if (items.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(s.proNoCheckIns)));
        return;
      }
      final text = s.emrSummary(c.name, items, pro.painMode, s.tagLabel);
      await proCopy(text);
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(s.tCopied)));
      return;
    }
    if (v == 'web') {
      await showDialog<void>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text(s.tSessionRecording),
          content: Text(s.tSessionRecordingBody, style: const TextStyle(height: 1.45)),
          actions: [
            TextButton(onPressed: () => Navigator.of(ctx).pop(), child: Text(s.tCancel)),
            TextButton(
                onPressed: () {
                  Navigator.of(ctx).pop();
                  openWebsite();
                },
                child: Text(s.tOpenOnWebsite)),
          ],
        ),
      );
      return;
    }
    if (v == 'mode') {
      final cur = '${c.raw['check_in_mode_lock'] ?? 'any'}';
      final picked = await showModalBottomSheet<String>(
        context: context,
        showDragHandle: true,
        builder: (ctx) => SafeArea(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text(s.tCheckInMode,
                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
            ),
            for (final m in const ['any', 'questions', 'free'])
              ListTile(
                title: Text(s.tCheckInModeName(m)),
                trailing: (cur == m || (m == 'any' && cur == 'null'))
                    ? Icon(Icons.check_rounded, color: BtwColors.moss)
                    : null,
                onTap: () => Navigator.of(ctx).pop(m),
              ),
          ]),
        ),
      );
      if (picked == null || !mounted) return;
      final d = await proRun(context,
          () => api.put('/api/patients/${c.id}/check-in-mode', {'mode': picked}),
          done: s.tSaved);
      if (d is Map) setState(() => c.raw['check_in_mode_lock'] = d['check_in_mode_lock'] ?? picked);
      return;
    }
    if (v == 'invite') {
      if (!await proConfirm(context, title: s.tNewInvite, body: s.tNewInviteBody, action: s.tNewInvite)) return;
      if (!mounted) return;
      final d = await proRun(context, () => api.post('/api/patients/${c.id}/reset-access'));
      if (d != null) await pro.loadClients();
      return;
    }
    if (v == 'remove') {
      if (!await proConfirm(context, title: s.tRemoveClient, body: s.tRemoveClientBody, action: s.tRemoveClient)) return;
      if (!mounted) return;
      final nav = Navigator.of(context);
      final d = await proRun(context, () => api.delete('/api/patients/${c.id}'));
      if (d != null) {
        await pro.loadClients();
        nav.pop();
      }
    }
  }

  Future<void> _saveNote() async {
    final s = context.read<AppState>().s;
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _savingNote = true);
    try {
      await context.read<ProState>().saveNote(widget.clientId, _note.text);
      messenger.showSnackBar(SnackBar(content: Text(s.proNoteSaved)));
    } on ApiException catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(e.message)));
    } catch (_) {
      messenger.showSnackBar(SnackBar(content: Text(s.offlineError)));
    } finally {
      if (mounted) setState(() => _savingNote = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>().s;
    final c = _client(context.watch<ProState>());
    if (c == null) {
      return Scaffold(appBar: AppBar(), body: const SizedBox.shrink());
    }
    final items = _items;
    return Scaffold(
      appBar: AppBar(title: Text(c.name), actions: [
        PopupMenuButton<String>(
          tooltip: s.tClientOptions,
          onSelected: (v) => _option(v, c),
          itemBuilder: (_) => [
            PopupMenuItem(value: 'emr', child: Text(s.tCopyEmr)),
            if (!c.left) PopupMenuItem(value: 'mode', child: Text(s.tCheckInMode)),
            if (!c.left && c.raw['own_account'] != true)
              PopupMenuItem(value: 'invite', child: Text(s.tNewInvite)),
            PopupMenuItem(value: 'web', child: Text(s.tSessionRecording)),
            if (!c.left)
              PopupMenuItem(
                  value: 'remove',
                  child: Text(s.tRemoveClient,
                      style: TextStyle(color: BtwColors.clay))),
          ],
        ),
        if (!c.left)
          IconButton(
            tooltip: s.proMessages,
            icon: const Icon(Icons.chat_bubble_outline_rounded),
            onPressed: () => Navigator.of(context).push(MaterialPageRoute(
                builder: (_) => ProMessagesScreen(client: c))),
          ),
      ]),
      floatingActionButton: c.left
          ? null
          : FloatingActionButton.extended(
              onPressed: () => Navigator.of(context).push(MaterialPageRoute(
                  builder: (_) => ProMessagesScreen(client: c))),
              backgroundColor: BtwColors.moss,
              foregroundColor: Colors.white,
              icon: const Icon(Icons.chat_bubble_outline_rounded),
              label: Text(s.proMessage),
            ),
      body: SafeArea(
        child: RefreshIndicator(
          color: BtwColors.moss,
          onRefresh: _load,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(18, 8, 18, 96),
            children: [
              if (!c.joined && (c.inviteCode ?? '').isNotEmpty)
                Container(
                  margin: const EdgeInsets.only(bottom: 14),
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                      color: BtwColors.mossLight,
                      borderRadius: BorderRadius.circular(16)),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(s.proInvited,
                          style: const TextStyle(fontWeight: FontWeight.w700)),
                      const SizedBox(height: 4),
                      Text(s.proInviteLead,
                          style: TextStyle(
                              fontSize: 13, color: BtwColors.inkSoft)),
                      const SizedBox(height: 8),
                      Row(children: [
                        SelectableText(c.inviteCode!,
                            style: TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 1.5,
                                color: BtwColors.moss)),
                        const Spacer(),
                        TextButton(
                          onPressed: () async {
                            final messenger = ScaffoldMessenger.of(context);
                            await proCopy(c.inviteCode!);
                            messenger.showSnackBar(
                                SnackBar(content: Text(s.proCodeCopied)));
                          },
                          child: Text(s.proCopyCode),
                        ),
                      ]),
                      Align(
                        alignment: Alignment.centerRight,
                        child: TextButton.icon(
                          onPressed: () async {
                            final messenger = ScaffoldMessenger.of(context);
                            await proCopy(s.inviteMessage(c.inviteCode!));
                            messenger.showSnackBar(
                                SnackBar(content: Text(s.proCodeCopied)));
                          },
                          icon: const Icon(Icons.message_outlined, size: 16),
                          label: Text(s.tCopyInvite),
                        ),
                      ),
                    ],
                  ),
                ),
              if (!c.left)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Row(children: [
                    Icon(Icons.event_rounded,
                        size: 18, color: BtwColors.moss),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                          c.nextSession == null
                              ? '${s.proNextSession}: ${s.proNoNext}'
                              : '${s.proNextSession}: ${_day(c.nextSession!)}',
                          style: const TextStyle(fontWeight: FontWeight.w600)),
                    ),
                    TextButton(
                      onPressed: () => _pickNext(c.nextSession),
                      child: Text(c.nextSession == null
                          ? s.proSetNext
                          : s.proChangeNext),
                    ),
                    if (c.nextSession != null)
                      IconButton(
                        tooltip: s.proClearNext,
                        icon: Icon(Icons.close_rounded,
                            size: 18, color: BtwColors.inkSoft),
                        onPressed: () => _saveNext(null),
                      ),
                  ]),
                ),
              if (!c.left)
                Align(
                  alignment: Alignment.centerLeft,
                  child: ActionChip(
                    avatar: Icon(
                        c.raw['ai_consent_enabled'] == true
                            ? Icons.auto_awesome_rounded
                            : Icons.auto_awesome_outlined,
                        size: 16,
                        color: BtwColors.moss),
                    label: Text(c.raw['ai_consent_enabled'] == true ? s.tAiOn : s.tAiOff,
                        style: const TextStyle(fontSize: 12.5)),
                    onPressed: () => _consent(c),
                  ),
                ),
              const SizedBox(height: 6),
              ProClientTools(client: c),
              const SizedBox(height: 14),
              Text(s.proNoteTitle,
                  style: TextStyle(
                      fontSize: 12,
                      letterSpacing: 0.5,
                      fontWeight: FontWeight.w700,
                      color: BtwColors.inkSoft)),
              const SizedBox(height: 6),
              TextField(
                controller: _note,
                minLines: 2,
                maxLines: 6,
                maxLength: 5000,
                decoration: InputDecoration(hintText: s.proNoteHint),
              ),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: _savingNote ? null : _saveNote,
                  child: Text(s.proSaveNote),
                ),
              ),
              const Divider(height: 24),
              if (_error != null)
                Text(_error!, style: TextStyle(color: BtwColors.clay))
              else if (items == null)
                Padding(
                  padding: EdgeInsets.all(28),
                  child: Center(
                      child: CircularProgressIndicator(color: BtwColors.moss)),
                )
              else if (items.isEmpty)
                Text(s.proNoCheckIns,
                    style: TextStyle(color: BtwColors.inkSoft))
              else ...[
                ProTrendsCard(
                    checkIns: items,
                    pain: context.watch<ProState>().painMode,
                    tagField: context.watch<ProState>().field),
                ...items.map((ci) => _CheckInTile(
                    ci: ci,
                    clientId: c.id,
                    onDeleted: () => setState(() => _items?.remove(ci)))),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _CheckInTile extends StatelessWidget {
  const _CheckInTile(
      {required this.ci, required this.clientId, required this.onDeleted});
  final ProCheckIn ci;
  final String clientId;
  final VoidCallback onDeleted;

  Future<void> _photo(BuildContext context) async {
    final bytes = await proRun(context, () => proApi(context)
        .getBytes('/api/patients/$clientId/check-ins/${ci.id}/photo'));
    if (bytes == null || !context.mounted) return;
    await showDialog<void>(
      context: context,
      builder: (ctx) => Dialog(
        child: InteractiveViewer(child: Image.memory(bytes)),
      ),
    );
  }

  Future<void> _delete(BuildContext context) async {
    final s = context.read<AppState>().s;
    if (!await proConfirm(context,
        title: s.tDeleteCheckIn, body: s.tDeleteCheckInBody, action: s.tDelete)) {
      return;
    }
    if (!context.mounted) return;
    final d = await proRun(context,
        () => proApi(context).delete('/api/patients/$clientId/check-ins/${ci.id}'));
    if (d != null) onDeleted();
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>().s;
    final when =
        '${_day(ci.at)} ${ci.at.hour.toString().padLeft(2, '0')}:${ci.at.minute.toString().padLeft(2, '0')}';
    final pro = context.watch<ProState>();
    final pain = pro.painMode;
    final full = CheckIn(ci.raw, tagField: pro.field);
    final pm = full.painMap;
    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: () => Navigator.of(context).push(MaterialPageRoute(
          builder: (_) => CheckInDetailScreen(
                checkIn: full,
                pain: pain,
                loadPhoto: () => proApi(context)
                    .getBytes('/api/patients/$clientId/check-ins/${ci.id}/photo'),
                loadAudio: () => proApi(context)
                    .getBytes('/api/patients/$clientId/check-ins/${ci.id}/audio'),
              ))),
      child: Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: BtwColors.panel,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
            color: ci.risk ? BtwColors.clay : BtwColors.line,
            width: ci.risk ? 1.5 : 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Text(when,
                style: TextStyle(
                    fontSize: 12.5, color: BtwColors.inkSoft)),
            const Spacer(),
            if (ci.mood != null)
              Text((pain ? s.proPain(ci.mood!) : s.proMood(ci.mood!)) + s.est(ci.moodInferred),
                  style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: BtwColors.moss)),
            PopupMenuButton<String>(
              padding: EdgeInsets.zero,
              icon: Icon(Icons.more_vert_rounded,
                  size: 18, color: BtwColors.inkSoft),
              onSelected: (v) {
                if (v == 'photo') _photo(context);
                if (v == 'delete') _delete(context);
              },
              itemBuilder: (_) => [
                if (ci.hasPhoto)
                  PopupMenuItem(value: 'photo', child: Text(s.tViewPhoto)),
                PopupMenuItem(
                    value: 'delete',
                    child: Text(s.tDeleteCheckIn,
                        style: TextStyle(color: BtwColors.clay))),
              ],
            ),
          ]),
          if (ci.risk) ...[
            const SizedBox(height: 6),
            Text(s.proFlagged,
                style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: BtwColors.clay)),
          ],
          if (ci.summary.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(ci.summary, style: const TextStyle(height: 1.45)),
          ] else if (ci.hasVoice) ...[
            const SizedBox(height: 6),
            Text(s.proVoice, style: TextStyle(color: BtwColors.inkSoft)),
          ],
          if (ci.hasVoice) ...[
            const SizedBox(height: 4),
            VoiceMemoPlayer(
              load: () => proApi(context)
                  .getBytes('/api/patients/$clientId/check-ins/${ci.id}/audio'),
              playLabel: s.playVoice,
              pauseLabel: s.pauseVoice,
              cantPlay: s.cantPlayVoice,
            ),
          ],
          if (ci.hasPhoto) ...[
            const SizedBox(height: 6),
            TextButton.icon(
              onPressed: () => _photo(context),
              icon: const Icon(Icons.image_outlined, size: 18),
              label: Text(s.tViewPhoto),
            ),
          ],
          if (full.exerciseStatus != null) ...[
            const SizedBox(height: 6),
            Text('${s.exercisesLabel}: ${s.exerciseStatusLabel(full.exerciseStatus!)}',
                style: const TextStyle(fontSize: 13)),
          ],
          for (final a in full.planAnswers)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text('${a.key} · ${s.planAnswerLabel(a.value)}',
                  style: const TextStyle(fontSize: 13)),
            ),
          if (pm != null) ...[
            const SizedBox(height: 6),
            Text(painSummary(pm, full.painSens, s.isFr),
                style: TextStyle(fontSize: 13, color: BtwColors.inkSoft)),
          ],
          if ((full.followupQuestion ?? '').isNotEmpty &&
              (full.followupAnswer ?? '').isNotEmpty) ...[
            const SizedBox(height: 6),
            Text('${s.followUpLabel}: ${full.followupQuestion}\n${full.followupAnswer}',
                style: const TextStyle(fontSize: 13, height: 1.4)),
          ],
          if (ci.tags.isNotEmpty) ...[
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: full.tags
                  .take(6)
                  .map((tg) => Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                            color: BtwColors.cream,
                            borderRadius: BorderRadius.circular(10)),
                        child: Text(s.tagLabel(tg),
                            style: const TextStyle(fontSize: 11.5)),
                      ))
                  .toList(),
            ),
          ],
        ],
      ),
      ),
    );
  }
}

/// The message thread with one client: read their replies, write back.
class ProMessagesScreen extends StatefulWidget {
  const ProMessagesScreen({super.key, required this.client});
  final ProClient client;

  @override
  State<ProMessagesScreen> createState() => _ProMessagesScreenState();
}

class _ProMessagesScreenState extends State<ProMessagesScreen> {
  final _text = TextEditingController();
  final _scroll = ScrollController();
  List<ProMessage>? _items;
  bool _connected = true;
  bool _sending = false;
  String? _error;

  /// What the box held before "Draft with AI" or "Improve wording", so the
  /// change can be undone (the website's Undo).
  String? _undo;

  @override
  void initState() {
    super.initState();
    _load();
  }

  /// The website's "Draft with AI": a short warm message from their check-ins.
  Future<void> _draftAi() async {
    final lang = context.read<AppState>().s.isFr ? 'fr' : 'en';
    setState(() => _sending = true);
    final d = await proRun(context, () => proApi(context)
        .get('/api/patients/${widget.client.id}/encouragement?lang=$lang'));
    if (!mounted) return;
    setState(() {
      _sending = false;
      if (d is Map && '${d['message'] ?? ''}'.isNotEmpty) {
        _undo = _text.text;
        _text.text = '${d['message']}';
      }
    });
  }

  @override
  void dispose() {
    _text.dispose();
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final s = context.read<AppState>().s;
    try {
      final r = await context.read<ProState>().messages(widget.client.id);
      if (!mounted) return;
      setState(() {
        _items = r.messages;
        _connected = r.connected;
        _error = null;
      });
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (_scroll.hasClients) _scroll.jumpTo(_scroll.position.maxScrollExtent);
      });
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (_) {
      if (mounted) setState(() => _error = s.offlineError);
    }
  }

  /// The website's "improve wording": a warmer, clearer version of the draft.
  Future<void> _polish() async {
    final text = _text.text.trim();
    if (text.isEmpty) return;
    setState(() => _sending = true);
    final d = await proRun(context,
        () => proApi(context).post('/api/clinician/polish-message', {'text': text}));
    if (!mounted) return;
    setState(() => _sending = false);
    if (d is Map && d['message'] is String) {
      setState(() {
        _undo = _text.text;
        _text.text = d['message'] as String;
      });
    }
  }

  /// Ideas for what to write, ordered by what fits this client right now
  /// (same rules as the website).
  List<MessageIdea> _ideas(S s) {
    final c = widget.client;
    final pain = context.read<ProState>().painMode;
    final last = c.lastCheckIn;
    final days = last == null ? 1 << 30 : DateTime.now().difference(last).inHours / 24;
    final mood = c.lastMood;
    final hard = mood != null && days <= 10 && (pain ? mood >= 7 : mood <= 3);
    ProMessage? newest;
    for (final m in _items ?? const <ProMessage>[]) {
      if (newest == null || m.at.isAfter(newest.at)) newest = m;
    }
    return proMessageIdeas(
      fr: s.isFr,
      kind: ideaKindForField(S.proField),
      name: c.name,
      nextSession: c.nextSession,
      lastFromThem: newest != null && newest.fromClient,
      hard: hard,
      quiet: c.joined && days > 7,
      consistent: !hard && days <= 3,
    );
  }

  Future<void> _send() async {
    final body = _text.text.trim();
    if (body.isEmpty || _sending) return;
    final s = context.read<AppState>().s;
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _sending = true);
    try {
      await context.read<ProState>().sendMessage(widget.client.id, body);
      _text.clear();
      await _load();
    } on ApiException catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(e.message)));
    } catch (_) {
      messenger.showSnackBar(SnackBar(content: Text(s.offlineError)));
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>().s;
    final items = _items;
    return Scaffold(
      appBar: AppBar(title: Text(widget.client.name)),
      body: SafeArea(
        child: Column(
          children: [
            if (!_connected)
              Container(
                width: double.infinity,
                color: BtwColors.mossLight,
                padding: const EdgeInsets.all(12),
                child: Text(s.proNotJoinedMsg,
                    style: TextStyle(fontSize: 13, color: BtwColors.ink)),
              ),
            Expanded(
              child: _error != null
                  ? Center(
                      child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Text(_error!,
                          style: TextStyle(color: BtwColors.clay)),
                    ))
                  : items == null
                      ? Center(
                          child:
                              CircularProgressIndicator(color: BtwColors.moss))
                      : RefreshIndicator(
                          color: BtwColors.moss,
                          onRefresh: _load,
                          child: items.isEmpty
                              ? ListView(
                                  padding: const EdgeInsets.all(24),
                                  children: [
                                    Text(s.proNoMessages,
                                        textAlign: TextAlign.center,
                                        style: TextStyle(
                                            height: 1.5,
                                            color: BtwColors.inkSoft)),
                                  ],
                                )
                              : ListView.builder(
                                  controller: _scroll,
                                  padding: const EdgeInsets.fromLTRB(
                                      14, 12, 14, 12),
                                  itemCount: items.length,
                                  itemBuilder: (_, i) =>
                                      _Bubble(m: items[i], seen: s.proSeen),
                                ),
                        ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 4),
              child: Text(s.proNotCrisis,
                  style: TextStyle(
                      fontSize: 11.5, color: BtwColors.inkSoft)),
            ),
            if (widget.client.joined && !widget.client.left)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Row(children: [
                  TextButton.icon(
                    onPressed: _sending ? null : _draftAi,
                    icon: const Icon(Icons.auto_awesome_rounded, size: 16),
                    label: Text(s.tDraftAi),
                  ),
                  if (_undo != null)
                    TextButton(
                      onPressed: () => setState(() {
                        _text.text = _undo!;
                        _undo = null;
                      }),
                      child: Text(s.tUndo),
                    ),
                ]),
              ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: MessageIdeasRow(
                label: s.msgIdeas,
                ideas: _ideas(s),
                onPick: (it) => setState(() {
                  _undo ??= _text.text;
                  applyMessageIdea(_text, it);
                }),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 4, 12, 10),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _text,
                      minLines: 1,
                      maxLines: 5,
                      maxLength: 1200,
                      textCapitalization: TextCapitalization.sentences,
                      decoration: InputDecoration(
                          hintText: s.proMessageHint,
                          counterText: '',
                          isDense: true),
                    ),
                  ),
                  IconButton(
                    tooltip: s.tPolish,
                    icon: Icon(Icons.auto_fix_high_rounded,
                        color: BtwColors.moss),
                    onPressed: _sending ? null : _polish,
                  ),
                  IconButton.filled(
                    tooltip: s.proSend,
                    onPressed: _sending ? null : _send,
                    style: IconButton.styleFrom(
                        backgroundColor: BtwColors.moss,
                        foregroundColor: Colors.white),
                    icon: const Icon(Icons.send_rounded),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Bubble extends StatelessWidget {
  const _Bubble({required this.m, required this.seen});
  final ProMessage m;
  final String seen;

  @override
  Widget build(BuildContext context) {
    final mine = !m.fromClient;
    final when =
        '${_day(m.at)} ${m.at.hour.toString().padLeft(2, '0')}:${m.at.minute.toString().padLeft(2, '0')}';
    return Align(
      alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        constraints: BoxConstraints(
            maxWidth: MediaQuery.of(context).size.width * 0.78),
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.fromLTRB(12, 9, 12, 7),
        decoration: BoxDecoration(
          color: mine ? BtwColors.moss : BtwColors.panel,
          borderRadius: BorderRadius.circular(16),
          border: mine ? null : Border.all(color: BtwColors.line),
        ),
        child: Column(
          crossAxisAlignment:
              mine ? CrossAxisAlignment.end : CrossAxisAlignment.start,
          children: [
            Text(m.body,
                style: TextStyle(
                    height: 1.4,
                    color: mine ? Colors.white : BtwColors.ink)),
            const SizedBox(height: 4),
            Text(mine && m.read ? '$when · $seen' : when,
                style: TextStyle(
                    fontSize: 10.5,
                    color: mine ? Colors.white70 : BtwColors.inkSoft)),
          ],
        ),
      ),
    );
  }
}

/// The website's traffic-light dot: red needs attention now, amber doing
/// okay, green doing well, grey no check-ins yet.
class _Dot extends StatelessWidget {
  const _Dot(this.status);
  final String status;

  @override
  Widget build(BuildContext context) {
    final color = switch (status) {
      'high' => const Color(0xFFD9534F),
      'mid' => const Color(0xFFE08A2E),
      'good' => const Color(0xFF3FA35B),
      _ => const Color(0xFFCFCFCF),
    };
    return Container(
        width: 9,
        height: 9,
        decoration: BoxDecoration(color: color, shape: BoxShape.circle));
  }
}

/// Charts a clinic setup brought in wait unread until the professional
/// confirms their patients agreed, as on the website's caseload.
class _ImportedChartsCard extends StatefulWidget {
  const _ImportedChartsCard();

  @override
  State<_ImportedChartsCard> createState() => _ImportedChartsCardState();
}

class _ImportedChartsCardState extends State<_ImportedChartsCard> {
  bool _ok = false;
  bool _busy = false;
  String? _msg;

  Future<void> _read() async {
    setState(() => _busy = true);
    final s = context.read<AppState>().s;
    final pro = context.read<ProState>();
    try {
      final n = await pro.readImportedCharts();
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(s.tChartsReading(n))));
    } on ApiException catch (e) {
      if (mounted) setState(() { _msg = e.message; _busy = false; });
    } catch (_) {
      if (mounted) setState(() { _msg = s.tRetry; _busy = false; });
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>().s;
    final pro = context.watch<ProState>();
    return ProCard(
      title: s.tChartsWaiting(pro.unreadCharts, pro.unreadChartPeople),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(s.tChartsWaitingSub,
            style: TextStyle(fontSize: 13.5, height: 1.45, color: BtwColors.inkSoft)),
        const SizedBox(height: 6),
        CheckboxListTile(
          value: _ok,
          onChanged: _busy ? null : (v) => setState(() => _ok = v ?? false),
          contentPadding: EdgeInsets.zero,
          controlAffinity: ListTileControlAffinity.leading,
          dense: true,
          title: Text(s.tChartsConfirm, style: const TextStyle(fontSize: 13.5, height: 1.4)),
        ),
        FilledButton(
          onPressed: _ok && !_busy ? _read : null,
          child: Text(s.tChartsRead),
        ),
        if (_msg != null) ...[
          const SizedBox(height: 6),
          Text(_msg!, style: TextStyle(color: BtwColors.clay, fontSize: 13)),
        ],
      ]),
    );
  }
}
