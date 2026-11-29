import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../services/auth_service.dart';
import '../../services/firestore_service.dart';
import '../../core/theme.dart';
import '../register_student_screen.dart';
import '../face_scan_screen.dart';
import '../student_list_screen.dart';
import 'qr_scanner_screen.dart';
import '../super_admin/timetable_management_screen.dart';
import '../training/training_hub_screen.dart';
import '../../core/ui/palette_switcher.dart';
// ID card generation is Super Admin only — not imported here

class DeptDashboardScreen extends StatefulWidget {
  const DeptDashboardScreen({super.key});

  @override
  State<DeptDashboardScreen> createState() => _DeptDashboardScreenState();
}

class _DeptDashboardScreenState extends State<DeptDashboardScreen> with WidgetsBindingObserver {
  bool _isLoading = false;
  Map<String, int> _studentStats = {'total': 0, '1stYear': 0, '2ndYear': 0};

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadData();
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _loadData();
    }
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);
    try {
      final auth = Provider.of<AuthService>(context, listen: false);
      final fs = Provider.of<FirestoreService>(context, listen: false);
      final deptStats = await fs.getStudentCountStats();
      final myDept = auth.currentDepartment ?? 'HND IT';
      final stats = deptStats[myDept] ?? {'total': 0, '1stYear': 0, '2ndYear': 0};
      setState(() {
        _studentStats = stats;
      });
    } catch (e) {
      // Handle silently
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _logout() async {
    final authService = Provider.of<AuthService>(context, listen: false);
    await authService.logout();
  }

  @override
  Widget build(BuildContext context) {
    final auth = Provider.of<AuthService>(context, listen: false);
    final String deptName = auth.currentDepartment ?? 'HND IT';

    return Scaffold(
      appBar: AppBar(
        title: Text('$deptName Dashboard'),
        actions: [
          const PaletteSwitcherButton(),
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadData,
            tooltip: 'Refresh Data',
          ),
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: _logout,
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _loadData,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Card(
                elevation: 0,
                color: SlateTheme.primaryLighter,
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Row(
                    children: [
                      const Icon(Icons.school, size: 48, color: SlateTheme.primaryDeepIndigo),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Welcome, ${auth.adminName}!',
                              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: SlateTheme.primaryDeepIndigo),
                            ),
                            const SizedBox(height: 4),
                            Text('Department: $deptName', style: const TextStyle(color: SlateTheme.textSecondary)),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 24),
              Text('$deptName Enrollment Overview', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: SlateTheme.textPrimary)),
              const SizedBox(height: 12),
              
              if (_isLoading)
                const Center(child: CircularProgressIndicator())
              else
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    SizedBox(width: 105, child: _buildStatCard('1st Year', '${_studentStats['1stYear'] ?? 0}', SlateTheme.success)),
                    SizedBox(width: 105, child: _buildStatCard('2nd Year', '${_studentStats['2ndYear'] ?? 0}', SlateTheme.accentDarkGold)),
                    if (deptName == 'HND A') ...[
                      SizedBox(width: 105, child: _buildStatCard('3rd Year', '${_studentStats['3rdYear'] ?? 0}', Colors.teal)),
                      SizedBox(width: 105, child: _buildStatCard('4th Year', '${_studentStats['4thYear'] ?? 0}', Colors.indigo)),
                    ],
                    SizedBox(width: 105, child: _buildStatCard('Training', '${_studentStats['training'] ?? 0}', Colors.deepOrange)),
                    SizedBox(width: 105, child: _buildStatCard('Graduated', '${_studentStats['graduated'] ?? 0}', Colors.green)),
                    SizedBox(width: 105, child: _buildStatCard('Total', '${_studentStats['total'] ?? 0}', SlateTheme.primaryDeepIndigo)),
                  ],
                ),

              const SizedBox(height: 32),
              const Text('Management & Profile Scanning', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: SlateTheme.textPrimary)),
              const SizedBox(height: 12),
              
              GridView.count(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                crossAxisCount: 2,
                mainAxisSpacing: 12,
                crossAxisSpacing: 12,
                childAspectRatio: 1.4,
                children: [
                  _buildActionCard(Icons.business_center, 'Training Hub', Colors.deepOrange, () {
                    Navigator.push(context, MaterialPageRoute(builder: (_) => TrainingHubScreen(initialDepartment: deptName))).then((_) => _loadData());
                  }),
                  _buildActionCard(Icons.person_add, 'Register Student', SlateTheme.primaryDeepIndigo, () {
                    Navigator.push(context, MaterialPageRoute(builder: (_) => const RegisterStudentScreen())).then((_) => _loadData());
                  }),
                  _buildActionCard(Icons.camera_alt, 'Face Match / Scan', SlateTheme.success, () {
                    Navigator.push(context, MaterialPageRoute(builder: (_) => const FaceScanScreen())).then((_) => _loadData());
                  }),
                  _buildActionCard(Icons.qr_code_scanner, 'Scan Student QR', SlateTheme.warning, () {
                    Navigator.push(context, MaterialPageRoute(builder: (_) => const QrScannerScreen())).then((_) => _loadData());
                  }),
                  _buildActionCard(Icons.calendar_month, 'View Timetables', Colors.teal, () {
                    Navigator.push(context, MaterialPageRoute(builder: (_) => const TimetableManagementScreen(isReadOnly: true)));
                  }),
                  _buildActionCard(Icons.people, 'Student List', Colors.purple, () {
                    Navigator.push(context, MaterialPageRoute(builder: (_) => const StudentListScreen())).then((_) => _loadData());
                  }),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStatCard(String title, String value, Color color) {
    return Card(
      elevation: 2,
      shadowColor: color.withValues(alpha: 0.15),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(color: color.withValues(alpha: 0.15), width: 1),
      ),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Colors.white,
              color.withValues(alpha: 0.02),
            ],
          ),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 16),
        child: Column(
          children: [
            Text(
              title,
              style: const TextStyle(
                color: SlateTheme.textSecondary,
                fontSize: 12,
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                value,
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: color,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildActionCard(IconData icon, String title, Color color, VoidCallback onTap) {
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
                title,
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 13,
                  color: SlateTheme.textPrimary,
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
