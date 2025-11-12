// lib/controllers/add_worker_controller.dart

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import '../model/worker_model.dart'; // Import the new model

class SelectWorkerController with ChangeNotifier {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  List<WorkerModel> _allWorkers = [];
  bool _isLoading = false;

  List<WorkerModel> get allWorkers => _allWorkers;
  bool get isLoading => _isLoading;

  SelectWorkerController() { 
    fetchWorkers();
  }

  void fetchWorkers() {
    _isLoading = true;
    notifyListeners();

    _firestore.collection('workers').snapshots().listen(
      (snapshot) {
        _allWorkers = snapshot.docs
            .map((doc) => WorkerModel.fromFirestore(doc))
            .toList();
        _isLoading = false;
        notifyListeners();
      },
      onError: (error) {
        if (kDebugMode) {
          print("Error fetching workers: $error");
        }
        _isLoading = false;
        notifyListeners();
      },
    );
  }

  // You can add filtering/sorting logic here if needed, 
  // but for the immediate fix, we'll use allWorkers.

  Future<void> updateWorker(WorkerModel worker) async {
    try {
      await _firestore
          .collection('workers')
          .doc(worker.docId)
          .update(worker.toMap());
    } catch (e) {
      if (kDebugMode) {
        print("Error updating worker: $e");
      }
      rethrow;
    }
  }
}