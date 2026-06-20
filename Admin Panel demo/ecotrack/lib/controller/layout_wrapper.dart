import 'package:flutter/material.dart';
// 泙 IMPORTANT: Import the Complaint class from the file where it is defined.
// The file below assumes this path is correct relative to the current file.
import '../view/about_us_page.dart';
import '../view/admin_setting_page.dart';
import '../view/all_complaints_overview.dart';
import '../view/add_workers_screen.dart';
import '../view/admin_dashboard_screen.dart';
import '../view/assign_worker_page.dart';
import '../view/help_support_page.dart';
import '../view/manage_user_worker_screen.dart';
import '../view/sidebar.dart';
import '../view/top_header.dart';

// Assuming other views (like AddWorkerScreen, AdminDashboard, ManageUsersPage,
// EcoTrackSidebar, TopHeader) and the Complaint class are correctly available via imports.

class AdminLayoutWrapper extends StatefulWidget {
  const AdminLayoutWrapper({super.key});

  @override
  State<AdminLayoutWrapper> createState() => _AdminLayoutWrapperState();
}

class _AdminLayoutWrapperState extends State<AdminLayoutWrapper> {
  String currentPage = "Dashboard";

  // 泙 FIX 1: Change type from Map<String, dynamic>? to Complaint?
  Complaint? activeComplaintForAssignment;

  // 泙 FIX 2: Update the optional parameter type in navigateTo to Complaint?
  void navigateTo(String page, {Complaint? complaint}) {
    setState(() {
      currentPage = page;
      activeComplaintForAssignment = complaint;
    });
  }

  @override
  Widget build(BuildContext context) {
    Widget content;

    switch (currentPage) {
      case "Add Worker":
        content = AddWorkerScreen(navigateTo: (p) => navigateTo(p));
        break;

      case "Assign Worker (Complaint)":
        if (activeComplaintForAssignment == null) {
          content = const Center(
            child: Text(
              'Error: No complaint data provided for assignment.',
              style: TextStyle(color: Colors.red),
            ),
          );
        } else {
          // ︁ FIX 3: Pass the Complaint object (now correctly typed)
          content = AssignWorkerPage(
            complaint: activeComplaintForAssignment!,
            navigateTo: () => navigateTo('Complaints Overview'),
          );
        }
        break;

      case "Manage Users":
        content = ManageUsersPage(navigateTo: (p) => navigateTo(p));
        break;
      case "Dashboard":
        content = AdminDashboard(navigateTo: (p) => navigateTo(p));
        break;
      case "Complaints Overview":
        activeComplaintForAssignment = null;
        content = AllComplaintsOverview(
          navigateTo: (p, {complaint}) => navigateTo(p, complaint: complaint),
        );
        break;

      case "Settings": // 🎯 CHANGED from "Setting" to "Settings" (for consistency)
        content = SettingsScreen(navigateTo: (p) => navigateTo(p));
        break; // 🎯 ADDED missing break

      case "Analytics & Reports":
        content = Center(child: Text("Analytics & Reports Page"));
        break;
      case "Help & Support":
        content = HelpSupportPage(navigateTo: (p) => navigateTo(p));
        break;
      case "About Us":
        content = AboutUsPage(navigateTo: (p) => navigateTo(p));
        break;
      default:
        content = AdminDashboard(navigateTo: (p) => navigateTo(p));
    }

    return Scaffold(
      backgroundColor: const Color(0xFFF5F5F5),
      body: Row(
        children: [
          EcoTrackSidebar(
            currentPage: currentPage,
            onNavigate: (p) => navigateTo(p),
          ),
          Expanded(
            child: Column(
              children: [
                // ︁ PASS the callback to TopHeader
                TopHeader(onSettingsPressed: () => navigateTo("Settings")),
                Expanded(
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 300),
                    child: content,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// NOTE: Placeholder definitions for missing imports to ensure completeness for copy-paste.
// You should replace these with your actual file content if they exist.

/*
// Placeholder for assign_worker_page.dart's missing Complaint import if needed:
// import 'all_complaints_overview.dart';

// Placeholder definitions for other screens:
class Complaint {} // Added placeholder for Complaint class
class AddWorkerScreen extends StatelessWidget {
  final Function(String) navigateTo;
  const AddWorkerScreen({super.key, required this.navigateTo});
  @override Widget build(BuildContext context) => const Center(child: Text('Add Worker Screen'));
}
class ManageUsersPage extends StatelessWidget {
  final Function(String) navigateTo;
  const ManageUsersPage({super.key, required this.navigateTo});
  @override Widget build(BuildContext context) => const Center(child: Text('Manage Users Page'));
}
class AdminDashboard extends StatelessWidget {
  final Function(String) navigateTo;
  const AdminDashboard({super.key, required this.navigateTo});
  @override Widget build(BuildContext context) => const Center(child: Text('Admin Dashboard'));
}
class EcoTrackSidebar extends StatelessWidget {
  final String currentPage;
  final Function(String) onNavigate;
  const EcoTrackSidebar({super.key, required this.currentPage, required this.onNavigate});
  @override Widget build(BuildContext context) => Container(width: 250, color: Colors.green.shade900, child: Center(child: Text('Sidebar', style: TextStyle(color: Colors.white))));
}
class AllComplaintsOverview extends StatelessWidget {
  final Function(String, {Complaint? complaint}) navigateTo;
  const AllComplaintsOverview({super.key, required this.navigateTo});
  @override Widget build(BuildContext context) => const Center(child: Text('Complaints Overview'));
}
class AssignWorkerPage extends StatelessWidget {
  final Complaint complaint;
  final VoidCallback navigateTo;
  const AssignWorkerPage({super.key, required this.complaint, required this.navigateTo});
  @override Widget build(BuildContext context) => Center(child: Text('Assign Worker Page for ${complaint.toString()}'));
}
*/
