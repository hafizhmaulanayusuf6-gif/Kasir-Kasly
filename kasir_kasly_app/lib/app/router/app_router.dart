import 'package:flutter/material.dart';

import '../../features/navigation/view/kasly_drawer.dart';
import '../../features/navigation/view/mvp2_placeholder_screen.dart';
import '../../features/pos/view/pos_screen.dart';
import '../../features/products/view/manage_products_screen.dart';

enum AppPage { pos, transactions, finance, products }

class KaslyHomeShell extends StatefulWidget {
  const KaslyHomeShell({super.key, this.initialPage = AppPage.pos});

  final AppPage initialPage;

  @override
  State<KaslyHomeShell> createState() => _KaslyHomeShellState();
}

class _KaslyHomeShellState extends State<KaslyHomeShell> {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  late AppPage _currentPage = widget.initialPage;

  void _openDrawer() => _scaffoldKey.currentState?.openDrawer();

  void _selectPage(AppPage page) {
    Navigator.of(context).pop();
    if (_currentPage == page) return;
    setState(() => _currentPage = page);
  }

  void _goToPos() => setState(() => _currentPage = AppPage.pos);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      key: _scaffoldKey,
      drawer: KaslyDrawer(
        currentPage: _currentPage,
        onSelectPage: _selectPage,
      ),
      body: switch (_currentPage) {
        AppPage.pos => PosScreen(onOpenDrawer: _openDrawer),
        AppPage.products => ManageProductsScreen(onOpenDrawer: _openDrawer),
        AppPage.transactions => Mvp2PlaceholderScreen(
            title: 'Laporan Transaksi',
            subtitle: 'Lihat semua transaksi penjualan',
            icon: Icons.receipt_long_rounded,
            onOpenDrawer: _openDrawer,
            onBackToPos: _goToPos,
          ),
        AppPage.finance => Mvp2PlaceholderScreen(
            title: 'Laporan Keuangan',
            subtitle: 'Analisis keuangan bisnis Anda',
            icon: Icons.trending_up_rounded,
            onOpenDrawer: _openDrawer,
            onBackToPos: _goToPos,
          ),
      },
    );
  }
}
