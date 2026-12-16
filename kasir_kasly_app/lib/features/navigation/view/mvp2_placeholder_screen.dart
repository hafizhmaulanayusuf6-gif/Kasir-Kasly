import 'package:flutter/material.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_typography.dart';
import 'kasly_app_bar.dart';

class Mvp2PlaceholderScreen extends StatelessWidget {
  const Mvp2PlaceholderScreen({
    super.key,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.onOpenDrawer,
    required this.onBackToPos,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final VoidCallback onOpenDrawer;
  final VoidCallback onBackToPos;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        KaslyGradientAppBar(
          title: title,
          subtitle: subtitle,
          centerTitle: true,
          onMenuTap: onOpenDrawer,
        ),
        Expanded(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Container(
                constraints: const BoxConstraints(maxWidth: 360),
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: AppColors.card,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.borderSubtle),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 56,
                      height: 56,
                      decoration: BoxDecoration(
                        color: AppColors.kpiBlueBg,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Icon(icon, color: AppColors.primary, size: 28),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      '$title (MVP 2)',
                      style: AppTypography.cardTitle.copyWith(fontSize: 16),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Seluruh transaksi & snapshot HPP dari kasir sudah tersimpan di SQLite lokal dan siap ditampilkan di tahap MVP 2.',
                      style: AppTypography.body,
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 20),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: onBackToPos,
                        child: const Text('Kembali ke Kasir Kasly'),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
