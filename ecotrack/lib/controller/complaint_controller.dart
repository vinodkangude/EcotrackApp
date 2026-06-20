import 'package:cloud_firestore/cloud_firestore.dart';

class ComplaintController {
  String? id;
  String title;
  String address;
  Timestamp timestamp;
  String email;
  String adminRemarks;
  String resolvedAt;
  String assignedAt;
  String assignedWorker;
  String filedBy;
  String priority;
  String status;
  String location;
  String imageUrl;
  String publicId; // ✅ HE ADD KAR
  String category;
  String description;
  String name;
  String date;

  ComplaintController({
    required this.date,
    required this.name,
    this.id,
    required this.title,
    required this.address,
    required this.email,
    required this.timestamp,
    required this.adminRemarks,
    required this.resolvedAt,
    required this.assignedAt,
    required this.assignedWorker,
    required this.filedBy,
    required this.priority,
    required this.status,
    required this.location,
    required this.imageUrl,
    required this.publicId, // ✅ HE ADD KAR
    required this.category,
    required this.description,
  });

  Map<String, dynamic> getComplaintMap() {
    return {
      'name': name,
      'date': date,
      'title': title,
      'address': address,
      'email': email,
      'timestamp': timestamp,
      'adminRemarks': adminRemarks,
      'resolvedAt': resolvedAt,
      'assignedAt': assignedAt,
      'assignedWorker': assignedWorker,
      'filedBy': filedBy,
      'priority': priority,
      'status': status,
      'location': location,
      'imageUrl': imageUrl,
      'publicId': publicId, // ✅ HE ADD KAR - Firestore madhye save hoil
      'category': category,
      'description': description,
      'afterImageUel': '',
      'beforeImageUel': '',
      'reportedAsFake': false,
      'reportedAt': null,
      'reportedBy': '',
      'workerEmail': '',
    };
  }

  // ✅ CREATE factory - publicId add kela
  factory ComplaintController.create({
    required String date,
    required String name,
    required String publicId, // ✅ HE ADD KAR
    String? id,
    required String title,
    required String address,
    required String email,
    required String adminRemarks,
    required String resolvedAt,
    required String assignedAt,
    required String assignedWorker,
    required String filedBy,
    required String priority,
    required String status,
    required String location,
    required String imageUrl,
    required String category,
    required String description, required String workerType,
  }) {
    return ComplaintController(
      date: date,
      name: name,
      id: id,
      publicId: publicId, // ✅ HE ADD KAR
      title: title,
      address: address,
      email: email,
      timestamp: Timestamp.now(),
      adminRemarks: adminRemarks,
      resolvedAt: resolvedAt,
      assignedAt: assignedAt,
      assignedWorker: assignedWorker,
      filedBy: filedBy,
      priority: priority,
      status: status,
      location: location,
      imageUrl: imageUrl,
      category: category,
      description: description,
    );
  }

  // ✅ WITH TIMESTAMP factory - publicId add kela
  factory ComplaintController.withTimestamp({
    required String date,
    required String name,
    required String publicId, // ✅ HE ADD KAR
    required Timestamp timestamp,
    String? id,
    required String title,
    required String address,
    required String email,
    required String adminRemarks,
    required String resolvedAt,
    required String assignedAt,
    required String assignedWorker,
    required String filedBy,
    required String priority,
    required String status,
    required String location,
    required String imageUrl,
    required String category,
    required String description,
  }) {
    return ComplaintController(
      date: date,
      name: name,
      id: id,
      publicId: publicId, // ✅ HE ADD KAR
      title: title,
      address: address,
      email: email,
      timestamp: timestamp,
      adminRemarks: adminRemarks,
      resolvedAt: resolvedAt,
      assignedAt: assignedAt,
      assignedWorker: assignedWorker,
      filedBy: filedBy,
      priority: priority,
      status: status,
      location: location,
      imageUrl: imageUrl,
      category: category,
      description: description,
    );
  }

  // ✅ FROM DATETIME factory - publicId add kela
  factory ComplaintController.fromDateTime({
    required String date,
    required String name,
    required String publicId, // ✅ HE ADD KAR
    required DateTime dateTime,
    String? id,
    required String title,
    required String address,
    required String email,
    required String adminRemarks,
    required String resolvedAt,
    required String assignedAt,
    required String assignedWorker,
    required String filedBy,
    required String priority,
    required String status,
    required String location,
    required String imageUrl,
    required String category,
    required String description,
  }) {
    return ComplaintController(
      date: date,
      name: name,
      id: id,
      publicId: publicId, // ✅ HE ADD KAR
      title: title,
      address: address,
      email: email,
      timestamp: Timestamp.now(),
      adminRemarks: adminRemarks,
      resolvedAt: resolvedAt,
      assignedAt: assignedAt,
      assignedWorker: assignedWorker,
      filedBy: filedBy,
      priority: priority,
      status: status,
      location: location,
      imageUrl: imageUrl,
      category: category,
      description: description,
    );
  }
}
