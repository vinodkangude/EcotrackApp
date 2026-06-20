// manage_users_page.dart
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../controller/notification_controller.dart';

// Extension to get status colors easily
extension StatusColors on String {
  Color get dotColor {
    switch (this) {
      case 'Active':
        return Colors.green;
      case 'Warning':
      case 'WorkerWarning':
        return Colors.orange;
      case 'Suspended':
        return Colors.red;
      default:
        return Colors.grey;
    }
  }

  Color get bgColor {
    switch (this) {
      case 'Active':
        return Colors.green.shade50;
      case 'Warning':
      case 'WorkerWarning':
        return Colors.orange.shade50;
      case 'Suspended':
        return Colors.red.shade50;
      default:
        return Colors.grey.shade100;
    }
  }

  Color get textColor {
    switch (this) {
      case 'Active':
        return Colors.green.shade700;
      case 'Warning':
      case 'WorkerWarning':
        return Colors.orange.shade700;
      case 'Suspended':
        return Colors.red.shade700;
      default:
        return Colors.grey.shade700;
    }
  }
}

class ManageUsersPage extends StatefulWidget {
  final Function(String) navigateTo;
  const ManageUsersPage({super.key, required this.navigateTo});

  @override
  State<ManageUsersPage> createState() => _ManageUsersPageState();
}

class _ManageUsersPageState extends State<ManageUsersPage> {
  // --- STATE AND DATA ---
  bool showCitizens = true;
  String selectedStatus = 'All';
  String selectedSort = 'A-Z (Name)';
  Set<String> selectedUsers = {};
  String searchTerm = '';
  final TextEditingController _searchController = TextEditingController();

  // State for counts
  int _citizenCount = 0;
  int _workerCount = 0;
  bool _isLoadingCounts = true;

  final List<String> sortOptions = [
    'A-Z (Name)',
    'Z-A (Name)',
    'Complaints (High)',
    'Complaints (Low)',
  ];
  final List<String> statusOptions = ['All', 'Active', 'Warning', 'Inactive'];

  // Firebase Collection References
  final CollectionReference<Map<String, dynamic>> _citizensCollection =
      FirebaseFirestore.instance.collection('citizens');
  final CollectionReference<Map<String, dynamic>> _workersCollection =
      FirebaseFirestore.instance.collection('workers');

  // Firebase Auth Instance
  final FirebaseAuth _auth = FirebaseAuth.instance;

  @override
  void initState() {
    super.initState();
    _fetchCounts();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  // Method to fetch counts and check for expired suspensions
  Future<void> _fetchCounts() async {
    try {
      // 1. Check for expired worker suspensions and re-enable them
      await _checkAndReEnableWorkers();

      // 2. Fetch counts using Firestore's aggregate query
      final citizenQuery = _citizensCollection.count();
      final workerQuery = _workersCollection.count();

      final results = await Future.wait([
        citizenQuery.get(),
        workerQuery.get(),
      ]);

      if (mounted) {
        setState(() {
          _citizenCount = results[0].count ?? 0;
          _workerCount = results[1].count ?? 0;
          _isLoadingCounts = false;
        });
      }
    } catch (e) {
      if (mounted) {
        _showStyledSnackBar('Failed to fetch user counts: $e', Colors.red);
        setState(() {
          _isLoadingCounts = false;
        });
      }
    }
  }

  // NEW: Function to re-enable a worker
  Future<void> _reEnableWorker(String workerId) async {
    try {
      await _workersCollection.doc(workerId).update({
        'accountActive': true,
        'reEnableTime': FieldValue.delete(),
      });
      _showStyledSnackBar(
        'Worker $workerId has been automatically re-enabled.',
        Colors.blue,
      );
      _fetchCounts(); // Refresh the list
    } catch (e) {
      _showStyledSnackBar(
        'Failed to re-enable worker $workerId: $e',
        Colors.red,
      );
    }
  }

  // NEW: Function to check for and execute re-enabling of expired suspensions
  Future<void> _checkAndReEnableWorkers() async {
    try {
      final now = Timestamp.now();
      final suspendedQuery =
          await _workersCollection
              .where('accountActive', isEqualTo: 'Suspended')
              .get();

      final List<Future> reEnableFutures = [];

      for (var doc in suspendedQuery.docs) {
        final data = doc.data();
        final reEnableTime = data['reEnableTime'] as Timestamp?;

        if (reEnableTime != null && now.compareTo(reEnableTime) >= 0) {
          // Suspension period has expired
          reEnableFutures.add(_reEnableWorker(doc.id));

          // NOTE: A Cloud Function would be necessary here to also re-enable
          // the Firebase Auth user: admin.auth().updateUser(doc.id, { disabled: false });
        }
      }

      await Future.wait(reEnableFutures);
    } catch (e) {
      // Handle check error silently or log it
      print('Error checking/re-enabling workers: $e');
    }
  }

  // Method to extract and clean data from the Firestore snapshot
  List<Map<String, dynamic>> _extractDataFromSnapshot(
    AsyncSnapshot<QuerySnapshot<Map<String, dynamic>>> snapshot,
  ) {
    if (snapshot.hasData) {
      return snapshot.data!.docs.map((doc) {
        final data = doc.data();
        const Color defaultColor = Colors.grey;
        // Use 'fullName' from Firestore
        final String name = (data['fullName'] as String?) ?? 'Unknown User';

        // Extract profile image URL (changed from 'imageUrl' to 'profilePic')
        final String? profilePic = (data['profilePic'] as String?);

        // Safely handle boolean or string for 'accountActive'
        final dynamic rawStatus = data['accountActive'];
        String status;

        if (rawStatus is String) {
          status = rawStatus;
        } else if (rawStatus is bool) {
          // Map boolean to string status
          status = rawStatus ? 'Active' : 'Inactive';
        } else {
          status = 'Inactive'; // Fallback if data is neither String nor bool
        }

        // Base fields for both users/workers
        Map<String, dynamic> cleanData = {
          'id': doc.id,
          'fullName': name, // Store as 'fullName'
          'email': (data['email'] as String?) ?? 'N/A',

          // Use 'mobile' from Firestore for phone
          'phone': (data['mobile'] as String?) ?? 'N/A',

          'status': status, // Use the safely determined string status
          'avatar': name.isNotEmpty ? name[0].toUpperCase() : '?',
          'profilePic': profilePic, // Store the profilePic
          'avatarColor':
              data['avatarColor'] is int
                  ? Color(data['avatarColor'])
                  : data['avatarColor'] is Color
                  ? data['avatarColor']
                  : defaultColor,
        };

        if (showCitizens) {
          // Citizen-specific fields
          final totalComplaints = _safeInt(data['total']);

          // ✅ FIX 1: Use 'fakeRate' field (from DB) as the 'fakeComplaintsCount'
          // Safely read it as a number (int or double)
          final dynamic rawFakeRate = data['fakeRate'];
          final int fakeComplaintsCount =
              rawFakeRate is int
                  ? rawFakeRate
                  : (rawFakeRate is double ? rawFakeRate.round() : 0);

          final dynamic rawVerified = data['verifiedComplaints'];
          final int verifiedComplaints =
              rawVerified is int
                  ? rawVerified
                  : int.tryParse(rawVerified?.toString() ?? '0') ?? 0;

          final fakeRateValue =
              totalComplaints > 0
                  // ✅ FIX 2: Use the newly read 'fakeComplaintsCount' for rate calculation
                  ? (fakeComplaintsCount / totalComplaints * 100)
                  : 0.0;
          final String fakeRateString = '${fakeRateValue.toStringAsFixed(0)}%';

          cleanData.addAll({
            'complaints': totalComplaints,
            'verified': verifiedComplaints,
            'fakeRate': fakeRateString,
            // ✅ FIX 3: Store the count under 'fakeCount' key for use in the details dialog
            'fakeCount': fakeComplaintsCount,
          });
        } else {
          // Worker-specific fields
          // FIX: Added missing worker detail fields from the database to the cleanData map
          cleanData.addAll({
            'role': (data['role'] as String?) ?? 'Unassigned',
            'zone': (data['zone'] as String?) ?? 'N/A',
            // Handle int being stored as double or vice versa safely
            'rating':
                (data['rating'] is int)
                    ? (data['rating'] as int).toDouble()
                    : (data['rating'] as double?) ?? 0.0,
            'totalComplaints': (data['total'] as int?) ?? 0,
            'solved': (data['solve'] as int?) ?? 0,
            // Calculate pending
            'pending':
                ((data['total'] as int? ?? 0) - (data['solve'] as int? ?? 0)),
            'lastActive': (data['lastActive'] as String?) ?? 'Offline',
            'thisWeek': (data['thisWeek'] as String?) ?? '0 hours',
            'avgResponse': (data['avgResponse'] as String?) ?? 'N/A',
            'successRate': (data['successRate'] as String?) ?? '0%',
            // ADDED MISSING FIELDS
            'join': (data['join'] as String?) ?? 'N/A',
            'shiftTiming': (data['shiftTiming'] as String?) ?? 'N/A',
            'gender': (data['gender'] as String?) ?? 'N/A',
            'jobRole': (data['jobRole'] as String?) ?? 'N/A',
            // Include reEnableTime if it exists
            'reEnableTime': data['reEnableTime'] as Timestamp?,
          });
        }

        return cleanData;
      }).toList();
    }
    return [];
  }

  // --- FILTERING AND SORTING LOGIC (omitted for brevity) ---
  List<Map<String, dynamic>> _applyFiltersAndSort(
    List<Map<String, dynamic>> data,
  ) {
    List<Map<String, dynamic>> filteredData = List.from(data);

    // Apply status filter. For Workers, map 'Active' to 'WorkerActive' for local comparison
    if (selectedStatus != 'All') {
      final targetStatus =
          showCitizens
              ? selectedStatus
              : (selectedStatus == 'Active' ? 'Active' : selectedStatus);
      filteredData =
          filteredData.where((item) => item['status'] == targetStatus).toList();
    }

    if (searchTerm.isNotEmpty) {
      final query = searchTerm.toLowerCase();
      filteredData =
          filteredData.where((item) {
            // Use 'fullName' for search
            final name = item['fullName'].toLowerCase();
            final id = item['id'].toLowerCase();

            final contactOrRole =
                showCitizens
                    ? item['email'].toLowerCase()
                    : item['role'].toLowerCase();

            return name.contains(query) ||
                contactOrRole.contains(query) ||
                id.contains(query);
          }).toList();
    }

    filteredData.sort((a, b) {
      if (selectedSort == 'A-Z (Name)') {
        // Use 'fullName' for sorting
        final aName = (a['fullName'] as String);
        final bName = (b['fullName'] as String);
        return aName.compareTo(bName);
      } else if (selectedSort == 'Z-A (Name)') {
        // Use 'fullName' for sorting
        final aName = (a['fullName'] as String);
        final bName = (b['fullName'] as String);
        return bName.compareTo(aName);
      } else if (selectedSort == 'Complaints (High)') {
        final key = showCitizens ? 'complaints' : 'total';
        final aValue = (a[key] as int);
        final bValue = (b[key] as int);
        return bValue.compareTo(aValue);
      } else if (selectedSort == 'Complaints (Low)') {
        final key = showCitizens ? 'complaints' : 'totalComplaints';
        final aValue = (a[key] as int);
        final bValue = (b[key] as int);
        return aValue.compareTo(bValue);
      }
      return 0;
    });

    return filteredData;
  }
  // --- END FILTERING AND SORTING LOGIC ---

  // --- BULK ACTIONS LOGIC (omitted for brevity) ---
  void toggleBulkSelection(List<Map<String, dynamic>> currentData) {
    setState(() {
      final data = currentData;
      final allSelected =
          selectedUsers.length == data.length && data.isNotEmpty;
      if (allSelected) {
        selectedUsers.clear();
      } else {
        selectedUsers = data.map((item) => item['id'] as String).toSet();
      }
    });
  }

  Future<void> executeBulkDelete() async {
    if (selectedUsers.isEmpty) return;

    final String type = showCitizens ? 'Citizen' : 'Worker';
    final int count = selectedUsers.length;

    showDialog(
      context: context,
      builder:
          (context) => _buildStyledDialog(
            title: 'Confirm Bulk Delete',
            icon: Icons.delete_forever,
            iconColor: Colors.red,
            content: Text(
              'Are you sure you want to delete $count selected ${type}s? This cannot be undone. An attempt will be made to delete the associated Firebase Auth users (client-side limitation).',
              style: const TextStyle(fontSize: 15),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Cancel'),
              ),
              ElevatedButton(
                onPressed: () async {
                  Navigator.pop(context);

                  final collection =
                      showCitizens ? _citizensCollection : _workersCollection;
                  final batch = FirebaseFirestore.instance.batch();

                  // Collect IDs for Authentication deletion (same as Firestore IDs)
                  List<String> authUidsToDelete = [];

                  for (String id in selectedUsers) {
                    batch.delete(collection.doc(id));
                    authUidsToDelete.add(id);
                  }

                  try {
                    // 1. Commit Firestore batch deletion
                    await batch.commit();

                    // 2. DELETE FROM FIREBASE AUTHENTICATION (Client-side attempt)
                    for (String uid in authUidsToDelete) {
                      if (_auth.currentUser?.uid == uid) {
                        await _auth.currentUser?.delete();
                      }
                    }

                    setState(() {
                      selectedUsers.clear();
                      _fetchCounts(); // Refresh counts after deletion
                    });

                    _showStyledSnackBar(
                      '$count ${type}s deleted. Auth cleanup attempted (client-side limitation).',
                      Colors.red,
                    );
                  } catch (e) {
                    _showStyledSnackBar(
                      'Failed to delete ${type}s from Firestore: $e',
                      Colors.red,
                    );
                  }
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.red,
                  foregroundColor: Colors.white,
                ),
                child: const Text('Delete All'),
              ),
            ],
          ),
    );
  }
  // --- END BULK ACTIONS LOGIC ---

  // Helper function वापरा (class च्या आत add करा):
  int _safeInt(dynamic value) {
    if (value is int) return value;
    if (value is double) return value.round();
    if (value is String) return int.tryParse(value) ?? 0;
    return 0;
  }

  // --- HELPER METHODS (omitted for brevity) ---
  void _showStyledSnackBar(String message, Color color) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.2),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Icon(
                Icons.check_circle,
                color: Colors.white,
                size: 20,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                message,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
        backgroundColor: color,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        margin: const EdgeInsets.all(16),
        elevation: 6,
        duration: const Duration(seconds: 3),
      ),
    );
  }

  Widget _buildStyledDialog({
    required String title,
    required IconData icon,
    required Color iconColor,
    required Widget content,
    required List<Widget> actions,
  }) {
    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      title: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  iconColor.withOpacity(0.2),
                  iconColor.withOpacity(0.1),
                ],
              ),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: iconColor, size: 28),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Text(
              title,
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
      content: content,
      actions: actions,
      actionsPadding: const EdgeInsets.all(16),
    );
  }

  void _showWorkerDetailsDialog(Map<String, dynamic> worker) {
    showDialog(
      context: context,
      builder: (context) => _buildWorkerDetailsDialog(worker),
    );
  }

  // MODIFIED: Added Auth deletion attempt
  void _showDeleteConfirmation(String name, String id, bool isWorker) {
    showDialog(
      context: context,
      builder:
          (context) => _buildStyledDialog(
            title: 'Confirm Deletion',
            icon: Icons.delete_forever,
            iconColor: Colors.red,
            content: Text(
              'Are you sure you want to delete $name ($id)? This action cannot be undone. An attempt will be made to delete the associated Firebase Auth user.',
              style: const TextStyle(fontSize: 15),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Cancel'),
              ),
              ElevatedButton(
                onPressed: () async {
                  Navigator.pop(context);
                  try {
                    final collection =
                        isWorker ? _workersCollection : _citizensCollection;

                    // 1. Delete from Firestore
                    await collection.doc(id).delete();

                    // 2. Delete from Firebase Authentication (Client-side attempt)
                    if (_auth.currentUser?.uid == id) {
                      await _auth.currentUser?.delete();
                    }

                    setState(() {
                      selectedUsers.remove(id);
                      _fetchCounts(); // Refresh counts after deletion
                    });
                    _showStyledSnackBar(
                      '$name deleted successfully. Auth deletion attempted.',
                      Colors.red,
                    );
                  } catch (e) {
                    _showStyledSnackBar(
                      'Deleted $name from Firestore. Auth deletion failed (requires Admin SDK or Callable Function): $e',
                      Colors.orange,
                    );
                  }
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.red,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                child: const Text('Delete'),
              ),
            ],
          ),
    );
  }

  void _showWarningDialog(String name, String id, bool isWorker) {
    final messageController = TextEditingController();
    final notificationController = NotificationController();

    showDialog(
      context: context,
      builder:
          (context) => _buildStyledDialog(
            title: 'Send Warning',
            icon: Icons.warning_amber,
            iconColor: Colors.orange,
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Send a warning to $name for policy violations and change status to Warning?',
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: messageController,
                  maxLines: 3,
                  decoration: InputDecoration(
                    hintText: 'Enter warning message...',
                    filled: true,
                    fillColor: Colors.grey.shade50,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide.none,
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(
                        color: Colors.orange,
                        width: 2,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () {
                  messageController.dispose();
                  Navigator.pop(context);
                },
                child: const Text('Cancel'),
              ),
              ElevatedButton(
                onPressed: () async {
                  if (messageController.text.trim().isEmpty) {
                    _showStyledSnackBar(
                      'Please enter a warning message',
                      Colors.red,
                    );
                    return;
                  }

                  Navigator.pop(context);

                  try {
                    final collection =
                        isWorker ? _workersCollection : _citizensCollection;

                    // Get user email
                    final userDoc = await collection.doc(id).get();
                    final userData = userDoc.data();
                    final userEmail = userData?['email'] ?? '';

                    if (userEmail.isEmpty) {
                      _showStyledSnackBar(
                        'Failed to send warning: User email not found',
                        Colors.red,
                      );
                      return;
                    }

                    // Update status
                    await collection.doc(id).update({
                      'accountActive': isWorker ? 'WorkerWarning' : 'Warning',
                    });

                    // 🆕 Send Warning Notification
                    await notificationController.createWarningNotification(
                      userEmail: userEmail,
                      userName: name,
                      warningMessage: messageController.text.trim(),
                      userType: isWorker ? 'worker' : 'citizen',
                    );

                    messageController.dispose();

                    _showStyledSnackBar(
                      '✅ Warning sent to $name successfully',
                      Colors.orange,
                    );
                  } catch (e) {
                    _showStyledSnackBar(
                      '❌ Failed to send warning: $e',
                      Colors.red,
                    );
                  }
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.orange,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                child: const Text('Send Warning'),
              ),
            ],
          ),
    );
  }

  // MODIFIED: Implementation of 2-minute suspension logic
  void _showSuspendWorkerDialog(String name, String id) {
    final reasonController = TextEditingController();
    final notificationController = NotificationController(); // 🆕 ADDED

    showDialog(
      context: context,
      builder:
          (context) => _buildStyledDialog(
            title: 'Suspend Worker',
            icon: Icons.block,
            iconColor: Colors.red,
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Suspend $name from work assignments and change status to Suspended? The worker will be **automatically re-enabled in 2 minutes**.',
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: reasonController,
                  maxLines: 3,
                  decoration: InputDecoration(
                    hintText: 'Enter suspension reason...',
                    filled: true,
                    fillColor: Colors.grey.shade50,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide.none,
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: Colors.red, width: 2),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                const Text(
                  'NOTE: For true login prevention (Firebase Auth), this action must be linked to a Cloud Function using the Admin SDK.',
                  style: TextStyle(fontSize: 12, color: Colors.orange),
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () {
                  reasonController.dispose();
                  Navigator.pop(context);
                },
                child: const Text('Cancel'),
              ),
              ElevatedButton(
                onPressed: () async {
                  // 🆕 VALIDATION
                  if (reasonController.text.trim().isEmpty) {
                    _showStyledSnackBar(
                      'Please enter suspension reason',
                      Colors.red,
                    );
                    return;
                  }

                  Navigator.pop(context);

                  try {
                    // Calculate re-enable time
                    final reEnableTime = Timestamp.fromMillisecondsSinceEpoch(
                      DateTime.now().millisecondsSinceEpoch + 2 * 60 * 1000,
                    );

                    // 1️⃣ Get worker email
                    final workerDoc = await _workersCollection.doc(id).get();
                    final workerData = workerDoc.data();
                    final workerEmail = workerData?['email'] ?? '';

                    if (workerEmail.isEmpty) {
                      _showStyledSnackBar(
                        'Failed to suspend: Worker email not found',
                        Colors.red,
                      );
                      return;
                    }

                    // 2️⃣ Update Firestore status
                    await _workersCollection.doc(id).update({
                      'accountActive': 'Suspended',
                      'reEnableTime': reEnableTime,
                    });

                    // 3️⃣ 🆕 Send Suspend Notification
                    await notificationController.createSuspendNotification(
                      workerEmail: workerEmail,
                      workerName: name,
                      suspendReason: reasonController.text.trim(),
                      reEnableTime: reEnableTime.toDate(),
                    );

                    reasonController.dispose();

                    _showStyledSnackBar(
                      '✅ $name suspended for 2 minutes. Re-enables at ${reEnableTime.toDate().toLocal().toString().substring(11, 16)}',
                      Colors.red,
                    );

                    // 4️⃣ Set timer to re-enable + send notification
                    Future.delayed(const Duration(minutes: 2), () async {
                      await _reEnableWorker(id);

                      // 🆕 Send Re-enable Notification
                      await notificationController.createReEnableNotification(
                        workerEmail: workerEmail,
                        workerName: name,
                      );
                    });
                  } catch (e) {
                    _showStyledSnackBar(
                      '❌ Failed to suspend worker: $e',
                      Colors.red,
                    );
                  }
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.red,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                child: const Text('Suspend'),
              ),
            ],
          ),
    );
  }

  void _showMessageDialog(String name) {
    final messageController = TextEditingController();

    showDialog(
      context: context,
      builder:
          (context) => _buildStyledDialog(
            title: 'Send Message',
            icon: Icons.message,
            iconColor: Colors.green,
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Send a message to $name:'),
                const SizedBox(height: 16),
                TextField(
                  controller: messageController,
                  maxLines: 4,
                  decoration: InputDecoration(
                    hintText: 'Type your message here...',
                    filled: true,
                    fillColor: Colors.grey.shade50,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide.none,
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(
                        color: Colors.green,
                        width: 2,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () {
                  messageController.dispose();
                  Navigator.pop(context);
                },
                child: const Text('Cancel'),
              ),
              ElevatedButton(
                onPressed: () {
                  Navigator.pop(context);
                  messageController.dispose();
                  // NOTE: Actual message sending logic (e.g., Cloud Function or database write) would go here.
                  _showStyledSnackBar('Message sent to $name', Colors.green);
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF4CAF50),
                  foregroundColor: Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                child: const Text('Send'),
              ),
            ],
          ),
    );
  }

  Widget _buildWorkerDetailsDialog(Map<String, dynamic> worker) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      child: Container(
        constraints: const BoxConstraints(maxWidth: 600, maxHeight: 700),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(24),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Colors.white, Colors.purple.shade50.withOpacity(0.3)],
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Header with gradient
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    Color(0xFF6A1B9A),
                    Color(0xFF9C27B0),
                    Color(0xFFBA68C8),
                  ],
                ),
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(24),
                  topRight: Radius.circular(24),
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.purple.withOpacity(0.3),
                    blurRadius: 20,
                    offset: const Offset(0, 10),
                  ),
                ],
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.2),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(
                      Icons.person_outline_rounded,
                      color: Colors.white,
                      size: 28,
                    ),
                  ),
                  const SizedBox(width: 16),
                  const Expanded(
                    child: Text(
                      'Worker Details',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close_rounded, color: Colors.white),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
            ),
            // Content
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: Column(
                  children: [
                    // Profile Section
                    _buildWorkerProfileCard(worker),
                    const SizedBox(height: 20),
                    // Task Summary & Activity
                    _buildWorkerStatsRow(worker),
                    const SizedBox(height: 20),
                    // Contact Information
                    _buildWorkerContactCard(worker),
                    const SizedBox(height: 24),
                    // Action Buttons
                    _buildWorkerActions(worker),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // MODIFIED: Added image loading logic
  Widget _buildWorkerProfileCard(Map<String, dynamic> worker) {
    final String? profilePic = worker['profilePic']; // CHANGED
    final bool hasImage =
        profilePic != null && profilePic.isNotEmpty; // CHANGED
    final Color avatarColor = worker['avatarColor'] as Color;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.purple.withOpacity(0.08),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient:
                  hasImage
                      ? null // Use transparent color when image is present
                      : LinearGradient(
                        colors: [avatarColor, avatarColor.withOpacity(0.7)],
                      ),
              boxShadow: [
                BoxShadow(
                  color: avatarColor.withOpacity(0.4),
                  blurRadius: 20,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: CircleAvatar(
              radius: 45,
              backgroundColor: hasImage ? Colors.transparent : avatarColor,
              // MODIFIED: Use NetworkImage or fallback to initials
              backgroundImage:
                  hasImage ? NetworkImage(profilePic!) : null, // CHANGED
              child:
                  hasImage
                      ? null
                      : Text(
                        worker['avatar'],
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 36,
                        ),
                      ),
            ),
          ),
          const SizedBox(width: 20),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Use 'fullName'
                Text(
                  worker['fullName'],
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF212121),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  worker['id'],
                  style: TextStyle(
                    fontSize: 13,
                    color: Colors.grey[600],
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [Colors.purple.shade100, Colors.blue.shade100],
                    ),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    worker['role'],
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: Colors.purple[900],
                    ),
                  ),
                ),
              ],
            ),
          ),
          Column(
            children: [
              Row(
                children: List.generate(
                  5,
                  (index) => Icon(
                    index < (worker['rating'] as double).floor()
                        ? Icons.star
                        : (index < (worker['rating'] as double)
                            ? Icons.star_half
                            : Icons.star_border),
                    color: Colors.amber,
                    size: 20,
                  ),
                ),
              ),
              const SizedBox(height: 6),
              Text(
                '${worker['rating']}/5',
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // FIX: Updated field access keys to use the names defined in _extractDataFromSnapshot
  Widget _buildWorkerStatsRow(Map<String, dynamic> worker) {
    return Row(
      children: [
        Expanded(
          child: Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Colors.green.shade50, Colors.teal.shade50],
              ),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.green.shade200, width: 2),
              boxShadow: [
                BoxShadow(
                  color: Colors.green.withOpacity(0.1),
                  blurRadius: 15,
                  offset: const Offset(0, 5),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: Colors.green.shade100,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(
                        Icons.task_alt,
                        color: Colors.green.shade700,
                        size: 22,
                      ),
                    ),
                    const SizedBox(width: 12),
                    const Text(
                      'Worker Data',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF212121),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                // FIX: Used 'status' instead of 'accountActive'
                _buildDetailRow(
                  'Account Status:',
                  worker['status'].toString(),
                  Colors.green.shade700,
                ),
                const SizedBox(height: 10),
                // FIX: Used 'zone' instead of 'cityZone'
                _buildDetailRow(
                  'Area:',
                  worker['zone'].toString(),
                  Colors.orange.shade700,
                ),
                const SizedBox(height: 10),
                // FIX: Used 'join' which is now correctly added to the map
                _buildDetailRow(
                  'Joining Date:',
                  worker['join'],
                  Colors.blue.shade700,
                ),
              ],
            ),
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Colors.blue.shade50, Colors.indigo.shade50],
              ),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.blue.shade200, width: 2),
              boxShadow: [
                BoxShadow(
                  color: Colors.blue.withOpacity(0.1),
                  blurRadius: 15,
                  offset: const Offset(0, 5),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: Colors.blue.shade100,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(
                        Icons.access_time,
                        color: Colors.blue.shade700,
                        size: 22,
                      ),
                    ),
                    const SizedBox(width: 12),
                    const Text(
                      'More Info',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF212121),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                // FIX: Used 'shiftTiming' which is now correctly added to the map
                _buildDetailRow(
                  'Timing Shift:',
                  worker['shiftTiming'],
                  Colors.grey.shade700,
                ),
                const SizedBox(height: 10),
                // FIX: Used 'gender' which is now correctly added to the map
                _buildDetailRow(
                  'Gender:',
                  worker['gender'],
                  Colors.indigo.shade700,
                ),
                const SizedBox(height: 10),
                // FIX: Used 'jobRole' which is now correctly added to the map
                _buildDetailRow(
                  'Work Specification:',
                  worker['jobRole'],
                  Colors.purple.shade700,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildWorkerContactCard(Map<String, dynamic> worker) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.08),
            blurRadius: 15,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      Colors.orange.shade100,
                      Colors.deepOrange.shade100,
                    ],
                  ),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  Icons.contact_phone,
                  color: Colors.orange.shade700,
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
              const Text(
                'Contact Information',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF212121),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          _buildContactRow(Icons.email_outlined, worker['email']),
          const Divider(height: 24),
          _buildContactRow(Icons.phone_outlined, worker['phone']),
          const Divider(height: 24),
          _buildContactRow(
            Icons.location_on_outlined,
            'Zone: ${worker['zone']}',
          ),
        ],
      ),
    );
  }

  Widget _buildWorkerActions(Map<String, dynamic> worker) {
    // Check if worker is currently suspended
    final isSuspended = worker['status'] == 'Suspended';
    final reEnableTime = worker['reEnableTime'] as Timestamp?;

    String reEnableText = '';
    if (isSuspended && reEnableTime != null) {
      final endTime = reEnableTime.toDate().toLocal();
      reEnableText = ' (Re-enables at ${endTime.toString().substring(11, 16)})';
    }

    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed:
                    isSuspended
                        ? null
                        : () {
                          Navigator.pop(context);
                          // Use 'fullName'
                          _showSuspendWorkerDialog(
                            worker['fullName'],
                            worker['id'],
                          );
                        },
                icon: Icon(
                  isSuspended ? Icons.schedule : Icons.block,
                  size: 18,
                ),
                label: Text(isSuspended ? 'Suspended$reEnableText' : 'Suspend'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: isSuspended ? Colors.grey : Colors.red,
                  side: BorderSide(
                    color: isSuspended ? Colors.grey : Colors.red,
                    width: 2,
                  ),
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: ElevatedButton.icon(
                onPressed: () {
                  Navigator.pop(context);
                  // Use 'fullName'
                  _showMessageDialog(worker['fullName']);
                },
                icon: const Icon(Icons.message, size: 18),
                label: const Text('Message'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF4CAF50),
                  foregroundColor: Colors.white,
                  elevation: 0,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        SizedBox(
          width: double.infinity,
          child: TextButton(
            onPressed: () => Navigator.pop(context),
            style: TextButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 14),
            ),
            child: const Text(
              'Close',
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
            ),
          ),
        ),
      ],
    );
  }

  void _showUserDetailsDialog(Map<String, dynamic> user) {
    showDialog(
      context: context,
      builder:
          (context) => Dialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(24),
            ),
            child: Container(
              constraints: const BoxConstraints(maxWidth: 600, maxHeight: 650),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(24),
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [Colors.white, Colors.green.shade50.withOpacity(0.3)],
                ),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Header with gradient
                  Container(
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          Color(0xFF4CAF50),
                          Color(0xFF66BB6A),
                          Color(0xFF81C784),
                        ],
                      ),
                      borderRadius: const BorderRadius.only(
                        topLeft: Radius.circular(24),
                        topRight: Radius.circular(24),
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.green.withOpacity(0.3),
                          blurRadius: 20,
                          offset: const Offset(0, 10),
                        ),
                      ],
                    ),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.2),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Icon(
                            Icons.person_outline_rounded,
                            color: Colors.white,
                            size: 28,
                          ),
                        ),
                        const SizedBox(width: 16),
                        const Expanded(
                          child: Text(
                            'Citizen Details',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 24,
                              fontWeight: FontWeight.bold,
                              letterSpacing: 0.5,
                            ),
                          ),
                        ),
                        IconButton(
                          icon: const Icon(
                            Icons.close_rounded,
                            color: Colors.white,
                          ),
                          onPressed: () => Navigator.pop(context),
                        ),
                      ],
                    ),
                  ),
                  // Content
                  Expanded(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        children: [
                          _buildUserProfileCard(user),
                          const SizedBox(height: 20),
                          _buildUserStatsCard(user),
                          const SizedBox(height: 20),
                          _buildUserContactCard(user),
                          const SizedBox(height: 24),
                          _buildUserActions(user),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
    );
  }

  // MODIFIED: Added image loading logic
  Widget _buildUserProfileCard(Map<String, dynamic> user) {
    final String? profilePic = user['profilePic']; // CHANGED
    final bool hasImage =
        profilePic != null && profilePic.isNotEmpty; // CHANGED
    final Color avatarColor = user['avatarColor'] as Color;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.green.withOpacity(0.08),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient:
                  hasImage
                      ? null
                      : LinearGradient(
                        colors: [avatarColor, avatarColor.withOpacity(0.7)],
                      ),
              boxShadow: [
                BoxShadow(
                  color: avatarColor.withOpacity(0.4),
                  blurRadius: 20,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: CircleAvatar(
              radius: 45,
              backgroundColor: hasImage ? Colors.transparent : avatarColor,
              // MODIFIED: Use NetworkImage or fallback to initials
              backgroundImage:
                  hasImage ? NetworkImage(profilePic!) : null, // CHANGED
              child:
                  hasImage
                      ? null
                      : Text(
                        user['avatar'],
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 36,
                        ),
                      ),
            ),
          ),
          const SizedBox(width: 20),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Use 'fullName'
                Text(
                  user['fullName'],
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF212121),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  user['id'],
                  style: TextStyle(
                    fontSize: 13,
                    color: Colors.grey[600],
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 10),
                _buildStatusChip(user['status']),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildUserStatsCard(Map<String, dynamic> user) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Colors.green.shade50, Colors.teal.shade50],
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.green.shade200, width: 2),
        boxShadow: [
          BoxShadow(
            color: Colors.green.withOpacity(0.1),
            blurRadius: 15,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.green.shade100,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  Icons.analytics,
                  color: Colors.green.shade700,
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
              const Text(
                'Complaint Statistics',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF212121),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _buildStatColumn(
                'Total',
                user['complaints'].toString(),
                const Color(0xFF2196F3),
              ),
              // 🆕 Replaced Verified Count with Fake Count for clarity
              _buildStatColumn(
                'Fake Count',
                user['fakeCount'].toString(),
                Colors.red.shade700, // Use a warning color for count
              ),
              _buildStatColumn(
                'Fake Rate',
                user['fakeRate'],
                const Color(0xFFFF5722),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildUserContactCard(Map<String, dynamic> user) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.08),
            blurRadius: 15,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [Colors.blue.shade100, Colors.cyan.shade100],
                  ),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  Icons.contact_phone,
                  color: Colors.blue.shade700,
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
              const Text(
                'Contact Information',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF212121),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          _buildContactRow(Icons.email_outlined, user['email']),
          const Divider(height: 24),
          _buildContactRow(Icons.phone_outlined, user['phone']),
        ],
      ),
    );
  }

  Widget _buildUserActions(Map<String, dynamic> user) {
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () {
                  Navigator.pop(context);
                  // Use 'fullName'
                  _showWarningDialog(user['fullName'], user['id'], false);
                },
                icon: const Icon(Icons.warning, size: 18),
                label: const Text('Warning'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.orange,
                  side: const BorderSide(color: Colors.orange, width: 2),
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: ElevatedButton.icon(
                onPressed: () {
                  Navigator.pop(context);
                  // Use 'fullName'
                  _showDeleteConfirmation(user['fullName'], user['id'], false);
                },
                icon: const Icon(Icons.delete, size: 18),
                label: const Text('Delete'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFE53935),
                  foregroundColor: Colors.white,
                  elevation: 0,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        SizedBox(
          width: double.infinity,
          child: TextButton(
            onPressed: () => Navigator.pop(context),
            style: TextButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 14),
            ),
            child: const Text(
              'Close',
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildDetailRow(String label, String value, Color valueColor) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 13,
            color: Colors.grey[700],
            fontWeight: FontWeight.w600,
          ),
        ),
        Text(
          value,
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.bold,
            color: valueColor,
          ),
        ),
      ],
    );
  }

  Widget _buildContactRow(IconData icon, String text) {
    return Row(
      children: [
        Icon(icon, size: 20, color: Colors.grey[600]),
        const SizedBox(width: 16),
        Expanded(
          child: Text(
            text,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w500,
              color: Color(0xFF424242),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildStatColumn(String label, String value, Color color) {
    return Column(
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 12,
            color: Colors.grey[600],
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [color.withOpacity(0.15), color.withOpacity(0.05)],
            ),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: color.withOpacity(0.3), width: 1.5),
          ),
          child: Text(
            value,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildWorkerInfoRow(IconData icon, String text) {
    final isMissing = text == 'N/A'; // Check if fallback value is used

    return Row(
      children: [
        Icon(
          icon,
          size: 18,
          color: isMissing ? Colors.red.shade400 : Colors.grey[600],
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            text,
            style: TextStyle(
              fontSize: 14,
              color: isMissing ? Colors.red.shade600 : Colors.grey[700],
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildInfoItem(String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 12,
            color: Colors.grey[600],
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
        ),
      ],
    );
  }

  // --- CORE WIDGETS (omitted for brevity) ---
  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final isMobile = size.width < 768;

    return Scaffold(
      body: Row(
        children: [
          Expanded(
            child: Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [const Color(0xFFF5F7FA), Colors.grey.shade100],
                ),
              ),
              child: Column(
                children: [
                  Expanded(
                    child: SingleChildScrollView(
                      padding: EdgeInsets.all(isMobile ? 16 : 24),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _buildBreadcrumb(),
                          const SizedBox(height: 16),
                          _buildHeader(),
                          const SizedBox(height: 24),
                          _buildTabs(), // Uses the new state variables
                          const SizedBox(height: 24),
                          _buildDataTableSection(isMobile),
                        ],
                      ),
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

  Widget _buildDataTableSection(bool isMobile) {
    // Only fetch data stream for the currently active tab
    final stream =
        showCitizens
            ? _citizensCollection.snapshots()
            : _workersCollection.snapshots();
    final isTablet =
        MediaQuery.of(context).size.width >= 768 &&
        MediaQuery.of(context).size.width < 1024;

    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: stream,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24.0),
              child: Text(
                'Error: ${snapshot.error}',
                style: const TextStyle(color: Colors.red),
              ),
            ),
          );
        }

        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        final rawData = _extractDataFromSnapshot(snapshot);
        final data = _applyFiltersAndSort(rawData);

        // Note: The count used in the tabs is the aggregate count fetched once (or refreshed),
        // while the table below shows the filtered/sorted count of the visible data.

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildFilterBar(isMobile, isTablet, data),
            const SizedBox(height: 24),
            _buildDataTable(isMobile, isTablet, data),
            const SizedBox(height: 24),
          ],
        );
      },
    );
  }

  Widget _buildBreadcrumb() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.03),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          GestureDetector(
            onTap: () => widget.navigateTo('Dashboard'),
            child: Text(
              'Dashboard',
              style: TextStyle(
                color: Colors.blue.shade700,
                fontSize: 14,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          Icon(Icons.chevron_right, size: 18, color: Colors.grey[400]),
          Text(
            'User Management',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: Colors.grey[800],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeader() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors:
                      showCitizens
                          ? [const Color(0xFF4CAF50), const Color(0xFF66BB6A)]
                          : [const Color(0xFF9C27B0), const Color(0xFFBA68C8)],
                ),
                borderRadius: BorderRadius.circular(12),
                boxShadow: [
                  BoxShadow(
                    color: (showCitizens ? Colors.green : Colors.purple)
                        .withOpacity(0.3),
                    blurRadius: 15,
                    offset: const Offset(0, 5),
                  ),
                ],
              ),
              child: const Icon(Icons.people, color: Colors.white, size: 28),
            ),
            const SizedBox(width: 16),
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Manage Users & Workers',
                    style: TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF212121),
                    ),
                  ),
                  SizedBox(height: 4),
                  Text(
                    'Monitor and manage all registered citizens and workers efficiently.',
                    style: TextStyle(fontSize: 14, color: Colors.grey),
                  ),
                ],
              ),
            ),
          ],
        ),
      ],
    );
  }

  // MODIFIED: Uses _citizenCount and _workerCount
  Widget _buildTabs() {
    if (_isLoadingCounts) {
      return const Center(child: CircularProgressIndicator());
    }

    return Row(
      children: [
        _buildTab('Users (Citizens)', _citizenCount, showCitizens),
        const SizedBox(width: 12),
        _buildTab('Workers', _workerCount, !showCitizens),
      ],
    );
  }

  // MODIFIED: Takes the actual count
  Widget _buildTab(String label, int count, bool isActive) {
    return Expanded(
      child: GestureDetector(
        onTap: () {
          setState(() {
            showCitizens = (label == 'Users (Citizens)');
            selectedUsers.clear();
            selectedStatus = 'All';
            searchTerm = '';
            _searchController.clear();
          });
        },
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          decoration: BoxDecoration(
            gradient:
                isActive
                    ? LinearGradient(
                      colors:
                          showCitizens
                              ? [
                                const Color(0xFF4CAF50),
                                const Color(0xFF66BB6A),
                              ]
                              : [
                                const Color(0xFF9C27B0),
                                const Color(0xFFBA68C8),
                              ],
                    )
                    : null,
            color: isActive ? null : Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: isActive ? Colors.transparent : Colors.grey.shade300,
            ),
            boxShadow: [
              BoxShadow(
                color:
                    isActive
                        ? (showCitizens ? Colors.green : Colors.purple)
                            .withOpacity(0.3)
                        : Colors.black.withOpacity(0.03),
                blurRadius: isActive ? 15 : 5,
                offset: Offset(0, isActive ? 5 : 2),
              ),
            ],
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.people,
                size: 20,
                color: isActive ? Colors.white : Colors.grey[700],
              ),
              const SizedBox(width: 10),
              Flexible(
                child: Text(
                  label,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: isActive ? Colors.white : Colors.grey[700],
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color:
                      isActive
                          ? Colors.white.withOpacity(0.25)
                          : Colors.grey.shade200,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  count.toString(),
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: isActive ? Colors.white : Colors.grey[700],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFilterBar(
    bool isMobile,
    bool isTablet,
    List<Map<String, dynamic>> filteredData,
  ) {
    if (isMobile) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _buildSearchField(),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(child: _buildStatusDropdown()),
              const SizedBox(width: 12),
              Expanded(child: _buildSortDropdown()),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              //Expanded(child: _buildExportButton()),
              const SizedBox(width: 12), // Added spacing for mobile layout
              Expanded(child: _buildBulkActionsButton(filteredData)),
            ],
          ),
          if (selectedUsers.isNotEmpty) ...[
            const SizedBox(height: 12),
            _buildDeleteSelectedButton(isMobile: true),
          ],
        ],
      );
    }

    return Wrap(
      spacing: 12,
      runSpacing: 12,
      children: [
        ConstrainedBox(
          constraints: BoxConstraints(
            minWidth: isTablet ? 200 : 300,
            maxWidth: isTablet ? 250 : 400,
          ),
          child: _buildSearchField(),
        ),
        SizedBox(width: isTablet ? 120 : 150, child: _buildStatusDropdown()),
        SizedBox(width: isTablet ? 140 : 170, child: _buildSortDropdown()),
        // _buildExportButton(),
        _buildBulkActionsButton(filteredData),
        if (selectedUsers.isNotEmpty)
          _buildDeleteSelectedButton(isMobile: false),
      ],
    );
  }

  Widget _buildDeleteSelectedButton({required bool isMobile}) {
    return ElevatedButton.icon(
      onPressed: executeBulkDelete,
      icon: const Icon(Icons.delete_sweep, size: 18),
      label: Text(
        isMobile
            ? 'Delete (${selectedUsers.length})'
            : 'Delete ${selectedUsers.length}',
        overflow: TextOverflow.ellipsis,
      ),
      style: ElevatedButton.styleFrom(
        backgroundColor: Colors.red.shade600,
        foregroundColor: Colors.white,
        elevation: 0,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        shadowColor: Colors.red.withOpacity(0.3),
      ),
    );
  }

  Widget _buildSearchField() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade300),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.03),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: TextField(
        controller: _searchController,
        onChanged: (value) {
          setState(() {
            searchTerm = value;
          });
        },
        decoration: InputDecoration(
          hintText:
              showCitizens
                  ? 'Search by name, ID, or email'
                  : 'Search by name, ID, or role',
          hintStyle: TextStyle(color: Colors.grey.shade400, fontSize: 14),
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 14,
          ),
          prefixIcon: Icon(Icons.search, color: Colors.grey.shade400, size: 22),
        ),
      ),
    );
  }

  Widget _buildStatusDropdown() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade300),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.03),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: selectedStatus,
          isExpanded: true,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          icon: Icon(Icons.keyboard_arrow_down, color: Colors.grey.shade600),
          items:
              statusOptions
                  .map(
                    (status) => DropdownMenuItem(
                      value: status,
                      child: Text(
                        status,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  )
                  .toList(),
          onChanged: (value) {
            setState(() {
              selectedStatus = value!;
            });
          },
        ),
      ),
    );
  }

  Widget _buildSortDropdown() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade300),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.03),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: selectedSort,
          isExpanded: true,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          icon: Icon(Icons.keyboard_arrow_down, color: Colors.grey.shade600),
          items:
              sortOptions
                  .map(
                    (sort) => DropdownMenuItem(
                      value: sort,
                      child: Text(
                        sort,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  )
                  .toList(),
          onChanged: (value) {
            setState(() {
              selectedSort = value!;
            });
          },
        ),
      ),
    );
  }

  // Widget _buildExportButton() {
  //    return OutlinedButton.icon(
  //      onPressed: () {
  //        _showStyledSnackBar(
  //          'Exporting ${showCitizens ? 'Citizen' : 'Worker'} data to CSV...',
  //          Colors.blue,
  //        );
  //      },
  //      icon: const Icon(Icons.download_rounded, size: 18),
  //      label: const Text('Export'),
  //      style: OutlinedButton.styleFrom(
  //        foregroundColor: Colors.blue.shade700,
  //        side: BorderSide(color: Colors.blue.shade300, width: 1.5),
  //        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
  //        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
  //      ),
  //    );
  // }

  Widget _buildBulkActionsButton(List<Map<String, dynamic>> filteredData) {
    final data = filteredData;
    final allSelected = selectedUsers.length == data.length && data.isNotEmpty;
    final bulkActionColor =
        showCitizens ? const Color(0xFF4CAF50) : const Color(0xFF9C27B0);

    return ElevatedButton.icon(
      // Changed from Expanded to regular ElevatedButton on non-mobile
      onPressed: () => toggleBulkSelection(data),
      icon: Icon(
        allSelected
            ? Icons.check_circle_rounded
            : Icons.check_box_outline_blank,
        size: 18,
      ),
      label: Text(allSelected ? 'Deselect' : 'Select All'),
      style: ElevatedButton.styleFrom(
        backgroundColor: allSelected ? Colors.orange.shade600 : bulkActionColor,
        foregroundColor: Colors.white,
        elevation: 0,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }

  Widget _buildDataTable(
    bool isMobile,
    bool isTablet,
    List<Map<String, dynamic>> data,
  ) {
    if (data.isEmpty) return _buildNoDataMessage();

    if (isMobile) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children:
            data
                .map(
                  (item) =>
                      showCitizens
                          ? _buildUserCard(item)
                          : _buildWorkerCard(item),
                )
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
            blurRadius: 20,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: DataTable(
            headingRowColor: MaterialStateProperty.all(
              showCitizens ? const Color(0xFF4CAF50) : const Color(0xFF9C27B0),
            ),
            headingTextStyle: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.bold,
              fontSize: 13,
              letterSpacing: 0.5,
            ),
            dataRowHeight: 72,
            headingRowHeight: 56,
            columns:
                showCitizens
                    ? _buildCitizenColumns(data)
                    : _buildWorkerColumns(data),
            rows:
                showCitizens
                    ? data.map((user) => _buildDataRow(user)).toList()
                    : data
                        .map((worker) => _buildWorkerDataRow(worker))
                        .toList(),
          ),
        ),
      ),
    );
  }

  Widget _buildNoDataMessage() {
    return Container(
      padding: const EdgeInsets.all(48),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.03),
            blurRadius: 15,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Center(
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [Colors.grey.shade100, Colors.grey.shade50],
                ),
                shape: BoxShape.circle,
              ),
              child: Icon(Icons.search_off, size: 48, color: Colors.grey[400]),
            ),
            const SizedBox(height: 20),
            Text(
              'No ${showCitizens ? 'Citizens' : 'Workers'} Found',
              style: TextStyle(
                fontSize: 20,
                color: Colors.grey[700],
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            if (searchTerm.isNotEmpty || selectedStatus != 'All')
              Text(
                'Try adjusting your search term or status filter.',
                style: TextStyle(color: Colors.grey[500], fontSize: 14),
              ),
          ],
        ),
      ),
    );
  }

  List<DataColumn> _buildCitizenColumns(List<Map<String, dynamic>> data) {
    final allSelected = data.isNotEmpty && selectedUsers.length == data.length;
    return [
      DataColumn(
        label: IconButton(
          icon: Icon(
            allSelected ? Icons.check_box : Icons.check_box_outline_blank,
            color: Colors.white,
            size: 20,
          ),
          onPressed: () => toggleBulkSelection(data),
        ),
      ),
      const DataColumn(label: Text('ID')),
      const DataColumn(label: Text('Name')),
      const DataColumn(label: Text('Email')),
      const DataColumn(label: Text('Phone')),
      const DataColumn(label: Text('Complaints')),
      const DataColumn(label: Text('Verified')),
      const DataColumn(label: Text('Fake Rate')),
      const DataColumn(label: Text('Status')),
      const DataColumn(label: Text('Actions')),
    ];
  }

  List<DataColumn> _buildWorkerColumns(List<Map<String, dynamic>> data) {
    final allSelected = data.isNotEmpty && selectedUsers.length == data.length;
    return [
      DataColumn(
        label: IconButton(
          icon: Icon(
            allSelected ? Icons.check_box : Icons.check_box_outline_blank,
            color: Colors.white,
            size: 20,
          ),
          onPressed: () => toggleBulkSelection(data),
        ),
      ),
      const DataColumn(label: Text('ID')),
      const DataColumn(label: Text('Name & Role')),
      const DataColumn(label: Text('Email')),
      const DataColumn(label: Text('Phone')),
      const DataColumn(label: Text('Total')),
      const DataColumn(label: Text('Solved')),
      const DataColumn(label: Text('Pending')),
      const DataColumn(label: Text('Status')),
      const DataColumn(label: Text('Actions')),
    ];
  }

  // MODIFIED: Added image loading logic
  DataRow _buildDataRow(Map<String, dynamic> user) {
    final String? profilePic = user['profilePic']; // CHANGED
    final bool hasImage =
        profilePic != null && profilePic.isNotEmpty; // CHANGED
    final Color avatarColor = user['avatarColor'] as Color;

    return DataRow(
      cells: [
        DataCell(
          Checkbox(
            value: selectedUsers.contains(user['id']),
            onChanged: (value) {
              setState(() {
                if (value!) {
                  selectedUsers.add(user['id']);
                } else {
                  selectedUsers.remove(user['id']);
                }
              });
            },
            activeColor: const Color(0xFF4CAF50),
          ),
        ),
        DataCell(
          Text(
            user['id'],
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
          ),
        ),
        DataCell(
          Row(
            children: [
              Container(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient:
                      hasImage
                          ? null
                          : LinearGradient(
                            colors: [avatarColor, avatarColor.withOpacity(0.7)],
                          ),
                ),
                child: CircleAvatar(
                  radius: 18,
                  backgroundColor: hasImage ? Colors.transparent : avatarColor,
                  // MODIFIED: Use NetworkImage or fallback to initials
                  backgroundImage:
                      hasImage ? NetworkImage(profilePic!) : null, // CHANGED
                  child:
                      hasImage
                          ? null
                          : Text(
                            user['avatar'],
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 14,
                            ),
                          ),
                ),
              ),
              const SizedBox(width: 12),
              // Use 'fullName'
              Text(
                user['fullName'],
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
        DataCell(
          Text(
            user['email'],
            style: TextStyle(fontSize: 13, color: Colors.grey[600]),
          ),
        ),
        DataCell(
          Text(
            user['phone'],
            style: TextStyle(fontSize: 13, color: Colors.grey[600]),
          ),
        ),
        DataCell(
          _buildDataCellBadge(
            user['complaints'].toString(),
            const Color(0xFF2196F3),
          ),
        ),
        DataCell(
          _buildDataCellBadge(
            user['verified'].toString(),
            const Color(0xFF4CAF50),
          ),
        ),
        DataCell(
          Text(
            user['fakeRate'],
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.bold,
              color:
                  double.tryParse(user['fakeRate'].replaceAll('%', ''))! > 50
                      ? Colors.red
                      : Colors.green,
            ),
          ),
        ),
        DataCell(_buildStatusChip(user['status'])),
        DataCell(
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconButton(
                icon: const Icon(Icons.visibility, size: 18),
                color: Colors.blue,
                onPressed: () => _showUserDetailsDialog(user),
              ),
              IconButton(
                icon: const Icon(Icons.warning, size: 18),
                color: Colors.orange,
                // Use 'fullName'
                onPressed:
                    () =>
                        _showWarningDialog(user['fullName'], user['id'], false),
              ),
              IconButton(
                icon: const Icon(Icons.delete, size: 18),
                color: Colors.red,
                // Use 'fullName'
                onPressed:
                    () => _showDeleteConfirmation(
                      user['fullName'],
                      user['id'],
                      false,
                    ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // MODIFIED: Added image loading logic
  DataRow _buildWorkerDataRow(Map<String, dynamic> worker) {
    final String? profilePic = worker['profilePic']; // CHANGED
    final bool hasImage =
        profilePic != null && profilePic.isNotEmpty; // CHANGED
    final Color avatarColor = worker['avatarColor'] as Color;

    return DataRow(
      cells: [
        DataCell(
          Checkbox(
            value: selectedUsers.contains(worker['id']),
            onChanged: (value) {
              setState(() {
                if (value!) {
                  selectedUsers.add(worker['id']);
                } else {
                  selectedUsers.remove(worker['id']);
                }
              });
            },
            activeColor: const Color(0xFF9C27B0),
          ),
        ),
        DataCell(
          Text(
            worker['id'],
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
          ),
        ),
        DataCell(
          Row(
            children: [
              Container(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient:
                      hasImage
                          ? null
                          : LinearGradient(
                            colors: [avatarColor, avatarColor.withOpacity(0.7)],
                          ),
                ),
                child: CircleAvatar(
                  radius: 18,
                  backgroundColor: hasImage ? Colors.transparent : avatarColor,
                  // MODIFIED: Use NetworkImage or fallback to initials
                  backgroundImage:
                      hasImage ? NetworkImage(profilePic!) : null, // CHANGED
                  child:
                      hasImage
                          ? null
                          : Text(
                            worker['avatar'],
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 14,
                            ),
                          ),
                ),
              ),
              const SizedBox(width: 12),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  // Use 'fullName'
                  Text(
                    worker['fullName'],
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  Text(
                    worker['role'],
                    style: TextStyle(fontSize: 11, color: Colors.grey[600]),
                  ),
                ],
              ),
            ],
          ),
        ),
        DataCell(
          Text(
            worker['email'],
            style: TextStyle(fontSize: 13, color: Colors.grey[600]),
          ),
        ),
        DataCell(
          Text(
            worker['phone'],
            style: TextStyle(fontSize: 13, color: Colors.grey[600]),
          ),
        ),
        DataCell(
          _buildDataCellBadge(
            worker['totalComplaints'].toString(),
            const Color(0xFF2196F3),
          ),
        ),
        DataCell(
          _buildDataCellBadge(
            worker['solved'].toString(),
            const Color(0xFF4CAF50),
          ),
        ),
        DataCell(
          _buildDataCellBadge(
            worker['pending'].toString(),
            const Color(0xFFFF9800),
          ),
        ),
        DataCell(_buildStatusChip(worker['status'])),
        DataCell(
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconButton(
                icon: const Icon(Icons.visibility, size: 18),
                color: const Color(0xFF2196F3),
                onPressed: () => _showWorkerDetailsDialog(worker),
              ),
              IconButton(
                icon: const Icon(Icons.delete, size: 18),
                color: const Color(0xFFE53935),
                // Use 'fullName'
                onPressed:
                    () => _showDeleteConfirmation(
                      worker['fullName'],
                      worker['id'],
                      true,
                    ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildDataCellBadge(String value, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [color.withOpacity(0.15), color.withOpacity(0.05)],
        ),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Text(
        value,
        style: TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.bold,
          color: color,
        ),
      ),
    );
  }

  Widget _buildStatusChip(String status) {
    final statusKey =
        showCitizens
            ? status
            : (status == 'Active'
                ? 'Active'
                : status == 'Warning'
                ? 'WorkerWarning'
                : 'Suspended');

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: statusKey.bgColor,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: statusKey.dotColor.withOpacity(0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(
              color: statusKey.dotColor,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 6),
          Text(
            status,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: statusKey.textColor,
            ),
          ),
        ],
      ),
    );
  }

  // MODIFIED: Added image loading logic
  Widget _buildUserCard(Map<String, dynamic> user) {
    final String? profilePic = user['profilePic']; // CHANGED
    final bool hasImage =
        profilePic != null && profilePic.isNotEmpty; // CHANGED
    final Color avatarColor = user['avatarColor'] as Color;

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Colors.white, Colors.green.shade50.withOpacity(0.3)],
        ),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.green.withOpacity(0.08),
            blurRadius: 20,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Checkbox(
                value: selectedUsers.contains(user['id']),
                onChanged: (value) {
                  setState(() {
                    if (value!) {
                      selectedUsers.add(user['id']);
                    } else {
                      selectedUsers.remove(user['id']);
                    }
                  });
                },
                activeColor: const Color(0xFF4CAF50),
              ),
              Container(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient:
                      hasImage
                          ? null
                          : LinearGradient(
                            colors: [avatarColor, avatarColor.withOpacity(0.7)],
                          ),
                  boxShadow: [
                    BoxShadow(
                      color: avatarColor.withOpacity(0.4),
                      blurRadius: 12,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: CircleAvatar(
                  radius: 26,
                  backgroundColor: hasImage ? Colors.transparent : avatarColor,
                  // MODIFIED: Use NetworkImage or fallback to initials
                  backgroundImage:
                      hasImage ? NetworkImage(profilePic!) : null, // CHANGED
                  child:
                      hasImage
                          ? null
                          : Text(
                            user['avatar'],
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 20,
                            ),
                          ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Use 'fullName'
                    Text(
                      user['fullName'],
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      user['id'],
                      style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                    ),
                  ],
                ),
              ),
              _buildStatusChip(user['status']),
            ],
          ),
          const Divider(height: 24),
          _buildInfoItem('Email', user['email']),
          const SizedBox(height: 10),
          _buildInfoItem('Phone', user['phone']),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _buildInfoItem(
                  'Complaints',
                  user['complaints'].toString(),
                ),
              ),
              Expanded(
                child: _buildInfoItem(
                  'Verified',
                  user['verifiedComplaints'].toString(),
                ),
              ),
              Expanded(child: _buildInfoItem('Fake Rate', user['fakeRate'])),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              IconButton(
                icon: const Icon(Icons.visibility, size: 22),
                color: Colors.blue,
                onPressed: () => _showUserDetailsDialog(user),
              ),
              IconButton(
                icon: const Icon(Icons.warning, size: 22),
                color: Colors.orange,
                // Use 'fullName'
                onPressed:
                    () =>
                        _showWarningDialog(user['fullName'], user['id'], false),
              ),
              IconButton(
                icon: const Icon(Icons.delete, size: 22),
                color: Colors.red,
                // Use 'fullName'
                onPressed:
                    () => _showDeleteConfirmation(
                      user['fullName'],
                      user['id'],
                      false,
                    ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // MODIFIED: Added image loading logic
  Widget _buildWorkerCard(Map<String, dynamic> worker) {
    final String? profilePic = worker['profilePic']; // CHANGED
    final bool hasImage =
        profilePic != null && profilePic.isNotEmpty; // CHANGED
    final Color avatarColor = worker['avatarColor'] as Color;

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Colors.white, Colors.purple.shade50.withOpacity(0.3)],
        ),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.purple.withOpacity(0.1),
            blurRadius: 20,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () => _showWorkerDetailsDialog(worker),
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Checkbox(
                      value: selectedUsers.contains(worker['id']),
                      onChanged: (value) {
                        setState(() {
                          if (value!) {
                            selectedUsers.add(worker['id']);
                          } else {
                            selectedUsers.remove(worker['id']);
                          }
                        });
                      },
                      activeColor: const Color(0xFF9C27B0),
                    ),
                    Container(
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient:
                            hasImage
                                ? null
                                : LinearGradient(
                                  colors: [
                                    avatarColor,
                                    avatarColor.withOpacity(0.7),
                                  ],
                                ),
                        boxShadow: [
                          BoxShadow(
                            color: avatarColor.withOpacity(0.4),
                            blurRadius: 12,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: CircleAvatar(
                        radius: 28,
                        backgroundColor:
                            hasImage ? Colors.transparent : avatarColor,
                        // MODIFIED: Use NetworkImage or fallback to initials
                        backgroundImage:
                            hasImage
                                ? NetworkImage(profilePic!)
                                : null, // CHANGED
                        child:
                            hasImage
                                ? null
                                : Text(
                                  worker['avatar'],
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 20,
                                  ),
                                ),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Use 'fullName'
                          Text(
                            worker['fullName'],
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF212121),
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            worker['role'],
                            style: TextStyle(
                              fontSize: 13,
                              color: Colors.purple[700],
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          Text(
                            worker['id'],
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.grey[600],
                            ),
                          ),
                        ],
                      ),
                    ),
                    _buildStatusChip(worker['status']),
                  ],
                ),
                const Divider(height: 32),
                _buildWorkerInfoRow(Icons.email_outlined, worker['email']),
                const SizedBox(height: 12),
                _buildWorkerInfoRow(Icons.phone_outlined, worker['phone']),
                const SizedBox(height: 12),
                _buildWorkerInfoRow(Icons.location_on_outlined, worker['zone']),
                const SizedBox(height: 20),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [Colors.purple.shade50, Colors.blue.shade50],
                    ),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      _buildStatColumn(
                        'Total',
                        worker['totalComplaints'].toString(),
                        const Color(0xFF2196F3),
                      ),
                      _buildStatColumn(
                        'Solved',
                        worker['solved'].toString(),
                        const Color(0xFF4CAF50),
                      ),
                      _buildStatColumn(
                        'Pending',
                        worker['pending'].toString(),
                        const Color(0xFFFF9800),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    ElevatedButton.icon(
                      onPressed: () => _showWorkerDetailsDialog(worker),
                      icon: const Icon(Icons.visibility, size: 18),
                      label: const Text('Details'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF2196F3),
                        foregroundColor: Colors.white,
                        elevation: 0,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 20,
                          vertical: 12,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    IconButton(
                      icon: const Icon(Icons.delete, size: 22),
                      color: const Color(0xFFE53935),
                      // Use 'fullName'
                      onPressed:
                          () => _showDeleteConfirmation(
                            worker['fullName'],
                            worker['id'],
                            true,
                          ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
