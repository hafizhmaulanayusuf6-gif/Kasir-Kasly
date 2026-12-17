import 'package:flutter/material.dart';

import '../../features/finance/view/finance_report_screen.dart';
import '../../features/navigation/view/kasly_drawer.dart';
import '../../features/pos/view/pos_screen.dart';
import '../../features/products/view/manage_products_screen.dart';
import '../../features/transactions/view/transaction_report_screen.dart';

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
        AppPage.transactions =>
          TransactionReportScreen(onOpenDrawer: _openDrawer),
        AppPage.finance => FinanceReportScreen(onOpenDrawer: _openDrawer),
      },
    );
  }
}
