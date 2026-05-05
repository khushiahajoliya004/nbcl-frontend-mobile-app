import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../providers/order_provider.dart';
import '../providers/distributor_provider.dart';
import '../providers/auth_provider.dart';
import '../models/order_model.dart';
import '../models/distributor_model.dart';
import '../theme/app_theme.dart';
import 'create_order_screen.dart';

class OrdersScreen extends StatefulWidget {
  final bool isTab;

  const OrdersScreen({Key? key, this.isTab = true}) : super(key: key);

  @override
  State<OrdersScreen> createState() => _OrdersScreenState();
}

class _OrdersScreenState extends State<OrdersScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  String _statusFilter = 'PENDING';
  late DateTime _dateFrom;
  late DateTime _dateTo;

  @override
  void initState() {
    super.initState();
    // Default date range: 1 week
    _dateTo = DateTime.now();
    _dateFrom = _dateTo.subtract(const Duration(days: 7));

    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );
    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeOut),
    );
    _animationController.forward();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadOrders();
      _loadDistributors();
    });
  }

  Future<void> _loadOrders() async {
    await context.read<OrderProvider>().fetchOrders(
          dateFrom: _dateFrom,
          dateTo: _dateTo,
        );
  }

  void _loadDistributors() {
    final authProvider = context.read<AuthProvider>();
    if (authProvider.user != null) {
      context
          .read<DistributorProvider>()
          .fetchDistributors(authProvider.user!.id);
    }
  }

  @override
  void dispose() {
    _animationController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      floatingActionButton: _buildCreateOrderFAB(),
      body: SafeArea(
        child: FadeTransition(
          opacity: _fadeAnimation,
          child: Column(
            children: [
              _buildHeader(),
              _buildSearchAndFilter(),
              Expanded(child: _buildOrdersList()),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCreateOrderFAB() {
    return FloatingActionButton.extended(
      onPressed: _showDistributorSelectionDialog,
      backgroundColor: const Color(0xFF6366F1),
      icon: const Icon(Icons.add_rounded, color: Colors.white),
      label: const Text(
        'Create Order',
        style: TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  void _showDistributorSelectionDialog() {
    final distributorProvider = context.read<DistributorProvider>();
    final searchController = TextEditingController();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => StatefulBuilder(
        builder: (context, setModalState) {
          final distributors = distributorProvider.distributors;
          final searchQuery = searchController.text.toLowerCase();

          final filteredDistributors = searchQuery.isEmpty
              ? distributors
              : distributors
                  .where((d) =>
                      d.name.toLowerCase().contains(searchQuery) ||
                      d.code.toLowerCase().contains(searchQuery))
                  .toList();

          return Container(
            height: MediaQuery.of(context).size.height * 0.75,
            decoration: const BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
            ),
            child: Column(
              children: [
                // Handle
                Container(
                  margin: const EdgeInsets.only(top: 12),
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppTheme.dividerColor,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                // Header
                Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: const Color(0xFF6366F1).withOpacity(0.1),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Icon(
                              Icons.store_rounded,
                              color: Color(0xFF6366F1),
                              size: 24,
                            ),
                          ),
                          const SizedBox(width: 14),
                          const Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Select Distributor',
                                  style: TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                    color: AppTheme.textPrimary,
                                  ),
                                ),
                                Text(
                                  'Choose a distributor to create order',
                                  style: TextStyle(
                                    fontSize: 13,
                                    color: AppTheme.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            onPressed: () => Navigator.pop(context),
                            icon: const Icon(Icons.close),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      // Search
                      Container(
                        decoration: BoxDecoration(
                          color: Colors.grey[100],
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: TextField(
                          controller: searchController,
                          onChanged: (value) => setModalState(() {}),
                          decoration: InputDecoration(
                            hintText: 'Search distributor...',
                            hintStyle: TextStyle(color: Colors.grey[500]),
                            prefixIcon:
                                Icon(Icons.search, color: Colors.grey[500]),
                            border: InputBorder.none,
                            contentPadding: const EdgeInsets.symmetric(
                                horizontal: 16, vertical: 14),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const Divider(height: 1),
                // Distributor List
                Expanded(
                  child: distributorProvider.isLoading
                      ? const Center(child: CircularProgressIndicator())
                      : filteredDistributors.isEmpty
                          ? Center(
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(Icons.store_outlined,
                                      size: 48, color: Colors.grey[400]),
                                  const SizedBox(height: 12),
                                  Text(
                                    searchQuery.isEmpty
                                        ? 'No distributors assigned'
                                        : 'No distributors found',
                                    style: TextStyle(color: Colors.grey[600]),
                                  ),
                                ],
                              ),
                            )
                          : ListView.builder(
                              padding: const EdgeInsets.symmetric(vertical: 8),
                              itemCount: filteredDistributors.length,
                              itemBuilder: (context, index) {
                                final distributor = filteredDistributors[index];
                                return _buildDistributorTile(distributor);
                              },
                            ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildDistributorTile(Distributor distributor) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () {
          Navigator.pop(context); // Close bottom sheet
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => CreateOrderScreen(distributor: distributor),
            ),
          ).then((_) => _loadOrders()); // Refresh orders after returning
        },
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          child: Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      const Color(0xFF6366F1).withOpacity(0.8),
                      const Color(0xFF8B5CF6).withOpacity(0.8),
                    ],
                  ),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Center(
                  child: Text(
                    distributor.name.isNotEmpty
                        ? distributor.name[0].toUpperCase()
                        : 'D',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      distributor.name,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: AppTheme.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Row(
                      children: [
                        Text(
                          distributor.code,
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.grey[600],
                          ),
                        ),
                        if (distributor.category != null) ...[
                          Container(
                            margin: const EdgeInsets.symmetric(horizontal: 8),
                            width: 4,
                            height: 4,
                            decoration: BoxDecoration(
                              color: Colors.grey[400],
                              shape: BoxShape.circle,
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 2),
                            decoration: BoxDecoration(
                              color: const Color(0xFF10B981).withOpacity(0.1),
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Text(
                              distributor.category!.name,
                              style: const TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w600,
                                color: Color(0xFF10B981),
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
              const Icon(
                Icons.arrow_forward_ios,
                size: 16,
                color: AppTheme.textLight,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      padding: const EdgeInsets.all(20),
      child: Row(
        children: [
          if (!widget.isTab)
            GestureDetector(
              onTap: () => Navigator.pop(context),
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: AppTheme.cardShadow,
                ),
                child: const Icon(
                  Icons.arrow_back_ios_new,
                  color: AppTheme.textPrimary,
                  size: 20,
                ),
              ),
            ),
          if (!widget.isTab) const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'My Orders',
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: AppTheme.textPrimary,
                  ),
                ),
                Consumer<OrderProvider>(
                  builder: (context, provider, _) {
                    return Text(
                      '${provider.orders.length} orders',
                      style: TextStyle(
                        fontSize: 14,
                        color: AppTheme.textSecondary,
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
          GestureDetector(
            onTap: _loadOrders,
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF667EEA), Color(0xFF764BA2)],
                ),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(
                Icons.refresh,
                color: Colors.white,
                size: 24,
              ),
            ),
          ),
          const SizedBox(width: 10),
          GestureDetector(
            onTap: _showDateFilterPopup,
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppTheme.primaryColor.withOpacity(0.1),
                borderRadius: BorderRadius.circular(12),
                border:
                    Border.all(color: AppTheme.primaryColor.withOpacity(0.3)),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.calendar_today,
                      size: 18, color: AppTheme.primaryColor),
                  const SizedBox(width: 6),
                  Text(
                    '${DateFormat('dd/MM').format(_dateFrom)} - ${DateFormat('dd/MM').format(_dateTo)}',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AppTheme.primaryColor,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSearchAndFilter() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Column(
        children: [
          // Search Bar
          Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              boxShadow: AppTheme.cardShadow,
            ),
            child: TextField(
              controller: _searchController,
              onChanged: (value) {
                setState(() {
                  _searchQuery = value.toLowerCase();
                });
              },
              decoration: InputDecoration(
                hintText: 'Search by order no, distributor...',
                hintStyle: TextStyle(color: AppTheme.textLight),
                prefixIcon: Container(
                  margin: const EdgeInsets.all(12),
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: AppTheme.primaryColor.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(
                    Icons.search,
                    color: AppTheme.primaryColor,
                    size: 20,
                  ),
                ),
                suffixIcon: _searchQuery.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear,
                            color: AppTheme.textSecondary),
                        onPressed: () {
                          _searchController.clear();
                          setState(() {
                            _searchQuery = '';
                          });
                        },
                      )
                    : null,
                border: InputBorder.none,
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
              ),
            ),
          ),
          const SizedBox(height: 12),
          // Status Filter Tabs
          Row(
            children: [
              _buildFilterChip('PENDING', 'Pending'),
              _buildFilterChip('APPROVED', 'Approved'),
              _buildFilterChip('COMPLETED', 'Completed'),
              _buildFilterChip('REJECTED', 'Rejected'),
            ],
          ),
        ],
      ),
    );
  }

  void _showDateFilterPopup() {
    DateTime tempFrom = _dateFrom;
    DateTime tempTo = _dateTo;

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) {
          return Container(
            padding: const EdgeInsets.all(24),
            decoration: const BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Handle
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: AppTheme.dividerColor,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                const Text(
                  'Filter by Date',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: AppTheme.textPrimary,
                  ),
                ),
                const SizedBox(height: 20),
                // Quick Filters
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      _buildQuickDateChip('Today', () {
                        final now = DateTime.now();
                        setModalState(() {
                          tempFrom = now;
                          tempTo = now;
                        });
                      }),
                      _buildQuickDateChip('This Week', () {
                        final now = DateTime.now();
                        setModalState(() {
                          tempFrom =
                              now.subtract(Duration(days: now.weekday - 1));
                          tempTo = now;
                        });
                      }),
                      _buildQuickDateChip('Last 7 Days', () {
                        final now = DateTime.now();
                        setModalState(() {
                          tempFrom = now.subtract(const Duration(days: 7));
                          tempTo = now;
                        });
                      }),
                      _buildQuickDateChip('This Month', () {
                        final now = DateTime.now();
                        setModalState(() {
                          tempFrom = DateTime(now.year, now.month, 1);
                          tempTo = now;
                        });
                      }),
                      _buildQuickDateChip('Last 30 Days', () {
                        final now = DateTime.now();
                        setModalState(() {
                          tempFrom = now.subtract(const Duration(days: 30));
                          tempTo = now;
                        });
                      }),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                // From / To Date Pickers
                Row(
                  children: [
                    Expanded(
                      child: GestureDetector(
                        onTap: () async {
                          final picked = await showDatePicker(
                            context: ctx,
                            initialDate: tempFrom,
                            firstDate: DateTime(2020),
                            lastDate:
                                DateTime.now().add(const Duration(days: 1)),
                            builder: (context, child) => Theme(
                              data: Theme.of(context).copyWith(
                                colorScheme: const ColorScheme.light(
                                    primary: AppTheme.primaryColor),
                              ),
                              child: child!,
                            ),
                          );
                          if (picked != null) {
                            setModalState(() => tempFrom = picked);
                          }
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 14, vertical: 14),
                          decoration: BoxDecoration(
                            color: Colors.grey[100],
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: Colors.grey[300]!),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'From',
                                style: TextStyle(
                                    fontSize: 11,
                                    color: AppTheme.textSecondary),
                              ),
                              const SizedBox(height: 4),
                              Row(
                                children: [
                                  const Icon(Icons.calendar_today,
                                      size: 14, color: AppTheme.primaryColor),
                                  const SizedBox(width: 6),
                                  Text(
                                    DateFormat('dd MMM yyyy').format(tempFrom),
                                    style: const TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w600,
                                      color: AppTheme.textPrimary,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 10),
                      child: Icon(Icons.arrow_forward,
                          size: 18, color: AppTheme.textSecondary),
                    ),
                    Expanded(
                      child: GestureDetector(
                        onTap: () async {
                          final picked = await showDatePicker(
                            context: ctx,
                            initialDate: tempTo,
                            firstDate: DateTime(2020),
                            lastDate:
                                DateTime.now().add(const Duration(days: 1)),
                            builder: (context, child) => Theme(
                              data: Theme.of(context).copyWith(
                                colorScheme: const ColorScheme.light(
                                    primary: AppTheme.primaryColor),
                              ),
                              child: child!,
                            ),
                          );
                          if (picked != null) {
                            setModalState(() => tempTo = picked);
                          }
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 14, vertical: 14),
                          decoration: BoxDecoration(
                            color: Colors.grey[100],
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: Colors.grey[300]!),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'To',
                                style: TextStyle(
                                    fontSize: 11,
                                    color: AppTheme.textSecondary),
                              ),
                              const SizedBox(height: 4),
                              Row(
                                children: [
                                  const Icon(Icons.calendar_today,
                                      size: 14, color: AppTheme.primaryColor),
                                  const SizedBox(width: 6),
                                  Text(
                                    DateFormat('dd MMM yyyy').format(tempTo),
                                    style: const TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w600,
                                      color: AppTheme.textPrimary,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                // Apply Button
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () {
                      Navigator.pop(ctx);
                      setState(() {
                        _dateFrom = tempFrom;
                        _dateTo = tempTo;
                      });
                      _loadOrders();
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.primaryColor,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: const Text(
                      'Apply Filter',
                      style:
                          TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildQuickDateChip(String label, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(right: 8),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: AppTheme.primaryColor.withOpacity(0.1),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppTheme.primaryColor.withOpacity(0.3)),
        ),
        child: Text(
          label,
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: AppTheme.primaryColor,
          ),
        ),
      ),
    );
  }

  Widget _buildFilterChip(String value, String label) {
    final isSelected = _statusFilter == value;
    return Expanded(
      child: GestureDetector(
        onTap: () {
          setState(() {
            _statusFilter = value;
          });
        },
        child: Container(
          margin: const EdgeInsets.only(right: 6),
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
          decoration: BoxDecoration(
            color: isSelected ? AppTheme.primaryColor : Colors.white,
            borderRadius: BorderRadius.circular(20),
            boxShadow: isSelected ? null : AppTheme.cardShadow,
          ),
          child: Center(
            child: Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: isSelected ? Colors.white : AppTheme.textSecondary,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildOrdersList() {
    return Consumer<OrderProvider>(
      builder: (context, orderProvider, _) {
        // Only show full loading spinner on initial load (no existing data)
        if (orderProvider.isLoadingOrders && orderProvider.orders.isEmpty) {
          return const Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                CircularProgressIndicator(
                  valueColor:
                      AlwaysStoppedAnimation<Color>(AppTheme.primaryColor),
                ),
                SizedBox(height: 16),
                Text('Loading orders...'),
              ],
            ),
          );
        }

        if (orderProvider.error != null) {
          return RefreshIndicator(
            onRefresh: () async => _loadOrders(),
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              child: SizedBox(
                height: MediaQuery.of(context).size.height * 0.5,
                child: Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.error_outline,
                          size: 64, color: AppTheme.errorColor),
                      const SizedBox(height: 16),
                      Text(orderProvider.error!),
                      const SizedBox(height: 16),
                      ElevatedButton(
                        onPressed: _loadOrders,
                        child: const Text('Retry'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        }

        if (orderProvider.orders.isEmpty) {
          return _buildEmptyState();
        }

        // Filter orders
        var filteredOrders = orderProvider.orders.where((order) {
          // Status filter
          if (_statusFilter == 'PENDING') {
            // Pending = only PENDING status
            if (order.status != 'PENDING') {
              return false;
            }
          } else if (_statusFilter == 'APPROVED') {
            // Approved = all approval statuses (not PENDING, not At Plant, not Completed, not Rejected)
            if (order.status == 'PENDING' ||
                order.status == 'SUBMITTED_TO_PLANT' ||
                order.status == 'COMPLETED' ||
                order.status == 'REJECTED') {
              return false;
            }
          } else if (_statusFilter == 'COMPLETED') {
            // Completed = At Plant (SUBMITTED_TO_PLANT)
            if (order.status != 'SUBMITTED_TO_PLANT' &&
                order.status != 'COMPLETED') {
              return false;
            }
          } else if (_statusFilter == 'REJECTED') {
            if (order.status != 'REJECTED') {
              return false;
            }
          }
          // ALL = show everything

          // Search filter
          if (_searchQuery.isNotEmpty) {
            final searchLower = _searchQuery.toLowerCase();
            return (order.orderNo?.toLowerCase().contains(searchLower) ??
                    false) ||
                (order.distributorName?.toLowerCase().contains(searchLower) ??
                    false) ||
                (order.distributorCode?.toLowerCase().contains(searchLower) ??
                    false);
          }
          return true;
        }).toList();

        if (filteredOrders.isEmpty) {
          return _buildNoResultsState();
        }

        return RefreshIndicator(
          onRefresh: () async => _loadOrders(),
          child: ListView.builder(
            padding: const EdgeInsets.all(20),
            itemCount: filteredOrders.length,
            itemBuilder: (context, index) {
              final order = filteredOrders[index];
              return TweenAnimationBuilder<double>(
                tween: Tween(begin: 0.0, end: 1.0),
                duration: Duration(milliseconds: 300 + (index * 50)),
                builder: (context, value, child) {
                  return Transform.translate(
                    offset: Offset(0, 20 * (1 - value)),
                    child: Opacity(
                      opacity: value,
                      child: child,
                    ),
                  );
                },
                child: _buildOrderCard(order),
              );
            },
          ),
        );
      },
    );
  }

  Widget _buildEmptyState() {
    return RefreshIndicator(
      onRefresh: () async => _loadOrders(),
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        child: SizedBox(
          height: MediaQuery.of(context).size.height * 0.5,
          child: Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: AppTheme.primaryColor.withOpacity(0.1),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.receipt_long_outlined,
                    size: 64,
                    color: AppTheme.primaryColor.withOpacity(0.5),
                  ),
                ),
                const SizedBox(height: 24),
                const Text(
                  'No Orders Yet',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: AppTheme.textPrimary,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Your orders will appear here',
                  style: TextStyle(
                    fontSize: 14,
                    color: AppTheme.textSecondary,
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  'Pull down to refresh',
                  style: TextStyle(
                    fontSize: 12,
                    color: AppTheme.textLight,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildNoResultsState() {
    return RefreshIndicator(
      onRefresh: () async => _loadOrders(),
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        child: SizedBox(
          height: MediaQuery.of(context).size.height * 0.5,
          child: Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: AppTheme.warningColor.withOpacity(0.1),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.search_off,
                    size: 64,
                    color: AppTheme.warningColor.withOpacity(0.5),
                  ),
                ),
                const SizedBox(height: 24),
                const Text(
                  'No Results Found',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: AppTheme.textPrimary,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Try a different search or filter',
                  style: TextStyle(
                    fontSize: 14,
                    color: AppTheme.textSecondary,
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  'Pull down to refresh',
                  style: TextStyle(
                    fontSize: 12,
                    color: AppTheme.textLight,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildOrderCard(SalesOrder order) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: AppTheme.cardShadow,
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () => _showOrderDetails(order),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header Row - Order No, Date and Status
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Order Icon
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [Color(0xFF667EEA), Color(0xFF764BA2)],
                        ),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Center(
                        child: Icon(
                          Icons.receipt_long,
                          color: Colors.white,
                          size: 22,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    // Order No and Date
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            order.orderNo ?? 'N/A',
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.bold,
                              color: AppTheme.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            order.createdAt != null
                                ? DateFormat('dd MMM yyyy hh:mm a').format(
                                    DateTime.parse(order.createdAt!.toString())
                                        .toLocal())
                                : 'N/A',
                            style: TextStyle(
                              fontSize: 11,
                              color: AppTheme.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    // Status Badge - Compact
                    _buildStatusBadge(order.status),
                  ],
                ),
                const SizedBox(height: 12),
                // Divider
                Container(height: 1, color: AppTheme.dividerColor),
                const SizedBox(height: 12),
                // Distributor and Items Row
                Row(
                  children: [
                    Expanded(
                      flex: 3,
                      child: _buildInfoItem(
                        Icons.store_outlined,
                        'Distributor',
                        order.distributorName ?? 'N/A',
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      flex: 2,
                      child: _buildInfoItem(
                        Icons.inventory_2_outlined,
                        'Items',
                        '${order.items.length} products',
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                // Total Amount - Compact
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  decoration: BoxDecoration(
                    color: AppTheme.successColor.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Total Amount',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: AppTheme.textPrimary,
                        ),
                      ),
                      Row(
                        children: [
                          const Icon(Icons.currency_rupee,
                              size: 18, color: AppTheme.successColor),
                          Text(
                            order.totalAmount.toStringAsFixed(2),
                            style: const TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.bold,
                              color: AppTheme.successColor,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                // Modify / Reject buttons — only for PENDING orders
                if (order.status == 'PENDING') ...[
                  const SizedBox(height: 10),
                  Container(height: 1, color: AppTheme.dividerColor),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () => _modifyOrder(order),
                          icon: const Icon(Icons.edit_outlined, size: 16),
                          label: const Text('Modify'),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: const Color(0xFF6366F1),
                            side: const BorderSide(color: Color(0xFF6366F1)),
                            padding: const EdgeInsets.symmetric(vertical: 8),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                            textStyle: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () => _rejectOrder(order),
                          icon: const Icon(Icons.cancel_outlined, size: 16),
                          label: const Text('Reject'),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppTheme.errorColor,
                            side: BorderSide(color: AppTheme.errorColor),
                            padding: const EdgeInsets.symmetric(vertical: 8),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                            textStyle: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _rejectOrder(SalesOrder order) {
    final remarkController = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: const Row(
            children: [
              Icon(Icons.cancel_outlined, color: Colors.red),
              SizedBox(width: 8),
              Text('Reject Order'),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Reject order ${order.orderNo}?',
                style: const TextStyle(fontSize: 14),
              ),
              const SizedBox(height: 16),
              const Text(
                'Reason for rejection *',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: remarkController,
                maxLines: 3,
                onChanged: (_) => setDialogState(() {}),
                decoration: InputDecoration(
                  hintText: 'Enter reason...',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                  contentPadding: const EdgeInsets.all(12),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Back'),
            ),
            ElevatedButton(
              onPressed: remarkController.text.trim().isEmpty
                  ? null
                  : () async {
                      final reason = remarkController.text.trim();
                      Navigator.pop(ctx);
                      final orderProvider = context.read<OrderProvider>();
                      final success =
                          await orderProvider.rejectOrder(order.id!, reason);
                      if (mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              success
                                  ? 'Order ${order.orderNo} rejected'
                                  : orderProvider.error ??
                                      'Failed to reject order',
                            ),
                            backgroundColor: success
                                ? AppTheme.successColor
                                : AppTheme.errorColor,
                          ),
                        );
                        if (success) _loadOrders();
                      }
                    },
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.errorColor,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10)),
              ),
              child: const Text('Reject'),
            ),
          ],
        ),
      ),
    );
  }

  void _modifyOrder(SalesOrder order) async {
    final orderProvider = context.read<OrderProvider>();
    final fullOrder = await orderProvider.fetchOrderById(order.id!);

    if (!mounted) return;

    final orderToEdit = fullOrder ?? order;

    // Build a Distributor object with category so product prices load correctly
    final distributor = Distributor(
      id: orderToEdit.distributorId,
      name: orderToEdit.distributorName ?? '',
      code: orderToEdit.distributorCode ?? '',
      isActive: true,
      category: orderToEdit.categoryId.isNotEmpty
          ? Category(
              id: orderToEdit.categoryId,
              name: orderToEdit.categoryName ?? '',
            )
          : null,
    );

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => CreateOrderScreen(
          distributor: distributor,
          existingOrder: orderToEdit,
        ),
      ),
    ).then((_) => _loadOrders());
  }

  Widget _buildStatusBadge(String status) {
    Color color;
    IconData icon;
    String displayStatus;

    switch (status) {
      case 'PENDING':
        color = AppTheme.warningColor;
        icon = Icons.schedule;
        displayStatus = 'Pending';
        break;
      case 'APPROVED_AM':
      case 'APPROVED_L1':
        color = const Color(0xFF3B82F6);
        icon = Icons.check;
        displayStatus = 'AM Approved';
        break;
      case 'APPROVED_RM':
      case 'APPROVED_L2':
        color = const Color(0xFF6366F1);
        icon = Icons.check;
        displayStatus = 'RM Approved';
        break;
      case 'APPROVED_CM':
      case 'APPROVED_L3':
        color = const Color(0xFF8B5CF6);
        icon = Icons.check;
        displayStatus = 'CM Approved';
        break;
      case 'APPROVED_GM':
      case 'APPROVED_L4':
        color = const Color(0xFFA855F7);
        icon = Icons.check;
        displayStatus = 'GM Approved';
        break;
      case 'APPROVED_PM':
        color = const Color(0xFF9333EA);
        icon = Icons.check;
        displayStatus = 'PM Approved';
        break;
      case 'SUBMITTED_TO_PLANT':
        color = AppTheme.primaryColor;
        icon = Icons.local_shipping;
        displayStatus = 'At Plant';
        break;
      case 'COMPLETED':
        color = AppTheme.successColor;
        icon = Icons.check_circle;
        displayStatus = 'Completed';
        break;
      case 'REJECTED':
        color = AppTheme.errorColor;
        icon = Icons.close;
        displayStatus = 'Rejected';
        break;
      default:
        color = AppTheme.textSecondary;
        icon = Icons.help_outline;
        displayStatus =
            status.length > 8 ? '${status.substring(0, 6)}...' : status;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: color),
          const SizedBox(width: 4),
          Text(
            displayStatus,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: color,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoItem(IconData icon, String label, String value) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: AppTheme.primaryColor.withOpacity(0.1),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(icon, size: 18, color: AppTheme.primaryColor),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: TextStyle(
                  fontSize: 11,
                  color: AppTheme.textSecondary,
                ),
              ),
              Text(
                value,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: AppTheme.textPrimary,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildShipToSection(SalesOrder order) {
    // Only show Ship To if user actually entered shipToName or shipToAddress
    if (order.orderConsignees != null && order.orderConsignees!.isNotEmpty) {
      final withShipTo = order.orderConsignees!
          .where((oc) =>
              (oc.shipToName != null && oc.shipToName!.isNotEmpty) ||
              (oc.shipToAddress != null && oc.shipToAddress!.isNotEmpty))
          .toList();
      if (withShipTo.isEmpty) {
        if (order.shipToName != null && order.shipToName!.isNotEmpty) {
          return _buildSingleShipTo(order.shipToName!, order.shipToAddress);
        }
        return const SizedBox.shrink();
      }
      final isMultiple = withShipTo.length > 1;
      return Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: const Color(0xFFF0F9FF),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: const Color(0xFFBAE6FD)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.local_shipping_outlined,
                    size: 16, color: Color(0xFF0284C7)),
                const SizedBox(width: 6),
                Text(
                  isMultiple ? 'Ship To (${withShipTo.length})' : 'Ship To',
                  style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF0284C7)),
                ),
              ],
            ),
            const SizedBox(height: 6),
            ...withShipTo.asMap().entries.map((entry) {
              final idx = entry.key;
              final oc = entry.value;
              return Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (isMultiple)
                      Text('${idx + 1}. ',
                          style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: Color(0xFF0284C7))),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (oc.shipToName != null &&
                              oc.shipToName!.isNotEmpty)
                            Text(oc.shipToName!,
                                style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: Color(0xFF0C4A6E)),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis),
                          if (oc.shipToAddress != null &&
                              oc.shipToAddress!.isNotEmpty)
                            Text(oc.shipToAddress!,
                                style: const TextStyle(
                                    fontSize: 11, color: Color(0xFF64748B)),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis),
                        ],
                      ),
                    ),
                  ],
                ),
              );
            }),
          ],
        ),
      );
    }
    if (order.shipToName != null && order.shipToName!.isNotEmpty) {
      return _buildSingleShipTo(order.shipToName!, order.shipToAddress);
    }
    return const SizedBox.shrink();
  }

  Widget _buildSingleShipTo(String name, String? address) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: const Color(0xFFF0F9FF),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFFBAE6FD)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.local_shipping_outlined,
              size: 16, color: Color(0xFF0284C7)),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Ship To',
                    style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF0284C7))),
                const SizedBox(height: 4),
                Text(name,
                    style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF0C4A6E))),
                if (address != null && address.isNotEmpty)
                  Text(address,
                      style: const TextStyle(
                          fontSize: 11, color: Color(0xFF64748B))),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _showOrderDetails(SalesOrder order) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        height: MediaQuery.of(context).size.height * 0.85,
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Column(
          children: [
            // Handle
            Container(
              margin: const EdgeInsets.only(top: 12),
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: AppTheme.dividerColor,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            // Header
            Padding(
              padding: const EdgeInsets.all(20),
              child: Row(
                children: [
                  Container(
                    width: 56,
                    height: 56,
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFF667EEA), Color(0xFF764BA2)],
                      ),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: const Center(
                      child: Icon(
                        Icons.receipt_long,
                        color: Colors.white,
                        size: 28,
                      ),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          order.orderNo ?? 'N/A',
                          style: const TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                            color: AppTheme.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 4),
                        _buildStatusBadge(order.status),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            // Content
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Order Info
                    _buildDetailSection('Order Information', [
                      _buildDetailRow('Order No', order.orderNo ?? 'N/A'),
                      _buildDetailRow(
                          'Date',
                          order.createdAt != null
                              ? DateFormat('dd MMM yyyy, hh:mm a')
                                  .format(order.createdAt!)
                              : 'N/A'),
                      _buildDetailRow('Status', order.statusDisplay),
                    ]),
                    const SizedBox(height: 20),
                    // Distributor Info
                    _buildDetailSection('Distributor', [
                      _buildDetailRow('Name', order.distributorName ?? 'N/A'),
                      _buildDetailRow('Code', order.distributorCode ?? 'N/A'),
                    ]),
                    const SizedBox(height: 20),
                    // Check if multiple deliveries
                    if (_hasMultipleDeliveries(order)) ...[
                      // Show deliveries grouped by consignee
                      const Text(
                        'Deliveries',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: AppTheme.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 12),
                      ..._buildDeliveryGroups(order),
                    ] else ...[
                      // Single delivery - show consignee if exists
                      if (order.consigneeName != null) ...[
                        _buildDetailSection('Consignee', [
                          _buildDetailRow('Name', order.consigneeName!),
                        ]),
                        const SizedBox(height: 20),
                      ],
                      // Products
                      const Text(
                        'Products',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: AppTheme.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 12),
                      ...order.items.map((item) => _buildProductItem(item)),
                    ],
                    const SizedBox(height: 20),
                    // Approval Flow
                    _buildApprovalFlow(order),
                    const SizedBox(height: 20),
                    // Total
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [Color(0xFF667EEA), Color(0xFF764BA2)],
                        ),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'Total Amount',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w600,
                              color: Colors.white,
                            ),
                          ),
                          Row(
                            children: [
                              const Icon(Icons.currency_rupee,
                                  size: 24, color: Colors.white),
                              Text(
                                order.totalAmount.toStringAsFixed(2),
                                style: const TextStyle(
                                  fontSize: 26,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.white,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  bool _hasMultipleDeliveries(SalesOrder order) {
    // Check if order has items with different consignees
    final consigneeIds =
        order.items.map((item) => item.consigneeId ?? 'self').toSet();
    return consigneeIds.length > 1;
  }

  List<Widget> _buildDeliveryGroups(SalesOrder order) {
    // Group items by consignee
    final Map<String, List<OrderItem>> deliveryGroups = {};
    final Map<String, String> consigneeNames = {};
    final Map<String, OrderItem> consigneeFirstItem = {};

    for (var item in order.items) {
      final key = item.consigneeId ?? 'self';
      if (!deliveryGroups.containsKey(key)) {
        deliveryGroups[key] = [];
        consigneeNames[key] = item.consigneeName ?? 'Self Delivery';
        consigneeFirstItem[key] = item;
      }
      deliveryGroups[key]!.add(item);
    }

    int deliveryIndex = 0;
    // Build widgets for each delivery
    return deliveryGroups.entries.map((entry) {
      deliveryIndex++;
      final consigneeName = consigneeNames[entry.key]!;
      final items = entry.value;
      final isSelf = entry.key == 'self';
      final subtotal = items.fold<double>(0, (sum, item) => sum + item.amount);
      final firstItem = consigneeFirstItem[entry.key];

      // Get Ship To from orderConsignees (only user-entered data)
      String? shipToName;
      String? shipToAddr;
      if (order.orderConsignees != null) {
        final oc = order.orderConsignees!
            .where((c) =>
                c.consigneeId == entry.key || (isSelf && c.isSelfDelivery))
            .firstOrNull;
        if (oc != null) {
          if (oc.shipToName != null && oc.shipToName!.isNotEmpty)
            shipToName = oc.shipToName;
          if (oc.shipToAddress != null && oc.shipToAddress!.isNotEmpty)
            shipToAddr = oc.shipToAddress;
        }
      }

      return Container(
        margin: const EdgeInsets.only(bottom: 12),
        decoration: BoxDecoration(
          color: isSelf
              ? const Color(0xFF3B82F6).withOpacity(0.05)
              : const Color(0xFF10B981).withOpacity(0.05),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelf
                ? const Color(0xFF3B82F6).withOpacity(0.2)
                : const Color(0xFF10B981).withOpacity(0.2),
            width: 1,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Delivery Header
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: isSelf
                    ? const Color(0xFF3B82F6).withOpacity(0.1)
                    : const Color(0xFF10B981).withOpacity(0.1),
                borderRadius:
                    const BorderRadius.vertical(top: Radius.circular(12)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        isSelf ? Icons.home : Icons.location_on,
                        color: isSelf
                            ? const Color(0xFF3B82F6)
                            : const Color(0xFF10B981),
                        size: 20,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Delivery #$deliveryIndex — $consigneeName',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                            color: isSelf
                                ? const Color(0xFF3B82F6)
                                : const Color(0xFF10B981),
                          ),
                        ),
                      ),
                      Text(
                        '₹${subtotal.toStringAsFixed(2)}',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: isSelf
                              ? const Color(0xFF3B82F6)
                              : const Color(0xFF10B981),
                        ),
                      ),
                    ],
                  ),
                  // Ship To (only if user entered)
                  if (shipToName != null || shipToAddr != null) ...[
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.7),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Icon(Icons.local_shipping_outlined,
                              size: 14, color: Color(0xFF0284C7)),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Ship To',
                                  style: TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w600,
                                    color: Color(0xFF0284C7),
                                  ),
                                ),
                                if (shipToName != null) ...[
                                  const SizedBox(height: 2),
                                  Text(
                                    shipToName,
                                    style: const TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                      color: Color(0xFF0C4A6E),
                                    ),
                                  ),
                                ],
                                if (shipToAddr != null) ...[
                                  const SizedBox(height: 2),
                                  Text(
                                    shipToAddr,
                                    style: const TextStyle(
                                      fontSize: 12,
                                      color: Color(0xFF64748B),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
            // Products
            Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                children: items.map((item) => _buildProductItem(item)).toList(),
              ),
            ),
          ],
        ),
      );
    }).toList();
  }

  Widget _buildApprovalFlow(SalesOrder order) {
    // Use dynamic approval chain if available
    if (order.approvalChain != null && order.approvalChain!.isNotEmpty) {
      return _buildDynamicApprovalFlow(order);
    }

    // Fallback to static flow for old orders
    return _buildStaticApprovalFlow(order);
  }

  Widget _buildDynamicApprovalFlow(SalesOrder order) {
    final approvalChain = order.approvalChain!;
    final currentStep = order.currentApprovalStep ?? 0;
    final isRejected = order.status == 'REJECTED';

    // Add "Created" step at the beginning
    final allSteps = [
      {
        'label': 'Created',
        'role': order.creatorName ?? 'Sales Manager',
        'isCreated': true
      },
      ...approvalChain.map((step) => {
            'label': step.userRole,
            'role': step.userName,
            'approved': step.approved,
            'isCreated': false,
          }),
    ];

    // Add final steps if completed
    if (order.status == 'SUBMITTED_TO_PLANT' || order.status == 'COMPLETED') {
      allSteps.add(
          {'label': 'At Plant', 'role': 'Plant Manager', 'isCreated': false});
    }
    if (order.status == 'COMPLETED') {
      allSteps.add({
        'label': 'Completed',
        'role': 'Order Fulfilled',
        'isCreated': false
      });
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Approval Flow',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: AppTheme.textPrimary,
          ),
        ),
        const SizedBox(height: 16),
        ...allSteps.asMap().entries.map((entry) {
          final index = entry.key;
          final step = entry.value;
          final isCreatedStep = step['isCreated'] == true;
          final isApproved = step['approved'] == true || isCreatedStep;
          final isCurrent =
              !isCreatedStep && (index - 1) == currentStep && !isRejected;
          final isRejectedStep = isRejected && isCurrent;

          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Timeline
              Column(
                children: [
                  Container(
                    width: 32,
                    height: 32,
                    decoration: BoxDecoration(
                      color: isRejectedStep
                          ? AppTheme.errorColor
                          : isApproved
                              ? AppTheme.successColor
                              : isCurrent
                                  ? AppTheme.warningColor
                                  : Colors.grey[300],
                      shape: BoxShape.circle,
                    ),
                    child: Center(
                      child: Icon(
                        isRejectedStep
                            ? Icons.close
                            : isApproved
                                ? Icons.check
                                : isCurrent
                                    ? Icons.pending
                                    : Icons.circle,
                        color: Colors.white,
                        size: isApproved || isRejectedStep ? 18 : 12,
                      ),
                    ),
                  ),
                  if (index < allSteps.length - 1)
                    Container(
                      width: 2,
                      height: 40,
                      color:
                          isApproved ? AppTheme.successColor : Colors.grey[300],
                    ),
                ],
              ),
              const SizedBox(width: 12),
              // Content
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        step['label'] as String,
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: isCurrent || isCreatedStep
                              ? FontWeight.bold
                              : FontWeight.w600,
                          color: isRejectedStep
                              ? AppTheme.errorColor
                              : isApproved || isCurrent
                                  ? AppTheme.textPrimary
                                  : AppTheme.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        step['role'] as String,
                        style: TextStyle(
                          fontSize: 12,
                          color: AppTheme.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          );
        }).toList(),
      ],
    );
  }

  Widget _buildStaticApprovalFlow(SalesOrder order) {
    final approvalSteps = [
      {'status': 'PENDING', 'label': 'Pending', 'role': 'Created'},
      {'status': 'APPROVED_L1', 'label': 'AM Approved', 'role': 'Area Manager'},
      {
        'status': 'APPROVED_L2',
        'label': 'RM Approved',
        'role': 'Regional Manager'
      },
      {
        'status': 'APPROVED_L3',
        'label': 'CM Approved',
        'role': 'Credit Manager'
      },
      {
        'status': 'APPROVED_L4',
        'label': 'GM Approved',
        'role': 'General Manager'
      },
      {
        'status': 'SUBMITTED_TO_PLANT',
        'label': 'At Plant',
        'role': 'Plant Manager'
      },
      {'status': 'COMPLETED', 'label': 'Completed', 'role': 'Completed'},
    ];

    int currentStepIndex =
        approvalSteps.indexWhere((step) => step['status'] == order.status);
    if (currentStepIndex == -1) currentStepIndex = 0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Approval Flow',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: AppTheme.textPrimary,
          ),
        ),
        const SizedBox(height: 16),
        ...approvalSteps.asMap().entries.map((entry) {
          final index = entry.key;
          final step = entry.value;
          final isCompleted = index <= currentStepIndex;
          final isCurrent = index == currentStepIndex;
          final isRejected = order.status == 'REJECTED' && isCurrent;

          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Timeline
              Column(
                children: [
                  Container(
                    width: 32,
                    height: 32,
                    decoration: BoxDecoration(
                      color: isRejected
                          ? AppTheme.errorColor
                          : isCompleted
                              ? AppTheme.successColor
                              : Colors.grey[300],
                      shape: BoxShape.circle,
                    ),
                    child: Center(
                      child: Icon(
                        isRejected
                            ? Icons.close
                            : isCompleted
                                ? Icons.check
                                : Icons.circle,
                        color: Colors.white,
                        size: isCompleted ? 18 : 12,
                      ),
                    ),
                  ),
                  if (index < approvalSteps.length - 1)
                    Container(
                      width: 2,
                      height: 40,
                      color: isCompleted
                          ? AppTheme.successColor
                          : Colors.grey[300],
                    ),
                ],
              ),
              const SizedBox(width: 12),
              // Content
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        step['label'] as String,
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight:
                              isCurrent ? FontWeight.bold : FontWeight.w600,
                          color: isRejected
                              ? AppTheme.errorColor
                              : isCompleted
                                  ? AppTheme.textPrimary
                                  : AppTheme.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        step['role'] as String,
                        style: TextStyle(
                          fontSize: 12,
                          color: AppTheme.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          );
        }).toList(),
      ],
    );
  }

  Widget _buildDetailSection(String title, List<Widget> children) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.backgroundColor,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.bold,
              color: AppTheme.textPrimary,
            ),
          ),
          const SizedBox(height: 12),
          ...children,
        ],
      ),
    );
  }

  Widget _buildDetailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 13,
              color: AppTheme.textSecondary,
            ),
          ),
          const SizedBox(width: 16),
          Flexible(
            child: Text(
              value,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: AppTheme.textPrimary,
              ),
              textAlign: TextAlign.end,
              overflow: TextOverflow.ellipsis,
              maxLines: 2,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProductItem(OrderItem item) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.backgroundColor,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.productName,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.textPrimary,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${item.productCode} • ${item.unit}',
                  style: TextStyle(
                    fontSize: 12,
                    color: AppTheme.textSecondary,
                  ),
                ),
                if (item.selectedPackingSize != null)
                  Container(
                    margin: const EdgeInsets.only(top: 4),
                    padding:
                        const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                      color: AppTheme.primaryColor.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text(
                      'Packing: ${item.selectedPackingSize!['size']} ${item.selectedPackingSize!['uom']}',
                      style: const TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w600,
                          color: AppTheme.primaryColor),
                    ),
                  ),
                if (item.assignedPlantName != null)
                  Container(
                    margin: const EdgeInsets.only(top: 4),
                    padding:
                        const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF59E0B).withOpacity(0.1),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.factory_outlined,
                            size: 10, color: const Color(0xFFF59E0B)),
                        const SizedBox(width: 4),
                        Text(
                          '${item.assignedPlantName}${item.creditPeriodDays != null ? ' • ${item.creditPeriodDays}d' : ''}',
                          style: const TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w600,
                              color: Color(0xFFF59E0B)),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '${item.quantity} x ₹${item.rate.toStringAsFixed(2)}',
                style: TextStyle(
                  fontSize: 12,
                  color: AppTheme.textSecondary,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                '₹${item.amount.toStringAsFixed(2)}',
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: AppTheme.primaryColor,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
