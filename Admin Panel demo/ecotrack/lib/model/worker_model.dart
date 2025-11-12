// lib/model/worker_model.dart
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

class WorkerModel {
  final String docId;
  final String name;
  final String jobRole;
  final String shiftTiming;
  final String profilePicUrl;
  final bool accountActive;
  final int totalComplaints; // Total lifetime complaints
  final int solvedComplaints; // Solved complaints
  final int pendingComplaints; // 🔥 NEW: Currently pending/assigned complaints
  final String assignedZone;
  final String email;

  // Static/Placeholder data (to mimic avatar functionality)
  String get avatar {
    List<String> parts = name.split(' ');
    if (parts.length >= 2) {
      return parts[0][0] + parts[1][0];
    }
    return name.substring(0, 1);
  }

  Color get avatarColor {
    final int hash = name.hashCode;
    final List<Color> colors = [
      Colors.purple,
      Colors.blue,
      Colors.teal,
      Colors.indigo,
    ];
    return colors[hash % colors.length];
  }

  // 🔥 UPDATED: Status now based on pendingComplaints
  String get status {
    if (!accountActive) {
      return 'On Break';
    }
    if (pendingComplaints >= 3) {
      return 'Overloaded'; // Only overloaded if 3+ pending complaints
    }
    return 'Available';
  }

  Color get statusColor {
    switch (status) {
      case 'Available':
        return Colors.green;
      case 'Overloaded':
        return Colors.red;
      case 'On Break':
        return Colors.orange;
      default:
        return Colors.grey;
    }
  }

  WorkerModel({
    required this.docId,
    required this.name,
    required this.jobRole,
    required this.shiftTiming,
    required this.profilePicUrl,
    required this.accountActive,
    required this.totalComplaints,
    required this.solvedComplaints,
    required this.pendingComplaints, // 🔥 NEW FIELD
    required this.assignedZone,
    required this.email,
  });

  factory WorkerModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;

    // Handle 'total' field
    int total = 0;
    final dynamic totalValue = data['total'];
    if (totalValue is int) {
      total = totalValue;
    } else if (totalValue is String) {
      total = int.tryParse(totalValue) ?? 0;
    }

    // Handle 'solve' field
    int solved = 0;
    final dynamic solvedValue = data['solve'];
    if (solvedValue is int) {
      solved = solvedValue;
    } else if (solvedValue is String) {
      solved = int.tryParse(solvedValue) ?? 0;
    }

    // 🔥 Handle 'pending' field
    int pending = 0;
    final dynamic pendingValue = data['pending'];
    if (pendingValue is int) {
      pending = pendingValue;
    } else if (pendingValue is String) {
      pending = int.tryParse(pendingValue) ?? 0;
    }

    return WorkerModel(
      docId: doc.id,
      name: data['fullName'] ?? data['name'] ?? 'Worker Name',
      jobRole: data['jobRole'] ?? 'Field Worker',
      shiftTiming: data['shiftTiming'] ?? 'N/A',
      profilePicUrl:
          data['workerPhotoUrl'] ??
          data['profilePic'] ??
          'https://via.placeholder.com/150',
      accountActive: data['accountActive'] ?? false,
      totalComplaints: total,
      solvedComplaints: solved,
      pendingComplaints: pending, // 🔥 NEW
      assignedZone: data['assignedZone'] ?? 'Unknown Zone',
      email: data['email'] ?? doc.id,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'jobRole': jobRole,
      'shiftTiming': shiftTiming,
      'workerPhotoUrl': profilePicUrl,
      'accountActive': accountActive,
      'total': totalComplaints,
      'solve': solvedComplaints,
      'pending': pendingComplaints, // 🔥 NEW
      'assignedZone': assignedZone,
      'email': email,
    };
  }
}
