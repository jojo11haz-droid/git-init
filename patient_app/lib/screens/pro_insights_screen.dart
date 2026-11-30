import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../app_state.dart';
import '../pro_state.dart';
import '../pro_strings.dart';
import '../theme.dart';
import 'pro_home_screen.dart' show ProClientScreen;
import 'pro_widgets.dart';

Map<String, dynamic> _map(Object? v) =>
    v is Map ? v.cast<String, dynamic>() : <String, dynamic>{};
List<Map<String, dynamic>> _list(Object? v) =>
    v is List ? v.map(_map).toList() : <Map<String, dynamic>>[];

/// Caseload-wide tools, as on the website's dashboard: who needs you today
/// (and the morning email), safety alerts, the AI caseload digest, outcomes
/// across the caseload and the time Between saved.
class ProInsightsScreen extends StatefulWidget {
  const ProInsightsScreen({super.key});

  @override
  State<ProInsightsScreen> createState() => _ProInsightsScreenState();
}

class _ProInsightsScreenState extends State<ProInsightsScreen> {
  int _gen = 0;
  Map<String, dynamic>? _digest;
  bool _digestBusy = false;

  Future<void> _reload() async => setState(() => _gen++);

  void _openClient(String id) {
    final pro = context.read<ProState>();
    if (!pro.clients.any((c) => c.id == id)) return;
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => ProClientScreen(clientId: id)));
  }

  Future<void> _loadDigest() async {
    final lang = context.read<AppState>().s.isFr ? 'fr' : 'en';
    setState(() => _digestBusy = true);
    final d = await proRun(context, () => proApi(context).get('/api/caseload/digest?lang=$lang'));
    if (!mounted) return;
    setState(() {
      _digestBusy = false;
      if (d != null) _digest = _map(d);
    });
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>().s;
    final fr = s.isFr;
    return ProPage(
      title: s.tInsights,
      onRefresh: _reload,
      children: [
        // Who needs you today
        ProLoader<Map<String, dynamic>>(
          key: ValueKey('needs$_gen'),
          load: () async => _map(await proApi(context).get('/api/caseload/needs')),
          builder: (ctx, d, reload) {
            final items = _list(d['items']);
            return ProCard(
              title: s.tNeedsToday,
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                if (items.isEmpty)
                  Text(s.tNeedsNone, style: const TextStyle(color: BtwColors.inkSoft)),
                for (final it in items)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text('${it['name'] ?? ''}', style: const TextStyle(fontWeight: FontWeight.w600)),
                    subtitle: Text(_list(it['reasons']).map((r) => '${r[fr ? 'fr' : 'en'] ?? ''}').join(' · ')),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () => _openClient('${it['id']}'),
                  ),
                if (d['emailReady'] == true)
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(s.tNeedsEmail),
                    value: d['digestEnabled'] == true,
                    onChanged: (v) async {
                      await proRun(ctx, () => proApi(ctx).post('/api/clinician/needs-digest', {'enabled': v}));
                      await reload();
                    },
                  ),
              ]),
            );
          },
        ),
        // Safety alerts
        ProLoader<List<Map<String, dynamic>>>(
          key: ValueKey('alerts$_gen'),
          load: () async => _list(await proApi(context).get('/api/alerts')),
          builder: (ctx, alerts, reload) => ProCard(
            title: s.tAlerts,
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              if (alerts.isEmpty) Text(s.tAlertsNone, style: const TextStyle(color: BtwColors.inkSoft)),
              for (final a in alerts.take(30))
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(Icons.warning_amber_rounded,
                      color: a['viewed_at'] == null ? BtwColors.clay : BtwColors.inkSoft),
                  title: Text('${a['patient_name'] ?? ''}', style: const TextStyle(fontWeight: FontWeight.w600)),
                  subtitle: Text(
                      [_when(a['submitted_at'] ?? a['created_at']), '${a['summary_text'] ?? ''}']
                          .where((t) => t.isNotEmpty)
                          .join(' · '),
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis),
                  onTap: () => _openClient('${a['patient_id']}'),
                  trailing: a['viewed_at'] == null
                      ? TextButton(
                          onPressed: () async {
                            await proRun(ctx, () => proApi(ctx).post('/api/alerts/${a['id']}/mark-viewed'));
                            await reload();
                          },
                          child: Text(s.tMarkViewed),
                        )
                      : Text(s.tViewed, style: const TextStyle(color: BtwColors.inkSoft, fontSize: 12)),
                ),
            ]),
          ),
        ),
        // AI caseload digest (on demand, like the website)
        ProCard(
          title: s.tDigest,
          trailing: TextButton(
            onPressed: _digestBusy ? null : _loadDigest,
            child: Text(_digestBusy ? s.tWorking : (_digest == null ? s.tGenerate : s.tRefresh)),
          ),
          child: _digest == null
              ? const SizedBox.shrink()
              : _digest!['needsData'] == true
                  ? Text(s.tNeedsData)
                  : Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text('${_digest!['digest'] ?? ''}', style: const TextStyle(height: 1.5)),
                      if (_list(_digest!['priorities']).isNotEmpty) ...[
                        ProLabel(s.tDigestPriorities),
                        for (final p in _list(_digest!['priorities']))
                          Padding(
                            padding: const EdgeInsets.only(bottom: 6),
                            child: Text.rich(TextSpan(children: [
                              TextSpan(text: '${p['name'] ?? ''}: ', style: const TextStyle(fontWeight: FontWeight.w700)),
                              TextSpan(text: '${p['reason'] ?? ''}'),
                            ])),
                          ),
                      ],
                    ]),
        ),
        // Outcomes
        ProLoader<Map<String, dynamic>>(
          key: ValueKey('outcomes$_gen'),
          load: () async => _map(await proApi(context).get('/api/caseload/outcomes')),
          builder: (ctx, d, _) {
            final sum = _map(d['summary']);
            final up = _list(d['up']);
            final down = _list(d['down']);
            Widget stat(String label, Object? n, Color c) => Expanded(
                  child: Column(children: [
                    Text('${n ?? 0}', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: c)),
                    Text(label, textAlign: TextAlign.center, style: const TextStyle(fontSize: 12, color: BtwColors.inkSoft)),
                  ]),
                );
            return ProCard(
              title: s.tOutcomes,
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  stat(s.tImproving, sum['improving'], BtwColors.moss),
                  stat(s.tSteady, sum['steady'], BtwColors.ink),
                  stat(s.tDeclining, sum['declining'], BtwColors.clay),
                  stat(s.tTracking, sum['tracking'], BtwColors.inkSoft),
                ]),
                if (up.isNotEmpty) ...[
                  ProLabel(s.tMostImproved),
                  for (final m in up)
                    ListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      title: Text('${m['name'] ?? ''}'),
                      trailing: Text('+${m['delta']}', style: const TextStyle(color: BtwColors.moss, fontWeight: FontWeight.w700)),
                      onTap: () => _openClient('${m['id']}'),
                    ),
                ],
                if (down.isNotEmpty) ...[
                  ProLabel(s.tNeedsSupport),
                  for (final m in down)
                    ListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      title: Text('${m['name'] ?? ''}'),
                      trailing: Text('${m['delta']}', style: const TextStyle(color: BtwColors.clay, fontWeight: FontWeight.w700)),
                      onTap: () => _openClient('${m['id']}'),
                    ),
                ],
              ]),
            );
          },
        ),
        // Time saved
        ProLoader<Map<String, dynamic>>(
          key: ValueKey('time$_gen'),
          load: () async => _map(await proApi(context).get('/api/clinician/time-saved?days=30')),
          builder: (ctx, d, _) {
            final items = _list(d['items']);
            return ProCard(
              title: s.tTimeSaved,
              child: items.isEmpty
                  ? Text(s.tTimeSavedEmpty, style: const TextStyle(color: BtwColors.inkSoft))
                  : Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(s.tLast30('${d['label'] ?? ''}'),
                          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: BtwColors.moss)),
                      const SizedBox(height: 6),
                      for (final it in items)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 2),
                          child: Row(children: [
                            Expanded(child: Text(s.tTimeKind('${it['kind']}', (it['count'] as num?)?.toInt() ?? 0))),
                            Text('${it['minutes']} min', style: const TextStyle(color: BtwColors.inkSoft)),
                          ]),
                        ),
                    ]),
            );
          },
        ),
      ],
    );
  }
}

String _when(Object? v) {
  final d = v is String ? DateTime.tryParse(v)?.toLocal() : null;
  if (d == null) return '';
  return '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
}
