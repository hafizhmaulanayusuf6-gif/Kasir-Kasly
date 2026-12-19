import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app/router/app_router.dart';
import 'app/theme/app_theme.dart';
import 'data/local/app_database.dart';
import 'features/onboarding/view/splash_gate_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  await AppDatabase.instance.database;

  runApp(const ProviderScope(child: KasirKaslyApp()));
}

class KasirKaslyApp extends StatelessWidget {
  const KasirKaslyApp({
    super.key,
    this.initialPage = AppPage.pos,
    this.skipStartupFlow = false,
    this.minSplashDuration = const Duration(milliseconds: 550),
  });

  final AppPage initialPage;
  final bool skipStartupFlow;
  final Duration minSplashDuration;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Kasir Kasly',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      home: skipStartupFlow
          ? KaslyHomeShell(initialPage: initialPage)
          : SplashGateScreen(
              initialPage: initialPage,
              minSplashDuration: minSplashDuration,
            ),
    );
  }
}
