import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../data/models/product_model.dart';
import '../../../onboarding/viewmodel/startup_view_model.dart';
import '../../../pos/viewmodel/pos_view_model.dart';
import '../../viewmodel/product_view_model.dart';

class ProductFormSheet extends ConsumerStatefulWidget {
  const ProductFormSheet({super.key, this.product});

  final ProductModel? product;

  @override
  ConsumerState<ProductFormSheet> createState() => _ProductFormSheetState();
}

class _ProductFormSheetState extends ConsumerState<ProductFormSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _customCategoryController;
  late final TextEditingController _sellPriceController;
  late final TextEditingController _costPriceController;
  late final TextEditingController _stockController;
  late List<String> _presetCategories;
  late String _category;
  bool _useCustomCategory = false;
  bool _saving = false;

  bool get _isEdit => widget.product != null;

  @override
  void initState() {
    super.initState();
    final p = widget.product;
    final profile = ref.read(startupViewModelProvider).profile;
    _presetCategories = profile.isSetupCompleted
        ? profile.defaultCategories
        : ProductModel.categories;
    _nameController = TextEditingController(text: p?.name ?? '');
    _sellPriceController = TextEditingController(
      text: p != null ? '${p.sellPrice}' : '',
    );
    _costPriceController = TextEditingController(
      text: p != null ? '${p.costPrice}' : '',
    );
    _stockController = TextEditingController(
      text: p != null ? '${p.stock}' : '10',
    );

    if (p != null && !_presetCategories.contains(p.category)) {
      _useCustomCategory = true;
      _category = p.category;
      _customCategoryController = TextEditingController(text: p.category);
    } else {
      _category = p?.category ?? _presetCategories.first;
      _customCategoryController = TextEditingController();
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _customCategoryController.dispose();
    _sellPriceController.dispose();
    _costPriceController.dispose();
    _stockController.dispose();
    super.dispose();
  }

  int get _parsedSell => int.tryParse(_sellPriceController.text.trim()) ?? 0;
  int get _parsedCost => int.tryParse(_costPriceController.text.trim()) ?? 0;
  int get _parsedStock => int.tryParse(_stockController.text.trim()) ?? 0;

  void _adjustStock(int delta) {
    final next = (_parsedStock + delta).clamp(0, 999999);
    _stockController.text = '$next';
    setState(() {});
  }

  Future<void> _onSave() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() => _saving = true);

    final resolvedCategory = _useCustomCategory
        ? _customCategoryController.text.trim()
        : _category;
    final ok = await ref.read(productViewModelProvider.notifier).saveProduct(
          existingId: widget.product?.id,
          name: _nameController.text,
          category: resolvedCategory,
          sellPrice: _parsedSell,
          costPrice: _parsedCost,
          stock: _parsedStock,
        );
    if (!mounted) return;
    setState(() => _saving = false);

    if (ok) {
      await ref.read(posViewModelProvider.notifier).loadProducts();
      if (!mounted) return;
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              _isEdit ? 'Menu berhasil diperbarui.' : 'Menu baru ditambahkan.',
            ),
            backgroundColor: AppColors.success,
            behavior: SnackBarBehavior.floating,
          ),
        );
    }
  }

  Future<void> _onDelete() async {
    final product = widget.product;
    if (product == null) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Hapus Menu?'),
        content: Text(
          '"${product.name}" akan disembunyikan dari daftar menu aktif (riwayat transaksi lama tetap aman).',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            style: TextButton.styleFrom(foregroundColor: AppColors.danger),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    setState(() => _saving = true);
    final ok = await ref
        .read(productViewModelProvider.notifier)
        .deleteProduct(product.id);
    if (!mounted) return;
    setState(() => _saving = false);

    if (ok) {
      await ref.read(posViewModelProvider.notifier).loadProducts();
      if (!mounted) return;
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text('"${product.name}" dihapus.'),
            behavior: SnackBarBehavior.floating,
          ),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    final unitProfit = _parsedSell - _parsedCost;
    final margin = _parsedSell > 0 ? (unitProfit / _parsedSell) * 100 : 0.0;
    final positiveProfit = unitProfit >= 0;

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 0.9,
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
              crossAxisAlignment: CrossAxisAlignment.start,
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
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _isEdit ? 'Edit Menu' : 'Tambah Menu Baru',
                            style: const TextStyle(
                              fontFamily: AppTypography.headingFamily,
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 2),
                          const Text(
                            'Atur harga jual, harga modal (HPP), dan stok lokal',
                            style: AppTypography.cardCaption,
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: 'Tutup form',
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(Icons.close_rounded),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                const Text(
                  'Nama Menu',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 6),
                TextFormField(
                  key: const Key('product_name_field'),
                  controller: _nameController,
                  textCapitalization: TextCapitalization.words,
                  decoration: const InputDecoration(
                    hintText: 'Contoh: Es Kopi Susu Gula Aren',
                  ),
                  validator: (value) => (value == null || value.trim().isEmpty)
                      ? 'Nama menu wajib diisi'
                      : null,
                ),
                const SizedBox(height: 12),
                const Text(
                  'Kategori Produk',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    ..._presetCategories.map((cat) {
                      final active = !_useCustomCategory && _category == cat;
                      return Material(
                        color: active ? AppColors.primary : AppColors.card,
                        shape: StadiumBorder(
                          side: active
                              ? BorderSide.none
                              : const BorderSide(
                                  color: AppColors.borderSubtle,
                                ),
                        ),
                        child: InkWell(
                          customBorder: const StadiumBorder(),
                          onTap: () => setState(() {
                            _useCustomCategory = false;
                            _category = cat;
                          }),
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(
                              minHeight: 40,
                              minWidth: 48,
                            ),
                            child: Padding(
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 14),
                              child: Center(
                                widthFactor: 1,
                                child: Text(
                                  cat,
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: active
                                        ? FontWeight.w700
                                        : FontWeight.w500,
                                    color: active
                                        ? Colors.white
                                        : AppColors.textSecondary,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      );
                    }),
                    Material(
                      color:
                          _useCustomCategory ? AppColors.primary : AppColors.card,
                      shape: StadiumBorder(
                        side: _useCustomCategory
                            ? BorderSide.none
                            : const BorderSide(color: AppColors.borderSubtle),
                      ),
                      child: InkWell(
                        key: const Key('product_custom_category_chip'),
                        customBorder: const StadiumBorder(),
                        onTap: () => setState(() => _useCustomCategory = true),
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(
                            minHeight: 40,
                            minWidth: 48,
                          ),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 14),
                            child: Center(
                              widthFactor: 1,
                              child: Text(
                                '+ Kustom',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: _useCustomCategory
                                      ? FontWeight.w700
                                      : FontWeight.w500,
                                  color: _useCustomCategory
                                      ? Colors.white
                                      : AppColors.primary,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                if (_useCustomCategory) ...[
                  const SizedBox(height: 8),
                  TextFormField(
                    key: const Key('product_custom_category_field'),
                    controller: _customCategoryController,
                    textCapitalization: TextCapitalization.words,
                    maxLength: 40,
                    decoration: const InputDecoration(
                      hintText: 'Contoh: Elektronik, Buku, Aksesoris',
                      counterText: '',
                    ),
                    validator: (value) {
                      if (!_useCustomCategory) return null;
                      return (value == null || value.trim().isEmpty)
                          ? 'Nama kategori wajib diisi'
                          : null;
                    },
                  ),
                ],
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Harga Jual (Rp)',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                              color: AppColors.textSecondary,
                            ),
                          ),
                          const SizedBox(height: 6),
                          TextFormField(
                            key: const Key('product_sell_price_field'),
                            controller: _sellPriceController,
                            keyboardType: TextInputType.number,
                            inputFormatters: [
                              FilteringTextInputFormatter.digitsOnly,
                            ],
                            onChanged: (_) => setState(() {}),
                            decoration: const InputDecoration(
                              prefixText: 'Rp ',
                              hintText: '18000',
                            ),
                            validator: (value) =>
                                (int.tryParse(value ?? '') ?? -1) < 0
                                    ? 'Isi angka valid'
                                    : null,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Harga Modal / HPP',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                              color: AppColors.textSecondary,
                            ),
                          ),
                          const SizedBox(height: 6),
                          TextFormField(
                            key: const Key('product_cost_price_field'),
                            controller: _costPriceController,
                            keyboardType: TextInputType.number,
                            inputFormatters: [
                              FilteringTextInputFormatter.digitsOnly,
                            ],
                            onChanged: (_) => setState(() {}),
                            decoration: const InputDecoration(
                              prefixText: 'Rp ',
                              hintText: '8500',
                            ),
                            validator: (value) =>
                                (int.tryParse(value ?? '') ?? -1) < 0
                                    ? 'Isi angka valid'
                                    : null,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    color: positiveProfit
                        ? AppColors.kpiMintBg
                        : const Color(0xFFFEF2F2),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: positiveProfit
                          ? AppColors.kpiMintBorder
                          : const Color(0xFFFECACA),
                    ),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Estimasi Profit / Unit',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: positiveProfit
                                  ? const Color(0xFF15803D)
                                  : AppColors.danger,
                            ),
                          ),
                          Text(
                            'Margin kotor ${margin.toStringAsFixed(1)}%',
                            style: TextStyle(
                              fontSize: 11,
                              color: positiveProfit
                                  ? AppColors.success
                                  : AppColors.danger,
                            ),
                          ),
                        ],
                      ),
                      Text(
                        CurrencyFormatter.formatRupiah(
                          unitProfit,
                          withSign: true,
                        ),
                        style: TextStyle(
                          fontFamily: AppTypography.headingFamily,
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: positiveProfit
                              ? AppColors.success
                              : AppColors.danger,
                          fontFeatures: AppTypography.tabular,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                const Text(
                  'Stok Tersedia (Pcs)',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        key: const Key('product_stock_field'),
                        controller: _stockController,
                        keyboardType: TextInputType.number,
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly,
                        ],
                        onChanged: (_) => setState(() {}),
                        decoration: const InputDecoration(
                          suffixText: 'Pcs',
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    SizedBox(
                      width: 48,
                      height: 48,
                      child: OutlinedButton(
                        onPressed: () => _adjustStock(-1),
                        style: OutlinedButton.styleFrom(
                          padding: EdgeInsets.zero,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: const Icon(Icons.remove_rounded),
                      ),
                    ),
                    const SizedBox(width: 8),
                    SizedBox(
                      width: 48,
                      height: 48,
                      child: ElevatedButton(
                        onPressed: () => _adjustStock(1),
                        style: ElevatedButton.styleFrom(
                          padding: EdgeInsets.zero,
                          minimumSize: const Size(48, 48),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: const Icon(Icons.add_rounded),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                Row(
                  children: [
                    if (_isEdit) ...[
                      SizedBox(
                        height: 50,
                        child: OutlinedButton.icon(
                          key: const Key('product_delete_btn'),
                          onPressed: _saving ? null : _onDelete,
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppColors.danger,
                            side: const BorderSide(color: Color(0xFFFECACA)),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          icon: const Icon(Icons.delete_outline_rounded),
                          label: const Text('Hapus'),
                        ),
                      ),
                      const SizedBox(width: 10),
                    ],
                    Expanded(
                      child: ElevatedButton(
                        key: const Key('product_save_btn'),
                        onPressed: _saving ? null : _onSave,
                        child: _saving
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : Text(_isEdit ? 'Simpan Perubahan' : 'Simpan Menu'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
