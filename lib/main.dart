import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:provider/provider.dart';

import 'core/navigation.dart';
import 'core/theme/app_theme.dart';
import 'core/widgets/background.dart';
import 'logic/app_lock_service.dart';
import 'logic/notification_service.dart';
import 'state/loan_provider.dart';
import 'ui/screens/home_shell.dart';
import 'ui/screens/lock_screen.dart';
import 'ui/screens/loan_details_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);
  await NotificationService.init();
  // Restore the persisted theme (dark by default) BEFORE the first frame so
  // there is never a light flash on dark-mode launches.
  await ThemeController.instance.load();
  runApp(const AghsatApp());
}

class AghsatApp extends StatelessWidget {
  const AghsatApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => LoanProvider()..load(),
      child: ListenableBuilder(
        listenable: ThemeController.instance,
        builder: (context, _) => MaterialApp(
          title: 'مدیریت اقساط',
          debugShowCheckedModeBanner: false,
          theme: buildAppTheme(const LightPalette()),
          darkTheme: buildAppTheme(const DarkPalette()),
          themeMode: ThemeController.instance.mode,
          navigatorKey: AppNavigator.navigatorKey,
          locale: const Locale('fa', 'IR'),
          supportedLocales: const [Locale('fa', 'IR'), Locale('fa')],
          localizationsDelegates: const [
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          onGenerateRoute: (settings) {
            if (settings.name == AppRoutes.loan) {
              final loanId = settings.arguments as int?;
              if (loanId != null) {
                return glassRoute(LoanDetailsScreen(loanId: loanId));
              }
            }
            return null;
          },
          builder: (context, child) {
            // Full-bleed gradient background behind every screen, with the
            // app-lock gate floating above everything (cold launch + resume).
            return AppBackground(
              child: AppLockGate(child: child ?? const SizedBox.shrink()),
            );
          },
          home: const HomeShell(),
        ),
      ),
    );
  }
}

/// قفل امنیتی برنامه — shows [LockScreen] on top of the whole app when the
/// security lock is enabled:
/// • on cold launch (first frame),
/// • whenever the app comes back from the background (paused/hidden → resumed).
/// The gate sits INSIDE MaterialApp.builder so it covers every route,
/// dialog and bottom sheet.
class AppLockGate extends StatefulWidget {
  const AppLockGate({super.key, required this.child});

  final Widget child;

  @override
  State<AppLockGate> createState() => _AppLockGateState();
}

class _AppLockGateState extends State<AppLockGate> with WidgetsBindingObserver {
  bool _evaluated = false;
  bool _locked = false;
  bool _wasBackgrounded = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _evaluate();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  Future<void> _evaluate() async {
    try {
      final enabled = await AppLockService.isEnabled();
      if (!mounted) return;
      setState(() {
        _evaluated = true;
        _locked = enabled;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _evaluated = true);
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Backgrounded (not merely a system dialog / share sheet, which only
    // reaches `inactive`).
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden) {
      _wasBackgrounded = true;
    } else if (state == AppLifecycleState.resumed && _wasBackgrounded) {
      _wasBackgrounded = false;
      _evaluate();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        widget.child,
        if (_evaluated && _locked)
          Positioned.fill(
            child: LockScreen(
              onUnlocked: () => setState(() => _locked = false),
            ),
          ),
      ],
    );
  }
}
