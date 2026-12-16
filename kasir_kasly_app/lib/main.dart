import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app/router/app_router.dart';
import 'app/theme/app_theme.dart';
import 'data/local/app_database.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  await AppDatabase.instance.database;

  runApp(const ProviderScope(child: KasirKaslyApp()));
}

class KasirKaslyApp extends StatelessWidget {
  const KasirKaslyApp({super.key, this.initialPage = AppPage.pos});

  final AppPage initialPage;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Kasir Kasly',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      home: KaslyHomeShell(initialPage: initialPage),
    );
  }
}
