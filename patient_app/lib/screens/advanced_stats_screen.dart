import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../app_state.dart';
import '../theme.dart';

/// "The full picture": the website's advanced stats (computeAdvancedStats),
/// for a client's page and for a person's own progress. Monthly averages,
/// the score's distribution, day of week, themes in depth, streaks and gaps.
/// Safety flags only show on the professional side, as on the website.
class AdvancedStatsScreen extends StatelessWidget {
  const AdvancedStatsScreen(
      {super.key, required this.checkIns, required this.pain, this.showSafety = false});
  final List<CheckIn> checkIns;
  final bool pain;
  final bool showSafety;

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>().s;
    final fr = s.isFr;
    String nf(num v) => fr ? v.toStringAsFixed(1).replaceAll('.', ',') : v.toStringAsFixed(1);
    const monthsEn = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    const monthsFr = ['janv.', 'févr.', 'mars', 'avr.', 'mai', 'juin', 'juil.', 'août', 'sept.', 'oct.', 'nov.', 'déc.'];
    const wdEn = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    const wdFr = ['lun.', 'mar.', 'mer.', 'jeu.', 'ven.', 'sam.', 'dim.'];
    String fmtDate(DateTime d) =>
        fr ? '${d.day} ${monthsFr[d.month - 1]} ${d.year}' : '${monthsEn[d.month - 1]} ${d.day}, ${d.year}';

    final list = checkIns;
    if (list.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: Text(s.statsTitle)),
        body: Center(child: Text(s.statsEmpty, style: const TextStyle(color: BtwColors.inkSoft))),
      );
    }
    final rated = list.where((c) => c.mood != null).toList();
    final timed = list.toList()..sort((a, b) => a.submittedAt.compareTo(b.submittedAt));
    final avg = rated.isEmpty ? null : rated.map((c) => c.mood!).reduce((a, b) => a + b) / rated.length;
    final first = timed.first.submittedAt, last = timed.last.submittedAt;
    final spanDays = last.difference(first).inMinutes / 1440;

    // Monthly averages, the last 12 months with data.
    final mMap = <String, List<int>>{};
    for (final c in rated) {
      final k = '${c.submittedAt.year}-${c.submittedAt.month.toString().padLeft(2, '0')}';
      (mMap[k] ??= []).add(c.mood!);
    }
    final months = (mMap.keys.toList()..sort()).reversed.take(12).toList().reversed.toList();

    // Distribution across the five word buckets.
    const buckets = [[1, 2], [3, 4], [5, 6], [7, 8], [9, 10]];
    final dist = [for (final b in buckets) rated.where((c) => c.mood! >= b[0] && c.mood! <= b[1]).length];

    // Day of week (0 = Monday).
    final wd = List.generate(7, (_) => <int>[]);
    for (final c in rated) {
      wd[c.submittedAt.weekday - 1].add(c.mood!);
    }
    double? wAvg(int i) => wd[i].isEmpty ? null : wd[i].reduce((a, b) => a + b) / wd[i].length;
    int? best, worst;
    for (var i = 0; i < 7; i++) {
      final a = wAvg(i);
      if (a == null) continue;
      if (best == null || a > wAvg(best)!) best = i;
      if (worst == null || a < wAvg(worst)!) worst = i;
    }

    // Themes in depth.
    final tc = <String, int>{}, tm = <String, List<int>>{};
    for (final c in list) {
      for (final t in c.tags) {
        tc[t] = (tc[t] ?? 0) + 1;
        if (c.mood != null) (tm[t] ??= []).add(c.mood!);
      }
    }
    final themes = tc.keys.toList()..sort((a, b) => tc[b]!.compareTo(tc[a]!));

    // Weekly streaks (week index since the epoch, as on the website).
    final weeks = timed.map((c) => c.submittedAt.millisecondsSinceEpoch ~/ 604800000).toSet().toList()..sort();
    final spanWeeks = last.millisecondsSinceEpoch ~/ 604800000 - first.millisecondsSinceEpoch ~/ 604800000 + 1;
    var longest = weeks.isEmpty ? 0 : 1, cur = 1;
    for (var i = 1; i < weeks.length; i++) {
      if (weeks[i] == weeks[i - 1] + 1) {
        cur++;
        longest = math.max(longest, cur);
      } else {
        cur = 1;
      }
    }
    var current = 0;
    if (weeks.isNotEmpty) {
      final set = weeks.toSet();
      var w = weeks.last;
      while (set.contains(w)) {
        current++;
        w--;
      }
    }
    double? avgGap, longestGap;
    if (timed.length >= 2) {
      var sum = 0.0, mx = 0.0;
      for (var i = 1; i < timed.length; i++) {
        final g = timed[i].submittedAt.difference(timed[i - 1].submittedAt).inMinutes / 1440;
        sum += g;
        mx = math.max(mx, g);
      }
      avgGap = sum / (timed.length - 1);
      longestGap = mx;
    }
    final risk = list.where((c) => c.riskFlag).length;

    Widget heading(String t) => Padding(
          padding: const EdgeInsets.only(top: 18, bottom: 8),
          child: Text(t, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
        );
    Widget tile(String l, String v, [String? sub, Color? color]) => Container(
          width: 156,
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: BtwColors.line),
          ),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(l, style: const TextStyle(fontSize: 11.5, color: BtwColors.inkSoft)),
            const SizedBox(height: 4),
            Text(v, style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: color ?? BtwColors.ink)),
            if (sub != null) Text(sub, style: const TextStyle(fontSize: 11.5, color: BtwColors.inkSoft)),
          ]),
        );
    Widget bar(String k, double frac, String val, {FontWeight weight = FontWeight.w400}) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 3),
          child: Row(children: [
            SizedBox(width: 70, child: Text(k, style: TextStyle(fontSize: 12.5, fontWeight: weight))),
            Expanded(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  value: frac.clamp(0, 1).toDouble(),
                  minHeight: 8,
                  color: BtwColors.moss,
                  backgroundColor: BtwColors.mossLight,
                ),
              ),
            ),
            const SizedBox(width: 8),
            SizedBox(width: 110, child: Text(val, textAlign: TextAlign.end, style: const TextStyle(fontSize: 12.5))),
          ]),
        );

    final spanMonths = math.max(1, (spanDays / 30).round());
    final maxDist = math.max(1, dist.reduce(math.max));
    return Scaffold(
      appBar: AppBar(title: Text(s.statsTitle)),
      body: SafeArea(
        child: ListView(padding: const EdgeInsets.fromLTRB(18, 4, 18, 28), children: [
          heading(s.statsOverview),
          Wrap(spacing: 8, runSpacing: 8, children: [
            tile(s.statsTotal, '${list.length}',
                rated.length < list.length ? '${rated.length} ${s.statsWithScore(pain)}' : null),
            tile(s.statsSince, fmtDate(first), '$spanMonths ${s.statsMonths(spanMonths)}'),
            tile(s.statsActiveWeeks, '${weeks.length} ${s.statsOf} $spanWeeks'),
            tile(s.statsLongestStreak, '$longest ${s.statsWeeks(longest)}',
                current > 0 ? '${s.statsCurrent}: $current ${s.statsWeeks(current)}' : null),
          ]),
          if (months.isNotEmpty) ...[
            heading(s.statsByMonth(pain)),
            for (final k in months)
              () {
                final v = mMap[k]!;
                final a = v.reduce((x, y) => x + y) / v.length;
                final m = int.parse(k.substring(5));
                final label = '${fr ? monthsFr[m - 1] : monthsEn[m - 1]}${k.substring(2, 4)}';
                return bar(label, a / 10, '${s.statsScoreWord(a, pain)} (${nf(a)})');
              }(),
          ],
          if (rated.isNotEmpty) ...[
            heading(s.statsDist(pain)),
            for (var i = 0; i < 5; i++)
              bar(s.statsScoreWord((buckets[i][0] + buckets[i][1]) / 2, pain), dist[i] / maxDist, '${dist[i]}'),
          ],
          if (best != null) ...[
            heading(s.statsByWeekday(pain)),
            for (var i = 0; i < 7; i++)
              if (wAvg(i) != null)
                bar(fr ? wdFr[i] : wdEn[i], wAvg(i)! / 10, '${s.statsScoreWord(wAvg(i)!, pain)} (${nf(wAvg(i)!)})',
                    weight: (i == best || (i == worst && best != worst)) ? FontWeight.w700 : FontWeight.w400),
          ],
          if (themes.isNotEmpty) ...[
            heading(s.statsThemes),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: DataTable(
                columnSpacing: 16,
                columns: [
                  DataColumn(label: Text(s.statsTheme)),
                  DataColumn(label: Text(s.statsCount), numeric: true),
                  DataColumn(label: Text(s.statsShare), numeric: true),
                  DataColumn(label: Text(s.statsAvg(pain))),
                  DataColumn(label: Text(s.statsVsOverall)),
                ],
                rows: [
                  for (final t in themes)
                    () {
                      final ms = tm[t];
                      final ta = (ms == null || ms.isEmpty) ? null : ms.reduce((a, b) => a + b) / ms.length;
                      String delta = '';
                      Color dc = BtwColors.inkSoft;
                      if (ta != null && avg != null) {
                        final d = ta - avg;
                        if (d >= 0.5) {
                          delta = pain ? '↑ ${s.statsMorePain}' : '↑ ${s.statsBetter}';
                          dc = pain ? BtwColors.clay : BtwColors.moss;
                        } else if (d <= -0.5) {
                          delta = pain ? '↓ ${s.statsLessPain}' : '↓ ${s.statsLower}';
                          dc = pain ? BtwColors.moss : BtwColors.clay;
                        } else {
                          delta = s.statsTypical;
                        }
                      }
                      return DataRow(cells: [
                        DataCell(Text(s.tagLabel(t))),
                        DataCell(Text('${tc[t]}')),
                        DataCell(Text('${(tc[t]! * 100 / list.length).round()}%')),
                        DataCell(Text(ta == null ? '—' : '${s.statsScoreWord(ta, pain)} (${nf(ta)})')),
                        DataCell(Text(delta, style: TextStyle(color: dc))),
                      ]);
                    }(),
                ],
              ),
            ),
          ],
          if (avgGap != null || longestGap != null || showSafety) ...[
            heading(s.statsRhythm),
            Wrap(spacing: 8, runSpacing: 8, children: [
              if (avgGap != null) tile(s.statsTypicalGap, '${(avgGap * 10).round() / 10} ${s.statsDays}'),
              if (longestGap != null) tile(s.statsLongestGap, '${longestGap.round()} ${s.statsDays}'),
              if (showSafety)
                tile(s.statsSafety, '$risk', s.statsAllTime, risk > 0 ? BtwColors.clay : null),
            ]),
          ],
        ]),
      ),
    );
  }
}
