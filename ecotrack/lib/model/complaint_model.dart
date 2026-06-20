import 'package:cloud_firestore/cloud_firestore.dart';

class ComplaintModel {
  final String id;
  final String title;
  final String address;
  final String status;
  final String category;
  final String description;
  final String email;
  final String filedBy;
  final String imageUrl;
  final String location;
  final String priority;
  final Timestamp timestamp; // ✅ Keep as Timestamp type
  final String? assignedAt;
  final String? assignedWorker;
  final String? resolvedAt;
  final String? adminRemarks;

  ComplaintModel({
    required this.id,
    required this.title,
    required this.address,
    required this.status,
    required this.category,
    required this.description,
    required this.email,
    required this.filedBy,
    required this.imageUrl,
    required this.location,
    required this.priority,
    required this.timestamp,
    this.assignedAt,
    this.assignedWorker,
    this.resolvedAt,
    this.adminRemarks,
  });
  factory ComplaintModel.fromFirestore(
    String docId,
    Map<String, dynamic> data,
  ) {
    // ✅ Timestamp to String safe conversion
    String? safeString(dynamic value) {
      if (value == null) return null;
      if (value is String) return value;
      if (value is Timestamp) return value.toDate().toIso8601String();
      return value.toString();
    }

    // ✅ Safely handle all possible timestamp formats
    Timestamp safeTimestamp;
    final rawTimestamp = data['timestamp'];
    if (rawTimestamp == null) {
      safeTimestamp = Timestamp.now();
    } else if (rawTimestamp is Timestamp) {
      safeTimestamp = rawTimestamp;
    } else if (rawTimestamp is String) {
      try {
        final parsedDate = DateTime.tryParse(rawTimestamp);
        safeTimestamp =
            parsedDate != null
                ? Timestamp.fromDate(parsedDate)
                : Timestamp.now();
      } catch (_) {
        safeTimestamp = Timestamp.now();
      }
    } else {
      safeTimestamp = Timestamp.now();
    }

    return ComplaintModel(
      id: docId,
      title: data['title'] ?? '',
      address: data['address'] ?? '',
      status: data['status'] ?? 'Pending',
      category: data['category'] ?? '',
      description: data['description'] ?? '',
      email: data['email'] ?? '',
      filedBy: data['filedBy'] ?? '',
      imageUrl: data['imageUrl'] ?? '',
      location: data['location'] ?? '',
      priority: data['priority'] ?? 'Medium',
      timestamp: safeTimestamp,
      // ✅ हे fix केलं — Timestamp पण handle होतो
      assignedAt: safeString(data['assignedAt']),
      resolvedAt: safeString(data['resolvedAt']),
      adminRemarks: safeString(data['adminRemarks']),
      assignedWorker: safeString(data['assignedWorker']),
    );
  }
  Map<String, dynamic> toFirestore() {
    return {
      'title': title,
      'address': address,
      'status': status,
      'category': category,
      'description': description,
      'email': email,
      'filedBy': filedBy,
      'imageUrl': imageUrl,
      'location': location,
      'priority': priority,
      'timestamp': timestamp, // ✅ Always store as Timestamp
      'assignedAt': assignedAt,
      'assignedWorker': assignedWorker,
      'resolvedAt': resolvedAt,
      'adminRemarks': adminRemarks,
    };
  }

  double get progressValue {
    switch (status) {
      case 'Pending':
        return 0.1;
      case 'Assigned':
        return 0.4;
      case 'In Progress':
        return 0.7; // ✅ हे ADD करा
      case 'Resolved':
        return 1.0;
      default:
        return 0.0;
    }
  }

  String getTimeAgo() {
    final now = DateTime.now();
    final timestampDate = timestamp.toDate();
    final difference = now.difference(timestampDate);

    if (difference.inDays > 7) {
      return '${(difference.inDays / 7).floor()} week${(difference.inDays / 7).floor() > 1 ? 's' : ''} ago';
    } else if (difference.inDays > 0) {
      return '${difference.inDays} day${difference.inDays > 1 ? 's' : ''} ago';
    } else if (difference.inHours > 0) {
      return '${difference.inHours} hour${difference.inHours > 1 ? 's' : ''} ago';
    } else if (difference.inMinutes > 0) {
      return '${difference.inMinutes} minute${difference.inMinutes > 1 ? 's' : ''} ago';
    } else {
      return 'Just now';
    }
  }
}
