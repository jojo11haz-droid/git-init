import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../api.dart';
import '../app_state.dart';
import '../pro_state.dart';
import '../theme.dart';
import 'welcome_screen.dart' show openWebsite;

/// A professional (therapist, physio, coach…) signs in with their Between
/// account. On success the app switches to their dashboard.
class ProLoginScreen extends StatefulWidget {
  const ProLoginScreen({super.key});

  @override
  State<ProLoginScreen> createState() => _ProLoginScreenState();
}

class _ProLoginScreenState extends State<ProLoginScreen> {
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _code = TextEditingController();
  bool _needCode = false;
  bool _backup = false;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    _code.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final s = context.read<AppState>().s;
    final pro = context.read<ProState>();
    final nav = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      bool done;
      if (_needCode) {
        final left = await pro.loginCode(_code.text.trim());
        if (left != null) {
          messenger.showSnackBar(SnackBar(
              duration: const Duration(seconds: 10), content: Text(s.proBackupUsed(left))));
        }
        done = true;
      } else {
        done = await pro.login(_email.text.trim(), _password.text);
      }
      if (done) {
        nav.popUntil((r) => r.isFirst);
      } else if (mounted) {
        setState(() => _needCode = true);
      }
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (_) {
      if (mounted) setState(() => _error = s.offlineError);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  /// Emails a reset link to the address typed above (the website's flow).
  Future<void> _forgot() async {
    final s = context.read<AppState>().s;
    final messenger = ScaffoldMessenger.of(context);
    final email = _email.text.trim();
    if (!email.contains('@')) {
      messenger.showSnackBar(SnackBar(content: Text(s.forgotPasswordNeedEmail)));
      return;
    }
    try {
      await context.read<ProState>().api
          .post('/api/auth/password/reset-request', {'email': email});
      messenger.showSnackBar(SnackBar(content: Text(s.forgotPasswordSent)));
    } on ApiException catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(e.message)));
    } catch (_) {
      messenger.showSnackBar(SnackBar(content: Text(s.offlineError)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>().s;
    return Scaffold(
      appBar: AppBar(title: Text(s.proSignInTitle), actions: const [
        Padding(
            padding: EdgeInsets.only(right: 12),
            child: Center(child: LanguageToggle())),
      ]),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(28),
          children: [
            Text(_needCode ? s.proCodeLead : s.proSignInLead,
                style: TextStyle(
                    fontSize: 14.5, height: 1.5, color: BtwColors.inkSoft)),
            const SizedBox(height: 18),
            if (!_needCode) ...[
              TextField(
                controller: _email,
                keyboardType: TextInputType.emailAddress,
                autocorrect: false,
                decoration: InputDecoration(labelText: s.email),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: _password,
                obscureText: true,
                decoration: InputDecoration(labelText: s.password),
                onSubmitted: (_) => _submit(),
              ),
            ] else
            ...[
              TextField(
                key: ValueKey(_backup),
                controller: _code,
                keyboardType: _backup ? TextInputType.text : TextInputType.number,
                autocorrect: false,
                autofocus: true,
                maxLength: _backup ? 11 : 6,
                decoration: InputDecoration(labelText: _backup ? s.proBackupCode : s.proCode),
                onSubmitted: (_) => _submit(),
              ),
              if (!_backup)
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton(
                    onPressed: () => setState(() {
                      _backup = true;
                      _code.clear();
                    }),
                    child: Text(s.proUseBackup),
                  ),
                ),
            ],
            if (_error != null) ...[
              const SizedBox(height: 14),
              Text(_error!,
                  style: TextStyle(color: BtwColors.clay, fontSize: 14)),
            ],
            const SizedBox(height: 22),
            FilledButton(
              onPressed: _busy ? null : _submit,
              child: Text(_busy
                  ? s.signingIn
                  : (_needCode ? s.proVerify : s.logIn)),
            ),
            if (!_needCode)
              Center(
                child: TextButton(
                  onPressed: _busy ? null : _forgot,
                  child: Text(s.forgotPassword,
                      style: TextStyle(
                          fontSize: 13, color: BtwColors.inkSoft)),
                ),
              ),
            const SizedBox(height: 4),
            Center(
              child: TextButton(
                onPressed: openWebsite,
                child: Text(s.proNoAccount,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                        fontSize: 13.5, color: BtwColors.inkSoft)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
