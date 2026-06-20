// help_support_page.dart
import 'package:flutter/material.dart';

class HelpSupportPage extends StatefulWidget {
  final Function(String) navigateTo;
  const HelpSupportPage({super.key, required this.navigateTo});

  @override
  State<HelpSupportPage> createState() => _HelpSupportPageState();
}

class _HelpSupportPageState extends State<HelpSupportPage> {
  final List<Map<String, dynamic>> _faqs = [
    {
      'question': 'How do I assign a complaint to a worker?',
      'answer':
          'Go to Complaints Overview, click the assign icon (👤+) next to any complaint, and select a worker from the list.',
      'icon': Icons.assignment_ind_rounded,
      'color': Color(0xFF2196F3),
      'isExpanded': false,
    },
    {
      'question': 'How do I add a new worker?',
      'answer':
          'Click "Add Worker" in the top navbar or sidebar. Fill in the worker details and submit the form.',
      'icon': Icons.person_add_rounded,
      'color': Color(0xFF4CAF50),
      'isExpanded': false,
    },
    {
      'question': 'How do I suspend or warn a user?',
      'answer':
          'Go to Manage Users, find the user, click the eye icon to view details, then use the Warning or Suspend buttons.',
      'icon': Icons.warning_amber_rounded,
      'color': Color(0xFFFF9800),
      'isExpanded': false,
    },
    {
      'question': 'Why is the map not showing complaints?',
      'answer':
          'Ensure the Google Maps API key is configured in web/index.html and the Maps JavaScript API is enabled in Google Cloud Console.',
      'icon': Icons.map_rounded,
      'color': Color(0xFF9C27B0),
      'isExpanded': false,
    },
    {
      'question': 'How do I filter complaints by status or category?',
      'answer':
          'Go to Complaints Overview page. Use the Status and Category dropdowns and click Apply to filter.',
      'icon': Icons.filter_list_rounded,
      'color': Color(0xFF00BCD4),
      'isExpanded': false,
    },
    {
      'question': 'How does the worker suspension work?',
      'answer':
          'When you suspend a worker, they are marked as Suspended in Firestore for 2 minutes, after which they are automatically re-enabled.',
      'icon': Icons.block_rounded,
      'color': Color(0xFFE53935),
      'isExpanded': false,
    },
  ];

  final List<Map<String, dynamic>> _contactCards = [
    {
      'title': 'Email Support',
      'subtitle': 'support@ecotrack.ai',
      'description': 'Get a response within 24 hours',
      'icon': Icons.email_rounded,
      'color': Color(0xFF2196F3),
    },
    {
      'title': 'Documentation',
      'subtitle': 'docs.ecotrack.ai',
      'description': 'Full admin guide & API docs',
      'icon': Icons.menu_book_rounded,
      'color': Color(0xFF4CAF50),
    },
    {
      'title': 'Report a Bug',
      'subtitle': 'GitHub Issues',
      'description': 'Submit technical issues',
      'icon': Icons.bug_report_rounded,
      'color': Color(0xFFFF9800),
    },
  ];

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
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Breadcrumb
              _buildBreadcrumb(),
              SizedBox(height: isMobile ? 20 : 32),

              // Header Banner
              _buildHeaderBanner(isMobile),
              SizedBox(height: isMobile ? 24 : 36),

              // Quick Links
              _buildSectionTitle(
                'Quick Navigation',
                Icons.explore_rounded,
                const Color(0xFF4CAF50),
              ),
              const SizedBox(height: 16),
              _buildQuickLinks(isMobile),
              SizedBox(height: isMobile ? 24 : 36),

              // FAQ Section
              _buildSectionTitle(
                'Frequently Asked Questions',
                Icons.help_outline_rounded,
                const Color(0xFF2196F3),
              ),
              const SizedBox(height: 16),
              _buildFAQSection(),
              SizedBox(height: isMobile ? 24 : 36),

              // Contact / Support Cards
              _buildSectionTitle(
                'Contact & Resources',
                Icons.contact_support_rounded,
                const Color(0xFF9C27B0),
              ),
              const SizedBox(height: 16),
              _buildContactCards(isMobile),
              const SizedBox(height: 36),

              // Version Info
              _buildVersionCard(),
            ],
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
            'Help & Support',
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
      padding: EdgeInsets.all(isMobile ? 24 : 36),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF2E7D32), Color(0xFF4CAF50), Color(0xFF81C784)],
        ),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF4CAF50).withOpacity(0.3),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '👋 How can we help you?',
                  style: TextStyle(
                    fontSize: isMobile ? 22 : 28,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                    letterSpacing: -0.5,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Find answers, guides, and support for the EcoTrack Admin Dashboard.',
                  style: TextStyle(
                    fontSize: isMobile ? 13 : 15,
                    color: Colors.white.withOpacity(0.85),
                    fontWeight: FontWeight.w400,
                  ),
                ),
              ],
            ),
          ),
          if (!isMobile) ...[
            const SizedBox(width: 24),
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.15),
                borderRadius: BorderRadius.circular(20),
              ),
              child: const Icon(
                Icons.support_agent_rounded,
                color: Colors.white,
                size: 56,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildSectionTitle(String title, IconData icon, Color color) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: color.withOpacity(0.1),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, color: color, size: 20),
        ),
        const SizedBox(width: 12),
        Text(
          title,
          style: const TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            letterSpacing: -0.5,
          ),
        ),
      ],
    );
  }

  Widget _buildQuickLinks(bool isMobile) {
    final links = [
      {
        'label': 'Dashboard',
        'icon': Icons.dashboard_rounded,
        'color': const Color(0xFF4CAF50),
        'route': 'Dashboard',
      },
      {
        'label': 'Manage Users',
        'icon': Icons.people_rounded,
        'color': const Color(0xFF9C27B0),
        'route': 'Manage Users',
      },
      {
        'label': 'Complaints',
        'icon': Icons.assignment_rounded,
        'color': const Color(0xFFFF9800),
        'route': 'Complaints Overview',
      },
      {
        'label': 'Settings',
        'icon': Icons.settings_rounded,
        'color': const Color(0xFF2196F3),
        'route': 'Settings',
      },
    ];

    return GridView.count(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisCount: isMobile ? 2 : 4,
      mainAxisSpacing: 12,
      crossAxisSpacing: 12,
      childAspectRatio: isMobile ? 1.4 : 1.6,
      children:
          links.map((link) {
            final color = link['color'] as Color;
            return GestureDetector(
              onTap: () => widget.navigateTo(link['route'] as String),
              child: Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: color.withOpacity(0.2), width: 1.5),
                  boxShadow: [
                    BoxShadow(
                      color: color.withOpacity(0.1),
                      blurRadius: 15,
                      offset: const Offset(0, 5),
                    ),
                  ],
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [color, color.withOpacity(0.8)],
                        ),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(
                        link['icon'] as IconData,
                        color: Colors.white,
                        size: 24,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      link['label'] as String,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: Colors.grey[800],
                      ),
                    ),
                  ],
                ),
              ),
            );
          }).toList(),
    );
  }

  Widget _buildFAQSection() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 20,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        children:
            _faqs.asMap().entries.map((entry) {
              final index = entry.key;
              final faq = entry.value;
              final isLast = index == _faqs.length - 1;
              final color = faq['color'] as Color;

              return Column(
                children: [
                  Theme(
                    data: Theme.of(
                      context,
                    ).copyWith(dividerColor: Colors.transparent),
                    child: ExpansionTile(
                      tilePadding: const EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 4,
                      ),
                      childrenPadding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
                      leading: Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: color.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Icon(
                          faq['icon'] as IconData,
                          color: color,
                          size: 20,
                        ),
                      ),
                      title: Text(
                        faq['question'] as String,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF212121),
                        ),
                      ),
                      iconColor: color,
                      collapsedIconColor: Colors.grey[500],
                      children: [
                        Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: color.withOpacity(0.05),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: color.withOpacity(0.15),
                              width: 1,
                            ),
                          ),
                          child: Text(
                            faq['answer'] as String,
                            style: TextStyle(
                              fontSize: 14,
                              color: Colors.grey[700],
                              height: 1.6,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (!isLast)
                    Divider(height: 1, color: Colors.grey[100], indent: 20),
                ],
              );
            }).toList(),
      ),
    );
  }

  Widget _buildContactCards(bool isMobile) {
    return GridView.count(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisCount: isMobile ? 1 : 3,
      mainAxisSpacing: 16,
      crossAxisSpacing: 16,
      childAspectRatio: isMobile ? 3.5 : 2.2,
      children:
          _contactCards.map((card) {
            final color = card['color'] as Color;
            return Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: color.withOpacity(0.2), width: 1.5),
                boxShadow: [
                  BoxShadow(
                    color: color.withOpacity(0.08),
                    blurRadius: 15,
                    offset: const Offset(0, 5),
                  ),
                ],
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [color, color.withOpacity(0.8)],
                      ),
                      borderRadius: BorderRadius.circular(12),
                      boxShadow: [
                        BoxShadow(
                          color: color.withOpacity(0.3),
                          blurRadius: 10,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Icon(
                      card['icon'] as IconData,
                      color: Colors.white,
                      size: 24,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          card['title'] as String,
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF212121),
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          card['subtitle'] as String,
                          style: TextStyle(
                            fontSize: 13,
                            color: color,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        Text(
                          card['description'] as String,
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.grey[500],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            );
          }).toList(),
    );
  }

  Widget _buildVersionCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey[200]!, width: 1),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: Colors.grey[100],
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(
              Icons.info_outline_rounded,
              color: Colors.grey[600],
              size: 22,
            ),
          ),
          const SizedBox(width: 16),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'EcoTrack Admin Dashboard',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF212121),
                ),
              ),
              Text(
                'Version 1.0.0  •  Flutter Web  •  Firebase + Cloudinary',
                style: TextStyle(fontSize: 12, color: Colors.grey[500]),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
