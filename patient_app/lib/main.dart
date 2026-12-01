import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:provider/provider.dart';

import 'app_state.dart';
import 'pro_state.dart';
import 'strings.dart' show langCode;
import 'screens/consent_screen.dart';
import 'screens/home_screen.dart';
import 'screens/onboarding_screen.dart';
import 'screens/pro_home_screen.dart';
import 'screens/welcome_screen.dart';
import 'theme.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  // Build the semantics tree from launch: screen-reader users get a working
  // app immediately (and UI tests can drive it through ARIA).
  SemanticsBinding.instance.ensureSemantics();
  final app = AppState()..restore();
  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: app),
        // A professional signed in on this phone sees their caseload instead.
        ChangeNotifierProvider(
            create: (_) =>
                ProState(langOf: () => langCode(app.lang))..restore()),
      ],
      child: const BetweenPatientApp(),
    ),
  );
}

class BetweenPatientApp extends StatelessWidget {
  const BetweenPatientApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Between',
      debugShowCheckedModeBanner: false,
      // A professional's chosen accent (for their clients) or a Premium
      // individual's own; the default brand blue otherwise.
      theme: buildTheme(
          accent: kAccents[context.watch<AppState>().patient?.accentKey]),
      darkTheme: buildTheme(
          accent: kAccents[context.watch<AppState>().patient?.accentKey], dark: true),
      // Appearance in Settings: follow the phone, light or dark.
      themeMode: context.watch<AppState>().themeMode,
      builder: (context, child) => ThemeSync(child: child ?? const SizedBox.shrink()),
      home: const _Gate(),
    );
  }
}

/// Routes by auth state: signed out → welcome; signed in without recorded
/// consent → onboarding/consent (gates everything); otherwise → check-in.
class _Gate extends StatelessWidget {
  const _Gate();

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final pro = context.watch<ProState>();
    if (state.restoring || pro.restoring) {
      return Scaffold(
        body: Center(child: CircularProgressIndicator(color: BtwColors.moss)),
      );
    }
    if (pro.signedIn && !state.signedIn) return const ProHomeScreen();
    if (!state.signedIn) return const WelcomeScreen();
    if (!state.patient!.hasRecordedConsent) return const ConsentScreen();
    if (state.showOnboarding) return const OnboardingScreen();
    return const HomeScreen();
  }
}
