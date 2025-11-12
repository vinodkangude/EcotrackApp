import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:ecotrack/model/worker_model.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../controller/select_worker_controller.dart';
import '../controller/notification_controller.dart';
import 'all_complaints_overview.dart'; // 🔥 IMPORT NOTIFICATION CONTROLLER

class AssignWorkerPage extends StatefulWidget {
  final VoidCallback navigateTo;
  final Complaint complaint;

  const AssignWorkerPage({
    super.key,
    required this.navigateTo,
    required this.complaint,
  });

  @override
  State<AssignWorkerPage> createState() => _AssignWorkerPageState();
}

class _AssignWorkerPageState extends State<AssignWorkerPage> {
  String? selectedAvailability;
  String? selectedZone;
  String? selectedExperience;
  String? selectedWorkload;

  // 🔥 NOTIFICATION CONTROLLER INSTANCE
  final NotificationController _notificationController =
      NotificationController();

  List<WorkerModel> get filteredWorkers {
    final workerController = Provider.of<SelectWorkerController>(
      context,
      listen: false,
    );
    var filtered = List<WorkerModel>.from(workerController.allWorkers);

    if (selectedZone != null && selectedZone != 'All Zones') {
      filtered = filtered.where((w) => w.assignedZone == selectedZone).toList();
    }

    if (selectedAvailability != null && selectedAvailability != 'All Workers') {
      filtered =
          filtered.where((w) => w.status == selectedAvailability).toList();
    }

    return filtered;
  }

  void _assignWorker(WorkerModel worker) {
    showDialog(
      context: context,
      builder:
          (context) => AlertDialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            title: Row(
              children: [
                Icon(
                  Icons.check_circle,
                  color: Colors.green.shade600,
                  size: 28,
                ),
                const SizedBox(width: 12),
                const Text('Confirm Assignment'),
              ],
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Assign ${worker.name} to complaint ${widget.complaint.id}?',
                  style: const TextStyle(fontSize: 15),
                ),
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.green.shade50,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.green.shade200),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        worker.name,
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 15,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        worker.jobRole,
                        style: TextStyle(
                          fontSize: 13,
                          color: Colors.grey.shade600,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Cancel'),
              ),
              ElevatedButton(
                onPressed: () async {
                  // Show loading indicator
                  showDialog(
                    context: context,
                    barrierDismissible: false,
                    builder:
                        (context) => const Center(
                          child: CircularProgressIndicator(color: Colors.green),
                        ),
                  );

                  try {
                    final firestore = FirebaseFirestore.instance;

                    // 1️⃣ Update Complaint in Firestore
                    await firestore
                        .collection('complaints')
                        .doc(widget.complaint.id)
                        .update({
                          'status': 'Assigned',
                          'assignedWorker': worker.name,
                          'workerEmail': worker.email,
                          'assignedAt': FieldValue.serverTimestamp(),
                        });

                    // 2️⃣ 🔥 Update Worker's Pending Count in Firestore
                    await firestore
                        .collection('workers')
                        .doc(worker.docId)
                        .update({
                          'pending': FieldValue.increment(
                            1,
                          ), // 🔥 Increment pending count
                          'total': FieldValue.increment(
                            1,
                          ), // Also increment total
                        });

                    // 3️⃣ Update Worker Model locally
                    final updatedWorker = WorkerModel(
                      docId: worker.docId,
                      name: worker.name,
                      jobRole: worker.jobRole,
                      shiftTiming: worker.shiftTiming,
                      profilePicUrl: worker.profilePicUrl,
                      accountActive: worker.accountActive,
                      totalComplaints: worker.totalComplaints + 1,
                      solvedComplaints: worker.solvedComplaints,
                      pendingComplaints:
                          worker.pendingComplaints + 1, // 🔥 Increment pending
                      assignedZone: worker.assignedZone,
                      email: worker.email,
                    );

                    await Provider.of<SelectWorkerController>(
                      context,
                      listen: false,
                    ).updateWorker(updatedWorker);

                    // 4️⃣ 🔥 CREATE NOTIFICATIONS FOR CITIZEN AND WORKER
                    String citizenEmail = widget.complaint.email ?? '';

                    if (citizenEmail.isNotEmpty) {
                      await _notificationController.createCitizenNotification(
                        citizenEmail: citizenEmail,
                        complaintId: widget.complaint.id ?? 'N/A',
                        workerName: worker.name,
                        status: 'Assigned',
                      );
                      print(
                        '✅ Citizen notification created for: $citizenEmail',
                      );
                    }

                    await _notificationController.createWorkerNotification(
                      workerEmail: worker.email,
                      complaintId: widget.complaint.id ?? 'N/A',
                      address:
                          widget.complaint.address ??
                          widget.complaint.area ??
                          'Unknown Location',
                      category:
                          widget.complaint.category ?? 'General Complaint',
                      status: 'Assigned',
                    );
                    print('✅ Worker notification created for: ${worker.email}');

                    // 5️⃣ Update Local State
                    widget.complaint.assignedWorker = worker.name;
                    widget.complaint.status = 'Assigned';

                    // Close loading dialog
                    Navigator.pop(context);

                    // Close assignment dialog
                    Navigator.pop(context);

                    // Navigate back
                    widget.navigateTo();

                    // Show success message
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          '✅ ${worker.name} assigned successfully!\n'
                          '📧 Notifications sent to citizen and worker.',
                        ),
                        backgroundColor: Colors.green,
                        behavior: SnackBarBehavior.floating,
                        duration: const Duration(seconds: 4),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                    );
                  } catch (e) {
                    // Close loading dialog
                    Navigator.pop(context);

                    // Close assignment dialog
                    Navigator.pop(context);

                    // Show error message
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          '❌ Assignment Failed: $e\n'
                          'Please try again or contact support.',
                        ),
                        backgroundColor: Colors.red,
                        behavior: SnackBarBehavior.floating,
                        duration: const Duration(seconds: 5),
                      ),
                    );
                    print('❌ Error in _assignWorker: $e');
                  }
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.green,
                  foregroundColor: Colors.white,
                ),
                child: const Text('Confirm Assignment'),
              ),
            ],
          ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isMobile = MediaQuery.of(context).size.width <= 768;
    final isTablet =
        MediaQuery.of(context).size.width > 768 &&
        MediaQuery.of(context).size.width <= 1200;

    return Scaffold(
      backgroundColor: const Color(0xFFE8F5E9),
      body: SingleChildScrollView(
        child: Padding(
          padding: EdgeInsets.all(isMobile ? 16 : 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildHeader(isMobile),
              const SizedBox(height: 24),
              _buildComplaintCard(isMobile),
              const SizedBox(height: 24),
              _buildFilterSection(isMobile, isTablet),
              const SizedBox(height: 24),
              _buildWorkersList(isMobile, isTablet),
              const SizedBox(height: 24),
              Center(
                child: TextButton.icon(
                  onPressed: () => setState(() {}),
                  icon: const Icon(Icons.refresh),
                  label: const Text('Load More Workers'),
                  style: TextButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 24,
                      vertical: 12,
                    ),
                    backgroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(bool isMobile) {
    return Container(
      padding: EdgeInsets.all(isMobile ? 20 : 32),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [Colors.green.shade700, Colors.green.shade500],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.green.withOpacity(0.3),
            blurRadius: 15,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Select Worker for Assignment',
            style: TextStyle(
              fontSize: 26,
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Choose an available worker to handle the complaint',
            style: TextStyle(
              fontSize: 14,
              color: Colors.white.withOpacity(0.9),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildComplaintCard(bool isMobile) {
    return Container(
      padding: const EdgeInsets.all(20),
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
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [Colors.orange.shade400, Colors.orange.shade600],
                  ),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.warning_amber_rounded,
                  color: Colors.white,
                  size: 24,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.complaint.category ?? 'Illegal Waste Dumping',
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Complaint ID: ${widget.complaint.id ?? '#ECO-2024-1247'}',
                      style: TextStyle(
                        fontSize: 13,
                        color: Colors.grey.shade600,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: Colors.orange.shade100,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  'Pending Assignment',
                  style: TextStyle(
                    color: Colors.orange.shade700,
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Divider(color: Colors.grey.shade200),
          const SizedBox(height: 16),
          isMobile
              ? Column(
                children: [
                  _buildInfoItem(
                    Icons.location_on,
                    'Location',
                    widget.complaint.address ??
                        widget.complaint.area ??
                        'Central Park, Zone A',
                    Colors.red,
                  ),
                  const SizedBox(height: 12),
                  _buildInfoItem(
                    Icons.priority_high,
                    'Priority',
                    widget.complaint.severity ?? 'High',
                    Colors.red,
                  ),
                  const SizedBox(height: 12),
                  _buildInfoItem(
                    Icons.access_time,
                    'Submitted',
                    widget.complaint.dateText ?? '2 hours ago',
                    Colors.blue,
                  ),
                ],
              )
              : Row(
                children: [
                  Expanded(
                    child: _buildInfoItem(
                      Icons.location_on,
                      'Location',
                      widget.complaint.address ??
                          widget.complaint.area ??
                          'Central Park, Zone A',
                      Colors.red,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: _buildInfoItem(
                      Icons.priority_high,
                      'Priority',
                      widget.complaint.severity ?? 'High',
                      Colors.red,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: _buildInfoItem(
                      Icons.access_time,
                      'Submitted',
                      widget.complaint.dateText ?? '2 hours ago',
                      Colors.blue,
                    ),
                  ),
                ],
              ),
        ],
      ),
    );
  }

  Widget _buildInfoItem(
    IconData icon,
    String label,
    String value,
    Color color,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, size: 16, color: color),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Text(
          value,
          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
        ),
      ],
    );
  }

  Widget _buildFilterSection(bool isMobile, bool isTablet) {
    return Container(
      padding: EdgeInsets.all(isMobile ? 16 : 20),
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
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Filter Workers',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              Text(
                '${filteredWorkers.length} workers found',
                style: TextStyle(fontSize: 13, color: Colors.grey.shade600),
              ),
            ],
          ),
          const SizedBox(height: 16),
          isMobile
              ? Column(
                children: [
                  _buildFilterDropdown(
                    'Availability',
                    selectedAvailability,
                    ['All Workers', 'Available', 'Busy', 'On Break'],
                    (val) => setState(() => selectedAvailability = val),
                  ),
                  const SizedBox(height: 12),
                  _buildFilterDropdown(
                    'Location Zone',
                    selectedZone,
                    ['All Zones', 'Zone A', 'Zone B', 'Zone C', 'Zone D'],
                    (val) => setState(() => selectedZone = val),
                  ),
                ],
              )
              : Wrap(
                spacing: 16,
                runSpacing: 16,
                children: [
                  SizedBox(
                    width: isTablet ? 200 : 220,
                    child: _buildFilterDropdown(
                      'Availability',
                      selectedAvailability,
                      ['All Workers', 'Available', 'Busy', 'On Break'],
                      (val) => setState(() => selectedAvailability = val),
                    ),
                  ),
                  SizedBox(
                    width: isTablet ? 200 : 220,
                    child: _buildFilterDropdown(
                      'Location Zone',
                      selectedZone,
                      ['All Zones', 'Zone A', 'Zone B', 'Zone C', 'Zone D'],
                      (val) => setState(() => selectedZone = val),
                    ),
                  ),
                ],
              ),
        ],
      ),
    );
  }

  Widget _buildFilterDropdown(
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
              hint: Text(items[0]),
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
              icon: const Icon(Icons.keyboard_arrow_down),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildWorkersList(bool isMobile, bool isTablet) {
    return Consumer<SelectWorkerController>(
      builder: (context, workerController, child) {
        if (workerController.isLoading) {
          return const Center(
            child: Padding(
              padding: EdgeInsets.all(32.0),
              child: CircularProgressIndicator(color: Colors.green),
            ),
          );
        }

        final workers = filteredWorkers;

        if (workers.isEmpty) {
          return const Center(
            child: Padding(
              padding: EdgeInsets.all(32.0),
              child: Text(
                'No workers found matching the filters.',
                style: TextStyle(fontSize: 16, color: Colors.grey),
              ),
            ),
          );
        }

        if (isMobile) {
          return Column(
            children:
                workers.map((worker) => _buildWorkerCard(worker)).toList(),
          );
        }

        return Wrap(
          spacing: 16,
          runSpacing: 16,
          children: workers.map((worker) => _buildWorkerCard(worker)).toList(),
        );
      },
    );
  }

  Widget _buildWorkerCard(WorkerModel worker) {
    final isMobile = MediaQuery.of(context).size.width <= 768;
    final isAvailable = worker.status == 'Available';
    final isOverloaded = worker.status == 'Overloaded';
    final Color statusColor = worker.statusColor;

    return Container(
      width: isMobile ? double.infinity : 380,
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [Colors.white, Colors.grey.shade50],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: statusColor, width: 2),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.06),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 28,
                backgroundColor: worker.avatarColor,
                backgroundImage: NetworkImage(worker.profilePicUrl),
                onBackgroundImageError:
                    (exception, stackTrace) => const Text(
                      'Error',
                      style: TextStyle(color: Colors.red),
                    ),
                child:
                    worker.profilePicUrl == 'https://via.placeholder.com/150'
                        ? Text(
                          worker.avatar,
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                          ),
                        )
                        : null,
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      worker.name,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      worker.jobRole,
                      style: TextStyle(
                        fontSize: 13,
                        color: Colors.grey.shade600,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: statusColor.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: statusColor.withOpacity(0.3)),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: statusColor,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      worker.status,
                      style: TextStyle(
                        color: statusColor,
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Divider(color: Colors.grey.shade200),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _buildWorkerInfo(
                  'Pending Cases', // 🔥 Changed from "Current Workload"
                  '${worker.pendingComplaints} cases',
                ),
              ),
              Expanded(
                child: _buildWorkerInfo('Assigned Zone', worker.assignedZone),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _buildWorkerInfo('Shift Timing', worker.shiftTiming),
              ),
              Expanded(
                child: _buildWorkerInfo(
                  'Solved (Lifetime)',
                  '${worker.solvedComplaints} cases',
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: isAvailable ? () => _assignWorker(worker) : null,
              style: ElevatedButton.styleFrom(
                backgroundColor:
                    isAvailable
                        ? Colors.green.shade600
                        : (isOverloaded
                            ? Colors.red.shade300
                            : Colors.orange.shade300),
                foregroundColor: Colors.white,
                disabledBackgroundColor: Colors.grey.shade300,
                disabledForegroundColor: Colors.grey.shade600,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
                elevation: isAvailable ? 2 : 0,
              ),
              child: Text(
                isAvailable ? 'Assign' : worker.status,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildWorkerInfo(String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(fontSize: 11, color: Colors.grey.shade600),
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
        ),
      ],
    );
  }
}
