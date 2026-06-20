// add_worker_controller.dart
import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:http/http.dart' as http;

import '../model/addworkermodel.dart';

class WorkerController extends ChangeNotifier {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  // Cloudinary config
  static const String _cloudName = '';
  static const String _uploadPreset = 'flutter_upload';

  // ✅ EmailJS config — emailjs.com वर account बनवा आणि हे values टाका
  static const String _emailjsServiceId =
      'service_naiw25x'; // e.g. 'service_abc123'
  static const String _emailjsTemplateId =
      'template_0zqqscv'; // e.g. 'template_xyz456'
  static const String _emailjsPublicKey =
      'AbfJbqhhqifzRy20A'; // e.g. 'abcDEF123xyz'

  // Loading states
  bool _isLoading = false;
  bool _isUploading = false;
  String? _errorMessage;

  bool get isLoading => _isLoading;
  bool get isUploading => _isUploading;
  String? get errorMessage => _errorMessage;

  static const String workersCollection = 'workers';

  // ─────────────────────────────────────────────────────────
  // Cloudinary Upload
  // ─────────────────────────────────────────────────────────
  Future<Map<String, String>?> _uploadToCloudinary(
    Uint8List fileBytes,
    String fileName,
  ) async {
    try {
      _isUploading = true;
      notifyListeners();

      final uri = Uri.parse(
        'https://api.cloudinary.com/v1_1/$_cloudName/image/upload',
      );
      final request = http.MultipartRequest('POST', uri);
      request.fields['upload_preset'] = _uploadPreset;
      request.files.add(
        http.MultipartFile.fromBytes('file', fileBytes, filename: fileName),
      );

      final response = await request.send();
      final responseData = await response.stream.bytesToString();
      final jsonData = json.decode(responseData);

      _isUploading = false;
      notifyListeners();

      if (response.statusCode == 200) {
        return {
          'url': jsonData['secure_url'],
          'public_id': jsonData['public_id'],
        };
      } else {
        _errorMessage =
            'Cloudinary upload failed: ${jsonData['error']?['message'] ?? 'Unknown error'}';
        notifyListeners();
        return null;
      }
    } catch (e) {
      _isUploading = false;
      _errorMessage = 'Upload error: ${e.toString()}';
      notifyListeners();
      debugPrint('Cloudinary upload error: $e');
      return null;
    }
  }

  // ─────────────────────────────────────────────────────────
  // ✅ EmailJS — Welcome Email with Temp Password
  // ─────────────────────────────────────────────────────────
  Future<void> _sendWelcomeEmail({
    required String toEmail,
    required String workerName,
    required String tempPassword,
    required String jobRole,
    required String cityZone,
  }) async {
    try {
      final response = await http.post(
        Uri.parse('https://api.emailjs.com/api/v1.0/email/send'),
        headers: {'Content-Type': 'application/json'},
        body: json.encode({
          'service_id': _emailjsServiceId,
          'template_id': _emailjsTemplateId,
          'user_id': _emailjsPublicKey,
          'template_params': {
            'to_email': toEmail,
            'to_name': workerName,
            'temp_password': tempPassword,
            'job_role': jobRole,
            'city_zone': cityZone,
            'app_name': 'EcoTrack AI',
            'login_url': 'https://yourapp.com/login', // तुमचा app URL टाका
          },
        }),
      );

      if (response.statusCode == 200) {
        debugPrint('✅ Welcome email sent to $toEmail');
      } else {
        debugPrint('⚠️ Email send failed: ${response.body}');
      }
    } catch (e) {
      // Email error ने worker save cancel होणार नाही
      debugPrint('⚠️ Email error (non-critical): $e');
    }
  }

  // ─────────────────────────────────────────────────────────
  // Save Worker
  // ─────────────────────────────────────────────────────────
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
    required String pincode,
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

      // ── Step 1: Cloudinary Upload ──────────────────────────
      String? workerPhotoUrl;
      String? workerPhotoPublicId;
      String? idProofUrl;
      String? idProofPublicId;
      String? policeVerUrl;
      String? policeVerPublicId;

      if (workerPhotoBytes != null && workerPhotoName != null) {
        final result = await _uploadToCloudinary(
          workerPhotoBytes,
          workerPhotoName,
        );
        workerPhotoUrl = result?['url'];
        workerPhotoPublicId = result?['public_id'];
      }

      if (idProofBytes != null && idProofFileName != null) {
        final result = await _uploadToCloudinary(idProofBytes, idProofFileName);
        idProofUrl = result?['url'];
        idProofPublicId = result?['public_id'];
      }

      if (policeVerBytes != null && policeVerFileName != null) {
        final result = await _uploadToCloudinary(
          policeVerBytes,
          policeVerFileName,
        );
        policeVerUrl = result?['url'];
        policeVerPublicId = result?['public_id'];
      }

      // ── Step 2: Firebase Auth User तयार करा ───────────────
      if (accountActive) {
        final userCredential = await _auth.createUserWithEmailAndPassword(
          email: loginEmail,
          password: tempPassword,
        );
        // Firebase email verification link पाठवा
        await userCredential.user?.sendEmailVerification();
      }

      // ── Step 3: Worker Model तयार करा ─────────────────────
      final worker = WorkerModel(
        fullName: fullName,
        dob: dob,
        gender: gender,
        mobile: mobile,
        mobileVerified: mobileVerified,
        email: email,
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

      // ── Step 4: Firestore मध्ये save करा ──────────────────
      final Map<String, dynamic> workerData = worker.toMap();
      workerData['workerPhotoPublicId'] = workerPhotoPublicId ?? '';
      workerData['idProofPublicId'] = idProofPublicId ?? '';
      workerData['policeVerPublicId'] = policeVerPublicId ?? '';
      workerData['profilePic'] = workerPhotoUrl ?? '';

      await _firestore.collection(workersCollection).doc(email).set(workerData);

      // ── Step 5: ✅ Welcome Email पाठवा (temp password सहित)
      await _sendWelcomeEmail(
        toEmail: loginEmail,
        workerName: fullName,
        tempPassword: tempPassword,
        jobRole: jobRole,
        cityZone: cityZone,
      );

      _isLoading = false;
      notifyListeners();
      return true;
    } on FirebaseAuthException catch (e) {
      _isLoading = false;
      _isUploading = false;
      _errorMessage = 'Authentication Error: ${e.message}';
      notifyListeners();
      return false;
    } catch (e) {
      _isLoading = false;
      _isUploading = false;
      _errorMessage = 'Error saving worker: ${e.toString()}';
      notifyListeners();
      return false;
    }
  }
}
