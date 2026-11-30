import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../app_state.dart';
import '../pro_state.dart';
import '../theme.dart';
import 'pro_home_screen.dart' show pickProField;
import 'welcome_screen.dart' show openWebsite;

/// The professional's settings: their account, language, the owner's field
/// preview, the walkthrough, and a way to the website for what lives there
/// (billing, two-step sign-in, team, import and export). Pops with 'tour'
/// when they ask to replay the walkthrough.
class ProSettingsScreen extends StatelessWidget {
  const ProSettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>().s;
    final pro = context.watch<ProState>();
    final email = (pro.me?['email'] as String?) ?? '';

    Widget section(List<Widget> children) => Container(
          margin: const EdgeInsets.only(bottom: 12),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: BtwColors.line),
          ),
          child: Column(children: children),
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
                title: Text(pro.myName.isEmpty ? s.proSettingsAccount : pro.myName),
                subtitle: email.isEmpty ? null : Text(email),
              ),
            ]),
            section([
              ListTile(
                leading: const Icon(Icons.translate_rounded),
                title: Text(s.proSettingsLanguage),
                trailing: const LanguageToggle(),
              ),
              if (pro.owner)
                ListTile(
                  leading: const Icon(Icons.visibility_outlined),
                  title: Text(s.proFieldMenu),
                  subtitle: Text(pro.fieldAs == null
                      ? s.proFieldOwn
                      : s.proFieldName(pro.fieldAs!)),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => pickProField(context),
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
                leading: const Icon(Icons.open_in_new_rounded),
                title: Text(s.proOpenWebsite),
                subtitle: Text(s.proSettingsWebHint),
                onTap: openWebsite,
              ),
            ]),
            section([
              ListTile(
                leading: const Icon(Icons.logout_rounded, color: BtwColors.clay),
                title: Text(s.proSignOut,
                    style: const TextStyle(color: BtwColors.clay)),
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
