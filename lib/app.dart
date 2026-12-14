import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/theme.dart';
import 'data/app_state.dart';
import 'data/settings.dart';
import 'screens/lock_screen.dart';
import 'screens/onboarding_screen.dart';
import 'screens/shell.dart';
import 'screens/splash_screen.dart';

class CampusLifeApp extends ConsumerWidget {
  const CampusLifeApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(settingsProvider);
    return MaterialApp(
      title: 'CampusLife',
      debugShowCheckedModeBanner: false,
      locale: s.locale,
      supportedLocales: const [Locale('fa'), Locale('en')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      themeMode: s.themeMode,
      theme: buildTheme(Brightness.light),
      darkTheme: buildTheme(Brightness.dark),
      home: const StartGate(),
    );
  }
}

/// Splash → onboarding (first run) → PIN lock (if set) → main shell.
class StartGate extends ConsumerStatefulWidget {
  const StartGate({super.key});
  @override
  ConsumerState<StartGate> createState() => _StartGateState();
}

class _StartGateState extends ConsumerState<StartGate> {
  bool _splashDone = false;

  @override
  void initState() {
    super.initState();
    Future.delayed(const Duration(milliseconds: 1600), () {
      if (mounted) setState(() => _splashDone = true);
    });
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(settingsProvider);
    final unlocked = ref.watch(unlockedProvider);
    ref.watch(appProvider); // start loading the database during the splash
    final Widget child;
    if (!_splashDone) {
      child = const SplashScreen();
    } else if (!s.onboarded) {
      child = const OnboardingScreen();
    } else if (s.hasPin && !unlocked) {
      child = const LockScreen();
    } else {
      child = const Shell();
    }
    return AnimatedSwitcher(duration: const Duration(milliseconds: 350), child: KeyedSubtree(key: ValueKey(child.runtimeType), child: child));
  }
}
