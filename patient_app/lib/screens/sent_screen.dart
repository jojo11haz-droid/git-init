import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../app_state.dart';
import '../discipline.dart';
import '../strings.dart';
import '../theme.dart';

/// Confirmation after sending. If the server flagged risk, crisis resources
/// appear immediately and prominently — independent of any therapist alert.
/// Otherwise a quiet confirmation with a grace-period undo.
class SentScreen extends StatefulWidget {
  const SentScreen({super.key, required this.result});

  final SendResult result;

  @override
  State<SentScreen> createState() => _SentScreenState();
}

class _SentScreenState extends State<SentScreen> {
  bool _undoing = false;
  String? _futureNote; // a note they left themselves, surfaced on a low day
  // The follow-up question Between asked (hidden once answered or skipped),
  // and crisis resources if the answer raised a concern.
  bool _fuDone = false;
  bool _fuSending = false;
  Map<String, dynamic>? _fuCrisis;
  final _fuCtrl = TextEditingController();

  @override
  void dispose() {
    _fuCtrl.dispose();
    super.dispose();
  }

  Future<void> _sendFollowup() async {
    final app = context.read<AppState>();
    final messenger = ScaffoldMessenger.of(context);
    final text = _fuCtrl.text.trim();
    if (text.isEmpty) return;
    setState(() => _fuSending = true);
    try {
      final crisis =
          await app.answerFollowup(widget.result.checkIn.id, text);
      if (!mounted) return;
      setState(() {
        _fuDone = true;
        _fuCrisis = crisis;
      });
      if (crisis == null) {
        messenger.showSnackBar(SnackBar(content: Text(app.s.thanksAnswer)));
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _fuSending = false);
      messenger.showSnackBar(SnackBar(content: Text(e.toString())));
    }
  }

  int? _milestone; // 1st, 5th, 10th… check-in, celebrated once

  @override
  void initState() {
    super.initState();
    _maybeSurfaceNote();
    if (widget.result.crisis == null) _maybeMilestone();
  }

  Future<void> _maybeMilestone() async {
    final n = await context.read<AppState>().claimMilestone();
    if (mounted && n != null) setState(() => _milestone = n);
  }

  // On a low check-in (no crisis), gently show the most recent note they left
  // for their future self. Best-effort; silent on any failure.
  Future<void> _maybeSurfaceNote() async {
    final c = widget.result.checkIn;
    if (widget.result.crisis != null || c.mood == null || c.mood! > 4) return;
    try {
      final notes = await context.read<AppState>().fetchFutureNotes();
      if (!mounted || notes.isEmpty) return;
      final body = notes.first['body'] as String?;
      if (body != null && body.trim().isNotEmpty) {
        setState(() => _futureNote = body.trim());
      }
    } catch (_) {/* best effort */}
  }

  Future<void> _undo() async {
    final s = context.read<AppState>().s;
    setState(() => _undoing = true);
    try {
      await context.read<AppState>().undoCheckIn(widget.result.checkIn.id);
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(s.removed)));
      Navigator.of(context).pop();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(e.toString())));
        setState(() => _undoing = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final s = app.s;
    // Who reads the check-in (null when they're using Between on their own).
    final provider =
        app.patient == null ? null : profileFor(app.patient!).providerKey;
    final crisis = widget.result.crisis ?? _fuCrisis;
    final question = widget.result.checkIn.followupQuestion;
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const SizedBox(height: 24),
                      if (crisis != null) ...[
                        CrisisCard(crisis: crisis),
                        const SizedBox(height: 24),
                        Text(
                          s.sentCrisisNote(provider),
                          style: const TextStyle(
                              fontSize: 15,
                              height: 1.6,
                              color: BtwColors.inkSoft),
                        ),
                      ] else ...[
                        const Center(
                          child: CircleAvatar(
                            radius: 38,
                            backgroundColor: BtwColors.mossLight,
                            child: Icon(Icons.check_rounded,
                                size: 42, color: BtwColors.moss),
                          ),
                        ),
                        const SizedBox(height: 22),
                        Text(
                          s.sent,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                              fontSize: 28, fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          s.sentReassure(provider),
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                              fontSize: 15.5,
                              height: 1.6,
                              color: BtwColors.inkSoft),
                        ),
                        // The AI summary the server just produced (only when
                        // the patient has AI consent on, so model_version is
                        // set). Mirrors the "AI summary" card on the website.
                        if (_milestone != null) ...[
                          const SizedBox(height: 22),
                          Container(
                            padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(18),
                              border: Border.all(color: BtwColors.line),
                            ),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const CircleAvatar(
                                  radius: 20,
                                  backgroundColor: BtwColors.mossLight,
                                  child: Icon(Icons.eco_rounded,
                                      size: 22, color: BtwColors.moss),
                                ),
                                const SizedBox(width: 14),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(s.milestoneTitle(_milestone!),
                                          style: const TextStyle(
                                              fontSize: 16,
                                              fontWeight: FontWeight.w700)),
                                      const SizedBox(height: 4),
                                      Text(
                                          s.milestoneBody(_milestone!,
                                              app.patient?.clinicianName),
                                          style: const TextStyle(
                                              fontSize: 14,
                                              height: 1.5,
                                              color: BtwColors.inkSoft)),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                        if (widget.result.checkIn.isAiSummary) ...[
                          const SizedBox(height: 24),
                          _AiSummaryCard(
                              checkIn: widget.result.checkIn, s: s),
                        ],
                        // One short follow-up question, optional.
                        if (question != null && !_fuDone) ...[
                          const SizedBox(height: 20),
                          Container(
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: BtwColors.mossLight,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(color: BtwColors.moss),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(s.oneQuickQuestion.toUpperCase(),
                                    style: const TextStyle(
                                        fontSize: 10.5,
                                        letterSpacing: 0.6,
                                        fontWeight: FontWeight.w700,
                                        color: BtwColors.moss)),
                                const SizedBox(height: 6),
                                Text(question,
                                    style: const TextStyle(
                                        fontSize: 15.5,
                                        fontWeight: FontWeight.w600,
                                        height: 1.4)),
                                const SizedBox(height: 10),
                                TextField(
                                  controller: _fuCtrl,
                                  maxLength: 1000,
                                  minLines: 2,
                                  maxLines: 4,
                                  decoration: InputDecoration(
                                    hintText: s.fewWordsOptional,
                                    filled: true,
                                    fillColor: Colors.white,
                                    counterText: '',
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Row(
                                  children: [
                                    FilledButton(
                                      onPressed:
                                          _fuSending ? null : _sendFollowup,
                                      child: Text(s.sendAnswer),
                                    ),
                                    const SizedBox(width: 8),
                                    TextButton(
                                      onPressed: _fuSending
                                          ? null
                                          : () => setState(() => _fuDone = true),
                                      child: Text(s.skip,
                                          style: const TextStyle(
                                              color: BtwColors.inkSoft)),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ],
                        if (_futureNote != null) ...[
                          const SizedBox(height: 20),
                          _FutureNoteCard(note: _futureNote!, s: s),
                        ],
                      ],
                      const SizedBox(height: 24),
                    ],
                  ),
                ),
              ),
              FilledButton(
                onPressed: () => Navigator.of(context).pop(),
                child: Text(s.done),
              ),
              // No quiet undo for risk-flagged check-ins — the safety record
              // stays (history deletion in settings still applies).
              if (crisis == null) ...[
                const SizedBox(height: 10),
                TextButton(
                  onPressed: _undoing ? null : _undo,
                  child: Text(
                    _undoing ? s.removing : s.undo,
                    style: const TextStyle(color: BtwColors.inkSoft),
                  ),
                ),
              ],
              const CrisisFooter(),
            ],
          ),
        ),
      ),
    );
  }
}

/// A note the person left for their future self, surfaced gently on a low day.
class _FutureNoteCard extends StatelessWidget {
  const _FutureNoteCard({required this.note, required this.s});

  final String note;
  final S s;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
      decoration: BoxDecoration(
        color: BtwColors.amberBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: BtwColors.amber),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.favorite_rounded,
                  size: 14, color: BtwColors.amberInk),
              const SizedBox(width: 6),
              Text(
                s.aNoteYouLeft.toUpperCase(),
                style: const TextStyle(
                  fontSize: 10,
                  letterSpacing: 0.6,
                  fontWeight: FontWeight.w700,
                  color: BtwColors.amberInk,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(note,
              style: const TextStyle(
                  fontSize: 15, height: 1.5, color: BtwColors.ink)),
        ],
      ),
    );
  }
}

/// The AI summary of a just-sent check-in, laid out like the website's
/// "AI summary" card: a quiet mono label, the neutral summary, the mood
/// Between read, and the theme tags it picked up.
class _AiSummaryCard extends StatelessWidget {
  const _AiSummaryCard({required this.checkIn, required this.s});

  final CheckIn checkIn;
  final S s;

  @override
  Widget build(BuildContext context) {
    final tags = checkIn.tags;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
      decoration: BoxDecoration(
        color: BtwColors.mossLight,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: BtwColors.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.auto_awesome_rounded,
                  size: 14, color: BtwColors.moss),
              const SizedBox(width: 6),
              Text(
                s.aiSummaryLabel.toUpperCase(),
                style: const TextStyle(
                  fontSize: 10,
                  letterSpacing: 0.6,
                  fontWeight: FontWeight.w700,
                  color: BtwColors.moss,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            checkIn.summary,
            style: const TextStyle(
                fontSize: 14.5, height: 1.5, color: BtwColors.ink),
          ),
          if (checkIn.moodInferred && checkIn.mood != null) ...[
            const SizedBox(height: 10),
            Text(
              '${s.aiReadMood} ${checkIn.mood}/10',
              style: const TextStyle(
                  fontSize: 12.5, color: BtwColors.inkSoft),
            ),
          ],
          if (tags.isNotEmpty) ...[
            const SizedBox(height: 12),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final t in tags)
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: BtwColors.line),
                    ),
                    child: Text(
                      s.tagLabel(t),
                      style: const TextStyle(
                          fontSize: 12, color: BtwColors.inkSoft),
                    ),
                  ),
              ],
            ),
          ],
          const SizedBox(height: 12),
          Text(
            s.aiSummaryNote,
            style: const TextStyle(
                fontSize: 11.5, height: 1.4, color: BtwColors.inkSoft),
          ),
        ],
      ),
    );
  }
}
