import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import '../model/complaint_model.dart';
import 'dart:developer';

class MyComplaintsController {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  Stream<List<ComplaintModel>> getComplaintsStream({
    required String userEmail,
    required String statusFilter,
    required String sortOption,
  }) {
    Query query = _firestore
        .collection('complaints')
        .where('filedBy', isEqualTo: userEmail);

    // Apply status filter
    if (statusFilter != 'All Status') {
      query = query.where('status', isEqualTo: statusFilter);
    }

    // ❌ DON'T use .orderBy() - it fails with mixed types
    // ✅ Instead, sort in-memory after fetching

    return query.snapshots().map((snapshot) {
      // Convert all documents to ComplaintModel
      List<ComplaintModel> complaints =
          snapshot.docs
              .map((doc) {
                try {
                  return ComplaintModel.fromFirestore(
                    doc.id,
                    doc.data() as Map<String, dynamic>,
                  );
                } catch (e) {
                  log('Error parsing complaint ${doc.id}: $e');
                  // Skip invalid documents
                  return null;
                }
              })
              .whereType<ComplaintModel>()
              .toList(); // Remove nulls

      // Sort in-memory using DateTime (works for both old and new data)
      complaints.sort((a, b) {
        if (sortOption == 'Recent') {
          return b.timestamp.compareTo(a.timestamp); // Newest first
        } else {
          return a.timestamp.compareTo(b.timestamp); // Oldest first
        }
      });

      return complaints;
    });
  }

  Color getStatusColor(String status) {
    switch (status) {
      case 'Pending':
        return const Color(0xFFEF5350); // Red
      case 'Assigned':
        return const Color(0xFFFF9800); // Orange
      case 'In Progress':
        return const Color(0xFF1E90FF); // Blue ✅ नवीन
      case 'Resolved':
        return const Color(0xFF4CAF50); // Green
      default:
        return Colors.grey;
    }
  }

  List<String> get statusOptions => [
    'All Status',
    'Pending',
    'Assigned',
    'In Progress', // ✅ हे ADD करा
    'Resolved',
  ];

  List<String> get sortOptions => ['Recent', 'Oldest'];
}
