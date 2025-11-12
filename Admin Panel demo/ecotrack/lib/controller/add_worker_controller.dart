// add_worker_controller.dart
import 'dart:math';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../model/addworkermodel.dart';

class WorkerController extends ChangeNotifier {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseStorage _storage = FirebaseStorage.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  // Loading states
  bool _isLoading = false;
  bool _isUploading = false;
  String? _errorMessage;

  // Getters
  bool get isLoading => _isLoading;
  bool get isUploading => _isUploading;
  String? get errorMessage => _errorMessage;

  // Collection reference
  static const String workersCollection = 'workers';
  static const String storageFolder = 'worker_files';

  /// Worker save करा (Firebase मध्ये)
  Future<bool> saveWorker({
    required String fullName,
    required String dob,
    required String gender,
    required String mobile,
    required bool mobileVerified,
    required String email,
    required String address,
    required String cityZone,
    required String jobRole,
    required String assignedZone,
    required String shiftTiming,
    required String pincode, // Added Pincode
    // Optional fields
    String? experience,
    String? supervisor,
    String? accountNumber,
    String? ifscCode,
    String? upiId,
    String? paymentType,
    required String idProofType,
    required String idNumber,
    required String loginEmail,
    required String tempPassword,
    required bool accountActive,

    // Files
    Uint8List? workerPhotoBytes,
    String? workerPhotoName,
    Uint8List? idProofBytes,
    String? idProofFileName,
    Uint8List? policeVerBytes,
    String? policeVerFileName,
  }) async {
    try {
      _isLoading = true;
      _errorMessage = null;
      notifyListeners();

      // 1. Files upload करा (Storage मध्ये)
      String? workerPhotoUrl;
      String? idProofUrl;
      String? policeVerUrl;

      String emailFolder = email
          .replaceAll('.', '_')
          .replaceAll('@', '_'); // Clean up email for folder name

      if (workerPhotoBytes != null && workerPhotoName != null) {
        workerPhotoUrl = await _uploadFile(
          workerPhotoBytes,
          '$storageFolder/$emailFolder/photo/$workerPhotoName',
        );
      }

      if (idProofBytes != null && idProofFileName != null) {
        idProofUrl = await _uploadFile(
          idProofBytes,
          '$storageFolder/$emailFolder/documents/$idProofFileName',
        );
      }

      if (policeVerBytes != null && policeVerFileName != null) {
        policeVerUrl = await _uploadFile(
          policeVerBytes,
          '$storageFolder/$emailFolder/documents/$policeVerFileName',
        );
      }

      // 2. Firebase Authentication User तयार करा
      if (accountActive) {
        final userCredential = await _auth.createUserWithEmailAndPassword(
          email: loginEmail,
          password: tempPassword,
        );
        await userCredential.user?.sendEmailVerification();
      }

      // 3. Worker Model तयार करा
      final worker = WorkerModel(
        fullName: fullName,
        dob: dob,
        gender: gender,
        mobile: mobile,
        mobileVerified: mobileVerified,
        email: email, // Master Worker ID
        address: address,
        cityZone: cityZone,
        jobRole: jobRole,
        assignedZone: assignedZone,
        shiftTiming: shiftTiming,
        experience: experience,
        supervisor: supervisor,
        accountNumber: accountNumber,
        ifscCode: ifscCode,
        upiId: upiId,
        paymentType: paymentType,
        idProofType: idProofType,
        idNumber: idNumber,
        workerPhotoUrl: workerPhotoUrl,
        idProofUrl: idProofUrl,
        policeVerificationUrl: policeVerUrl,
        loginEmail: loginEmail,
        accountActive: accountActive,
        createdAt: DateTime.now(),
        pincode: pincode,
      );

      // 4. Firestore मध्ये save करा (Document ID म्हणून email वापरा)
      await _firestore
          .collection(workersCollection)
          .doc(email)
          .set(worker.toMap());

      _isLoading = false;
      notifyListeners();
      return true;
    } on FirebaseAuthException catch (e) {
      _isLoading = false;
      _errorMessage = 'Authentication Error: ${e.message}';
      notifyListeners();
      return false;
    } catch (e) {
      _isLoading = false;
      _errorMessage = 'Error saving worker: ${e.toString()}';
      notifyListeners();
      return false;
    }
  }

  /// File upload करा (Storage मध्ये)
  Future<String?> _uploadFile(Uint8List fileBytes, String filePath) async {
    try {
      _isUploading = true;
      notifyListeners();

      final ref = _storage.ref().child(filePath);
      final uploadTask = await ref.putData(
        fileBytes,
        SettableMetadata(contentType: _getContentType(filePath)),
      );

      final downloadUrl = await uploadTask.ref.getDownloadURL();

      _isUploading = false;
      notifyListeners();

      return downloadUrl;
    } catch (e) {
      _isUploading = false;
      _errorMessage = 'Error uploading file: ${e.toString()}';
      notifyListeners();
      return null;
    }
  }

  /// Content type detect करा
  String _getContentType(String fileName) {
    if (fileName.endsWith('.jpg') || fileName.endsWith('.jpeg')) {
      return 'image/jpeg';
    } else if (fileName.endsWith('.png')) {
      return 'image/png';
    } else if (fileName.endsWith('.pdf')) {
      return 'application/pdf';
    }
    return 'application/octet-stream';
  }

  // You might want to keep other methods like fetchWorkers, updateWorker etc. here,
  // but for a clean 'add' feature, I'm omitting them for now.
}
