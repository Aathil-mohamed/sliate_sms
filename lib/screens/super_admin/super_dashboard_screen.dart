import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../services/auth_service.dart';
import '../../services/firestore_service.dart';
import '../../core/theme.dart';
import '../../core/constants.dart';
import 'manage_admins_screen.dart';
import 'student_management_screen.dart';
import 'exam_results_screen.dart';
import 'timetable_management_screen.dart';
import 'analytics_screen.dart';
import 'id_card_hub_screen.dart';
import '../face_scan_screen.dart';
import '../dept_admin/qr_scanner_screen.dart';
import '../../core/ui/palette_switcher.dart';

class SuperDashboardScreen extends StatefulWidget {
  const SuperDashboardScreen({super.key});

  @override
  State<SuperDashboardScreen> createState() => _SuperDashboardScreenState();
}

class _SuperDashboardScreenState extends State<SuperDashboardScreen>
    with WidgetsBindingObserver {
  bool _isLoading = false;
  Map<String, Map<String, int>> _studentStats = {};

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadData());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _loadData();
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);
    try {
      final fs = Provider.of<FirestoreService>(context, listen: false);
      final stats = await fs.getStudentCountStats();
      setState(() {
        _studentStats = stats;
      });
    } catch (_) {} finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _logout() async {
    await Provider.of<AuthService>(context, listen: false).logout();
  }

  @override
  Widget build(BuildContext context) {
    final auth = Provider.of<AuthService>(context, listen: false);
    return Scaffold(
      backgroundColor: SlateTheme.background,
      body: RefreshIndicator(
        color: SlateTheme.primaryDeepIndigo,
        onRefresh: _loadData,
        child: CustomScrollView(
          slivers: [
            // ── Branded app bar ────────────────────────────────────────────
            SliverAppBar(
              expandedHeight: 180,
              pinned: true,
              backgroundColor: SlateTheme.primaryDeepIndigo,
              flexibleSpace: FlexibleSpaceBar(
                background: Container(
                  decoration: const BoxDecoration(
                    gradient: SlateTheme.backgroundGradient,
                  ),
                  child: SafeArea(
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    AppConstants.instituteName,
                                    style: TextStyle(
                                      color: SlateTheme.accentGold,
                                      fontSize: 22,
                                      fontWeight: FontWeight.bold,
                                      letterSpacing: 3,
                                    ),
                                  ),
                                  Text(
                                    'Super Admin Dashboard',
                                    style: TextStyle(
                                      color: Colors.white70,
                                      fontSize: 13,
                                    ),
                                  ),
                                ],
                              ),
                              Row(
                                children: [
                                  const PaletteSwitcherButton(),
                                  const SizedBox(width: 4),
                                  PopupMenuButton<String>(
                                icon: const CircleAvatar(
                                  backgroundColor: SlateTheme.accentGold,
                                  child: Icon(Icons.admin_panel_settings,
                                      color: SlateTheme.primaryDeepIndigo),
                                ),
                                onSelected: (v) {
                                  if (v == 'logout') _logout();
                                },
                                itemBuilder: (_) => [
                                  PopupMenuItem(
                                    value: 'info',
                                    enabled: false,
                                    child: Text(
                                      auth.adminName,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                        color: SlateTheme.primaryDeepIndigo,
                                      ),
                                    ),
                                  ),
                                  const PopupMenuDivider(),
                                  const PopupMenuItem(
                                    value: 'logout',
                                    child: Row(children: [
                                      Icon(Icons.logout, color: SlateTheme.error),
                                      SizedBox(width: 8),
                                      Text('Logout'),
                                    ]),
                                  ),
                                ],
                              ),
                                ],
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),
                          Text(
                            'Welcome back, ${auth.adminName}',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 20,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              actions: [
                IconButton(
                  icon: const Icon(Icons.refresh, color: Colors.white),
                  onPressed: _loadData,
                ),
              ],
            ),

            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // ── Enrollment Overview ──────────────────────────────────
                    const Text(
                      "Student Enrollment Overview",
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: SlateTheme.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 12),
                    if (_isLoading)
                      const SizedBox(
                        height: 120,
                        child: Center(child: CircularProgressIndicator()),
                      )
                    else ...[
                      // Department Cards Row
                      Column(
                        children: ['HND IT', 'HND E', 'HND A'].map((dept) {
                          final stats = _studentStats[dept] ?? {'total': 0, '1stYear': 0, '2ndYear': 0};
                          return Container(
                            margin: const EdgeInsets.only(bottom: 12),
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: SlateTheme.surface,
                              borderRadius: BorderRadius.circular(16),
                              boxShadow: const [
                                BoxShadow(
                                  color: SlateTheme.cardShadow,
                                  blurRadius: 6,
                                  offset: Offset(0, 2),
                                ),
                              ],
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      dept,
                                      style: const TextStyle(
                                        fontSize: 18,
                                        fontWeight: FontWeight.bold,
                                        color: SlateTheme.primaryDeepIndigo,
                                      ),
                                    ),
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                      decoration: BoxDecoration(
                                        color: SlateTheme.primaryDeepIndigo.withValues(alpha: 0.1),
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      child: Text(
                                        'Total: ${stats['total']}',
                                        style: const TextStyle(
                                          fontWeight: FontWeight.bold,
                                          color: SlateTheme.primaryDeepIndigo,
                                          fontSize: 13,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 12),
                                const Divider(height: 1),
                                const SizedBox(height: 12),
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                                  children: [
                                    Column(
                                      children: [
                                        const Text(
                                          '1st Year',
                                          style: TextStyle(
                                            fontSize: 12,
                                            color: SlateTheme.textSecondary,
                                          ),
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          '${stats['1stYear']}',
                                          style: const TextStyle(
                                            fontSize: 16,
                                            fontWeight: FontWeight.bold,
                                            color: SlateTheme.success,
                                          ),
                                        ),
                                      ],
                                    ),
                                    Column(
                                      children: [
                                        const Text(
                                          '2nd Year',
                                          style: TextStyle(
                                            fontSize: 12,
                                            color: SlateTheme.textSecondary,
                                          ),
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          '${stats['2ndYear']}',
                                          style: const TextStyle(
                                            fontSize: 16,
                                            fontWeight: FontWeight.bold,
                                            color: SlateTheme.accentDarkGold,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 12),
                    ],

                    // ── Quick Actions ────────────────────────────────────────
                    const Text(
                      'Quick Actions',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: SlateTheme.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 12),
                    GridView.count(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      crossAxisCount: 2,
                      mainAxisSpacing: 12,
                      crossAxisSpacing: 12,
                      childAspectRatio: 1.4,
                      children: [
                        _ActionCard(
                          icon: Icons.admin_panel_settings,
                          label: 'Manage Admins',
                          color: SlateTheme.primaryDeepIndigo,
                          onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                                builder: (_) => const ManageAdminsScreen()),
                          ).then((_) => _loadData()),
                        ),
                        _ActionCard(
                          icon: Icons.people_alt,
                          label: 'Student Directory',
                          color: const Color(0xFF8E44AD),
                          onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                                builder: (_) => const StudentManagementScreen()),
                          ).then((_) => _loadData()),
                        ),
                        _ActionCard(
                          icon: Icons.menu_book,
                          label: 'Exam Results',
                          color: Colors.blueAccent,
                          onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                                builder: (_) => const ExamResultsScreen()),
                          ).then((_) => _loadData()),
                        ),
                        _ActionCard(
                          icon: Icons.calendar_month,
                          label: 'Timetables',
                          color: Colors.teal,
                          onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                                builder: (_) => const TimetableManagementScreen()),
                          ).then((_) => _loadData()),
                        ),
                        _ActionCard(
                          icon: Icons.camera_alt,
                          label: 'Face Match / Scan',
                          color: SlateTheme.success,
                          onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                                builder: (_) => const FaceScanScreen()),
                          ).then((_) => _loadData()),
                        ),
                        _ActionCard(
                          icon: Icons.qr_code_scanner,
                          label: 'Scan Student QR',
                          color: SlateTheme.warning,
                          onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                                builder: (_) => const QrScannerScreen()),
                          ).then((_) => _loadData()),
                        ),
                        _ActionCard(
                          icon: Icons.bar_chart,
                          label: 'Analytics',
                          color: const Color(0xFF2980B9),
                          onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                                builder: (_) => const AnalyticsScreen()),
                          ),
                        ),
                        _ActionCard(
                          icon: Icons.badge,
                          label: 'Generate ID Cards',
                          color: SlateTheme.accentDarkGold,
                          onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                                builder: (_) => const IdCardHubScreen()),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Action card ─────────────────────────────────────────────────────────────
class _ActionCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  const _ActionCard({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 2,
      shadowColor: color.withValues(alpha: 0.2),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(color: color.withValues(alpha: 0.15), width: 1.5),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Colors.white,
                color.withValues(alpha: 0.03),
              ],
            ),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.1),
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, size: 28, color: color),
              ),
              const SizedBox(height: 10),
              Text(
                label,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                  color: color,
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

