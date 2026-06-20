import 'dart:math' hide log;
import 'dart:developer';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

class AutoAssignmentService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  static const Map<String, String> _categoryToWorkerType = {
    '🗑 Garbage Collection': 'Waste Collector',
    '💧 Water Leakage': 'Plumber',
    '🚧 Road Damage': 'Road Repair Worker',
    '💡 Street Light': 'Electrician',
    '🌳 Tree Fall': 'Municipal Worker',
    '📝 Others': 'Municipal Worker',
    '💨 Air Pollution': 'Municipal Worker',
    '🔊 Noise Pollution': 'Municipal Worker',
  };

  double _calculateDistance(
    double lat1,
    double lon1,
    double lat2,
    double lon2,
  ) {
    const double R = 6371.0;
    final double dLat = _toRad(lat2 - lat1);
    final double dLon = _toRad(lon2 - lon1);
    final double a =
        sin(dLat / 2) * sin(dLat / 2) +
        cos(_toRad(lat1)) * cos(_toRad(lat2)) * sin(dLon / 2) * sin(dLon / 2);
    final double c = 2 * atan2(sqrt(a), sqrt(1 - a));
    return R * c;
  }

  double _toRad(double deg) => deg * (pi / 180);

  // ✅ MAIN FUNCTION — Complaint save करा, नंतर assign करायचा प्रयत्न करा
  Future<AutoAssignResult> assignWorker({
    required String complaintId,
    required String complaintCategory,
    required String complaintLocation,
    required String complaintTitle,
    required String complaintDescription,
  }) async {
    try {
      final parts = complaintLocation.split(',');
      if (parts.length != 2) {
        // ✅ Location format चुकीचा असला तरी complaint Pending राहील
        return AutoAssignResult.pending('Invalid location format');
      }

      final double complaintLat = double.parse(parts[0].trim());
      final double complaintLon = double.parse(parts[1].trim());

      final String workerType =
          _categoryToWorkerType[complaintCategory] ?? 'Municipal Worker';

      log('🎯 Looking for: $workerType near ($complaintLat, $complaintLon)');

      // ✅ Step 1: Type match + available + location असलेले workers शोधा
      final QuerySnapshot workersSnapshot =
          await _firestore
              .collection('workers')
              .where('isAvailable', isEqualTo: true)
              .where('jobRole', isEqualTo: workerType)
              .where('accountActive', isEqualTo: true)
              .get();

      // ✅ Step 2: Workers नसतील तर Pending ठेवा — block करू नका
      if (workersSnapshot.docs.isEmpty) {
        log('⚠️ No available $workerType workers — complaint saved as Pending');
        await _firestore.collection('complaints').doc(complaintId).update({
          'status': 'Pending',
          'assignedWorker': 'Unassigned',
        });
        return AutoAssignResult.pending(
          'No available workers right now. Your complaint is saved and will be assigned automatically when a worker becomes available.',
        );
      }

      // ✅ Step 3: Location असलेले workers filter करा + distance calculate करा
      List<Map<String, dynamic>> workerDistances = [];

      for (final doc in workersSnapshot.docs) {
        final data = doc.data() as Map<String, dynamic>;
        final dynamic lat = data['latitude'];
        final dynamic lon = data['longitude'];

        if (lat == null || lon == null) {
          log('⚠️ Worker ${data['fullName']} has no location — skipping');
          continue;
        }

        final double workerLat = (lat as num).toDouble();
        final double workerLon = (lon as num).toDouble();
        final double distance = _calculateDistance(
          complaintLat,
          complaintLon,
          workerLat,
          workerLon,
        );
        final int pendingTasks = (data['pending'] as num?)?.toInt() ?? 0;

        workerDistances.add({
          'email': data['email'] as String? ?? '',
          'name': data['fullName'] as String? ?? '',
          'distance': distance,
          'pending': pendingTasks,
        });

        log(
          '📍 Worker: ${data['fullName']} — '
          'Distance: ${distance.toStringAsFixed(2)} km — '
          'Pending: $pendingTasks tasks',
        );
      }

      // ✅ Step 4: Location नसलेले सगळे workers असतील तर Pending ठेवा
      if (workerDistances.isEmpty) {
        log('⚠️ Workers available but no location data — saving as Pending');
        await _firestore.collection('complaints').doc(complaintId).update({
          'status': 'Pending',
          'assignedWorker': 'Unassigned',
        });
        return AutoAssignResult.pending(
          'Workers are online but location not updated yet. Will be assigned soon.',
        );
      }

      // ✅ Step 5: Distance ने sort करा
      workerDistances.sort(
        (a, b) => (a['distance'] as double).compareTo(b['distance'] as double),
      );

      // ✅ Step 6: Free worker शोधा (pending < 1)
      Map<String, dynamic>? selectedWorker;

      for (final worker in workerDistances) {
        final int pending = worker['pending'] as int;
        if (pending < 1) {
          selectedWorker = worker;
          log(
            '✅ Selected FREE worker: ${worker['name']} '
            '(${(worker['distance'] as double).toStringAsFixed(2)} km, '
            '$pending pending tasks)',
          );
          break;
        } else {
          log('⏭️ Worker ${worker['name']} BUSY ($pending pending) — skipping');
        }
      }

      // ✅ Step 7: सगळे busy असतील तर Pending ठेवा
      if (selectedWorker == null) {
        log(
          '⚠️ All workers busy — saving complaint as Pending for later assignment',
        );
        await _firestore.collection('complaints').doc(complaintId).update({
          'status': 'Pending',
          'assignedWorker': 'Unassigned',
        });
        return AutoAssignResult.pending(
          'All workers are currently busy. Your complaint is saved and will be assigned when a worker becomes free.',
        );
      }

      // ✅ Step 8: Assign करा
      return await _assignToWorker(
        complaintId: complaintId,
        complaintTitle: complaintTitle,
        workerEmail: selectedWorker['email'],
        workerName: selectedWorker['name'],
        distanceKm: selectedWorker['distance'],
        isFallback: false,
      );
    } catch (e) {
      log('❌ Auto assignment error: $e');
      // ✅ Error आली तरी complaint Pending राहील — block होणार नाही
      return AutoAssignResult.pending(
        'Assignment error — complaint saved as Pending',
      );
    }
  }

  // ✅ Pending complaints assign करणारा function
  Future<void> assignPendingComplaints(String workerEmail) async {
    try {
      log('🔍 Checking pending complaints for assignment...');

      // Worker चा jobRole मिळवा
      final workerDoc =
          await _firestore.collection('workers').doc(workerEmail).get();

      if (!workerDoc.exists) return;

      final workerData = workerDoc.data() as Map<String, dynamic>;
      final String jobRole = workerData['jobRole'] ?? '';
      final double? workerLat = (workerData['latitude'] as num?)?.toDouble();
      final double? workerLon = (workerData['longitude'] as num?)?.toDouble();

      if (workerLat == null || workerLon == null) {
        log('⚠️ Worker location not available yet');
        return;
      }

      // ✅ Job Role → Category mapping (reverse)
      final Map<String, List<String>> workerTypeToCategories = {
        'Waste Collector': ['🗑 Garbage Collection'],
        'Plumber': ['💧 Water Leakage'],
        'Road Repair Worker': ['🚧 Road Damage'],
        'Electrician': ['💡 Street Light'],
        'Municipal Worker': [
          '🌳 Tree Fall',
          '📝 Others',
          '💨 Air Pollution',
          '🔊 Noise Pollution',
        ],
      };

      final List<String> matchingCategories =
          workerTypeToCategories[jobRole] ?? [];

      if (matchingCategories.isEmpty) {
        log('⚠️ No matching categories for jobRole: $jobRole');
        return;
      }

      // ✅ Pending + Unassigned complaints शोधा
      final QuerySnapshot pendingComplaints =
          await _firestore
              .collection('complaints')
              .where('status', isEqualTo: 'Pending')
              .where('assignedWorker', isEqualTo: 'Unassigned')
              .get();

      if (pendingComplaints.docs.isEmpty) {
        log('✅ No pending complaints found');
        return;
      }

      log('📋 Found ${pendingComplaints.docs.length} pending complaints');

      // ✅ Category match असलेल्या complaints filter करा
      final matchingComplaints =
          pendingComplaints.docs.where((doc) {
            final data = doc.data() as Map<String, dynamic>;
            final String category = data['category'] ?? '';
            return matchingCategories.contains(category);
          }).toList();

      if (matchingComplaints.isEmpty) {
        log('✅ No matching pending complaints for $jobRole');
        return;
      }

      log(
        '🎯 Found ${matchingComplaints.length} matching complaints for $jobRole',
      );

      // ✅ Worker चे current pending tasks check करा
      final int currentPending = (workerData['pending'] as num?)?.toInt() ?? 0;

      if (currentPending >= 1) {
        log('⚠️ Worker already has $currentPending pending tasks — skipping');
        return;
      }

      // ✅ Nearest pending complaint शोधा
      Map<String, dynamic>? nearestComplaint;
      double minDistance = double.infinity;
      String? nearestComplaintId;

      for (final doc in matchingComplaints) {
        final data = doc.data() as Map<String, dynamic>;
        final String location = data['location'] ?? '';

        if (location.isEmpty) continue;

        final parts = location.split(',');
        if (parts.length != 2) continue;

        try {
          final double complaintLat = double.parse(parts[0].trim());
          final double complaintLon = double.parse(parts[1].trim());

          final double distance = _calculateDistance(
            workerLat,
            workerLon,
            complaintLat,
            complaintLon,
          );

          log(
            '📍 Complaint: ${data['title']} — Distance: ${distance.toStringAsFixed(2)} km',
          );

          if (distance < minDistance) {
            minDistance = distance;
            nearestComplaint = data;
            nearestComplaintId = doc.id;
          }
        } catch (e) {
          log('⚠️ Error parsing location: $e');
          continue;
        }
      }

      if (nearestComplaintId == null || nearestComplaint == null) {
        log('⚠️ No complaint with valid location found');
        return;
      }

      // ✅ Worker ला assign करा
      log('✅ Assigning nearest complaint to $workerEmail');

      await _assignToWorker(
        complaintId: nearestComplaintId,
        complaintTitle: nearestComplaint['title'] ?? 'Complaint',
        workerEmail: workerEmail,
        workerName: workerData['fullName'] ?? 'Worker',
        distanceKm: minDistance,
        isFallback: false,
      );

      log('🎉 Pending complaint assigned to $workerEmail successfully!');
    } catch (e) {
      log('❌ Error assigning pending complaints: $e');
    }
  }

  // ✅ Worker ला assign करणारा function
  Future<AutoAssignResult> _assignToWorker({
    required String complaintId,
    required String complaintTitle,
    required String workerEmail,
    required String workerName,
    required double distanceKm,
    required bool isFallback,
  }) async {
    final String now = DateTime.now().toIso8601String();

    // Complaint update
    await _firestore.collection('complaints').doc(complaintId).update({
      'assignedWorker': workerEmail,
      'workerEmail': workerEmail,
      'assignedWorkerName': workerName,
      'status': 'Assigned',
      'assignedAt': now,
      'distanceKm': distanceKm.toStringAsFixed(2),
      'autoAssigned': true,
    });

    // Worker stats update
    await _firestore.collection('workers').doc(workerEmail).update({
      'total': FieldValue.increment(1),
      'pending': FieldValue.increment(1),
    });

    // Worker notification
    await _firestore.collection('notifications').add({
      'userId': workerEmail,
      'title': 'New Task Assigned! 🎯',
      'description': '$complaintTitle — assigned to you.',
      'status': 'Assigned',
      'isUnread': true,
      'complaintId': complaintId,
      'timestamp': FieldValue.serverTimestamp(),
    });

    // Citizen notification
    final complaintDoc =
        await _firestore.collection('complaints').doc(complaintId).get();

    final String citizenEmail = complaintDoc.data()?['email'] ?? '';
    if (citizenEmail.isNotEmpty) {
      await _firestore.collection('notifications').add({
        'userId': citizenEmail,
        'title': 'Complaint Assigned! ✅',
        'description':
            'Your complaint "$complaintTitle" has been assigned to $workerName.',
        'status': 'Assigned',
        'isUnread': true,
        'complaintId': complaintId,
        'workerName': workerName,
        'timestamp': FieldValue.serverTimestamp(),
      });
    }

    log('✅ Assigned to: $workerName (${distanceKm.toStringAsFixed(2)} km)');

    return AutoAssignResult.success(
      workerEmail: workerEmail,
      workerName: workerName,
      distanceKm: distanceKm,
      isFallback: isFallback,
    );
  }
}

class AutoAssignResult {
  final bool success;
  final bool isPending; // ✅ नवीन
  final String? workerEmail;
  final String? workerName;
  final double? distanceKm;
  final String? errorMessage;
  final bool isFallback;

  AutoAssignResult._({
    required this.success,
    this.isPending = false, // ✅ नवीन
    this.workerEmail,
    this.workerName,
    this.distanceKm,
    this.errorMessage,
    this.isFallback = false,
  });

  factory AutoAssignResult.success({
    required String workerEmail,
    required String workerName,
    required double distanceKm,
    bool isFallback = false,
  }) {
    return AutoAssignResult._(
      success: true,
      isPending: false,
      workerEmail: workerEmail,
      workerName: workerName,
      distanceKm: distanceKm,
      isFallback: isFallback,
    );
  }

  // ✅ नवीन — Pending state
  factory AutoAssignResult.pending(String message) {
    return AutoAssignResult._(
      success: false,
      isPending: true,
      errorMessage: message,
    );
  }

  factory AutoAssignResult.failed(String message) {
    return AutoAssignResult._(
      success: false,
      isPending: false,
      errorMessage: message,
    );
  }
}
