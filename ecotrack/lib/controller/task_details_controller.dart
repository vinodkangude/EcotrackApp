import 'dart:developer';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:google_fonts/google_fonts.dart';
import '../model/task_model.dart';
import 'worker_task_controller.dart';
import '../controller/notification_controller.dart';
import 'package:ecotrack/services/cloudinary_service.dart';

class TaskDetailsController {
  final Task task;
  final VoidCallback onStateChanged;

  final TextEditingController notesController = TextEditingController();
  final TextEditingController fakeReasonController = TextEditingController();
  final ImagePicker _picker = ImagePicker();

  final NotificationController _notificationController =
      NotificationController();

  File? beforePhoto;
  File? afterPhoto;
  File? fakeProofPhoto;
  String? beforeImageUrl;
  String? afterImageUrl;
  String? fakeProofImageUrl;
  bool isUploading = false;

  late String taskStatus;
  DateTime? inProgressTime;
  DateTime? completedTime;

  TaskDetailsController({required this.task, required this.onStateChanged}) {
    taskStatus = _getLocalStatus(task.status);
  }

  String _getLocalStatus(String firestoreStatus) {
    switch (firestoreStatus.toLowerCase()) {
      case 'pending':
        return 'assigned';
      case 'assigned':
        return 'assigned';
      case 'in progress':
        return 'in_progress';
      case 'resolved':
      case 'completed':
        return 'completed';
      default:
        return 'assigned';
    }
  }

  // ============================================================
  // 🔧 HELPER: PARSE TO INT (HANDLES STRING AND INT)
  // ============================================================
  int? _parseToInt(dynamic value) {
    if (value == null) return null;
    if (value is int) return value;
    if (value is String) {
      return int.tryParse(value);
    }
    return null;
  }

  void dispose() {
    notesController.dispose();
    fakeReasonController.dispose();
  }

  // ============================================================
  // 🔥 UPDATE WORKER STATISTICS IN DATABASE
  // ============================================================
  Future<void> _updateWorkerStats({
    required String workerEmail,
    required bool isCompleting,
  }) async {
    try {
      final workerQuery =
          await FirebaseFirestore.instance
              .collection('workers')
              .where('loginEmail', isEqualTo: workerEmail)
              .limit(1)
              .get();

      if (workerQuery.docs.isEmpty) {
        log('⚠️ Worker not found: $workerEmail');
        return;
      }

      final workerDoc = workerQuery.docs.first;
      final currentData = workerDoc.data();

      // 🔥 HANDLE BOTH STRING AND INT VALUES
      int currentSolve = _parseToInt(currentData['solve']) ?? 0;
      int currentPending = _parseToInt(currentData['pending']) ?? 0;

      log(
        '👷 Worker current stats: solve=$currentSolve, pending=$currentPending',
      );

      if (isCompleting) {
        int newSolve = currentSolve + 1;
        int newPending = currentPending > 0 ? currentPending - 1 : 0;

        await workerDoc.reference.update({
          'solve': newSolve,
          'pending': newPending,
        });
        log('✅ Worker stats updated: solve=$newSolve, pending=$newPending');
      } else {
        int newPending = currentPending + 1;
        await workerDoc.reference.update({'pending': newPending});
        log('✅ Worker stats updated: pending=$newPending');
      }
    } catch (e) {
      log('❌ Error updating worker stats: $e');
    }
  }

  // ============================================================
  // 🎯 UPDATE CITIZEN STATISTICS
  // ============================================================
  Future<void> _updateCitizenStats({
    required String citizenEmail,
    required bool isCompleting,
  }) async {
    try {
      log('🎯 ========================================');
      log('🎯 STARTING CITIZEN STATS UPDATE');
      log('🎯 Citizen Email Received: "$citizenEmail"');
      log('🎯 ========================================');

      if (citizenEmail.isEmpty) {
        log('❌ ERROR: Citizen email is EMPTY!');
        return;
      }

      // Trim whitespace just in case
      citizenEmail = citizenEmail.trim();
      log('🎯 Trimmed Email: "$citizenEmail"');

      log('🔍 Querying citizens collection...');
      final citizenQuery =
          await FirebaseFirestore.instance
              .collection('citizens')
              .where('email', isEqualTo: citizenEmail)
              .get();

      log('📊 Query Results: ${citizenQuery.docs.length} documents found');

      if (citizenQuery.docs.isEmpty) {
        log('❌ ERROR: No citizen found with email: $citizenEmail');
        return;
      }

      final citizenDoc = citizenQuery.docs.first;
      log('✅ Found citizen document: ${citizenDoc.id}');

      final currentData = citizenDoc.data();
      log('📄 Current citizen data:');
      log(
        '   - pending: ${currentData['pending']} (${currentData['pending'].runtimeType})',
      );
      log(
        '   - solve: ${currentData['solve']} (${currentData['solve'].runtimeType})',
      );
      log(
        '   - verifiedComplaints: ${currentData['verifiedComplaints']} (${currentData['verifiedComplaints'].runtimeType})',
      );

      // 🔥 HANDLE BOTH STRING AND INT VALUES
      int currentPending = _parseToInt(currentData['pending']) ?? 0;
      int currentSolve = _parseToInt(currentData['solve']) ?? 0;
      int currentVerified = _parseToInt(currentData['verifiedComplaints']) ?? 0;

      log('📊 Parsed values:');
      log('   - pending: $currentPending');
      log('   - solve: $currentSolve');
      log('   - verifiedComplaints: $currentVerified');

      if (isCompleting) {
        int newPending = currentPending > 0 ? currentPending - 1 : 0;
        int newSolve = currentSolve + 1;
        int newVerified = currentVerified + 1;

        log('🔄 Updating to:');
        log('   - pending: $currentPending → $newPending');
        log('   - solve: $currentSolve → $newSolve');
        log('   - verifiedComplaints: $currentVerified → $newVerified');

        await citizenDoc.reference.update({
          'pending': newPending,
          'solve': newSolve,
          'verifiedComplaints': newVerified,
        });

        log('✅ ========================================');
        log('✅ CITIZEN STATS UPDATED SUCCESSFULLY!');
        log('✅ ========================================');
      }
    } catch (e, stackTrace) {
      log('❌ ========================================');
      log('❌ ERROR UPDATING CITIZEN STATS: $e');
      log('📍 Stack trace: $stackTrace');
      log('❌ ========================================');
    }
  }

  // ============================================================
  // 🚨 INCREMENT CITIZEN FAKE RATE
  // ============================================================
  Future<void> _incrementCitizenFakeRate(String citizenEmail) async {
    try {
      log('🚨 ========================================');
      log('🚨 INCREMENTING CITIZEN FAKE RATE');
      log('🚨 Citizen Email: "$citizenEmail"');
      log('🚨 ========================================');

      if (citizenEmail.isEmpty) {
        log('❌ ERROR: Citizen email is EMPTY!');
        return;
      }

      citizenEmail = citizenEmail.trim();

      final citizenQuery =
          await FirebaseFirestore.instance
              .collection('citizens')
              .where('email', isEqualTo: citizenEmail)
              .limit(1)
              .get();

      if (citizenQuery.docs.isEmpty) {
        log('❌ ERROR: No citizen found with email: $citizenEmail');
        return;
      }

      final citizenDoc = citizenQuery.docs.first;
      final currentData = citizenDoc.data();

      // Check if fakeRate field exists, if not initialize it to 0
      int currentFakeRate = _parseToInt(currentData['fakeRate']) ?? 0;

      log('📊 Current fakeRate: $currentFakeRate');

      int newFakeRate = currentFakeRate + 1;

      await citizenDoc.reference.update({'fakeRate': newFakeRate});

      log('✅ Citizen fakeRate updated: $currentFakeRate → $newFakeRate');
      log('🚨 ========================================');
    } catch (e, stackTrace) {
      log('❌ ========================================');
      log('❌ ERROR INCREMENTING FAKE RATE: $e');
      log('📍 Stack trace: $stackTrace');
      log('❌ ========================================');
    }
  }

  // ============================================================
  // 🎯 ADD ECO POINTS TO CITIZEN
  // ============================================================
  Future<void> _addEcoPointsToCitizen(String citizenEmail) async {
    try {
      log('🎯 Starting to add eco points for citizen: $citizenEmail');

      if (citizenEmail.isEmpty) {
        log('❌ Citizen email is empty, cannot add points');
        return;
      }

      final firestore = FirebaseFirestore.instance;

      // 1️⃣ Update ecoPoints in citizens collection
      log('📝 Step 1: Updating citizens collection...');
      final citizenQuery =
          await firestore
              .collection('citizens')
              .where('email', isEqualTo: citizenEmail)
              .limit(1)
              .get();

      if (citizenQuery.docs.isNotEmpty) {
        await citizenQuery.docs.first.reference.update({
          'ecoPoints': FieldValue.increment(10),
        });
        log('✅ Added 10 points to citizens collection for $citizenEmail');
      } else {
        log('⚠️ Citizen document does not exist: $citizenEmail');
      }

      // 2️⃣ Update citizenProgress collection
      log('📝 Step 2: Updating citizenProgress collection...');
      final progressRef = firestore
          .collection('citizenProgress')
          .doc(citizenEmail);
      final progressDoc = await progressRef.get();

      if (progressDoc.exists) {
        log('📄 CitizenProgress document exists, updating...');

        // Get current week number (1-4)
        int currentWeek = _getCurrentWeekNumber();
        String weekField = 'week$currentWeek';

        log('📅 Current week: $currentWeek (field: $weekField)');

        //  Update ecoPoints, complaints in pointsBreakdown, and current week
        await progressRef.update({
          'ecoPoints': FieldValue.increment(10),
          'pointsBreakdown.complaints': FieldValue.increment(10),
          'weeklyPoints.$weekField': FieldValue.increment(10),
        });
        log(
          '✅ Added 10 points to citizenProgress: ecoPoints, complaints, and $weekField',
        );
      } else {
        log('📝 CitizenProgress document does not exist, creating new...');

        int currentWeek = _getCurrentWeekNumber();

        await progressRef.set({
          'email': citizenEmail,
          'fullName': '', // Will be updated later
          'ecoPoints': 10,
          'pointsBreakdown': {
            'complaints': 10,
            'cleanupActions': 0,
            'reduceFootprint': 0,
            'shareAwareness': 0,
          },
          'weeklyPoints': {
            'week1': currentWeek == 1 ? 10 : 0,
            'week2': currentWeek == 2 ? 10 : 0,
            'week3': currentWeek == 3 ? 10 : 0,
            'week4': currentWeek == 4 ? 10 : 0,
          },
        });
        log('✅ Created new citizenProgress document with 10 points');
      }

      log('🎉 Successfully added eco points to citizen: $citizenEmail');
    } catch (e, stackTrace) {
      log('❌ Error adding eco points to citizen: $e');
      log('📍 Stack trace: $stackTrace');
    }
  }

  // ============================================================
  // 📅 GET CURRENT WEEK NUMBER (1-4)
  // ============================================================
  int _getCurrentWeekNumber() {
    DateTime now = DateTime.now();
    // Get the first day of the current month
    DateTime firstDayOfMonth = DateTime(now.year, now.month, 1);
    // Calculate which week we're in (1-4)
    int dayOfMonth = now.day;
    int weekNumber = ((dayOfMonth - 1) ~/ 7) + 1;
    // Ensure it's between 1 and 4
    return weekNumber.clamp(1, 4);
  }

  // ============================================================
  // FIREBASE STORAGE UPLOAD
  // ============================================================
  Future<String?> uploadImageToFirebase(
    File imageFile,
    String photoType,
    BuildContext context,
  ) async {
    try {
      isUploading = true;
      onStateChanged();

      final fileSize = await imageFile.length();
      if (fileSize > 5 * 1024 * 1024) {
        isUploading = false;
        onStateChanged();
        _showSnackBar(
          context,
          'Image too large. Please select smaller image.',
          Colors.red.shade600,
        );
        return null;
      }

      // ✅ Cloudinary upload
      final result = await CloudinaryService.uploadImage(imageFile);

      isUploading = false;
      onStateChanged();

      if (result == null) {
        _showSnackBar(
          context,
          'Failed to upload image. Try again.',
          Colors.red.shade600,
        );
        return null;
      }

      log('✅ Image uploaded: ${result['url']}');
      return result['url']; // ✅ URL return karo
    } catch (e) {
      isUploading = false;
      onStateChanged();
      log('❌ Upload error: $e');
      _showSnackBar(context, 'Failed to upload image: $e', Colors.red.shade600);
      return null;
    }
  }

  // ============================================================
  // UPDATE FIRESTORE WITH IMAGE URLs
  // ============================================================
  Future<void> updateFirestoreWithImages() async {
    try {
      await FirebaseFirestore.instance
          .collection('complaints')
          .doc(task.id)
          .update({
            if (beforeImageUrl != null) 'beforeImageUrl': beforeImageUrl,
            if (afterImageUrl != null) 'afterImageUrl': afterImageUrl,
          });
      log('✅ Firestore updated with image URLs');
    } catch (e) {
      log('❌ Firestore update error: $e');
    }
  }

  // ============================================================
  // IMAGE SOURCE DIALOG
  // ============================================================
  Future<void> showImageSourceDialog(
    BuildContext context,
    bool isBeforePhoto,
  ) async {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (BuildContext context) {
        return Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.only(
              topLeft: Radius.circular(25),
              topRight: Radius.circular(25),
            ),
          ),
          child: SafeArea(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const SizedBox(height: 12),
                Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.grey.shade300,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                const SizedBox(height: 20),
                Text(
                  'Choose Photo Source',
                  style: GoogleFonts.poppins(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: Colors.black87,
                  ),
                ),
                const SizedBox(height: 20),
                ListTile(
                  leading: Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: Colors.blue.shade50,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(
                      Icons.camera_alt_outlined,
                      color: Colors.blue.shade600,
                    ),
                  ),
                  title: Text(
                    'Camera',
                    style: GoogleFonts.inter(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  subtitle: Text(
                    'Take a new photo',
                    style: GoogleFonts.inter(
                      fontSize: 13,
                      color: Colors.grey.shade600,
                    ),
                  ),
                  onTap: () {
                    Navigator.pop(context);
                    pickImage(ImageSource.camera, isBeforePhoto, context);
                  },
                ),
                ListTile(
                  leading: Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: Colors.purple.shade50,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(
                      Icons.photo_library_outlined,
                      color: Colors.purple.shade600,
                    ),
                  ),
                  title: Text(
                    'Gallery',
                    style: GoogleFonts.inter(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  subtitle: Text(
                    'Choose from gallery',
                    style: GoogleFonts.inter(
                      fontSize: 13,
                      color: Colors.grey.shade600,
                    ),
                  ),
                  onTap: () {
                    Navigator.pop(context);
                    pickImage(ImageSource.gallery, isBeforePhoto, context);
                  },
                ),
                const SizedBox(height: 20),
              ],
            ),
          ),
        );
      },
    );
  }

  // ============================================================
  // PICK IMAGE AND UPLOAD
  // ============================================================
  Future<void> pickImage(
    ImageSource source,
    bool isBeforePhoto,
    BuildContext context,
  ) async {
    try {
      final XFile? image = await _picker.pickImage(
        source: source,
        imageQuality: 80,
        maxWidth: 1200,
      );

      if (image != null) {
        if (isBeforePhoto) {
          beforePhoto = File(image.path);
        } else {
          afterPhoto = File(image.path);
        }
        onStateChanged();

        final imageUrl = await uploadImageToFirebase(
          File(image.path),
          isBeforePhoto ? 'before' : 'after',
          context,
        );

        if (imageUrl != null) {
          if (isBeforePhoto) {
            beforeImageUrl = imageUrl;
          } else {
            afterImageUrl = imageUrl;
          }
          onStateChanged();

          await updateFirestoreWithImages();

          _showSnackBar(
            context,
            '${isBeforePhoto ? "Before" : "After"} photo uploaded successfully!',
            Colors.green.shade600,
          );
        }
      }
    } catch (e) {
      log('❌ Pick image error: $e');
      _showSnackBar(
        context,
        'Error picking image. Please try again.',
        Colors.red.shade600,
      );
    }
  }

  // ============================================================
  // PICK FAKE PROOF IMAGE
  // ============================================================
  Future<void> pickFakeProofImage(
    ImageSource source,
    BuildContext context,
  ) async {
    try {
      final XFile? image = await _picker.pickImage(
        source: source,
        imageQuality: 80,
        maxWidth: 1200,
      );

      if (image != null) {
        fakeProofPhoto = File(image.path);
        onStateChanged();

        final imageUrl = await uploadImageToFirebase(
          File(image.path),
          'fake_proof',
          context,
        );

        if (imageUrl != null) {
          fakeProofImageUrl = imageUrl;
          onStateChanged();
        }
      }
    } catch (e) {
      log('❌ Pick fake proof image error: $e');
      _showSnackBar(
        context,
        'Error picking image. Please try again.',
        Colors.red.shade600,
      );
    }
  }

  // ============================================================
  // 🔥 MARK AS IN PROGRESS (WITH NOTIFICATION)
  // ============================================================
  Future<void> markAsInProgress(BuildContext context) async {
    if (taskStatus == 'assigned') {
      taskStatus = 'in_progress';
      inProgressTime = DateTime.now();
      onStateChanged();

      try {
        final controller = Provider.of<WorkerTaskController>(
          context,
          listen: false,
        );
        await controller.updateTaskStatus(task.id, 'In Progress');

        String citizenEmail = task.filedBy;

        if (citizenEmail.isNotEmpty) {
          await _notificationController.createStatusUpdateNotification(
            citizenEmail: citizenEmail,
            complaintId: task.id,
            newStatus: 'In Progress',
          );
          log('✅ Citizen notification created: Status -> In Progress');
        } else {
          log('⚠️ Warning: Citizen email not found in task');
        }

        _showSnackBar(
          context,
          '✅ Task marked as In Progress!\n📧 Citizen notified.',
          Colors.blue.shade600,
          icon: Icons.play_arrow_rounded,
        );
      } catch (e) {
        log('❌ Error updating status: $e');
        _showSnackBar(
          context,
          'Error updating status. Please try again.',
          Colors.red.shade600,
        );
      }
    }
  }

  // ============================================================
  // 🔥 MARK AS COMPLETED (WITH NOTIFICATION + POINTS + WORKER STATS + CITIZEN STATS)
  // ============================================================
  Future<void> markAsCompleted(BuildContext context) async {
    if (beforePhoto == null || afterPhoto == null) {
      _showSnackBar(
        context,
        'Please upload both Before and After photos!',
        Colors.orange.shade600,
        icon: Icons.warning_amber_rounded,
      );
      return;
    }

    if (taskStatus != 'completed') {
      taskStatus = 'completed';
      completedTime = DateTime.now();
      if (inProgressTime == null) {
        inProgressTime = DateTime.now();
      }
      onStateChanged();

      try {
        log('🔵 ========================================');
        log('🔵 STARTING TASK COMPLETION PROCESS');
        log('🔵 ========================================');
        log('📋 Task ID: ${task.id}');
        log('👤 Filed By (Citizen Email): "${task.filedBy}"');
        log('👷 Worker Email: "${task.workerEmail}"');
        log('🔵 ========================================');

        final controller = Provider.of<WorkerTaskController>(
          context,
          listen: false,
        );
        await controller.updateTaskStatus(task.id, 'Resolved');
        log('✅ Task status updated to Resolved');

        await FirebaseFirestore.instance
            .collection('complaints')
            .doc(task.id)
            .update({'resolvedAt': FieldValue.serverTimestamp()});
        log('✅ ResolvedAt timestamp added');

        // 🔥 UPDATE WORKER STATS
        log('👷 Updating worker stats...');
        await _updateWorkerStats(
          workerEmail: task.workerEmail,
          isCompleting: true,
        );

        // 🎯 GET CITIZEN EMAIL
        String citizenEmail = task.filedBy;
        log('👤 Citizen email extracted from task: "$citizenEmail"');

        if (citizenEmail.isNotEmpty) {
          // 🔥 UPDATE CITIZEN STATS
          log('📊 Calling _updateCitizenStats...');
          await _updateCitizenStats(
            citizenEmail: citizenEmail,
            isCompleting: true,
          );

          // 🎯 ADD ECO POINTS TO CITIZEN
          log('🎯 Adding eco points to citizen...');
          await _addEcoPointsToCitizen(citizenEmail);

          // 🔥 CREATE NOTIFICATION FOR CITIZEN
          log('📧 Creating notification for citizen...');
          await _notificationController.createStatusUpdateNotification(
            citizenEmail: citizenEmail,
            complaintId: task.id,
            newStatus: 'Resolved',
          );
          log('✅ Citizen notification created: Status -> Resolved');
        } else {
          log('❌ ERROR: Citizen email is EMPTY in task.filedBy!');
        }

        log('🎉 ========================================');
        log('🎉 TASK COMPLETION PROCESS FINISHED');
        log('🎉 ========================================');

        _showSnackBar(
          context,
          '✅ Task completed successfully! 🎉\n📧 Citizen notified\n🏆 +10 Eco Points awarded!\n📊 Statistics updated',
          Colors.green.shade600,
          icon: Icons.check_circle_rounded,
        );
      } catch (e, stackTrace) {
        log('❌ ========================================');
        log('❌ ERROR COMPLETING TASK: $e');
        log('📍 Stack trace: $stackTrace');
        log('❌ ========================================');
        _showSnackBar(
          context,
          'Error completing task. Please try again.',
          Colors.red.shade600,
        );
      }
    }
  }

  // ============================================================
  // SHOW FAKE PROOF IMAGE SOURCE DIALOG
  // ============================================================
  Future<void> showFakeProofImageSourceDialog(
    BuildContext context,
    Function refreshDialog,
  ) async {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (BuildContext context) {
        return Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.only(
              topLeft: Radius.circular(25),
              topRight: Radius.circular(25),
            ),
          ),
          child: SafeArea(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const SizedBox(height: 12),
                Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.grey.shade300,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                const SizedBox(height: 20),
                Text(
                  'Upload Proof Photo',
                  style: GoogleFonts.poppins(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: Colors.black87,
                  ),
                ),
                const SizedBox(height: 20),
                ListTile(
                  leading: Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: Colors.blue.shade50,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(
                      Icons.camera_alt_outlined,
                      color: Colors.blue.shade600,
                    ),
                  ),
                  title: Text(
                    'Camera',
                    style: GoogleFonts.inter(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  subtitle: Text(
                    'Take a new photo',
                    style: GoogleFonts.inter(
                      fontSize: 13,
                      color: Colors.grey.shade600,
                    ),
                  ),
                  onTap: () async {
                    Navigator.pop(context);
                    await pickFakeProofImage(ImageSource.camera, context);
                    refreshDialog();
                  },
                ),
                ListTile(
                  leading: Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: Colors.purple.shade50,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(
                      Icons.photo_library_outlined,
                      color: Colors.purple.shade600,
                    ),
                  ),
                  title: Text(
                    'Gallery',
                    style: GoogleFonts.inter(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  subtitle: Text(
                    'Choose from gallery',
                    style: GoogleFonts.inter(
                      fontSize: 13,
                      color: Colors.grey.shade600,
                    ),
                  ),
                  onTap: () async {
                    Navigator.pop(context);
                    await pickFakeProofImage(ImageSource.gallery, context);
                    refreshDialog();
                  },
                ),
                const SizedBox(height: 20),
              ],
            ),
          ),
        );
      },
    );
  }

  // ============================================================
  // REPORT FAKE COMPLAINT
  // ============================================================
  Future<void> reportFakeComplaint(BuildContext context) async {
    fakeProofPhoto = null;
    fakeProofImageUrl = null;
    fakeReasonController.clear();
    onStateChanged();

    await showDialog(
      context: context,
      barrierDismissible: false,
      builder:
          (context) => _FakeReportDialog(
            controller: this,
            onSubmit: () async {
              if (fakeProofImageUrl == null ||
                  fakeReasonController.text.trim().isEmpty) {
                _showSnackBar(
                  context,
                  'Please provide both proof photo and reason',
                  Colors.orange.shade600,
                  icon: Icons.warning_amber_rounded,
                );
                return;
              }

              try {
                isUploading = true;
                onStateChanged();

                // 🔥 UPDATE COMPLAINT STATUS TO FAKE
                await FirebaseFirestore.instance
                    .collection('complaints')
                    .doc(task.id)
                    .update({
                      'status': 'Fake',
                      'reportedAsFake': true,
                      'reportedBy': task.workerEmail,
                      'reportedAt': FieldValue.serverTimestamp(),
                      'fakeProofImageUrl': fakeProofImageUrl,
                      'fakeReportReason': fakeReasonController.text.trim(),
                    });

                // 🚨 INCREMENT CITIZEN'S FAKE RATE
                String citizenEmail = task.filedBy;
                log('🚨 Incrementing fake rate for citizen: $citizenEmail');
                if (citizenEmail.isNotEmpty) {
                  await _incrementCitizenFakeRate(citizenEmail);
                  log('✅ Citizen fake rate incremented successfully');
                } else {
                  log('⚠️ Warning: Citizen email not found in task');
                }

                isUploading = false;
                onStateChanged();

                Navigator.pop(context);

                _showSnackBar(
                  context,
                  '✅ Complaint reported as fake successfully\n🚨 Citizen fake rate updated',
                  Colors.green.shade600,
                  icon: Icons.check_circle_rounded,
                );

                Navigator.pop(context);
              } catch (e) {
                isUploading = false;
                onStateChanged();
                log('❌ Error reporting fake: $e');
                _showSnackBar(
                  context,
                  'Error reporting complaint. Please try again.',
                  Colors.red.shade600,
                );
              }
            },
          ),
    );
  }

  // ============================================================
  // HELPER METHODS
  // ============================================================
  String getFormattedTime(DateTime? dateTime) {
    if (dateTime == null) return 'Pending';
    return DateFormat('d MMM, HH:mm').format(dateTime);
  }

  String getFormattedDate(DateTime dateTime) {
    final now = DateTime.now();
    final difference = now.difference(dateTime);

    if (difference.inDays == 0) {
      return 'Today';
    } else if (difference.inDays == 1) {
      return '1 day ago';
    } else if (difference.inDays < 30) {
      return '${difference.inDays} days ago';
    } else {
      return DateFormat('d MMM yyyy').format(dateTime);
    }
  }

  void _showSnackBar(
    BuildContext context,
    String message,
    Color backgroundColor, {
    IconData? icon,
  }) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            if (icon != null) ...[
              Icon(icon, color: Colors.white),
              const SizedBox(width: 8),
            ],
            Expanded(
              child: Text(
                message,
                style: GoogleFonts.inter(fontWeight: FontWeight.w600),
              ),
            ),
          ],
        ),
        backgroundColor: backgroundColor,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        margin: const EdgeInsets.all(16),
        duration: const Duration(seconds: 4),
      ),
    );
  }
}

// ============================================================
// 🚨 PROFESSIONAL FAKE REPORT DIALOG WITH HD UI
// ============================================================
class _FakeReportDialog extends StatefulWidget {
  final TaskDetailsController controller;
  final VoidCallback onSubmit;

  const _FakeReportDialog({required this.controller, required this.onSubmit});

  @override
  State<_FakeReportDialog> createState() => _FakeReportDialogState();
}

class _FakeReportDialogState extends State<_FakeReportDialog> {
  bool _isSubmitting = false;

  Future<void> _handleSubmit() async {
    setState(() => _isSubmitting = true);
    widget.onSubmit();
    if (mounted) {
      setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final controller = widget.controller;
    final isUploading = controller.isUploading;
    final canSubmit =
        controller.fakeProofImageUrl != null &&
        controller.fakeReasonController.text.trim().isNotEmpty &&
        !isUploading &&
        !_isSubmitting;

    return WillPopScope(
      onWillPop: () async => !isUploading && !_isSubmitting,
      child: Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        elevation: 0,
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
        child: Container(
          constraints: const BoxConstraints(maxWidth: 450, maxHeight: 650),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [Colors.white, Colors.red.shade50.withOpacity(0.3)],
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
            ),
            borderRadius: BorderRadius.circular(24),
            boxShadow: [
              BoxShadow(
                color: Colors.red.shade200.withOpacity(0.3),
                blurRadius: 40,
                offset: const Offset(0, 20),
                spreadRadius: -5,
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // 🎨 COMPACT HEADER WITH GRADIENT
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    vertical: 20,
                    horizontal: 20,
                  ),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        Colors.red.shade600,
                        Colors.red.shade500,
                        Colors.orange.shade600,
                      ],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                  ),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.25),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(
                          Icons.warning_rounded,
                          size: 28,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Report Fake Complaint',
                              style: GoogleFonts.poppins(
                                fontSize: 18,
                                fontWeight: FontWeight.w700,
                                color: Colors.white,
                                letterSpacing: -0.3,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'Provide evidence & reason',
                              style: GoogleFonts.inter(
                                fontSize: 12,
                                color: Colors.white.withOpacity(0.85),
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),

                // 📝 SCROLLABLE CONTENT
                Flexible(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(18),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // 📸 PROOF PHOTO SECTION
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(6),
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  colors: [
                                    Colors.red.shade400,
                                    Colors.orange.shade400,
                                  ],
                                ),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: const Icon(
                                Icons.photo_camera_rounded,
                                size: 16,
                                color: Colors.white,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              'Proof Photo',
                              style: GoogleFonts.poppins(
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                                color: Colors.grey.shade800,
                              ),
                            ),
                            const Spacer(),
                            if (controller.fakeProofImageUrl != null)
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(
                                    colors: [
                                      Colors.green.shade400,
                                      Colors.teal.shade400,
                                    ],
                                  ),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Icon(
                                      Icons.check_circle,
                                      color: Colors.white,
                                      size: 14,
                                    ),
                                    const SizedBox(width: 4),
                                    Text(
                                      'Uploaded',
                                      style: GoogleFonts.inter(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w700,
                                        color: Colors.white,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 10),

                        if (controller.fakeProofPhoto != null)
                          // ✅ COMPACT PHOTO PREVIEW
                          Container(
                            width: double.infinity,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(16),
                              gradient: LinearGradient(
                                colors: [
                                  Colors.green.shade100,
                                  Colors.teal.shade50,
                                ],
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.green.shade200.withOpacity(0.4),
                                  blurRadius: 12,
                                  offset: const Offset(0, 4),
                                ),
                              ],
                            ),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(16),
                              child: Stack(
                                children: [
                                  Image.file(
                                    controller.fakeProofPhoto!,
                                    height: 160,
                                    width: double.infinity,
                                    fit: BoxFit.cover,
                                  ),
                                  // 🗑️ SMALL DELETE BUTTON
                                  Positioned(
                                    top: 8,
                                    right: 8,
                                    child: Material(
                                      color: Colors.transparent,
                                      child: InkWell(
                                        onTap: () {
                                          setState(() {
                                            controller.fakeProofPhoto = null;
                                            controller.fakeProofImageUrl = null;
                                          });
                                        },
                                        borderRadius: BorderRadius.circular(20),
                                        child: Container(
                                          padding: const EdgeInsets.all(8),
                                          decoration: BoxDecoration(
                                            gradient: LinearGradient(
                                              colors: [
                                                Colors.red.shade600,
                                                Colors.red.shade500,
                                              ],
                                            ),
                                            shape: BoxShape.circle,
                                            boxShadow: [
                                              BoxShadow(
                                                color: Colors.black.withOpacity(
                                                  0.3,
                                                ),
                                                blurRadius: 8,
                                              ),
                                            ],
                                          ),
                                          child: const Icon(
                                            Icons.close_rounded,
                                            color: Colors.white,
                                            size: 18,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          )
                        else
                          // 📸 COMPACT UPLOAD BUTTON
                          InkWell(
                            onTap:
                                isUploading
                                    ? null
                                    : () => controller
                                        .showFakeProofImageSourceDialog(
                                          context,
                                          () => setState(() {}),
                                        ),
                            borderRadius: BorderRadius.circular(16),
                            child: Container(
                              width: double.infinity,
                              height: 140,
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  colors: [
                                    Colors.grey.shade50,
                                    Colors.grey.shade100,
                                  ],
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                ),
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(
                                  color: Colors.grey.shade300,
                                  width: 2,
                                ),
                              ),
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  if (isUploading) ...[
                                    CircularProgressIndicator(
                                      strokeWidth: 3,
                                      valueColor: AlwaysStoppedAnimation<Color>(
                                        Colors.red.shade600,
                                      ),
                                    ),
                                    const SizedBox(height: 10),
                                    Text(
                                      'Uploading...',
                                      style: GoogleFonts.inter(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w600,
                                        color: Colors.grey.shade700,
                                      ),
                                    ),
                                  ] else ...[
                                    Container(
                                      padding: const EdgeInsets.all(14),
                                      decoration: BoxDecoration(
                                        gradient: LinearGradient(
                                          colors: [
                                            Colors.red.shade100,
                                            Colors.orange.shade100,
                                          ],
                                        ),
                                        shape: BoxShape.circle,
                                      ),
                                      child: Icon(
                                        Icons.cloud_upload_rounded,
                                        size: 36,
                                        color: Colors.red.shade700,
                                      ),
                                    ),
                                    const SizedBox(height: 10),
                                    Text(
                                      'Tap to Upload Photo',
                                      style: GoogleFonts.poppins(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w700,
                                        color: Colors.grey.shade800,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      'Camera or Gallery',
                                      style: GoogleFonts.inter(
                                        fontSize: 11,
                                        color: Colors.grey.shade600,
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ),

                        const SizedBox(height: 16),

                        // ✍️ REASON TEXT FIELD
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(6),
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  colors: [
                                    Colors.purple.shade400,
                                    Colors.indigo.shade400,
                                  ],
                                ),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: const Icon(
                                Icons.edit_note_rounded,
                                size: 16,
                                color: Colors.white,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              'Reason for Reporting',
                              style: GoogleFonts.poppins(
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                                color: Colors.grey.shade800,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Container(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: [
                                Colors.grey.shade50,
                                Colors.purple.shade50.withOpacity(0.3),
                              ],
                            ),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: Colors.grey.shade300,
                              width: 1.5,
                            ),
                          ),
                          child: TextField(
                            controller: controller.fakeReasonController,
                            maxLines: 3,
                            maxLength: 250,
                            style: GoogleFonts.inter(
                              fontSize: 13,
                              fontWeight: FontWeight.w500,
                              color: Colors.grey.shade800,
                            ),
                            decoration: InputDecoration(
                              hintText:
                                  'Explain why this complaint is fake with specific details...',
                              hintStyle: GoogleFonts.inter(
                                fontSize: 12,
                                color: Colors.grey.shade500,
                                fontWeight: FontWeight.w500,
                              ),
                              border: InputBorder.none,
                              contentPadding: const EdgeInsets.all(14),
                              counterStyle: GoogleFonts.inter(
                                fontSize: 10,
                                color: Colors.grey.shade600,
                              ),
                            ),
                            onChanged: (value) => setState(() {}),
                          ),
                        ),

                        const SizedBox(height: 14),

                        // ⚠️ COMPACT WARNING
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: [
                                Colors.orange.shade50,
                                Colors.amber.shade50,
                              ],
                            ),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: Colors.orange.shade200,
                              width: 1,
                            ),
                          ),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Icon(
                                Icons.info_rounded,
                                color: Colors.orange.shade700,
                                size: 20,
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  'This will mark complaint as fake and update citizen\'s fake rate.',
                                  style: GoogleFonts.inter(
                                    fontSize: 11,
                                    color: Colors.orange.shade900,
                                    fontWeight: FontWeight.w600,
                                    height: 1.3,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                // 🎯 COMPACT ACTION BUTTONS
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    boxShadow: [
                      BoxShadow(
                        color: Colors.grey.shade200,
                        blurRadius: 10,
                        offset: const Offset(0, -2),
                      ),
                    ],
                  ),
                  child: Row(
                    children: [
                      // CANCEL BUTTON
                      Expanded(
                        child: Material(
                          color: Colors.transparent,
                          child: InkWell(
                            onTap:
                                isUploading || _isSubmitting
                                    ? null
                                    : () => Navigator.pop(context),
                            borderRadius: BorderRadius.circular(12),
                            child: Container(
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              decoration: BoxDecoration(
                                color: Colors.grey.shade100,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: Colors.grey.shade300,
                                  width: 1.5,
                                ),
                              ),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(
                                    Icons.close_rounded,
                                    color: Colors.grey.shade700,
                                    size: 18,
                                  ),
                                  const SizedBox(width: 6),
                                  Text(
                                    'Cancel',
                                    style: GoogleFonts.inter(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w700,
                                      color: Colors.grey.shade700,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      // SUBMIT BUTTON
                      Expanded(
                        flex: 2,
                        child: Material(
                          color: Colors.transparent,
                          child: InkWell(
                            onTap: canSubmit ? _handleSubmit : null,
                            borderRadius: BorderRadius.circular(12),
                            child: Container(
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              decoration: BoxDecoration(
                                gradient:
                                    canSubmit
                                        ? LinearGradient(
                                          colors: [
                                            Colors.red.shade600,
                                            Colors.red.shade500,
                                            Colors.orange.shade600,
                                          ],
                                          begin: Alignment.centerLeft,
                                          end: Alignment.centerRight,
                                        )
                                        : null,
                                color: canSubmit ? null : Colors.grey.shade300,
                                borderRadius: BorderRadius.circular(12),
                                boxShadow:
                                    canSubmit
                                        ? [
                                          BoxShadow(
                                            color: Colors.red.shade300
                                                .withOpacity(0.5),
                                            blurRadius: 12,
                                            offset: const Offset(0, 4),
                                          ),
                                        ]
                                        : null,
                              ),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  if (_isSubmitting) ...[
                                    const SizedBox(
                                      width: 18,
                                      height: 18,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2.5,
                                        valueColor:
                                            AlwaysStoppedAnimation<Color>(
                                              Colors.white,
                                            ),
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                  ] else ...[
                                    Icon(
                                      Icons.flag_rounded,
                                      color:
                                          canSubmit
                                              ? Colors.white
                                              : Colors.grey.shade500,
                                      size: 18,
                                    ),
                                    const SizedBox(width: 6),
                                  ],
                                  Text(
                                    _isSubmitting
                                        ? 'Submitting...'
                                        : 'Submit Report',
                                    style: GoogleFonts.inter(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w700,
                                      color:
                                          canSubmit
                                              ? Colors.white
                                              : Colors.grey.shade500,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
