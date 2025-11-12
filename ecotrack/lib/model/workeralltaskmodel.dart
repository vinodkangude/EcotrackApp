import 'package:flutter/material.dart';

import '../view/worker_dashboard.dart';

class UserProfile {
  final String name;
  final String role;
  final String imageUrl;

  UserProfile({required this.name, required this.role, required this.imageUrl});
}

final UserProfile currentUser = UserProfile(
  name: 'Rohit Kumar',
  role: 'Waste Management Worker',
  imageUrl:
      'https://ui-avatars.com/api/?name=Rohit+Kumar&background=4CAF50&color=fff&size=150',
);

List<Task> dummyTasks() {
  return [
    Task(
      id: '1001',
      title: 'Clean Garbage at MG Road',
      location: 'MG Road, Sector 14, Gurgaon',
      status: 'In Progress',
      dateTime: DateTime(2025, 10, 6, 9, 0),
      imageUrl:
          'https://images.unsplash.com/photo-1532996122724-e3c354a0b15b?w=400&h=400&fit=crop',
      statusColor: const Color(0xFFFFF9C4),
      statusTextColor: const Color(0xFFFFA000),
    ),
    Task(
      id: '1002',
      title: 'Fix Broken Recycling Bin',
      location: 'City Park, Phase 2, Gurgaon',
      status: 'Pending',
      dateTime: DateTime(2025, 10, 6, 10, 30),
      imageUrl:
          'https://images.unsplash.com/photo-1526951521990-620dc14c214b?w=400&h=400&fit=crop',
      statusColor: const Color(0xFFFFEBEE),
      statusTextColor: const Color(0xFFD32F2F),
    ),
    Task(
      id: '1003',
      title: 'Clear Illegal Dumping Site',
      location: 'Behind Mall, Sector 18, Gurgaon',
      status: 'Completed',
      dateTime: DateTime(2025, 10, 5, 16, 15),
      imageUrl:
          'https://images.unsplash.com/photo-1611284446314-60a58ac0deb9?w=400&h=400&fit=crop',
      statusColor: const Color(0xFFC8E6C9),
      statusTextColor: const Color(0xFF388E3C),
    ),
  ];
}
