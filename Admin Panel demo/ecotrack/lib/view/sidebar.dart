import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';

import 'admin_login_screen.dart';

class EcoTrackSidebar extends StatefulWidget {
  final String currentPage;
  final Function(String) onNavigate;

  const EcoTrackSidebar({
    super.key,
    required this.currentPage,
    required this.onNavigate,
  });

  @override
  State<EcoTrackSidebar> createState() => _EcoTrackSidebarState();
}

class _EcoTrackSidebarState extends State<EcoTrackSidebar> {
  String? hoveredItem;

  void handleLogout(BuildContext context) {
    showDialog(
      context: context,
      builder:
          (context) => AlertDialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            title: const Row(
              children: [
                Icon(Icons.logout, color: Color(0xFFEF4444)),
                SizedBox(width: 12),
                Text('Confirm Logout'),
              ],
            ),
            content: const Text(
              'Are you sure you want to logout from your account?',
              style: TextStyle(fontSize: 14),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text(
                  'Cancel',
                  style: TextStyle(color: Color(0xFF6B7280)),
                ),
              ),
              ElevatedButton(
                onPressed: () {
                  Navigator.pop(context); // dialog बंद करा

                  // Login page वर navigate करा (सगळे pages remove करून)
                  Navigator.of(context).pushAndRemoveUntil(
                    PageRouteBuilder(
                      pageBuilder:
                          (context, animation, secondaryAnimation) =>
                              const AdminLoginScreen(),
                      transitionsBuilder:
                          (context, animation, secondaryAnimation, child) =>
                              FadeTransition(opacity: animation, child: child),
                      transitionDuration: const Duration(milliseconds: 600),
                    ),
                    (route) => false, // सगळे previous routes remove होतील
                  );
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFEF4444),
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                child: const Text('Logout'),
              ),
            ],
          ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final menuItems = [
      {
        'title': 'Dashboard',
        'icon': FontAwesomeIcons.chartLine,
        'color': const Color(0xFF10B981),
      },
      {
        'title': 'Add Worker',
        'icon': FontAwesomeIcons.userPlus,
        'color': const Color(0xFF3B82F6),
      },
      {
        'title': 'Manage Users',
        'icon': FontAwesomeIcons.usersGear,
        'color': const Color(0xFF8B5CF6),
      },
      {
        'title': 'Complaints Overview',
        'icon': FontAwesomeIcons.triangleExclamation,
        'color': const Color(0xFFF59E0B),
      },
      // {
      //   'title': 'Marketplace Management',
      //   'icon': FontAwesomeIcons.shop,
      //   'color': const Color(0xFFEC4899),
      // },
      // {
      //   'title': 'Analytics & Reports',
      //   'icon': FontAwesomeIcons.chartBar,
      //   'color': const Color(0xFF06B6D4),
      // },
      // {
      //   'title': 'Wallet / Transactions',
      //   'icon': FontAwesomeIcons.wallet,
      //   'color': const Color(0xFF84CC16),
      // },
      {
        'title': 'Settings',
        'icon': FontAwesomeIcons.gear,
        'color': const Color(0xFF6B7280),
      },
      {
        'title': 'Help & Support',
        'icon': FontAwesomeIcons.circleQuestion,
        'color': const Color(0xFF0EA5E9),
      },
      {
        'title': 'About Us',
        'icon': FontAwesomeIcons.circleInfo,
        'color': const Color(0xFF14B8A6),
      },
      {
        'title': 'Logout',
        'icon': FontAwesomeIcons.rightFromBracket,
        'color': const Color(0xFFEF4444),
      },
    ];

    return Container(
      width: 280,
      decoration: BoxDecoration(
        color: const Color(0xFFFAFAFA),
        border: Border(
          right: BorderSide(color: Colors.grey.shade200, width: 1),
        ),
      ),
      child: Column(
        children: [
          // Header Section
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: Colors.white,
              border: Border(
                bottom: BorderSide(color: Colors.grey.shade200, width: 1),
              ),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: const Color(0xFF10B981),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(
                    Icons.eco_rounded,
                    color: Colors.white,
                    size: 24,
                  ),
                ),
                const SizedBox(width: 12),
                const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      "EcoTrack AI",
                      style: TextStyle(
                        color: Color(0xFF111827),
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.3,
                      ),
                    ),
                    SizedBox(height: 2),
                    Text(
                      "Admin Dashboard",
                      style: TextStyle(
                        color: Color(0xFF6B7280),
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          // Menu Items
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 16),
              itemCount: menuItems.length,
              itemBuilder: (context, index) {
                final item = menuItems[index];
                final title = item['title'] as String;
                final icon = item['icon'] as IconData;
                final color = item['color'] as Color;
                final isSelected = widget.currentPage == title;
                final isHovered = hoveredItem == title;
                final isLogout = title == 'Logout';

                return Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: MouseRegion(
                    onEnter: (_) => setState(() => hoveredItem = title),
                    onExit: (_) => setState(() => hoveredItem = null),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      curve: Curves.easeInOut,
                      decoration: BoxDecoration(
                        color:
                            isSelected
                                ? color.withOpacity(0.1)
                                : (isHovered
                                    ? const Color(0xFFF3F4F6)
                                    : Colors.transparent),
                        borderRadius: BorderRadius.circular(10),
                        border:
                            isSelected
                                ? Border.all(
                                  color: color.withOpacity(0.3),
                                  width: 1,
                                )
                                : null,
                      ),
                      child: Material(
                        color: Colors.transparent,
                        child: InkWell(
                          onTap: () {
                            if (isLogout) {
                              handleLogout(context);
                            } else {
                              widget.onNavigate(title);
                            }
                          },
                          borderRadius: BorderRadius.circular(10),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 12,
                            ),
                            child: Row(
                              children: [
                                Container(
                                  width: 36,
                                  height: 36,
                                  decoration: BoxDecoration(
                                    color:
                                        isSelected
                                            ? color
                                            : color.withOpacity(0.1),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Center(
                                    child: FaIcon(
                                      icon,
                                      size: 16,
                                      color: isSelected ? Colors.white : color,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Text(
                                    title,
                                    style: TextStyle(
                                      color:
                                          isSelected
                                              ? const Color(0xFF111827)
                                              : const Color(0xFF374151),
                                      fontSize: 14,
                                      fontWeight:
                                          isSelected
                                              ? FontWeight.w600
                                              : FontWeight.w500,
                                      letterSpacing: -0.2,
                                    ),
                                  ),
                                ),
                                if (isSelected)
                                  Container(
                                    width: 6,
                                    height: 6,
                                    decoration: BoxDecoration(
                                      color: color,
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),

          // Footer - User Profile
          Container(
            margin: const EdgeInsets.all(12),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.grey.shade200, width: 1),
            ),
            child: Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: const Color(0xFF10B981),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Center(
                    child: Text(
                      'AD',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        "Admin User",
                        style: TextStyle(
                          color: Color(0xFF111827),
                          fontWeight: FontWeight.w600,
                          fontSize: 13,
                        ),
                      ),
                      SizedBox(height: 2),
                      Text(
                        "admin@ecotrack.ai",
                        style: TextStyle(
                          color: Color(0xFF6B7280),
                          fontSize: 11,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                Icon(Icons.more_vert, color: Colors.grey.shade400, size: 18),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
