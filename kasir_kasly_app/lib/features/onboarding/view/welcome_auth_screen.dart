import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_typography.dart';
import '../viewmodel/startup_view_model.dart';

class WelcomeAuthScreen extends ConsumerStatefulWidget {
  const WelcomeAuthScreen({super.key});

  @override
  ConsumerState<WelcomeAuthScreen> createState() => _WelcomeAuthScreenState();
}

class _WelcomeAuthScreenState extends ConsumerState<WelcomeAuthScreen> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _isSignUp = false;
  bool _obscurePassword = true;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _switchMode(bool signUp) {
    if (_isSignUp == signUp) return;
    ref.read(startupViewModelProvider.notifier).clearMessages();
    setState(() => _isSignUp = signUp);
  }

  Future<void> _submitAuth() async {
    final vm = ref.read(startupViewModelProvider.notifier);
    if (_isSignUp) {
      await vm.signUpAndContinue(
        email: _emailController.text,
        password: _passwordController.text,
      );
    } else {
      await vm.signInAndContinue(
        email: _emailController.text,
        password: _passwordController.text,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(startupViewModelProvider);
    final vm = ref.read(startupViewModelProvider.notifier);

    return Scaffold(
      backgroundColor: AppColors.canvas,
      body: LayoutBuilder(
        builder: (context, constraints) {
          final isWide = constraints.maxWidth > 540;
          return SingleChildScrollView(
            child: Column(
              children: [
                _WelcomeHeroBanner(isWide: isWide),
                SafeArea(
                  top: false,
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 460),
                      child: Padding(
                        padding: EdgeInsets.fromLTRB(
                          isWide ? 24 : 16,
                          16,
                          isWide ? 24 : 16,
                          24,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Container(
                              padding: const EdgeInsets.all(16),
                              decoration: BoxDecoration(
                                color: AppColors.card,
                                borderRadius: BorderRadius.circular(18),
                                border: Border.all(
                                  color: AppColors.borderSubtle,
                                ),
                              ),
                              child: AutofillGroup(
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    _AuthModeToggle(
                                      isSignUp: _isSignUp,
                                      onChanged: _switchMode,
                                    ),
                                    const SizedBox(height: 16),
                                    const Text(
                                      'Email Toko',
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                        color: AppColors.textSecondary,
                                      ),
                                    ),
                                    const SizedBox(height: 6),
                                    TextField(
                                      key: const Key('welcome_email_field'),
                                      controller: _emailController,
                                      keyboardType: TextInputType.emailAddress,
                                      textInputAction: TextInputAction.next,
                                      autofillHints: const [
                                        AutofillHints.email,
                                      ],
                                      decoration: const InputDecoration(
                                        hintText: 'kasir@tokoanda.com',
                                        prefixIcon: Icon(
                                          Icons.mail_outline_rounded,
                                          size: 20,
                                          color: AppColors.textMuted,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(height: 12),
                                    const Text(
                                      'Kata Sandi',
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                        color: AppColors.textSecondary,
                                      ),
                                    ),
                                    const SizedBox(height: 6),
                                    TextField(
                                      key: const Key('welcome_password_field'),
                                      controller: _passwordController,
                                      obscureText: _obscurePassword,
                                      textInputAction: TextInputAction.done,
                                      autofillHints: _isSignUp
                                          ? const [AutofillHints.newPassword]
                                          : const [AutofillHints.password],
                                      onSubmitted: (_) => _submitAuth(),
                                      decoration: InputDecoration(
                                        hintText: _isSignUp
                                            ? 'Minimal 6 karakter'
                                            : 'Masukkan kata sandi',
                                        prefixIcon: const Icon(
                                          Icons.lock_outline_rounded,
                                          size: 20,
                                          color: AppColors.textMuted,
                                        ),
                                        suffixIcon: IconButton(
                                          tooltip: _obscurePassword
                                              ? 'Tampilkan kata sandi'
                                              : 'Sembunyikan kata sandi',
                                          onPressed: () => setState(
                                            () => _obscurePassword =
                                                !_obscurePassword,
                                          ),
                                          icon: Icon(
                                            _obscurePassword
                                                ? Icons.visibility_outlined
                                                : Icons.visibility_off_outlined,
                                            size: 20,
                                            color: AppColors.textMuted,
                                          ),
                                        ),
                                      ),
                                    ),
                                    if (state.infoMessage != null) ...[
                                      const SizedBox(height: 12),
                                      _FeedbackBanner(
                                        message: state.infoMessage!,
                                        isError: false,
                                      ),
                                    ],
                                    if (state.errorMessage != null) ...[
                                      const SizedBox(height: 12),
                                      _FeedbackBanner(
                                        message: state.errorMessage!,
                                        isError: true,
                                      ),
                                    ],
                                    const SizedBox(height: 16),
                                    ElevatedButton(
                                      key: const Key('welcome_auth_submit_btn'),
                                      onPressed:
                                          state.isBusy ? null : _submitAuth,
                                      child: state.isBusy
                                          ? const SizedBox(
                                              width: 20,
                                              height: 20,
                                              child: CircularProgressIndicator(
                                                strokeWidth: 2,
                                                color: Colors.white,
                                              ),
                                            )
                                          : Text(
                                              _isSignUp
                                                  ? 'Daftar & Siapkan Toko'
                                                  : 'Masuk ke Akun Toko',
                                            ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(height: 16),
                            Row(
                              children: [
                                const Expanded(
                                  child: Divider(color: AppColors.borderSubtle),
                                ),
                                Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                  ),
                                  child: Text(
                                    'atau mulai langsung',
                                    style: AppTypography.cardCaption
                                        .copyWith(fontSize: 12),
                                  ),
                                ),
                                const Expanded(
                                  child: Divider(color: AppColors.borderSubtle),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            OutlinedButton.icon(
                              key: const Key('welcome_offline_btn'),
                              style: OutlinedButton.styleFrom(
                                minimumSize: const Size(48, 50),
                                backgroundColor: AppColors.card,
                                foregroundColor: AppColors.textPrimary,
                                side: const BorderSide(
                                  color: AppColors.borderSubtle,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14),
                                ),
                              ),
                              onPressed:
                                  state.isBusy ? null : vm.continueOffline,
                              icon: const Icon(
                                Icons.offline_bolt_rounded,
                                size: 18,
                                color: AppColors.success,
                              ),
                              label: const Text(
                                'Mulai Mode Offline Tanpa Akun',
                                style: TextStyle(fontWeight: FontWeight.w700),
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'Semua data tersimpan di HP Anda dan bisa dihubungkan ke Backup Cloud kapan saja lewat menu Drawer.',
                              style: AppTypography.cardCaption
                                  .copyWith(fontSize: 11.5),
                              textAlign: TextAlign.center,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _WelcomeHeroBanner extends StatelessWidget {
  const _WelcomeHeroBanner({required this.isWide});

  final bool isWide;

  @override
  Widget build(BuildContext context) {
    final topInset = MediaQuery.paddingOf(context).top;
    return Container(
      width: double.infinity,
      padding: EdgeInsets.fromLTRB(20, topInset + 24, 20, 22),
      decoration: const BoxDecoration(
        gradient: AppColors.heroGradient,
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(28)),
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 460),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: const Icon(
                      Icons.storefront_rounded,
                      color: Colors.white,
                      size: 26,
                    ),
                  ),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Selamat Datang di Kasir Kasly',
                          style: AppTypography.appBarTitle,
                        ),
                        SizedBox(height: 2),
                        Text(
                          'Aplikasi kasir & laporan keuangan untuk semua UMKM',
                          style: AppTypography.appBarSubtitle,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: const [
                  _HeroFeaturePill(
                    icon: Icons.wifi_off_rounded,
                    label: '100% Offline',
                  ),
                  _HeroFeaturePill(
                    icon: Icons.trending_up_rounded,
                    label: 'P&L Otomatis',
                  ),
                  _HeroFeaturePill(
                    icon: Icons.cloud_done_outlined,
                    label: 'Backup Cloud',
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _HeroFeaturePill extends StatelessWidget {
  const _HeroFeaturePill({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.18),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: Colors.white),
          const SizedBox(width: 5),
          Text(
            label,
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: Colors.white,
            ),
          ),
        ],
      ),
    );
  }
}

class _AuthModeToggle extends StatelessWidget {
  const _AuthModeToggle({
    required this.isSignUp,
    required this.onChanged,
  });

  final bool isSignUp;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppColors.canvas,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.borderSubtle),
      ),
      child: Row(
        children: [
          Expanded(
            child: _SegmentButton(
              key: const Key('welcome_tab_login'),
              label: 'Masuk Akun',
              selected: !isSignUp,
              onTap: () => onChanged(false),
            ),
          ),
          Expanded(
            child: _SegmentButton(
              key: const Key('welcome_tab_signup'),
              label: 'Daftar Baru',
              selected: isSignUp,
              onTap: () => onChanged(true),
            ),
          ),
        ],
      ),
    );
  }
}

class _SegmentButton extends StatelessWidget {
  const _SegmentButton({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? AppColors.primary : Colors.transparent,
      borderRadius: BorderRadius.circular(9),
      child: InkWell(
        borderRadius: BorderRadius.circular(9),
        onTap: onTap,
        child: SizedBox(
          height: 40,
          child: Center(
            child: Text(
              label,
              style: TextStyle(
                fontSize: 13,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                color: selected ? Colors.white : AppColors.textSecondary,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _FeedbackBanner extends StatelessWidget {
  const _FeedbackBanner({required this.message, required this.isError});

  final String message;
  final bool isError;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: isError ? const Color(0xFFFEF2F2) : AppColors.kpiMintBg,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: isError ? const Color(0xFFFECACA) : AppColors.kpiMintBorder,
        ),
      ),
      child: Text(
        message,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w500,
          color: isError ? AppColors.danger : AppColors.pnlTitleGreen,
        ),
      ),
    );
  }
}

