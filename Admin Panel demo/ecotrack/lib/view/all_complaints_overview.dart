import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'assign_worker_page.dart'; // Existing import - ensure this file exists

// =========================================================================
// FIREBASE MODEL & CONVERTERS
// =========================================================================
class Complaint {
  final String email;
  final String id;
  final String name;
  final String category;
  final String area; // Kept in model but removed from UI tables/cards
  String status; // Can be updated
  Color statusColor; // Can be updated
  String assignedWorker; // Can be updated
  final String date;
  final String dateText;
  final String severity;
  final Color severityColor;
  final Color severityTextColor;
  final String description;
  final String address;
  final String
  imageUrl; // <-- OLD FIELD: Still kept in model for backwards compatibility
  final String title;
  // 🟢 NEW: Field to hold the citizen's ID for fetching their profile picture
  final String citizenId;

  // 🟢 HELPER: Safely convert Firestore value (Timestamp or String) to a display format
  static String _formatDateForDisplay(dynamic dateValue) {
    DateTime? date;

    if (dateValue is Timestamp) {
      date = dateValue.toDate();
    } else if (dateValue is String) {
      try {
        final parts = dateValue.split('-');
        if (parts.length == 3) {
          // Reformat to 'yyyy-mm-dd' for standard parsing
          date = DateTime.tryParse('${parts[2]}-${parts[1]}-${parts[0]}');
        } else {
          // Try parsing as a standard ISO string
          date = DateTime.tryParse(dateValue);
        }
      } catch (_) {
        date = null;
      }
    }

    if (date != null) {
      final d = date.day.toString().padLeft(2, '0');
      final m = date.month.toString().padLeft(2, '0');
      final y = date.year;
      // Format as DD-MM-YYYY for display in the table
      return '$d-$m-$y';
    }
    return 'N/A';
  }

  Complaint.fromMap(Map<String, dynamic> data)
    : email = data['id'] ?? '',
      id = data['id'] ?? '#ECO-000',
      name = data['name'] ?? 'N/A',
      category = data['category'] ?? 'N/A',
      area = data['area'] ?? 'N/A',
      status = data['status'] ?? 'Pending',
      statusColor = _getStatusColor(data['status'] ?? 'Pending'),
      assignedWorker = data['assignedWorker'] ?? 'Not Assigned',
      // Ensure date is stored as a proper string representation for sorting
      date =
          (data['date'] is Timestamp)
              ? (data['date'] as Timestamp).toDate().toString()
              : (data['date']?.toString() ?? DateTime(1970).toString()),
      // Calculate the display text from the raw data
      dateText = _formatDateForDisplay(data['date']),
      severity = data['priority'] ?? 'Low',
      severityColor = _getSeverityBgColor(data['priority'] ?? 'Low'),
      severityTextColor = _getSeverityTextColor(data['priority'] ?? 'Low'),
      description = data['description'] ?? 'No description provided.',
      address = data['address'] ?? 'Unknown Location',
      imageUrl = data['imageUrl'] ?? '', // Kept for legacy data model
      title = data['title'] ?? '',
      // 🟢 NEW: Map 'filedBy' (the citizen's ID/document name) from the complaint
      citizenId = data['filedBy'] ?? '';

  Map<String, dynamic> toMap() {
    return {
      'email': email,
      'id': id,
      'name': name,
      'category': category,
      'area': area,
      'status': status,
      'assignedWorker': assignedWorker,
      'date': date,
      'dateText': dateText.toString(),
      'priority': severity,
      'severityColor': severityColor.value.toString(),
      'severityTextColor': severityTextColor.value.toString(),
      'description': description,
      'address': address,
      'imageUrl': imageUrl,
      'title': title,
      'filedBy': citizenId,
    };
  }

  static Color _getStatusColor(String status) {
    switch (status) {
      case 'Pending':
        return Colors.orange;
      case 'In Progress':
        return Colors.blue;
      case 'Resolved':
        return Colors.green;
      default:
        // IMPORTANT: Handle unexpected status value gracefully in the model as well
        return Colors.grey;
    }
  }

  static Color _getSeverityBgColor(String severity) {
    switch (severity) {
      case 'High':
        return Colors.red.shade100;
      case 'Medium':
        return Colors.orange.shade100;
      case 'Low':
        return Colors.green.shade100;
      default:
        return Colors.grey.shade100;
    }
  }

  static Color _getSeverityTextColor(String severity) {
    switch (severity) {
      case 'High':
        return Colors.red.shade700;
      case 'Medium':
        return Colors.orange.shade700;
      case 'Low':
        return Colors.green.shade700;
      default:
        return Colors.grey.shade700;
    }
  }
}

// =========================================================================
// ALL COMPLAINTS OVERVIEW WIDGET
// =========================================================================

class AllComplaintsOverview extends StatefulWidget {
  final Function(String, {Complaint? complaint}) navigateTo;

  const AllComplaintsOverview({super.key, required this.navigateTo});

  @override
  State<AllComplaintsOverview> createState() => _AllComplaintsOverviewState();
}

class _AllComplaintsOverviewState extends State<AllComplaintsOverview> {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  List<Complaint> allComplaintsList = [];

  String? selectedStatus = 'All Status';
  String? selectedCategory = 'All Category';
  String?
  selectedArea; // Area selection is now functionally unused in filtering
  final TextEditingController _searchController = TextEditingController();
  final TextEditingController _fromDateController = TextEditingController();
  final TextEditingController _toDateController = TextEditingController();

  String sortColumn = 'id';
  bool sortAscending = true;

  // 🟢 NEW: Variables to hold the dynamic leaderboard results
  String _mostComplainingCitizen = 'Loading...';
  String _topWorker = 'Loading...';

  @override
  void dispose() {
    _searchController.dispose();
    _fromDateController.dispose();
    _toDateController.dispose();
    super.dispose();
  }

  Stream<int?> _getTotalComplaintsCountStream() {
    return _firestore.collection('complaints').count().get().asStream().map((
      snapshot,
    ) {
      return snapshot.count;
    });
  }

  // 🟢 NEW METHOD: Finds the citizen who sent the most complaints
  Stream<String> _getMostComplainingCitizenStream() {
    return _firestore
        .collection('citizens')
        .orderBy(
          'total',
          descending: true,
        ) // Assuming 'total' is the count of complaints
        .limit(1)
        .snapshots()
        .map((snapshot) {
          if (snapshot.docs.isNotEmpty) {
            final data = snapshot.docs.first.data();
            final name = data['fullName'] ?? 'N/A';
            final total = data['total'] ?? 0;
            return '$name ($total)';
          }
          return 'N/A (0)';
        })
        .handleError((e) {
          // Handle potential errors like permission denied or field not found
          return 'Error: $e';
        });
  }

  // 🟢 NEW METHOD: Finds the worker who resolved the most complaints
  Stream<String> _getTopWorkerStream() {
    return _firestore
        .collection('workers')
        .orderBy(
          'solve',
          descending: true,
        ) // Assuming 'resolvedCount' is the field
        .limit(1)
        .snapshots()
        .map((snapshot) {
          if (snapshot.docs.isNotEmpty) {
            final data = snapshot.docs.first.data();
            final name = data['name'] ?? 'N/A';
            final resolved = data['solve'] ?? 0;
            return '$name ($resolved)';
          }
          return 'N/A (0)';
        })
        .handleError((e) {
          // Handle potential errors like permission denied or field not found
          return 'Error: $e';
        });
  }

  Stream<List<Complaint>> _getComplaintsStream() {
    return _firestore
        .collection('complaints') // Use your actual collection name
        .snapshots()
        .map((snapshot) {
          return snapshot.docs.map((doc) {
            final data = doc.data();
            data['id'] = doc.id;
            return Complaint.fromMap(data);
          }).toList();
        });
  }

  // 🟢 NEW METHOD: Fetches the profile picture URL from the 'citizens' collection
  Future<String> _getCitizenProfilePic(String citizenId) async {
    if (citizenId.isEmpty) {
      return ''; // No ID, so no image to fetch
    }
    try {
      final doc = await _firestore.collection('citizens').doc(citizenId).get();
      if (doc.exists) {
        // Assuming 'profilePic' is the field name in the 'citizens' collection
        return doc.data()?['profilePic'] ?? '';
      }
    } catch (e) {
      // Log the error but return an empty string to avoid breaking the UI
      debugPrint('Error fetching citizen profile pic for ID $citizenId: $e');
    }
    return '';
  }

  List<Complaint> get filteredComplaints {
    var filtered = List<Complaint>.from(allComplaintsList);

    // Filter Logic (Uses Complaint properties)
    if (_searchController.text.isNotEmpty) {
      final search = _searchController.text.toLowerCase();
      filtered =
          filtered
              .where(
                (c) =>
                    c.id.toLowerCase().contains(search) ||
                    c.name.toLowerCase().contains(search) ||
                    // c.area.toLowerCase().contains(search) || // Removed area from search
                    c.category.toLowerCase().contains(search),
              )
              .toList();
    }

    if (selectedStatus != null && selectedStatus != 'All Status') {
      filtered = filtered.where((c) => c.status == selectedStatus).toList();
    }

    if (selectedCategory != null && selectedCategory != 'All Category') {
      filtered = filtered.where((c) => c.category == selectedCategory).toList();
    }

    // Removed area filtering based on user request
    // if (selectedArea != null && selectedArea != 'Select area...') {
    //    filtered = filtered.where((c) => c.area == selectedArea).toList();
    // }

    // Sort Logic (Uses Complaint properties)
    filtered.sort((a, b) {
      int compare = 0;
      switch (sortColumn) {
        case 'id':
          compare = a.id.compareTo(b.id);
          break;
        case 'name':
          compare = a.name.compareTo(b.name);
          break;
        case 'category':
          compare = a.category.compareTo(b.category);
          break;
        case 'area':
          compare = a.area.compareTo(b.area);
          break;
        case 'status':
          compare = a.status.compareTo(b.status);
          break;
        case 'date':
          compare = a.date.compareTo(b.date);
          break;
        case 'severity':
          compare = a.severity.compareTo(b.severity);
          break;
      }
      return sortAscending ? compare : -compare;
    });

    return filtered;
  }

  Future<void> _updateComplaintStatus(Complaint complaint) async {
    try {
      await _firestore.collection('complaints').doc(complaint.id).update({
        'status': complaint.status,
        'assignedWorker': complaint.assignedWorker,
      });

      setState(() {});
      widget.navigateTo('All Complaints Overview');
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error updating complaint: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  void _sortBy(String column) {
    setState(() {
      if (sortColumn == column) {
        sortAscending = !sortAscending;
      } else {
        sortColumn = column;
        sortAscending = true;
      }
    });
  }

  void _deleteComplaint(Complaint complaint) {
    showDialog(
      context: context,
      builder:
          (context) => AlertDialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            title: const Row(
              children: [
                Icon(Icons.warning_amber_rounded, color: Colors.red, size: 28),
                SizedBox(width: 12),
                Text('Delete Complaint'),
              ],
            ),
            content: Text(
              'Are you sure you want to delete complaint ${complaint.id}?\n\nThis action cannot be undone.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Cancel'),
              ),
              ElevatedButton(
                onPressed: () async {
                  try {
                    final DocumentReference docRef = _firestore
                        .collection('complaints')
                        .doc(complaint.id);

                    await docRef.delete();

                    if (mounted) {
                      Navigator.pop(context);
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            'Complaint ${complaint.id} deleted successfully',
                          ),
                          backgroundColor: Colors.green,
                          behavior: SnackBarBehavior.floating,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                      );
                    }
                  } catch (e) {
                    if (mounted) {
                      Navigator.pop(context);
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('Failed to delete complaint: $e'),
                          backgroundColor: Colors.red,
                        ),
                      );
                    }
                  }
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.red,
                  foregroundColor: Colors.white,
                ),
                child: const Text('Delete'),
              ),
            ],
          ),
    );
  }

  void _clearFilters() {
    setState(() {
      selectedStatus = 'All Status';
      selectedCategory = 'All Category';
      selectedArea = null;
      _fromDateController.clear();
      _toDateController.clear();
      _searchController.clear();
    });
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('All filters cleared'),
          backgroundColor: Colors.blue,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        ),
      );
    }
  }

  void _exportData() {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Initiating Firebase export to CSV...'),
          backgroundColor: Colors.green,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        ),
      );
    }
  }

  void _viewOnMap() {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Opening map view... (Mock action)'),
          backgroundColor: Colors.blue,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        ),
      );
    }
  }

  void _showComplaintDetails(Complaint complaint) {
    showDialog(
      context: context,
      builder:
          (context) => ComplaintDetailsDialog(
            navigateTo:
                (p, {complaint}) => widget.navigateTo(p, complaint: complaint),
            complaint: complaint,
            onUpdate: () {
              _updateComplaintStatus(complaint);
              setState(() {});
            },
          ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final isTablet = screenWidth > 768 && screenWidth <= 1200;
    final isMobile = screenWidth <= 768;

    return Scaffold(
      backgroundColor: const Color(0xFFE8F5E9),
      body: SingleChildScrollView(
        child: Column(
          children: [
            Container(
              color: Colors.white,
              padding: EdgeInsets.all(isMobile ? 12 : 16),
              child: TextField(
                controller: _searchController,
                onChanged: (value) => setState(() {}),
                decoration: InputDecoration(
                  hintText: 'Search complaint ID / citizen name / category...',
                  prefixIcon: const Icon(Icons.search, color: Colors.grey),
                  suffixIcon:
                      _searchController.text.isNotEmpty
                          ? IconButton(
                            icon: const Icon(Icons.clear, color: Colors.grey),
                            onPressed:
                                () => setState(() => _searchController.clear()),
                          )
                          : null,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                    borderSide: BorderSide(color: Colors.grey.shade300),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                    borderSide: BorderSide(color: Colors.grey.shade300),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                    borderSide: const BorderSide(color: Colors.green, width: 2),
                  ),
                  filled: true,
                  fillColor: Colors.grey.shade50,
                  contentPadding: const EdgeInsets.symmetric(vertical: 12),
                ),
              ),
            ),
            Padding(
              padding: EdgeInsets.all(isMobile ? 12 : 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildHeader(isMobile, isTablet),
                  const SizedBox(height: 24),
                  _buildFilterSection(isMobile, isTablet),
                  const SizedBox(height: 24),

                  // 🚀 StreamBuilder to fetch and display data
                  StreamBuilder<List<Complaint>>(
                    stream: _getComplaintsStream(),
                    builder: (context, snapshot) {
                      if (snapshot.connectionState == ConnectionState.waiting) {
                        return const Center(
                          child: Padding(
                            padding: EdgeInsets.all(32.0),
                            child: CircularProgressIndicator(
                              color: Colors.green,
                            ),
                          ),
                        );
                      }
                      if (snapshot.hasError) {
                        return Center(
                          child: Padding(
                            padding: const EdgeInsets.all(32.0),
                            child: Text(
                              'Error loading complaints: ${snapshot.error}',
                            ),
                          ),
                        );
                      }
                      if (!snapshot.hasData || snapshot.data!.isEmpty) {
                        return const Center(
                          child: Padding(
                            padding: EdgeInsets.all(32.0),
                            child: Text('No complaints found in the database.'),
                          ),
                        );
                      }
                      allComplaintsList = snapshot.data!;
                      return _buildComplaintsView(isMobile, isTablet);
                    },
                  ),

                  const SizedBox(height: 24),
                  _buildStatsCards(isMobile, isTablet),
                  const SizedBox(height: 24),
                  _buildActionButtons(isMobile),
                  const SizedBox(height: 24),
                  _buildFooter(),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildComplaintsView(bool isMobile, bool isTablet) {
    final complaints = filteredComplaints;

    if (isMobile) {
      return Column(
        children:
            complaints
                .map((complaint) => _buildComplaintCard(complaint))
                .toList(),
      );
    }

    return Container(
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
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.all(24),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Citizen Complaints',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                ),
                Text(
                  '${complaints.length} filtered complaints',
                  style: TextStyle(fontSize: 14, color: Colors.grey.shade600),
                ),
              ],
            ),
          ),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: DataTable(
              headingRowColor: MaterialStateProperty.all(Colors.grey.shade50),
              columns: [
                _buildDataColumn('ID', 'id'),
                _buildDataColumn('CITIZEN', 'name'),
                _buildDataColumn('CATEGORY', 'category'),
                // REMOVED: Area column
                _buildDataColumn('STATUS', 'status'),
                _buildDataColumn('WORKER', 'worker'),
                _buildDataColumn('DATE', 'date'),
                _buildDataColumn('SEVERITY', 'severity'),
                const DataColumn(
                  label: Text(
                    'ACTIONS',
                    style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600),
                  ),
                ),
              ],
              rows:
                  complaints
                      .map((complaint) => _buildDataRow(complaint))
                      .toList(),
            ),
          ),
        ],
      ),
    );
  }

  DataColumn _buildDataColumn(String label, String column) {
    return DataColumn(
      label: InkWell(
        onTap: () => _sortBy(column),
        child: Row(
          children: [
            Text(
              label,
              style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600),
            ),
            const SizedBox(width: 4),
            Icon(
              sortColumn == column
                  ? (sortAscending ? Icons.arrow_upward : Icons.arrow_downward)
                  : Icons.unfold_more,
              size: 16,
              color: sortColumn == column ? Colors.green : Colors.grey,
            ),
          ],
        ),
      ),
    );
  }

  DataRow _buildDataRow(Complaint complaint) {
    return DataRow(
      cells: [
        DataCell(
          Text(
            complaint.id,
            style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
          ),
        ),
        DataCell(
          // 🟢 MODIFIED: Use FutureBuilder to fetch profilePic based on citizenId
          FutureBuilder<String>(
            future: _getCitizenProfilePic(complaint.citizenId),
            builder: (context, snapshot) {
              final profilePicUrl =
                  snapshot.data ??
                  complaint
                      .imageUrl; // Fallback to imageUrl (if present) or empty string
              return Row(
                children: [
                  CircleAvatar(
                    radius: 16,
                    backgroundColor:
                        Colors.green.shade100, // Light background for avatar
                    backgroundImage:
                        profilePicUrl.isNotEmpty
                            ? NetworkImage(profilePicUrl)
                            : null,
                    child:
                        profilePicUrl.isEmpty
                            ? Text(
                              complaint.name.isNotEmpty
                                  ? complaint.name[0].toUpperCase()
                                  : '?',
                              style: TextStyle(
                                color: Colors.green.shade800,
                                fontSize: 14,
                                fontWeight: FontWeight.bold,
                              ),
                            )
                            : null,
                  ),
                  const SizedBox(width: 8),
                  Text(complaint.name, style: const TextStyle(fontSize: 13)),
                ],
              );
            },
          ),
        ),
        DataCell(
          Text(complaint.category, style: const TextStyle(fontSize: 13)),
        ),
        // REMOVED: Area DataCell
        DataCell(
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: complaint.statusColor.withOpacity(0.1),
              borderRadius: BorderRadius.circular(6),
            ),
            child: Text(
              complaint.status,
              style: TextStyle(
                color: complaint.statusColor,
                fontSize: 11,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ),
        DataCell(
          Text(complaint.assignedWorker, style: const TextStyle(fontSize: 12)),
        ),
        DataCell(
          Text(complaint.dateText, style: const TextStyle(fontSize: 12)),
        ),
        DataCell(
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: complaint.severityColor,
              borderRadius: BorderRadius.circular(6),
            ),
            child: Text(
              complaint.severity,
              style: TextStyle(
                color: complaint.severityTextColor,
                fontSize: 11,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ),
        DataCell(
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconButton(
                icon: const Icon(
                  Icons.visibility_outlined,
                  size: 18,
                  color: Colors.blue,
                ),
                onPressed: () => _showComplaintDetails(complaint),
                tooltip: 'View Details',
              ),
              IconButton(
                icon: const Icon(
                  Icons.person_add_outlined,
                  size: 18,
                  color: Colors.green,
                ),
                onPressed: () => _showComplaintDetails(complaint),
                tooltip: 'Assign Worker',
              ),
              IconButton(
                icon: const Icon(
                  Icons.delete_outline,
                  size: 18,
                  color: Colors.red,
                ),
                onPressed: () => _deleteComplaint(complaint),
                tooltip: 'Delete',
              ),
            ],
          ),
        ),
      ],
    );
  }

  // --- UI Builder Methods ---

  Widget _buildHeader(bool isMobile, bool isTablet) {
    return Container(
      padding: EdgeInsets.all(isMobile ? 16 : 24),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [Colors.green.shade700, Colors.green.shade500],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.green.withOpacity(0.3),
            blurRadius: 15,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child:
          isMobile
              ? Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'All Complaints Overview',
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Review, filter, and manage every environmental complaint from citizens.',
                    style: TextStyle(fontSize: 13, color: Colors.white70),
                  ),
                  const SizedBox(height: 16),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      _buildHeaderButton(
                        'Map',
                        Icons.map_outlined,
                        Colors.white.withOpacity(0.2),
                        Colors.white,
                        _viewOnMap,
                        compact: true,
                      ),
                      _buildHeaderButton(
                        'Export',
                        Icons.download_outlined,
                        Colors.white.withOpacity(0.2),
                        Colors.white,
                        _exportData,
                        compact: true,
                      ),
                      _buildHeaderButton(
                        'Clear',
                        Icons.clear_all,
                        Colors.amber.shade400,
                        Colors.white,
                        _clearFilters,
                        compact: true,
                      ),
                    ],
                  ),
                ],
              )
              : Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'All Complaints Overview',
                          style: TextStyle(
                            fontSize: 28,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Review, filter, and manage every environmental complaint from citizens.',
                          style: TextStyle(
                            fontSize: 14,
                            color: Colors.white.withOpacity(0.9),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 16),
                  Wrap(
                    spacing: 12,
                    children: [
                      _buildHeaderButton(
                        'Clear Filters',
                        Icons.clear_all,
                        Colors.amber.shade400,
                        Colors.white,
                        _clearFilters,
                      ),
                    ],
                  ),
                ],
              ),
    );
  }

  Widget _buildHeaderButton(
    String text,
    IconData icon,
    Color bgColor,
    Color textColor,
    VoidCallback onPressed, {
    bool compact = false,
  }) {
    return ElevatedButton.icon(
      onPressed: onPressed,
      icon: Icon(icon, size: compact ? 16 : 18, color: textColor),
      label: Text(text, style: TextStyle(fontSize: compact ? 12 : 14)),
      style: ElevatedButton.styleFrom(
        backgroundColor: bgColor,
        foregroundColor: textColor,
        padding: EdgeInsets.symmetric(
          horizontal: compact ? 12 : 20,
          vertical: compact ? 10 : 12,
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        elevation: 0,
      ),
    );
  }

  Widget _buildFilterSection(bool isMobile, bool isTablet) {
    return Container(
      padding: EdgeInsets.all(isMobile ? 16 : 24),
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
      child:
          isMobile
              ? Column(
                children: [
                  _buildFilterField(
                    'Status',
                    selectedStatus,
                    ['All Status', 'Pending', 'In Progress', 'Resolved'],
                    (val) => setState(() => selectedStatus = val),
                  ),
                  const SizedBox(height: 12),
                  _buildFilterField(
                    'Category',
                    selectedCategory,
                    [
                      'All Category',
                      'Air Quality',
                      'Waste Management',
                      'Water Pollution',
                      'Noise Pollution',
                    ],
                    (val) => setState(() => selectedCategory = val),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: () => setState(() {}),
                      icon: const Icon(Icons.filter_alt, size: 18),
                      label: const Text('Apply Filters'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.green,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                    ),
                  ),
                ],
              )
              : Wrap(
                spacing: 16,
                runSpacing: 16,
                children: [
                  SizedBox(
                    width: isTablet ? 200 : 180,
                    child: _buildFilterField(
                      'Status',
                      selectedStatus,
                      ['All Status', 'Pending', 'In Progress', 'Resolved'],
                      (val) => setState(() => selectedStatus = val),
                    ),
                  ),
                  SizedBox(
                    width: isTablet ? 200 : 180,
                    child: _buildFilterField(
                      'Category',
                      selectedCategory,
                      [
                        'All Category',
                        'Air Quality',
                        'Waste Management',
                        'Water Pollution',
                        'Noise Pollution',
                      ],
                      (val) => setState(() => selectedCategory = val),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.only(top: 24),
                    child: ElevatedButton.icon(
                      onPressed: () => setState(() {}),
                      icon: const Icon(Icons.filter_alt, size: 18),
                      label: const Text('Apply'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.green,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 24,
                          vertical: 16,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
    );
  }

  Widget _buildFilterField(
    String label,
    String? value,
    List<String> items,
    ValueChanged<String?> onChanged,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
            border: Border.all(color: Colors.grey.shade300),
            borderRadius: BorderRadius.circular(8),
            color: Colors.grey.shade50,
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              value: value,
              isExpanded: true,
              items:
                  items
                      .map(
                        (item) => DropdownMenuItem(
                          value: item,
                          child: Text(
                            item,
                            style: const TextStyle(fontSize: 14),
                          ),
                        ),
                      )
                      .toList(),
              onChanged: onChanged,
              icon: const Icon(Icons.keyboard_arrow_down, color: Colors.black),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildDateField(TextEditingController controller, String label) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: controller,
          readOnly: true,
          decoration: InputDecoration(
            hintText: 'dd-mm-yyyy',
            suffixIcon: const Icon(Icons.calendar_today, size: 18),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: BorderSide(color: Colors.grey.shade300),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: BorderSide(color: Colors.grey.shade300),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: const BorderSide(color: Colors.green, width: 2),
            ),
            filled: true,
            fillColor: Colors.grey.shade50,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 12,
              vertical: 14,
            ),
          ),
          onTap: () async {
            final date = await showDatePicker(
              context: context,
              initialDate: DateTime.now(),
              firstDate: DateTime(2020),
              lastDate: DateTime(2030),
            );
            if (date != null) {
              controller.text =
                  '${date.day.toString().padLeft(2, '0')}-${date.month.toString().padLeft(2, '0')}-${date.year}';
              setState(() {});
            }
          },
        ),
      ],
    );
  }

  Widget _buildComplaintCard(Complaint complaint) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              // 🟢 MODIFIED: Use FutureBuilder to fetch profilePic based on citizenId
              FutureBuilder<String>(
                future: _getCitizenProfilePic(complaint.citizenId),
                builder: (context, snapshot) {
                  final profilePicUrl =
                      snapshot.data ??
                      complaint
                          .imageUrl; // Fallback to imageUrl (if present) or empty string
                  return CircleAvatar(
                    radius: 20,
                    backgroundColor: Colors.green.shade100,
                    backgroundImage:
                        profilePicUrl.isNotEmpty
                            ? NetworkImage(profilePicUrl)
                            : null,
                    child:
                        profilePicUrl.isEmpty
                            ? Text(
                              complaint.name.isNotEmpty
                                  ? complaint.name[0].toUpperCase()
                                  : '?',
                              style: TextStyle(
                                color: Colors.green.shade800,
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                              ),
                            )
                            : null,
                  );
                },
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      complaint.name,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                      ),
                    ),
                    Text(
                      complaint.id,
                      style: TextStyle(
                        color: Colors.grey.shade600,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: complaint.statusColor.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  complaint.status,
                  style: TextStyle(
                    color: complaint.statusColor,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _buildInfoChip(Icons.category, complaint.category),
              ),
              const SizedBox(width: 8),
              // Removed Area chip, but kept the spacing placeholder logic
              Expanded(
                child: _buildInfoChip(Icons.location_on, complaint.address),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: _buildInfoChip(Icons.person, complaint.assignedWorker),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _buildInfoChip(
                  Icons.calendar_today,
                  complaint
                      .dateText, // Uses the correctly calculated dateText field
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: complaint.severityColor,
              borderRadius: BorderRadius.circular(6),
            ),
            child: Text(
              'Severity: ${complaint.severity}',
              style: TextStyle(
                color: complaint.severityTextColor,
                fontSize: 11,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              IconButton(
                icon: const Icon(
                  Icons.person_add_outlined,
                  size: 20,
                  color: Colors.green,
                ),
                onPressed: () => _showComplaintDetails(complaint),
              ),
              IconButton(
                icon: const Icon(
                  Icons.delete_outline,
                  size: 20,
                  color: Colors.red,
                ),
                onPressed: () => _deleteComplaint(complaint),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildInfoChip(IconData icon, String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.grey.shade100,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: Colors.grey.shade600),
          const SizedBox(width: 4),
          Expanded(
            child: Text(
              text,
              style: TextStyle(fontSize: 11, color: Colors.grey.shade700),
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }

  // 🟢 NEW WIDGET: Isolated StreamBuilder for Total Count
  Widget _buildTotalCountCard() {
    return StreamBuilder<int?>(
      stream: _getTotalComplaintsCountStream(),
      builder: (context, snapshot) {
        final totalCount = snapshot.data?.toString() ?? '...';
        return _buildStatCard(
          totalCount,
          'Total Complaints',
          Colors.green.shade50,
          Colors.green,
        );
      },
    );
  }

  // 🟢 NEW WIDGET: Isolated StreamBuilder for Most Complaining Citizen
  Widget _buildMostComplainingCitizenCard() {
    return StreamBuilder<String>(
      stream: _getMostComplainingCitizenStream(),
      builder: (context, snapshot) {
        final citizen = snapshot.data ?? '...';
        return _buildStatCard(
          citizen,
          'Citizen with Most Complaints',
          Colors.blue.shade50,
          Colors.blue,
          valueFontSize: 20, // Adjusted font size for name/count
        );
      },
    );
  }

  // 🟢 NEW WIDGET: Isolated StreamBuilder for Top Worker
  Widget _buildTopWorkerCard() {
    return StreamBuilder<String>(
      stream: _getTopWorkerStream(),
      builder: (context, snapshot) {
        final worker = snapshot.data ?? '...';
        return _buildStatCard(
          worker,
          'Worker with Most Resolved',
          Colors.amber.shade50,
          Colors.amber.shade700,
          valueFontSize: 20, // Adjusted font size for name/count
        );
      },
    );
  }

  Widget _buildStatsCards(bool isMobile, bool isTablet) {
    final complaints = allComplaintsList;
    final resolvedCount =
        complaints.where((c) => c.status == 'Resolved').length;
    final resolvedPercent =
        complaints.isEmpty
            ? 0
            : ((resolvedCount / complaints.length) * 100).round();

    if (isMobile) {
      return Column(
        children: [
          _buildTotalCountCard(), // Total Complaints
          const SizedBox(height: 12),
          _buildResolvedCard(resolvedPercent), // Resolved Percentage
          const SizedBox(height: 12),
          _buildMostComplainingCitizenCard(), // 🟢 MODIFIED
          const SizedBox(height: 12),
          _buildTopWorkerCard(), // 🟢 MODIFIED
        ],
      );
    }

    return Row(
      children: [
        Expanded(
          child: _buildTotalCountCard(), // Total Complaints
        ),
        const SizedBox(width: 16),
        Expanded(
          child: _buildResolvedCard(resolvedPercent),
        ), // Resolved Percentage
        const SizedBox(width: 16),
        Expanded(
          child: _buildMostComplainingCitizenCard(), // 🟢 MODIFIED
        ),
        const SizedBox(width: 16),
        Expanded(
          child: _buildTopWorkerCard(), // 🟢 MODIFIED
        ),
      ],
    );
  }

  Widget _buildStatCard(
    String value,
    String label,
    Color bgColor,
    Color valueColor, {
    double height = 150,
    double valueFontSize = 32, // Allow font size to be modified
  }) {
    return Container(
      padding: const EdgeInsets.all(24),
      height: height,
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
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            value,
            style: TextStyle(
              fontSize: valueFontSize,
              fontWeight: FontWeight.bold,
              color: valueColor,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            label,
            style: const TextStyle(fontSize: 14, color: Colors.black54),
          ),
        ],
      ),
    );
  }

  Widget _buildResolvedCard(int percent) {
    return Container(
      padding: const EdgeInsets.all(24),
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
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Resolved %',
            style: TextStyle(fontSize: 14, color: Colors.black54),
          ),
          const SizedBox(height: 12),
          Text(
            '$percent%',
            style: const TextStyle(
              fontSize: 32,
              fontWeight: FontWeight.bold,
              color: Colors.green,
            ),
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: percent / 100,
              backgroundColor: Colors.grey.shade200,
              valueColor: const AlwaysStoppedAnimation<Color>(Colors.green),
              minHeight: 8,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActionButtons(bool isMobile) {
    if (isMobile) {
      return Column(
        children: [
          SizedBox(
            width: double.infinity,
            child: _buildActionButton(
              'Back to Dashboard',
              Icons.arrow_back,
              Colors.blue,
              () => widget.navigateTo('Dashboard'),
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: _buildActionButton(
              'Go to Analytics',
              Icons.analytics_outlined,
              Colors.purple,
              () => widget.navigateTo('Analytics & Reports'),
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: _buildActionButton(
              'Worker Assignment',
              Icons.person_add_outlined,
              Colors.green,
              () => widget.navigateTo('Add Worker'),
            ),
          ),
        ],
      );
    }

    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        _buildActionButton(
          'Back to Dashboard',
          Icons.arrow_back,
          Colors.blue,
          () => widget.navigateTo('Dashboard'),
        ),
        const SizedBox(width: 16),
        _buildActionButton(
          'Go to Analytics',
          Icons.analytics_outlined,
          Colors.purple,
          () => widget.navigateTo('Analytics & Reports'),
        ),
        const SizedBox(width: 16),
        _buildActionButton(
          'Worker Assignment',
          Icons.person_add_outlined,
          Colors.green,
          () => widget.navigateTo('Add Worker'),
        ),
      ],
    );
  }

  Widget _buildActionButton(
    String text,
    IconData icon,
    Color color,
    VoidCallback onPressed,
  ) {
    return ElevatedButton.icon(
      onPressed: onPressed,
      icon: Icon(icon, size: 18),
      label: Text(text),
      style: ElevatedButton.styleFrom(
        backgroundColor: color,
        foregroundColor: Colors.white,
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        elevation: 2,
      ),
    );
  }

  Widget _buildFooter() {
    return const Center(
      child: Text(
        '© 2025 EcoTrack AI Admin Panel | Empowering Greener Cities',
        style: TextStyle(fontSize: 12, color: Colors.black54),
      ),
    );
  }
}

// =========================================================================
// COMPLAINT DETAILS DIALOG
// =========================================================================

class ComplaintDetailsDialog extends StatefulWidget {
  final Complaint complaint;
  final VoidCallback onUpdate;
  final Function(String, {Complaint? complaint}) navigateTo;

  const ComplaintDetailsDialog({
    super.key,
    required this.complaint,
    required this.onUpdate,
    required this.navigateTo,
  });

  @override
  State<ComplaintDetailsDialog> createState() => _ComplaintDetailsDialogState();
}

class _ComplaintDetailsDialogState extends State<ComplaintDetailsDialog> {
  String? selectedStatus;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // 🟢 FIX: Define the list of valid statuses to use for validation
  static const List<String> _validStatuses = [
    'Pending',
    'In Progress',
    'Resolved',
  ];

  @override
  void initState() {
    super.initState();
    final initialStatus = widget.complaint.status;

    // 🟢 FIX: Check if the current status from the Complaint object is valid.
    // If it is NOT one of the options (e.g., if it's "Fake"), default to "Pending".
    selectedStatus =
        _validStatuses.contains(initialStatus) ? initialStatus : 'Pending';

    // Update the complaint object with the guaranteed valid status,
    // so the DropdownButton starts with a matching value and saves the correct status later.
    if (selectedStatus != initialStatus) {
      widget.complaint.status = selectedStatus!;
      widget.complaint.statusColor = _getStatusColor(selectedStatus!);
    }
  }

  // Helper for dialog to look up colors
  Color _getStatusColor(String status) {
    switch (status) {
      case 'Pending':
        return Colors.orange;
      case 'In Progress':
        return Colors.blue;
      case 'Resolved':
        return Colors.green;
      default:
        return Colors.grey;
    }
  }

  // 🟢 NEW METHOD: Fetches the profile picture URL from the 'citizens' collection
  Future<String> _getCitizenProfilePic(String citizenId) async {
    if (citizenId.isEmpty) {
      return ''; // No ID, so no image to fetch
    }
    try {
      final doc = await _firestore.collection('citizens').doc(citizenId).get();
      if (doc.exists) {
        // Assuming 'profilePic' is the field name in the 'citizens' collection
        return doc.data()?['profilePic'] ?? '';
      }
    } catch (e) {
      // Log the error but return an empty string to avoid breaking the UI
      debugPrint('Error fetching citizen profile pic for ID $citizenId: $e');
    }
    return '';
  }

  @override
  Widget build(BuildContext context) {
    final isMobile = MediaQuery.of(context).size.width <= 600;

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: Container(
        width: isMobile ? double.infinity : 520,
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.9,
        ),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [Colors.white, Colors.green.shade50],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
          borderRadius: BorderRadius.circular(20),
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header with gradient
              Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [Colors.green.shade600, Colors.green.shade400],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: const BorderRadius.only(
                    topLeft: Radius.circular(20),
                    topRight: Radius.circular(20),
                  ),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Complaint Details',
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close, color: Colors.white),
                      onPressed: () => Navigator.pop(context),
                    ),
                  ],
                ),
              ),

              Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Image with gradient overlay
                    Stack(
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(16),
                          child: Image.network(
                            widget.complaint.imageUrl.isNotEmpty
                                ? widget.complaint.imageUrl
                                // Fallback if the URL field is empty in Firestore
                                : 'https://via.placeholder.com/400x180?text=No+Image+Available',
                            height: 180,
                            width: double.infinity,
                            fit: BoxFit.cover,
                            errorBuilder:
                                (context, error, stackTrace) => Container(
                                  height: 180,
                                  decoration: BoxDecoration(
                                    gradient: LinearGradient(
                                      colors: [
                                        Colors.green.shade200,
                                        Colors.green.shade400,
                                      ],
                                    ),
                                    borderRadius: BorderRadius.circular(16),
                                  ),
                                  child: const Center(
                                    child: Icon(
                                      Icons.factory,
                                      size: 60,
                                      color: Colors.white,
                                    ),
                                  ),
                                ),
                          ),
                        ),
                        Positioned(
                          top: 12,
                          right: 12,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                colors: [
                                  widget.complaint.statusColor.withOpacity(0.9),
                                  widget.complaint.statusColor,
                                ],
                              ),
                              borderRadius: BorderRadius.circular(20),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withOpacity(0.2),
                                  blurRadius: 8,
                                  offset: const Offset(0, 2),
                                ),
                              ],
                            ),
                            child: Text(
                              widget.complaint.status,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),

                    // ID Badge
                    Center(
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [Colors.blue.shade50, Colors.blue.shade100],
                          ),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: Colors.blue.shade200),
                        ),
                        child: Text(
                          widget.complaint.id,
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: Colors.blue.shade700,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),

                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [Colors.white, Colors.grey.shade50],
                        ),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: Colors.grey.shade200),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.05),
                            blurRadius: 10,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const SizedBox(height: 12),
                          Text(
                            widget.complaint.title,
                            style: const TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.bold,
                              color: Colors.black87,
                              height: 1.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),
                    // Description Card
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [Colors.white, Colors.grey.shade50],
                        ),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: Colors.grey.shade200),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.05),
                            blurRadius: 10,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(
                                Icons.description,
                                size: 18,
                                color: Colors.green.shade600,
                              ),
                              const SizedBox(width: 8),
                              const Text(
                                'Description',
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Text(
                            widget.complaint.description,
                            style: const TextStyle(
                              fontSize: 14,
                              color: Colors.black87,
                              height: 1.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Location Card
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [Colors.red.shade50, Colors.orange.shade50],
                        ),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: Colors.orange.shade200),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.location_on,
                            size: 22,
                            color: Colors.red.shade600,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Location',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: Colors.black54,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  widget.complaint.address,
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w600,
                                    color: Colors.red.shade700,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),

                    // Info Grid
                    Row(
                      children: [
                        Expanded(
                          child: Container(
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                colors: [
                                  Colors.purple.shade50,
                                  Colors.purple.shade100,
                                ],
                              ),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Icon(
                                  Icons.category,
                                  size: 20,
                                  color: Colors.purple.shade600,
                                ),
                                const SizedBox(height: 8),
                                const Text(
                                  'Category',
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: Colors.black54,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  widget.complaint.category,
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 13,
                                    color: Colors.purple.shade700,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Container(
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                colors: [
                                  widget.complaint.severityColor,
                                  widget.complaint.severityColor.withOpacity(
                                    0.7,
                                  ),
                                ],
                              ),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Icon(
                                  Icons.warning,
                                  size: 20,
                                  color: widget.complaint.severityTextColor,
                                ),
                                const SizedBox(height: 8),
                                const Text(
                                  'Severity',
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: Colors.black54,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  widget.complaint.severity,
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 13,
                                    color: widget.complaint.severityTextColor,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),

                    // Assigned Worker Section
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [Colors.white, Colors.blue.shade50],
                        ),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: Colors.blue.shade200),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Row(
                                children: [
                                  Icon(
                                    Icons.person,
                                    size: 20,
                                    color: Colors.blue.shade600,
                                  ),
                                  const SizedBox(width: 8),
                                  const Text(
                                    'Assigned Worker',
                                    style: TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ],
                              ),
                              InkWell(
                                onTap: () {
                                  Navigator.pop(context);
                                  widget.navigateTo(
                                    "Assign Worker (Complaint)",
                                    complaint: widget.complaint,
                                  );
                                },
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 6,
                                  ),
                                  decoration: BoxDecoration(
                                    gradient: LinearGradient(
                                      colors: [
                                        Colors.green.shade400,
                                        Colors.green.shade600,
                                      ],
                                    ),
                                    borderRadius: BorderRadius.circular(20),
                                    boxShadow: [
                                      BoxShadow(
                                        color: Colors.green.withOpacity(0.3),
                                        blurRadius: 8,
                                        offset: const Offset(0, 2),
                                      ),
                                    ],
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: const [
                                      Icon(
                                        Icons.person_add,
                                        size: 16,
                                        color: Colors.white,
                                      ),
                                      SizedBox(width: 6),
                                      Text(
                                        'Assign',
                                        style: TextStyle(
                                          color: Colors.white,
                                          fontSize: 12,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Text(
                            widget.complaint.assignedWorker,
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                              color:
                                  widget.complaint.assignedWorker ==
                                          'Not Assigned'
                                      ? Colors.orange.shade700
                                      : Colors.blue.shade700,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Status Dropdown
                    const Text(
                      'Update Status',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [Colors.white, Colors.grey.shade50],
                        ),
                        border: Border.all(color: Colors.grey.shade300),
                        borderRadius: BorderRadius.circular(12),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.05),
                            blurRadius: 8,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: DropdownButtonHideUnderline(
                        child: DropdownButton<String>(
                          value: selectedStatus,
                          isExpanded: true,
                          items:
                              _validStatuses
                                  .map(
                                    (status) => DropdownMenuItem(
                                      value: status,
                                      child: Row(
                                        children: [
                                          Container(
                                            width: 12,
                                            height: 12,
                                            decoration: BoxDecoration(
                                              shape: BoxShape.circle,
                                              color: _getStatusColor(status),
                                            ),
                                          ),
                                          const SizedBox(width: 12),
                                          Text(status),
                                        ],
                                      ),
                                    ),
                                  )
                                  .toList(),
                          onChanged: (val) {
                            setState(() {
                              selectedStatus = val;
                              widget.complaint.status = val!;
                              widget.complaint.statusColor = _getStatusColor(
                                val,
                              );
                            });
                          },
                          icon: const Icon(Icons.keyboard_arrow_down),
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),

                    // Save Button with gradient
                    SizedBox(
                      width: double.infinity,
                      child: Container(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [
                              Colors.green.shade600,
                              Colors.green.shade400,
                            ],
                          ),
                          borderRadius: BorderRadius.circular(12),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.green.withOpacity(0.4),
                              blurRadius: 12,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: ElevatedButton(
                          onPressed: () {
                            widget.onUpdate();
                            Navigator.pop(context);
                            if (mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: const Text(
                                    'Changes saved successfully!',
                                  ),
                                  backgroundColor: Colors.green,
                                  behavior: SnackBarBehavior.floating,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                ),
                              );
                            }
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.transparent,
                            shadowColor: Colors.transparent,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 16),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          child: const Text(
                            'Save Changes',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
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
  }
}
