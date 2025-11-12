import 'package:flutter/material.dart';

// --- The Settings Screen Itself ---
class SettingsScreen extends StatefulWidget {
  final Function(String) navigateTo;
  const SettingsScreen({super.key, required this.navigateTo});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  // Sample state variables for the interactive elements
  bool _themeModeSwitch = true;
  bool _notificationsSwitch = true;
  bool _twoFactorSwitch = false; // Initial state for 2FA

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: _buildAppBar(),
      body: SingleChildScrollView(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth:
                  850, // <-- Set maximum width for better desktop centering
            ),
            child: Padding(
              padding: const EdgeInsets.all(24.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // 1. User Profile Section
                  _buildProfileCard(),
                  const SizedBox(height: 30),

                  // 2. System Preferences Section
                  _buildSystemPreferences(),
                  const SizedBox(height: 30),

                  // 3. Account & Security Section
                  _buildAccountSecurity(),
                  const SizedBox(height: 30),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  // --- AppBar Widget ---
  AppBar _buildAppBar() {
    return AppBar(
      backgroundColor: const Color(0xFFE5F5E5),
      elevation: 0,
      title: const Row(
        children: [
          Icon(Icons.settings, color: Color(0xFF388E3C)),
          SizedBox(width: 8),
          Text(
            'Settings',
            style: TextStyle(
              color: Color(0xFF388E3C),
              fontWeight: FontWeight.bold,
              fontSize: 20,
            ),
          ),
          Spacer(),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () {},
          style: TextButton.styleFrom(
            backgroundColor: const Color(0xFF388E3C),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
            ),
          ),
          child: const Text(
            'Save Changes',
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
          ),
        ),
        const SizedBox(width: 8),
        // User profile image icon
        const Padding(
          padding: EdgeInsets.only(right: 16.0),
          child: CircleAvatar(
            // Placeholder: Replace with your image asset
            backgroundImage: AssetImage('assets/admin_user.png'),
          ),
        ),
      ],
    );
  }

  // --- Profile Card Widget ---
  Widget _buildProfileCard() {
    return Container(
      padding: const EdgeInsets.all(20.0),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.85),
        borderRadius: BorderRadius.circular(15.0),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.2),
            spreadRadius: 2,
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Manage your profile & system preferences',
            style: TextStyle(color: Colors.grey, fontSize: 14),
          ),
          const SizedBox(height: 20),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Profile Image Placeholder
              const CircleAvatar(
                radius: 40,
                // Placeholder: Replace with your image asset
                backgroundImage: AssetImage('assets/admin_user_large.png'),
              ),
              const SizedBox(width: 30),
              // Grid of TextFields and Dropdown
              Expanded(
                child: Column(
                  children: [
                    Row(
                      // Row 1: Full Name & Email Address
                      children: [
                        Expanded(
                          child: _buildTextField('Full Name', 'Admin User'),
                        ),
                        const SizedBox(width: 20),
                        Expanded(
                          child: _buildTextField(
                            'Email Address',
                            'admin@ecotrack.ai',
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 15),

                    Row(
                      // Row 2: Phone Number & Role
                      children: [
                        Expanded(
                          child: _buildTextField(
                            'Phone Number',
                            '+1 234 567 890',
                          ),
                        ),
                        const SizedBox(width: 20),
                        Expanded(
                          child: _buildDropdown('Role', 'Super Admin', [
                            'Super Admin',
                            'Admin',
                            'User',
                          ]),
                        ),
                      ],
                    ),
                    const SizedBox(height: 15),

                    // Row 3: Organization
                    _buildTextField('Organization', 'Ecotrack AI Inc.'),
                    const SizedBox(height: 30),

                    // Save and Cancel Buttons
                    Row(
                      mainAxisAlignment: MainAxisAlignment.start,
                      children: [
                        _buildProfileButton('Save', true, () {}),
                        const SizedBox(width: 15),
                        _buildProfileButton('Cancel', false, () {}),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // --- Helper for TextFields ---
  Widget _buildTextField(String label, String initialValue) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontSize: 12, color: Colors.grey)),
        const SizedBox(height: 4),
        TextFormField(
          initialValue: initialValue,
          decoration: InputDecoration(
            isDense: true,
            contentPadding: const EdgeInsets.symmetric(
              vertical: 10,
              horizontal: 12,
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8.0),
              borderSide: BorderSide(color: Colors.grey.shade300),
            ),
            filled: true,
            fillColor: Colors.grey.shade50,
          ),
        ),
      ],
    );
  }

  // --- Helper for Dropdown (Used in Profile section) ---
  Widget _buildDropdown(
    String label,
    String selectedValue,
    List<String> items,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontSize: 12, color: Colors.grey)),
        const SizedBox(height: 4),
        DropdownButtonFormField<String>(
          value: selectedValue,
          decoration: InputDecoration(
            isDense: true,
            contentPadding: const EdgeInsets.symmetric(
              vertical: 6,
              horizontal: 12,
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8.0),
              borderSide: BorderSide(color: Colors.grey.shade300),
            ),
            filled: true,
            fillColor: Colors.grey.shade50,
          ),
          items:
              items.map<DropdownMenuItem<String>>((String value) {
                return DropdownMenuItem<String>(
                  value: value,
                  child: Text(value),
                );
              }).toList(),
          onChanged: (String? newValue) {
            // Handle change
          },
        ),
      ],
    );
  }

  // --- Helper for Profile Buttons ---
  Widget _buildProfileButton(
    String text,
    bool isPrimary,
    VoidCallback onPressed,
  ) {
    return ElevatedButton(
      onPressed: onPressed,
      style: ElevatedButton.styleFrom(
        backgroundColor: isPrimary ? const Color(0xFF388E3C) : Colors.white,
        foregroundColor: isPrimary ? Colors.white : Colors.grey.shade700,
        elevation: isPrimary ? 4 : 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
          side:
              isPrimary
                  ? BorderSide.none
                  : BorderSide(color: Colors.grey.shade300),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      ),
      child: Text(text),
    );
  }

  // --- System Preferences Widget ---
  Widget _buildSystemPreferences() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'System Preferences',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: Colors.black87,
          ),
        ),
        const SizedBox(height: 15),
        Container(
          padding: const EdgeInsets.all(20.0),
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.85),
            borderRadius: BorderRadius.circular(15.0),
            boxShadow: [
              BoxShadow(
                color: Colors.grey.withOpacity(0.2),
                spreadRadius: 2,
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            children: [
              // Row: Default Dashboard View
              _buildPreferenceRow(
                'Default Dashboard View',
                _buildSimpleValueDropdown([
                  'Overview',
                  'Detail View',
                  'Summary',
                ], 'Overview'),
              ),
              const Divider(height: 25),

              // Row: Theme Mode
              _buildPreferenceRow(
                'Theme Mode',
                Switch(
                  value: _themeModeSwitch,
                  onChanged: (val) {
                    setState(() => _themeModeSwitch = val);
                  },
                  activeColor: Colors.green,
                ),
              ),
              const Divider(height: 25),

              // Row: Accent Color
              _buildPreferenceRow(
                'Accent Color',
                Row(
                  children: [
                    _buildColorCircle(Colors.orange),
                    _buildColorCircle(Colors.green, isSelected: true),
                    _buildColorCircle(Colors.blue),
                    _buildColorCircle(Colors.red),
                  ],
                ),
              ),
              const Divider(height: 25),

              // Row: Auto Data Refresh
              _buildPreferenceRow(
                'Auto Data Refresh',
                _buildSimpleValueDropdown([
                  'Every 10 mins',
                  'Every 5 mins',
                  'Every 30 mins',
                ], 'Every 10 mins'),
              ),
              const Divider(height: 25),

              // Row: Notifications
              _buildPreferenceRow(
                'Notifications',
                Switch(
                  value: _notificationsSwitch,
                  onChanged: (val) {
                    setState(() => _notificationsSwitch = val);
                  },
                  activeColor: Colors.green,
                ),
              ),
              const SizedBox(height: 20),

              // Apply Preferences Button
              Align(
                alignment: Alignment.centerRight,
                child: _buildProfileButton('Apply Preferences', true, () {}),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // --- Helper for Simple Dropdown in Preference Rows (Fix for assertion error)---
  Widget _buildSimpleValueDropdown(List<String> items, String selectedValue) {
    return DropdownButton<String>(
      value: selectedValue,
      icon: const Icon(Icons.keyboard_arrow_down, color: Colors.green),
      style: const TextStyle(color: Colors.black, fontSize: 16),
      underline: const SizedBox(), // Remove the underline
      items:
          items.map<DropdownMenuItem<String>>((String value) {
            return DropdownMenuItem<String>(value: value, child: Text(value));
          }).toList(),
      onChanged: (String? newValue) {
        // In a real app, you would use setState here to update the preference value.
      },
    );
  }

  // --- Helper for Preference Row Layout ---
  Widget _buildPreferenceRow(String label, Widget control) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: const TextStyle(fontSize: 16, color: Colors.black87),
        ),
        SizedBox(
          width: 150,
          child: Align(alignment: Alignment.centerRight, child: control),
        ),
      ],
    );
  }

  // --- Helper for Color Circles ---
  Widget _buildColorCircle(Color color, {bool isSelected = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4.0),
      child: Container(
        width: 20,
        height: 20,
        decoration: BoxDecoration(
          color: color,
          shape: BoxShape.circle,
          border: isSelected ? Border.all(color: Colors.black, width: 2) : null,
          boxShadow: [
            BoxShadow(
              color: color.withOpacity(0.5),
              blurRadius: 4,
              offset: const Offset(0, 2),
            ),
          ],
        ),
      ),
    );
  }

  // --- Account & Security Widget (FULL IMPLEMENTATION) ---
  Widget _buildAccountSecurity() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Account & Security',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: Colors.black87,
          ),
        ),
        const SizedBox(height: 15),
        Container(
          padding: const EdgeInsets.all(20.0),
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.85),
            borderRadius: BorderRadius.circular(15.0),
            boxShadow: [
              BoxShadow(
                color: Colors.grey.withOpacity(0.2),
                spreadRadius: 2,
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Change Password
              const Text(
                'Change Password',
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(child: _buildPasswordInput('Current Password')),
                  const SizedBox(width: 15),
                  Expanded(child: _buildPasswordInput('New Password')),
                  const SizedBox(width: 15),
                  Expanded(child: _buildPasswordInput('Confirm New Password')),
                ],
              ),
              const SizedBox(height: 30),

              // Two-Factor Authentication
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Two-Factor Authentication',
                        style: TextStyle(fontWeight: FontWeight.w600),
                      ),
                      Text(
                        'Add an extra layer of security to your account.',
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey.shade600,
                        ),
                      ),
                    ],
                  ),
                  Switch(
                    value: _twoFactorSwitch,
                    onChanged: (val) {
                      setState(() => _twoFactorSwitch = val);
                    },
                    activeColor: Colors.green,
                  ),
                ],
              ),
              const SizedBox(height: 30),

              // Recent Login Activity
              const Text(
                'Recent Login Activity',
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 10),
              _buildLoginTable(),
              const SizedBox(height: 20),

              // Deactivate Account Button
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton(
                  onPressed: () {},
                  style: TextButton.styleFrom(
                    backgroundColor: Colors.white,
                    foregroundColor: Colors.red,
                    side: const BorderSide(color: Colors.red, width: 1.5),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 12,
                    ),
                  ),
                  child: const Text('Deactivate Account'),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // --- Helper for Password Input ---
  Widget _buildPasswordInput(String hint) {
    return TextFormField(
      obscureText: true,
      decoration: InputDecoration(
        hintText: hint,
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(
          vertical: 10,
          horizontal: 12,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8.0),
          borderSide: BorderSide(color: Colors.grey.shade300),
        ),
        filled: true,
        fillColor: Colors.grey.shade50,
      ),
    );
  }

  // --- Helper for Login Activity Table ---
  Widget _buildLoginTable() {
    // Sample data
    final List<Map<String, String>> loginData = [
      {
        'date': 'Oct 25, 2025',
        'device': 'Chrome on macOS',
        'ip': '192.168.1.1',
        'location': 'New York, USA',
      },
      {
        'date': 'Oct 25, 2025',
        'device': 'Safari on iPhone',
        'ip': '10.0.0.5',
        'location': 'San Francisco, USA',
      },
    ];

    // Headers
    const List<String> headers = ['DATE', 'DEVICE', 'IP ADDRESS', 'LOCATION'];

    return Table(
      columnWidths: const {
        0: FlexColumnWidth(1.2),
        1: FlexColumnWidth(2.5),
        2: FlexColumnWidth(1.5),
        3: FlexColumnWidth(2.0),
      },
      children: [
        // Table Header Row
        TableRow(
          decoration: BoxDecoration(
            color: Colors.grey.shade100,
            border: Border(bottom: BorderSide(color: Colors.grey.shade300)),
          ),
          children:
              headers
                  .map(
                    (header) => Padding(
                      padding: const EdgeInsets.symmetric(
                        vertical: 8.0,
                        horizontal: 8.0,
                      ),
                      child: Text(
                        header,
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                          color: Colors.grey.shade600,
                        ),
                      ),
                    ),
                  )
                  .toList(),
        ),
        // Data Rows
        ...loginData.map(
          (data) => TableRow(
            children: [
              _buildTableCell(data['date']!),
              _buildTableCell(data['device']!),
              _buildTableCell(data['ip']!),
              _buildTableCell(data['location']!),
            ],
          ),
        ),
      ],
    );
  }

  // Helper for consistent table cell padding
  Widget _buildTableCell(String text) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10.0, horizontal: 8.0),
      child: Text(text, style: const TextStyle(fontSize: 14)),
    );
  }
}
