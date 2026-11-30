import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart';
import '../../services/firestore_service.dart';
import '../../models/student_model.dart';
import '../../core/theme.dart';

class AnalyticsScreen extends StatefulWidget {
  const AnalyticsScreen({super.key});

  @override
  State<AnalyticsScreen> createState() => _AnalyticsScreenState();
}

class _AnalyticsScreenState extends State<AnalyticsScreen> {
  bool _isLoading = true;
  Map<String, int> _deptCounts = {};
  Map<String, int> _statusCounts = {};
  Map<String, int> _trendData = {};

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);
    try {
      final fs = Provider.of<FirestoreService>(context, listen: false);
      final results = await Future.wait([
        fs.getAttendanceTrendLastDays(7),
        fs.getAllStudents(),
      ]);
      _trendData = results[0] as Map<String, int>;

      final students = results[1] as List<Student>;
      _statusCounts = {};
      _deptCounts = {'HND IT': 0, 'HND E': 0, 'HND A': 0};

      for (final s in students) {
        final status = s.displayStatus;
        _statusCounts[status] = (_statusCounts[status] ?? 0) + 1;

        final dept = s.displayDepartment;
        _deptCounts[dept] = (_deptCounts[dept] ?? 0) + 1;
      }
    } catch (_) {} finally {
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: SlateTheme.background,
      appBar: AppBar(
        title: const Text('Analytics'),
        actions: [
          IconButton(icon: const Icon(Icons.refresh), onPressed: _loadData),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // ── Attendance Trend ───────────────────────────────────────
                  const _SectionTitle('Attendance Trend (Last 7 Days)'),
                  const SizedBox(height: 12),
                  _TrendBarChart(data: _trendData),
                  const SizedBox(height: 24),

                  // ── Students by Department ─────────────────────────────────
                  const _SectionTitle('Students by Department'),
                  const SizedBox(height: 12),
                  _DeptBarChart(deptCounts: _deptCounts),
                  const SizedBox(height: 24),

                  // ── Student Status ─────────────────────────────────────────
                  const _SectionTitle('Student Status'),
                  const SizedBox(height: 12),
                  _StatusCards(statusCounts: _statusCounts),
                  const SizedBox(height: 16),
                ],
              ),
            ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  final String text;
  const _SectionTitle(this.text);

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: const TextStyle(
        fontSize: 16,
        fontWeight: FontWeight.w600,
        color: SlateTheme.textPrimary,
      ),
    );
  }
}

class _TrendBarChart extends StatelessWidget {
  final Map<String, int> data;
  const _TrendBarChart({required this.data});

  @override
  Widget build(BuildContext context) {
    final sortedKeys = data.keys.toList()..sort();
    final bars = <BarChartGroupData>[];
    for (int i = 0; i < sortedKeys.length; i++) {
      bars.add(BarChartGroupData(
        x: i,
        barRods: [
          BarChartRodData(
            toY: data[sortedKeys[i]]!.toDouble(),
            color: SlateTheme.primaryDeepIndigo,
            width: 20,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(6)),
          ),
        ],
      ));
    }

    return Container(
      height: 200,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: SlateTheme.surface,
        borderRadius: BorderRadius.circular(16),
        boxShadow: const [
          BoxShadow(
              color: SlateTheme.cardShadow,
              blurRadius: 8,
              offset: Offset(0, 2)),
        ],
      ),
      child: BarChart(
        BarChartData(
          barGroups: bars,
          borderData: FlBorderData(show: false),
          gridData: const FlGridData(show: false),
          titlesData: FlTitlesData(
            leftTitles: const AxisTitles(
              sideTitles: SideTitles(showTitles: true, reservedSize: 30),
            ),
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                getTitlesWidget: (value, meta) {
                  final idx = value.toInt();
                  if (idx < 0 || idx >= sortedKeys.length) {
                    return const SizedBox();
                  }
                  try {
                    final date = DateTime.parse(sortedKeys[idx]);
                    return Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Text(
                        DateFormat('M/d').format(date),
                        style: const TextStyle(
                            fontSize: 10,
                            color: SlateTheme.textSecondary),
                      ),
                    );
                  } catch (_) {
                    return const SizedBox();
                  }
                },
              ),
            ),
            topTitles: const AxisTitles(
                sideTitles: SideTitles(showTitles: false)),
            rightTitles: const AxisTitles(
                sideTitles: SideTitles(showTitles: false)),
          ),
        ),
      ),
    );
  }
}

class _DeptBarChart extends StatelessWidget {
  final Map<String, int> deptCounts;
  const _DeptBarChart({required this.deptCounts});

  static const _colors = [
    SlateTheme.primaryDeepIndigo,
    SlateTheme.accentGold,
    SlateTheme.success,
  ];

  @override
  Widget build(BuildContext context) {
    final entries = deptCounts.entries.toList();
    final bars = List.generate(entries.length, (i) {
      return BarChartGroupData(
        x: i,
        barRods: [
          BarChartRodData(
            toY: entries[i].value.toDouble(),
            color: _colors[i % _colors.length],
            width: 30,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(6)),
          ),
        ],
      );
    });

    return Container(
      height: 200,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: SlateTheme.surface,
        borderRadius: BorderRadius.circular(16),
        boxShadow: const [
          BoxShadow(
              color: SlateTheme.cardShadow,
              blurRadius: 8,
              offset: Offset(0, 2)),
        ],
      ),
      child: BarChart(
        BarChartData(
          barGroups: bars,
          borderData: FlBorderData(show: false),
          gridData: const FlGridData(show: false),
          titlesData: FlTitlesData(
            leftTitles: const AxisTitles(
              sideTitles: SideTitles(showTitles: true, reservedSize: 30),
            ),
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                getTitlesWidget: (value, meta) {
                  final idx = value.toInt();
                  if (idx < 0 || idx >= entries.length) {
                    return const SizedBox();
                  }
                  return Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(
                      entries[idx].key,
                      style: const TextStyle(
                          fontSize: 10, color: SlateTheme.textSecondary),
                    ),
                  );
                },
              ),
            ),
            topTitles: const AxisTitles(
                sideTitles: SideTitles(showTitles: false)),
            rightTitles: const AxisTitles(
                sideTitles: SideTitles(showTitles: false)),
          ),
        ),
      ),
    );
  }
}

class _StatusCards extends StatelessWidget {
  final Map<String, int> statusCounts;
  const _StatusCards({required this.statusCounts});

  Color _colorFor(String status) {
    switch (status) {
      case 'Active': return SlateTheme.success;
      case 'Inactive': return SlateTheme.error;
      case 'Graduated': return SlateTheme.accentGold;
      default: return SlateTheme.textSecondary;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      children: statusCounts.entries.map((e) {
        final c = _colorFor(e.key);
        return Expanded(
          child: Container(
            margin: const EdgeInsets.only(right: 8),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: c.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: c.withValues(alpha: 0.3)),
            ),
            child: Column(
              children: [
                Text(
                  '${e.value}',
                  style: TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.bold,
                    color: c,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  e.key,
                  style: TextStyle(
                    fontSize: 12,
                    color: c,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        );
      }).toList(),
    );
  }
}
