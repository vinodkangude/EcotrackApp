import 'package:flutter/material.dart';

class ManageUsersScreen extends StatelessWidget {
  final Function(String) navigateTo;
  const ManageUsersScreen({super.key, required this.navigateTo});

  @override
  Widget build(BuildContext context) {
    return Container(
      color: const Color(0xFFF9FBE7),
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text("Manage Users",
              style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold)),
          const SizedBox(height: 16),
          const Text("View, edit or remove existing users."),
          const SizedBox(height: 30),
          ElevatedButton(
            onPressed: () => navigateTo("Dashboard"),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.green),
            child: const Text("Back to Dashboard"),
          ),
        ],
      ),
    );
  }
}
