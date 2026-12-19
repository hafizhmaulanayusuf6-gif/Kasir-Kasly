import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_typography.dart';
import '../../../data/models/store_profile_model.dart';
import '../viewmodel/startup_view_model.dart';

class StoreSetupScreen extends ConsumerStatefulWidget {
  const StoreSetupScreen({super.key});

  @override
  ConsumerState<StoreSetupScreen> createState() => _StoreSetupScreenState();
}

class _StoreSetupScreenState extends ConsumerState<StoreSetupScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _addressController = TextEditingController();
  final _taxController = TextEditingController(text: '0');
  String _businessType = StoreProfileModel.businessKuliner;
  bool _loadSampleProducts = false;

  @override
  void dispose() {
    _nameController.dispose();
    _addressController.dispose();
    _taxController.dispose();
    super.dispose();
  }

  int get _parsedTax => (int.tryParse(_taxController.text.trim()) ?? 0).clamp(0, 100);

  void _selectTaxPreset(int percent) {
    _taxController.text = '$percent';
    setState(() {});
  }

  IconData _businessIcon(String type) => switch (type) {
        StoreProfileModel.businessRetail => Icons.local_grocery_store_outlined,
        StoreProfileModel.businessFashion => Icons.checkroom_outlined,
        StoreProfileModel.businessJasa => Icons.handyman_outlined,
        _ => Icons.restaurant_outlined,
      };

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    await ref.read(startupViewModelProvider.notifier).completeStoreSetup(
          storeName: _nameController.text,
          businessType: _businessType,
          address: _addressController.text,
          taxRatePercent: _parsedTax,
          loadSampleProducts: _loadSampleProducts,
        );
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(startupViewModelProvider);
    final topInset = MediaQuery.paddingOf(context).top;

    return Scaffold(
      backgroundColor: AppColors.canvas,
      body: Column(
        children: [
          Container(
            width: double.infinity,
            padding: EdgeInsets.fromLTRB(20, topInset + 18, 20, 18),
            decoration: const BoxDecoration(gradient: AppColors.primaryGradient),
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Siapkan Profil Toko Anda',
                  style: AppTypography.appBarTitle,
                ),
                SizedBox(height: 2),
                Text(
                  'Pengaturan cepat 1x — bisa diubah kapan saja',
                  style: AppTypography.appBarSubtitle,
                ),
              ],
            ),
          ),
          Expanded(
            child: SafeArea(
              top: false,
              child: LayoutBuilder(
                builder: (context, constraints) {
                  return SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 480),
                        child: Form(
                          key: _formKey,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Material(
                                color: AppColors.card,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(18),
                                  side: const BorderSide(
                                    color: AppColors.borderSubtle,
                                  ),
                                ),
                                child: Padding(
                                  padding: const EdgeInsets.all(16),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                    const Text(
                                      'Nama Toko / Usaha',
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                        color: AppColors.textSecondary,
                                      ),
                                    ),
                                    const SizedBox(height: 6),
                                    TextFormField(
                                      key: const Key('setup_store_name_field'),
                                      controller: _nameController,
                                      textCapitalization:
                                          TextCapitalization.words,
                                      decoration: const InputDecoration(
                                        hintText: 'Contoh: Warung Mbak Sari',
                                      ),
                                      validator: (value) =>
                                          (value == null || value.trim().isEmpty)
                                              ? 'Nama toko wajib diisi'
                                              : null,
                                    ),
                                    const SizedBox(height: 14),
                                    const Text(
                                      'Jenis Usaha UMKM',
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                        color: AppColors.textSecondary,
                                      ),
                                    ),
                                    const SizedBox(height: 8),
                                    Wrap(
                                      spacing: 8,
                                      runSpacing: 8,
                                      children: StoreProfileModel.businessTypes
                                          .map((type) {
                                        final selected = _businessType == type;
                                        return Material(
                                          color: selected
                                              ? AppColors.primary
                                              : AppColors.canvas,
                                          shape: StadiumBorder(
                                            side: selected
                                                ? BorderSide.none
                                                : const BorderSide(
                                                    color:
                                                        AppColors.borderSubtle,
                                                  ),
                                          ),
                                          child: InkWell(
                                            key: Key('business_type_$type'),
                                            customBorder: const StadiumBorder(),
                                            onTap: () => setState(
                                              () => _businessType = type,
                                            ),
                                            child: ConstrainedBox(
                                              constraints: const BoxConstraints(
                                                minHeight: 40,
                                              ),
                                              child: Padding(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                  horizontal: 12,
                                                  vertical: 8,
                                                ),
                                                child: Row(
                                                  mainAxisSize:
                                                      MainAxisSize.min,
                                                  children: [
                                                    Icon(
                                                      _businessIcon(type),
                                                      size: 16,
                                                      color: selected
                                                          ? Colors.white
                                                          : AppColors
                                                              .textSecondary,
                                                    ),
                                                    const SizedBox(width: 6),
                                                    Text(
                                                      type,
                                                      style: TextStyle(
                                                        fontSize: 12,
                                                        fontWeight: selected
                                                            ? FontWeight.w700
                                                            : FontWeight.w500,
                                                        color: selected
                                                            ? Colors.white
                                                            : AppColors
                                                                .textPrimary,
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              ),
                                            ),
                                          ),
                                        );
                                      }).toList(),
                                    ),
                                    const SizedBox(height: 14),
                                    const Text(
                                      'Alamat Toko (Opsional)',
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                        color: AppColors.textSecondary,
                                      ),
                                    ),
                                    const SizedBox(height: 6),
                                    TextFormField(
                                      key: const Key('setup_address_field'),
                                      controller: _addressController,
                                      textCapitalization:
                                          TextCapitalization.sentences,
                                      decoration: const InputDecoration(
                                        hintText: 'Contoh: Jl. Merdeka No. 12',
                                      ),
                                    ),
                                    const SizedBox(height: 14),
                                    const Text(
                                      'Tarif Pajak Penjualan Default (%)',
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                        color: AppColors.textSecondary,
                                      ),
                                    ),
                                    const SizedBox(height: 8),
                                    Row(
                                      children: [
                                        for (final preset in const [0, 10, 11])
                                          Padding(
                                            padding: const EdgeInsets.only(
                                              right: 8,
                                            ),
                                            child: ChoiceChip(
                                              key: Key('tax_preset_$preset'),
                                              label: Text('$preset%'),
                                              selected: _parsedTax == preset,
                                              onSelected: (_) =>
                                                  _selectTaxPreset(preset),
                                            ),
                                          ),
                                        Expanded(
                                          child: TextFormField(
                                            key: const Key('setup_tax_field'),
                                            controller: _taxController,
                                            keyboardType: TextInputType.number,
                                            inputFormatters: [
                                              FilteringTextInputFormatter
                                                  .digitsOnly,
                                              LengthLimitingTextInputFormatter(
                                                2,
                                              ),
                                            ],
                                            onChanged: (_) => setState(() {}),
                                            decoration: const InputDecoration(
                                              suffixText: '%',
                                              contentPadding:
                                                  EdgeInsets.symmetric(
                                                horizontal: 12,
                                                vertical: 10,
                                              ),
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                    const Padding(
                                      padding: EdgeInsets.symmetric(
                                        vertical: 12,
                                      ),
                                      child: Divider(
                                        height: 1,
                                        color: AppColors.borderSubtle,
                                      ),
                                    ),
                                    SwitchListTile(
                                      key: const Key(
                                        'setup_sample_products_switch',
                                      ),
                                      contentPadding: EdgeInsets.zero,
                                      title: const Text(
                                        'Muat contoh produk awal',
                                        style: AppTypography.cardTitle,
                                      ),
                                      subtitle: Text(
                                        'Isi beberapa produk contoh kategori $_businessType agar siap langsung dicoba.',
                                        style: AppTypography.cardCaption,
                                      ),
                                      value: _loadSampleProducts,
                                      onChanged: (v) => setState(
                                        () => _loadSampleProducts = v,
                                      ),
                                    ),
                                    if (state.errorMessage != null) ...[
                                      const SizedBox(height: 8),
                                      Text(
                                        state.errorMessage!,
                                        style: const TextStyle(
                                          fontSize: 12,
                                          color: AppColors.danger,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                      ],
                                    ],
                                  ),
                                ),
                              ),
                              const SizedBox(height: 16),
                              ElevatedButton(
                                key: const Key('setup_submit_btn'),
                                onPressed: state.isBusy ? null : _submit,
                                child: state.isBusy
                                    ? const SizedBox(
                                        width: 20,
                                        height: 20,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                          color: Colors.white,
                                        ),
                                      )
                                    : const Text('Mulai Gunakan Kasir'),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}
