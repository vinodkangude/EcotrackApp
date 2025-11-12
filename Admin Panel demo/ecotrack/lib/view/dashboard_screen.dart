import 'package:flutter/material.dart';

class DashboardScreen extends StatelessWidget {
  final Function(String) navigateTo;
  const DashboardScreen({super.key, required this.navigateTo});

  @override
  Widget build(BuildContext context) {
    return Container(
      color: const Color(0xFFE8F5E9),
      padding: const EdgeInsets.all(24),
      child: ListView(
        children: [
          const Text("Admin Dashboard",
              style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold)),
          const SizedBox(height: 10),
          const Text(
              "Environmental Complaint Management System",
              style: TextStyle(color: Colors.black54)),
          const SizedBox(height: 30),
          Row(
            mainAxisAlignment: MainAxisAlignment.start,
            children: [
              ElevatedButton.icon(
                onPressed: () => navigateTo("Add Worker"),
                icon: const Icon(Icons.person_add),
                label: const Text("Assign Work"),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.green,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                ),
              ),
              const SizedBox(width: 12),
              ElevatedButton.icon(
                onPressed: () => navigateTo("Manage Users"),
                icon: const Icon(Icons.people),
                label: const Text("Manage Users"),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.blueGrey,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
