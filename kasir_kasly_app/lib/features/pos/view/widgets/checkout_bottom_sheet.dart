import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../data/models/transaction_model.dart';
import '../../viewmodel/pos_view_model.dart';

class CheckoutBottomSheet extends ConsumerStatefulWidget {
  const CheckoutBottomSheet({super.key});

  @override
  ConsumerState<CheckoutBottomSheet> createState() =>
      _CheckoutBottomSheetState();
}

class _CheckoutBottomSheetState extends ConsumerState<CheckoutBottomSheet> {
  late final TextEditingController _customerController;
  late final TextEditingController _discountController;
  late final TextEditingController _cashReceivedController;

  @override
  void initState() {
    super.initState();
    final initial = ref.read(posViewModelProvider);
    _customerController = TextEditingController(text: initial.customerName);
    _discountController = TextEditingController(
      text: initial.discount > 0 ? '${initial.discount}' : '',
    );
    _cashReceivedController = TextEditingController(
      text: initial.cashReceived != null ? '${initial.cashReceived}' : '',
    );
  }

  @override
  void dispose() {
    _customerController.dispose();
    _discountController.dispose();
    _cashReceivedController.dispose();
    super.dispose();
  }

  void _applyCashPreset(int amount) {
    _cashReceivedController.text = '$amount';
    _cashReceivedController.selection = TextSelection.collapsed(
      offset: _cashReceivedController.text.length,
    );
    ref.read(posViewModelProvider.notifier).setCashReceived(amount);
  }

  Future<void> _submitCheckout() async {
    final before = ref.read(posViewModelProvider);
    final change = before.paymentMethod == PaymentMethod.cash
        ? before.cashChange
        : 0;
    final tx = await ref.read(posViewModelProvider.notifier).checkout();
    if (!mounted) return;
    if (tx != null) {
      Navigator.of(context).pop();
      final message = change > 0
          ? 'Transaksi ${tx.receiptCode} tersimpan · Kembalian ${CurrencyFormatter.formatRupiah(change)}'
          : 'Transaksi ${tx.receiptCode} tersimpan (${CurrencyFormatter.formatRupiah(tx.total)})';
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(message),
            backgroundColor: AppColors.success,
            behavior: SnackBarBehavior.floating,
          ),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(posViewModelProvider);
    final vm = ref.read(posViewModelProvider.notifier);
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
        child: Padding(
          padding: EdgeInsets.fromLTRB(16, 10, 16, 16 + bottomInset),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 44,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.borderInput,
                  borderRadius: BorderRadius.circular(99),
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  const Text(
                    'Keranjang & Checkout',
                    style: TextStyle(
                      fontFamily: AppTypography.headingFamily,
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.kpiBlueBg,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      '${state.totalCartItems} item',
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: AppColors.primary,
                      ),
                    ),
                  ),
                  const Spacer(),
                  IconButton(
                    tooltip: 'Tutup keranjang',
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
              if (state.cartItems.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 36),
                  child: Column(
                    children: [
                      Icon(
                        Icons.shopping_bag_outlined,
                        size: 44,
                        color: AppColors.textMuted,
                      ),
                      SizedBox(height: 10),
                      Text(
                        'Keranjang masih kosong. Pilih menu dari kasir dulu.',
                        style: AppTypography.body,
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                )
              else
                Flexible(
                  child: SingleChildScrollView(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        ...state.cartItems.map(
                          (item) => Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: _CartItemRow(
                              item: item,
                              onDecrement: () =>
                                  vm.decrementFromCart(item.product.id),
                              onIncrement: () => vm.addToCart(item.product),
                              onRemove: () =>
                                  vm.removeFromCart(item.product.id),
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    'Nama Pelanggan',
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w500,
                                      color: AppColors.textSecondary,
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  TextField(
                                    key: const Key('checkout_customer_field'),
                                    controller: _customerController,
                                    onChanged: vm.setCustomerName,
                                    decoration: const InputDecoration(
                                      hintText: 'Pelanggan Umum',
                                    ),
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
                                    'Diskon (Rp)',
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w500,
                                      color: AppColors.textSecondary,
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  TextField(
                                    key: const Key('checkout_discount_field'),
                                    controller: _discountController,
                                    keyboardType: TextInputType.number,
                                    inputFormatters: [
                                      FilteringTextInputFormatter.digitsOnly,
                                    ],
                                    onChanged: (raw) => vm.setDiscount(
                                      int.tryParse(raw) ?? 0,
                                    ),
                                    decoration: const InputDecoration(
                                      hintText: '0',
                                      prefixText: 'Rp ',
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        const Text(
                          'Metode Pembayaran',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                            color: AppColors.textSecondary,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Row(
                          children: PaymentMethod.values.map((method) {
                            final selected = state.paymentMethod == method;
                            final isCash = method == PaymentMethod.cash;
                            final accent = isCash
                                ? AppColors.success
                                : const Color(0xFF7C3AED);
                            final bg = isCash
                                ? AppColors.kpiMintBg
                                : AppColors.kpiLavenderBg;
                            return Expanded(
                              child: Padding(
                                padding: EdgeInsets.only(
                                  right: isCash ? 5 : 0,
                                  left: isCash ? 0 : 5,
                                ),
                                child: Material(
                                  color: selected ? bg : AppColors.card,
                                  borderRadius: BorderRadius.circular(12),
                                  child: InkWell(
                                    key: Key('payment_${method.code}'),
                                    borderRadius: BorderRadius.circular(12),
                                    onTap: () {
                                      if (method == PaymentMethod.ewallet) {
                                        _cashReceivedController.clear();
                                      }
                                      vm.setPaymentMethod(method);
                                    },
                                    child: Container(
                                      height: 48,
                                      alignment: Alignment.center,
                                      decoration: BoxDecoration(
                                        borderRadius: BorderRadius.circular(12),
                                        border: Border.all(
                                          color: selected
                                              ? accent
                                              : AppColors.borderSubtle,
                                          width: selected ? 1.5 : 1,
                                        ),
                                      ),
                                      child: Text(
                                        method.label,
                                        style: TextStyle(
                                          fontSize: 13,
                                          fontWeight: selected
                                              ? FontWeight.w700
                                              : FontWeight.w600,
                                          color: selected
                                              ? accent
                                              : AppColors.textSecondary,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            );
                          }).toList(),
                        ),
                        const SizedBox(height: 14),
                        Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: AppColors.canvas,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: AppColors.borderSubtle),
                          ),
                          child: Column(
                            children: [
                              _SummaryLine(
                                label: 'Subtotal',
                                value: CurrencyFormatter.formatRupiah(
                                  state.subtotal,
                                ),
                              ),
                              const SizedBox(height: 6),
                              _SummaryLine(
                                label: 'Diskon',
                                value: CurrencyFormatter.formatRupiah(
                                  -state.effectiveDiscount,
                                ),
                                valueColor: AppColors.danger,
                              ),
                              const SizedBox(height: 6),
                              _SummaryLine(
                                label: 'Pajak (${state.taxRatePercent}%)',
                                value: CurrencyFormatter.formatRupiah(
                                  state.tax,
                                ),
                              ),
                              const Padding(
                                padding: EdgeInsets.symmetric(vertical: 10),
                                child: Divider(
                                  height: 1,
                                  color: AppColors.borderSubtle,
                                ),
                              ),
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  const Text(
                                    'Total Bayar',
                                    style: TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.textPrimary,
                                    ),
                                  ),
                                  Text(
                                    CurrencyFormatter.formatRupiah(state.total),
                                    style: const TextStyle(
                                      fontFamily: AppTypography.headingFamily,
                                      fontSize: 18,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.primary,
                                      fontFeatures: AppTypography.tabular,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        if (state.paymentMethod == PaymentMethod.cash) ...[
                          const SizedBox(height: 14),
                          _CashPaymentSection(
                            controller: _cashReceivedController,
                            state: state,
                            onChanged: (raw) => vm.setCashReceived(
                              raw.trim().isEmpty ? null : int.tryParse(raw),
                            ),
                            onPresetTap: _applyCashPreset,
                          ),
                        ],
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
                        const SizedBox(height: 14),
                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton(
                            key: const Key('checkout_submit_btn'),
                            onPressed:
                                (state.isSubmitting || state.isCashInsufficient)
                                    ? null
                                    : _submitCheckout,
                            child: state.isSubmitting
                                ? const SizedBox(
                                    width: 20,
                                    height: 20,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: Colors.white,
                                    ),
                                  )
                                : const Text('Bayar & Simpan'),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CartItemRow extends StatelessWidget {
  const _CartItemRow({
    required this.item,
    required this.onDecrement,
    required this.onIncrement,
    required this.onRemove,
  });

  final CartItem item;
  final VoidCallback onDecrement;
  final VoidCallback onIncrement;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.canvas,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.borderSubtle),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.product.name,
                  style: AppTypography.cardTitle.copyWith(fontSize: 13),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 2),
                Text(
                  '${CurrencyFormatter.formatRupiah(item.lineSubtotal)} (${CurrencyFormatter.formatRupiah(item.product.sellPrice)}/pcs)',
                  style: AppTypography.cardPrice.copyWith(fontSize: 12),
                ),
              ],
            ),
          ),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              _StepperButton(
                icon: Icons.remove_rounded,
                background: const Color(0xFFE2E8F0),
                foreground: AppColors.textSecondary,
                onTap: onDecrement,
              ),
              SizedBox(
                width: 28,
                child: Text(
                  '${item.qty}',
                  textAlign: TextAlign.center,
                  style: AppTypography.priceTabular.copyWith(fontSize: 13),
                ),
              ),
              _StepperButton(
                icon: Icons.add_rounded,
                background: AppColors.primary,
                foreground: Colors.white,
                onTap: onIncrement,
              ),
              IconButton(
                tooltip: 'Hapus item',
                onPressed: onRemove,
                visualDensity: VisualDensity.compact,
                icon: const Icon(
                  Icons.delete_outline_rounded,
                  size: 18,
                  color: AppColors.danger,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _StepperButton extends StatelessWidget {
  const _StepperButton({
    required this.icon,
    required this.background,
    required this.foreground,
    required this.onTap,
  });

  final IconData icon;
  final Color background;
  final Color foreground;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: background,
      borderRadius: BorderRadius.circular(8),
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: onTap,
        child: SizedBox(
          width: 32,
          height: 32,
          child: Icon(icon, size: 16, color: foreground),
        ),
      ),
    );
  }
}

class _CashPaymentSection extends StatelessWidget {
  const _CashPaymentSection({
    required this.controller,
    required this.state,
    required this.onChanged,
    required this.onPresetTap,
  });

  final TextEditingController controller;
  final PosState state;
  final ValueChanged<String> onChanged;
  final ValueChanged<int> onPresetTap;

  @override
  Widget build(BuildContext context) {
    final hasInput = state.cashReceived != null;
    final insufficient = state.isCashInsufficient;
    final statusBg = insufficient
        ? const Color(0xFFFEF2F2)
        : AppColors.kpiMintBg;
    final statusBorder = insufficient
        ? const Color(0xFFFECACA)
        : AppColors.kpiMintBorder;
    final statusColor = insufficient ? AppColors.danger : AppColors.success;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Pembayaran Tunai',
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: AppColors.textSecondary,
          ),
        ),
        const SizedBox(height: 6),
        TextField(
          key: const Key('checkout_cash_received_field'),
          controller: controller,
          keyboardType: TextInputType.number,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          onChanged: onChanged,
          decoration: const InputDecoration(
            hintText: 'Uang pas',
            prefixText: 'Rp ',
          ),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            _CashPresetChip(
              key: const Key('cash_preset_exact'),
              label: 'Uang Pas',
              selected: state.cashReceived == state.total,
              onTap: () => onPresetTap(state.total),
            ),
            for (final amount in const [20000, 50000, 100000])
              _CashPresetChip(
                key: Key('cash_preset_$amount'),
                label: CurrencyFormatter.formatRupiah(amount),
                selected: state.cashReceived == amount,
                onTap: () => onPresetTap(amount),
              ),
          ],
        ),
        if (hasInput) ...[
          const SizedBox(height: 10),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: statusBg,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: statusBorder),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  insufficient ? 'Uang kurang' : 'Kembalian',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: statusColor,
                  ),
                ),
                const SizedBox(width: 8),
                Flexible(
                  child: Text(
                    CurrencyFormatter.formatRupiah(
                      insufficient
                          ? state.total - state.cashReceived!
                          : state.cashChange,
                    ),
                    key: const Key('checkout_cash_status_value'),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontFamily: AppTypography.headingFamily,
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: statusColor,
                      fontFeatures: AppTypography.tabular,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

class _CashPresetChip extends StatelessWidget {
  const _CashPresetChip({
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
      color: selected ? AppColors.primary : AppColors.card,
      shape: StadiumBorder(
        side: selected
            ? BorderSide.none
            : const BorderSide(color: AppColors.borderSubtle),
      ),
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 40, minWidth: 48),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: Center(
              widthFactor: 1,
              child: Text(
                label,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  color: selected ? Colors.white : AppColors.textSecondary,
                  fontFeatures: AppTypography.tabular,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SummaryLine extends StatelessWidget {
  const _SummaryLine({
    required this.label,
    required this.value,
    this.valueColor,
  });

  final String label;
  final String value;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 12,
            color: AppColors.textSecondary,
          ),
        ),
        Text(
          value,
          style: TextStyle(
            fontFamily: AppTypography.headingFamily,
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: valueColor ?? AppColors.textPrimary,
            fontFeatures: AppTypography.tabular,
          ),
        ),
      ],
    );
  }
}
