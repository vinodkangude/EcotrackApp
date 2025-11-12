// lib/controllers/complaint_controller.dart

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import '../model/complaint_model.dart';

class ComplaintController with ChangeNotifier {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  List<ComplaintModel> _allComplaints = [];
  bool _isLoading = false;

  List<ComplaintModel> get allComplaints => _allComplaints;
  bool get isLoading => _isLoading;

  ComplaintController() {
    fetchComplaints();
  }

  void fetchComplaints() {
    _isLoading = true;
    notifyListeners();

    _firestore
        .collection('complaints')
        .snapshots()
        .listen(
          (snapshot) {
            _allComplaints =
                snapshot.docs
                    .map((doc) => ComplaintModel.fromFirestore(doc))
                    .toList();
            _isLoading = false;
            notifyListeners();
          },
          onError: (error) {
            if (kDebugMode) {
              print("Error fetching complaints: $error");
            }
            _isLoading = false;
            notifyListeners();
          },
        );
  }

  Future<void> updateComplaint(ComplaintModel complaint) async {
    try {
      await _firestore
          .collection('complaints')
          .doc(complaint.docId)
          .update(complaint.toMap());
    } catch (e) {
      if (kDebugMode) {
        print("Error updating complaint: $e");
      }
      rethrow;
    }
  }

  Future<void> deleteComplaint(String docId) async {
    try {
      await _firestore.collection('complaints').doc(docId).delete();
    } catch (e) {
      if (kDebugMode) {
        print("Error deleting complaint: $e");
      }
      rethrow;
    }
  }

  List<ComplaintModel> getFilteredAndSortedComplaints({
    required String? selectedStatus,
    required String? selectedCategory,
    required String? selectedArea,
    required String searchText,
    required String sortColumn,
    required bool sortAscending,
  }) {
    var filtered = List<ComplaintModel>.from(_allComplaints);

    // Filter Logic
    if (searchText.isNotEmpty) {
      final search = searchText.toLowerCase();
      filtered =
          filtered
              .where(
                (c) =>
                    c.complaintId.toLowerCase().contains(search) ||
                    c.name.toLowerCase().contains(search) ||
                    c.area.toLowerCase().contains(search) ||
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

    if (selectedArea != null && selectedArea != 'Select area...') {
      filtered = filtered.where((c) => c.area == selectedArea).toList();
    }

    // Sort Logic
    filtered.sort((a, b) {
      int compare = 0;
      switch (sortColumn) {
        case 'id':
          compare = a.complaintId.compareTo(b.complaintId);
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
}
