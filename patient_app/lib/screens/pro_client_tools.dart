import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:printing/printing.dart';
import 'package:provider/provider.dart';

import '../app_state.dart';
import '../pro_state.dart';
import '../pro_strings.dart';
import '../theme.dart';
import 'advanced_stats_screen.dart';
import 'pro_widgets.dart';

// The client page's tools, mirroring the website's client panel: session
// prep, signature read, progress note, report or letter, program, check-in
// questions, topics to discuss, documents, health and an encouragement draft.
// Session recording and the full record download stay on the website (a
// computer task), and the page says so.

List<String> _strList(Object? v) =>
    v is List ? v.map((e) => '$e').where((e) => e.trim().isNotEmpty).toList() : const [];

Map<String, dynamic> _map(Object? v) =>
    v is Map ? v.cast<String, dynamic>() : <String, dynamic>{};

String _lang(BuildContext context) =>
    context.read<AppState>().s.isFr ? 'fr' : 'en';

/// The grid of tools on a client's page.
class ProClientTools extends StatelessWidget {
  const ProClientTools({super.key, required this.client});
  final ProClient client;

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>().s;
    final id = client.id;
    final name = client.name;
    // Three tiles per row, filling the width, so labels wrap whole words.
    final tileW = (MediaQuery.of(context).size.width - 36 - 16) / 3;
    Widget tile(IconData icon, String label, Widget Function() page) => SizedBox(
          width: tileW,
          child: InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: () => Navigator.of(context)
                .push(MaterialPageRoute(builder: (_) => page())),
            child: Container(
              padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 6),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: BtwColors.line),
              ),
              child: Column(children: [
                Icon(icon, color: BtwColors.moss),
                const SizedBox(height: 6),
                Text(label,
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 12, height: 1.2)),
              ]),
            ),
          ),
        );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ProLabel(s.tTools),
        Wrap(spacing: 8, runSpacing: 8, children: [
          tile(Icons.event_note_rounded, s.tPrep, () => ProPrepScreen(clientId: id, name: name)),
          tile(Icons.auto_awesome_rounded, s.tSignature, () => ProSignatureScreen(clientId: id, name: name)),
          tile(Icons.description_outlined, s.tNote, () => ProNoteScreen(clientId: id, name: name)),
          tile(Icons.mail_outline_rounded, s.tReport, () => ProReportScreen(clientId: id, name: name)),
          tile(Icons.fitness_center_rounded, s.tProgramShort, () => ProProgramScreen(clientId: id, name: name)),
          tile(Icons.quiz_outlined, s.tPlanQuestions, () => ProPlanQuestionsScreen(client: client)),
          tile(Icons.forum_outlined, s.tTopics, () => ProTopicsScreen(clientId: id, name: name)),
          tile(Icons.folder_outlined, s.tDocuments, () => ProDocumentsScreen(clientId: id, name: name)),
          tile(Icons.favorite_border_rounded, s.tHealth, () => ProHealthScreen(clientId: id, name: name)),
          if (!client.left)
            tile(Icons.volunteer_activism_outlined, s.tEncouragement, () => ProEncouragementScreen(clientId: id, name: name)),
        ]),
      ],
    );
  }
}

/// A one-shot AI read (prep, signature) with a refresh button.
class _AiReadScreen extends StatefulWidget {
  const _AiReadScreen({required this.title, required this.load, required this.body});
  final String title;
  final Future<Map<String, dynamic>> Function(BuildContext) load;
  final Widget Function(BuildContext, Map<String, dynamic>) body;

  @override
  State<_AiReadScreen> createState() => _AiReadScreenState();
}

class _AiReadScreenState extends State<_AiReadScreen> {
  int _gen = 0;

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>().s;
    return ProPage(
      title: widget.title,
      actions: [
        IconButton(
          tooltip: s.tRefresh,
          icon: const Icon(Icons.refresh_rounded),
          onPressed: () => setState(() => _gen++),
        ),
      ],
      children: [
        ProLoader<Map<String, dynamic>>(
          key: ValueKey(_gen),
          load: () => widget.load(context),
          builder: (ctx, d, _) => d['needsData'] == true
              ? ProCard(child: Text(s.tNeedsData, style: const TextStyle(height: 1.45)))
              : widget.body(ctx, d),
        ),
      ],
    );
  }
}

class ProPrepScreen extends StatelessWidget {
  const ProPrepScreen({super.key, required this.clientId, required this.name});
  final String clientId, name;

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>().s;
    return _AiReadScreen(
      title: '${s.tPrep} · $name',
      load: (c) async => _map(await proApi(c).get('/api/patients/$clientId/prep?lang=${_lang(c)}')),
      body: (c, d) {
        final brief = '${d['brief'] ?? ''}';
        final talk = _strList(d['talking_points']);
        final watch = _strList(d['watch']);
        final all = [brief, if (talk.isNotEmpty) '\n${s.tPrepTalking}:\n- ${talk.join('\n- ')}', if (watch.isNotEmpty) '\n${s.tPrepWatch}:\n- ${watch.join('\n- ')}'].join('\n');
        return ProCard(
          trailing: ProCopyButton(all.trim()),
          title: s.tPrep,
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(brief, style: const TextStyle(height: 1.5)),
            if (talk.isNotEmpty) ...[ProLabel(s.tPrepTalking), ProBullets(talk)],
            if (watch.isNotEmpty) ...[ProLabel(s.tPrepWatch), ProBullets(watch)],
          ]),
        );
      },
    );
  }
}

class ProSignatureScreen extends StatelessWidget {
  const ProSignatureScreen({super.key, required this.clientId, required this.name});
  final String clientId, name;

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>().s;
    return _AiReadScreen(
      title: '${s.tSignature} · $name',
      load: (c) async => _map(await proApi(c).get('/api/patients/$clientId/signature?lang=${_lang(c)}')),
      body: (c, d) {
        final read = '${d['read'] ?? ''}';
        final points = _strList(d['points']);
        final lens = _map(d['lens']);
        final title = '${lens['title'] ?? lens['name'] ?? s.tSignature}';
        return ProCard(
          title: title,
          trailing: ProCopyButton([read, ...points.map((p) => '- $p')].join('\n')),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(read, style: const TextStyle(height: 1.5)),
            if (points.isNotEmpty) ...[const SizedBox(height: 10), ProBullets(points)],
          ]),
        );
      },
    );
  }
}

/// A text the AI drafted, editable, with copy.
class _DraftBox extends StatelessWidget {
  const _DraftBox({required this.controller, required this.title});
  final TextEditingController controller;

  /// The PDF's title (e.g. "Progress note · Sam").
  final String title;

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>().s;
    return ProCard(
      title: s.tAiDraft,
      trailing: ValueListenableBuilder<TextEditingValue>(
        valueListenable: controller,
        builder: (_, v, __) => Row(mainAxisSize: MainAxisSize.min, children: [
          IconButton(
            tooltip: s.tPdf,
            icon: const Icon(Icons.picture_as_pdf_outlined, color: BtwColors.moss),
            onPressed: v.text.isEmpty ? null : () => proPrintText(context, title, v.text),
          ),
          ProCopyButton(v.text),
        ]),
      ),
      child: TextField(
        controller: controller,
        minLines: 6,
        maxLines: null,
        style: const TextStyle(height: 1.45),
        decoration: const InputDecoration(border: InputBorder.none, isDense: true),
      ),
    );
  }
}

class ProNoteScreen extends StatefulWidget {
  const ProNoteScreen({super.key, required this.clientId, required this.name});
  final String clientId, name;

  @override
  State<ProNoteScreen> createState() => _ProNoteScreenState();
}

class _ProNoteScreenState extends State<ProNoteScreen> {
  final _findings = TextEditingController();
  final _assessment = TextEditingController();
  final _plan = TextEditingController();
  final _note = TextEditingController();
  bool _busy = false, _needsData = false;

  @override
  void dispose() {
    _findings.dispose();
    _assessment.dispose();
    _plan.dispose();
    _note.dispose();
    super.dispose();
  }

  Future<void> _draft() async {
    setState(() => _busy = true);
    // The website's dictation sections: each part goes into the notes under
    // its heading ("Assessment: …"), and the note is written from all of it.
    final s = context.read<AppState>().s;
    final parts = [
      if (_findings.text.trim().isNotEmpty) '${s.tFindings}: ${_findings.text.trim()}',
      if (_assessment.text.trim().isNotEmpty) '${s.tAssessment}: ${_assessment.text.trim()}',
      if (_plan.text.trim().isNotEmpty) '${s.tPlanSec}: ${_plan.text.trim()}',
    ];
    final d = await proRun(context, () async => _map(await proApi(context).post(
        '/api/patients/${widget.clientId}/note',
        {'findings': parts.join('\n'), 'lang': _lang(context)})));
    if (!mounted) return;
    setState(() {
      _busy = false;
      if (d != null) {
        _needsData = d['needsData'] == true;
        _note.text = '${d['note'] ?? ''}';
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>().s;
    return ProPage(title: '${s.tNote} · ${widget.name}', children: [
      ProCard(
        title: s.tNoteFindings,
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(s.tNoteFindingsHint, style: const TextStyle(fontSize: 12.5, color: BtwColors.inkSoft)),
          const SizedBox(height: 6),
          for (final f in [(_findings, s.tFindings), (_assessment, s.tAssessment), (_plan, s.tPlanSec)])
            TextField(
              controller: f.$1,
              minLines: 2,
              maxLines: 6,
              maxLength: 1500,
              decoration: InputDecoration(labelText: f.$2),
            ),
          Text(s.tDictateHint, style: const TextStyle(fontSize: 12, color: BtwColors.inkSoft)),
          Align(
            alignment: Alignment.centerRight,
            child: FilledButton(
              onPressed: _busy ? null : _draft,
              child: Text(_busy ? s.tWorking : s.tNoteDraft),
            ),
          ),
        ]),
      ),
      if (_needsData) ProCard(child: Text(s.tNeedsData)),
      if (_note.text.isNotEmpty) _DraftBox(controller: _note, title: '${s.tNote} · ${widget.name}'),
    ]);
  }
}

class ProReportScreen extends StatefulWidget {
  const ProReportScreen({super.key, required this.clientId, required this.name});
  final String clientId, name;

  @override
  State<ProReportScreen> createState() => _ProReportScreenState();
}

class _ProReportScreenState extends State<ProReportScreen> {
  static const _kinds = ['progress', 'discharge', 'referral', 'insurer', 'school'];
  String _kind = 'progress';
  final _recipient = TextEditingController();
  final _report = TextEditingController();
  bool _busy = false, _needsData = false;

  @override
  void dispose() {
    _recipient.dispose();
    _report.dispose();
    super.dispose();
  }

  Future<void> _draft() async {
    setState(() => _busy = true);
    final d = await proRun(context, () async => _map(await proApi(context).post(
        '/api/patients/${widget.clientId}/report',
        {'kind': _kind, 'recipient': _recipient.text.trim(), 'lang': _lang(context)})));
    if (!mounted) return;
    setState(() {
      _busy = false;
      if (d != null) {
        _needsData = d['needsData'] == true;
        _report.text = '${d['report'] ?? ''}';
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>().s;
    return ProPage(title: '${s.tReport} · ${widget.name}', children: [
      ProCard(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          DropdownButtonFormField<String>(
            initialValue: _kind,
            isExpanded: true,
            decoration: InputDecoration(labelText: s.tReportKind),
            items: [
              for (final k in _kinds)
                DropdownMenuItem(value: k, child: Text(s.tReportKindName(k))),
            ],
            onChanged: (v) => setState(() => _kind = v ?? 'progress'),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _recipient,
            maxLength: 120,
            decoration: InputDecoration(labelText: s.tReportRecipient),
          ),
          Align(
            alignment: Alignment.centerRight,
            child: FilledButton(
              onPressed: _busy ? null : _draft,
              child: Text(_busy ? s.tWorking : s.tReportDraft),
            ),
          ),
        ]),
      ),
      if (_needsData) ProCard(child: Text(s.tNeedsData)),
      if (_report.text.isNotEmpty)
        _DraftBox(controller: _report, title: '${s.tReportKindName(_kind)} · ${widget.name}'),
    ]);
  }
}

class ProProgramScreen extends StatefulWidget {
  const ProProgramScreen({super.key, required this.clientId, required this.name});
  final String clientId, name;

  @override
  State<ProProgramScreen> createState() => _ProProgramScreenState();
}

class _ProProgramScreenState extends State<ProProgramScreen> {
  List<Map<String, dynamic>>? _items;
  Map<String, dynamic> _context = {};
  List<Map<String, dynamic>> _suggestions = [];
  List<Map<String, dynamic>> _review = [];
  String _caution = '';
  bool _busy = false;
  String? _error;
  List<Map<String, dynamic>> _checkIns = [];
  final _extApp = TextEditingController();

  ProClient? get _client {
    for (final c in context.read<ProState>().clients) {
      if (c.id == widget.clientId) return c;
    }
    return null;
  }

  bool get _external => _client?.raw['hep_external'] == true;

  @override
  void dispose() {
    _extApp.dispose();
    super.dispose();
  }

  /// Check-ins from the last two weeks, for adherence (as on the website).
  List<Map<String, dynamic>> get _recent {
    final cutoff = DateTime.now().subtract(const Duration(days: 14));
    return _checkIns.where((c) {
      final t = DateTime.tryParse('${c['submitted_at'] ?? ''}');
      return t != null && t.isAfter(cutoff);
    }).toList();
  }

  ({int n, int of}) _adherence(String exId) {
    final r = _recent;
    final n = r.where((c) => c['exercises_done'] is List && (c['exercises_done'] as List).contains(exId)).length;
    return (n: n, of: r.length);
  }

  Future<void> _setExternal(bool external, String app) async {
    final c = _client;
    final d = await proRun(context, () => proApi(context).put(
        '/api/patients/${widget.clientId}/exercise-source', {'external': external, 'app': app}));
    if (d is Map && c != null && mounted) {
      setState(() {
        c.raw['hep_external'] = d['external'] == true;
        c.raw['hep_app'] = d['app'];
      });
    }
  }

  String get _base => '/api/patients/${widget.clientId}/exercises';

  @override
  void initState() {
    super.initState();
    _load();
  }

  List<Map<String, dynamic>> _list(Object? v) =>
      v is List ? v.map(_map).toList() : <Map<String, dynamic>>[];

  Future<void> _load() async {
    final s = context.read<AppState>().s;
    try {
      final api = proApi(context);
      final client = _client;
      final d = _map(await api.get(_base));
      final cis = await api.get('/api/patients/${widget.clientId}/check-ins');
      _checkIns = cis is List ? cis.map(_map).toList() : <Map<String, dynamic>>[];
      _extApp.text = '${client?.raw['hep_app'] ?? ''}';
      if (mounted) {
        setState(() {
          _items = _list(d['exercises']);
          _context = _map(d['context']);
          _error = null;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _error = e is Exception ? '$e' : s.offlineError);
    }
  }

  Future<void> _add([Map<String, dynamic>? preset]) async {
    final s = context.read<AppState>().s;
    final name = TextEditingController(text: '${preset?['name'] ?? ''}');
    final desc = TextEditingController(text: '${preset?['description'] ?? ''}');
    final dose = TextEditingController(text: '${preset?['dosage'] ?? ''}');
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(s.tAddItem),
        content: SingleChildScrollView(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            TextField(controller: name, maxLength: 80, decoration: InputDecoration(labelText: s.tExerciseName)),
            TextField(controller: desc, maxLength: 400, maxLines: 3, decoration: InputDecoration(labelText: s.tExerciseDesc)),
            TextField(controller: dose, maxLength: 120, decoration: InputDecoration(labelText: s.tExerciseDose)),
          ]),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(false), child: Text(s.tCancel)),
          TextButton(onPressed: () => Navigator.of(ctx).pop(true), child: Text(s.tAdd)),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    final body = {'name': name.text.trim(), 'description': desc.text.trim(), 'dosage': dose.text.trim()};
    final d = await proRun(context, () async => _map(await proApi(context).post(_base, body)), done: s.tSaved);
    if (d != null && mounted) setState(() => _items = _list(d['exercises']));
  }

  Future<void> _remove(String exId) async {
    final d = await proRun(context, () async => _map(await proApi(context).delete('$_base/$exId')));
    if (d != null && mounted) setState(() => _items = _list(d['exercises']));
  }

  Future<void> _suggest() async {
    final s = context.read<AppState>().s;
    final goal = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(s.tSuggest),
        content: TextField(controller: goal, maxLength: 200, decoration: InputDecoration(labelText: s.tSuggestGoal)),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(false), child: Text(s.tCancel)),
          TextButton(onPressed: () => Navigator.of(ctx).pop(true), child: Text(s.tGenerate)),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    setState(() => _busy = true);
    final d = await proRun(context, () async => _map(await proApi(context)
        .post('$_base/suggest', {'goal': goal.text.trim(), 'lang': _lang(context)})));
    if (!mounted) return;
    setState(() {
      _busy = false;
      if (d != null) {
        _suggestions = _list(d['suggestions']);
        _caution = '${d['caution'] ?? ''}';
      }
    });
  }

  Future<void> _reviewProgram() async {
    setState(() => _busy = true);
    final d = await proRun(context, () async =>
        _map(await proApi(context).post('$_base/review', {'lang': _lang(context)})));
    if (!mounted) return;
    setState(() {
      _busy = false;
      if (d != null) _review = _list(d['suggestions']);
    });
  }

  Future<void> _applyReview(Map<String, dynamic> r) async {
    final s = context.read<AppState>().s;
    final action = '${r['action']}';
    final exId = r['exerciseId'] is String ? r['exerciseId'] as String : null;
    final body = {'name': '${r['name'] ?? ''}', 'description': '${r['description'] ?? ''}', 'dosage': '${r['dosage'] ?? ''}'};
    Map<String, dynamic>? d;
    if (action == 'remove' && exId != null) {
      d = await proRun(context, () async => _map(await proApi(context).delete('$_base/$exId')), done: s.tSaved);
    } else if ((action == 'progress' || action == 'ease') && exId != null) {
      d = await proRun(context, () async => _map(await proApi(context).patch('$_base/$exId', body)), done: s.tSaved);
    } else {
      d = await proRun(context, () async => _map(await proApi(context).post(_base, body)), done: s.tSaved);
    }
    final res = d;
    if (res != null && mounted) {
      setState(() {
        _items = _list(res['exercises']);
        _review.remove(r);
      });
    }
  }

  Widget _itemTile(Map<String, dynamic> e, {Widget? trailing, String? extra}) {
    final sub = [e['dosage'], e['description'], extra].where((v) => v != null && '$v'.trim().isNotEmpty).join(' · ');
    return ListTile(
      contentPadding: EdgeInsets.zero,
      title: Text('${e['name'] ?? ''}', style: const TextStyle(fontWeight: FontWeight.w600)),
      subtitle: sub.isEmpty ? null : Text(sub),
      trailing: trailing,
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>().s;
    final items = _items;
    final hint = '${_context['hint'] ?? ''}';
    final caution = _caution.isNotEmpty ? _caution : '${_context['caution'] ?? ''}';
    return ProPage(
      title: '${s.tProgram} · ${widget.name}',
      onRefresh: _load,
      children: [
        if (_error != null) Text(_error!, style: const TextStyle(color: BtwColors.clay)),
        if (items == null && _error == null)
          const Padding(padding: EdgeInsets.all(32), child: Center(child: CircularProgressIndicator(color: BtwColors.moss))),
        if (hint.isNotEmpty) ProCard(child: Text(hint, style: const TextStyle(height: 1.45))),
        if (caution.isNotEmpty)
          ProCard(title: s.tCaution, child: Text(caution, style: const TextStyle(height: 1.45, color: BtwColors.amberInk))),
        if (items != null)
          ProCard(
            title: s.tProgram,
            trailing: IconButton(tooltip: s.tAddItem, icon: const Icon(Icons.add_rounded), onPressed: () => _add()),
            child: items.isEmpty
                ? Text(s.tProgramEmpty, style: const TextStyle(color: BtwColors.inkSoft))
                : Column(children: [
                    for (final e in items)
                      _itemTile(e,
                          extra: _recent.isEmpty
                              ? null
                              : s.tAdherence(_adherence('${e['id']}').n, _adherence('${e['id']}').of),
                          trailing: IconButton(
                            tooltip: s.tDelete,
                            icon: const Icon(Icons.delete_outline_rounded, color: BtwColors.inkSoft),
                            onPressed: () => _remove('${e['id']}'),
                          )),
                  ]),
          ),
        if (s.tProgramIsExercise && items != null)
          ProCard(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(s.tExtApp),
                subtitle: Text(s.tExtAppMeta, style: const TextStyle(fontSize: 12.5)),
                value: _external,
                onChanged: (v) => _setExternal(v, _extApp.text.trim()),
              ),
              if (_external) ...[
                TextField(
                  controller: _extApp,
                  maxLength: 40,
                  decoration: InputDecoration(labelText: s.tExtAppName),
                  onSubmitted: (v) => _setExternal(true, v.trim()),
                ),
                if (_recent.any((c) => c['exercise_status'] != null)) ...[
                  ProLabel(s.tExtAppStats),
                  Text(['yes', 'some', 'no']
                      .map((k) => '${_recent.where((c) => c['exercise_status'] == k).length} ${s.exerciseStatusLabel(k)}')
                      .join(' · ')),
                ],
              ],
            ]),
          ),
        Wrap(spacing: 8, children: [
          OutlinedButton.icon(
            onPressed: _busy ? null : _suggest,
            icon: const Icon(Icons.auto_awesome_rounded, size: 18),
            label: Text(s.tSuggest),
          ),
          if ((items ?? const []).isNotEmpty)
            OutlinedButton.icon(
              onPressed: _busy ? null : _reviewProgram,
              icon: const Icon(Icons.tune_rounded, size: 18),
              label: Text(s.tReview),
            ),
        ]),
        if (_busy) const Padding(padding: EdgeInsets.all(16), child: LinearProgressIndicator(color: BtwColors.moss)),
        if (_suggestions.isNotEmpty)
          ProCard(
            title: s.tSuggest,
            child: Column(children: [
              for (final e in _suggestions)
                _itemTile(e,
                    trailing: IconButton(
                      tooltip: s.tAdd,
                      icon: const Icon(Icons.add_circle_outline_rounded, color: BtwColors.moss),
                      onPressed: () => _add(e),
                    )),
            ]),
          ),
        if (_review.isNotEmpty)
          ProCard(
            title: s.tReview,
            child: Column(children: [
              for (final r in _review)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text('${s.tReviewAction('${r['action']}')}: ${r['name'] ?? ''}',
                            style: const TextStyle(fontWeight: FontWeight.w600)),
                        if ('${r['dosage'] ?? ''}'.isNotEmpty) Text('${r['dosage']}'),
                        if ('${r['reason'] ?? ''}'.isNotEmpty)
                          Text('${r['reason']}', style: const TextStyle(color: BtwColors.inkSoft, fontSize: 13)),
                      ]),
                    ),
                    TextButton(onPressed: () => _applyReview(r), child: Text(s.tApply)),
                  ]),
                ),
            ]),
          ),
      ],
    );
  }
}

class ProPlanQuestionsScreen extends StatefulWidget {
  const ProPlanQuestionsScreen({super.key, required this.client});
  final ProClient client;

  @override
  State<ProPlanQuestionsScreen> createState() => _ProPlanQuestionsScreenState();
}

class _ProPlanQuestionsScreenState extends State<ProPlanQuestionsScreen> {
  final _plan = TextEditingController();
  final List<TextEditingController> _qs = [];
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    final cur = widget.client.raw['plan_questions'];
    if (cur is List) {
      for (final q in cur) {
        final t = q is Map ? '${q['q'] ?? ''}' : '$q';
        if (t.trim().isNotEmpty) _qs.add(TextEditingController(text: t));
      }
    }
  }

  @override
  void dispose() {
    _plan.dispose();
    for (final c in _qs) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _suggest() async {
    setState(() => _busy = true);
    final d = await proRun(context, () async => _map(await proApi(context).post(
        '/api/patients/${widget.client.id}/plan-questions/suggest',
        {'plan': _plan.text, 'lang': _lang(context)})));
    if (!mounted) return;
    setState(() {
      _busy = false;
      if (d != null) {
        for (final c in _qs) {
          c.dispose();
        }
        _qs
          ..clear()
          ..addAll(_strList(d['questions']).take(3).map((q) => TextEditingController(text: q)));
      }
    });
  }

  Future<void> _save() async {
    final s = context.read<AppState>().s;
    final qs = _qs.map((c) => c.text.trim()).where((t) => t.isNotEmpty).toList();
    final d = await proRun(context, () async => _map(await proApi(context)
        .put('/api/patients/${widget.client.id}/plan-questions', {'questions': qs})), done: s.tSaved);
    if (d != null) widget.client.raw['plan_questions'] = d['plan_questions'];
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>().s;
    return ProPage(title: '${s.tPlanQuestions} · ${widget.client.name}', children: [
      Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Text(s.tPlanQuestionsLead, style: const TextStyle(color: BtwColors.inkSoft, height: 1.45)),
      ),
      ProCard(
        title: s.tPlan,
        child: Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
          TextField(controller: _plan, minLines: 3, maxLines: 8, maxLength: 2500),
          OutlinedButton.icon(
            onPressed: _busy ? null : _suggest,
            icon: const Icon(Icons.auto_awesome_rounded, size: 18),
            label: Text(_busy ? s.tWorking : s.tSuggestFromPlan),
          ),
        ]),
      ),
      ProCard(
        title: s.tPlanQuestions,
        trailing: _qs.length < 3
            ? IconButton(
                tooltip: s.tAdd,
                icon: const Icon(Icons.add_rounded),
                onPressed: () => setState(() => _qs.add(TextEditingController())),
              )
            : null,
        child: Column(children: [
          for (var i = 0; i < _qs.length; i++)
            Row(children: [
              Expanded(
                child: TextField(
                  controller: _qs[i],
                  maxLength: 140,
                  decoration: InputDecoration(labelText: '${s.tQuestion} ${i + 1}'),
                ),
              ),
              IconButton(
                tooltip: s.tDelete,
                icon: const Icon(Icons.close_rounded, color: BtwColors.inkSoft),
                onPressed: () => setState(() => _qs.removeAt(i).dispose()),
              ),
            ]),
          Align(
            alignment: Alignment.centerRight,
            child: FilledButton(onPressed: _save, child: Text(s.tSaveQuestions)),
          ),
        ]),
      ),
    ]);
  }
}

class ProTopicsScreen extends StatelessWidget {
  const ProTopicsScreen({super.key, required this.clientId, required this.name});
  final String clientId, name;

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>().s;
    return ProLoader<List<Map<String, dynamic>>>(
      pageTitle: '${s.tTopics} · $name',
      load: () async {
        final d = _map(await proApi(context).get('/api/patients/$clientId/topics'));
        final t = d['topics'];
        return t is List ? t.map(_map).toList() : <Map<String, dynamic>>[];
      },
      builder: (ctx, topics, reload) => ProPage(
        title: '${s.tTopics} · $name',
        onRefresh: reload,
        children: [
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Text(s.tTopicsLead, style: const TextStyle(color: BtwColors.inkSoft)),
          ),
          if (topics.isEmpty) Text(s.tNothingYet, style: const TextStyle(color: BtwColors.inkSoft)),
          for (final t in topics)
            ProCard(
              child: CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                value: t['discussed_at'] != null,
                title: Text('${t['body'] ?? ''}'),
                subtitle: t['discussed_at'] != null ? Text(s.tDiscussed) : null,
                onChanged: (v) async {
                  await proRun(ctx, () => proApi(ctx).post(
                      '/api/patients/$clientId/topics/${t['id']}/discussed', {'discussed': v == true}));
                  await reload();
                },
              ),
            ),
        ],
      ),
    );
  }
}

class ProDocumentsScreen extends StatefulWidget {
  const ProDocumentsScreen({super.key, required this.clientId, required this.name});
  final String clientId, name;

  @override
  State<ProDocumentsScreen> createState() => _ProDocumentsScreenState();
}

class _ProDocumentsScreenState extends State<ProDocumentsScreen> {
  String get clientId => widget.clientId;
  String get name => widget.name;
  bool _uploading = false;

  /// The website's "Upload a document": a photo of a form, referral or note,
  /// stored on the client and reviewed by Between (with their AI consent).
  Future<void> _upload(BuildContext ctx, Future<void> Function() reload) async {
    final s = context.read<AppState>().s;
    final src = await showModalBottomSheet<ImageSource>(
      context: ctx,
      builder: (sheet) => SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          ListTile(
            leading: const Icon(Icons.camera_alt_outlined),
            title: Text(s.tTakePhoto),
            onTap: () => Navigator.of(sheet).pop(ImageSource.camera),
          ),
          ListTile(
            leading: const Icon(Icons.photo_library_outlined),
            title: Text(s.tChoosePhoto),
            onTap: () => Navigator.of(sheet).pop(ImageSource.gallery),
          ),
        ]),
      ),
    );
    if (src == null || !mounted) return;
    final file = await ImagePicker().pickImage(source: src, maxWidth: 2400, imageQuality: 85);
    if (file == null || !mounted) return;
    final bytes = await file.readAsBytes();
    if (!mounted) return;
    final now = DateTime.now();
    final fname = 'Document ${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}.jpg';
    setState(() => _uploading = true);
    await proRun(context, () async {
      final api = proApi(context);
      final prep = _map(await api.post('/api/patients/$clientId/documents/upload-url'));
      return api.postBytes('${prep['uploadUrl']}', bytes, 'image/jpeg',
          method: 'PUT', headers: {'X-Filename': Uri.encodeComponent(fname)});
    });
    if (!mounted) return;
    setState(() => _uploading = false);
    await reload();
  }

  Future<void> _open(BuildContext context, Map<String, dynamic> d) async {
    final bytes = await proRun<Uint8List>(
        context, () => proApi(context).getBytes('/api/patients/$clientId/documents/${d['id']}/file'));
    if (bytes == null || !context.mounted) return;
    final title = '${d['filename'] ?? ''}';
    await Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => Scaffold(
        appBar: AppBar(title: Text(title)),
        body: d['kind'] == 'pdf'
            ? PdfPreview(
                build: (_) async => bytes,
                canChangeOrientation: false,
                canChangePageFormat: false,
                canDebug: false,
                pdfFileName: title.isEmpty ? 'document.pdf' : title,
              )
            : InteractiveViewer(child: Center(child: Image.memory(bytes))),
      ),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>().s;
    return ProLoader<List<Map<String, dynamic>>>(
      pageTitle: '${s.tDocuments} · $name',
      load: () async {
        final d = _map(await proApi(context).get('/api/patients/$clientId/documents'));
        final list = d['documents'];
        return list is List ? list.map(_map).toList() : <Map<String, dynamic>>[];
      },
      builder: (ctx, docs, reload) => ProPage(
        title: '${s.tDocuments} · $name',
        onRefresh: reload,
        children: [
          Text(s.tDocHelp, style: const TextStyle(fontSize: 13, height: 1.45, color: BtwColors.inkSoft)),
          const SizedBox(height: 10),
          FilledButton.tonalIcon(
            onPressed: _uploading ? null : () => _upload(ctx, reload),
            icon: const Icon(Icons.add_a_photo_outlined),
            label: Text(_uploading ? s.tDocReviewing : s.tAddDocPhoto),
          ),
          const SizedBox(height: 12),
          if (docs.isEmpty) Text(s.tNothingYet, style: const TextStyle(color: BtwColors.inkSoft)),
          for (final d in docs)
            ProCard(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(d['kind'] == 'pdf' ? Icons.picture_as_pdf_outlined : Icons.image_outlined, color: BtwColors.moss),
                  title: Text('${d['filename'] ?? s.tDocuments}'),
                  subtitle: Text(d['uploaded_by'] == 'patient' ? s.tFromClient : s.tFromYou),
                  onTap: () => _open(ctx, d),
                  trailing: IconButton(
                    tooltip: s.tDelete,
                    icon: const Icon(Icons.delete_outline_rounded, color: BtwColors.inkSoft),
                    onPressed: () async {
                      if (!await proConfirm(ctx, title: s.tDelete, body: s.tAreYouSure, action: s.tDelete)) return;
                      if (!ctx.mounted) return;
                      await proRun(ctx, () => proApi(ctx).delete('/api/patients/$clientId/documents/${d['id']}'));
                      await reload();
                    },
                  ),
                ),
                if ('${d['ai_summary'] ?? ''}'.isNotEmpty)
                  Text('${d['ai_summary']}', style: const TextStyle(height: 1.45, fontSize: 13.5)),
              ]),
            ),
        ],
      ),
    );
  }
}

class ProHealthScreen extends StatelessWidget {
  const ProHealthScreen({super.key, required this.clientId, required this.name});
  final String clientId, name;

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>().s;
    String sleep(Object? m) {
      final n = (m as num?)?.toInt();
      if (n == null) return '—';
      return '${n ~/ 60} h ${(n % 60).toString().padLeft(2, '0')}';
    }

    String n(Object? v) => v == null ? '—' : '${(v as num).round()}';
    return ProLoader<List<Map<String, dynamic>>>(
      pageTitle: '${s.tHealth} · $name',
      load: () async {
        final d = await proApi(context).get('/api/patients/$clientId/health');
        return d is List ? d.map(_map).toList() : <Map<String, dynamic>>[];
      },
      builder: (ctx, rows, reload) => ProPage(
        title: '${s.tHealth} · $name',
        onRefresh: reload,
        children: [
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Text(s.tHealthLead, style: const TextStyle(color: BtwColors.inkSoft)),
          ),
          if (rows.isEmpty) Text(s.tNothingYet, style: const TextStyle(color: BtwColors.inkSoft)),
          if (rows.isNotEmpty)
            ProCard(
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: DataTable(
                  columnSpacing: 18,
                  columns: [
                    const DataColumn(label: Text('')),
                    DataColumn(label: Text(s.tSleep)),
                    DataColumn(label: Text(s.tSteps), numeric: true),
                    DataColumn(label: Text(s.tRestingHr), numeric: true),
                    DataColumn(label: Text(s.tMindful), numeric: true),
                  ],
                  rows: [
                    for (final r in rows)
                      DataRow(cells: [
                        DataCell(Text('${r['day'] ?? ''}'.split('T').first)),
                        DataCell(Text(sleep(r['sleep_minutes']))),
                        DataCell(Text(n(r['steps']))),
                        DataCell(Text(n(r['resting_hr']))),
                        DataCell(Text(n(r['mindful_minutes']))),
                      ]),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class ProEncouragementScreen extends StatefulWidget {
  const ProEncouragementScreen({super.key, required this.clientId, required this.name});
  final String clientId, name;

  @override
  State<ProEncouragementScreen> createState() => _ProEncouragementScreenState();
}

class _ProEncouragementScreenState extends State<ProEncouragementScreen> {
  final _msg = TextEditingController();
  bool _busy = true, _needsData = false;

  @override
  void initState() {
    super.initState();
    _draft();
  }

  @override
  void dispose() {
    _msg.dispose();
    super.dispose();
  }

  Future<void> _draft() async {
    setState(() => _busy = true);
    final d = await proRun(context, () async => _map(await proApi(context)
        .get('/api/patients/${widget.clientId}/encouragement?lang=${_lang(context)}')));
    if (!mounted) return;
    setState(() {
      _busy = false;
      if (d != null) {
        _needsData = d['needsData'] == true;
        _msg.text = '${d['message'] ?? ''}';
      }
    });
  }

  Future<void> _send() async {
    final s = context.read<AppState>().s;
    final text = _msg.text.trim();
    if (text.isEmpty) return;
    final ok = await proRun(context, () => context.read<ProState>().sendMessage(widget.clientId, text).then((_) => true),
        done: s.tSent);
    if (ok == true && mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>().s;
    return ProPage(
      title: '${s.tEncouragement} · ${widget.name}',
      actions: [
        IconButton(tooltip: s.tRefresh, icon: const Icon(Icons.refresh_rounded), onPressed: _busy ? null : _draft),
      ],
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Text(s.tEncouragementLead, style: const TextStyle(color: BtwColors.inkSoft, height: 1.45)),
        ),
        if (_busy) const LinearProgressIndicator(color: BtwColors.moss),
        if (_needsData) ProCard(child: Text(s.tNeedsData)),
        ProCard(
          child: TextField(
            controller: _msg,
            minLines: 4,
            maxLines: null,
            maxLength: 1200,
            decoration: const InputDecoration(border: InputBorder.none),
          ),
        ),
        Align(
          alignment: Alignment.centerRight,
          child: FilledButton.icon(
            onPressed: _busy ? null : _send,
            icon: const Icon(Icons.send_rounded, size: 18),
            label: Text(s.tSend),
          ),
        ),
      ],
    );
  }
}

/// The website's trend cards on a client's page: the score's direction and
/// range, the check-in rhythm and the recurring themes (computeInsights).
class ProTrendsCard extends StatelessWidget {
  const ProTrendsCard({super.key, required this.checkIns, required this.pain, required this.tagField});
  final List<ProCheckIn> checkIns;
  final bool pain;
  final String? tagField;

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>().s;
    if (checkIns.isEmpty) return const SizedBox.shrink();
    String nf(num v) {
      final t = v.toStringAsFixed(1);
      return s.isFr ? t.replaceAll('.', ',') : t;
    }

    final rated = checkIns.where((c) => c.mood != null).toList()
      ..sort((a, b) => a.at.compareTo(b.at));
    double? avg, delta;
    int? low, high, latest;
    if (rated.isNotEmpty) {
      final scores = rated.map((c) => c.mood!).toList();
      avg = scores.reduce((a, b) => a + b) / scores.length;
      low = scores.reduce((a, b) => a < b ? a : b);
      high = scores.reduce((a, b) => a > b ? a : b);
      latest = scores.last;
      if (scores.length >= 4) {
        final half = scores.length ~/ 2;
        final ea = scores.sublist(0, half);
        final ra = scores.sublist(scores.length - half);
        delta = ra.reduce((a, b) => a + b) / ra.length - ea.reduce((a, b) => a + b) / ea.length;
      } else if (scores.length >= 3) {
        delta = (scores.last - scores.first).toDouble();
      }
    }
    final timed = checkIns.map((c) => c.at).toList()..sort();
    double? spanDays, perWeek, gap;
    if (timed.length >= 2) {
      spanDays = timed.last.difference(timed.first).inMinutes / 1440;
      if (spanDays > 0) {
        perWeek = (timed.length - 1) / (spanDays / 7);
        gap = spanDays / (timed.length - 1);
      }
    }
    final counts = <String, int>{};
    for (final c in checkIns) {
      for (final t in CheckIn(c.raw, tagField: tagField).tags) {
        counts[t] = (counts[t] ?? 0) + 1;
      }
    }
    final top = counts.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
    final top3 = top.take(3).toList();

    Widget card(String label, String value, String sub, {Color? color}) => Container(
          width: 150,
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: BtwColors.cream,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: BtwColors.line),
          ),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(label, style: const TextStyle(fontSize: 11.5, color: BtwColors.inkSoft)),
            const SizedBox(height: 4),
            Text(value, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: color ?? BtwColors.ink)),
            if (sub.isNotEmpty) ...[
              const SizedBox(height: 2),
              Text(sub, style: const TextStyle(fontSize: 11.5, color: BtwColors.inkSoft)),
            ],
          ]),
        );

    final cards = <Widget>[];
    if (avg != null) {
      if (delta == null) {
        cards.add(card(s.tAverage(pain), '${s.scoreWord(avg, pain)} (${nf(avg)}/10)', s.tAvgSoFar));
      } else {
        final better = pain ? delta < -0.5 : delta > 0.5;
        final worse = pain ? delta > 0.5 : delta < -0.5;
        final signed = '${delta > 0 ? '+' : ''}${nf(delta)} ${s.tVsEarlier}';
        if (better) {
          cards.add(card(s.tDirection(pain), pain ? '↓ ${s.tEasing}' : '↑ ${s.tImprovingW}', signed, color: BtwColors.moss));
        } else if (worse) {
          cards.add(card(s.tDirection(pain), pain ? '↑ ${s.tWorsening}' : '↓ ${s.tDecliningW}', signed, color: BtwColors.clay));
        } else {
          cards.add(card(s.tDirection(pain), s.tSteadyW, '${s.tAvgLabel(pain)} ${s.scoreWord(avg, pain)} (${nf(avg)}/10)'));
        }
      }
    }
    if (low != null && high != null && latest != null) {
      final wl = s.scoreWord(low, pain), wh = s.scoreWord(high, pain);
      cards.add(card(s.tRange(pain), '${wl == wh ? wl : '$wl ${s.isFr ? 'à' : 'to'} $wh'} ($low–$high/10)',
          '${s.tMostRecent}${s.isFr ? ' : ' : ': '}${s.scoreWord(latest, pain)} ($latest/10)'));
    }
    if (spanDays != null && spanDays >= 3 && gap != null && perWeek != null) {
      final rhythm = gap < 1
          ? s.tSeveralADay
          : gap <= 7
              ? '${nf(perWeek).replaceAll(RegExp(r'[.,]0$'), '')}×/${s.tWeek}'
              : '~${gap.round()} ${s.tDaysApart}';
      cards.add(card(s.tRhythm, rhythm, '${s.tLastW} ${s.tAgo(timed.last)}'));
    } else if (timed.isNotEmpty) {
      cards.add(card(s.tLastCheckIn, s.tAgo(timed.last), '${timed.length} ${s.tOnFile}'));
    }
    if (top3.isNotEmpty) {
      final rest = top3.skip(1).map((e) => s.tagLabel(e.key)).join(' · ');
      cards.add(card(s.tRecurring, '${s.tagLabel(top3.first.key)} (${top3.first.value}×)',
          rest.isEmpty ? '' : '${s.tAlso}${s.isFr ? ' : ' : ': '}$rest'));
    }
    if (cards.isEmpty) return const SizedBox.shrink();
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      ProLabel(s.tTrends),
      Wrap(spacing: 8, runSpacing: 8, children: cards),
      TextButton.icon(
        onPressed: () => Navigator.of(context).push(MaterialPageRoute(
            builder: (_) => AdvancedStatsScreen(
                  checkIns: [for (final c in checkIns) CheckIn(c.raw, tagField: tagField)],
                  pain: pain,
                  showSafety: true,
                ))),
        icon: const Icon(Icons.bar_chart_rounded, size: 18),
        label: Text(s.statsOpen),
      ),
      const SizedBox(height: 4),
    ]);
  }
}
