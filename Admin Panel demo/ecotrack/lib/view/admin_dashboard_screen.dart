// admin_dashboard.dart
import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'dart:math';
import 'package:google_maps_flutter/google_maps_flutter.dart';

// Define performance thresholds (adjust these percentages as needed)
const double GOOD_WORKER_THRESHOLD = 70.0; // >= 70% resolved
const double AVERAGE_WORKER_THRESHOLD = 40.0; // 40% <= resolved < 70%
// NEW: Priority Colors and Keys
const Color HIGH_PRIORITY_COLOR = Color(0xFFF44336); // Red
const Color MEDIUM_PRIORITY_COLOR = Color(0xFFFF9800); // Orange
const Color LOW_PRIORITY_COLOR = Color(0xFF4CAF50); // Green
// NEW: Status Colors
const Color RESOLVED_COLOR = Color(0xFF4CAF50); // Green
const Color ASSIGNED_COLOR = Color(0xFFFF9800); // Orange
const Color PENDING_COLOR = Color(0xFFF44336); // Red

class AdminDashboard extends StatefulWidget {
  final Function(String) navigateTo;
  const AdminDashboard({super.key, required this.navigateTo});
  @override
  State<AdminDashboard> createState() => _AdminDashboardState();
}

class _AdminDashboardState extends State<AdminDashboard>
    with TickerProviderStateMixin {
  // State variables for complaint counts (from _fetchComplaintStats)
  int _totalComplaints = 0;
  int _openComplaints = 0;
  int _assignedComplaints = 0; // Represents 'In-Process' complaints
  int _resolvedComplaints = 0;
  // NEW: State Variable for Complaint Status Distribution Data
  Map<String, double> _complaintStatusDistribution = {};
  bool _isStatusChartLoading = true; // Use existing _isLoading initially
  // State variables for Priority Counts (for the Heatmap/Distribution)
  int _highPriorityCount = 0;
  int _mediumPriorityCount = 0;
  int _lowPriorityCount = 0;
  bool _isPriorityLoading = true;
  // NEW: State Variable for Map Markers
  Set<Marker> _complaintMarkers = {};
  // State variables for trend chart data
  Map<String, int> _dailyComplaintCounts = {};
  // State variable for loading
  bool _isLoading = true;
  bool _isTrendLoading = true;
  // State Variable for Worker Performance (fetched from 'workers' collection)
  // Key: Worker Name, Value: {'total': count, 'solved': count, 'performing': count, 'pending': count}
  Map<String, Map<String, int>> _workerPerformance = {};
  bool _isWorkerLoading = true;
  // State Variable for categorized performance data
  List<Map<String, dynamic>> _categorizedWorkers = [];
  String selectedTrendPeriod = '1D';
  late AnimationController _fadeController;
  // Default camera position: A central point if no complaints are found
  static const CameraPosition _kInitialPosition = CameraPosition(
    target: LatLng(18.5204, 73.8567), // Default to Pune
    zoom: 10,
  );
  @override
  void initState() {
    super.initState();
    _fetchComplaintStats();
    _fetchComplaintTrends(selectedTrendPeriod);
    _fetchWorkerPerformance();
    _fetchComplaintPriorityAndLocations(); // Now a real-time listener
    _fadeController = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    );
    _fadeController.forward();
  }

  @override
  void dispose() {
    _fadeController.dispose();
    super.dispose();
  }

  // --- Utility for Date Formatting ---
  String _formatDate(DateTime date, String period) {
    if (period == '1D') {
      return ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'][date.weekday -
          1];
    } else if (period == '30D' || period == '90D') {
      return '${date.month}/${date.day}';
    }
    return '';
  }

  // Helper to get a date string for the map key (e.g., "2025-11-01")
  String _toDailyKey(DateTime date) =>
      '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
  // === FIREBASE DATA FETCHING LOGIC - COMPLAINT STATS (FIXED FOR LOGIC AND CALCULATIONS) ===
  Future<void> _fetchComplaintStats() async {
    try {
      final snapshot =
          await FirebaseFirestore.instance.collection('complaints').get();
      int total = 0;
      int pending = 0; // Stored in _openComplaints
      int resolved = 0;

      for (var doc in snapshot.docs) {
        total++;
        final status =
            (doc.data()['status'] as String? ?? 'unknown').toLowerCase();

        // Count Resolved and Pending directly
        if (status == 'resolved' || status == 'closed') {
          resolved++;
        } else if (status == 'pending' || status == 'open') {
          pending++;
        }
      }

      // *** MODIFICATION: Calculate In-Process by Subtraction ***
      // The remaining complaints (those not explicitly counted as resolved or pending/open)
      // are categorized as 'In-Process' (Assigned, In-Progress, etc.).
      int inProcess = max(0, total - (resolved + pending));

      // Calculate Status Distribution percentages
      final Map<String, double> statusDistribution = {};
      if (total > 0) {
        statusDistribution['Resolved'] = (resolved / total) * 100;
        // Ensure 'In-Process' is included using the correct count
        statusDistribution['In-Process'] = (inProcess / total) * 100;
        statusDistribution['Pending'] = (pending / total) * 100;
      }

      if (mounted) {
        setState(() {
          _totalComplaints = total;
          _openComplaints = pending;
          _assignedComplaints = inProcess; // Assigning 'In-Process' count here
          _resolvedComplaints = resolved;
          _complaintStatusDistribution = statusDistribution;
          _isLoading = false;
          _isStatusChartLoading = false;
        });
      }
    } catch (e) {
      print('Error fetching complaint stats: $e');
      if (mounted) {
        setState(() {
          _isLoading = false;
          _isStatusChartLoading = false;
        });
      }
    }
  }

  // === FIREBASE DATA FETCHING LOGIC - COMPLAINT PRIORITY AND LOCATIONS (NOW REAL-TIME - unchanged) ===
  void _fetchComplaintPriorityAndLocations() {
    // Uses snapshots() to listen for real-time changes
    FirebaseFirestore.instance
        .collection('complaints')
        .snapshots()
        .listen((snapshot) {
          // Reset counters and marker list for every update
          int high = 0;
          int medium = 0;
          int low = 0;
          final Set<Marker> markers = {};
          int markerIdCounter = 0;
          for (var doc in snapshot.docs) {
            final data = doc.data();
            // 1. Priority Count Logic (Existing)
            final priority = data['priority'] as String? ?? 'Low';
            final normalizedPriority = priority.toLowerCase();

            if (normalizedPriority.contains('high')) {
              high++;
            } else if (normalizedPriority.contains('medium')) {
              medium++;
            } else if (normalizedPriority.contains('low')) {
              low++;
            }

            // 2. Map Marker Logic (Parsing the string location: "lat, lng")
            final locationString = data['location'] as String?;

            // Determine marker color (hue) based on priority
            double markerHue = BitmapDescriptor.hueGreen;
            if (normalizedPriority.contains('high')) {
              markerHue = BitmapDescriptor.hueRed;
            } else if (normalizedPriority.contains('medium')) {
              markerHue = BitmapDescriptor.hueOrange;
            }
            if (locationString != null) {
              try {
                final parts = locationString.split(',');
                if (parts.length == 2) {
                  final double? lat = double.tryParse(parts[0].trim());
                  final double? lng = double.tryParse(parts[1].trim());
                  if (lat != null && lng != null) {
                    final LatLng position = LatLng(lat, lng);
                    markers.add(
                      Marker(
                        markerId: MarkerId('complaint_${markerIdCounter++}'),
                        position: position,
                        icon: BitmapDescriptor.defaultMarkerWithHue(markerHue),
                        infoWindow: InfoWindow(
                          title: '${priority} Priority Complaint',
                          snippet:
                              'Status: ${data['status'] ?? 'Unknown'} - Category: ${data['category'] ?? 'N/A'}',
                        ),
                      ),
                    );
                  }
                }
              } catch (e) {
                print(
                  'Error parsing location string: $locationString, Error: $e',
                );
              }
            }
          }
          if (mounted) {
            setState(() {
              _highPriorityCount = high;
              _mediumPriorityCount = medium;
              _lowPriorityCount = low;
              _complaintMarkers = markers;
              _isPriorityLoading = false;
            });
          }
        })
        .onError((e) {
          print('Error fetching complaint data stream: $e');
          if (mounted) {
            setState(() {
              _isPriorityLoading = false;
            });
          }
        });
  }

  // === UPDATED FIREBASE DATA FETCHING LOGIC - WORKER PERFORMANCE (unchanged) ===
  Future<void> _fetchWorkerPerformance() async {
    if (mounted) {
      setState(() {
        _isWorkerLoading = true;
      });
    }
    try {
      // 1. Fetch data from the 'workers' collection
      final workersSnapshot =
          await FirebaseFirestore.instance.collection('workers').get();
      final Map<String, Map<String, int>> performanceData = {};
      for (var doc in workersSnapshot.docs) {
        final data = doc.data();
        final workerName =
            data['name'] as String? ?? 'Worker ${doc.id.substring(0, 4)}';
        final total = data['total'] as int? ?? 0;
        final solved = data['solved'] as int? ?? 0;
        final performing = data['performing'] as int? ?? 0;
        // Calculate pending complaints: Total - Solved
        final pending = max(0, total - solved);
        performanceData[workerName] = {
          'total': total,
          'resolved': solved,
          'assigned': performing,
          'open': pending,
        };
      }
      if (mounted) {
        setState(() {
          _workerPerformance = performanceData;
          _categorizedWorkers = _calculateWorkerMetrics(
            performanceData,
          ); // Calculates the categorization
          _isWorkerLoading = false;
        });
      }
    } catch (e) {
      print('Error fetching worker performance: $e');
      if (mounted) {
        setState(() {
          _isWorkerLoading = false;
        });
      }
    }
  }

  // === HELPER FUNCTION: Calculate Percentage and Categorize (unchanged) ===
  List<Map<String, dynamic>> _calculateWorkerMetrics(
    Map<String, Map<String, int>> performanceData,
  ) {
    List<Map<String, dynamic>> categorizedList = [];
    performanceData.forEach((workerName, stats) {
      final totalWork = stats['total'] ?? 0;
      final resolved = stats['resolved'] ?? 0;
      double resolvedPercentage = 0.0;
      String category = 'N/A';
      Color categoryColor = Colors.grey;
      if (totalWork > 0) {
        resolvedPercentage = (resolved / totalWork) * 100;
        if (resolvedPercentage >= GOOD_WORKER_THRESHOLD) {
          category = 'Good';
          categoryColor = const Color(0xFF4CAF50);
        } else if (resolvedPercentage >= AVERAGE_WORKER_THRESHOLD) {
          category = 'Average';
          categoryColor = const Color(0xFFFF9800);
        } else {
          category = 'Bad';
          categoryColor = const Color(0xFFF44336);
        }
      } else if (totalWork == 0 && resolved > 0) {
        // Handle case where total is 0 but resolved is non-zero (Data anomaly)
        resolvedPercentage = 100.0;
        category = 'Good (Anomaly)';
        categoryColor = const Color(0xFF4CAF50);
      } else {
        category = 'No Work';
        categoryColor = Colors.grey[400]!;
      }
      categorizedList.add({
        'name': workerName,
        'resolved': resolved,
        'total': totalWork,
        'percentage': resolvedPercentage,
        'category': category,
        'color': categoryColor,
      });
    });
    // Sort by percentage (highest first)
    categorizedList.sort(
      (a, b) =>
          (b['percentage'] as double).compareTo(a['percentage'] as double),
    );
    return categorizedList;
  }

  // === FIREBASE DATA FETCHING LOGIC - COMPLAINT TRENDS (unchanged) ===
  Future<void> _fetchComplaintTrends(String period) async {
    if (mounted) {
      setState(() {
        _isTrendLoading = true;
      });
    }
    try {
      final now = DateTime.now();
      DateTime startDate;
      int days = 7;
      if (period == '1D') {
        startDate = now.subtract(const Duration(days: 6));
        days = 7;
      } else if (period == '30D') {
        startDate = now.subtract(const Duration(days: 29));
        days = 30;
      } else if (period == '90D') {
        startDate = now.subtract(const Duration(days: 89));
        days = 90;
      } else {
        return;
      }
      // Normalize to start of day
      startDate = DateTime(startDate.year, startDate.month, startDate.day);
      // Initialize all dates with 0 counts
      final Map<String, int> dailyCounts = {};
      for (int i = 0; i < days; i++) {
        final date = startDate.add(Duration(days: i));
        dailyCounts[_toDailyKey(date)] = 0;
      }
      // Fetch ALL complaints (no date filter in query)
      final snapshot =
          await FirebaseFirestore.instance.collection('complaints').get();
      // Process each document
      for (var doc in snapshot.docs) {
        final data = doc.data();
        dynamic timestamp;
        if (data.containsKey('creationDate')) {
          timestamp = data['creationDate'];
        } else if (data.containsKey('timestamp')) {
          timestamp = data['timestamp'];
        } else if (data.containsKey('createdAt')) {
          timestamp = data['createdAt'];
        } else if (data.containsKey('created_at')) {
          timestamp = data['created_at'];
        } else if (data.containsKey('date')) {
          timestamp = data['date'];
        }
        if (timestamp != null) {
          DateTime? date;
          if (timestamp is Timestamp) {
            date = timestamp.toDate();
          } else if (timestamp is String) {
            try {
              date = DateTime.parse(timestamp);
            } catch (e) {}
          } else if (timestamp is int) {
            date = DateTime.fromMillisecondsSinceEpoch(timestamp);
          }
          if (date != null &&
              date.isAfter(startDate.subtract(const Duration(days: 1))) &&
              date.isBefore(now.add(const Duration(days: 1)))) {
            final key = _toDailyKey(date);
            if (dailyCounts.containsKey(key)) {
              dailyCounts[key] = dailyCounts[key]! + 1;
            }
          }
        }
      }
      if (mounted) {
        setState(() {
          _dailyComplaintCounts = dailyCounts;
          _isTrendLoading = false;
        });
      }
    } catch (e) {
      print('Error fetching complaint trends: $e');
      if (mounted) {
        setState(() {
          _isTrendLoading = false;
        });
      }
    }
  }

  // Helper to generate FlSpot data from the fetched map (unchanged)
  List<FlSpot> _getTrendSpots(String period) {
    if (_dailyComplaintCounts.isEmpty) return const [];
    final List<String> sortedKeys = _dailyComplaintCounts.keys.toList()..sort();
    final List<FlSpot> spots = [];
    for (int i = 0; i < sortedKeys.length; i++) {
      final key = sortedKeys[i];
      final count = _dailyComplaintCounts[key]!;
      spots.add(FlSpot(i.toDouble(), count.toDouble()));
    }
    if (spots.length < 2) {
      return [
        FlSpot(0, (spots.isNotEmpty ? spots.first.y : 0)),
        FlSpot(1, (spots.isNotEmpty ? spots.first.y : 0)),
      ];
    }
    return spots;
  }

  // Helper to get X-axis titles (unchanged)
  Widget _getBottomTitleWidget(double value, TitleMeta meta, String period) {
    final List<String> sortedKeys = _dailyComplaintCounts.keys.toList()..sort();
    if (value.toInt() >= 0 && value.toInt() < sortedKeys.length) {
      final key = sortedKeys[value.toInt()];
      final dateParts = key.split('-');
      final date = DateTime(
        int.parse(dateParts[0]),
        int.parse(dateParts[1]),
        int.parse(dateParts[2]),
      );
      String label;
      if (period == '1D') {
        label =
            ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'][date.weekday - 1];
      } else if (period == '30D' || period == '90D') {
        if (value.toInt() % (period == '30D' ? 5 : 15) == 0 ||
            value.toInt() == sortedKeys.length - 1) {
          label = '${date.month}/${date.day}';
        } else {
          return Container();
        }
      } else {
        label = '';
      }
      return Padding(
        padding: const EdgeInsets.only(top: 8),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 10,
            color: Colors.grey[600],
            fontWeight: FontWeight.w500,
          ),
        ),
      );
    }
    return Container();
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final isTablet = size.width < 1024 && size.width >= 768;
    final isMobile = size.width < 768;
    return Scaffold(
      body: Row(
        children: [
          Expanded(
            child: Container(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [Color(0xFFE8F5E9), Color(0xFFF1F8F4)],
                ),
              ),
              child: Column(
                children: [
                  Expanded(
                    child: _buildDashboardContent(size, isMobile, isTablet),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDashboardContent(Size size, bool isMobile, bool isTablet) {
    // Helper to apply the Card styling and structure
    Widget chartCardWrapper({
      required String title,
      required Widget child,
      int delay = 0,
      bool isScaleAnimated = true,
    }) {
      final cardContent = Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [Colors.white, Colors.white.withOpacity(0.95)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.06),
              blurRadius: 20,
              offset: const Offset(0, 8),
            ),
          ],
          border: Border.all(color: Colors.grey[100]!, width: 1),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                letterSpacing: -0.5,
              ),
            ),
            const SizedBox(height: 20),
            child,
          ],
        ),
      );
      if (isScaleAnimated) {
        return TweenAnimationBuilder<double>(
          tween: Tween(begin: 0.0, end: 1.0),
          duration: Duration(milliseconds: 600 + delay),
          curve: Curves.easeOutBack,
          builder: (context, value, _) {
            return Transform.scale(
              scale: value,
              child: Opacity(
                opacity: value.clamp(0.0, 1.0),
                child: cardContent,
              ),
            );
          },
        );
      }
      return cardContent;
    }

    return SingleChildScrollView(
      padding: EdgeInsets.all(isMobile ? 16 : (isTablet ? 24 : 36)),
      child: FadeTransition(
        opacity: _fadeController.drive(
          Tween<double>(
            begin: 0.0,
            end: 1.0,
          ).chain(CurveTween(curve: Curves.easeInOut)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Admin Dashboard',
              style: TextStyle(
                fontSize: isMobile ? 24 : 32,
                fontWeight: FontWeight.bold,
                letterSpacing: -1,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Environmental Complaint Management System',
              style: TextStyle(
                fontSize: isMobile ? 14 : 16,
                color: Colors.grey[600],
                fontWeight: FontWeight.w500,
              ),
            ),
            SizedBox(height: isMobile ? 20 : 32),
            _isLoading
                ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(32.0),
                    child: CircularProgressIndicator(
                      color: const Color(0xFF4CAF50),
                    ),
                  ),
                )
                : LayoutBuilder(
                  builder: (context, constraints) {
                    int crossAxisCount = isMobile ? 1 : (isTablet ? 2 : 4);
                    double spacing = isMobile ? 12 : 20;
                    double itemWidth =
                        (constraints.maxWidth -
                            (spacing * (crossAxisCount - 1))) /
                        crossAxisCount;
                    double itemHeight =
                        isMobile
                            ? 140
                            : (isTablet ? itemWidth / 2 : itemWidth / 1.5);
                    return GridView.count(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      crossAxisCount: crossAxisCount,
                      mainAxisSpacing: spacing,
                      crossAxisSpacing: spacing,
                      childAspectRatio: itemWidth / itemHeight,
                      children: [
                        _buildComplaintCard(
                          'Total Complaints',
                          _totalComplaints.toString(),
                          Icons.description_rounded,
                          const Color(0xFF2196F3),
                          0,
                        ),
                        _buildComplaintCard(
                          'Open Complaints',
                          _openComplaints.toString(),
                          Icons.error_outline_rounded,
                          const Color(0xFFF44336),
                          100,
                        ),
                        _buildComplaintCard(
                          'Assigned Complaints',
                          _assignedComplaints.toString(),
                          Icons.assignment_turned_in_rounded,
                          const Color(0xFFFF9800),
                          200,
                        ),
                        _buildComplaintCard(
                          'Resolved Complaints',
                          _resolvedComplaints.toString(),
                          Icons.check_circle_rounded,
                          const Color(0xFF4CAF50),
                          300,
                        ),
                      ],
                    );
                  },
                ),
            SizedBox(height: isMobile ? 20 : 32),
            // --- CHARTS ROW ---
            if (isMobile)
              Column(
                children: [
                  chartCardWrapper(
                    title: 'Complaint Resolution Trend',
                    delay: 600,
                    child: _buildTrendChart(isMobile),
                  ),
                  const SizedBox(height: 20),
                  // Complaint Status Distribution Chart
                  chartCardWrapper(
                    title: 'Complaint Status Distribution',
                    delay: 650,
                    child: _buildComplaintStatusChart(isMobile),
                  ),
                ],
              )
            else
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    flex: isTablet ? 1 : 2,
                    child: chartCardWrapper(
                      title: 'Complaint Resolution Trend',
                      delay: 600,
                      child: _buildTrendChart(isMobile),
                    ),
                  ),
                  const SizedBox(width: 20),
                  // Complaint Status Distribution Chart
                  Expanded(
                    child: chartCardWrapper(
                      title: 'Complaint Status Distribution',
                      delay: 650,
                      child: _buildComplaintStatusChart(isMobile),
                    ),
                  ),
                ],
              ),
            SizedBox(height: isMobile ? 20 : 32),
            // --- WORKER PERFORMANCE TABLE ROW ---
            // chartCardWrapper(
            //     title: 'Worker Performance Ranking (Resolved %)',
            //     delay: 950,
            //     child: _buildWorkerPerformanceTable(isMobile)),
            SizedBox(height: isMobile ? 20 : 32),
            // --- MAP & QUICK ACTIONS ROW (MAP REPLACES BAR CHART & PLACEHOLDER) ---
            if (isMobile)
              Column(
                children: [
                  chartCardWrapper(
                    title: 'Complaint Locations & Priority Map',
                    delay: 700,
                    child: _buildComplaintMap(),
                  ),
                  const SizedBox(height: 20),
                  _buildQuickActionsColumn(),
                ],
              )
            else
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    flex: isTablet ? 1 : 2,
                    child: chartCardWrapper(
                      title: 'Complaint Locations & Priority Map',
                      delay: 700,
                      child: _buildComplaintMap(),
                    ),
                  ),
                  const SizedBox(width: 20),
                  Expanded(child: _buildQuickActionsColumn()),
                ],
              ),
          ],
        ),
      ),
    );
  }

  // --- Complaint Trend Chart Widget (No changes needed) ---
  Widget _buildTrendChart(bool isMobile) {
    final spots = _getTrendSpots(selectedTrendPeriod);
    final double minY = spots.isEmpty ? 0 : spots.map((s) => s.y).reduce(min);
    final double maxY = spots.isEmpty ? 10 : spots.map((s) => s.y).reduce(max);
    final double yRange = maxY - minY;
    final double chartMinY = max(0, minY - (yRange * 0.1));
    final double chartMaxY = maxY + (yRange * 0.2);
    final double finalMaxY = chartMaxY < 2 ? 2 : chartMaxY;
    final double interval = (finalMaxY - chartMinY) / 4;
    final double safeInterval = max(1.0, interval.ceilToDouble());
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            _buildPeriodButton('1D'),
            _buildPeriodButton('30D'),
            _buildPeriodButton('90D'),
          ],
        ),
        const SizedBox(height: 24),
        _isTrendLoading
            ? Container(
              height: isMobile ? 200 : 220,
              alignment: Alignment.center,
              child: const CircularProgressIndicator(color: Color(0xFF4CAF50)),
            )
            : SizedBox(
              height: isMobile ? 200 : 220,
              child: LineChart(
                LineChartData(
                  minX: spots.isNotEmpty ? spots.first.x : 0,
                  maxX:
                      spots.isNotEmpty
                          ? spots.last.x
                          : (selectedTrendPeriod == '1D' ? 6 : 0).toDouble(),
                  minY: chartMinY,
                  maxY: finalMaxY,
                  gridData: FlGridData(
                    show: true,
                    drawVerticalLine: false,
                    horizontalInterval: safeInterval,
                    getDrawingHorizontalLine: (value) {
                      return FlLine(color: Colors.grey[200], strokeWidth: 1);
                    },
                  ),
                  titlesData: FlTitlesData(
                    leftTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        reservedSize: isMobile ? 35 : 45,
                        interval: safeInterval,
                        getTitlesWidget: (value, meta) {
                          return Text(
                            '${value.toInt()}',
                            style: TextStyle(
                              fontSize: isMobile ? 10 : 11,
                              color: Colors.grey[600],
                              fontWeight: FontWeight.w500,
                            ),
                          );
                        },
                      ),
                    ),
                    bottomTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        reservedSize: 30,
                        interval: 1,
                        getTitlesWidget:
                            (value, meta) => _getBottomTitleWidget(
                              value,
                              meta,
                              selectedTrendPeriod,
                            ),
                      ),
                    ),
                    rightTitles: AxisTitles(
                      sideTitles: SideTitles(showTitles: false),
                    ),
                    topTitles: AxisTitles(
                      sideTitles: SideTitles(showTitles: false),
                    ),
                  ),
                  borderData: FlBorderData(show: false),
                  lineBarsData: [
                    LineChartBarData(
                      spots: spots,
                      isCurved: true,
                      color: const Color(0xFF4CAF50),
                      barWidth: 4,
                      dotData: FlDotData(
                        show: spots.length <= 15,
                        getDotPainter: (spot, percent, barData, index) {
                          return FlDotCirclePainter(
                            radius: 5,
                            color: Colors.white,
                            strokeWidth: 3,
                            strokeColor: const Color(0xFF4CAF50),
                          );
                        },
                      ),
                      belowBarData: BarAreaData(
                        show: true,
                        gradient: LinearGradient(
                          colors: [
                            const Color(0xFF4CAF50).withOpacity(0.3),
                            const Color(0xFF4CAF50).withOpacity(0.05),
                          ],
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
      ],
    );
  }

  // === WIDGET: Complaint Status Distribution Pie Chart (CONFIRMED CORRECT LOGIC) ===
  Widget _buildComplaintStatusChart(bool isMobile) {
    final statusMap = _complaintStatusDistribution;
    // Use keys set in _fetchComplaintStats: 'Resolved', 'In-Process', 'Pending'
    final double totalResolved = statusMap['Resolved'] ?? 0;
    final double totalInProcess = statusMap['In-Process'] ?? 0;
    final double totalPending = statusMap['Pending'] ?? 0;

    final double totalPercentage =
        totalResolved + totalInProcess + totalPending;
    final bool hasData = totalPercentage > 0;
    // Data for Pie Chart and Legend
    final List<Map<String, dynamic>> sectionsData = [
      {
        'title': 'Resolved: ${totalResolved.toStringAsFixed(1)}%',
        'value': totalResolved,
        'color': RESOLVED_COLOR,
        'count': _resolvedComplaints,
      },
      // Explicitly label and use the data for In-Process
      {
        'title': 'Assigned/In-Process: ${totalInProcess.toStringAsFixed(1)}%',
        'value': totalInProcess,
        'color': ASSIGNED_COLOR,
        'count': _assignedComplaints,
      },
      {
        'title': 'Pending/Open: ${totalPending.toStringAsFixed(1)}%',
        'value': totalPending,
        'color': PENDING_COLOR,
        'count': _openComplaints,
      },
    ]..sort((a, b) => (b['value'] as double).compareTo(a['value'] as double));
    final pieSections =
        sectionsData
            .map((data) {
              if ((data['value'] as double) > 0) {
                return PieChartSectionData(
                  value: data['value'] as double,
                  color: data['color'] as Color,
                  radius: isMobile ? 45 : 50,
                  showTitle: false,
                );
              }
              return null;
            })
            .whereType<PieChartSectionData>()
            .toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _isStatusChartLoading
            ? Container(
              height: isMobile ? 180 : 220,
              alignment: Alignment.center,
              child: const CircularProgressIndicator(color: RESOLVED_COLOR),
            )
            : SizedBox(
              height: isMobile ? 180 : 220,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  // 1. The Pie Chart
                  PieChart(
                    PieChartData(
                      sectionsSpace: 3,
                      centerSpaceRadius: isMobile ? 60 : 70,
                      sections:
                          hasData
                              ? pieSections
                              : [
                                // Fallback section for 0 total complaints
                                PieChartSectionData(
                                  value: 100,
                                  color: Colors.grey[300]!,
                                  radius: isMobile ? 45 : 50,
                                  showTitle: false,
                                ),
                              ],
                    ),
                  ),
                  // 2. Custom Overlay for "No Data" message
                  if (!hasData && !_isStatusChartLoading)
                    Center(
                      child: Text(
                        'No Complaints Found',
                        style: TextStyle(
                          fontSize: isMobile ? 16 : 18,
                          fontWeight: FontWeight.bold,
                          color: Colors.grey[400],
                        ),
                      ),
                    ),
                  if (hasData)
                    Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          _totalComplaints.toString(),
                          style: TextStyle(
                            fontSize: isMobile ? 24 : 30,
                            fontWeight: FontWeight.w900,
                            color: Colors.grey[800],
                          ),
                        ),
                        Text(
                          'Total',
                          style: TextStyle(
                            fontSize: isMobile ? 12 : 14,
                            fontWeight: FontWeight.w500,
                            color: Colors.grey[600],
                          ),
                        ),
                      ],
                    ),
                ],
              ),
            ),
        const SizedBox(height: 20),
        // Dynamically build the legend, only showing sections with value > 0
        ...sectionsData
            .where((data) => (data['value'] as double) > 0)
            .map(
              (data) => _buildLegendItem(
                '${data['title']} (${data['count']} total)',
                data['color'] as Color,
              ),
            ),
        if (!hasData && !_isStatusChartLoading)
          _buildLegendItem('No Complaints Found', Colors.grey[300]!),
      ],
    );
  }

  // --- Worker Performance TABLE WIDGET (Categorization) (FIXED) ---
  Widget _buildWorkerPerformanceTable(bool isMobile) {
    if (_isWorkerLoading) {
      return const Center(
        child: CircularProgressIndicator(color: Color(0xFF4CAF50)),
      );
    }
    if (_categorizedWorkers.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(32),
        alignment: Alignment.center,
        child: Text(
          'No worker data available for ranking.',
          style: TextStyle(color: Colors.grey[600]),
        ),
      );
    }
    if (isMobile) {
      return Column(
        children:
            _categorizedWorkers.map((worker) {
              return Padding(
                padding: const EdgeInsets.only(bottom: 8.0),
                child: ListTile(
                  leading: CircleAvatar(
                    backgroundColor: worker['color'] as Color,
                    radius: 6,
                  ),
                  title: Text(
                    worker['name'] as String,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                    ),
                  ),
                  subtitle: Text(
                    'Resolved: ${worker['resolved']} / ${worker['total']} (${worker['percentage'].toStringAsFixed(1)}%)',
                    style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                  ),
                  trailing: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: (worker['color'] as Color).withOpacity(0.1),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      worker['category'] as String,
                      style: TextStyle(
                        color: worker['color'] as Color,
                        fontWeight: FontWeight.w700,
                        fontSize: 12,
                      ),
                    ),
                  ),
                ),
              );
            }).toList(),
      );
    }
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        border: Border.all(color: Colors.grey[200]!),
        borderRadius: BorderRadius.circular(12),
      ),
      child: DataTable(
        columnSpacing: 20,
        dataRowHeight: 50,
        headingRowColor: MaterialStateProperty.all(Colors.grey[50]),
        columns: const [
          DataColumn(
            label: Text(
              'Worker',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
          DataColumn(
            label: Text(
              'Total Work',
              style: TextStyle(fontWeight: FontWeight.bold),
              textAlign: TextAlign.center,
            ),
          ),
          DataColumn(
            label: Text(
              'Resolved',
              style: TextStyle(fontWeight: FontWeight.bold),
              textAlign: TextAlign.center,
            ),
          ),
          // FIX APPLIED HERE: Corrected the redundant DataColumn nesting
          DataColumn(
            label: Text(
              'Resolved %',
              style: TextStyle(fontWeight: FontWeight.bold),
              textAlign: TextAlign.right,
            ),
          ),
          DataColumn(
            label: Text(
              'Category',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
        ],
        rows:
            _categorizedWorkers.map((worker) {
              return DataRow(
                cells: [
                  DataCell(Text(worker['name'] as String)),
                  DataCell(Center(child: Text(worker['total'].toString()))),
                  DataCell(Center(child: Text(worker['resolved'].toString()))),
                  DataCell(
                    Align(
                      alignment: Alignment.centerRight,
                      child: Text(
                        '${worker['percentage'].toStringAsFixed(1)}%',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: worker['color'] as Color,
                        ),
                      ),
                    ),
                  ),
                  DataCell(
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: (worker['color'] as Color).withOpacity(0.1),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        worker['category'] as String,
                        style: TextStyle(
                          color: worker['color'] as Color,
                          fontWeight: FontWeight.w700,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ),
                ],
              );
            }).toList(),
      ),
    );
  }

  // === WIDGET: Complaint Map (Full height, no legend - unchanged) ===
  Widget _buildComplaintMap() {
    if (_isPriorityLoading) {
      return Container(
        height: 480, // Full height
        alignment: Alignment.center,
        child: const CircularProgressIndicator(color: HIGH_PRIORITY_COLOR),
      );
    }
    // Calculate a good center position for the map
    LatLng initialCenter = _kInitialPosition.target;
    double mapZoom = _kInitialPosition.zoom;

    if (_complaintMarkers.isNotEmpty) {
      // Simple mean of all marker positions for a quick center
      double totalLat = 0;
      double totalLng = 0;
      for (var marker in _complaintMarkers) {
        totalLat += marker.position.latitude;
        totalLng += marker.position.longitude;
      }
      initialCenter = LatLng(
        totalLat / _complaintMarkers.length,
        totalLng / _complaintMarkers.length,
      );
      mapZoom = 12;
    }

    // The previous legend and note are intentionally removed here for a cleaner look.
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // 1. Map View
        Container(
          height: 480, // Full height
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Colors.grey[200]!, width: 1),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: GoogleMap(
              mapType: MapType.normal,
              initialCameraPosition: CameraPosition(
                target: initialCenter,
                zoom: mapZoom,
              ),
              markers: _complaintMarkers,
              onMapCreated: (GoogleMapController controller) {
                // Future implementation could store the controller
              },
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildQuickActionsColumn() {
    return Column(
      children: [
        _buildQuickActionCard(
          'View Complaints',
          'Manage all complaints',
          Icons.visibility_rounded,
          const Color(0xFF2196F3),
          750,
        ),
        const SizedBox(height: 16),
        _buildQuickActionCard(
          'Go to Users',
          'Citizen and worker management',
          Icons.people_rounded,
          const Color(0xFF4CAF50),
          800,
        ),
        const SizedBox(height: 16),
        _buildQuickActionCard(
          'Marketplace Overview',
          'Products & sales',
          Icons.shopping_cart_rounded,
          const Color(0xFF9C27B0),
          850,
        ),
        const SizedBox(height: 16),
        _buildQuickActionCard(
          'Open Analytics',
          'Detailed reports',
          Icons.analytics_rounded,
          const Color(0xFFFF9800),
          900,
        ),
      ],
    );
  }

  Widget _buildComplaintCard(
    String title,
    String value,
    IconData icon,
    Color color,
    int delay,
  ) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.0, end: 1.0),
      duration: Duration(milliseconds: 600 + delay),
      curve: Curves.easeOutBack,
      builder: (context, animValue, child) {
        return Transform.scale(
          scale: animValue,
          child: Opacity(
            opacity: animValue.clamp(0.0, 1.0),
            child: Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [color.withOpacity(0.1), color.withOpacity(0.05)],
                ),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: color.withOpacity(0.2), width: 2),
                boxShadow: [
                  BoxShadow(
                    color: color.withOpacity(0.15),
                    blurRadius: 20,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          title.toUpperCase(),
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: Colors.grey[600],
                            letterSpacing: 1,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [color, color.withOpacity(0.8)],
                          ),
                          borderRadius: BorderRadius.circular(12),
                          boxShadow: [
                            BoxShadow(
                              color: color.withOpacity(0.4),
                              blurRadius: 12,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: Icon(icon, color: Colors.white, size: 22),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    value,
                    style: TextStyle(
                      fontSize: 32,
                      fontWeight: FontWeight.w900,
                      color: color,
                      letterSpacing: -1,
                      height: 1,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.green[50],
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.trending_up_rounded,
                          size: 14,
                          color: Colors.green[700],
                        ),
                        const SizedBox(width: 4),
                        Text(
                          '+6%',
                          style: TextStyle(
                            fontSize: 11,
                            color: Colors.green[700],
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildPeriodButton(String period) {
    bool isSelected = selectedTrendPeriod == period;
    return GestureDetector(
      onTap: () {
        if (selectedTrendPeriod != period) {
          setState(() {
            selectedTrendPeriod = period;
          });
          _fetchComplaintTrends(period);
        }
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        margin: const EdgeInsets.only(left: 8),
        decoration: BoxDecoration(
          gradient:
              isSelected
                  ? const LinearGradient(
                    colors: [Color(0xFF4CAF50), Color(0xFF66BB6A)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  )
                  : null,
          color: isSelected ? null : Colors.grey[100],
          borderRadius: BorderRadius.circular(10),
          boxShadow:
              isSelected
                  ? [
                    BoxShadow(
                      color: const Color(0xFF4CAF50).withOpacity(0.3),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ]
                  : null,
        ),
        child: Text(
          period,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: isSelected ? Colors.white : Colors.grey[700],
            letterSpacing: -0.2,
          ),
        ),
      ),
    );
  }

  Widget _buildLegendItem(String label, Color color) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Container(
            width: 14,
            height: 14,
            decoration: BoxDecoration(
              color: color,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: color.withOpacity(0.4),
                  blurRadius: 6,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              label,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w500,
                color: Colors.grey[700],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQuickActionCard(
    String title,
    String subtitle,
    IconData icon,
    Color color,
    int delay,
  ) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.0, end: 1.0),
      duration: Duration(milliseconds: 600 + delay),
      curve: Curves.easeOutBack,
      builder: (context, value, child) {
        return Transform.scale(
          scale: value,
          child: Opacity(
            opacity: value.clamp(0.0, 1.0),
            child: Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [Colors.white, Colors.white.withOpacity(0.95)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.06),
                    blurRadius: 20,
                    offset: const Offset(0, 8),
                  ),
                ],
                border: Border.all(color: Colors.grey[100]!, width: 1),
              ),
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  borderRadius: BorderRadius.circular(16),
                  // Quick Action cards मध्ये असं add कर:
                  onTap: () {
                    if (title == 'Go to Users') {
                      widget.navigateTo('Manage Users');
                    } else if (title == 'View Complaints') {
                      widget.navigateTo('Complaints Overview');
                    } else if (title == 'Open Analytics') {
                      widget.navigateTo('Analytics');
                    }
                  },
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: [color, color.withOpacity(0.8)],
                            ),
                            borderRadius: BorderRadius.circular(12),
                            boxShadow: [
                              BoxShadow(
                                color: color.withOpacity(0.3),
                                blurRadius: 12,
                                offset: const Offset(0, 4),
                              ),
                            ],
                          ),
                          child: Icon(icon, color: Colors.white, size: 24),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                title,
                                style: const TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.bold,
                                  letterSpacing: -0.2,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                subtitle,
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Colors.grey[600],
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Icon(
                          Icons.arrow_forward_ios_rounded,
                          size: 16,
                          color: Colors.grey[400],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
