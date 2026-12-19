import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/router/app_router.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_typography.dart';
import '../../../data/repositories/transaction_repository.dart';
import '../../onboarding/viewmodel/startup_view_model.dart';
import '../../settings/view/store_settings_sheet.dart';
import '../../sync/viewmodel/sync_view_model.dart';

class KaslyDrawer extends ConsumerWidget {
  const KaslyDrawer({
    super.key,
    required this.currentPage,
    required this.onSelectPage,
  });

  final AppPage currentPage;
  final ValueChanged<AppPage> onSelectPage;

  void _openLoginDialog(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (_) => const _SupabaseLoginDialog(),
    );
  }

  void _openStoreSettings(BuildContext context) {
    Navigator.of(context).pop();
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const StoreSettingsSheet(),
    );
  }

  Future<void> _confirmSwitchAccount(
    BuildContext context,
    WidgetRef ref,
    int pendingCount,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Ganti Akun / Reset Toko?'),
        content: Text(
          pendingCount > 0
              ? 'PERINGATAN: Masih ada $pendingCount data lokal yang belum di-backup ke cloud dan akan terhapus dari HP ini. Sebaiknya klik "Backup Sekarang" dulu sebelum ganti toko.'
              : 'Data lokal di HP ini akan dibersihkan dan aplikasi kembali ke layar Masuk / Daftar akun toko.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.danger),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Ya, Ganti Toko'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      if (context.mounted) Navigator.of(context).pop();
      await ref.read(syncViewModelProvider.notifier).switchAccountAndReset();
    }
  }

  Future<void> _confirmRestore(BuildContext context, WidgetRef ref) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Pulihkan Data dari Cloud?'),
        content: const Text(
          'Produk dan riwayat transaksi dari akun cloud akan disinkronkan ke SQLite lokal HP ini.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Pulihkan'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await ref.read(syncViewModelProvider.notifier).restoreFromCloud();
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final syncState = ref.watch(syncViewModelProvider);
    final syncVm = ref.read(syncViewModelProvider.notifier);
    final profile = ref.watch(
      startupViewModelProvider.select((s) => s.profile),
    );
    final pendingFromOutbox = ref.watch(pendingOutboxCountProvider).maybeWhen(
          data: (count) => count,
          orElse: () => syncState.pendingCount,
        );
    final pendingCount = pendingFromOutbox;

    return Drawer(
      width: 300,
      backgroundColor: AppColors.card,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.horizontal(right: Radius.circular(20)),
      ),
      child: Column(
        children: [
          Container(
            width: double.infinity,
            padding: EdgeInsets.fromLTRB(
              20,
              MediaQuery.paddingOf(context).top + 16,
              16,
              18,
            ),
            decoration: const BoxDecoration(gradient: AppColors.heroGradient),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.22),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(
                        Icons.storefront_rounded,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            profile.storeName,
                            style: AppTypography.appBarTitle,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            profile.isSetupCompleted
                                ? '${profile.businessType} · Pajak ${profile.taxRatePercent}%'
                                : 'Kelola penjualan dengan mudah',
                            style: AppTypography.appBarSubtitle,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.18),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        syncState.isOnline
                            ? Icons.cloud_done_outlined
                            : Icons.offline_bolt_rounded,
                        size: 13,
                        color: const Color(0xFF4ADE80),
                      ),
                      const SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          syncState.isOnline
                              ? 'Online · SQLite + Cloud'
                              : 'Mode Offline-First (SQLite)',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w500,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                const Padding(
                  padding: EdgeInsets.only(left: 4, bottom: 8),
                  child: Text(
                    'MENU UTAMA',
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textMuted,
                      letterSpacing: 0.8,
                    ),
                  ),
                ),
                _DrawerNavTile(
                  icon: Icons.point_of_sale_rounded,
                  label: 'Kasir Kasly (POS)',
                  selected: currentPage == AppPage.pos,
                  onTap: () => onSelectPage(AppPage.pos),
                ),
                _DrawerNavTile(
                  icon: Icons.receipt_long_rounded,
                  label: 'Laporan Transaksi',
                  selected: currentPage == AppPage.transactions,
                  onTap: () => onSelectPage(AppPage.transactions),
                ),
                _DrawerNavTile(
                  icon: Icons.trending_up_rounded,
                  label: 'Laporan Keuangan (P&L)',
                  selected: currentPage == AppPage.finance,
                  onTap: () => onSelectPage(AppPage.finance),
                ),
                _DrawerNavTile(
                  icon: Icons.inventory_2_outlined,
                  label: 'Kelola Produk',
                  selected: currentPage == AppPage.products,
                  onTap: () => onSelectPage(AppPage.products),
                ),
                _DrawerNavTile(
                  key: const Key('drawer_store_settings_tile'),
                  icon: Icons.tune_rounded,
                  label: 'Pengaturan Toko & Pajak',
                  selected: false,
                  onTap: () => _openStoreSettings(context),
                ),
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 12),
                  child: Divider(height: 1, color: AppColors.borderSubtle),
                ),
                const Padding(
                  padding: EdgeInsets.only(left: 4, bottom: 8),
                  child: Text(
                    'BACKUP CLOUD & AKUN',
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textMuted,
                      letterSpacing: 0.8,
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppColors.canvas,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppColors.borderSubtle),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Expanded(
                            child: Text(
                              'Status Backup',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: AppColors.textPrimary,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: syncState.isOnline
                                  ? AppColors.kpiMintBg
                                  : AppColors.kpiAmberBg,
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              syncState.isOnline ? 'Online' : 'Offline',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: syncState.isOnline
                                    ? AppColors.success
                                    : AppColors.warning,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: pendingCount > 0
                              ? AppColors.kpiAmberBg
                              : AppColors.kpiMintBg,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          pendingCount > 0
                              ? '$pendingCount antrean menunggu backup cloud'
                              : 'Semua data lokal sudah tersimpan rapi',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                            color: pendingCount > 0
                                ? AppColors.warning
                                : AppColors.success,
                          ),
                        ),
                      ),
                      if (syncState.statusMessage != null) ...[
                        const SizedBox(height: 8),
                        Text(
                          syncState.statusMessage!,
                          style: const TextStyle(
                            fontSize: 11,
                            color: AppColors.success,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                      if (syncState.errorMessage != null) ...[
                        const SizedBox(height: 8),
                        Text(
                          syncState.errorMessage!,
                          style: const TextStyle(
                            fontSize: 11,
                            color: AppColors.danger,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                      const SizedBox(height: 10),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          key: const Key('drawer_sync_now_btn'),
                          onPressed: syncState.isSyncing
                              ? null
                              : () => syncVm.syncNow(manualTrigger: true),
                          icon: syncState.isSyncing
                              ? const SizedBox(
                                  width: 14,
                                  height: 14,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                              : const Icon(Icons.cloud_upload_outlined,
                                  size: 16),
                          label: const Text('Backup Sekarang'),
                        ),
                      ),
                      const SizedBox(height: 8),
                      SizedBox(
                        width: double.infinity,
                        child: OutlinedButton.icon(
                          key: const Key('drawer_restore_btn'),
                          style: OutlinedButton.styleFrom(
                            minimumSize: const Size(48, 44),
                            padding: const EdgeInsets.symmetric(horizontal: 10),
                            side:
                                const BorderSide(color: AppColors.borderSubtle),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          onPressed: syncState.isRestoring
                              ? null
                              : () => _confirmRestore(context, ref),
                          icon: syncState.isRestoring
                              ? const SizedBox(
                                  width: 14,
                                  height: 14,
                                  child:
                                      CircularProgressIndicator(strokeWidth: 2),
                                )
                              : const Icon(Icons.cloud_download_outlined,
                                  size: 16),
                          label: const Text(
                            'Pulihkan Data Cloud',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(fontSize: 12.5),
                          ),
                        ),
                      ),
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 10),
                        child: Divider(height: 1, color: AppColors.borderSubtle),
                      ),
                      if (syncState.isSignedIn) ...[
                        Text(
                          syncState.session!.email,
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textPrimary,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 6),
                        SizedBox(
                          width: double.infinity,
                          child: TextButton.icon(
                            key: const Key('drawer_logout_btn'),
                            onPressed: syncVm.signOut,
                            icon: const Icon(
                              Icons.logout_rounded,
                              size: 16,
                              color: AppColors.danger,
                            ),
                            label: const Text(
                              'Keluar Akun Cloud',
                              style: TextStyle(color: AppColors.danger),
                            ),
                          ),
                        ),
                      ] else
                        SizedBox(
                          width: double.infinity,
                          child: TextButton.icon(
                            key: const Key('drawer_login_btn'),
                            onPressed: () => _openLoginDialog(context),
                            icon: const Icon(Icons.login_rounded, size: 16),
                            label: const Text('Login Akun Supabase'),
                          ),
                        ),
                      const SizedBox(height: 4),
                      SizedBox(
                        width: double.infinity,
                        child: TextButton.icon(
                          key: const Key('drawer_switch_account_btn'),
                          onPressed: () => _confirmSwitchAccount(
                            context,
                            ref,
                            pendingCount,
                          ),
                          icon: const Icon(
                            Icons.swap_horiz_rounded,
                            size: 16,
                            color: AppColors.textSecondary,
                          ),
                          label: const Text(
                            'Ganti Akun / Reset Toko',
                            style: TextStyle(color: AppColors.textSecondary),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SupabaseLoginDialog extends ConsumerStatefulWidget {
  const _SupabaseLoginDialog();

  @override
  ConsumerState<_SupabaseLoginDialog> createState() =>
      _SupabaseLoginDialogState();
}

class _SupabaseLoginDialogState extends ConsumerState<_SupabaseLoginDialog> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final ok = await ref.read(syncViewModelProvider.notifier).signIn(
          email: _emailController.text,
          password: _passwordController.text,
        );
    if (ok && mounted) {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(syncViewModelProvider);
    return AlertDialog(
      title: const Text('Login Backup Cloud'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            key: const Key('login_email_field'),
            controller: _emailController,
            keyboardType: TextInputType.emailAddress,
            decoration: const InputDecoration(labelText: 'Email Kasir'),
          ),
          const SizedBox(height: 10),
          TextField(
            key: const Key('login_password_field'),
            controller: _passwordController,
            obscureText: true,
            decoration: const InputDecoration(labelText: 'Kata Sandi'),
          ),
          if (state.errorMessage != null) ...[
            const SizedBox(height: 8),
            Text(
              state.errorMessage!,
              style: const TextStyle(fontSize: 12, color: AppColors.danger),
            ),
          ],
        ],
      ),
      actions: [
        TextButton(
          onPressed: state.isSigningIn ? null : () => Navigator.of(context).pop(),
          child: const Text('Batal'),
        ),
        ElevatedButton(
          key: const Key('login_submit_btn'),
          onPressed: state.isSigningIn ? null : _submit,
          child: state.isSigningIn
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                )
              : const Text('Masuk'),
        ),
      ],
    );
  }
}

class _DrawerNavTile extends StatelessWidget {
  const _DrawerNavTile({
    super.key,
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Material(
        color: selected ? AppColors.kpiBlueBg : Colors.transparent,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              child: Row(
                children: [
                  Icon(
                    icon,
                    size: 20,
                    color: selected
                        ? AppColors.primary
                        : AppColors.textSecondary,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      label,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight:
                            selected ? FontWeight.w700 : FontWeight.w500,
                        color: selected
                            ? AppColors.primary
                            : AppColors.textPrimary,
                      ),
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
