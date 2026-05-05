import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import '../providers/order_provider.dart';
import '../providers/distributor_provider.dart';
import '../providers/dashboard_provider.dart';
import '../services/force_update_service.dart';
import '../theme/app_theme.dart';
import 'home_tab.dart';
import 'orders_screen.dart';
import 'distributors_screen.dart';
import 'profile_screen.dart';
import 'approval_screen.dart';
import 'sales_planning_screen.dart';

class MainNavigationScreen extends StatefulWidget {
  const MainNavigationScreen({Key? key}) : super(key: key);

  @override
  State<MainNavigationScreen> createState() => _MainNavigationScreenState();
}

class _MainNavigationScreenState extends State<MainNavigationScreen> {
  int _currentIndex = 0;

  // Keys to force rebuild of screens on tab switch
  Key _ordersKey = UniqueKey();
  Key _distributorsKey = UniqueKey();
  Key _approvalKey = UniqueKey();

  List<Widget> _getScreens(bool canApprove) {
    if (canApprove) {
      return [
        const HomeTab(),
        OrdersScreen(key: _ordersKey),
        // const SalesPlanningScreen(),
        ApprovalScreen(key: _approvalKey),
        DistributorsScreen(key: _distributorsKey),
        const ProfileScreen(),
      ];
    }
    return [
      const HomeTab(),
      OrdersScreen(key: _ordersKey),
      // const SalesPlanningScreen(),
      DistributorsScreen(key: _distributorsKey),
      const ProfileScreen(),
    ];
  }

  @override
  void initState() {
    super.initState();
    _checkForUpdate();
  }

  Future<void> _checkForUpdate() async {
    final updateInfo = await ForceUpdateService.checkForUpdate();
    if (updateInfo != null && mounted) {
      final bool forceUpdate = updateInfo['forceUpdate'] ?? false;
      final bool needsUpdate = updateInfo['needsUpdate'] ?? false;
      if (forceUpdate || needsUpdate) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) {
            ForceUpdateService.showUpdateDialog(context, updateInfo);
          }
        });
      }
    }
  }

  void _onTabTapped(int index) {
    if (index == _currentIndex) {
      // Tapping the same tab again — force refresh by rebuilding the screen
      _refreshTab(index);
    }
    setState(() {
      _currentIndex = index;
    });
    _loadTabData(index);
  }

  void _loadTabData(int index) {
    final authProvider = context.read<AuthProvider>();
    final canApprove = authProvider.user?.canApprove ?? false;

    if (index == 0) {
      // Home tab — refresh dashboard
      context.read<DashboardProvider>().fetchDashboardStats();
      if (authProvider.user != null) {
        context.read<DistributorProvider>().fetchDistributors(authProvider.user!.id);
      }
    } else if (index == 1) {
      // Orders tab — refresh orders
      context.read<OrderProvider>().fetchOrders();
    } else if (canApprove && index == 2) {
      // Approval tab — refresh approvals
      context.read<OrderProvider>().fetchPendingApprovals();
    } else if ((canApprove && index == 3) || (!canApprove && index == 2)) {
      // Distributors tab — refresh distributors
      if (authProvider.user != null) {
        context.read<DistributorProvider>().fetchDistributors(authProvider.user!.id);
      }
    }
  }

  void _refreshTab(int index) {
    setState(() {
      final authProvider = context.read<AuthProvider>();
      final canApprove = authProvider.user?.canApprove ?? false;
      if (index == 1) {
        _ordersKey = UniqueKey();
      } else if (canApprove && index == 2) {
        _approvalKey = UniqueKey();
      } else if ((canApprove && index == 3) || (!canApprove && index == 2)) {
        _distributorsKey = UniqueKey();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<AuthProvider>(
      builder: (context, authProvider, _) {
        final canApprove = authProvider.user?.canApprove ?? false;
        final screens = _getScreens(canApprove);
        
        return Scaffold(
          body: IndexedStack(
            index: _currentIndex,
            children: screens,
          ),
          bottomNavigationBar: _buildBottomNavBar(canApprove),
        );
      },
    );
  }

  Widget _buildBottomNavBar(bool canApprove) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.08),
            blurRadius: 20,
            offset: const Offset(0, -5),
          ),
        ],
      ),
      child: SafeArea(
        child: SizedBox(
          height: 70,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: canApprove
                ? [
                    _buildNavItem(0, Icons.home_rounded, Icons.home_outlined, 'Home'),
                    _buildNavItem(1, Icons.receipt_long_rounded, Icons.receipt_long_outlined, 'Orders'),
                    _buildNavItem(2, Icons.event_note_rounded, Icons.verified_outlined, 'Request'),
                    // _buildNavItem(3, Icons.verified_rounded, Icons.verified_outlined, 'Approve'),
                    _buildNavItem(3, Icons.store_rounded, Icons.store_outlined, 'Dist'),
                    _buildNavItem(4, Icons.person_rounded, Icons.person_outline, 'Profile'),
                  ]
                : [
                    _buildNavItem(0, Icons.home_rounded, Icons.home_outlined, 'Home'),
                    _buildNavItem(1, Icons.receipt_long_rounded, Icons.receipt_long_outlined, 'Orders'),
                    // _buildNavItem(2, Icons.event_note_rounded, Icons.event_note_outlined, 'Visits'),
                    _buildNavItem(2, Icons.store_rounded, Icons.store_outlined, 'Dist'),
                    _buildNavItem(3, Icons.person_rounded, Icons.person_outline, 'Profile'),
                  ],
          ),
        ),
      ),
    );
  }

  Widget _buildNavItem(int index, IconData activeIcon, IconData inactiveIcon, String label) {
    final isActive = _currentIndex == index;
    return GestureDetector(
      onTap: () => _onTabTapped(index),
      behavior: HitTestBehavior.opaque,
      child: SizedBox(
        width: 56,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: isActive ? AppTheme.primaryColor.withOpacity(0.1) : Colors.transparent,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(
                isActive ? activeIcon : inactiveIcon,
                color: isActive ? AppTheme.primaryColor : AppTheme.textSecondary,
                size: 22,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: TextStyle(
                fontSize: 10,
                fontWeight: isActive ? FontWeight.w600 : FontWeight.normal,
                color: isActive ? AppTheme.primaryColor : AppTheme.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
