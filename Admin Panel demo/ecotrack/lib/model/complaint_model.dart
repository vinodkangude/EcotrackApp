// lib/model/complaint_model.dart

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

class ComplaintModel {
  final String docId; // Firestore Document ID
  final String complaintId; // e.g., #ECO-001
  final String name;
  final String category;
  final String area;
  String status;
  String assignedWorker;
  final DateTime date; // Non-nullable field (must be present in Firestore)
  final String severity;
  final String description;
  final String location;
  final String imageUrl;
  DateTime? assignedAt; // Nullable field (May be null in Firestore)

  // UI Helper: Status Color
  Color get statusColor {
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

  // UI Helper: Date Text
  String get dateText => DateFormat('MMM dd, yyyy').format(date);

  // UI Helper: Severity Colors
  Color get severityColor {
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

  Color get severityTextColor {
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

  // UI Helper: Avatar Initials
  String get avatar {
    List<String> parts = name.split(' ');
    if (parts.length >= 2) {
      return parts[0][0] + parts[1][0];
    }
    return name.substring(0, 1);
  }

  // UI Helper: Avatar Color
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

  ComplaintModel({
    required this.docId,
    required this.complaintId,
    required this.name,
    required this.category,
    required this.area,
    required this.status,
    required this.assignedWorker,
    required this.date,
    required this.severity,
    required this.description,
    required this.location,
    required this.imageUrl,
    this.assignedAt,
  });

  factory ComplaintModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;

    // FIX: Safely check and cast the 'date' field.
    // If it's missing or null, we throw a descriptive error,
    // as 'date' is non-nullable (required).
    final dateTimestamp = data['date'] as Timestamp?;
    if (dateTimestamp == null) {
      throw StateError(
        "Firestore document ${doc.id} is missing the required 'date' field or it is null. Please fix the data in Firestore.",
      );
    }

    // assignedAt is nullable, so its null check is optional,
    // and we can use the safe access operator (?.toDate()).
    final assignedAtTimestamp = data['assignedAt'] as Timestamp?;

    return ComplaintModel(
      docId: doc.id,
      complaintId: data['id'] ?? 'N/A',
      name: data['name'] ?? 'Anonymous',
      category: data['category'] ?? 'General',
      area: data['area'] ?? 'Unknown',
      status: data['status'] ?? 'Pending',
      assignedWorker: data['assignedWorker'] ?? 'Not Assigned',

      // Use the safe, validated timestamp for the required 'date' field
      date: dateTimestamp.toDate(),

      severity: data['severity'] ?? 'Low',
      description: data['description'] ?? 'No description provided.',
      location: data['location'] ?? 'Unknown Location',
      imageUrl: data['image'] ?? 'https://via.placeholder.com/400',

      // Use the safe access operator for the nullable 'assignedAt' field
      assignedAt: assignedAtTimestamp?.toDate(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'status': status,
      'assignedWorker': assignedWorker,
      'assignedAt': assignedAt != null ? Timestamp.fromDate(assignedAt!) : null,
    };
  }
}
