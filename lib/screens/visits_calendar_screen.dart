import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:syncfusion_flutter_calendar/calendar.dart';
import 'package:intl/intl.dart';
import '../providers/sales_planning_provider.dart';
import '../providers/distributor_provider.dart';
import '../models/sales_visit_model.dart';
import '../theme/app_theme.dart';
import 'create_order_screen.dart';

class VisitsCalendarScreen extends StatefulWidget {
  const VisitsCalendarScreen({Key? key}) : super(key: key);

  @override
  State<VisitsCalendarScreen> createState() => _VisitsCalendarScreenState();
}

class _VisitsCalendarScreenState extends State<VisitsCalendarScreen> {
  final CalendarController _calendarController = CalendarController();
  DateTime _selectedDate = DateTime.now();
  List<SalesVisit> _selectedDateVisits = [];
  List<SalesVisit> _allVisits = [];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadVisits();
    });
  }

  Future<void> _loadVisits() async {
    final provider = context.read<SalesPlanningProvider>();
    await provider.loadVisits();
    setState(() {
      _allVisits = provider.visits;
    });
    _updateSelectedDateVisits();
  }

  void _updateSelectedDateVisits() {
    final selected = _allVisits.where((v) =>
      v.visitDate.year == _selectedDate.year &&
      v.visitDate.month == _selectedDate.month &&
      v.visitDate.day == _selectedDate.day
    ).toList();
    setState(() {
      _selectedDateVisits = selected;
    });
  }

  List<SalesVisit> _getVisitsForDate(DateTime date) {
    return _allVisits.where((v) =>
      v.visitDate.year == date.year &&
      v.visitDate.month == date.month &&
      v.visitDate.day == date.day
    ).toList();
  }

  // Check if visit date is today
  bool _isToday(DateTime date) {
    final now = DateTime.now();
    return date.year == now.year && date.month == now.month && date.day == now.day;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      appBar: AppBar(
        backgroundColor: AppTheme.primaryColor,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_rounded, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'Visit Calendar',
          style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w600),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.today_rounded, color: Colors.white),
            onPressed: () {
              _calendarController.displayDate = DateTime.now();
              setState(() {
                _selectedDate = DateTime.now();
              });
              _updateSelectedDateVisits();
            },
          ),
        ],
      ),
      body: Consumer<SalesPlanningProvider>(
        builder: (context, provider, _) {
          if (provider.isLoading && _allVisits.isEmpty) {
            return const Center(child: CircularProgressIndicator());
          }

          // Update visits if provider changed
          if (provider.visits != _allVisits && provider.visits.isNotEmpty) {
            WidgetsBinding.instance.addPostFrameCallback((_) {
              setState(() {
                _allVisits = provider.visits;
              });
              _updateSelectedDateVisits();
            });
          }

          return Column(
            children: [
              _buildCalendar(),
              _buildSelectedDateHeader(),
              Expanded(child: _buildVisitsList()),
            ],
          );
        },
      ),
    );
  }

  Widget _buildCalendar() {
    return Container(
      height: 420,
      margin: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: SfCalendar(
          controller: _calendarController,
          view: CalendarView.month,
          dataSource: VisitDataSource(_allVisits),
          firstDayOfWeek: 1,
          showNavigationArrow: true,
          showDatePickerButton: true,
          cellBorderColor: Colors.grey.shade200,
          monthViewSettings: MonthViewSettings(
            appointmentDisplayMode: MonthAppointmentDisplayMode.appointment,
            appointmentDisplayCount: 3,
            showAgenda: false,
            numberOfWeeksInView: 6,
            monthCellStyle: MonthCellStyle(
              textStyle: const TextStyle(fontSize: 12, color: Colors.black87),
              trailingDatesTextStyle: TextStyle(fontSize: 12, color: Colors.grey.shade400),
              leadingDatesTextStyle: TextStyle(fontSize: 12, color: Colors.grey.shade400),
            ),
          ),
          todayHighlightColor: AppTheme.primaryColor,
          selectionDecoration: BoxDecoration(
            border: Border.all(color: AppTheme.primaryColor, width: 2),
            borderRadius: BorderRadius.circular(4),
          ),
          headerStyle: CalendarHeaderStyle(
            textAlign: TextAlign.center,
            backgroundColor: Colors.white,
            textStyle: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: AppTheme.textPrimary,
            ),
          ),
          viewHeaderStyle: ViewHeaderStyle(
            dayTextStyle: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: Colors.grey.shade600,
            ),
          ),
          appointmentBuilder: (context, details) {
            final Appointment appointment = details.appointments.first;
            return Container(
              margin: const EdgeInsets.symmetric(horizontal: 2, vertical: 1),
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
              decoration: BoxDecoration(
                color: appointment.color,
                borderRadius: BorderRadius.circular(3),
              ),
              child: Text(
                appointment.subject,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 9,
                  fontWeight: FontWeight.w500,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            );
          },
          onTap: (CalendarTapDetails details) {
            if (details.date != null) {
              setState(() {
                _selectedDate = details.date!;
              });
              _updateSelectedDateVisits();
            }
          },
        ),
      ),
    );
  }

  Widget _buildSelectedDateHeader() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: AppTheme.primaryColor.withOpacity(0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(Icons.event_rounded, color: AppTheme.primaryColor, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  DateFormat('EEEE, dd MMMM yyyy').format(_selectedDate),
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.textPrimary,
                  ),
                ),
                Text(
                  '${_selectedDateVisits.length} visit${_selectedDateVisits.length != 1 ? 's' : ''} scheduled',
                  style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildVisitsList() {
    if (_selectedDateVisits.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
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
            Text(
              'No visits scheduled',
              style: TextStyle(color: Colors.grey.shade600, fontSize: 14),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      itemCount: _selectedDateVisits.length,
      itemBuilder: (context, index) => _buildVisitCard(_selectedDateVisits[index]),
    );
  }

  Widget _buildVisitCard(SalesVisit visit) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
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
          Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                Container(
                  width: 4,
                  height: 50,
                  decoration: BoxDecoration(
                    color: _getActivityColor(visit.activityType),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                const SizedBox(width: 12),
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: _getActivityColor(visit.activityType).withOpacity(0.1),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Center(
                    child: Text(
                      visit.distributorName.isNotEmpty ? visit.distributorName[0].toUpperCase() : 'D',
                      style: TextStyle(
                        color: _getActivityColor(visit.activityType),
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
                        style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: AppTheme.textPrimary),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          Icon(Icons.access_time_rounded, size: 12, color: Colors.grey.shade500),
                          const SizedBox(width: 4),
                          Text(
                            visit.visitTime ?? 'No time',
                            style: TextStyle(fontSize: 11, color: Colors.grey.shade600),
                          ),
                          const SizedBox(width: 10),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: _getActivityColor(visit.activityType).withOpacity(0.1),
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Text(
                              visit.activityType,
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w600,
                                color: _getActivityColor(visit.activityType),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                _buildStatusBadge(visit.status),
              ],
            ),
          ),
          // Action buttons based on status - only show for today's visits
          if (visit.canStart && _isToday(visit.visitDate)) ...[
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
              child: SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: () => _startVisit(visit),
                  icon: const Icon(Icons.play_arrow_rounded, size: 18),
                  label: const Text('Start Visit'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.blue.shade600,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    elevation: 0,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                ),
              ),
            ),
          ],
          if (visit.canComplete && _isToday(visit.visitDate)) ...[
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
              child: Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => _completeNoOrder(visit),
                      icon: const Icon(Icons.close_rounded, size: 16),
                      label: const Text('No Order'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.red.shade600,
                        side: BorderSide(color: Colors.red.shade300),
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: () => _createOrder(visit),
                      icon: const Icon(Icons.shopping_cart_rounded, size: 16),
                      label: const Text('Create Order'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.green.shade600,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        elevation: 0,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
          // Show order info if completed with order
          if (visit.orderId != null && visit.orderNo != null) ...[
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
              child: Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.green.shade50,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: Colors.green.shade100),
                ),
                child: Row(
                  children: [
                    Icon(Icons.shopping_bag_rounded, size: 18, color: Colors.green.shade700),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Order: ${visit.orderNo}',
                            style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Colors.green.shade700),
                          ),
                          if (visit.orderAmount != null)
                            Text(
                              'Amount: ${visit.formattedAmount}',
                              style: TextStyle(fontSize: 11, color: Colors.green.shade600),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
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
      _loadVisits();
    }
  }

  Future<void> _completeNoOrder(SalesVisit visit) async {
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
        _loadVisits();
      }
    }
  }

  Future<void> _createOrder(SalesVisit visit) async {
    // Get distributor from provider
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

    if (result == true) {
      _loadVisits();
    }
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
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(color: bgColor, borderRadius: BorderRadius.circular(8)),
      child: Text(status, style: TextStyle(color: textColor, fontSize: 10, fontWeight: FontWeight.w600)),
    );
  }

  Color _getActivityColor(String activity) {
    switch (activity) {
      case 'Order': return Colors.indigo;
      case 'Follow-up': return Colors.purple;
      case 'Collection': return Colors.teal;
      case 'Demo': return Colors.orange;
      case 'Promotion': return Colors.pink;
      default: return Colors.blueGrey;
    }
  }
}

// Custom DataSource for Syncfusion Calendar
class VisitDataSource extends CalendarDataSource {
  VisitDataSource(List<SalesVisit> visits) {
    appointments = visits.map((visit) {
      final date = visit.visitDate;
      return Appointment(
        startTime: DateTime(date.year, date.month, date.day, 9, 0),
        endTime: DateTime(date.year, date.month, date.day, 10, 0),
        subject: visit.distributorName,
        color: _getColor(visit.activityType),
        notes: visit.id,
      );
    }).toList();
  }

  Color _getColor(String activity) {
    switch (activity) {
      case 'Order': return Colors.indigo;
      case 'Follow-up': return Colors.purple;
      case 'Collection': return Colors.teal;
      case 'Demo': return Colors.orange;
      case 'Promotion': return Colors.pink;
      default: return Colors.blueGrey;
    }
  }
}
