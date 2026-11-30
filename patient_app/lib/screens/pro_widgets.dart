import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:provider/provider.dart';

import '../api.dart';
import '../app_state.dart';
import '../pro_state.dart';
import '../pro_strings.dart';
import '../theme.dart';

/// The professional's API client (session, language and owner field preview).
ApiClient proApi(BuildContext context) => context.read<ProState>().api;

/// Runs a call, shows the server's own message if it fails (in French when
/// the app is), and an optional confirmation when it works.
Future<T?> proRun<T>(BuildContext context, Future<T> Function() fn,
    {String? done}) async {
  final s = context.read<AppState>().s;
  final messenger = ScaffoldMessenger.of(context);
  try {
    final r = await fn();
    if (done != null) messenger.showSnackBar(SnackBar(content: Text(done)));
    return r;
  } on ApiException catch (e) {
    messenger.showSnackBar(SnackBar(content: Text(e.message)));
  } catch (_) {
    messenger.showSnackBar(SnackBar(content: Text(s.offlineError)));
  }
  return null;
}

/// Ask before something that can't be undone.
Future<bool> proConfirm(BuildContext context,
    {required String title, required String body, required String action}) async {
  final s = context.read<AppState>().s;
  final ok = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(title),
      content: Text(body, style: const TextStyle(height: 1.45)),
      actions: [
        TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(s.tCancel)),
        TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(action, style: const TextStyle(color: BtwColors.clay))),
      ],
    ),
  );
  return ok == true;
}

// The built-in PDF font covers Latin-1 only: swap curly quotes and dashes
// for plain ones (French accents are kept), as the patient's print does.
String _pdfSafe(String t) => t
    .replaceAll('’', "'")
    .replaceAll('‘', "'")
    .replaceAll('“', '"')
    .replaceAll('”', '"')
    .replaceAll('→', '->')
    .replaceAll('–', '-')
    .replaceAll('—', '-')
    .replaceAll('…', '...')
    .replaceAll('•', '-')
    .replaceAll(RegExp(r'[^\x00-\xFF\n]'), '');

/// A note or report as a PDF in the phone's print sheet, which can also save
/// it to Files or share it (the website's Save as PDF / Print / Word).
Future<void> proPrintText(BuildContext context, String title, String body) async {
  final s = context.read<AppState>().s;
  final messenger = ScaffoldMessenger.of(context);
  final doc = pw.Document();
  doc.addPage(pw.MultiPage(
    pageFormat: PdfPageFormat.letter,
    margin: const pw.EdgeInsets.all(48),
    build: (_) => [
      pw.Text(_pdfSafe(title),
          style: pw.TextStyle(fontSize: 16, fontWeight: pw.FontWeight.bold, color: const PdfColor(0.118, 0.298, 0.525))),
      pw.SizedBox(height: 12),
      for (final para in _pdfSafe(body).split('\n'))
        pw.Padding(
          padding: const pw.EdgeInsets.only(bottom: 4),
          child: pw.Text(para, style: const pw.TextStyle(fontSize: 11, lineSpacing: 2)),
        ),
    ],
  ));
  try {
    await Printing.layoutPdf(onLayout: (_) => doc.save(), name: title);
  } catch (_) {
    messenger.showSnackBar(SnackBar(content: Text(s.printFailed)));
  }
}

/// Copy text, never crashing if the system refuses the clipboard. Returns
/// whether it worked.
Future<bool> proCopy(String text) async {
  try {
    await Clipboard.setData(ClipboardData(text: text));
    return true;
  } catch (_) {
    return false;
  }
}

/// A white rounded card, as on the website's dashboard panels.
class ProCard extends StatelessWidget {
  const ProCard({super.key, this.title, required this.child, this.trailing});
  final String? title;
  final Widget child;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: BtwColors.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (title != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Row(children: [
                Expanded(
                  child: Text(title!,
                      style: const TextStyle(
                          fontSize: 16, fontWeight: FontWeight.w700)),
                ),
                if (trailing != null) trailing!,
              ]),
            ),
          child,
        ],
      ),
    );
  }
}

/// Small grey heading above a block.
class ProLabel extends StatelessWidget {
  const ProLabel(this.text, {super.key});
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 6, bottom: 6),
        child: Text(text.toUpperCase(),
            style: const TextStyle(
                fontSize: 11.5,
                letterSpacing: 0.6,
                fontWeight: FontWeight.w700,
                color: BtwColors.inkSoft)),
      );
}

/// A bulleted list of short lines.
class ProBullets extends StatelessWidget {
  const ProBullets(this.items, {super.key});
  final List<String> items;

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final t in items)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Padding(
                  padding: EdgeInsets.only(top: 7, right: 8),
                  child: Icon(Icons.circle, size: 6, color: BtwColors.moss),
                ),
                Expanded(child: Text(t, style: const TextStyle(height: 1.45))),
              ]),
            ),
        ],
      );
}

/// Copies a text and says so.
class ProCopyButton extends StatelessWidget {
  const ProCopyButton(this.text, {super.key});
  final String text;

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>().s;
    return TextButton.icon(
      onPressed: text.isEmpty
          ? null
          : () async {
              final messenger = ScaffoldMessenger.of(context);
              if (await proCopy(text)) {
                messenger.showSnackBar(SnackBar(content: Text(s.tCopied)));
              }
            },
      icon: const Icon(Icons.copy_rounded, size: 18),
      label: Text(s.tCopy),
    );
  }
}

/// Loads something once (and again on pull-to-refresh), showing a spinner,
/// the server's error with a retry, or the content.
class ProLoader<T> extends StatefulWidget {
  const ProLoader({super.key, required this.load, required this.builder, this.pageTitle});
  final Future<T> Function() load;

  /// When the loader is a whole screen, its title: the spinner and the error
  /// then show inside a page with a back button.
  final String? pageTitle;
  final Widget Function(BuildContext context, T data, Future<void> Function() reload)
      builder;

  @override
  State<ProLoader<T>> createState() => _ProLoaderState<T>();
}

class _ProLoaderState<T> extends State<ProLoader<T>> {
  T? _data;
  String? _error;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _reload();
  }

  Future<void> _reload() async {
    final s = context.read<AppState>().s;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final d = await widget.load();
      if (mounted) setState(() => _data = d);
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (_) {
      if (mounted) setState(() => _error = s.offlineError);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Widget _framed(Widget child) {
    final t = widget.pageTitle;
    if (t == null) return child;
    return Scaffold(appBar: AppBar(title: Text(t)), body: SafeArea(child: child));
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>().s;
    if (_loading && _data == null) {
      return _framed(const Padding(
        padding: EdgeInsets.all(32),
        child: Center(child: CircularProgressIndicator(color: BtwColors.moss)),
      ));
    }
    if (_error != null && _data == null) {
      return _framed(Padding(
        padding: const EdgeInsets.all(20),
        child: Column(children: [
          Text(_error!, style: const TextStyle(color: BtwColors.clay)),
          const SizedBox(height: 8),
          TextButton(onPressed: _reload, child: Text(s.tRetry)),
        ]),
      ));
    }
    return widget.builder(context, _data as T, _reload);
  }
}

/// A plain screen with a scrolling body, for the tool pages.
class ProPage extends StatelessWidget {
  const ProPage({super.key, required this.title, required this.children, this.onRefresh, this.actions});
  final String title;
  final List<Widget> children;
  final Future<void> Function()? onRefresh;
  final List<Widget>? actions;

  @override
  Widget build(BuildContext context) {
    final list = ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(18, 8, 18, 32),
      children: children,
    );
    return Scaffold(
      appBar: AppBar(title: Text(title), actions: actions),
      body: SafeArea(
        child: onRefresh == null
            ? list
            : RefreshIndicator(
                color: BtwColors.moss, onRefresh: onRefresh!, child: list),
      ),
    );
  }
}

/// Turns a server key like "clinicians_new_7d" into "Clinicians new 7d".
String proHumanKey(String k) {
  final t = k.replaceAll('_', ' ').replaceAllMapped(
      RegExp(r'([a-z])([A-Z])'), (m) => '${m[1]} ${m[2]!.toLowerCase()}');
  return t.isEmpty ? t : t[0].toUpperCase() + t.substring(1);
}

/// Shows any JSON the owner tools return: maps as label/value rows, lists as
/// cards. Used for the owner's read-only reports (engagement, traffic…).
class ProJsonView extends StatelessWidget {
  const ProJsonView(this.data, {super.key, this.depth = 0});
  final Object? data;
  final int depth;

  static String _scalar(Object? v) {
    if (v == null) return '—';
    if (v is bool) return v ? '✓' : '✗';
    final s = '$v';
    final d = RegExp(r'^\d{4}-\d{2}-\d{2}T').hasMatch(s) ? DateTime.tryParse(s) : null;
    if (d != null) {
      final l = d.toLocal();
      return '${l.year}-${l.month.toString().padLeft(2, '0')}-${l.day.toString().padLeft(2, '0')} ${l.hour.toString().padLeft(2, '0')}:${l.minute.toString().padLeft(2, '0')}';
    }
    return s;
  }

  @override
  Widget build(BuildContext context) {
    final v = data;
    if (v is Map) {
      final entries = v.entries.where((e) => e.key != 'id').toList();
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final e in entries)
            if (e.value is Map || e.value is List)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ProLabel(proHumanKey('${e.key}')),
                    ProJsonView(e.value, depth: depth + 1),
                  ],
                ),
              )
            else
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 3),
                child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Expanded(
                    flex: 5,
                    child: Text(proHumanKey('${e.key}'),
                        style: const TextStyle(color: BtwColors.inkSoft, fontSize: 13.5)),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    flex: 6,
                    child: SelectableText(_scalar(e.value),
                        style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13.5)),
                  ),
                ]),
              ),
        ],
      );
    }
    if (v is List) {
      if (v.isEmpty) {
        final s = context.watch<AppState>().s;
        return Text(s.tNothingYet, style: const TextStyle(color: BtwColors.inkSoft));
      }
      return Column(
        children: [
          for (final item in v.take(200))
            item is Map || item is List
                ? Container(
                    width: double.infinity,
                    margin: const EdgeInsets.only(bottom: 8),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: depth == 0 ? Colors.white : BtwColors.cream,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: BtwColors.line),
                    ),
                    child: ProJsonView(item, depth: depth + 1),
                  )
                : Align(
                    alignment: Alignment.centerLeft,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 2),
                      child: SelectableText(_scalar(item)),
                    ),
                  ),
        ],
      );
    }
    return SelectableText(_scalar(v));
  }
}
