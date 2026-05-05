import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../providers/order_provider.dart';
import '../models/order_model.dart';
import '../theme/app_theme.dart';

class OrderDetailScreen extends StatefulWidget {
  final String orderId;

  const OrderDetailScreen({Key? key, required this.orderId}) : super(key: key);

  @override
  State<OrderDetailScreen> createState() => _OrderDetailScreenState();
}

class _OrderDetailScreenState extends State<OrderDetailScreen> {
  SalesOrder? _order;
  List<Map<String, dynamic>> _approvalHistory = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadOrderDetails();
  }

  Future<void> _loadOrderDetails() async {
    setState(() => _isLoading = true);

    final orderProvider = context.read<OrderProvider>();
    final order = await orderProvider.fetchOrderById(widget.orderId);
    final history = await orderProvider.getApprovalHistory(widget.orderId);

    setState(() {
      _order = order;
      _approvalHistory = history;
      _isLoading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      body: SafeArea(
        child: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : _order == null
                ? _buildErrorState()
                : _buildContent(),
      ),
    );
  }

  Widget _buildErrorState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.error_outline, size: 64, color: AppTheme.errorColor),
          const SizedBox(height: 16),
          const Text('Order not found'),
          const SizedBox(height: 16),
          ElevatedButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Go Back'),
          ),
        ],
      ),
    );
  }

  Widget _buildContent() {
    return CustomScrollView(
      slivers: [
        SliverToBoxAdapter(child: _buildHeader()),
        SliverToBoxAdapter(child: _buildOrderInfo()),
        SliverToBoxAdapter(child: _buildApprovalProgress()),
        SliverToBoxAdapter(child: _buildApprovalHistory()),
        SliverToBoxAdapter(child: _buildProductsList()),
        const SliverToBoxAdapter(child: SizedBox(height: 100)),
      ],
    );
  }

  Widget _buildHeader() {
    return Container(
      padding: const EdgeInsets.all(20),
      child: Row(
        children: [
          GestureDetector(
            onTap: () => Navigator.pop(context),
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                boxShadow: AppTheme.cardShadow,
              ),
              child: const Icon(Icons.arrow_back_ios_new,
                  color: AppTheme.textPrimary, size: 20),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _order!.orderNo ?? 'Order Details',
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: AppTheme.textPrimary,
                  ),
                ),
                const SizedBox(height: 4),
                _buildStatusBadge(_order!.status),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatusBadge(String status) {
    final info = _getStatusInfo(status);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: BoxDecoration(
        color: info['color'].withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        info['display'],
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: info['color'],
        ),
      ),
    );
  }

  Widget _buildOrderInfo() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: AppTheme.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildInfoRow('Distributor', _order!.distributorName ?? 'N/A'),
          const SizedBox(height: 12),
          if (_order!.shipToName != null && _order!.shipToName!.isNotEmpty) ...[
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.orange.withOpacity(0.08),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: Colors.orange.withOpacity(0.2)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.location_on, color: Colors.orange, size: 18),
                      const SizedBox(width: 6),
                      const Text('Ship To',
                          style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: Colors.orange)),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(_order!.shipToName!,
                      style: const TextStyle(
                          fontSize: 14, fontWeight: FontWeight.w600)),
                  if (_order!.shipToAddress != null &&
                      _order!.shipToAddress!.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Text(_order!.shipToAddress!,
                          style:
                              TextStyle(fontSize: 12, color: Colors.grey[600])),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 12),
          ],
          _buildInfoRow(
              'Created',
              _order!.createdAt != null
                  ? DateFormat('dd MMM yyyy, hh:mm a')
                      .format(_order!.createdAt!)
                  : 'N/A'),
          const SizedBox(height: 12),
          _buildInfoRow('Items', '${_order!.items.length} products'),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF667EEA), Color(0xFF764BA2)],
              ),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Total Amount',
                  style: TextStyle(
                      color: Colors.white, fontWeight: FontWeight.w600),
                ),
                Text(
                  '₹${_order!.totalAmount.toStringAsFixed(2)}',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: TextStyle(color: AppTheme.textSecondary)),
        Text(value, style: const TextStyle(fontWeight: FontWeight.w600)),
      ],
    );
  }

  Widget _buildApprovalProgress() {
    final levels = [
      {'status': 'PENDING', 'label': 'Created', 'icon': Icons.edit_document},
      {'status': 'APPROVED_L1', 'label': 'Area Mgr', 'icon': Icons.person},
      {'status': 'APPROVED_L2', 'label': 'Regional Mgr', 'icon': Icons.people},
      {
        'status': 'APPROVED_L3',
        'label': 'Credit Mgr',
        'icon': Icons.credit_card
      },
      {'status': 'APPROVED_L4', 'label': 'General Mgr', 'icon': Icons.business},
      {'status': 'SUBMITTED_TO_PLANT', 'label': 'Plant', 'icon': Icons.factory},
    ];

    final currentLevel = _getCurrentLevel(_order!.status);

    return Container(
      margin: const EdgeInsets.all(20),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: AppTheme.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Approval Progress',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 20),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: levels.asMap().entries.map((entry) {
                final index = entry.key;
                final level = entry.value;
                final isCompleted = index < currentLevel;
                final isCurrent = index == currentLevel;
                final isRejected = _order!.status == 'REJECTED';

                return Row(
                  children: [
                    Column(
                      children: [
                        Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: isRejected && isCurrent
                                ? AppTheme.errorColor
                                : isCompleted || isCurrent
                                    ? AppTheme.successColor
                                    : AppTheme.backgroundColor,
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            isRejected && isCurrent
                                ? Icons.close
                                : isCompleted
                                    ? Icons.check
                                    : level['icon'] as IconData,
                            color: isCompleted || isCurrent
                                ? Colors.white
                                : AppTheme.textLight,
                            size: 20,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          level['label'] as String,
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight:
                                isCurrent ? FontWeight.bold : FontWeight.normal,
                            color: isCurrent
                                ? AppTheme.primaryColor
                                : AppTheme.textSecondary,
                          ),
                        ),
                      ],
                    ),
                    if (index < levels.length - 1)
                      Container(
                        width: 30,
                        height: 2,
                        margin: const EdgeInsets.only(bottom: 20),
                        color: isCompleted
                            ? AppTheme.successColor
                            : AppTheme.dividerColor,
                      ),
                  ],
                );
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildApprovalHistory() {
    if (_approvalHistory.isEmpty) {
      return const SizedBox.shrink();
    }

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: AppTheme.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Approval History',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 16),
          ..._approvalHistory.map((history) => _buildHistoryItem(history)),
        ],
      ),
    );
  }

  Widget _buildHistoryItem(Map<String, dynamic> history) {
    final isApproved = history['action'] == 'APPROVED';
    final color = isApproved ? AppTheme.successColor : AppTheme.errorColor;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withOpacity(0.05),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withOpacity(0.2)),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: color.withOpacity(0.1),
              shape: BoxShape.circle,
            ),
            child: Icon(
              isApproved ? Icons.check : Icons.close,
              color: color,
              size: 16,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${history['action']} by ${history['actionBy']}',
                  style: const TextStyle(
                      fontWeight: FontWeight.w600, fontSize: 13),
                ),
                Text(
                  history['actionByRole'] ?? '',
                  style: TextStyle(fontSize: 11, color: AppTheme.textSecondary),
                ),
                if (history['remarks'] != null && history['remarks'].isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(
                      '"${history['remarks']}"',
                      style: TextStyle(
                        fontSize: 12,
                        fontStyle: FontStyle.italic,
                        color: AppTheme.textSecondary,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          Text(
            history['createdAt'] != null
                ? DateFormat('dd/MM HH:mm')
                    .format(DateTime.parse(history['createdAt']))
                : '',
            style: TextStyle(fontSize: 11, color: AppTheme.textLight),
          ),
        ],
      ),
    );
  }

  Widget _buildProductsList() {
    return Container(
      margin: const EdgeInsets.all(20),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: AppTheme.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Products',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 16),
          ..._order!.items.map((item) => _buildProductItem(item)),
        ],
      ),
    );
  }

  Widget _buildProductItem(OrderItem item) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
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
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                Text(
                  '${item.productCode} • ${item.unit}',
                  style: TextStyle(fontSize: 12, color: AppTheme.textSecondary),
                ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '${item.quantity} x ₹${item.rate.toStringAsFixed(2)}',
                style: TextStyle(fontSize: 12, color: AppTheme.textSecondary),
              ),
              Text(
                '₹${item.amount.toStringAsFixed(2)}',
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
            ],
          ),
        ],
      ),
    );
  }

  int _getCurrentLevel(String status) {
    switch (status) {
      case 'PENDING':
        return 0;
      case 'APPROVED_L1':
        return 1;
      case 'APPROVED_L2':
        return 2;
      case 'APPROVED_L3':
        return 3;
      case 'APPROVED_L4':
        return 4;
      case 'SUBMITTED_TO_PLANT':
        return 5;
      case 'COMPLETED':
        return 6;
      case 'REJECTED':
        return -1;
      default:
        return 0;
    }
  }

  Map<String, dynamic> _getStatusInfo(String status) {
    switch (status) {
      case 'PENDING':
        return {'display': 'Pending', 'color': AppTheme.warningColor};
      case 'APPROVED_L1':
        return {
          'display': 'Area Manager Approved',
          'color': AppTheme.infoColor
        };
      case 'APPROVED_L2':
        return {
          'display': 'Regional Manager Approved',
          'color': AppTheme.infoColor
        };
      case 'APPROVED_L3':
        return {
          'display': 'Credit Manager Approved',
          'color': AppTheme.infoColor
        };
      case 'APPROVED_L4':
        return {
          'display': 'General Manager Approved',
          'color': AppTheme.infoColor
        };
      case 'SUBMITTED_TO_PLANT':
        return {
          'display': 'Submitted to Plant',
          'color': AppTheme.primaryColor
        };
      case 'COMPLETED':
        return {'display': 'Completed', 'color': AppTheme.successColor};
      case 'REJECTED':
        return {'display': 'Rejected', 'color': AppTheme.errorColor};
      default:
        return {'display': status, 'color': AppTheme.textSecondary};
    }
  }
}
