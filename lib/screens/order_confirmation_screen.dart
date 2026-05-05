import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/order_provider.dart';
import '../models/order_model.dart';
import '../models/distributor_model.dart';
import '../models/consignee_model.dart';
import '../services/api_service.dart';
import '../theme/app_theme.dart';

class OrderConfirmationScreen extends StatefulWidget {
  final String orderType; // 'SINGLE' or 'MULTIPLE'
  final Distributor distributor;
  final String? visitId;
  final SalesOrder? existingOrder;

  // Single order data
  final List<OrderItem> singleItems;
  final bool isSelfDelivery;
  final Consignee? selectedConsignee;

  // Multiple order data
  final List<Map<String, dynamic>> deliveries; // pre-built delivery maps
  final List<DeliveryDisplayItem> deliveryDisplayItems; // for UI display

  // Ship To
  final String? shipToName;
  final String? shipToAddress;

  const OrderConfirmationScreen({
    Key? key,
    required this.orderType,
    required this.distributor,
    this.visitId,
    this.existingOrder,
    this.singleItems = const [],
    this.isSelfDelivery = true,
    this.selectedConsignee,
    this.deliveries = const [],
    this.deliveryDisplayItems = const [],
    this.shipToName,
    this.shipToAddress,
  }) : super(key: key);

  @override
  State<OrderConfirmationScreen> createState() =>
      _OrderConfirmationScreenState();
}

class _OrderConfirmationScreenState extends State<OrderConfirmationScreen> {
  String? _selectedFreightType = 'PAID';
  String _remarks = '';
  bool _isSubmitting = false;
  final TextEditingController _remarksController = TextEditingController();

  @override
  void dispose() {
    _remarksController.dispose();
    super.dispose();
  }

  double get _totalAmount {
    if (widget.orderType == 'SINGLE') {
      return widget.singleItems.fold(0, (sum, item) => sum + item.amount);
    } else {
      return widget.deliveryDisplayItems.fold(0, (sum, d) => sum + d.total);
    }
  }

  int get _totalItems {
    if (widget.orderType == 'SINGLE') {
      return widget.singleItems.length;
    } else {
      return widget.deliveryDisplayItems
          .fold(0, (sum, d) => sum + d.products.length);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildDistributorCard(),
                    const SizedBox(height: 16),
                    _buildFreightTypeSelector(),
                    const SizedBox(height: 16),
                    _buildRemarksField(),
                    const SizedBox(height: 16),
                    _buildItemsSection(),
                    const SizedBox(height: 100),
                  ],
                ),
              ),
            ),
            _buildBottomBar(),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: AppTheme.cardShadow,
      ),
      child: Row(
        children: [
          GestureDetector(
            onTap: () => Navigator.pop(context),
            child: Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppTheme.backgroundColor,
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(Icons.arrow_back_ios_new,
                  size: 18, color: AppTheme.textPrimary),
            ),
          ),
          const SizedBox(width: 14),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Order Confirmation',
                  style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.textPrimary),
                ),
                Text(
                  'Review and confirm your order',
                  style: TextStyle(fontSize: 12, color: AppTheme.textSecondary),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: AppTheme.primaryColor.withOpacity(0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              widget.orderType == 'SINGLE' ? 'Single' : 'Multiple',
              style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: AppTheme.primaryColor),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDistributorCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
            colors: [Color(0xFF667EEA), Color(0xFF764BA2)]),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Center(
                  child: Text(
                    widget.distributor.name[0].toUpperCase(),
                    style: const TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.bold),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.distributor.name,
                      style: const TextStyle(
                          color: Colors.white,
                          fontSize: 14,
                          fontWeight: FontWeight.bold),
                    ),
                    Text(
                      widget.distributor.code,
                      style:
                          const TextStyle(color: Colors.white70, fontSize: 12),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.15),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              children: [
                const Icon(Icons.local_shipping,
                    color: Colors.white70, size: 16),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    widget.orderType == 'SINGLE'
                        ? (widget.isSelfDelivery
                            ? 'Delivery: Self (Distributor)'
                            : 'Delivery: ${widget.selectedConsignee?.name ?? "N/A"}')
                        : 'Multiple Deliveries: ${widget.deliveryDisplayItems.length} locations',
                    style: const TextStyle(color: Colors.white, fontSize: 12),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFreightTypeSelector() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        boxShadow: AppTheme.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Freight Charge',
            style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: AppTheme.textPrimary),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                  child: _freightOption(
                      'PAID', 'Paid', Icons.check_circle_outline, Colors.teal)),
              const SizedBox(width: 8),
              Expanded(
                  child: _freightOption('TO_PAY', 'To Pay',
                      Icons.pending_outlined, Colors.deepOrange)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _freightOption(
      String value, String label, IconData icon, Color color) {
    final isSelected = _selectedFreightType == value;
    return GestureDetector(
      onTap: () => setState(() {
        _selectedFreightType =
            isSelected ? null : value; // toggle off if tapped again
      }),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: isSelected ? color.withOpacity(0.1) : AppTheme.backgroundColor,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
              color: isSelected ? color : Colors.grey[300]!,
              width: isSelected ? 2 : 1),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon,
                color: isSelected ? color : AppTheme.textSecondary, size: 18),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: isSelected ? color : AppTheme.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRemarksField() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        boxShadow: AppTheme.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Remarks (Optional)',
            style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: AppTheme.textPrimary),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _remarksController,
            onChanged: (v) => _remarks = v,
            maxLines: 2,
            decoration: InputDecoration(
              hintText: 'Add any notes for this order...',
              hintStyle:
                  const TextStyle(fontSize: 13, color: AppTheme.textLight),
              filled: true,
              fillColor: AppTheme.backgroundColor,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: BorderSide(color: Colors.grey[300]!),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: BorderSide(color: Colors.grey[300]!),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide:
                    const BorderSide(color: AppTheme.primaryColor, width: 2),
              ),
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildItemsSection() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        boxShadow: AppTheme.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                widget.orderType == 'SINGLE'
                    ? 'Items (${widget.singleItems.length})'
                    : 'Deliveries (${widget.deliveryDisplayItems.length})',
                style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.textPrimary),
              ),
              Text(
                '₹${_totalAmount.toStringAsFixed(2)}',
                style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: AppTheme.primaryColor),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (widget.orderType == 'SINGLE')
            ...widget.singleItems.map((item) => _buildSingleItemRow(item))
          else
            ...widget.deliveryDisplayItems.map((d) => _buildDeliveryTile(d)),
        ],
      ),
    );
  }

  Widget _buildSingleItemRow(OrderItem item) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppTheme.backgroundColor,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: AppTheme.primaryColor.withOpacity(0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Center(
              child: Text(
                item.productName[0].toUpperCase(),
                style: const TextStyle(
                    color: AppTheme.primaryColor, fontWeight: FontWeight.bold),
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(item.productName,
                    style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: AppTheme.textPrimary),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis),
                Text(
                  '${item.quantity} ${item.unitLabel} × ₹${item.rate.toStringAsFixed(2)}',
                  style: const TextStyle(
                      fontSize: 11, color: AppTheme.textSecondary),
                ),
                if (item.selectedPackingSize != null)
                  Container(
                    margin: const EdgeInsets.only(top: 4),
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(
                      color: AppTheme.primaryColor.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      'Packing: ${item.selectedPackingSize!['size']} ${item.selectedPackingSize!['uom']}',
                      style: const TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w600,
                          color: AppTheme.primaryColor),
                    ),
                  ),
              ],
            ),
          ),
          Text(
            '₹${item.amount.toStringAsFixed(2)}',
            style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.bold,
                color: AppTheme.primaryColor),
          ),
        ],
      ),
    );
  }

  Widget _buildDeliveryTile(DeliveryDisplayItem delivery) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: delivery.isSelf
              ? AppTheme.successColor.withOpacity(0.3)
              : AppTheme.primaryColor.withOpacity(0.3),
        ),
      ),
      child: Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          tilePadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
          childrenPadding:
              const EdgeInsets.only(left: 12, right: 12, bottom: 10),
          leading: Icon(
            delivery.isSelf ? Icons.warehouse : Icons.location_on,
            color:
                delivery.isSelf ? AppTheme.successColor : AppTheme.primaryColor,
            size: 20,
          ),
          title: Text(
            delivery.name,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.bold,
              color: delivery.isSelf
                  ? AppTheme.successColor
                  : AppTheme.primaryColor,
            ),
          ),
          subtitle: Text(
            '${delivery.products.length} items',
            style: const TextStyle(fontSize: 11, color: AppTheme.textSecondary),
          ),
          trailing: Text(
            '₹${delivery.total.toStringAsFixed(2)}',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.bold,
              color: delivery.isSelf
                  ? AppTheme.successColor
                  : AppTheme.primaryColor,
            ),
          ),
          children: delivery.products.map((p) {
            return Container(
              margin: const EdgeInsets.only(bottom: 6),
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppTheme.backgroundColor,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(p.productName,
                            style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: AppTheme.textPrimary),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis),
                        Text('${p.quantity} × ₹${p.price.toStringAsFixed(2)}',
                            style: const TextStyle(
                                fontSize: 11, color: AppTheme.textSecondary)),
                        if (p.selectedPackingSize != null)
                          Container(
                            margin: const EdgeInsets.only(top: 4),
                            padding: const EdgeInsets.symmetric(
                                horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: AppTheme.primaryColor.withOpacity(0.1),
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Text(
                              'Packing: ${p.selectedPackingSize!['size']} ${p.selectedPackingSize!['uom']}',
                              style: const TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w600,
                                  color: AppTheme.primaryColor),
                            ),
                          ),
                      ],
                    ),
                  ),
                  Text('₹${(p.quantity * p.price).toStringAsFixed(2)}',
                      style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: AppTheme.primaryColor)),
                ],
              ),
            );
          }).toList(),
        ),
      ),
    );
  }

  Widget _buildBottomBar() {
    return Consumer<OrderProvider>(
      builder: (context, orderProvider, _) {
        return Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            boxShadow: [
              BoxShadow(
                  color: Colors.black.withOpacity(0.05),
                  blurRadius: 20,
                  offset: const Offset(0, -5))
            ],
          ),
          child: SafeArea(
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text('$_totalItems items',
                          style: const TextStyle(
                              fontSize: 12, color: AppTheme.textSecondary)),
                      Row(
                        children: [
                          const Icon(Icons.currency_rupee,
                              size: 16, color: AppTheme.primaryColor),
                          Flexible(
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                _totalAmount.toStringAsFixed(2),
                                style: const TextStyle(
                                    fontSize: 20,
                                    fontWeight: FontWeight.bold,
                                    color: AppTheme.primaryColor),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                SizedBox(
                  height: 50,
                  child: ElevatedButton(
                    onPressed: (_isSubmitting || orderProvider.isSubmitting)
                        ? null
                        : () => _handleSubmit(orderProvider),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.successColor,
                      padding: const EdgeInsets.symmetric(horizontal: 24),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12)),
                    ),
                    child: (_isSubmitting || orderProvider.isSubmitting)
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                                strokeWidth: 2, color: Colors.white),
                          )
                        : Row(
                            children: [
                              const Icon(Icons.check_circle,
                                  color: Colors.white, size: 20),
                              const SizedBox(width: 8),
                              Text(
                                widget.existingOrder != null
                                    ? 'Update Order'
                                    : 'Confirm & Submit',
                                style: const TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w600,
                                    color: Colors.white),
                              ),
                            ],
                          ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _handleSubmit(OrderProvider orderProvider) async {
    if (widget.orderType == 'SINGLE') {
      await _submitSingle(orderProvider);
    } else {
      await _submitMultiple(orderProvider);
    }
  }

  Future<void> _submitSingle(OrderProvider orderProvider) async {
    final categoryId = widget.distributor.category?.id;
    if (categoryId == null) return;
    final consigneeId =
        widget.isSelfDelivery ? null : widget.selectedConsignee?.id;

    if (widget.existingOrder != null) {
      final items = widget.singleItems.map((i) {
        final m = <String, dynamic>{
          'productId': i.productId,
          'quantity': i.quantity,
        };
        if (i.selectedPackingSize != null) {
          m['selectedPackingSize'] = i.selectedPackingSize;
        }
        return m;
      }).toList();
      final success = await orderProvider.updateOrder(
        widget.existingOrder!.id!,
        widget.distributor.id,
        categoryId,
        items,
        consigneeId: consigneeId,
      );
      if (!mounted) return;
      if (success) {
        _showSuccess('Order updated successfully');
        Navigator.pop(context); // pop confirmation screen
        Navigator.pop(context); // pop create screen
      } else {
        _showError(orderProvider.error ?? 'Failed to update order');
      }
      return;
    }

    final success = await orderProvider.submitOrder(
      widget.distributor.id,
      categoryId,
      consigneeId: consigneeId,
      visitId: widget.visitId,
      freightType: _selectedFreightType,
      remarks: _remarks.isNotEmpty ? _remarks : null,
      shipToName: widget.shipToName,
      shipToAddress: widget.shipToAddress,
    );
    if (!mounted) return;
    if (success) {
      _showSuccessDialog();
    } else {
      _showError(orderProvider.error ?? 'Failed to submit order');
    }
  }

  Future<void> _submitMultiple(OrderProvider orderProvider) async {
    final categoryId = widget.distributor.category?.id;
    if (categoryId == null) return;

    if (widget.existingOrder != null) {
      final success = await orderProvider.updateMultipleOrder(
        widget.existingOrder!.id!,
        widget.distributor.id,
        categoryId,
        widget.deliveries,
      );
      if (!mounted) return;
      if (success) {
        _showSuccess('Order updated successfully');
        Navigator.pop(context);
        Navigator.pop(context);
      } else {
        _showError(orderProvider.error ?? 'Failed to update order');
      }
      return;
    }

    try {
      setState(() => _isSubmitting = true);
      final apiService = ApiService();
      final response = await apiService.post('/sales-orders/multiple', body: {
        'distributorId': widget.distributor.id,
        'categoryId': categoryId,
        'deliveries': widget.deliveries,
        if (_selectedFreightType != null) 'freightType': _selectedFreightType,
        if (_remarks.isNotEmpty) 'remarks': _remarks,
        if (widget.shipToName != null && widget.shipToName!.isNotEmpty)
          'shipToName': widget.shipToName,
        if (widget.shipToAddress != null && widget.shipToAddress!.isNotEmpty)
          'shipToAddress': widget.shipToAddress,
      });
      if (!mounted) return;
      setState(() => _isSubmitting = false);
      if (response['success'] == true) {
        _showSuccessDialog();
      } else {
        _showError(response['message'] ?? 'Failed to submit order');
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _isSubmitting = false);
      _showError(e.toString());
    }
  }

  void _showSuccess(String message) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(message),
      backgroundColor: AppTheme.successColor,
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      margin: const EdgeInsets.all(16),
    ));
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(message),
      backgroundColor: AppTheme.errorColor,
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      margin: const EdgeInsets.all(16),
    ));
  }

  void _showSuccessDialog() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: AppTheme.successColor.withOpacity(0.1),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.check_circle,
                  color: AppTheme.successColor, size: 64),
            ),
            const SizedBox(height: 20),
            Text(
              widget.visitId != null ? 'Order Created!' : 'Order Submitted!',
              style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: AppTheme.textPrimary),
            ),
            const SizedBox(height: 8),
            Text(
              widget.visitId != null
                  ? 'Order created and linked to your visit'
                  : 'Your order has been submitted successfully',
              textAlign: TextAlign.center,
              style:
                  const TextStyle(fontSize: 14, color: AppTheme.textSecondary),
            ),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () {
                  Navigator.pop(context); // close dialog
                  Navigator.pop(context); // pop confirmation screen
                  Navigator.pop(
                      context, true); // pop create screen with success
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.successColor,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                ),
                child: const Text('Done',
                    style: TextStyle(fontSize: 16, color: Colors.white)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Data class for displaying a delivery in the confirmation screen
class DeliveryDisplayItem {
  final String name;
  final bool isSelf;
  final double total;
  final List<DeliveryProductDisplay> products;

  DeliveryDisplayItem({
    required this.name,
    required this.isSelf,
    required this.total,
    required this.products,
  });
}

class DeliveryProductDisplay {
  final String productName;
  final double quantity;
  final double price;
  final Map<String, dynamic>? selectedPackingSize;

  DeliveryProductDisplay({
    required this.productName,
    required this.quantity,
    required this.price,
    this.selectedPackingSize,
  });
}
