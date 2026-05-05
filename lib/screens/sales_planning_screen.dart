import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../providers/sales_planning_provider.dart';
import '../providers/distributor_provider.dart';
import '../providers/auth_provider.dart';
import '../models/sales_visit_model.dart';
import '../theme/app_theme.dart';
import '../widgets/loading_widget.dart';
import 'create_order_screen.dart';
import 'weekly_planning_screen.dart';
import 'visits_calendar_screen.dart';
import 'visits_map_screen.dart';
import 'visit_history_screen.dart';

class SalesPlanningScreen extends StatefulWidget {
  const SalesPlanningScreen({Key? key}) : super(key: key);

  @override
  State<SalesPlanningScreen> createState() => _SalesPlanningScreenState();
}

class _SalesPlanningScreenState extends State<SalesPlanningScreen> {
  String _selectedStatus = 'ALL';
  final List<String> _statusOptions = [
    'ALL',
    'Planned',
    'In Progress',
    'Completed',
    'Cancelled'
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadData();
    });
  }

  Future<void> _loadData() async {
    final provider = context.read<SalesPlanningProvider>();
    await Future.wait([
      provider.loadStats(),
      provider.loadVisits(),
      provider.loadSalesmen(),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      body: Consumer<SalesPlanningProvider>(
        builder: (context, provider, _) {
          return RefreshIndicator(
            onRefresh: _loadData,
            child: CustomScrollView(
              slivers: [
                // App Bar with Stats
                SliverAppBar(
                  expandedHeight: 180,
                  floating: false,
                  pinned: true,
                  backgroundColor: AppTheme.primaryColor,
                  automaticallyImplyLeading: false,
                  flexibleSpace: FlexibleSpaceBar(
                    background: _buildHeader(provider.stats),
                  ),
                  title: const Text(
                    'My Visits',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                      color: Colors.white,
                    ),
                  ),
                  actions: [
                    IconButton(
                      icon: Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.2),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Icon(Icons.map_rounded, color: Colors.white, size: 20),
                      ),
                      onPressed: _openMapView,
                    ),
                    IconButton(
                      icon: Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.2),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Icon(Icons.calendar_month_rounded, color: Colors.white, size: 20),
                      ),
                      onPressed: _openCalendarView,
                    ),
                    IconButton(
                      icon: Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.2),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Icon(Icons.history_rounded, color: Colors.white, size: 20),
                      ),
                      onPressed: _openVisitHistory,
                    ),
                    IconButton(
                      icon: Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.2),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Icon(Icons.refresh, color: Colors.white, size: 20),
                      ),
                      onPressed: _loadData,
                    ),
                    const SizedBox(width: 8),
                  ],
                ),

                // Content
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Create Visit Button
                        _buildCreateVisitButton(),
                        const SizedBox(height: 16),
                        
                        // Filter Chips
                        _buildFilterChips(),
                        const SizedBox(height: 16),
                        
                        // Visits List
                        _buildVisitsList(provider),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildHeader(SalesPlanningStats? stats) {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            AppTheme.primaryColor,
            AppTheme.primaryColor.withOpacity(0.8),
          ],
        ),
      ),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 50, 16, 16),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              Row(
                children: [
                  _buildStatItem('Total', stats?.totalVisits ?? 0, Icons.calendar_month_rounded),
                  _buildStatItem('Pending', stats?.pendingApproval ?? 0, Icons.hourglass_empty_rounded),
                  _buildStatItem('Active', stats?.inProgressVisits ?? 0, Icons.directions_run_rounded),
                  _buildStatItem('Done', stats?.completedVisits ?? 0, Icons.check_circle_outline_rounded),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStatItem(String label, int value, IconData icon) {
    return Expanded(
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 4),
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.15),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: Colors.white, size: 18),
            const SizedBox(height: 4),
            Text(
              '$value',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            Text(
              label,
              style: TextStyle(
                color: Colors.white.withOpacity(0.9),
                fontSize: 10,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCreateVisitButton() {
    return Column(
      children: [
        // Weekly Planning Button
        InkWell(
          onTap: () => _openWeeklyPlanning(),
          borderRadius: BorderRadius.circular(16),
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF667EEA), Color(0xFF764BA2)],
              ),
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF667EEA).withOpacity(0.3),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(Icons.calendar_month_rounded, color: Colors.white, size: 24),
                ),
                const SizedBox(width: 14),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Weekly Planning',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      SizedBox(height: 2),
                      Text(
                        'Plan your entire week at once',
                        style: TextStyle(
                          color: Colors.white70,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                const Icon(Icons.arrow_forward_ios_rounded, color: Colors.white70, size: 18),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        // Single Visit Button
        InkWell(
          onTap: () => _showCreateVisitDialog(),
          borderRadius: BorderRadius.circular(16),
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppTheme.primaryColor.withOpacity(0.3)),
              boxShadow: AppTheme.cardShadow,
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppTheme.primaryColor.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(Icons.add_rounded, color: AppTheme.primaryColor, size: 22),
                ),
                const SizedBox(width: 14),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Plan Single Visit',
                        style: TextStyle(
                          color: AppTheme.textPrimary,
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      SizedBox(height: 2),
                      Text(
                        'Schedule one distributor visit',
                        style: TextStyle(
                          color: AppTheme.textSecondary,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                Icon(Icons.arrow_forward_ios_rounded, color: Colors.grey.shade400, size: 16),
              ],
            ),
          ),
        ),
      ],
    );
  }

  void _openWeeklyPlanning() async {
    final result = await Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const WeeklyPlanningScreen()),
    );
    if (result == true) {
      _loadData();
    }
  }

  void _openCalendarView() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const VisitsCalendarScreen()),
    );
  }

  void _openMapView() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const VisitsMapScreen()),
    );
  }

  void _openVisitHistory() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const VisitHistoryScreen()),
    );
  }

  Widget _buildFilterChips() {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: _statusOptions.map((status) {
          final isSelected = _selectedStatus == status;
          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: FilterChip(
              label: Text(status == 'ALL' ? 'All' : status),
              selected: isSelected,
              onSelected: (selected) {
                setState(() => _selectedStatus = status);
                context.read<SalesPlanningProvider>().loadVisits(
                      status: status == 'ALL' ? null : status,
                    );
              },
              backgroundColor: Colors.white,
              selectedColor: AppTheme.primaryColor.withOpacity(0.15),
              checkmarkColor: AppTheme.primaryColor,
              labelStyle: TextStyle(
                color: isSelected ? AppTheme.primaryColor : AppTheme.textSecondary,
                fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
                fontSize: 13,
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
                side: BorderSide(
                  color: isSelected ? AppTheme.primaryColor : Colors.grey.shade300,
                ),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildVisitsList(SalesPlanningProvider provider) {
    if (provider.isLoading) {
      return const SizedBox(
        height: 200,
        child: Center(child: LoadingWidget()),
      );
    }

    if (provider.visits.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(32),
        child: Center(
          child: Column(
            children: [
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.grey.shade100,
                  shape: BoxShape.circle,
                ),
                child: Icon(Icons.event_busy_rounded, size: 40, color: Colors.grey.shade400),
              ),
              const SizedBox(height: 16),
              const Text(
                'No visits planned',
                style: TextStyle(
                  color: AppTheme.textPrimary,
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Tap "Plan New Visit" to get started',
                style: TextStyle(color: Colors.grey.shade600, fontSize: 13),
              ),
            ],
          ),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '${provider.totalItems} Visits',
          style: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w600,
            color: AppTheme.textPrimary,
          ),
        ),
        const SizedBox(height: 12),
        ...provider.visits.map((visit) => _buildVisitCard(visit)),
        const SizedBox(height: 100), // Space for bottom nav
      ],
    );
  }

  Widget _buildVisitCard(SalesVisit visit) {
    return GestureDetector(
      onTap: () => _showVisitDetails(visit),
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.04),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          children: [
            // Card Header
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: _getActivityColor(visit.activityType).withOpacity(0.08),
                borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
              ),
              child: Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: _getActivityColor(visit.activityType),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Center(
                      child: Text(
                        visit.distributorName.isNotEmpty
                            ? visit.distributorName[0].toUpperCase()
                            : 'D',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          visit.distributorName,
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                            color: AppTheme.textPrimary,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          visit.distributorCode,
                          style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                        ),
                      ],
                    ),
                  ),
                  _buildStatusBadge(visit.status),
                ],
              ),
            ),

            // Card Body
            Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                children: [
                  // Date, Time, Activity Row
                  Row(
                    children: [
                      _buildInfoChip(Icons.calendar_today_rounded,
                          DateFormat('dd MMM').format(visit.visitDate)),
                      const SizedBox(width: 8),
                      if (visit.visitTime != null && visit.visitTime!.isNotEmpty)
                        _buildInfoChip(Icons.access_time_rounded,
                            visit.visitTime!.length >= 5 ? visit.visitTime!.substring(0, 5) : visit.visitTime!),
                      const Spacer(),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: _getActivityColor(visit.activityType),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          visit.activityType,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),

                  // Order Result (if completed with order)
                  if (visit.orderId != null && visit.orderNo != null) ...[
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.green.shade50,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: Colors.green.shade100),
                      ),
                      child: Row(
                        children: [
                          Icon(Icons.shopping_bag_rounded, size: 20, color: Colors.green.shade700),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Order: ${visit.orderNo}',
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                    color: Colors.green.shade700,
                                  ),
                                ),
                                if (visit.orderAmount != null)
                                  Text(
                                    'Amount: ${visit.formattedAmount}',
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: Colors.green.shade600,
                                    ),
                                  ),
                              ],
                            ),
                          ),
                          Icon(Icons.chevron_right_rounded, color: Colors.green.shade400),
                        ],
                      ),
                    ),
                  ],

                  // No Order Result
                  if (visit.result == 'No Order') ...[
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: Colors.red.shade50,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Row(
                        children: [
                          Icon(Icons.remove_shopping_cart_rounded, size: 18, color: Colors.red.shade600),
                          const SizedBox(width: 8),
                          Text(
                            'Completed without order',
                            style: TextStyle(fontSize: 12, color: Colors.red.shade600),
                          ),
                        ],
                      ),
                    ),
                  ],

                  // Action buttons based on status
                  if (visit.canStart) ...[
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        onPressed: () => _startVisit(visit),
                        icon: const Icon(Icons.play_arrow_rounded, size: 20),
                        label: const Text('Start Visit'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.blue.shade600,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          elevation: 0,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                        ),
                      ),
                    ),
                  ],

                  if (visit.canComplete) ...[
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () => _completeNoOrder(visit),
                            icon: const Icon(Icons.close_rounded, size: 18),
                            label: const Text('No Order'),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: Colors.red.shade600,
                              side: BorderSide(color: Colors.red.shade300),
                              padding: const EdgeInsets.symmetric(vertical: 10),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: ElevatedButton.icon(
                            onPressed: () => _createOrderFromVisit(visit),
                            icon: const Icon(Icons.shopping_cart_rounded, size: 18),
                            label: const Text('Create Order'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.green.shade600,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(vertical: 10),
                              elevation: 0,
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoChip(IconData icon, String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.grey.shade100,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: Colors.grey.shade600),
          const SizedBox(width: 4),
          Text(text, style: TextStyle(fontSize: 12, color: Colors.grey.shade700)),
        ],
      ),
    );
  }

  Widget _buildStatusBadge(String status) {
    Color bgColor;
    Color textColor;

    switch (status) {
      case 'Planned':
        bgColor = Colors.blue.shade50;
        textColor = Colors.blue.shade700;
        break;
      case 'In Progress':
        bgColor = Colors.purple.shade50;
        textColor = Colors.purple.shade700;
        break;
      case 'Completed':
        bgColor = Colors.green.shade50;
        textColor = Colors.green.shade700;
        break;
      case 'Cancelled':
        bgColor = Colors.grey.shade100;
        textColor = Colors.grey.shade600;
        break;
      default:
        bgColor = Colors.grey.shade100;
        textColor = Colors.grey.shade600;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        status,
        style: TextStyle(color: textColor, fontSize: 11, fontWeight: FontWeight.w600),
      ),
    );
  }

  Color _getActivityColor(String activity) {
    switch (activity) {
      case 'Order':
        return Colors.indigo;
      case 'Follow-up':
        return Colors.purple;
      case 'Collection':
        return Colors.teal;
      case 'Demo':
        return Colors.orange;
      case 'Promotion':
        return Colors.pink;
      default:
        return Colors.blueGrey;
    }
  }

  Future<void> _startVisit(SalesVisit visit) async {
    final success = await context.read<SalesPlanningProvider>().startVisit(visit.id);
    if (success && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Visit started! You can now create orders.'),
          backgroundColor: Colors.blue.shade600,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          margin: const EdgeInsets.all(16),
        ),
      );
    }
  }

  Future<void> _completeNoOrder(SalesVisit visit) async {
    // Show confirmation dialog
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Complete Without Order?'),
        content: const Text('Are you sure you want to complete this visit without creating an order?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red.shade600),
            child: const Text('Complete'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      final success = await context.read<SalesPlanningProvider>().completeVisitNoOrder(visit.id);
      if (success && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('Visit completed'),
            backgroundColor: AppTheme.successColor,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            margin: const EdgeInsets.all(16),
          ),
        );
      }
    }
  }

  Future<void> _createOrderFromVisit(SalesVisit visit) async {
    // Get distributor details and navigate to create order
    final distributorProvider = context.read<DistributorProvider>();
    final distributor = distributorProvider.distributors.firstWhere(
      (d) => d.id == visit.distributorId,
      orElse: () => distributorProvider.distributors.first,
    );

    if (distributor.category == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Distributor has no category assigned'),
          backgroundColor: Colors.red.shade600,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          margin: const EdgeInsets.all(16),
        ),
      );
      return;
    }

    // Navigate to create order screen with visit ID
    final result = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => CreateOrderScreen(
          distributor: distributor,
          visitId: visit.id,
        ),
      ),
    );

    // Refresh visits after returning
    if (result == true) {
      _loadData();
    }
  }

  void _showVisitDetails(SalesVisit visit) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => VisitDetailsSheet(visit: visit),
    );
  }

  void _showCreateVisitDialog() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => const CreateVisitSheet(),
    );
  }
}


// Visit Details Bottom Sheet
class VisitDetailsSheet extends StatelessWidget {
  final SalesVisit visit;

  const VisitDetailsSheet({Key? key, required this.visit}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Container(
      height: MediaQuery.of(context).size.height * 0.7,
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        children: [
          // Handle bar
          Container(
            margin: const EdgeInsets.only(top: 12),
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: Colors.grey.shade300,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          // Header
          Padding(
            padding: const EdgeInsets.all(20),
            child: Row(
              children: [
                Container(
                  width: 50,
                  height: 50,
                  decoration: BoxDecoration(
                    color: Colors.indigo,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Center(
                    child: Text(
                      visit.distributorName.isNotEmpty ? visit.distributorName[0].toUpperCase() : 'D',
                      style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold),
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        visit.distributorName,
                        style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                      ),
                      Text(visit.distributorCode, style: TextStyle(color: Colors.grey.shade600)),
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
                  // Status
                  _buildDetailRow('Status', visit.status, _getStatusColor(visit.status)),
                  _buildDetailRow('Activity', visit.activityType, Colors.indigo),
                  _buildDetailRow('Date', DateFormat('dd MMM yyyy').format(visit.visitDate), null),
                  if (visit.visitTime != null)
                    _buildDetailRow('Time', visit.visitTime!, null),
                  if (visit.location != null && visit.location!.isNotEmpty)
                    _buildDetailRow('Location', visit.location!, null),
                  if (visit.comments != null && visit.comments!.isNotEmpty)
                    _buildDetailRow('Comments', visit.comments!, null),
                  
                  // Approval Status
                  const SizedBox(height: 16),
                  const Text('Approval', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: _getApprovalColor(visit.approvalStatus).withOpacity(0.1),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Row(
                      children: [
                        Icon(_getApprovalIcon(visit.approvalStatus), 
                            color: _getApprovalColor(visit.approvalStatus)),
                        const SizedBox(width: 10),
                        Text(
                          visit.approvalStatus,
                          style: TextStyle(
                            color: _getApprovalColor(visit.approvalStatus),
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        if (visit.approverName != null) ...[
                          const Spacer(),
                          Text('by ${visit.approverName}', style: TextStyle(color: Colors.grey.shade600, fontSize: 12)),
                        ],
                      ],
                    ),
                  ),
                  if (visit.approvalRemarks != null && visit.approvalRemarks!.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Text('Remarks: ${visit.approvalRemarks}', style: TextStyle(color: Colors.grey.shade600)),
                  ],

                  // Order Info
                  if (visit.orderId != null) ...[
                    const SizedBox(height: 20),
                    const Text('Order Details', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: Colors.green.shade50,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.green.shade100),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text('Order No:', style: TextStyle(color: Colors.grey.shade600)),
                              Text(visit.orderNo ?? '-', style: const TextStyle(fontWeight: FontWeight.w600)),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text('Amount:', style: TextStyle(color: Colors.grey.shade600)),
                              Text(
                                visit.formattedAmount,
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 18,
                                  color: Colors.green.shade700,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],

                  // Result
                  if (visit.result != null) ...[
                    const SizedBox(height: 16),
                    _buildDetailRow('Result', visit.result!, 
                        visit.result == 'Order Created' ? Colors.green : Colors.red),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDetailRow(String label, String value, Color? valueColor) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 100,
            child: Text(label, style: TextStyle(color: Colors.grey.shade600)),
          ),
          Expanded(
            child: valueColor != null
                ? Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: valueColor.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(value, style: TextStyle(color: valueColor, fontWeight: FontWeight.w600)),
                  )
                : Text(value, style: const TextStyle(fontWeight: FontWeight.w500)),
          ),
        ],
      ),
    );
  }

  Color _getStatusColor(String status) {
    switch (status) {
      case 'Planned': return Colors.blue;
      case 'In Progress': return Colors.purple;
      case 'Completed': return Colors.green;
      case 'Cancelled': return Colors.grey;
      default: return Colors.grey;
    }
  }

  Color _getApprovalColor(String status) {
    switch (status) {
      case 'Approved': return Colors.green;
      case 'Rejected': return Colors.red;
      default: return Colors.orange;
    }
  }

  IconData _getApprovalIcon(String status) {
    switch (status) {
      case 'Approved': return Icons.check_circle_rounded;
      case 'Rejected': return Icons.cancel_rounded;
      default: return Icons.schedule_rounded;
    }
  }
}

// Create Visit Bottom Sheet
class CreateVisitSheet extends StatefulWidget {
  const CreateVisitSheet({Key? key}) : super(key: key);

  @override
  State<CreateVisitSheet> createState() => _CreateVisitSheetState();
}

class _CreateVisitSheetState extends State<CreateVisitSheet> {
  String? _selectedDistributorId;
  String? _selectedDistributorName;
  DateTime _selectedDate = DateTime.now();
  TimeOfDay _selectedTime = TimeOfDay.now();
  String _selectedActivity = 'Order';
  final _commentsController = TextEditingController();
  final _locationController = TextEditingController();
  bool _isSubmitting = false;

  final List<Map<String, dynamic>> _activityTypes = [
    {'name': 'Order', 'icon': Icons.shopping_cart_rounded, 'color': Colors.indigo},
    {'name': 'Follow-up', 'icon': Icons.replay_rounded, 'color': Colors.purple},
    {'name': 'Collection', 'icon': Icons.payments_rounded, 'color': Colors.teal},
    {'name': 'Demo', 'icon': Icons.present_to_all_rounded, 'color': Colors.orange},
    {'name': 'Promotion', 'icon': Icons.campaign_rounded, 'color': Colors.pink},
  ];

  @override
  void dispose() {
    _commentsController.dispose();
    _locationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: MediaQuery.of(context).size.height * 0.85,
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        children: [
          Container(
            margin: const EdgeInsets.only(top: 12),
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: Colors.grey.shade300,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(20),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(colors: [Color(0xFF667EEA), Color(0xFF764BA2)]),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(Icons.event_note_rounded, color: Colors.white, size: 24),
                ),
                const SizedBox(width: 14),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Plan New Visit', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                      Text('Schedule your distributor visit', style: TextStyle(fontSize: 13, color: AppTheme.textSecondary)),
                    ],
                  ),
                ),
                IconButton(onPressed: () => Navigator.pop(context), icon: const Icon(Icons.close)),
              ],
            ),
          ),
          const Divider(height: 1),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildLabel('Select Distributor', true),
                  const SizedBox(height: 8),
                  _buildDistributorSelector(),
                  const SizedBox(height: 16),
                  _buildLabel('Location', false),
                  const SizedBox(height: 8),
                  TextFormField(
                    controller: _locationController,
                    decoration: InputDecoration(
                      hintText: 'Enter visit location',
                      prefixIcon: const Icon(Icons.location_on_outlined),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                      filled: true,
                      fillColor: Colors.grey.shade50,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _buildLabel('Visit Date', true),
                            const SizedBox(height: 8),
                            _buildDateSelector(),
                          ],
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _buildLabel('Visit Time', false),
                            const SizedBox(height: 8),
                            _buildTimeSelector(),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  _buildLabel('Activity Type', true),
                  const SizedBox(height: 10),
                  _buildActivitySelector(),
                  const SizedBox(height: 20),
                  _buildLabel('Comments', false),
                  const SizedBox(height: 8),
                  TextFormField(
                    controller: _commentsController,
                    maxLines: 3,
                    decoration: InputDecoration(
                      hintText: 'Add any notes...',
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                      filled: true,
                      fillColor: Colors.grey.shade50,
                    ),
                  ),
                ],
              ),
            ),
          ),
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.white,
              boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10, offset: const Offset(0, -5))],
            ),
            child: SafeArea(
              child: SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton(
                  onPressed: _isSubmitting ? null : _submitVisit,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.primaryColor,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  child: _isSubmitting
                      ? const SizedBox(width: 24, height: 24, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2.5))
                      : const Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.check_rounded, size: 20),
                            SizedBox(width: 8),
                            Text('Create Visit', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
                          ],
                        ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLabel(String label, bool required) {
    return Row(
      children: [
        Text(label, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
        if (required) Text(' *', style: TextStyle(color: Colors.red.shade600, fontWeight: FontWeight.bold)),
      ],
    );
  }

  Widget _buildDistributorSelector() {
    return Consumer2<DistributorProvider, AuthProvider>(
      builder: (context, provider, authProvider, _) {
        if (provider.distributors.isEmpty && !provider.isLoading) {
          provider.fetchDistributors(authProvider.user?.id ?? '');
        }
        return InkWell(
          onTap: () => _showDistributorPicker(provider),
          borderRadius: BorderRadius.circular(12),
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              border: Border.all(color: _selectedDistributorId != null ? AppTheme.primaryColor : Colors.grey.shade300),
              borderRadius: BorderRadius.circular(12),
              color: Colors.grey.shade50,
            ),
            child: Row(
              children: [
                Icon(Icons.store_rounded, color: _selectedDistributorId != null ? AppTheme.primaryColor : Colors.grey.shade500),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    _selectedDistributorName ?? 'Select a distributor',
                    style: TextStyle(color: _selectedDistributorName != null ? AppTheme.textPrimary : Colors.grey.shade500),
                  ),
                ),
                Icon(Icons.keyboard_arrow_down_rounded, color: Colors.grey.shade500),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildDateSelector() {
    return InkWell(
      onTap: _selectDate,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          border: Border.all(color: Colors.grey.shade300),
          borderRadius: BorderRadius.circular(12),
          color: Colors.grey.shade50,
        ),
        child: Row(
          children: [
            Icon(Icons.calendar_today_rounded, size: 18, color: AppTheme.primaryColor),
            const SizedBox(width: 8),
            Text(DateFormat('dd MMM yyyy').format(_selectedDate), style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500)),
          ],
        ),
      ),
    );
  }

  Widget _buildTimeSelector() {
    return InkWell(
      onTap: _selectTime,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          border: Border.all(color: Colors.grey.shade300),
          borderRadius: BorderRadius.circular(12),
          color: Colors.grey.shade50,
        ),
        child: Row(
          children: [
            Icon(Icons.access_time_rounded, size: 18, color: AppTheme.primaryColor),
            const SizedBox(width: 8),
            Text(_selectedTime.format(context), style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500)),
          ],
        ),
      ),
    );
  }

  Widget _buildActivitySelector() {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: _activityTypes.map((type) {
        final isSelected = _selectedActivity == type['name'];
        final Color color = type['color'];
        return InkWell(
          onTap: () => setState(() => _selectedActivity = type['name']),
          borderRadius: BorderRadius.circular(10),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: isSelected ? color.withOpacity(0.15) : Colors.grey.shade100,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: isSelected ? color : Colors.transparent),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(type['icon'], size: 16, color: isSelected ? color : Colors.grey.shade600),
                const SizedBox(width: 6),
                Text(type['name'], style: TextStyle(color: isSelected ? color : Colors.grey.shade700, fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal, fontSize: 13)),
              ],
            ),
          ),
        );
      }).toList(),
    );
  }

  void _showDistributorPicker(DistributorProvider provider) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        height: MediaQuery.of(context).size.height * 0.7,
        decoration: const BoxDecoration(color: Colors.white, borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
        child: Column(
          children: [
            Container(margin: const EdgeInsets.only(top: 12), width: 40, height: 4, decoration: BoxDecoration(color: Colors.grey.shade300, borderRadius: BorderRadius.circular(2))),
            const Padding(padding: EdgeInsets.all(16), child: Text('Select Distributor', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold))),
            const Divider(height: 1),
            Expanded(
              child: ListView.separated(
                itemCount: provider.distributors.length,
                separatorBuilder: (_, __) => const Divider(height: 1, indent: 70),
                itemBuilder: (context, index) {
                  final dist = provider.distributors[index];
                  final isSelected = _selectedDistributorId == dist.id;
                  return ListTile(
                    leading: CircleAvatar(
                      backgroundColor: isSelected ? AppTheme.primaryColor : AppTheme.primaryColor.withOpacity(0.1),
                      child: Text(dist.name.isNotEmpty ? dist.name[0].toUpperCase() : 'D', style: TextStyle(color: isSelected ? Colors.white : AppTheme.primaryColor, fontWeight: FontWeight.bold)),
                    ),
                    title: Text(dist.name),
                    subtitle: Text(dist.code),
                    trailing: isSelected ? const Icon(Icons.check_circle, color: AppTheme.primaryColor) : null,
                    onTap: () {
                      setState(() {
                        _selectedDistributorId = dist.id;
                        _selectedDistributorName = dist.name;
                        _locationController.text = dist.address ?? '';
                      });
                      Navigator.pop(context);
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _selectDate() async {
    final picked = await showDatePicker(context: context, initialDate: _selectedDate, firstDate: DateTime.now(), lastDate: DateTime.now().add(const Duration(days: 365)));
    if (picked != null) setState(() => _selectedDate = picked);
  }

  Future<void> _selectTime() async {
    final picked = await showTimePicker(context: context, initialTime: _selectedTime);
    if (picked != null) setState(() => _selectedTime = picked);
  }

  Future<void> _submitVisit() async {
    if (_selectedDistributorId == null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: const Text('Please select a distributor'), backgroundColor: Colors.red.shade600, behavior: SnackBarBehavior.floating, margin: const EdgeInsets.all(16)));
      return;
    }
    setState(() => _isSubmitting = true);
    final authProvider = context.read<AuthProvider>();
    final timeString = '${_selectedTime.hour.toString().padLeft(2, '0')}:${_selectedTime.minute.toString().padLeft(2, '0')}';
    final success = await context.read<SalesPlanningProvider>().createVisit(
      salesmanId: authProvider.user?.id ?? '',
      distributorId: _selectedDistributorId!,
      location: _locationController.text.isNotEmpty ? _locationController.text : null,
      visitDate: DateFormat('yyyy-MM-dd').format(_selectedDate),
      visitTime: timeString,
      activityType: _selectedActivity,
      comments: _commentsController.text.isNotEmpty ? _commentsController.text : null,
    );
    setState(() => _isSubmitting = false);
    if (success && mounted) {
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: const Text('Visit created successfully'), backgroundColor: AppTheme.successColor, behavior: SnackBarBehavior.floating, margin: const EdgeInsets.all(16)));
    }
  }
}
