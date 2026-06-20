// lib/view/about_us_page.dart
import 'package:flutter/material.dart';

class AboutUsPage extends StatefulWidget {
  final Function(String) navigateTo;
  const AboutUsPage({super.key, required this.navigateTo});

  @override
  State<AboutUsPage> createState() => _AboutUsPageState();
}

class _AboutUsPageState extends State<AboutUsPage>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _fadeAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );
    _fadeAnimation = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeInOut,
    );
    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final isMobile = size.width < 768;

    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFFE8F5E9), Color(0xFFF1F8F4)],
          ),
        ),
        child: SingleChildScrollView(
          padding: EdgeInsets.all(isMobile ? 16 : 36),
          child: FadeTransition(
            opacity: _fadeAnimation,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Breadcrumb
                _buildBreadcrumb(),
                SizedBox(height: isMobile ? 20 : 32),

                // Header Banner
                _buildHeaderBanner(isMobile),
                SizedBox(height: isMobile ? 24 : 32),

                // About Project + Tech Stack
                isMobile
                    ? Column(
                      children: [
                        _buildAboutProjectCard(isMobile),
                        const SizedBox(height: 20),
                        _buildTechStackCard(isMobile),
                      ],
                    )
                    : Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          flex: 2,
                          child: _buildAboutProjectCard(isMobile),
                        ),
                        const SizedBox(width: 20),
                        Expanded(child: _buildTechStackCard(isMobile)),
                      ],
                    ),
                SizedBox(height: isMobile ? 24 : 32),

                // Our Guide
                _buildOurGuideCard(isMobile),
                SizedBox(height: isMobile ? 24 : 32),

                // Our Team
                _buildOurTeamCard(isMobile),
                SizedBox(height: isMobile ? 24 : 32),

                // Footer
                _buildFooterCard(isMobile),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildBreadcrumb() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.03),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          GestureDetector(
            onTap: () => widget.navigateTo('Dashboard'),
            child: Text(
              'Dashboard',
              style: TextStyle(
                color: Colors.blue.shade700,
                fontSize: 14,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          Icon(Icons.chevron_right, size: 18, color: Colors.grey[400]),
          Text(
            'About Us',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: Colors.grey[800],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeaderBanner(bool isMobile) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(isMobile ? 24 : 40),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF1B5E20), Color(0xFF2E7D32), Color(0xFF4CAF50)],
        ),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF4CAF50).withOpacity(0.3),
            blurRadius: 25,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child:
          isMobile
              ? Column(
                children: [
                  _buildHeaderIcon(),
                  const SizedBox(height: 20),
                  _buildHeaderText(),
                ],
              )
              : Row(
                children: [
                  _buildHeaderIcon(),
                  const SizedBox(width: 32),
                  Expanded(child: _buildHeaderText()),
                ],
              ),
    );
  }

  Widget _buildHeaderIcon() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.15),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withOpacity(0.3), width: 1.5),
      ),
      child: const Icon(Icons.eco_rounded, color: Colors.white, size: 56),
    );
  }

  Widget _buildHeaderText() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'EcoTrack AI',
          style: TextStyle(
            fontSize: 36,
            fontWeight: FontWeight.bold,
            color: Colors.white,
            letterSpacing: -1,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'Empowering a Sustainable Future with Smart Technology 🌍',
          style: TextStyle(
            fontSize: 16,
            color: Colors.white.withOpacity(0.85),
            fontWeight: FontWeight.w400,
            height: 1.5,
          ),
        ),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.2),
            borderRadius: BorderRadius.circular(20),
          ),
          child: const Text(
            '🏆 Admin Dashboard v1.0.0',
            style: TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w600,
              fontSize: 13,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildCard({required Widget child}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(28),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
        border: Border.all(color: Colors.grey[100]!, width: 1),
      ),
      child: child,
    );
  }

  Widget _buildSectionHeader(String title, IconData icon, Color color) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: color.withOpacity(0.1),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon, color: color, size: 22),
        ),
        const SizedBox(width: 14),
        Text(
          title,
          style: TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.bold,
            color: Colors.grey[800],
            letterSpacing: -0.5,
          ),
        ),
      ],
    );
  }

  Widget _buildAboutProjectCard(bool isMobile) {
    return _buildCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildSectionHeader(
            'About the Project',
            Icons.info_outline_rounded,
            const Color(0xFF4CAF50),
          ),
          const SizedBox(height: 20),
          Text(
            'EcoTrack AI is an eco-technology initiative designed to help citizens monitor, report, and reduce environmental pollution. The app integrates AI, Firebase, and real-time data to build cleaner, greener cities.',
            style: TextStyle(
              fontSize: 15,
              color: Colors.grey[600],
              height: 1.7,
            ),
          ),
          const SizedBox(height: 20),
          // Feature highlights
          ...[
            (
              '🗺️ Real-time complaint mapping with Google Maps',
              const Color(0xFF2196F3),
            ),
            (
              '📊 Live analytics & performance tracking',
              const Color(0xFF4CAF50),
            ),
            (
              '👥 Multi-role management (Admin, Citizen, Worker)',
              const Color(0xFF9C27B0),
            ),
            (
              '☁️ Cloudinary media storage integration',
              const Color(0xFFFF9800),
            ),
          ].map(
            (item) => Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Row(
                children: [
                  Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: item.$2,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      item.$1,
                      style: TextStyle(
                        fontSize: 14,
                        color: Colors.grey[700],
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTechStackCard(bool isMobile) {
    final techs = [
      {
        'icon': Icons.phone_android,
        'color': const Color(0xFF2196F3),
        'label': 'Flutter',
      },
      {
        'icon': Icons.local_fire_department,
        'color': const Color(0xFFFF9800),
        'label': 'Firebase',
      },
      {
        'icon': Icons.psychology_rounded,
        'color': const Color(0xFF9C27B0),
        'label': 'AI/ML',
      },
      {
        'icon': Icons.cloud_rounded,
        'color': const Color(0xFF00BCD4),
        'label': 'Cloudinary',
      },
      {
        'icon': Icons.map_rounded,
        'color': const Color(0xFF4CAF50),
        'label': 'Google Maps',
      },
      {
        'icon': Icons.payment_rounded,
        'color': const Color(0xFF3F51B5),
        'label': 'Razorpay',
      },
    ];

    return _buildCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildSectionHeader(
            'Tech Stack',
            Icons.code_rounded,
            const Color(0xFF2196F3),
          ),
          const SizedBox(height: 20),
          GridView.count(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisCount: 3,
            mainAxisSpacing: 16,
            crossAxisSpacing: 16,
            childAspectRatio: 1.1,
            children:
                techs.map((tech) {
                  final color = tech['color'] as Color;
                  return Container(
                    decoration: BoxDecoration(
                      color: color.withOpacity(0.08),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: color.withOpacity(0.2),
                        width: 1.5,
                      ),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(tech['icon'] as IconData, color: color, size: 28),
                        const SizedBox(height: 8),
                        Text(
                          tech['label'] as String,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: Colors.grey[700],
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  );
                }).toList(),
          ),
        ],
      ),
    );
  }

  Widget _buildOurGuideCard(bool isMobile) {
    return _buildCard(
      child: Column(
        children: [
          _buildSectionHeader(
            'Our Guide',
            Icons.person_outline_rounded,
            const Color(0xFF9C27B0),
          ),
          const SizedBox(height: 24),
          isMobile
              ? Column(
                children: [
                  _buildGuideAvatar(),
                  const SizedBox(height: 20),
                  _buildGuideInfo(),
                ],
              )
              : Row(
                children: [
                  _buildGuideAvatar(),
                  const SizedBox(width: 28),
                  Expanded(child: _buildGuideInfo()),
                ],
              ),
        ],
      ),
    );
  }

  Widget _buildGuideAvatar() {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: const LinearGradient(
          colors: [Color(0xFF9C27B0), Color(0xFF4CAF50)],
        ),
      ),
      child: CircleAvatar(
        radius: 55,
        backgroundColor: Colors.grey[200],
        child: ClipOval(
          child: Image.asset(
            'assets/images/Shashi_sir.jpg',
            width: 110,
            height: 110,
            fit: BoxFit.cover,
            errorBuilder:
                (context, error, stackTrace) =>
                    const Icon(Icons.person, size: 55, color: Colors.grey),
          ),
        ),
      ),
    );
  }

  Widget _buildGuideInfo() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Mr. Shashi Bagal',
          style: TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.bold,
            color: Color(0xFF212121),
          ),
        ),
        const SizedBox(height: 4),
        Text(
          'Project Guide • Core2Web',
          style: TextStyle(
            fontSize: 14,
            color: Colors.green[700],
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 12),
        Text(
          'Under the valuable guidance of Mr. Shashi Bagal from Core2Web, this project was shaped with real-world insights and professional mentorship.',
          style: TextStyle(fontSize: 14, color: Colors.grey[600], height: 1.6),
        ),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                const Color(0xFF4CAF50).withOpacity(0.1),
                const Color(0xFF9C27B0).withOpacity(0.1),
              ],
            ),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: const Color(0xFF4CAF50).withOpacity(0.3),
              width: 1,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.code_sharp, color: Color(0xFF388E3C), size: 20),
              const SizedBox(width: 8),
              Text(
                'Core2Web — Full Stack & App Development',
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                  color: Colors.grey[700],
                  fontSize: 13,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildOurTeamCard(bool isMobile) {
    final members = [
      {
        'name': 'Kunal Adhal',
        'role': 'Project Lead',
        'image': 'assets/images/kunal_Adhal.jpg',
        'color': const Color(0xFF2196F3),
      },
      {
        'name': 'Aniket Pawar',
        'role': 'Backend Developer',
        'image': 'assets/images/Aniket_Pawar.png',
        'color': const Color(0xFF4CAF50),
      },
      {
        'name': 'Aditya Khedkar',
        'role': 'AI Engineer',
        'image': 'assets/images/Aditya_Khedkar.jpg',
        'color': const Color(0xFF9C27B0),
      },
      {
        'name': 'Aditya Salunke',
        'role': 'UI/UX Developer',
        'image': 'assets/images/Aditya_salunke.jpg',
        'color': const Color(0xFFFF9800),
      },
    ];

    return _buildCard(
      child: Column(
        children: [
          _buildSectionHeader(
            'Our Team',
            Icons.group_outlined,
            const Color(0xFFFF9800),
          ),
          const SizedBox(height: 24),
          GridView.count(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisCount: isMobile ? 2 : 4,
            mainAxisSpacing: 20,
            crossAxisSpacing: 20,
            childAspectRatio: isMobile ? 0.85 : 0.9,
            children:
                members.map((member) {
                  final color = member['color'] as Color;
                  return Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: color.withOpacity(0.05),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: color.withOpacity(0.2),
                        width: 1.5,
                      ),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(3),
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: LinearGradient(
                              colors: [color, color.withOpacity(0.6)],
                            ),
                          ),
                          child: CircleAvatar(
                            radius: 36,
                            backgroundColor: Colors.grey[200],
                            child: ClipOval(
                              child: Image.asset(
                                member['image'] as String,
                                width: 72,
                                height: 72,
                                fit: BoxFit.cover,
                                errorBuilder:
                                    (context, error, stackTrace) => Icon(
                                      Icons.person,
                                      size: 36,
                                      color: color,
                                    ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          member['name'] as String,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                            color: Color(0xFF212121),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          member['role'] as String,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: color,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  );
                }).toList(),
          ),
        ],
      ),
    );
  }

  Widget _buildFooterCard(bool isMobile) {
    return _buildCard(
      child: Column(
        children: [
          const Icon(Icons.eco_rounded, color: Color(0xFF4CAF50), size: 40),
          const SizedBox(height: 12),
          const Text(
            'EcoTrack AI',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: Color(0xFF212121),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            '© 2025 EcoTrack AI  •  Built with ❤ by Team EcoTrack',
            style: TextStyle(color: Colors.grey[500], fontSize: 13),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),
          Text(
            'Flutter Web  •  Firebase  •  Cloudinary  •  Google Maps',
            style: TextStyle(color: Colors.grey[400], fontSize: 12),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 24),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _buildSocialBtn(Icons.email_rounded, const Color(0xFF0077B5)),
              const SizedBox(width: 12),
              _buildSocialBtn(Icons.code_rounded, const Color(0xFF333333)),
              const SizedBox(width: 12),
              _buildSocialBtn(
                Icons.camera_alt_rounded,
                const Color(0xFFE4405F),
              ),
            ],
          ),
          const SizedBox(height: 24),
          ElevatedButton.icon(
            onPressed: () => widget.navigateTo('Dashboard'),
            icon: const Icon(Icons.dashboard_rounded, size: 18),
            label: const Text('Back to Dashboard'),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF4CAF50),
              foregroundColor: Colors.white,
              elevation: 0,
              padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 14),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSocialBtn(IconData icon, Color color) {
    return Container(
      width: 44,
      height: 44,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: color.withOpacity(0.3),
            blurRadius: 8,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Icon(icon, color: Colors.white, size: 20),
    );
  }
}
