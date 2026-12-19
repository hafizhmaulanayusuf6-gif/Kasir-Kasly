import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_typography.dart';
import '../../../data/models/store_profile_model.dart';
import '../../onboarding/viewmodel/startup_view_model.dart';

class StoreSettingsSheet extends ConsumerStatefulWidget {
  const StoreSettingsSheet({super.key});

  @override
  ConsumerState<StoreSettingsSheet> createState() => _StoreSettingsSheetState();
}

class _StoreSettingsSheetState extends ConsumerState<StoreSettingsSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _addressController;
  late final TextEditingController _taxController;
  late String _businessType;

  @override
  void initState() {
    super.initState();
    final profile = ref.read(startupViewModelProvider).profile;
    _nameController = TextEditingController(text: profile.storeName);
    _addressController = TextEditingController(text: profile.address);
    _taxController = TextEditingController(text: '${profile.taxRatePercent}');
    _businessType = StoreProfileModel.businessTypes.contains(
      profile.businessType,
    )
        ? profile.businessType
        : StoreProfileModel.businessKuliner;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _addressController.dispose();
    _taxController.dispose();
    super.dispose();
  }

  int get _parsedTax => (int.tryParse(_taxController.text.trim()) ?? 0).clamp(0, 100);

  Future<void> _save() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final ok = await ref
        .read(startupViewModelProvider.notifier)
        .updateStoreProfile(
          storeName: _nameController.text,
          businessType: _businessType,
          address: _addressController.text,
          taxRatePercent: _parsedTax,
        );
    if (ok && mounted) {
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text('Profil toko & tarif pajak diperbarui.'),
            backgroundColor: AppColors.success,
            behavior: SnackBarBehavior.floating,
          ),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(startupViewModelProvider);
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 0.88,
      ),
      decoration: const BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(16, 10, 16, 20 + bottomInset),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                Center(
                  child: Container(
                    width: 44,
                    height: 4,
                    decoration: BoxDecoration(
                      color: AppColors.borderInput,
                      borderRadius: BorderRadius.circular(99),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Pengaturan Toko & Pajak',
                            style: TextStyle(
                              fontFamily: AppTypography.headingFamily,
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          SizedBox(height: 2),
                          Text(
                            'Tampil di header kasir & otomatis dipakai saat checkout',
                            style: AppTypography.cardCaption,
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: 'Tutup pengaturan toko',
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(Icons.close_rounded),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                const Text(
                  'Nama Toko',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 6),
                TextFormField(
                  key: const Key('settings_store_name_field'),
                  controller: _nameController,
                  textCapitalization: TextCapitalization.words,
                  validator: (value) => (value == null || value.trim().isEmpty)
                      ? 'Nama toko wajib diisi'
                      : null,
                ),
                const SizedBox(height: 12),
                const Text(
                  'Jenis Usaha',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 6),
                DropdownButtonFormField<String>(
                  key: const Key('settings_business_type_dropdown'),
                  initialValue: _businessType,
                  items: StoreProfileModel.businessTypes
                      .map(
                        (type) => DropdownMenuItem(
                          value: type,
                          child: Text(type),
                        ),
                      )
                      .toList(),
                  onChanged: (v) {
                    if (v != null) setState(() => _businessType = v);
                  },
                ),
                const SizedBox(height: 12),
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
                  key: const Key('settings_address_field'),
                  controller: _addressController,
                  decoration: const InputDecoration(
                    hintText: 'Contoh: Jl. Merdeka No. 12',
                  ),
                ),
                const SizedBox(height: 12),
                const Text(
                  'Tarif Pajak Penjualan (%)',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    for (final preset in const [0, 10, 11])
                      Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ChoiceChip(
                          label: Text('$preset%'),
                          selected: _parsedTax == preset,
                          onSelected: (_) {
                            _taxController.text = '$preset';
                            setState(() {});
                          },
                        ),
                      ),
                    Expanded(
                      child: TextFormField(
                        key: const Key('settings_tax_field'),
                        controller: _taxController,
                        keyboardType: TextInputType.number,
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly,
                          LengthLimitingTextInputFormatter(2),
                        ],
                        onChanged: (_) => setState(() {}),
                        decoration: const InputDecoration(suffixText: '%'),
                      ),
                    ),
                  ],
                ),
                if (state.errorMessage != null) ...[
                  const SizedBox(height: 10),
                  Text(
                    state.errorMessage!,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.danger,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
                const SizedBox(height: 18),
                ElevatedButton(
                  key: const Key('settings_save_btn'),
                  onPressed: state.isBusy ? null : _save,
                  child: state.isBusy
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Text('Simpan Pengaturan Toko'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

