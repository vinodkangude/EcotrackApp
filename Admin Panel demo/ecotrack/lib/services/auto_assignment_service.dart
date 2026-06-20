import 'dart:math';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

class AutoAssignmentService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // ── Complaint Type → Worker Type Mapping ──────────────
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

  // ── Haversine Distance Formula (km मध्ये) ─────────────
  double _calculateDistance(
    double lat1,
    double lon1,
    double lat2,
    double lon2,
  ) {
    const double R = 6371.0; // Earth radius km
    final double dLat = _toRad(lat2 - lat1);
    final double dLon = _toRad(lon2 - lon1);
    final double a =
        sin(dLat / 2) * sin(dLat / 2) +
        cos(_toRad(lat1)) * cos(_toRad(lat2)) * sin(dLon / 2) * sin(dLon / 2);
    final double c = 2 * atan2(sqrt(a), sqrt(1 - a));
    return R * c;
  }

  double _toRad(double deg) => deg * (pi / 180);

  // ── Main Auto Assign Function ──────────────────────────
  Future<AutoAssignResult> assignWorker({
    required String complaintId,
    required String complaintCategory,
    required String complaintLocation, // "18.5204, 73.8567"
    required String complaintTitle,
    required String complaintDescription,
  }) async {
    try {
      // Step 1: Complaint location parse करा
      final parts = complaintLocation.split(',');
      if (parts.length != 2) {
        return AutoAssignResult.failed('Invalid complaint location format');
      }

      final double complaintLat = double.parse(parts[0].trim());
      final double complaintLon = double.parse(parts[1].trim());

      // Step 2: Worker type determine करा
      final String workerType =
          _categoryToWorkerType[complaintCategory] ?? 'Municipal Worker';

      debugPrint(
        '🎯 Looking for: $workerType near ($complaintLat, $complaintLon)',
      );

      // Step 3: Available workers fetch करा (type match)
      final QuerySnapshot workersSnapshot =
          await _firestore
              .collection('workers')
              .where('isAvailable', isEqualTo: true)
              .where('jobRole', isEqualTo: workerType)
              .where('accountActive', isEqualTo: true)
              .get();

      if (workersSnapshot.docs.isEmpty) {
        debugPrint('⚠️ No available $workerType workers found');

        // ✅ Fallback — कोणत्याही type चा available worker शोधा
        final QuerySnapshot fallbackSnapshot =
            await _firestore
                .collection('workers')
                .where('isAvailable', isEqualTo: true)
                .where('accountActive', isEqualTo: true)
                .get();

        if (fallbackSnapshot.docs.isEmpty) {
          return AutoAssignResult.failed(
            'No available workers found. Complaint saved as Pending.',
          );
        }

        return await _findNearestAndAssign(
          docs: fallbackSnapshot.docs,
          complaintId: complaintId,
          complaintLat: complaintLat,
          complaintLon: complaintLon,
          complaintTitle: complaintTitle,
          complaintDescription: complaintDescription,
          workerType: workerType,
          isFallback: true,
        );
      }

      return await _findNearestAndAssign(
        docs: workersSnapshot.docs,
        complaintId: complaintId,
        complaintLat: complaintLat,
        complaintLon: complaintLon,
        complaintTitle: complaintTitle,
        complaintDescription: complaintDescription,
        workerType: workerType,
        isFallback: false,
      );
    } catch (e) {
      debugPrint('❌ Auto assignment error: $e');
      return AutoAssignResult.failed('Assignment error: ${e.toString()}');
    }
  }

  // ── Nearest Worker शोधा आणि Assign करा ────────────────
  Future<AutoAssignResult> _findNearestAndAssign({
    required List<QueryDocumentSnapshot> docs,
    required String complaintId,
    required double complaintLat,
    required double complaintLon,
    required String complaintTitle,
    required String complaintDescription,
    required String workerType,
    required bool isFallback,
  }) async {
    // ✅ सर्व workers चे distances calculate करा — sorted list तयार करा
    List<Map<String, dynamic>> workerDistances = [];

    for (final doc in docs) {
      final data = doc.data() as Map<String, dynamic>;

      final dynamic lat = data['latitude'];
      final dynamic lon = data['longitude'];

      if (lat == null || lon == null) continue;

      final double workerLat = (lat as num).toDouble();
      final double workerLon = (lon as num).toDouble();

      final double distance = _calculateDistance(
        complaintLat,
        complaintLon,
        workerLat,
        workerLon,
      );

      // ✅ Worker चे pending tasks count करा
      final int pendingTasks = (data['pending'] as num?)?.toInt() ?? 0;

      workerDistances.add({
        'email': data['email'] as String? ?? '',
        'name': data['fullName'] as String? ?? '',
        'distance': distance,
        'pending': pendingTasks,
      });

      debugPrint(
        '📍 Worker: ${data['fullName']} — '
        'Distance: ${distance.toStringAsFixed(2)} km — '
        'Pending: $pendingTasks tasks',
      );
    }

    if (workerDistances.isEmpty) {
      return AutoAssignResult.failed(
        'Workers available but location not updated. Try again later.',
      );
    }

    // ✅ Distance ने sort करा
    workerDistances.sort(
      (a, b) => (a['distance'] as double).compareTo(b['distance'] as double),
    );

    // ✅ Nearest worker शोधा जो busy नाही (pending < 1)
    Map<String, dynamic>? selectedWorker;

    for (final worker in workerDistances) {
      final int pending = worker['pending'] as int;

      if (pending < 1) {
        // ✅ हा worker free आहे — assign करा
        selectedWorker = worker;
        debugPrint(
          '✅ Selected free worker: ${worker['name']} (${worker['distance'].toStringAsFixed(2)} km)',
        );
        break;
      } else {
        debugPrint(
          '⏭️ Worker ${worker['name']} busy ($pending pending) — skipping',
        );
      }
    }

    // ✅ सगळे workers busy असतील तर nearest ला assign करा
    if (selectedWorker == null) {
      selectedWorker = workerDistances.first;
      debugPrint(
        '⚠️ All workers busy — assigning to nearest: ${selectedWorker['name']}',
      );
    }

    final String nearestWorkerEmail = selectedWorker['email'];
    final String nearestWorkerName = selectedWorker['name'];
    final double minDistance = selectedWorker['distance'];

    // Step 5: Complaint update
    final String now = DateTime.now().toIso8601String();
    await _firestore.collection('complaints').doc(complaintId).update({
      'assignedWorker': nearestWorkerEmail,
      'workerEmail': nearestWorkerEmail,
      'assignedWorkerName': nearestWorkerName,
      'status': 'Assigned',
      'assignedAt': now,
      'distanceKm': minDistance.toStringAsFixed(2),
      'autoAssigned': true,
    });

    // Step 6: Worker stats update
    await _firestore.collection('workers').doc(nearestWorkerEmail).update({
      'total': FieldValue.increment(1),
      'pending': FieldValue.increment(1),
    });

    // Step 7: Worker ला notification
    await _firestore.collection('notifications').add({
      'userId': nearestWorkerEmail,
      'title': 'New Task Assigned! 🎯',
      'description': '$complaintTitle — assigned to you.',
      'status': 'Assigned',
      'isUnread': true,
      'complaintId': complaintId,
      'timestamp': FieldValue.serverTimestamp(),
    });

    // Step 8: Citizen ला notification
    final complaintDoc =
        await _firestore.collection('complaints').doc(complaintId).get();

    final String citizenEmail = complaintDoc.data()?['email'] ?? '';
    if (citizenEmail.isNotEmpty) {
      await _firestore.collection('notifications').add({
        'userId': citizenEmail,
        'title': 'Complaint Assigned! ✅',
        'description':
            'Your complaint "$complaintTitle" has been assigned to $nearestWorkerName.',
        'status': 'Assigned',
        'isUnread': true,
        'complaintId': complaintId,
        'workerName': nearestWorkerName,
        'timestamp': FieldValue.serverTimestamp(),
      });
    }

    debugPrint(
      '✅ Assigned to: $nearestWorkerName '
      '(${minDistance.toStringAsFixed(2)} km away)',
    );

    return AutoAssignResult.success(
      workerEmail: nearestWorkerEmail,
      workerName: nearestWorkerName,
      distanceKm: minDistance,
      isFallback: isFallback,
    );
  }
}

// ── Result Model ───────────────────────────────────────────
class AutoAssignResult {
  final bool success;
  final String? workerEmail;
  final String? workerName;
  final double? distanceKm;
  final String? errorMessage;
  final bool isFallback;

  AutoAssignResult._({
    required this.success,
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
      workerEmail: workerEmail,
      workerName: workerName,
      distanceKm: distanceKm,
      isFallback: isFallback,
    );
  }

  factory AutoAssignResult.failed(String message) {
    return AutoAssignResult._(success: false, errorMessage: message);
  }
}
