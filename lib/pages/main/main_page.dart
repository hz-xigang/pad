import 'package:flutter/material.dart';

import '../home/components/custom_app_bar.dart';
import '../home/home_page.dart';
import '../old_stock_print/old_stock_print_page.dart';
import '../settings/settings_page.dart';

class MainPage extends StatefulWidget {
  const MainPage({super.key});

  @override
  State<MainPage> createState() => _MainPageState();
}

class _MainPageState extends State<MainPage>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _tabController.addListener(_onTabChanged);
  }

  @override
  void dispose() {
    _tabController.removeListener(_onTabChanged);
    _tabController.dispose();
    super.dispose();
  }

  void _onTabChanged() {
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final currentIndex = _tabController.index;

    return Scaffold(
      backgroundColor: const Color(0xFFE8EBF0),
      appBar: const PreferredSize(
        preferredSize: Size.fromHeight(56),
        child: CustomAppBar(),
      ),
      body: IndexedStack(
        index: currentIndex,
        children: [
          HomePage(isActive: currentIndex == 0),
          const OldStockPrintPage(),
          const SettingsPage(),
        ],
      ),
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          border: Border(
            top: BorderSide(
              color: Color(0xFFE4E7ED),
              width: 1,
            ),
          ),
        ),
        child: SafeArea(
          top: false,
          child: SizedBox(
            height: 56,
            child: TabBar(
              controller: _tabController,
              labelColor: const Color(0xFF3D63F0),
              unselectedLabelColor: const Color(0xFF606266),
              labelStyle: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
              unselectedLabelStyle: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w500,
              ),
              indicatorColor: const Color(0xFF3D63F0),
              indicatorWeight: 3,
              dividerColor: Colors.transparent,
              tabs: const [
                Tab(
                  icon: Icon(Icons.print_outlined, size: 20),
                  iconMargin: EdgeInsets.only(bottom: 2),
                  text: '标签打印',
                ),
                Tab(
                  icon: Icon(Icons.inventory_2_outlined, size: 20),
                  iconMargin: EdgeInsets.only(bottom: 2),
                  text: '旧库存打印',
                ),
                Tab(
                  icon: Icon(Icons.settings_outlined, size: 20),
                  iconMargin: EdgeInsets.only(bottom: 2),
                  text: '设置',
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
