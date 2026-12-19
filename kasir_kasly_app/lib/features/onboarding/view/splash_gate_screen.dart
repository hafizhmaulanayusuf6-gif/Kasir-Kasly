import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/router/app_router.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_typography.dart';
import '../viewmodel/startup_view_model.dart';
import 'store_setup_screen.dart';
import 'welcome_auth_screen.dart';

class SplashGateScreen extends ConsumerStatefulWidget {
  const SplashGateScreen({
    super.key,
    this.initialPage = AppPage.pos,
    this.minSplashDuration = const Duration(milliseconds: 550),
  });

  final AppPage initialPage;
  final Duration minSplashDuration;

  @override
  ConsumerState<SplashGateScreen> createState() => _SplashGateScreenState();
}

class _SplashGateScreenState extends ConsumerState<SplashGateScreen> {
  @override
  void initState() {
    super.initState();
    Future.microtask(
      () => ref.read(startupViewModelProvider.notifier).bootstrap(
            minSplashDuration: widget.minSplashDuration,
          ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final stage = ref.watch(
      startupViewModelProvider.select((s) => s.stage),
    );
    final reducedMotion = MediaQuery.disableAnimationsOf(context);

    final child = switch (stage) {
      StartupStage.loading => const _BrandedSplashView(
          key: ValueKey('stage_loading'),
        ),
      StartupStage.welcome => const WelcomeAuthScreen(
          key: ValueKey('stage_welcome'),
        ),
      StartupStage.setupStore => const StoreSetupScreen(
          key: ValueKey('stage_setup'),
        ),
      StartupStage.ready => KaslyHomeShell(
          key: const ValueKey('stage_ready'),
          initialPage: widget.initialPage,
        ),
    };

    return AnimatedSwitcher(
      duration: reducedMotion
          ? Duration.zero
          : const Duration(milliseconds: 220),
      child: child,
    );
  }
}

class _BrandedSplashView extends StatelessWidget {
  const _BrandedSplashView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        width: double.infinity,
        decoration: const BoxDecoration(gradient: AppColors.heroGradient),
        child: SafeArea(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 84,
                    height: 84,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.18),
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.3),
                      ),
                    ),
                    child: const Icon(
                      Icons.storefront_rounded,
                      size: 44,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 18),
                  const Text(
                    'Kasir Kasly',
                    style: TextStyle(
                      fontFamily: AppTypography.headingFamily,
                      fontFamilyFallback: AppTypography.fallback,
                      fontSize: 26,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                      letterSpacing: -0.3,
                    ),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Kasir Offline & Laporan Keuangan UMKM',
                    style: AppTypography.appBarSubtitle,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 28),
                  const SizedBox(
                    width: 24,
                    height: 24,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.4,
                      color: Colors.white,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

