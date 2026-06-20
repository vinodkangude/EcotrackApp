import 'dart:developer';
import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import '../model/workermodel.dart';
import '../view/customsnackbar.dart';
import 'package:ecotrack/services/cloudinary_service.dart'; // ✅ ADD

class WorkerProfileController {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;


  final String collectionName = 'workers';

  // 1. Fetch Worker Data
  Future<WorkerModel?> fetchWorkerData(String workerEmail) async {
    try {
      DocumentSnapshot doc =
          await _firestore.collection(collectionName).doc(workerEmail).get();

      if (doc.exists) {
        log('Worker data fetched successfully for $workerEmail');
        return WorkerModel.fromFirestore(doc);
      } else {
        log('Worker document not found for $workerEmail');
        return null;
      }
    } catch (e) {
      log('Error fetching worker data: $e');
      return null;
    }
  }

  // 2. ✅ Upload Profile Photo — Cloudinary version
  Future<String?> uploadProfilePhoto(File imageFile, String workerEmail) async {
    try {
      final fileSize = await imageFile.length();

      if (fileSize > 5 * 1024 * 1024) {
        log('Image too large: ${fileSize / 1024} KB');
        return null;
      }

      // ✅ Cloudinary la upload karo
      final result = await CloudinaryService.uploadImage(imageFile);

      if (result == null) {
        log('Cloudinary upload failed for worker: $workerEmail');
        return null;
      }

      log('Profile photo uploaded. URL: ${result['url']}');
      return result['url']; // ✅ URL return karo
    } catch (e) {
      log('Error uploading profile photo: $e');
      return null;
    }
  }

  // 3. Update Worker Profile
  Future<bool> updateWorkerProfile(
    BuildContext context,
    WorkerModel updatedWorker,
  ) async {
    String? newPhotoUrl = updatedWorker.profilePhotoUrl;

    // Step 1: Navi image asel tar upload karo
    if (updatedWorker.profileImageFile != null &&
        updatedWorker.profileImageFile!.path.isNotEmpty) {
      newPhotoUrl = await uploadProfilePhoto(
        updatedWorker.profileImageFile!,
        updatedWorker.email,
      );

      if (newPhotoUrl == null) {
        CustomSnackbar().showCustomSnackbar(
          context,
          "Image upload failed. Try again.",
          bgColor: Colors.red,
        );
        return false;
      }
      updatedWorker.profilePhotoUrl = newPhotoUrl;
    }

    // Step 2: Firestore update karo
    try {
      await _firestore
          .collection(collectionName)
          .doc(updatedWorker.email)
          .update(updatedWorker.toUpdateMap());

      CustomSnackbar().showCustomSnackbar(
        context,
        "Profile Updated Successfully!",
        bgColor: Colors.green,
      );
      return true;
    } catch (e) {
      log('Error updating profile: $e');
      CustomSnackbar().showCustomSnackbar(
        context,
        "Error updating profile data.",
        bgColor: Colors.red,
      );
      return false;
    }
  }

  // 4. Account Active Status Update — same rahil
  Future<void> updateAccountActiveStatus(
    String workerEmail,
    bool status,
    BuildContext context,
  ) async {
    try {
      await _firestore.collection(collectionName).doc(workerEmail).update({
        'accountActive': status,
      });

      CustomSnackbar().showCustomSnackbar(
        context,
        "Status updated to ${status ? 'Active' : 'Inactive'}",
        bgColor: status ? Colors.green : Colors.redAccent,
      );
    } catch (e) {
      log('Error updating account status for $workerEmail: $e');
      CustomSnackbar().showCustomSnackbar(
        context,
        "Failed to update status.",
        bgColor: Colors.red,
      );
    }
  }
}
