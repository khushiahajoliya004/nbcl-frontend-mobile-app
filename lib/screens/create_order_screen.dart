import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../providers/order_provider.dart';
import '../providers/auth_provider.dart';
import '../models/distributor_model.dart';
import '../models/consignee_model.dart';
import '../models/order_model.dart';
import '../models/pincode_model.dart';
import '../services/api_service.dart';
import '../theme/app_theme.dart';
import 'order_confirmation_screen.dart';

class CreateOrderScreen extends StatefulWidget {
  final Distributor distributor;
  final String? visitId;
  final SalesOrder? existingOrder; // Set when editing an existing order

  const CreateOrderScreen(
      {Key? key, required this.distributor, this.visitId, this.existingOrder})
      : super(key: key);

  @override
  State<CreateOrderScreen> createState() => _CreateOrderScreenState();
}

class _CreateOrderScreenState extends State<CreateOrderScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;
  final TextEditingController _searchController = TextEditingController();
  final FocusNode _searchFocusNode = FocusNode();
  String _searchQuery = '';
  bool _isSearchFocused = false;

  // Order type selection
  String _orderType = 'SINGLE'; // SINGLE or MULTIPLE

  // Consignee selection (for single order)
  List<Consignee> _consignees = [];
  Consignee? _selectedConsignee;
  bool _isSelfDelivery = true; // Default to self
  bool _loadingConsignees = false;

  // Ship To
  bool _hasShipTo = false;
  final TextEditingController _shipToNameController = TextEditingController();
  final TextEditingController _shipToAddressController =
      TextEditingController();

  // Multiple deliveries (for multiple order)
  List<DeliveryItem> _deliveries = [];

  // Prefill tracking flags (used when editing an existing order)
  bool _productsLoaded = false;
  bool _consigneesLoaded = false;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );
    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeOut),
    );
    _animationController.forward();

    // Pre-set order type from existing order BEFORE build
    if (widget.existingOrder != null) {
      _orderType = _detectOrderType(widget.existingOrder!);
    }

    // Listen to search focus changes
    _searchFocusNode.addListener(() {
      setState(() {
        _isSearchFocused = _searchFocusNode.hasFocus;
      });
    });

    // Load products with prices for distributor's category
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadProducts();
      _loadConsignees();
    });
  }

  /// Detect whether an existing order is SINGLE or MULTIPLE delivery
  String _detectOrderType(SalesOrder order) {
    final uniqueConsignees =
        order.items.map((i) => i.consigneeId ?? 'self').toSet();
    return uniqueConsignees.length > 1 ? 'MULTIPLE' : 'SINGLE';
  }

  void _loadProducts() {
    final categoryId = widget.distributor.category?.id;
    if (categoryId != null) {
      context
          .read<OrderProvider>()
          .fetchProductsWithPrices(categoryId)
          .then((_) {
        _productsLoaded = true;
        if (widget.existingOrder != null) {
          _tryPrefill();
        }
      });
    }
  }

  /// Called after both products and consignees are loaded â€” ensures full prefill
  void _tryPrefill() {
    if (!_productsLoaded) return;
    if (_orderType == 'MULTIPLE' && !_consigneesLoaded) return;
    _prefillExistingOrder();
  }

  void _prefillExistingOrder() {
    final order = widget.existingOrder!;
    final orderProvider = context.read<OrderProvider>();

    if (_orderType == 'SINGLE') {
      // Pre-fill product quantities for single delivery
      for (final item in order.items) {
        orderProvider.setQuantity(item.productId, item.quantity);
      }
      // Trigger UI rebuild so quantity fields reflect the prefilled values
      if (mounted) setState(() {});
    } else {
      // Pre-fill multiple deliveries grouped by consignee
      final Map<String, DeliveryItem> deliveryMap = {};

      // Build shipTo lookup from orderConsignees
      final Map<String, Map<String, String?>> shipToLookup = {};
      if (order.orderConsignees != null) {
        for (final oc in order.orderConsignees!) {
          final key = oc.consigneeId ?? (oc.isSelfDelivery ? 'self' : '');
          if (key.isNotEmpty) {
            shipToLookup[key] = {
              'name': oc.shipToName,
              'address': oc.shipToAddress,
            };
          }
        }
      }

      for (final item in order.items) {
        final key = item.consigneeId ?? 'self';
        if (!deliveryMap.containsKey(key)) {
          // Find matching consignee from loaded list
          Consignee? matchedConsignee;
          if (item.consigneeId != null) {
            matchedConsignee =
                _consignees.where((c) => c.id == item.consigneeId).firstOrNull;
          }
          final shipTo = shipToLookup[key];
          final hasShip = shipTo != null &&
              ((shipTo['name'] != null && shipTo['name']!.isNotEmpty) ||
                  (shipTo['address'] != null && shipTo['address']!.isNotEmpty));
          deliveryMap[key] = DeliveryItem(
            isSelf: item.consigneeId == null,
            consignee: matchedConsignee,
            hasShipTo: hasShip,
            shipToName: shipTo?['name'],
            shipToAddress: shipTo?['address'],
            products: [],
          );
        }
        deliveryMap[key]!.products.add(
              DeliveryProductItem(
                productId: item.productId,
                quantity: item.quantity,
              ),
            );
      }

      if (mounted) {
        setState(() {
          _deliveries = deliveryMap.values.toList();
        });
      }
    }
  }

  Future<void> _loadConsignees() async {
    if (!mounted) return;
    setState(() {
      _loadingConsignees = true;
    });

    try {
      final apiService = ApiService();
      final response = await apiService.get('/consignees/by-user-districts');

      if (!mounted) return;

      if (response['success'] == true && response['data'] != null) {
        setState(() {
          _consignees = (response['data'] as List<dynamic>)
              .map((c) => Consignee.fromJson(c))
              .toList();
          _loadingConsignees = false;
        });
        _consigneesLoaded = true;
        if (widget.existingOrder != null) {
          _prefillConsignee();
          _tryPrefill();
        }
      } else {
        if (!mounted) return;
        setState(() {
          _consignees = [];
          _loadingConsignees = false;
        });
        _consigneesLoaded = true;
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _consignees = [];
        _loadingConsignees = false;
      });
      _consigneesLoaded = true;
    }
  }

  void _prefillConsignee() {
    final order = widget.existingOrder!;

    if (_orderType == 'SINGLE') {
      // Pre-fill single consignee selection
      if (order.consigneeId != null && _consignees.isNotEmpty) {
        final match =
            _consignees.where((c) => c.id == order.consigneeId).firstOrNull;
        if (match != null && mounted) {
          setState(() {
            _isSelfDelivery = false;
            _selectedConsignee = match;
          });
        }
      } else if (order.consigneeId == null && mounted) {
        setState(() {
          _isSelfDelivery = true;
          _selectedConsignee = null;
        });
      }
    } else {
      // For MULTIPLE: re-run prefill now that consignees are loaded
      // so delivery items get their Consignee objects resolved
      _prefillExistingOrder();
    }
  }

  @override
  void dispose() {
    _animationController.dispose();
    _searchController.dispose();
    _searchFocusNode.dispose();
    _shipToNameController.dispose();
    _shipToAddressController.dispose();
    super.dispose();
  }

  Future<void> _onRefresh() async {
    _loadProducts();
    await _loadConsignees();
  }

  @override
  Widget build(BuildContext context) {
    // Show loading overlay in edit mode while products/consignees are still loading
    final bool isEditLoading = widget.existingOrder != null &&
        (!_productsLoaded || (_orderType == 'MULTIPLE' && !_consigneesLoaded));

    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      body: SafeArea(
        child: Stack(
          children: [
            FadeTransition(
              opacity: _fadeAnimation,
              child: Column(
                children: [
                  _buildHeader(),
                  _buildOrderTypeToggle(),
                  if (_orderType == 'SINGLE') _buildSearchBar(),
                  // Scrollable content with pull-to-refresh
                  Expanded(
                    child: RefreshIndicator(
                      onRefresh: _onRefresh,
                      color: AppTheme.primaryColor,
                      child: SingleChildScrollView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        child: Column(
                          children: [
                            if (_orderType == 'SINGLE') ...[
                              if (!_isSearchFocused) _buildConsigneeSelector(),
                              if (!_isSearchFocused) _buildShipToSection(),
                              _buildProductsList(),
                            ] else ...[
                              _buildMultipleDeliveriesList(),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ),
                  // Fixed bottom bar
                  _buildBottomBar(),
                ],
              ),
            ),
            // Loading overlay while auto-filling edit data
            if (isEditLoading)
              Container(
                color: Colors.black.withOpacity(0.35),
                child: const Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      CircularProgressIndicator(
                        valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                      ),
                      SizedBox(height: 16),
                      Text(
                        'Loading order details...',
                        style: TextStyle(color: Colors.white, fontSize: 14),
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
              child: const Icon(
                Icons.arrow_back_ios_new,
                color: AppTheme.textPrimary,
                size: 20,
              ),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  widget.existingOrder != null ? 'Edit Order' : 'Create Order',
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: AppTheme.textPrimary,
                  ),
                ),
                Text(
                  widget.existingOrder != null
                      ? widget.existingOrder!.orderNo ?? 'Modify order details'
                      : 'Select products and quantities',
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppTheme.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildOrderTypeToggle() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Order Type *',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: AppTheme.textPrimary,
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: GestureDetector(
                  onTap: () {
                    setState(() {
                      _orderType = 'SINGLE';
                      _deliveries.clear();
                    });
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    decoration: BoxDecoration(
                      color: _orderType == 'SINGLE'
                          ? AppTheme.primaryColor.withOpacity(0.1)
                          : AppTheme.backgroundColor,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: _orderType == 'SINGLE'
                            ? AppTheme.primaryColor
                            : Colors.grey[300]!,
                        width: 2,
                      ),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.shopping_bag,
                          color: _orderType == 'SINGLE'
                              ? AppTheme.primaryColor
                              : AppTheme.textSecondary,
                          size: 20,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          'Single',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: _orderType == 'SINGLE'
                                ? AppTheme.primaryColor
                                : AppTheme.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: GestureDetector(
                  onTap: () {
                    setState(() {
                      _orderType = 'MULTIPLE';
                      // Initialize with one empty delivery
                      if (_deliveries.isEmpty) {
                        _deliveries.add(DeliveryItem());
                      }
                    });
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    decoration: BoxDecoration(
                      color: _orderType == 'MULTIPLE'
                          ? AppTheme.successColor.withOpacity(0.1)
                          : AppTheme.backgroundColor,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: _orderType == 'MULTIPLE'
                            ? AppTheme.successColor
                            : Colors.grey[300]!,
                        width: 2,
                      ),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.shopping_cart,
                          color: _orderType == 'MULTIPLE'
                              ? AppTheme.successColor
                              : AppTheme.textSecondary,
                          size: 20,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          'Multiple',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: _orderType == 'MULTIPLE'
                                ? AppTheme.successColor
                                : AppTheme.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildDistributorInfo() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20),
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
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 50,
            height: 50,
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.2),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Center(
              child: Text(
                widget.distributor.name[0].toUpperCase(),
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  widget.distributor.name,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 2),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.2),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        widget.distributor.code,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                        ),
                      ),
                    ),
                    if (widget.distributor.category != null) ...[
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 2),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.2),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          widget.distributor.category!.name,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildConsigneeSelector() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 15, vertical: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: AppTheme.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: AppTheme.primaryColor.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(
                  Icons.local_shipping_outlined,
                  color: AppTheme.primaryColor,
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Text(
                  'Delivery To',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.textPrimary,
                  ),
                ),
              ),
              // Add Consignee Button
              GestureDetector(
                onTap: _showCreateConsigneeDialog,
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: AppTheme.successColor,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.add, color: Colors.white, size: 16),
                      SizedBox(width: 4),
                      Text(
                        'Add Consignee',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          // Self option
          GestureDetector(
            onTap: () {
              setState(() {
                _isSelfDelivery = true;
                _selectedConsignee = null;
              });
            },
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: _isSelfDelivery
                    ? AppTheme.primaryColor.withOpacity(0.1)
                    : Colors.grey.withOpacity(0.05),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: _isSelfDelivery
                      ? AppTheme.primaryColor
                      : Colors.grey.withOpacity(0.2),
                  width: _isSelfDelivery ? 2 : 1,
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    _isSelfDelivery
                        ? Icons.radio_button_checked
                        : Icons.radio_button_off,
                    color: _isSelfDelivery
                        ? AppTheme.primaryColor
                        : AppTheme.textSecondary,
                    size: 22,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Self (Distributor)',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: AppTheme.textPrimary,
                          ),
                        ),
                        Text(
                          'Deliver to ${widget.distributor.name}',
                          style: TextStyle(
                            fontSize: 11,
                            color: AppTheme.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          // Consignee dropdown - always show
          const SizedBox(height: 12),
          GestureDetector(
            onTap: () {
              if (!_loadingConsignees && _consignees.isNotEmpty) {
                _showConsigneeBottomSheet();
              } else if (!_loadingConsignees && _consignees.isEmpty) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: const Text(
                        'No consignees available. Please add a consignee first.'),
                    backgroundColor: AppTheme.warningColor,
                    behavior: SnackBarBehavior.floating,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12)),
                    margin: const EdgeInsets.all(16),
                  ),
                );
              }
            },
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: !_isSelfDelivery
                    ? AppTheme.primaryColor.withOpacity(0.1)
                    : Colors.grey.withOpacity(0.05),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: !_isSelfDelivery
                      ? AppTheme.primaryColor
                      : Colors.grey.withOpacity(0.2),
                  width: !_isSelfDelivery ? 2 : 1,
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    !_isSelfDelivery
                        ? Icons.radio_button_checked
                        : Icons.radio_button_off,
                    color: !_isSelfDelivery
                        ? AppTheme.primaryColor
                        : AppTheme.textSecondary,
                    size: 22,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _loadingConsignees
                        ? const Text(
                            'Loading consignees...',
                            style: TextStyle(
                              fontSize: 14,
                              color: AppTheme.textSecondary,
                            ),
                          )
                        : Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                _selectedConsignee != null
                                    ? _selectedConsignee!.name
                                    : _consignees.isEmpty
                                        ? 'No Consignees Available'
                                        : 'Select Consignee',
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                  color: _selectedConsignee != null
                                      ? AppTheme.textPrimary
                                      : _consignees.isEmpty
                                          ? AppTheme.errorColor
                                          : AppTheme.textSecondary,
                                ),
                              ),
                              if (_selectedConsignee != null)
                                Text(
                                  '${_selectedConsignee!.city}, ${_selectedConsignee!.state}',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: AppTheme.textSecondary,
                                  ),
                                )
                              else
                                Text(
                                  _consignees.isEmpty
                                      ? 'Click "Add" button to create'
                                      : '${_consignees.length} consignees available',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: _consignees.isEmpty
                                        ? AppTheme.errorColor
                                        : AppTheme.textSecondary,
                                  ),
                                ),
                            ],
                          ),
                  ),
                  if (!_loadingConsignees && _consignees.isNotEmpty)
                    const Icon(
                      Icons.keyboard_arrow_down,
                      color: AppTheme.textSecondary,
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildShipToSection() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 15, vertical: 6),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: AppTheme.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.orange.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(
                  Icons.location_on_outlined,
                  color: Colors.orange,
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Text(
                  'Ship To (Different Address)',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.textPrimary,
                  ),
                ),
              ),
              Switch(
                value: _hasShipTo,
                onChanged: (val) {
                  setState(() {
                    _hasShipTo = val;
                    if (!val) {
                      _shipToNameController.clear();
                      _shipToAddressController.clear();
                    }
                  });
                },
                activeColor: Colors.orange,
              ),
            ],
          ),
          if (_hasShipTo) ...[
            const SizedBox(height: 14),
            TextField(
              controller: _shipToNameController,
              decoration: InputDecoration(
                labelText: 'Ship To Name *',
                hintText: 'Enter name',
                filled: true,
                fillColor: AppTheme.backgroundColor,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: Colors.grey[300]!),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: Colors.grey[300]!),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: Colors.orange, width: 2),
                ),
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              ),
              style: const TextStyle(fontSize: 14),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _shipToAddressController,
              maxLines: 2,
              decoration: InputDecoration(
                labelText: 'Ship To Address *',
                hintText: 'Enter full address',
                filled: true,
                fillColor: AppTheme.backgroundColor,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: Colors.grey[300]!),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: Colors.grey[300]!),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: Colors.orange, width: 2),
                ),
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              ),
              style: const TextStyle(fontSize: 14),
            ),
          ],
        ],
      ),
    );
  }

  void _showConsigneeBottomSheet() {
    final consigneeSearchController = TextEditingController();
    String consigneeSearchQuery = '';

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => StatefulBuilder(
        builder: (context, setModalState) {
          // Filter consignees based on search
          final filteredConsignees = _consignees.where((c) {
            return c.name
                    .toLowerCase()
                    .contains(consigneeSearchQuery.toLowerCase()) ||
                c.code
                    .toLowerCase()
                    .contains(consigneeSearchQuery.toLowerCase()) ||
                c.city
                    .toLowerCase()
                    .contains(consigneeSearchQuery.toLowerCase());
          }).toList();

          return Container(
            height: MediaQuery.of(context).size.height * 0.7,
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
                    color: Colors.grey[300],
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(20),
                  child: Row(
                    children: [
                      const Text(
                        'Select Consignee',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: AppTheme.textPrimary,
                        ),
                      ),
                      const Spacer(),
                      IconButton(
                        onPressed: () => Navigator.pop(context),
                        icon: const Icon(Icons.close),
                      ),
                    ],
                  ),
                ),
                // Search Bar
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Container(
                    decoration: BoxDecoration(
                      color: AppTheme.backgroundColor,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: consigneeSearchQuery.isNotEmpty
                            ? AppTheme.primaryColor.withOpacity(0.3)
                            : AppTheme.dividerColor.withOpacity(0.3),
                        width: 1.5,
                      ),
                    ),
                    child: TextField(
                      controller: consigneeSearchController,
                      onChanged: (value) {
                        setModalState(() {
                          consigneeSearchQuery = value;
                        });
                      },
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                        color: AppTheme.textPrimary,
                      ),
                      decoration: InputDecoration(
                        hintText: 'Search by name, code or city...',
                        hintStyle: TextStyle(
                          color: AppTheme.textLight,
                          fontSize: 13,
                          fontWeight: FontWeight.w400,
                        ),
                        prefixIcon: Container(
                          margin: const EdgeInsets.all(8),
                          padding: const EdgeInsets.all(6),
                          decoration: BoxDecoration(
                            color: AppTheme.primaryColor.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: const Icon(
                            Icons.search_rounded,
                            color: AppTheme.primaryColor,
                            size: 18,
                          ),
                        ),
                        suffixIcon: consigneeSearchQuery.isNotEmpty
                            ? IconButton(
                                icon: Container(
                                  padding: const EdgeInsets.all(4),
                                  decoration: BoxDecoration(
                                    color: AppTheme.errorColor.withOpacity(0.1),
                                    shape: BoxShape.circle,
                                  ),
                                  child: const Icon(
                                    Icons.close,
                                    color: AppTheme.errorColor,
                                    size: 14,
                                  ),
                                ),
                                onPressed: () {
                                  consigneeSearchController.clear();
                                  setModalState(() {
                                    consigneeSearchQuery = '';
                                  });
                                },
                              )
                            : null,
                        border: InputBorder.none,
                        contentPadding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 12),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                // Results count
                if (consigneeSearchQuery.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: Row(
                      children: [
                        Text(
                          '${filteredConsignees.length} result${filteredConsignees.length != 1 ? 's' : ''} found',
                          style: TextStyle(
                            fontSize: 12,
                            color: AppTheme.textSecondary,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                if (consigneeSearchQuery.isNotEmpty) const SizedBox(height: 8),
                Expanded(
                  child: filteredConsignees.isEmpty
                      ? Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.search_off_rounded,
                                size: 64,
                                color: AppTheme.textLight,
                              ),
                              const SizedBox(height: 16),
                              const Text(
                                'No consignees found',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w600,
                                  color: AppTheme.textPrimary,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                'Try a different search term',
                                style: TextStyle(
                                  fontSize: 13,
                                  color: AppTheme.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        )
                      : ListView.builder(
                          padding: const EdgeInsets.symmetric(horizontal: 20),
                          itemCount: filteredConsignees.length,
                          itemBuilder: (context, index) {
                            final consignee = filteredConsignees[index];
                            final isSelected =
                                _selectedConsignee?.id == consignee.id;

                            return GestureDetector(
                              onTap: () {
                                setState(() {
                                  _selectedConsignee = consignee;
                                  _isSelfDelivery = false;
                                });
                                Navigator.pop(context);
                              },
                              child: Container(
                                margin: const EdgeInsets.only(bottom: 12),
                                padding: const EdgeInsets.all(16),
                                decoration: BoxDecoration(
                                  color: isSelected
                                      ? AppTheme.primaryColor.withOpacity(0.1)
                                      : Colors.grey.withOpacity(0.05),
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    color: isSelected
                                        ? AppTheme.primaryColor
                                        : Colors.transparent,
                                    width: 2,
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    Container(
                                      width: 44,
                                      height: 44,
                                      decoration: BoxDecoration(
                                        color: AppTheme.primaryColor
                                            .withOpacity(0.1),
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                      child: Center(
                                        child: Text(
                                          consignee.name[0].toUpperCase(),
                                          style: const TextStyle(
                                            color: AppTheme.primaryColor,
                                            fontSize: 18,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            consignee.name,
                                            style: const TextStyle(
                                              fontSize: 14,
                                              fontWeight: FontWeight.w600,
                                              color: AppTheme.textPrimary,
                                            ),
                                          ),
                                          const SizedBox(height: 2),
                                          Text(
                                            '${consignee.city}, ${consignee.state}',
                                            style: TextStyle(
                                              fontSize: 12,
                                              color: AppTheme.textSecondary,
                                            ),
                                          ),
                                          if (consignee.code.isNotEmpty)
                                            Text(
                                              consignee.code,
                                              style: TextStyle(
                                                fontSize: 11,
                                                color: AppTheme.textLight,
                                              ),
                                            ),
                                        ],
                                      ),
                                    ),
                                    if (isSelected)
                                      const Icon(
                                        Icons.check_circle,
                                        color: AppTheme.primaryColor,
                                      ),
                                  ],
                                ),
                              ),
                            );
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

  void _showCreateConsigneeDialog() {
    final nameController = TextEditingController();
    final addressController = TextEditingController();
    final cityController = TextEditingController();
    final stateController = TextEditingController();
    final phoneController = TextEditingController();
    final gstController = TextEditingController();
    final ifmsCodeController = TextEditingController();
    final pincodeSearchController = TextEditingController();

    List<Pincode> allPincodes = [];
    List<Pincode> filteredPincodes = [];
    Pincode? selectedPincode;
    bool isLoadingPincodes = true;
    bool isCreating = false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            // Load pincodes when dialog opens (only once)
            if (isLoadingPincodes && allPincodes.isEmpty) {
              Future.microtask(() async {
                try {
                  final apiService = ApiService();
                  // Changed to get pincodes from user's assigned districts
                  final response = await apiService
                      .get('/user-district-mapping/my-pincodes');

                  if (response['success'] == true && response['data'] != null) {
                    final List<dynamic> data = response['data'];
                    allPincodes =
                        data.map((json) => Pincode.fromJson(json)).toList();
                    filteredPincodes = allPincodes;
                  }
                } catch (e) {
                  print('Error loading pincodes: $e');
                } finally {
                  if (context.mounted) {
                    setModalState(() => isLoadingPincodes = false);
                  }
                }
              });
            }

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
                      color: Colors.grey[300],
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(20),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: AppTheme.successColor.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: const Icon(
                            Icons.person_add,
                            color: AppTheme.successColor,
                            size: 20,
                          ),
                        ),
                        const SizedBox(width: 12),
                        const Expanded(
                          child: Text(
                            'Create New Consignee',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: AppTheme.textPrimary,
                            ),
                          ),
                        ),
                        IconButton(
                          onPressed: () => Navigator.pop(context),
                          icon: const Icon(Icons.close),
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Distributor info
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: AppTheme.primaryColor.withOpacity(0.1),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Row(
                              children: [
                                const Icon(Icons.store,
                                    color: AppTheme.primaryColor, size: 20),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    'For: ${widget.distributor.name}',
                                    style: const TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w500,
                                      color: AppTheme.primaryColor,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 16),
                          _buildFormField(
                              'Name *', nameController, 'Enter consignee name'),
                          _buildFormField(
                              'Phone *', phoneController, 'Enter phone number',
                              keyboardType: TextInputType.phone),
                          _buildFormField('GST Number *', gstController,
                              'Enter GST number'),
                          _buildFormField('IFMS Code', ifmsCodeController,
                              'Enter IFMS code (optional)'),
                          _buildFormField(
                              'Address', addressController, 'Enter address',
                              maxLines: 2),

                          // Pincode Dropdown
                          Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Pincode *',
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                    color: AppTheme.textPrimary,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                GestureDetector(
                                  onTap: () {
                                    if (isLoadingPincodes) {
                                      ScaffoldMessenger.of(context)
                                          .showSnackBar(
                                        SnackBar(
                                          content:
                                              const Text('Loading pincodes...'),
                                          backgroundColor:
                                              AppTheme.warningColor,
                                          behavior: SnackBarBehavior.floating,
                                          shape: RoundedRectangleBorder(
                                              borderRadius:
                                                  BorderRadius.circular(12)),
                                          margin: const EdgeInsets.all(16),
                                        ),
                                      );
                                      return;
                                    }
                                    if (allPincodes.isEmpty) {
                                      ScaffoldMessenger.of(context)
                                          .showSnackBar(
                                        SnackBar(
                                          content: const Text(
                                              'No pincodes assigned to you. Please contact admin.'),
                                          backgroundColor: AppTheme.errorColor,
                                          behavior: SnackBarBehavior.floating,
                                          shape: RoundedRectangleBorder(
                                              borderRadius:
                                                  BorderRadius.circular(12)),
                                          margin: const EdgeInsets.all(16),
                                        ),
                                      );
                                      return;
                                    }
                                    _showPincodeSelectionDialog(
                                      context,
                                      allPincodes,
                                      (pincode) {
                                        setModalState(() {
                                          selectedPincode = pincode;
                                          // Auto-fill city and state
                                          cityController.text =
                                              pincode.district;
                                          stateController.text = pincode.state;
                                        });
                                      },
                                    );
                                  },
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 16, vertical: 14),
                                    decoration: BoxDecoration(
                                      color: AppTheme.backgroundColor,
                                      borderRadius: BorderRadius.circular(12),
                                      border: Border.all(
                                        color: selectedPincode != null
                                            ? AppTheme.primaryColor
                                            : Colors.grey[300]!,
                                      ),
                                    ),
                                    child: Row(
                                      children: [
                                        Expanded(
                                          child: Text(
                                            isLoadingPincodes
                                                ? 'Loading pincodes...'
                                                : allPincodes.isEmpty
                                                    ? 'No pincodes assigned'
                                                    : selectedPincode != null
                                                        ? '${selectedPincode!.pincode} - ${selectedPincode!.district}, ${selectedPincode!.state}'
                                                        : 'Select pincode',
                                            style: TextStyle(
                                              fontSize: 14,
                                              color: isLoadingPincodes
                                                  ? AppTheme.textSecondary
                                                  : allPincodes.isEmpty
                                                      ? AppTheme.errorColor
                                                      : selectedPincode != null
                                                          ? AppTheme.textPrimary
                                                          : AppTheme.textLight,
                                            ),
                                          ),
                                        ),
                                        Icon(
                                          Icons.arrow_drop_down,
                                          color: AppTheme.textSecondary,
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),

                          _buildFormField('City *', cityController,
                              'Auto-filled from pincode',
                              enabled: false),
                          _buildFormField('State *', stateController,
                              'Auto-filled from pincode',
                              enabled: false),
                          const SizedBox(height: 20),
                        ],
                      ),
                    ),
                  ),
                  // Submit Button
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.05),
                          blurRadius: 10,
                          offset: const Offset(0, -5),
                        ),
                      ],
                    ),
                    child: SafeArea(
                      child: SizedBox(
                        width: double.infinity,
                        height: 50,
                        child: ElevatedButton(
                          onPressed: isCreating
                              ? null
                              : () async {
                                  // Validate required fields
                                  if (nameController.text.trim().isEmpty ||
                                      phoneController.text.trim().isEmpty ||
                                      gstController.text.trim().isEmpty ||
                                      selectedPincode == null) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: const Text(
                                            'Please fill all required fields'),
                                        backgroundColor: AppTheme.errorColor,
                                        behavior: SnackBarBehavior.floating,
                                        shape: RoundedRectangleBorder(
                                            borderRadius:
                                                BorderRadius.circular(12)),
                                        margin: const EdgeInsets.all(16),
                                      ),
                                    );
                                    return;
                                  }

                                  setModalState(() => isCreating = true);

                                  try {
                                    final apiService = ApiService();

                                    final body = {
                                      'name': nameController.text.trim(),
                                      'phone': phoneController.text.trim(),
                                      'gstNumber': gstController.text.trim(),
                                      'address': addressController.text.trim(),
                                      'pincodeId': selectedPincode!.id,
                                      'distributorId': widget.distributor.id,
                                    };

                                    // Add IFMS code if provided
                                    if (ifmsCodeController.text
                                        .trim()
                                        .isNotEmpty) {
                                      body['ifmsCode'] =
                                          ifmsCodeController.text.trim();
                                    }

                                    final response = await apiService
                                        .post('/consignees', body: body);

                                    if (response['success'] == true &&
                                        response['data'] != null) {
                                      final newConsignee =
                                          Consignee.fromJson(response['data']);
                                      Navigator.pop(context);

                                      // Immediately add to local list so it shows right away
                                      setState(() {
                                        _consignees = [
                                          ..._consignees,
                                          newConsignee
                                        ];
                                        _selectedConsignee = newConsignee;
                                        _isSelfDelivery = false;
                                      });

                                      // Also refresh from server in background
                                      _loadConsignees().then((_) {
                                        // Re-select after reload in case list changed
                                        final match = _consignees
                                            .where(
                                                (c) => c.id == newConsignee.id)
                                            .firstOrNull;
                                        if (match != null && mounted) {
                                          setState(() {
                                            _selectedConsignee = match;
                                            _isSelfDelivery = false;
                                          });
                                        }
                                      });

                                      if (mounted) {
                                        ScaffoldMessenger.of(context)
                                            .showSnackBar(
                                          SnackBar(
                                            content: Row(
                                              children: [
                                                const Icon(Icons.check_circle,
                                                    color: Colors.white),
                                                const SizedBox(width: 8),
                                                Expanded(
                                                    child: Text(
                                                        'Consignee "${newConsignee.name}" created successfully')),
                                              ],
                                            ),
                                            backgroundColor:
                                                AppTheme.successColor,
                                            behavior: SnackBarBehavior.floating,
                                            shape: RoundedRectangleBorder(
                                                borderRadius:
                                                    BorderRadius.circular(12)),
                                            margin: const EdgeInsets.all(16),
                                          ),
                                        );
                                      }
                                    } else {
                                      throw Exception(response['message'] ??
                                          'Failed to create consignee');
                                    }
                                  } catch (e) {
                                    setModalState(() => isCreating = false);
                                    if (mounted) {
                                      ScaffoldMessenger.of(context)
                                          .showSnackBar(
                                        SnackBar(
                                          content: Row(
                                            children: [
                                              const Icon(Icons.error_outline,
                                                  color: Colors.white),
                                              const SizedBox(width: 8),
                                              Expanded(
                                                  child: Text('Error: $e')),
                                            ],
                                          ),
                                          backgroundColor: AppTheme.errorColor,
                                          behavior: SnackBarBehavior.floating,
                                          shape: RoundedRectangleBorder(
                                              borderRadius:
                                                  BorderRadius.circular(12)),
                                          margin: const EdgeInsets.all(16),
                                        ),
                                      );
                                    }
                                  }
                                },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppTheme.successColor,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          child: isCreating
                              ? const SizedBox(
                                  width: 24,
                                  height: 24,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    valueColor: AlwaysStoppedAnimation<Color>(
                                        Colors.white),
                                  ),
                                )
                              : const Text(
                                  'Create Consignee',
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  void _showPincodeSelectionDialog(
    BuildContext context,
    List<Pincode> pincodes,
    Function(Pincode) onSelect,
  ) {
    final searchController = TextEditingController();
    List<Pincode> filteredPincodes = pincodes;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => Container(
          height: MediaQuery.of(context).size.height * 0.75,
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
                  color: Colors.grey[300],
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  children: [
                    Row(
                      children: [
                        const Expanded(
                          child: Text(
                            'Select Pincode',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: AppTheme.textPrimary,
                            ),
                          ),
                        ),
                        IconButton(
                          onPressed: () => Navigator.pop(context),
                          icon: const Icon(Icons.close),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: searchController,
                      onChanged: (value) {
                        setDialogState(() {
                          if (value.isEmpty) {
                            filteredPincodes = pincodes;
                          } else {
                            filteredPincodes = pincodes
                                .where((p) =>
                                    p.pincode.contains(value) ||
                                    p.district
                                        .toLowerCase()
                                        .contains(value.toLowerCase()) ||
                                    p.state
                                        .toLowerCase()
                                        .contains(value.toLowerCase()))
                                .toList();
                          }
                        });
                      },
                      decoration: InputDecoration(
                        hintText: 'Search by pincode, city, or state',
                        hintStyle:
                            TextStyle(color: AppTheme.textLight, fontSize: 14),
                        filled: true,
                        fillColor: AppTheme.backgroundColor,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide.none,
                        ),
                        prefixIcon: const Icon(Icons.search,
                            color: AppTheme.textSecondary),
                        suffixIcon: searchController.text.isNotEmpty
                            ? IconButton(
                                icon: const Icon(Icons.clear,
                                    color: AppTheme.textSecondary),
                                onPressed: () {
                                  searchController.clear();
                                  setDialogState(() {
                                    filteredPincodes = pincodes;
                                  });
                                },
                              )
                            : null,
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: filteredPincodes.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.search_off,
                                size: 64, color: AppTheme.textLight),
                            const SizedBox(height: 16),
                            Text(
                              'No pincodes found',
                              style: TextStyle(
                                fontSize: 16,
                                color: AppTheme.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        itemCount: filteredPincodes.length,
                        itemBuilder: (context, index) {
                          final pincode = filteredPincodes[index];
                          return Container(
                            margin: const EdgeInsets.only(bottom: 8),
                            decoration: BoxDecoration(
                              color: AppTheme.backgroundColor,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: ListTile(
                              onTap: () {
                                onSelect(pincode);
                                Navigator.pop(context);
                              },
                              leading: Container(
                                padding: const EdgeInsets.all(8),
                                decoration: BoxDecoration(
                                  color: AppTheme.primaryColor.withOpacity(0.1),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: const Icon(
                                  Icons.location_on,
                                  color: AppTheme.primaryColor,
                                  size: 20,
                                ),
                              ),
                              title: Text(
                                pincode.pincode,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w600,
                                  fontSize: 15,
                                ),
                              ),
                              subtitle: Text(
                                '${pincode.district}, ${pincode.state}',
                                style: TextStyle(
                                  fontSize: 13,
                                  color: AppTheme.textSecondary,
                                ),
                              ),
                              trailing: const Icon(
                                Icons.arrow_forward_ios,
                                size: 16,
                                color: AppTheme.textSecondary,
                              ),
                            ),
                          );
                        },
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFormField(
    String label,
    TextEditingController controller,
    String hint, {
    TextInputType keyboardType = TextInputType.text,
    int maxLines = 1,
    bool enabled = true,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: AppTheme.textPrimary,
            ),
          ),
          const SizedBox(height: 6),
          TextField(
            controller: controller,
            keyboardType: keyboardType,
            maxLines: maxLines,
            enabled: enabled,
            decoration: InputDecoration(
              hintText: hint,
              hintStyle: TextStyle(color: AppTheme.textLight, fontSize: 14),
              filled: true,
              fillColor: enabled ? AppTheme.backgroundColor : Colors.grey[200],
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: BorderSide.none,
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide:
                    const BorderSide(color: AppTheme.primaryColor, width: 1.5),
              ),
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSearchBar() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 10),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.06),
              blurRadius: 12,
              offset: const Offset(0, 3),
            ),
          ],
          border: Border.all(
            color: _searchQuery.isNotEmpty || _isSearchFocused
                ? AppTheme.primaryColor.withOpacity(0.3)
                : AppTheme.dividerColor.withOpacity(0.3),
            width: 1.5,
          ),
        ),
        child: TextField(
          controller: _searchController,
          focusNode: _searchFocusNode,
          onChanged: (value) {
            setState(() {
              _searchQuery = value.toLowerCase();
            });
          },
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w500,
            color: AppTheme.textPrimary,
          ),
          decoration: InputDecoration(
            hintText: 'Search products...',
            hintStyle: TextStyle(
              color: AppTheme.textLight,
              fontSize: 14,
              fontWeight: FontWeight.w400,
            ),
            prefixIcon: Container(
              margin: const EdgeInsets.all(10),
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    AppTheme.primaryColor.withOpacity(0.15),
                    const Color(0xFF764BA2).withOpacity(0.15),
                  ],
                ),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(
                Icons.search_rounded,
                color: AppTheme.primaryColor,
                size: 20,
              ),
            ),
            suffixIcon: _searchQuery.isNotEmpty
                ? IconButton(
                    icon: Container(
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        color: AppTheme.errorColor.withOpacity(0.1),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.close,
                        color: AppTheme.errorColor,
                        size: 16,
                      ),
                    ),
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
                const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
          ),
        ),
      ),
    );
  }

  Widget _buildMultipleDeliveriesList() {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Deliveries',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: AppTheme.textPrimary,
            ),
          ),
          const SizedBox(height: 12),
          ListView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: _deliveries.length,
            itemBuilder: (context, index) {
              return _buildDeliveryCard(index);
            },
          ),
          const SizedBox(height: 12),
          ElevatedButton.icon(
            onPressed: () {
              setState(() {
                _deliveries.add(DeliveryItem());
              });
            },
            icon: const Icon(Icons.add),
            label: const Text('New Consignee Order'),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.primaryColor,
              minimumSize: const Size(double.infinity, 50),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDeliveryCard(int index) {
    final delivery = _deliveries[index];
    final orderProvider = context.watch<OrderProvider>();
    final products = orderProvider.products;
    final categoryId = widget.distributor.category?.id ?? '';

    // Calculate delivery total
    double deliveryTotal = 0;
    for (var productItem in delivery.products) {
      final product =
          products.firstWhere((p) => p.product.id == productItem.productId);
      final price = product.getPriceForCategory(categoryId);
      deliveryTotal += price * productItem.quantity;
    }

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Delivery #${index + 1}',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: AppTheme.textPrimary,
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.delete, color: Colors.red),
                  onPressed: () {
                    setState(() {
                      _deliveries.removeAt(index);
                    });
                  },
                ),
              ],
            ),
            const SizedBox(height: 12),
            // Delivery Type Toggle
            Row(
              children: [
                Expanded(
                  child: GestureDetector(
                    onTap: () {
                      setState(() {
                        delivery.isSelf = false;
                        delivery.selfNote = null;
                      });
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      decoration: BoxDecoration(
                        color: !delivery.isSelf
                            ? AppTheme.primaryColor.withOpacity(0.1)
                            : Colors.grey[100],
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: !delivery.isSelf
                              ? AppTheme.primaryColor
                              : Colors.grey[300]!,
                          width: 2,
                        ),
                      ),
                      child: Text(
                        'Consignee',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: !delivery.isSelf
                              ? AppTheme.primaryColor
                              : AppTheme.textSecondary,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: GestureDetector(
                    onTap: () {
                      setState(() {
                        delivery.isSelf = true;
                        delivery.consignee = null;
                      });
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      decoration: BoxDecoration(
                        color: delivery.isSelf
                            ? AppTheme.successColor.withOpacity(0.1)
                            : Colors.grey[100],
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: delivery.isSelf
                              ? AppTheme.successColor
                              : Colors.grey[300]!,
                          width: 2,
                        ),
                      ),
                      child: Text(
                        'Self',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: delivery.isSelf
                              ? AppTheme.successColor
                              : AppTheme.textSecondary,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            // Consignee Selection or Self Note
            if (!delivery.isSelf) ...[
              const Text(
                'Select Consignee *',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: AppTheme.textPrimary,
                ),
              ),
              const SizedBox(height: 8),
              GestureDetector(
                onTap: () => _showConsigneeSelectionBottomSheet(delivery),
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: Colors.grey[300]!),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          delivery.consignee?.name ?? 'Choose consignee',
                          style: TextStyle(
                            fontSize: 14,
                            color: delivery.consignee != null
                                ? AppTheme.textPrimary
                                : AppTheme.textSecondary,
                          ),
                        ),
                      ),
                      const Icon(Icons.arrow_drop_down,
                          color: AppTheme.textSecondary),
                    ],
                  ),
                ),
              ),
            ] else ...[
              const Text(
                'Delivery Note *',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: AppTheme.textPrimary,
                ),
              ),
              const SizedBox(height: 8),
              TextField(
                decoration: InputDecoration(
                  hintText: 'e.g., Warehouse A, Retail Store',
                  filled: true,
                  fillColor: Colors.white,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: BorderSide(color: Colors.grey[300]!),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: BorderSide(color: Colors.grey[300]!),
                  ),
                ),
                onChanged: (value) {
                  delivery.selfNote = value;
                },
              ),
            ],
            const SizedBox(height: 16),
            // Ship To checkbox
            Row(
              children: [
                SizedBox(
                  width: 24,
                  height: 24,
                  child: Checkbox(
                    value: delivery.hasShipTo,
                    activeColor: const Color(0xFF0284C7),
                    onChanged: (val) {
                      setState(() {
                        delivery.hasShipTo = val ?? false;
                        if (!delivery.hasShipTo) {
                          delivery.shipToName = null;
                          delivery.shipToAddress = null;
                        }
                      });
                    },
                  ),
                ),
                const SizedBox(width: 8),
                GestureDetector(
                  onTap: () {
                    setState(() {
                      delivery.hasShipTo = !delivery.hasShipTo;
                      if (!delivery.hasShipTo) {
                        delivery.shipToName = null;
                        delivery.shipToAddress = null;
                      }
                    });
                  },
                  child: const Text(
                    'Ship To (Different Address)',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: AppTheme.textPrimary,
                    ),
                  ),
                ),
              ],
            ),
            if (delivery.hasShipTo) ...[
              const SizedBox(height: 10),
              TextField(
                decoration: InputDecoration(
                  hintText: 'Ship To Name',
                  hintStyle: TextStyle(color: Colors.grey[400], fontSize: 13),
                  filled: true,
                  fillColor: Colors.white,
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                    borderSide: BorderSide(color: Colors.grey[300]!),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                    borderSide: BorderSide(color: Colors.grey[300]!),
                  ),
                ),
                style: const TextStyle(fontSize: 13),
                controller:
                    TextEditingController(text: delivery.shipToName ?? '')
                      ..selection = TextSelection.collapsed(
                          offset: delivery.shipToName?.length ?? 0),
                onChanged: (value) {
                  delivery.shipToName = value.isEmpty ? null : value;
                },
              ),
              const SizedBox(height: 8),
              TextField(
                decoration: InputDecoration(
                  hintText: 'Ship To Address',
                  hintStyle: TextStyle(color: Colors.grey[400], fontSize: 13),
                  filled: true,
                  fillColor: Colors.white,
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                    borderSide: BorderSide(color: Colors.grey[300]!),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                    borderSide: BorderSide(color: Colors.grey[300]!),
                  ),
                ),
                style: const TextStyle(fontSize: 13),
                maxLines: 2,
                controller:
                    TextEditingController(text: delivery.shipToAddress ?? '')
                      ..selection = TextSelection.collapsed(
                          offset: delivery.shipToAddress?.length ?? 0),
                onChanged: (value) {
                  delivery.shipToAddress = value.isEmpty ? null : value;
                },
              ),
            ],
            const SizedBox(height: 16),
            // Products List
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Products',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.textPrimary,
                  ),
                ),
                TextButton.icon(
                  onPressed: (delivery.isSelf || delivery.consignee != null)
                      ? () => _showAddProductDialog(delivery, products)
                      : null,
                  icon: const Icon(Icons.add, size: 18),
                  label: const Text('Add Product'),
                  style: TextButton.styleFrom(
                    foregroundColor: AppTheme.primaryColor,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            // Show hint if consignee not selected
            if (!delivery.isSelf &&
                delivery.consignee == null &&
                delivery.products.isEmpty)
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.orange.withOpacity(0.08),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.orange.withOpacity(0.3)),
                ),
                child: const Row(
                  children: [
                    Icon(Icons.info_outline, size: 16, color: Colors.orange),
                    SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Select a consignee first to add products',
                        style: TextStyle(
                            fontSize: 12,
                            color: Colors.orange,
                            fontWeight: FontWeight.w500),
                      ),
                    ),
                  ],
                ),
              )
            else if (delivery.products.isEmpty)
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.grey[100],
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.grey[300]!),
                ),
                child: const Center(
                  child: Text(
                    'No products added yet',
                    style: TextStyle(
                      color: AppTheme.textSecondary,
                      fontSize: 13,
                    ),
                  ),
                ),
              )
            else
              ...delivery.products.asMap().entries.map((entry) {
                final productIndex = entry.key;
                final productItem = entry.value;
                final product = products
                    .firstWhere((p) => p.product.id == productItem.productId);
                final price = product.getPriceForCategory(categoryId);
                final productPackingSizes = product.product.packingSizes;

                return Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.grey[300]!),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  product.product.name,
                                  style: const TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                    color: AppTheme.textPrimary,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  '₹${price.toStringAsFixed(2)} × ${productItem.quantity} = ₹${(price * productItem.quantity).toStringAsFixed(2)}',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: AppTheme.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Row(
                            children: [
                              IconButton(
                                icon: const Icon(Icons.remove_circle_outline,
                                    size: 20),
                                color: AppTheme.primaryColor,
                                onPressed: () {
                                  setState(() {
                                    final baseUnit =
                                        product.product.unit.toLowerCase();
                                    final supportsDecimal = baseUnit == 'mt' ||
                                        baseUnit == 'kg' ||
                                        baseUnit == 'liter' ||
                                        baseUnit == 'litre';
                                    final decrement =
                                        supportsDecimal ? 0.5 : 1.0;

                                    if (productItem.quantity > decrement) {
                                      productItem.quantity =
                                          (productItem.quantity - decrement)
                                              .clamp(0, double.infinity);
                                    }
                                  });
                                },
                              ),
                              GestureDetector(
                                onTap: () => _showQuantityDialogForDelivery(
                                    productItem, product.product),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 12, vertical: 8),
                                  decoration: BoxDecoration(
                                    border:
                                        Border.all(color: Colors.grey[300]!),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Text(
                                    productItem.quantity % 1 == 0
                                        ? productItem.quantity
                                            .toInt()
                                            .toString()
                                        : productItem.quantity.toString(),
                                    style: const TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                              ),
                              IconButton(
                                icon: const Icon(Icons.add_circle_outline,
                                    size: 20),
                                color: AppTheme.primaryColor,
                                onPressed: () {
                                  setState(() {
                                    final baseUnit =
                                        product.product.unit.toLowerCase();
                                    final supportsDecimal = baseUnit == 'mt' ||
                                        baseUnit == 'kg' ||
                                        baseUnit == 'liter' ||
                                        baseUnit == 'litre';
                                    final increment =
                                        supportsDecimal ? 0.5 : 1.0;

                                    productItem.quantity += increment;
                                  });
                                },
                              ),
                              IconButton(
                                icon: const Icon(Icons.delete, size: 20),
                                color: Colors.red,
                                onPressed: () {
                                  setState(() {
                                    delivery.products.removeAt(productIndex);
                                  });
                                },
                              ),
                            ],
                          ),
                        ],
                      ),
                      // Packing Size Selector for multiple delivery products
                      if (productPackingSizes.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                                color: AppTheme.primaryColor.withOpacity(0.2)),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Packing Size',
                                style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: AppTheme.textPrimary),
                              ),
                              const SizedBox(height: 8),
                              Wrap(
                                spacing: 8,
                                runSpacing: 8,
                                children: productPackingSizes.map((ps) {
                                  final size = double.tryParse(
                                          ps['size']?.toString() ?? '0') ??
                                      0;
                                  final uom = ps['uom']?.toString() ?? '';
                                  final sizeStr = size % 1 == 0
                                      ? size.toInt().toString()
                                      : size.toString();
                                  final label = '$sizeStr $uom';
                                  final selSize =
                                      productItem.selectedPackingSize?['size'];
                                  final selUom =
                                      productItem.selectedPackingSize?['uom'];
                                  final isSelected = selSize != null &&
                                      (double.tryParse(selSize.toString()) ??
                                              -1) ==
                                          size &&
                                      selUom == uom;
                                  return GestureDetector(
                                    onTap: () {
                                      setState(() {
                                        if (isSelected) {
                                          productItem.selectedPackingSize =
                                              null;
                                        } else {
                                          productItem.selectedPackingSize = {
                                            'size': size,
                                            'uom': uom
                                          };
                                        }
                                      });
                                    },
                                    child: ConstrainedBox(
                                      constraints:
                                          const BoxConstraints(maxWidth: 140),
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 12, vertical: 10),
                                        decoration: BoxDecoration(
                                          color: isSelected
                                              ? AppTheme.primaryColor
                                                  .withOpacity(0.1)
                                              : AppTheme.backgroundColor,
                                          borderRadius:
                                              BorderRadius.circular(10),
                                          border: Border.all(
                                            color: isSelected
                                                ? AppTheme.primaryColor
                                                : Colors.grey[300]!,
                                            width: isSelected ? 2 : 1,
                                          ),
                                        ),
                                        child: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Icon(
                                              isSelected
                                                  ? Icons.radio_button_checked
                                                  : Icons.radio_button_off,
                                              color: isSelected
                                                  ? AppTheme.primaryColor
                                                  : AppTheme.textSecondary,
                                              size: 16,
                                            ),
                                            const SizedBox(width: 6),
                                            Flexible(
                                              child: Text(
                                                label,
                                                style: TextStyle(
                                                  fontSize: 12,
                                                  fontWeight: FontWeight.w600,
                                                  color: isSelected
                                                      ? AppTheme.primaryColor
                                                      : AppTheme.textSecondary,
                                                ),
                                                overflow: TextOverflow.ellipsis,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  );
                                }).toList(),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),
                );
              }).toList(),
            if (delivery.products.isNotEmpty) ...[
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppTheme.primaryColor.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Delivery Total:',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: AppTheme.textPrimary,
                      ),
                    ),
                    Text(
                      '₹${deliveryTotal.toStringAsFixed(2)}',
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: AppTheme.primaryColor,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  void _showConsigneeSelectionBottomSheet(DeliveryItem delivery) {
    final TextEditingController searchController = TextEditingController();
    String searchQuery = '';
    String? selectedCity;

    // Get unique cities
    final cities = _consignees
        .map((c) => c.city)
        .where((d) => d.isNotEmpty)
        .toSet()
        .toList()
      ..sort();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => StatefulBuilder(
        builder: (context, setBottomSheetState) {
          // Get list of already selected consignee IDs (excluding current delivery)
          final selectedConsigneeIds = _deliveries
              .where((d) => d != delivery && d.consignee != null)
              .map((d) => d.consignee!.id)
              .toSet();

          // Filter consignees â€” always include the current delivery's own consignee
          final filteredConsignees = _consignees.where((consignee) {
            final matchesSearch = searchQuery.isEmpty ||
                consignee.name
                    .toLowerCase()
                    .contains(searchQuery.toLowerCase()) ||
                consignee.code
                    .toLowerCase()
                    .contains(searchQuery.toLowerCase());
            final matchesCity =
                selectedCity == null || consignee.city == selectedCity;
            final isCurrentSelection = delivery.consignee?.id == consignee.id;
            final notAlreadySelected =
                !selectedConsigneeIds.contains(consignee.id);
            return matchesSearch &&
                matchesCity &&
                (isCurrentSelection || notAlreadySelected);
          }).toList();

          return Container(
            height: MediaQuery.of(context).size.height * 0.8,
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
                    color: Colors.grey[300],
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                // Header
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: [
                      const Expanded(
                        child: Text(
                          'Select Consignee',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: AppTheme.textPrimary,
                          ),
                        ),
                      ),
                      IconButton(
                        onPressed: () => Navigator.pop(context),
                        icon: const Icon(Icons.close),
                      ),
                    ],
                  ),
                ),
                // Search bar
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: TextField(
                    controller: searchController,
                    decoration: InputDecoration(
                      hintText: 'Search by name or code...',
                      prefixIcon: const Icon(Icons.search),
                      suffixIcon: searchQuery.isNotEmpty
                          ? IconButton(
                              icon: const Icon(Icons.clear),
                              onPressed: () {
                                searchController.clear();
                                setBottomSheetState(() {
                                  searchQuery = '';
                                });
                              },
                            )
                          : null,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    onChanged: (value) {
                      setBottomSheetState(() {
                        searchQuery = value;
                      });
                    },
                  ),
                ),
                const SizedBox(height: 12),
                // City filter
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: Colors.grey[300]!),
                    ),
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<String?>(
                        isExpanded: true,
                        value: selectedCity,
                        hint: const Text('Filter by city'),
                        items: [
                          const DropdownMenuItem<String?>(
                            value: null,
                            child: Text('All Cities'),
                          ),
                          ...cities.map((city) {
                            return DropdownMenuItem<String?>(
                              value: city,
                              child: Text(city),
                            );
                          }).toList(),
                        ],
                        onChanged: (value) {
                          setBottomSheetState(() {
                            selectedCity = value;
                          });
                        },
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                // Results count
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Text(
                    '${filteredConsignees.length} consignees found',
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppTheme.textSecondary,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                // Consignee list
                Expanded(
                  child: filteredConsignees.isEmpty
                      ? const Center(
                          child: Text(
                            'No consignees found',
                            style: TextStyle(color: AppTheme.textSecondary),
                          ),
                        )
                      : ListView.builder(
                          itemCount: filteredConsignees.length,
                          itemBuilder: (context, index) {
                            final consignee = filteredConsignees[index];
                            final isSelected =
                                delivery.consignee?.id == consignee.id;

                            return ListTile(
                              leading: CircleAvatar(
                                backgroundColor: isSelected
                                    ? AppTheme.primaryColor
                                    : Colors.grey[300],
                                child: Icon(
                                  isSelected ? Icons.check : Icons.person,
                                  color: isSelected
                                      ? Colors.white
                                      : AppTheme.textSecondary,
                                  size: 20,
                                ),
                              ),
                              title: Text(
                                consignee.name,
                                style: TextStyle(
                                  fontWeight: isSelected
                                      ? FontWeight.bold
                                      : FontWeight.normal,
                                  color: isSelected
                                      ? AppTheme.primaryColor
                                      : AppTheme.textPrimary,
                                ),
                              ),
                              subtitle: Text(
                                '${consignee.code} • ${consignee.city}',
                                style: const TextStyle(fontSize: 12),
                              ),
                              trailing: isSelected
                                  ? const Icon(Icons.check_circle,
                                      color: AppTheme.primaryColor)
                                  : null,
                              onTap: () {
                                setState(() {
                                  delivery.consignee = consignee;
                                });
                                Navigator.pop(context);
                              },
                            );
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

  void _showAddProductDialog(DeliveryItem delivery, List<dynamic> products) {
    final TextEditingController searchController = TextEditingController();
    String searchQuery = '';
    String? selectedProductId;
    final categoryId = widget.distributor.category?.id ?? '';

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => StatefulBuilder(
        builder: (context, setBottomSheetState) {
          // Get list of already added product IDs for this delivery
          final addedProductIds =
              delivery.products.map((p) => p.productId).toSet();

          // Filter products - exclude already added products
          final filteredProducts = products.where((rateSheetProduct) {
            final product = rateSheetProduct.product;
            // Don't show products that are already added to this delivery
            if (addedProductIds.contains(product.id)) {
              return false;
            }
            // Apply search filter
            return searchQuery.isEmpty ||
                product.name
                    .toLowerCase()
                    .contains(searchQuery.toLowerCase()) ||
                product.code.toLowerCase().contains(searchQuery.toLowerCase());
          }).toList();

          return Container(
            height: MediaQuery.of(context).size.height * 0.8,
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
                    color: Colors.grey[300],
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                // Header
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: [
                      const Expanded(
                        child: Text(
                          'Add Product',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: AppTheme.textPrimary,
                          ),
                        ),
                      ),
                      IconButton(
                        onPressed: () => Navigator.pop(context),
                        icon: const Icon(Icons.close),
                      ),
                    ],
                  ),
                ),
                // Search bar
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: TextField(
                    controller: searchController,
                    decoration: InputDecoration(
                      hintText: 'Search products...',
                      prefixIcon: const Icon(Icons.search),
                      suffixIcon: searchQuery.isNotEmpty
                          ? IconButton(
                              icon: const Icon(Icons.clear),
                              onPressed: () {
                                searchController.clear();
                                setBottomSheetState(() {
                                  searchQuery = '';
                                });
                              },
                            )
                          : null,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    onChanged: (value) {
                      setBottomSheetState(() {
                        searchQuery = value;
                      });
                    },
                  ),
                ),
                const SizedBox(height: 12),
                // Results count
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Text(
                    '${filteredProducts.length} products found',
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppTheme.textSecondary,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                // Product list
                Expanded(
                  child: filteredProducts.isEmpty
                      ? const Center(
                          child: Text(
                            'No products found',
                            style: TextStyle(color: AppTheme.textSecondary),
                          ),
                        )
                      : ListView.builder(
                          itemCount: filteredProducts.length,
                          itemBuilder: (context, index) {
                            final rateSheetProduct = filteredProducts[index];
                            final product = rateSheetProduct.product;
                            final price = rateSheetProduct
                                .getPriceForCategory(categoryId);
                            final isSelected = selectedProductId == product.id;

                            return ListTile(
                              leading: CircleAvatar(
                                backgroundColor: isSelected
                                    ? AppTheme.primaryColor
                                    : Colors.grey[300],
                                child: Icon(
                                  isSelected ? Icons.check : Icons.inventory_2,
                                  color: isSelected
                                      ? Colors.white
                                      : AppTheme.textSecondary,
                                  size: 20,
                                ),
                              ),
                              title: Text(
                                product.name,
                                style: TextStyle(
                                  fontWeight: isSelected
                                      ? FontWeight.bold
                                      : FontWeight.normal,
                                  color: isSelected
                                      ? AppTheme.primaryColor
                                      : AppTheme.textPrimary,
                                ),
                              ),
                              subtitle: Text(
                                '${product.code} • ₹${price.toStringAsFixed(2)}',
                                style: const TextStyle(fontSize: 12),
                              ),
                              trailing: isSelected
                                  ? const Icon(Icons.check_circle,
                                      color: AppTheme.primaryColor)
                                  : null,
                              onTap: () {
                                setBottomSheetState(() {
                                  selectedProductId = product.id;
                                });
                              },
                            );
                          },
                        ),
                ),
                // Quantity input and Add button
                if (selectedProductId != null)
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.05),
                          blurRadius: 10,
                          offset: const Offset(0, -5),
                        ),
                      ],
                    ),
                    child: ElevatedButton(
                      onPressed: () {
                        setState(() {
                          delivery.products.add(DeliveryProductItem(
                            productId: selectedProductId!,
                            quantity:
                                1, // Default quantity, user can adjust with +/- buttons
                          ));
                        });
                        Navigator.pop(context);
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppTheme.primaryColor,
                        minimumSize: const Size(double.infinity, 50),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: const Text('Add Product'),
                    ),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildProductsList() {
    return Consumer<OrderProvider>(
      builder: (context, orderProvider, _) {
        if (orderProvider.isLoading) {
          return Container(
            padding: const EdgeInsets.all(40),
            child: const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  CircularProgressIndicator(
                    valueColor:
                        AlwaysStoppedAnimation<Color>(AppTheme.primaryColor),
                  ),
                  SizedBox(height: 16),
                  Text('Loading products...'),
                ],
              ),
            ),
          );
        }

        if (orderProvider.error != null) {
          return Container(
            padding: const EdgeInsets.all(40),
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
                    onPressed: _loadProducts,
                    child: const Text('Retry'),
                  ),
                ],
              ),
            ),
          );
        }

        if (orderProvider.orderItems.isEmpty) {
          return Container(
            padding: const EdgeInsets.all(40),
            child: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.inventory_2_outlined,
                      size: 64, color: AppTheme.textLight),
                  const SizedBox(height: 16),
                  const Text('No products available'),
                ],
              ),
            ),
          );
        }

        // Filter products based on search
        final filteredItems = orderProvider.orderItems.where((item) {
          return item.productName.toLowerCase().contains(_searchQuery) ||
              item.productCode.toLowerCase().contains(_searchQuery);
        }).toList();

        // When editing, show selected products (qty > 0) first
        if (widget.existingOrder != null) {
          filteredItems.sort((a, b) {
            if (a.quantity > 0 && b.quantity <= 0) return -1;
            if (a.quantity <= 0 && b.quantity > 0) return 1;
            return 0;
          });
        }

        if (filteredItems.isEmpty) {
          return Container(
            padding: const EdgeInsets.all(40),
            child: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.search_off,
                      size: 64, color: AppTheme.warningColor),
                  const SizedBox(height: 16),
                  const Text('No products found'),
                ],
              ),
            ),
          );
        }

        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Column(
            children: filteredItems
                .map((item) => _buildProductCard(item, orderProvider))
                .toList(),
          ),
        );
      },
    );
  }

  void _showQuantityDialog(OrderItem item, OrderProvider orderProvider) {
    final controller = TextEditingController(
        text: item.quantity > 0
            ? (item.supportsDecimal
                ? item.quantity.toString()
                : item.quantity.toInt().toString())
            : '');

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(
          'Enter Quantity (${item.unitLabel})',
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              item.productName,
              style: TextStyle(fontSize: 14, color: AppTheme.textSecondary),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: AppTheme.primaryColor.withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                'Unit: ${item.unitLabel}',
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: AppTheme.primaryColor,
                ),
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: controller,
              keyboardType: item.supportsDecimal
                  ? const TextInputType.numberWithOptions(decimal: true)
                  : TextInputType.number,
              textAlign: TextAlign.center,
              autofocus: true,
              inputFormatters: item.supportsDecimal
                  ? [
                      FilteringTextInputFormatter.allow(
                          RegExp(r'^\d*\.?\d{0,2}')),
                      LengthLimitingTextInputFormatter(8),
                    ]
                  : [
                      FilteringTextInputFormatter.digitsOnly,
                      LengthLimitingTextInputFormatter(5),
                    ],
              style: const TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: AppTheme.primaryColor,
              ),
              decoration: InputDecoration(
                hintText: '0',
                suffixText: item.unitLabel,
                suffixStyle: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: AppTheme.textSecondary,
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: AppTheme.primaryColor),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide:
                      BorderSide(color: AppTheme.primaryColor, width: 2),
                ),
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child:
                Text('Cancel', style: TextStyle(color: AppTheme.textSecondary)),
          ),
          ElevatedButton(
            onPressed: () {
              final qty = double.tryParse(controller.text) ?? 0;
              orderProvider.setQuantity(item.productId, qty);
              Navigator.pop(context);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.primaryColor,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8)),
            ),
            child: const Text('OK', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  void _showQuantityDialogForDelivery(
      DeliveryProductItem productItem, dynamic product) {
    // Check if product supports decimal (MT, Kg, Liter)
    final baseUnit = product.unit.toLowerCase();
    final supportsDecimal = baseUnit == 'mt' ||
        baseUnit == 'kg' ||
        baseUnit == 'liter' ||
        baseUnit == 'litre';

    final controller = TextEditingController(
        text: productItem.quantity > 0
            ? (supportsDecimal
                ? productItem.quantity.toString()
                : productItem.quantity.toInt().toString())
            : '');

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(
          'Enter Quantity (${product.unit})',
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              product.name,
              style:
                  const TextStyle(fontSize: 14, color: AppTheme.textSecondary),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: AppTheme.primaryColor.withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                'Unit: ${product.unit}',
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: AppTheme.primaryColor,
                ),
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: controller,
              keyboardType: supportsDecimal
                  ? const TextInputType.numberWithOptions(decimal: true)
                  : TextInputType.number,
              textAlign: TextAlign.center,
              autofocus: true,
              inputFormatters: supportsDecimal
                  ? [
                      FilteringTextInputFormatter.allow(
                          RegExp(r'^\d*\.?\d{0,2}')),
                      LengthLimitingTextInputFormatter(8),
                    ]
                  : [
                      FilteringTextInputFormatter.digitsOnly,
                      LengthLimitingTextInputFormatter(5),
                    ],
              style: const TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: AppTheme.primaryColor,
              ),
              decoration: InputDecoration(
                hintText: '0',
                suffixText: product.unit,
                suffixStyle: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: AppTheme.textSecondary,
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: AppTheme.primaryColor),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide:
                      const BorderSide(color: AppTheme.primaryColor, width: 2),
                ),
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel',
                style: TextStyle(color: AppTheme.textSecondary)),
          ),
          ElevatedButton(
            onPressed: () {
              final qty = double.tryParse(controller.text) ?? 0;
              setState(() {
                productItem.quantity = qty;
              });
              Navigator.pop(context);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.primaryColor,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8)),
            ),
            child: const Text('OK', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  Widget _buildProductCard(OrderItem item, OrderProvider orderProvider) {
    final hasQuantity = item.quantity > 0;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: AppTheme.cardShadow,
        border: hasQuantity
            ? Border.all(
                color: AppTheme.successColor.withOpacity(0.5), width: 2)
            : null,
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          children: [
            // Top Row: Image + Product Info
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Product Info
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              item.productName,
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                color: AppTheme.textPrimary,
                              ),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          if (hasQuantity)
                            Container(
                              padding: const EdgeInsets.all(4),
                              decoration: const BoxDecoration(
                                color: AppTheme.successColor,
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                Icons.check,
                                color: Colors.white,
                                size: 10,
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 5),
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: AppTheme.primaryColor.withOpacity(0.1),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              item.productCode,
                              style: const TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w600,
                                color: AppTheme.primaryColor,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 5),
                      // Price
                      Row(
                        children: [
                          const Icon(Icons.currency_rupee,
                              size: 12, color: AppTheme.primaryColor),
                          Text(
                            item.rate.toStringAsFixed(2),
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                              color: AppTheme.primaryColor,
                            ),
                          ),
                        ],
                      ),
                      // GST Info or Base Price
                      const SizedBox(height: 2),
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              item.gstPercent > 0
                                  ? '+${item.gstPercent.toStringAsFixed(0)}% GST = ₹${item.priceWithGst.toStringAsFixed(2)}'
                                  : 'Base: ₹${item.basePrice.toStringAsFixed(2)}',
                              style: TextStyle(
                                fontSize: 10,
                                color: item.gstPercent > 0
                                    ? Colors.green[700]
                                    : Colors.blue[700],
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
            // Bottom Row: Quantity Controls + Amount
            const SizedBox(height: 10),
            // Packing Size Selector (if product has packing sizes)
            if (item.packingSizes.isNotEmpty) ...[
              Container(
                padding: const EdgeInsets.all(10),
                width: double.infinity,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(10),
                  border:
                      Border.all(color: AppTheme.primaryColor.withOpacity(0.2)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Packing Size',
                      style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: AppTheme.textPrimary),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: item.packingSizes.map((ps) {
                        final size =
                            double.tryParse(ps['size']?.toString() ?? '0') ?? 0;
                        final uom = ps['uom']?.toString() ?? '';
                        final sizeStr = size % 1 == 0
                            ? size.toInt().toString()
                            : size.toString();
                        final label = '$sizeStr $uom';
                        final selSize = item.selectedPackingSize?['size'];
                        final selUom = item.selectedPackingSize?['uom'];
                        final isSelected = selSize != null &&
                            (double.tryParse(selSize.toString()) ?? -1) ==
                                size &&
                            selUom == uom;
                        return GestureDetector(
                          onTap: () {
                            setState(() {
                              if (isSelected) {
                                item.selectedPackingSize = null;
                              } else {
                                item.selectedPackingSize = {
                                  'size': size,
                                  'uom': uom
                                };
                              }
                            });
                          },
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 140),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 12, vertical: 10),
                              decoration: BoxDecoration(
                                color: isSelected
                                    ? AppTheme.primaryColor.withOpacity(0.1)
                                    : AppTheme.backgroundColor,
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(
                                  color: isSelected
                                      ? AppTheme.primaryColor
                                      : Colors.grey[300]!,
                                  width: isSelected ? 2 : 1,
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    isSelected
                                        ? Icons.radio_button_checked
                                        : Icons.radio_button_off,
                                    color: isSelected
                                        ? AppTheme.primaryColor
                                        : AppTheme.textSecondary,
                                    size: 16,
                                  ),
                                  const SizedBox(width: 6),
                                  Flexible(
                                    child: Text(
                                      label,
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                        color: isSelected
                                            ? AppTheme.primaryColor
                                            : AppTheme.textSecondary,
                                      ),
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
            ],
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              decoration: BoxDecoration(
                color: hasQuantity
                    ? AppTheme.successColor.withOpacity(0.08)
                    : AppTheme.backgroundColor,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                children: [
                  // Quantity Controls
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Decrement Button
                      GestureDetector(
                        onTap: () =>
                            orderProvider.decrementQuantity(item.productId),
                        child: Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: item.quantity > 0
                                ? AppTheme.errorColor
                                : AppTheme.textLight.withOpacity(0.4),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: const Icon(Icons.remove,
                              color: Colors.white, size: 20),
                        ),
                      ),
                      // Quantity Display (Tappable)
                      GestureDetector(
                        onTap: () => _showQuantityDialog(item, orderProvider),
                        child: Container(
                          width: 60,
                          height: 40,
                          margin: const EdgeInsets.symmetric(horizontal: 8),
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(
                              color: hasQuantity
                                  ? AppTheme.primaryColor.withOpacity(0.3)
                                  : AppTheme.textLight.withOpacity(0.3),
                            ),
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                item.supportsDecimal
                                    ? (item.quantity % 1 == 0
                                        ? item.quantity.toInt().toString()
                                        : item.quantity.toString())
                                    : item.quantity.toInt().toString(),
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.bold,
                                  color: hasQuantity
                                      ? AppTheme.primaryColor
                                      : AppTheme.textSecondary,
                                ),
                              ),
                              Text(
                                item.unitLabel,
                                style: TextStyle(
                                  fontSize: 8,
                                  color: AppTheme.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      // Increment Button
                      GestureDetector(
                        onTap: () =>
                            orderProvider.incrementQuantity(item.productId),
                        child: Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: AppTheme.primaryColor,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: const Icon(Icons.add,
                              color: Colors.white, size: 20),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(width: 12),
                  // Amount Display
                  Expanded(
                    child: hasQuantity
                        ? Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 10, vertical: 10),
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(
                                colors: [Color(0xFF667EEA), Color(0xFF764BA2)],
                              ),
                              borderRadius: BorderRadius.circular(10),
                              boxShadow: [
                                BoxShadow(
                                  color:
                                      const Color(0xFF667EEA).withOpacity(0.3),
                                  blurRadius: 8,
                                  offset: const Offset(0, 3),
                                ),
                              ],
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(Icons.currency_rupee,
                                    size: 14, color: Colors.white),
                                Flexible(
                                  child: FittedBox(
                                    fit: BoxFit.scaleDown,
                                    child: Text(
                                      item.amount.toStringAsFixed(2),
                                      style: const TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.bold,
                                        color: Colors.white,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          )
                        : Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 10, vertical: 10),
                            decoration: BoxDecoration(
                              color: AppTheme.textLight.withOpacity(0.1),
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                color: AppTheme.textLight.withOpacity(0.2),
                                style: BorderStyle.solid,
                              ),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.add_shopping_cart,
                                  size: 14,
                                  color: AppTheme.textLight,
                                ),
                                const SizedBox(width: 4),
                                Flexible(
                                  child: Text(
                                    'Add qty',
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w500,
                                      color: AppTheme.textLight,
                                    ),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ],
                            ),
                          ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPlaceholderImage(String productName) {
    return Container(
      color: AppTheme.primaryColor.withOpacity(0.1),
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.inventory_2_outlined,
              color: AppTheme.primaryColor.withOpacity(0.5),
              size: 28,
            ),
            const SizedBox(height: 2),
            Text(
              productName.isNotEmpty ? productName[0].toUpperCase() : 'P',
              style: TextStyle(
                color: AppTheme.primaryColor.withOpacity(0.7),
                fontSize: 12,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBottomBar() {
    return Consumer<OrderProvider>(
      builder: (context, orderProvider, _) {
        // Calculate totals based on order type
        int totalItems = 0;
        double totalAmount = 0.0;
        bool canSubmit = false;
        bool hasZeroPriceItems = false;

        if (_orderType == 'SINGLE') {
          totalItems = orderProvider.totalItems;
          totalAmount = orderProvider.totalAmount;
          // Check if any selected product has price 0
          bool hasZeroPrice = orderProvider.orderItems.any(
            (item) => item.quantity > 0 && item.rate <= 0,
          );
          hasZeroPriceItems = hasZeroPrice;
          canSubmit =
              totalItems > 0 && !hasZeroPrice && !orderProvider.isSubmitting;
        } else {
          // Multiple deliveries - calculate from products
          final categoryId = widget.distributor.category?.id ?? '';
          bool allDeliveriesValid = _deliveries.isNotEmpty;
          for (var delivery in _deliveries) {
            // Each delivery must have a consignee selected (or be self-delivery)
            if (!delivery.isSelf && delivery.consignee == null) {
              allDeliveriesValid = false;
            }
            // Each delivery must have at least one product with quantity > 0
            bool hasProduct = false;
            bool hasZeroPriceProduct = false;
            for (var productItem in delivery.products) {
              if (productItem.quantity > 0) {
                final selectedProduct = orderProvider.products.firstWhere(
                  (p) => p.product.id == productItem.productId,
                );
                final price = selectedProduct.getPriceForCategory(categoryId);
                if (price <= 0) hasZeroPriceProduct = true;
                totalItems++;
                totalAmount += price * productItem.quantity;
                hasProduct = true;
              }
            }
            if (!hasProduct || hasZeroPriceProduct) {
              allDeliveriesValid = false;
              if (hasZeroPriceProduct) hasZeroPriceItems = true;
            }
          }
          canSubmit = totalItems > 0 &&
              allDeliveriesValid &&
              !orderProvider.isSubmitting;
        }

        return Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: Colors.white,
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.05),
                blurRadius: 20,
                offset: const Offset(0, -5),
              ),
            ],
          ),
          child: SafeArea(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Zero price warning
                if (hasZeroPriceItems)
                  Container(
                    margin: const EdgeInsets.only(bottom: 10),
                    padding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    decoration: BoxDecoration(
                      color: Colors.red[50],
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: Colors.red[200]!),
                    ),
                    child: Row(
                      children: [
                        Icon(Icons.warning_amber_rounded,
                            size: 18, color: Colors.red[700]),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Some selected products have ₹0 price. Cannot submit order.',
                            style: TextStyle(
                                fontSize: 12,
                                color: Colors.red[700],
                                fontWeight: FontWeight.w500),
                          ),
                        ),
                      ],
                    ),
                  ),
                // Delivery info for single order
                if (_orderType == 'SINGLE' &&
                    !_isSelfDelivery &&
                    _selectedConsignee != null)
                  Container(
                    margin: const EdgeInsets.only(bottom: 12),
                    padding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    decoration: BoxDecoration(
                      color: AppTheme.primaryColor.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.local_shipping,
                            size: 16, color: AppTheme.primaryColor),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Delivering to: ${_selectedConsignee!.name}',
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                              color: AppTheme.primaryColor,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                // Delivery count for multiple order
                if (_orderType == 'MULTIPLE' && _deliveries.isNotEmpty)
                  Container(
                    margin: const EdgeInsets.only(bottom: 12),
                    padding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    decoration: BoxDecoration(
                      color: AppTheme.successColor.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.local_shipping,
                            size: 16, color: AppTheme.successColor),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            '${_deliveries.length} deliveries in this order',
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                              color: AppTheme.successColor,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                // Order Summary
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Text(
                                '$totalItems items',
                                style: const TextStyle(
                                  fontSize: 13,
                                  color: AppTheme.textSecondary,
                                ),
                              ),
                              if (_orderType == 'MULTIPLE' &&
                                  _deliveries.isNotEmpty) ...[
                                Container(
                                  margin:
                                      const EdgeInsets.symmetric(horizontal: 6),
                                  width: 4,
                                  height: 4,
                                  decoration: const BoxDecoration(
                                    color: AppTheme.textSecondary,
                                    shape: BoxShape.circle,
                                  ),
                                ),
                                Text(
                                  '${_deliveries.length} ${_deliveries.length == 1 ? 'delivery' : 'deliveries'}',
                                  style: const TextStyle(
                                    fontSize: 13,
                                    color: AppTheme.textSecondary,
                                  ),
                                ),
                              ],
                            ],
                          ),
                          const SizedBox(height: 2),
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Text(
                                'Total: ',
                                style: TextStyle(
                                  fontSize: 14,
                                  color: AppTheme.textPrimary,
                                ),
                              ),
                              const Icon(Icons.currency_rupee,
                                  size: 18, color: AppTheme.primaryColor),
                              Flexible(
                                child: FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: Text(
                                    totalAmount.toStringAsFixed(2),
                                    style: const TextStyle(
                                      fontSize: 20,
                                      fontWeight: FontWeight.bold,
                                      color: AppTheme.primaryColor,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    // Submit Button
                    Container(
                      height: 50,
                      decoration: BoxDecoration(
                        gradient: canSubmit
                            ? const LinearGradient(
                                colors: [Color(0xFF667EEA), Color(0xFF764BA2)],
                              )
                            : null,
                        color: canSubmit ? null : AppTheme.textLight,
                        borderRadius: BorderRadius.circular(14),
                        boxShadow: canSubmit
                            ? [
                                BoxShadow(
                                  color:
                                      const Color(0xFF667EEA).withOpacity(0.3),
                                  blurRadius: 12,
                                  offset: const Offset(0, 6),
                                ),
                              ]
                            : null,
                      ),
                      child: ElevatedButton(
                        onPressed: canSubmit
                            ? () => _navigateToConfirmation(orderProvider)
                            : null,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.transparent,
                          shadowColor: Colors.transparent,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(horizontal: 32),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        child: orderProvider.isSubmitting
                            ? const SizedBox(
                                width: 24,
                                height: 24,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  valueColor: AlwaysStoppedAnimation<Color>(
                                      Colors.white),
                                ),
                              )
                            : Row(
                                children: [
                                  const Icon(
                                    Icons.check_circle_outline,
                                    size: 20,
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    widget.existingOrder != null
                                        ? 'Update Order'
                                        : 'Submit Order',
                                    style: const TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _showLocationRequiredMessage() {
    if (!widget.distributor.hasLocation) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              const Icon(Icons.location_off, color: Colors.white),
              const SizedBox(width: 12),
              const Expanded(
                child: Text(
                  'Please add latitude/longitude for this distributor first. Go back and tap "Add Location" button.',
                ),
              ),
            ],
          ),
          backgroundColor: AppTheme.errorColor,
          behavior: SnackBarBehavior.floating,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          margin: const EdgeInsets.all(16),
          duration: const Duration(seconds: 4),
        ),
      );
    } else if (context.read<OrderProvider>().totalItems == 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Row(
            children: [
              Icon(Icons.shopping_cart_outlined, color: Colors.white),
              SizedBox(width: 12),
              Text('Please add at least one product to the order'),
            ],
          ),
          backgroundColor: AppTheme.warningColor,
          behavior: SnackBarBehavior.floating,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          margin: const EdgeInsets.all(16),
        ),
      );
    }
  }

  void _navigateToConfirmation(OrderProvider orderProvider) {
    final categoryId = widget.distributor.category?.id ?? '';

    // Build single items list
    final singleItems = _orderType == 'SINGLE'
        ? orderProvider.orderItems.where((item) => item.quantity > 0).toList()
        : <OrderItem>[];

    // Build delivery display items and delivery payloads for multiple
    final deliveryDisplayItems = <DeliveryDisplayItem>[];
    final deliveryPayloads = <Map<String, dynamic>>[];

    if (_orderType == 'MULTIPLE') {
      for (var delivery in _deliveries) {
        double deliveryTotal = 0;
        final productDisplays = <DeliveryProductDisplay>[];

        for (var productItem in delivery.products) {
          final product = orderProvider.products
              .firstWhere((p) => p.product.id == productItem.productId);
          final price = product.getPriceForCategory(categoryId);
          deliveryTotal += price * productItem.quantity;
          productDisplays.add(DeliveryProductDisplay(
            productName: product.product.name,
            quantity: productItem.quantity,
            price: price,
            selectedPackingSize: productItem.selectedPackingSize,
          ));
        }

        deliveryDisplayItems.add(DeliveryDisplayItem(
          name: delivery.isSelf
              ? 'Self (${delivery.selfNote ?? widget.distributor.name})'
              : delivery.consignee?.name ?? 'Consignee',
          isSelf: delivery.isSelf,
          total: deliveryTotal,
          products: productDisplays,
        ));

        deliveryPayloads.add({
          'consigneeId': delivery.isSelf ? null : delivery.consignee!.id,
          'isSelfDelivery': delivery.isSelf,
          if (delivery.isSelf && delivery.selfNote != null)
            'selfDeliveryNote': delivery.selfNote,
          if (delivery.shipToName != null && delivery.shipToName!.isNotEmpty)
            'shipToName': delivery.shipToName,
          if (delivery.shipToAddress != null &&
              delivery.shipToAddress!.isNotEmpty)
            'shipToAddress': delivery.shipToAddress,
          'items': delivery.products.map((p) {
            final m = <String, dynamic>{
              'productId': p.productId,
              'quantity': p.quantity,
            };
            if (p.selectedPackingSize != null) {
              m['selectedPackingSize'] = p.selectedPackingSize;
            }
            return m;
          }).toList(),
        });
      }
    }

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => OrderConfirmationScreen(
          orderType: _orderType,
          distributor: widget.distributor,
          visitId: widget.visitId,
          existingOrder: widget.existingOrder,
          singleItems: singleItems,
          isSelfDelivery: _isSelfDelivery,
          selectedConsignee: _selectedConsignee,
          deliveries: deliveryPayloads,
          deliveryDisplayItems: deliveryDisplayItems,
          shipToName: _hasShipTo ? _shipToNameController.text.trim() : null,
          shipToAddress:
              _hasShipTo ? _shipToAddressController.text.trim() : null,
        ),
      ),
    );
  }
}

/// Represents one delivery destination in a multiple-delivery order
class DeliveryItem {
  bool isSelf;
  Consignee? consignee;
  String? selfNote;
  bool hasShipTo;
  String? shipToName;
  String? shipToAddress;
  List<DeliveryProductItem> products;

  DeliveryItem({
    this.isSelf = false,
    this.consignee,
    this.selfNote,
    this.hasShipTo = false,
    this.shipToName,
    this.shipToAddress,
    List<DeliveryProductItem>? products,
  }) : products = products ?? [];
}

/// Represents one product line inside a DeliveryItem
class DeliveryProductItem {
  String productId;
  double quantity;
  Map<String, dynamic>? selectedPackingSize;

  DeliveryProductItem({
    required this.productId,
    required this.quantity,
    this.selectedPackingSize,
  });
}
