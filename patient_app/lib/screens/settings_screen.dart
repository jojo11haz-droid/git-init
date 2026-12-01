import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../app_state.dart';
import '../discipline.dart';
import '../theme.dart';
import 'about_screen.dart';
import 'future_note_screen.dart';
import 'guide_screen.dart';
import 'history_screen.dart';
import 'personalize_screen.dart';
import 'plans_screen.dart';
import 'reminder_card.dart';
import 'welcome_screen.dart';
import '../store_rules.dart';

/// My data & settings: the patient's controls over their own information —
/// the AI toggle, the erasure request, and what's on file.
class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool _busy = false;

  Future<void> _toggleAi(bool enabled) async {
    final app = context.read<AppState>();
    final s = app.s;
    if (enabled) {
      // Turning profiling ON is a consent moment — re-confirm, don't just flip.
      final ok = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          backgroundColor: BtwColors.cream,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
          title: Text(s.turnOnAiTitle),
          content: Text(s.turnOnAiBody(app.providerKey),
              style: const TextStyle(height: 1.5)),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: Text(s.notNow,
                  style: TextStyle(color: BtwColors.inkSoft)),
            ),
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(true),
              child: Text(s.iConsent,
                  style: TextStyle(color: BtwColors.moss)),
            ),
          ],
        ),
      );
      if (ok != true) return;
    }
    setState(() => _busy = true);
    try {
      await app.recordConsent(aiEnabled: enabled);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(e.toString())));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _toggleHealth(bool connect) async {
    final app = context.read<AppState>();
    final s = app.s;
    setState(() => _busy = true);
    try {
      if (connect) {
        final ok = await app.connectHealth();
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(ok ? s.healthConnected : s.healthUnavailable)),
        );
      } else {
        await app.disconnectHealth();
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _requestDeletion() async {
    final app = context.read<AppState>();
    final s = app.s;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: BtwColors.cream,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: Text(s.deleteHistoryTitle),
        content: Text(s.deleteHistoryBody(app.providerKey),
            style: const TextStyle(height: 1.5)),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(s.keepIt,
                style: TextStyle(color: BtwColors.inkSoft)),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(s.deleteEverything,
                style: TextStyle(color: BtwColors.clay)),
          ),
        ],
      ),
    );
    if (ok != true) return;
    setState(() => _busy = true);
    try {
      await app.requestDeletion();
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(s.historyDeleted)));
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(e.toString())));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _downloadData() async {
    final app = context.read<AppState>();
    final s = app.s;
    setState(() => _busy = true);
    try {
      final data = await app.buildDataExport();
      await Clipboard.setData(ClipboardData(text: data));
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(s.dataCopied)));
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(s.dataExportFailed)));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _logout() async {
    await context.read<AppState>().logout();
    if (mounted) Navigator.of(context).popUntil((r) => r.isFirst);
  }

  // Delete my account: explain what happens, then ask them to type the word.
  Future<void> _deleteAccount() async {
    final app = context.read<AppState>();
    final s = app.s;
    final invited = app.patient?.hasClinician ?? false;
    final ctrl = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => AlertDialog(
          backgroundColor: BtwColors.cream,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
          title: Text(s.deleteAccountTitle),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(s.deleteAccountBody(invited),
                  style: const TextStyle(height: 1.5)),
              const SizedBox(height: 14),
              TextField(
                controller: ctrl,
                autocorrect: false,
                textCapitalization: TextCapitalization.characters,
                decoration:
                    InputDecoration(hintText: s.typeToConfirm(s.deleteConfirmWord)),
                onChanged: (_) => setLocal(() {}),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: Text(s.keepIt,
                  style: TextStyle(color: BtwColors.inkSoft)),
            ),
            TextButton(
              onPressed: ctrl.text.trim().toUpperCase() == s.deleteConfirmWord
                  ? () => Navigator.of(ctx).pop(true)
                  : null,
              child: Text(s.deleteAccountButton,
                  style: TextStyle(color: BtwColors.clay)),
            ),
          ],
        ),
      ),
    );
    ctrl.dispose();
    if (ok != true || !mounted) return;
    setState(() => _busy = true);
    final messenger = ScaffoldMessenger.of(context);
    final nav = Navigator.of(context);
    try {
      await app.deleteAccount();
      messenger.showSnackBar(SnackBar(content: Text(s.accountDeleted)));
      nav.popUntil((r) => r.isFirst);
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(e.toString())));
      if (mounted) setState(() => _busy = false);
    }
  }

  // Connect my own account to my professional with their invite code.
  Future<void> _connectPro() async {
    final app = context.read<AppState>();
    final s = app.s;
    final p = app.patient;
    // Cancelling a website subscription isn't offered on iPhone (store rules):
    // they manage it on the website.
    final canStop = canShowPurchase && (p?.hasLiveSubscription ?? false);
    final ctrl = TextEditingController();
    var share = false;
    var stop = true;
    String? error;
    final go = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => AlertDialog(
          backgroundColor: BtwColors.cream,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
          title: Text(s.connectPro),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(s.connectProDesc, style: const TextStyle(height: 1.5)),
                const SizedBox(height: 14),
                TextField(
                  controller: ctrl,
                  autocorrect: false,
                  textCapitalization: TextCapitalization.characters,
                  decoration: InputDecoration(
                      hintText: s.inviteCodeHint, errorText: error),
                ),
                const SizedBox(height: 8),
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  controlAffinity: ListTileControlAffinity.leading,
                  value: share,
                  onChanged: (v) => setLocal(() => share = v ?? false),
                  title: Text(s.shareEarlier,
                      style: const TextStyle(fontSize: 14)),
                  subtitle: Text(s.shareEarlierOff,
                      style: TextStyle(
                          fontSize: 12, color: BtwColors.inkSoft)),
                ),
                if (canStop)
                  CheckboxListTile(
                    contentPadding: EdgeInsets.zero,
                    controlAffinity: ListTileControlAffinity.leading,
                    value: stop,
                    onChanged: (v) => setLocal(() => stop = v ?? true),
                    title: Text(s.stopPersonalPlan,
                        style: const TextStyle(fontSize: 13.5)),
                  ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: Text(s.cancel,
                  style: TextStyle(color: BtwColors.inkSoft)),
            ),
            TextButton(
              onPressed: () {
                if (ctrl.text.trim().isEmpty) {
                  setLocal(() => error = s.enterInviteCode);
                  return;
                }
                Navigator.of(ctx).pop(true);
              },
              child: Text(s.connectButton,
                  style: TextStyle(color: BtwColors.moss)),
            ),
          ],
        ),
      ),
    );
    final code = ctrl.text;
    ctrl.dispose();
    if (go != true || !mounted) return;
    setState(() => _busy = true);
    final messenger = ScaffoldMessenger.of(context);
    try {
      final stopping = await app.connectProfessional(code,
          shareHistory: share, stopSubscription: canStop && stop);
      messenger.showSnackBar(SnackBar(
          content: Text(stopping
              ? '${s.connectedDone} ${s.planStopsAtPeriodEnd}'
              : s.connectedDone)));
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(e.toString())));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _disconnectPro() async {
    final app = context.read<AppState>();
    final s = app.s;
    final name = app.patient?.clinicianName ?? s.yourProfessionalFallback;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: BtwColors.cream,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: Text(s.disconnectPro),
        content: Text(s.disconnectBody(name),
            style: const TextStyle(height: 1.5)),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(s.cancel,
                style: TextStyle(color: BtwColors.inkSoft)),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(s.disconnectButton,
                style: TextStyle(color: BtwColors.clay)),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    setState(() => _busy = true);
    final messenger = ScaffoldMessenger.of(context);
    try {
      await app.disconnectProfessional();
      messenger.showSnackBar(SnackBar(content: Text(s.disconnectedDone)));
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(e.toString())));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  String _fmtDate(DateTime d, bool fr) {
    const en = ['January', 'February', 'March', 'April', 'May', 'June', 'July', 'August', 'September', 'October', 'November', 'December'];
    const frM = ['janvier', 'février', 'mars', 'avril', 'mai', 'juin', 'juillet', 'août', 'septembre', 'octobre', 'novembre', 'décembre'];
    return fr
        ? '${d.day} ${frM[d.month - 1]} ${d.year}'
        : '${en[d.month - 1]} ${d.day}, ${d.year}';
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final s = state.s;
    final patient = state.patient!;
    return Scaffold(
      appBar: AppBar(title: Text(s.myDataSettings)),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            _Section(
              child: Row(
                children: [
                  Expanded(
                    child: Text(s.languageLabel,
                        style: const TextStyle(
                            fontSize: 16, fontWeight: FontWeight.w600)),
                  ),
                  const LanguageToggle(),
                ],
              ),
            ),
            const SizedBox(height: 12),
            _Section(
              child: Row(
                children: [
                  Expanded(
                    child: Text(s.appearance,
                        style: const TextStyle(
                            fontSize: 16, fontWeight: FontWeight.w600)),
                  ),
                  const AppearanceToggle(),
                ],
              ),
            ),
            const SizedBox(height: 12),
            _Section(
              child: ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Icon(Icons.help_outline_rounded,
                    color: BtwColors.moss),
                title: Text(s.guideTitle,
                    style: const TextStyle(
                        fontSize: 16, fontWeight: FontWeight.w600)),
                trailing: Icon(Icons.chevron_right_rounded,
                    color: BtwColors.inkSoft),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const GuideScreen()),
                ),
              ),
            ),
            // Plans are for people on their own (or who brought their own
            // account): a client their professional invited is covered.
            if (!patient.hasClinician || patient.ownAccount) ...[
            const SizedBox(height: 12),
            _Section(
              child: ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Icon(Icons.workspace_premium_rounded,
                    color: BtwColors.moss),
                title: Text(s.plansTitle,
                    style: const TextStyle(
                        fontSize: 16, fontWeight: FontWeight.w600)),
                subtitle: Text(
                    (context.watch<AppState>().patient?.isPremium ?? false)
                        ? s.currentPlanPremium
                        : s.currentPlanFree,
                    style: TextStyle(
                        fontSize: 12.5, color: BtwColors.inkSoft)),
                trailing: canShowPurchase
                    ? Icon(Icons.chevron_right_rounded,
                        color: BtwColors.inkSoft)
                    : null,
                onTap: canShowPurchase
                    ? () => Navigator.of(context).push(
                          MaterialPageRoute(builder: (_) => const PlansScreen()),
                        )
                    : null,
              ),
            ),
            ],
            // A solo individual styles their own page (an invited client
            // gets their professional's branding instead).
            if (!patient.hasClinician) ...[
              const SizedBox(height: 12),
              _Section(
                child: ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(Icons.palette_outlined,
                      color: BtwColors.moss),
                  title: Text(s.personalize,
                      style: const TextStyle(
                          fontSize: 16, fontWeight: FontWeight.w600)),
                  trailing: Icon(Icons.chevron_right_rounded,
                      color: BtwColors.inkSoft),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(
                        builder: (_) => const PersonalizeScreen()),
                  ),
                ),
              ),
            ],
            const SizedBox(height: 12),
            _Section(
              child: ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Icon(Icons.info_outline_rounded,
                    color: BtwColors.moss),
                title: Text(s.aboutTitle,
                    style: const TextStyle(
                        fontSize: 16, fontWeight: FontWeight.w600)),
                trailing: Icon(Icons.chevron_right_rounded,
                    color: BtwColors.inkSoft),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const AboutScreen()),
                ),
              ),
            ),
            const SizedBox(height: 12),
            _Section(
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(s.aiSummariesTrends,
                            style: const TextStyle(
                                fontSize: 16, fontWeight: FontWeight.w600)),
                        const SizedBox(height: 4),
                        Text(
                          s.aiSummariesDesc(state.providerKey),
                          style: TextStyle(
                              fontSize: 13,
                              color: BtwColors.inkSoft,
                              height: 1.45),
                        ),
                      ],
                    ),
                  ),
                  Switch(
                    value: patient.aiConsentEnabled,
                    activeThumbColor: BtwColors.moss,
                    onChanged: _busy ? null : _toggleAi,
                  ),
                ],
              ),
            ),
            if (state.healthSupported) ...[
              const SizedBox(height: 12),
              _Section(
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(s.appleHealth,
                              style: const TextStyle(
                                  fontSize: 16, fontWeight: FontWeight.w600)),
                          const SizedBox(height: 4),
                          Text(
                            s.appleHealthDesc,
                            style: TextStyle(
                                fontSize: 13,
                                color: BtwColors.inkSoft,
                                height: 1.45),
                          ),
                        ],
                      ),
                    ),
                    Switch(
                      value: state.healthConnected,
                      activeThumbColor: BtwColors.moss,
                      onChanged: _busy ? null : _toggleHealth,
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 12),
            const ReminderCard(),
            const SizedBox(height: 12),
            _Section(
              child: ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(s.futureNoteTitle,
                    style: const TextStyle(
                        fontSize: 16, fontWeight: FontWeight.w600)),
                subtitle: Text(s.futureNoteIntro,
                    style: TextStyle(
                        fontSize: 13, color: BtwColors.inkSoft, height: 1.4)),
                trailing: Icon(Icons.chevron_right_rounded,
                    color: BtwColors.inkSoft),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const FutureNoteScreen()),
                ),
              ),
            ),
            const SizedBox(height: 12),
            _Section(
              child: ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(s.whatsOnFile,
                    style: const TextStyle(
                        fontSize: 16, fontWeight: FontWeight.w600)),
                subtitle: Text(
                  s.whatsOnFileDesc(state.providerKey),
                  style:
                      TextStyle(fontSize: 13, color: BtwColors.inkSoft),
                ),
                trailing: Icon(Icons.chevron_right_rounded,
                    color: BtwColors.inkSoft),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const HistoryScreen()),
                ),
              ),
            ),
            const SizedBox(height: 12),
            _Section(
              child: ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(s.downloadMyData,
                    style: const TextStyle(
                        fontSize: 16, fontWeight: FontWeight.w600)),
                subtitle: Text(
                  s.downloadMyDataDesc,
                  style:
                      TextStyle(fontSize: 13, color: BtwColors.inkSoft),
                ),
                trailing: Icon(Icons.download_rounded,
                    color: BtwColors.inkSoft),
                onTap: _busy ? null : _downloadData,
              ),
            ),
            const SizedBox(height: 12),
            _Section(
              child: ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(s.requestDeletion,
                    style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: BtwColors.clay)),
                subtitle: Text(
                  s.requestDeletionDesc,
                  style:
                      TextStyle(fontSize: 13, color: BtwColors.inkSoft),
                ),
                onTap: _busy ? null : _requestDeletion,
              ),
            ),
            // Testing aids (preview a field's check-in, view the welcome
            // screen): the site owner's account only, as on the website.
            if (state.isOwner) ...[
            const SizedBox(height: 12),
            _Section(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(s.previewCategory,
                      style: const TextStyle(
                          fontSize: 16, fontWeight: FontWeight.w600)),
                  const SizedBox(height: 4),
                  Text(s.previewCategoryDesc,
                      style: TextStyle(
                          fontSize: 13,
                          color: BtwColors.inkSoft,
                          height: 1.45)),
                  const SizedBox(height: 12),
                  _PreviewChip(
                    label: s.previewDefault,
                    selected: state.previewCategory == null,
                    onTap: () =>
                        context.read<AppState>().setPreviewCategory(null),
                  ),
                  const SizedBox(height: 14),
                  _PreviewGroupLabel(s.groupOnYourOwn),
                  const SizedBox(height: 8),
                  _PreviewChips(
                    keys: kIndividualCategories,
                    selected: state.previewCategory,
                    isFr: s.isFr,
                  ),
                  const SizedBox(height: 14),
                  _PreviewGroupLabel(s.groupWithProfessional),
                  const SizedBox(height: 8),
                  _PreviewChips(
                    keys: kProfessionalCategories,
                    selected: state.previewCategory,
                    isFr: s.isFr,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            _Section(
              child: ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(s.viewHomepage,
                    style: const TextStyle(
                        fontSize: 16, fontWeight: FontWeight.w600)),
                subtitle: Text(s.viewHomepageDesc,
                    style: TextStyle(
                        fontSize: 13, color: BtwColors.inkSoft)),
                trailing: Icon(Icons.chevron_right_rounded,
                    color: BtwColors.inkSoft),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(
                      builder: (_) => const WelcomeScreen(preview: true)),
                ),
              ),
            ),
            ],
            // Their own account: connect to a professional, or disconnect.
            // Hidden for a client their professional invited.
            if (!patient.connected || patient.ownAccount) ...[
              const SizedBox(height: 12),
              _Section(
                child: ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(
                      patient.connected
                          ? Icons.link_rounded
                          : Icons.person_add_alt_1_rounded,
                      color: BtwColors.moss),
                  title: Text(
                      patient.connected ? s.yourProfessional : s.connectPro,
                      style: const TextStyle(
                          fontSize: 16, fontWeight: FontWeight.w600)),
                  subtitle: Text(
                      patient.connected
                          ? '${s.connectedTo(patient.clinicianName ?? s.yourProfessionalFallback)} ${patient.historyPrivateBefore != null ? s.privateBefore(_fmtDate(patient.historyPrivateBefore!, s.isFr)) : s.historyShared}'
                          : s.connectProDesc,
                      style: TextStyle(
                          fontSize: 13, color: BtwColors.inkSoft)),
                  trailing: patient.connected
                      ? Text(s.disconnectButton,
                          style: TextStyle(
                              fontSize: 13, color: BtwColors.clay))
                      : Icon(Icons.chevron_right_rounded,
                          color: BtwColors.inkSoft),
                  onTap: _busy
                      ? null
                      : (patient.connected ? _disconnectPro : _connectPro),
                ),
              ),
            ],
            const SizedBox(height: 12),
            _Section(
              child: ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(s.logOut,
                    style: const TextStyle(
                        fontSize: 16, fontWeight: FontWeight.w600)),
                subtitle: Text(
                  patient.raw['email'] as String? ?? '',
                  style: TextStyle(
                      fontSize: 13, color: BtwColors.inkSoft),
                ),
                onTap: _logout,
              ),
            ),
            const SizedBox(height: 12),
            _Section(
              child: ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(s.deleteAccount,
                    style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: BtwColors.clay)),
                subtitle: Text(s.deleteAccountDesc,
                    style: TextStyle(
                        fontSize: 13, color: BtwColors.inkSoft)),
                onTap: _busy ? null : _deleteAccount,
              ),
            ),
            const SizedBox(height: 8),
            Center(child: WebsiteLink(label: s.visitWebsite)),
            const SizedBox(height: 12),
            const CrisisFooter(),
          ],
        ),
      ),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: BtwColors.panel,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: BtwColors.line),
      ),
      child: child,
    );
  }
}

/// A small uppercase group header inside the preview switcher.
class _PreviewGroupLabel extends StatelessWidget {
  const _PreviewGroupLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text.toUpperCase(),
      style: TextStyle(
        fontSize: 10.5,
        letterSpacing: 0.6,
        fontWeight: FontWeight.w700,
        color: BtwColors.moss,
      ),
    );
  }
}

/// A wrap of selectable preview-category chips.
class _PreviewChips extends StatelessWidget {
  const _PreviewChips(
      {required this.keys, required this.selected, required this.isFr});

  final List<String> keys;
  final String? selected;
  final bool isFr;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final key in keys)
          _PreviewChip(
            label: previewCategoryLabel(key, isFr),
            selected: selected == key,
            onTap: () => context.read<AppState>().setPreviewCategory(key),
          ),
      ],
    );
  }
}

class _PreviewChip extends StatelessWidget {
  const _PreviewChip(
      {required this.label, required this.selected, required this.onTap});

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? BtwColors.moss : BtwColors.panel,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
              color: selected ? BtwColors.moss : BtwColors.line),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: selected ? Colors.white : BtwColors.inkSoft,
          ),
        ),
      ),
    );
  }
}
