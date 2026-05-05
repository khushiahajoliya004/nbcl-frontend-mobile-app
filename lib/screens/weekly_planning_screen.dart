import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../providers/distributor_provider.dart';
import '../providers/auth_provider.dart';
import '../models/distributor_model.dart';
import '../theme/app_theme.dart';
import '../services/api_service.dart';

class WeeklyPlanningScreen extends StatefulWidget {
  const WeeklyPlanningScreen({Key? key}) : super(key: key);

  @override
  State<WeeklyPlanningScreen> createState() => _WeeklyPlanningScreenState();
}

class _WeeklyPlanningScreenState extends State<WeeklyPlanningScreen> {
  late DateTime _weekStartDate;
  late List<DayPlanData> _weekPlan;
  bool _isLoading = false;
  bool _isSaving = false;
  final ApiService _apiService = ApiService();

  final List<String> _activityTypes = [
    'Order',
    'Follow-up',
    'Collection',
    'Demo',
    'Promotion',
  ];

  @override
  void initState() {
    super.initState();
    _initializeWeek();
    _loadDistributors();
  }

  void _initializeWeek() {
    // Get next Monday as start of week
    final now = DateTime.now();
    final daysUntilMonday = (DateTime.monday - now.weekday + 7) % 7;
    _weekStartDate = DateTime(now.year, now.month, now.day + (daysUntilMonday == 0 ? 7 : daysUntilMonday));
    
    _weekPlan = List.generate(7, (index) {
      final date = _weekStartDate.add(Duration(days: index));
      return DayPlanData(
        dayName: _getDayName(index),
        date: date,
        distributors: [],
      );
    });
  }

  String _getDayName(int index) {
    const days = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'];
    return days[index];
  }

  Future<void> _loadDistributors() async {
    setState(() => _isLoading = true);
    try {
      final authProvider = context.read<AuthProvider>();
      final userId = authProvider.user?.id;
      if (userId != null) {
        await context.read<DistributorProvider>().fetchDistributors(userId);
      }
    } catch (e) {
      debugPrint('Error loading distributors: $e');
    } finally {
      setState(() => _isLoading = false);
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
            _buildWeekSelector(),
            Expanded(
              child: _isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : _buildWeekPlanList(),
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
              child: const Icon(Icons.arrow_back_ios_new, color: AppTheme.textPrimary, size: 20),
            ),
          ),
          const SizedBox(width: 16),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Weekly Planning',
                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: AppTheme.textPrimary),
                ),
                Text(
                  'Plan your week visits',
                  style: TextStyle(fontSize: 13, color: AppTheme.textSecondary),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildWeekSelector() {
    final weekEnd = _weekStartDate.add(const Duration(days: 6));
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(colors: [Color(0xFF667EEA), Color(0xFF764BA2)]),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          IconButton(
            onPressed: () => _changeWeek(-7),
            icon: const Icon(Icons.chevron_left, color: Colors.white),
          ),
          Expanded(
            child: Column(
              children: [
                const Text('Week of', style: TextStyle(color: Colors.white70, fontSize: 12)),
                const SizedBox(height: 4),
                Text(
                  '${DateFormat('dd MMM').format(_weekStartDate)} - ${DateFormat('dd MMM yyyy').format(weekEnd)}',
                  style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
                ),
              ],
            ),
          ),
          IconButton(
            onPressed: () => _changeWeek(7),
            icon: const Icon(Icons.chevron_right, color: Colors.white),
          ),
        ],
      ),
    );
  }

  void _changeWeek(int days) {
    setState(() {
      _weekStartDate = _weekStartDate.add(Duration(days: days));
      _weekPlan = List.generate(7, (index) {
        final date = _weekStartDate.add(Duration(days: index));
        // Preserve existing distributors if any
        final existingDay = _weekPlan.length > index ? _weekPlan[index] : null;
        return DayPlanData(
          dayName: _getDayName(index),
          date: date,
          distributors: existingDay?.distributors ?? [],
        );
      });
    });
  }

  Widget _buildWeekPlanList() {
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: _weekPlan.length,
      itemBuilder: (context, index) => _buildDayCard(_weekPlan[index], index),
    );
  }

  Widget _buildDayCard(DayPlanData dayPlan, int dayIndex) {
    final isToday = DateUtils.isSameDay(dayPlan.date, DateTime.now());
    final isPast = dayPlan.date.isBefore(DateTime.now().subtract(const Duration(days: 1)));
    
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: isToday ? Border.all(color: AppTheme.primaryColor, width: 2) : null,
        boxShadow: AppTheme.cardShadow,
      ),
      child: Column(
        children: [
          // Day Header
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: isPast ? Colors.grey.shade100 : (isToday ? AppTheme.primaryColor.withOpacity(0.1) : Colors.grey.shade50),
              borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
            ),
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: isPast ? Colors.grey : (isToday ? AppTheme.primaryColor : AppTheme.textSecondary),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        DateFormat('dd').format(dayPlan.date),
                        style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
                      ),
                      Text(
                        DateFormat('MMM').format(dayPlan.date),
                        style: const TextStyle(color: Colors.white70, fontSize: 9),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(
                            dayPlan.dayName,
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                              color: isPast ? Colors.grey : AppTheme.textPrimary,
                            ),
                          ),
                          if (isToday) ...[
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                              decoration: BoxDecoration(
                                color: AppTheme.primaryColor,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: const Text('Today', style: TextStyle(color: Colors.white, fontSize: 10)),
                            ),
                          ],
                        ],
                      ),
                      Text(
                        '${dayPlan.distributors.length} visits planned',
                        style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                      ),
                    ],
                  ),
                ),
                if (!isPast)
                  IconButton(
                    onPressed: () => _showAddDistributorSheet(dayIndex),
                    icon: Container(
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        color: AppTheme.primaryColor,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Icon(Icons.add, color: Colors.white, size: 18),
                    ),
                  ),
              ],
            ),
          ),
          // Distributors List
          if (dayPlan.distributors.isNotEmpty)
            ...dayPlan.distributors.asMap().entries.map((entry) {
              final distIndex = entry.key;
              final dist = entry.value;
              return _buildDistributorItem(dist, dayIndex, distIndex, isPast);
            }),
          if (dayPlan.distributors.isEmpty)
            Padding(
              padding: const EdgeInsets.all(20),
              child: Text(
                isPast ? 'No visits were planned' : 'No visits planned yet',
                style: TextStyle(color: Colors.grey.shade400, fontSize: 13),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildDistributorItem(SelectedDistributor dist, int dayIndex, int distIndex, bool isPast) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: Colors.grey.shade100)),
      ),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: _getActivityColor(dist.activityType).withOpacity(0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Center(
              child: Text(
                dist.distributorName.isNotEmpty ? dist.distributorName[0].toUpperCase() : 'D',
                style: TextStyle(
                  color: _getActivityColor(dist.activityType),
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
                  dist.distributorName,
                  style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                Text(dist.distributorCode, style: TextStyle(fontSize: 11, color: Colors.grey.shade600)),
              ],
            ),
          ),
          // Individual time picker for each distributor
          if (!isPast)
            GestureDetector(
              onTap: () => _pickTimeForDistributor(dayIndex, distIndex),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                margin: const EdgeInsets.only(right: 6),
                decoration: BoxDecoration(
                  color: dist.visitTime != null ? Colors.green.shade50 : Colors.grey.shade100,
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(
                    color: dist.visitTime != null ? Colors.green.shade300 : Colors.grey.shade300,
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.access_time,
                      size: 12,
                      color: dist.visitTime != null ? Colors.green.shade700 : Colors.grey.shade600,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      dist.visitTime ?? 'Time',
                      style: TextStyle(
                        fontSize: 10,
                        color: dist.visitTime != null ? Colors.green.shade700 : Colors.grey.shade600,
                        fontWeight: dist.visitTime != null ? FontWeight.w600 : FontWeight.normal,
                      ),
                    ),
                  ],
                ),
              ),
            )
          else if (dist.visitTime != null && dist.visitTime!.isNotEmpty)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              margin: const EdgeInsets.only(right: 6),
              decoration: BoxDecoration(
                color: Colors.grey.shade100,
                borderRadius: BorderRadius.circular(6),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.access_time, size: 12, color: Colors.grey.shade500),
                  const SizedBox(width: 4),
                  Text(dist.visitTime!, style: TextStyle(fontSize: 10, color: Colors.grey.shade600)),
                ],
              ),
            ),
          // Activity type - tappable to change (only for non-past days)
          if (!isPast)
            GestureDetector(
              onTap: () => _showActivityPicker(dayIndex, distIndex),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: _getActivityColor(dist.activityType),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      dist.activityType,
                      style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(width: 2),
                    const Icon(Icons.arrow_drop_down, color: Colors.white, size: 14),
                  ],
                ),
              ),
            )
          else
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: _getActivityColor(dist.activityType),
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text(
                dist.activityType,
                style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.w600),
              ),
            ),
          if (!isPast)
            IconButton(
              onPressed: () => _removeDistributor(dayIndex, distIndex),
              icon: Icon(Icons.close, size: 18, color: Colors.red.shade400),
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(),
            ),
        ],
      ),
    );
  }

  void _showActivityPicker(int dayIndex, int distIndex) {
    final currentActivity = _weekPlan[dayIndex].distributors[distIndex].activityType;
    
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        padding: const EdgeInsets.all(20),
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Select Activity Type',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: _activityTypes.map((type) {
                final isSelected = currentActivity == type;
                return GestureDetector(
                  onTap: () {
                    _updateDistributorActivity(dayIndex, distIndex, type);
                    Navigator.pop(context);
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                    decoration: BoxDecoration(
                      color: isSelected ? _getActivityColor(type) : Colors.grey.shade100,
                      borderRadius: BorderRadius.circular(20),
                      border: isSelected ? null : Border.all(color: Colors.grey.shade300),
                    ),
                    child: Text(
                      type,
                      style: TextStyle(
                        color: isSelected ? Colors.white : AppTheme.textPrimary,
                        fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  void _updateDistributorActivity(int dayIndex, int distIndex, String activity) {
    final oldDist = _weekPlan[dayIndex].distributors[distIndex];
    
    setState(() {
      _weekPlan[dayIndex].distributors[distIndex] = SelectedDistributor(
        distributorId: oldDist.distributorId,
        distributorName: oldDist.distributorName,
        distributorCode: oldDist.distributorCode,
        activityType: activity,
        visitTime: oldDist.visitTime,
        comments: oldDist.comments,
      );
    });
  }

  Future<void> _pickTimeForDistributor(int dayIndex, int distIndex) async {
    final currentTime = _weekPlan[dayIndex].distributors[distIndex].visitTime;
    TimeOfDay initialTime = TimeOfDay.now();
    
    if (currentTime != null && currentTime.isNotEmpty) {
      final parts = currentTime.split(':');
      if (parts.length == 2) {
        initialTime = TimeOfDay(hour: int.parse(parts[0]), minute: int.parse(parts[1]));
      }
    }
    
    final time = await showTimePicker(
      context: context,
      initialTime: initialTime,
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(primary: AppTheme.primaryColor),
          ),
          child: child!,
        );
      },
    );
    
    if (time != null) {
      _updateDistributorTime(dayIndex, distIndex, time);
    }
  }

  void _updateDistributorTime(int dayIndex, int distIndex, TimeOfDay time) {
    final oldDist = _weekPlan[dayIndex].distributors[distIndex];
    final timeStr = '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}';
    
    setState(() {
      _weekPlan[dayIndex].distributors[distIndex] = SelectedDistributor(
        distributorId: oldDist.distributorId,
        distributorName: oldDist.distributorName,
        distributorCode: oldDist.distributorCode,
        activityType: oldDist.activityType,
        visitTime: timeStr,
        comments: oldDist.comments,
      );
    });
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

  void _removeDistributor(int dayIndex, int distIndex) {
    setState(() {
      _weekPlan[dayIndex].distributors.removeAt(distIndex);
    });
  }

  void _showAddDistributorSheet(int dayIndex) {
    final distributors = context.read<DistributorProvider>().distributors;
    // Map to store individual activity and time for each selected distributor
    Map<String, String> distributorActivities = {};
    Map<String, TimeOfDay?> distributorTimes = {};
    List<Distributor> selectedDistributors = [];

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => StatefulBuilder(
        builder: (context, setSheetState) => Container(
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
                decoration: BoxDecoration(color: Colors.grey.shade300, borderRadius: BorderRadius.circular(2)),
              ),
              Padding(
                padding: const EdgeInsets.all(20),
                child: Row(
                  children: [
                    Text(
                      'Add Visit - ${_weekPlan[dayIndex].dayName}',
                      style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                    ),
                    const Spacer(),
                    IconButton(onPressed: () => Navigator.pop(context), icon: const Icon(Icons.close)),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Row(
                  children: [
                    const Text('Select Distributors', style: TextStyle(fontWeight: FontWeight.w600)),
                    const Spacer(),
                    Text('${selectedDistributors.length} selected', style: TextStyle(color: Colors.grey.shade600)),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              // Distributors List with individual activity and time
              Expanded(
                child: ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  itemCount: distributors.length,
                  itemBuilder: (context, index) {
                    final dist = distributors[index];
                    final isSelected = selectedDistributors.any((d) => d.id == dist.id);
                    final isAlreadyPlanned = _weekPlan[dayIndex].distributors.any((d) => d.distributorId == dist.id);
                    final currentActivity = distributorActivities[dist.id] ?? 'Order';
                    final currentTime = distributorTimes[dist.id];
                    
                    return Container(
                      margin: const EdgeInsets.only(bottom: 8),
                      decoration: BoxDecoration(
                        color: isAlreadyPlanned 
                            ? Colors.grey.shade100 
                            : (isSelected ? AppTheme.primaryColor.withOpacity(0.1) : Colors.grey.shade50),
                        borderRadius: BorderRadius.circular(12),
                        border: isSelected ? Border.all(color: AppTheme.primaryColor, width: 2) : null,
                      ),
                      child: Column(
                        children: [
                          // Distributor row
                          GestureDetector(
                            onTap: isAlreadyPlanned ? null : () {
                              setSheetState(() {
                                if (isSelected) {
                                  selectedDistributors.removeWhere((d) => d.id == dist.id);
                                  distributorActivities.remove(dist.id);
                                  distributorTimes.remove(dist.id);
                                } else {
                                  selectedDistributors.add(dist);
                                  distributorActivities[dist.id] = 'Order';
                                }
                              });
                            },
                            child: Padding(
                              padding: const EdgeInsets.all(12),
                              child: Row(
                                children: [
                                  Container(
                                    width: 40,
                                    height: 40,
                                    decoration: BoxDecoration(
                                      color: isAlreadyPlanned ? Colors.grey : AppTheme.primaryColor.withOpacity(0.1),
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    child: Center(
                                      child: Text(
                                        dist.name[0].toUpperCase(),
                                        style: TextStyle(
                                          color: isAlreadyPlanned ? Colors.white : AppTheme.primaryColor,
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
                                          dist.name,
                                          style: TextStyle(
                                            fontWeight: FontWeight.w600,
                                            color: isAlreadyPlanned ? Colors.grey : AppTheme.textPrimary,
                                          ),
                                        ),
                                        Text(
                                          '${dist.code} • ${dist.address ?? 'No address'}',
                                          style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                                        ),
                                      ],
                                    ),
                                  ),
                                  if (isAlreadyPlanned)
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                      decoration: BoxDecoration(
                                        color: Colors.grey,
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: const Text('Planned', style: TextStyle(color: Colors.white, fontSize: 10)),
                                    )
                                  else
                                    Checkbox(
                                      value: isSelected,
                                      onChanged: (val) {
                                        setSheetState(() {
                                          if (val == true) {
                                            selectedDistributors.add(dist);
                                            distributorActivities[dist.id] = 'Order';
                                          } else {
                                            selectedDistributors.removeWhere((d) => d.id == dist.id);
                                            distributorActivities.remove(dist.id);
                                            distributorTimes.remove(dist.id);
                                          }
                                        });
                                      },
                                      activeColor: AppTheme.primaryColor,
                                    ),
                                ],
                              ),
                            ),
                          ),
                          // Activity and Time selector (only when selected)
                          if (isSelected && !isAlreadyPlanned)
                            Container(
                              padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Divider(height: 1),
                                  const SizedBox(height: 8),
                                  // Activity Type
                                  SingleChildScrollView(
                                    scrollDirection: Axis.horizontal,
                                    child: Row(
                                      children: _activityTypes.map((type) {
                                        final isActivitySelected = currentActivity == type;
                                        return GestureDetector(
                                          onTap: () => setSheetState(() => distributorActivities[dist.id] = type),
                                          child: Container(
                                            margin: const EdgeInsets.only(right: 6),
                                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                            decoration: BoxDecoration(
                                              color: isActivitySelected ? _getActivityColor(type) : Colors.grey.shade200,
                                              borderRadius: BorderRadius.circular(16),
                                            ),
                                            child: Text(
                                              type,
                                              style: TextStyle(
                                                fontSize: 11,
                                                color: isActivitySelected ? Colors.white : AppTheme.textSecondary,
                                                fontWeight: isActivitySelected ? FontWeight.w600 : FontWeight.normal,
                                              ),
                                            ),
                                          ),
                                        );
                                      }).toList(),
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  // Time picker
                                  GestureDetector(
                                    onTap: () async {
                                      final time = await showTimePicker(
                                        context: context, 
                                        initialTime: currentTime ?? TimeOfDay.now(),
                                      );
                                      if (time != null) {
                                        setSheetState(() => distributorTimes[dist.id] = time);
                                      }
                                    },
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                      decoration: BoxDecoration(
                                        color: currentTime != null ? Colors.green.shade50 : Colors.grey.shade200,
                                        borderRadius: BorderRadius.circular(8),
                                        border: Border.all(
                                          color: currentTime != null ? Colors.green.shade300 : Colors.grey.shade300,
                                        ),
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Icon(
                                            Icons.access_time,
                                            size: 14,
                                            color: currentTime != null ? Colors.green.shade700 : Colors.grey.shade600,
                                          ),
                                          const SizedBox(width: 4),
                                          Text(
                                            currentTime != null ? currentTime.format(context) : 'Set Time (Optional)',
                                            style: TextStyle(
                                              fontSize: 11,
                                              color: currentTime != null ? Colors.green.shade700 : Colors.grey.shade600,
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
                    );
                  },
                ),
              ),
              // Add Button
              Container(
                padding: const EdgeInsets.all(20),
                child: SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: selectedDistributors.isEmpty ? null : () {
                      _addDistributorsToDayWithIndividualSettings(
                        dayIndex, 
                        selectedDistributors, 
                        distributorActivities, 
                        distributorTimes,
                      );
                      Navigator.pop(context);
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.primaryColor,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    child: Text('Add ${selectedDistributors.length} Distributor(s)'),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _addDistributorsToDayWithIndividualSettings(
    int dayIndex, 
    List<Distributor> distributors, 
    Map<String, String> activities,
    Map<String, TimeOfDay?> times,
  ) {
    setState(() {
      for (final dist in distributors) {
        final activity = activities[dist.id] ?? 'Order';
        final time = times[dist.id];
        _weekPlan[dayIndex].distributors.add(SelectedDistributor(
          distributorId: dist.id,
          distributorName: dist.name,
          distributorCode: dist.code,
          activityType: activity,
          visitTime: time != null ? '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}' : null,
        ));
      }
    });
  }

  Widget _buildBottomBar() {
    final totalVisits = _weekPlan.fold(0, (sum, day) => sum + day.distributors.length);
    
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10, offset: const Offset(0, -5))],
      ),
      child: SafeArea(
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text('Total Visits', style: TextStyle(color: Colors.grey.shade600, fontSize: 12)),
                  Text('$totalVisits planned', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                ],
              ),
            ),
            ElevatedButton(
              onPressed: totalVisits == 0 || _isSaving ? null : _submitWeekPlan,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.primaryColor,
                padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 14),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              child: _isSaving
                  ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                  : const Text('Submit Plan', style: TextStyle(fontWeight: FontWeight.w600)),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _submitWeekPlan() async {
    setState(() => _isSaving = true);
    
    try {
      final authProvider = context.read<AuthProvider>();
      final userId = authProvider.user?.id;
      
      if (userId == null) {
        _showError('User not found');
        return;
      }

      // Create visits for each day
      int successCount = 0;
      for (final dayPlan in _weekPlan) {
        for (final dist in dayPlan.distributors) {
          try {
            await _apiService.post('/sales-planning/visits', body: {
              'salesmanId': userId,
              'distributorId': dist.distributorId,
              'visitDate': dayPlan.date.toIso8601String().split('T')[0],
              'visitTime': dist.visitTime,
              'activityType': dist.activityType,
              'comments': dist.comments,
            });
            successCount++;
          } catch (e) {
            debugPrint('Error creating visit: $e');
          }
        }
      }

      if (successCount > 0) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('$successCount visits planned successfully!'),
              backgroundColor: AppTheme.successColor,
              behavior: SnackBarBehavior.floating,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
          );
          Navigator.pop(context, true);
        }
      } else {
        _showError('Failed to create visits');
      }
    } catch (e) {
      _showError('Error: $e');
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: AppTheme.errorColor,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }
}

// Data classes
class DayPlanData {
  final String dayName;
  final DateTime date;
  final List<SelectedDistributor> distributors;

  DayPlanData({
    required this.dayName,
    required this.date,
    required this.distributors,
  });
}

class SelectedDistributor {
  final String distributorId;
  final String distributorName;
  final String distributorCode;
  final String activityType;
  final String? visitTime;
  final String? comments;

  SelectedDistributor({
    required this.distributorId,
    required this.distributorName,
    required this.distributorCode,
    required this.activityType,
    this.visitTime,
    this.comments,
  });
}
