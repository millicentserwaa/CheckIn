import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../models/measurement.dart';
import '../services/firestore_service.dart';
import '../theme/app_theme.dart';
import '../widgets/shared_widgets.dart';

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  List<Measurement> _measurements = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => _loading = true);
    final data = await FirestoreService.getMeasurements();
    if (mounted)
      setState(() {
        _measurements = data;
        _loading = false;
      });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('History'),
        actions: [
          IconButton(
            onPressed: _loadData,
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: _loading
          ? const Center(
              child: CircularProgressIndicator(color: AppTheme.primary),
            )
          : _measurements.isEmpty
          ? EmptyState(
              icon: Icons.history_rounded,
              title: 'No readings yet',
              subtitle: 'Take a measurement to see your history here.',
            )
          : RefreshIndicator(
              onRefresh: _loadData,
              color: AppTheme.primary,
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildSummaryCard(),
                    const SizedBox(height: 24),
                    _buildHeartRateTrend(),
                    const SizedBox(height: 24),
                    _buildRhythmStreak(),
                    const SizedBox(height: 24),
                    SectionHeader(
                      title: 'All Readings',
                      actionLabel: '${_measurements.length} total',
                    ),
                    const SizedBox(height: 16),
                    ..._measurements.map(
                      (m) => MeasurementTile(
                        rhythm: m.rhythm,
                        heartRate: m.heartRate,
                        confidence: m.confidence,
                        timestamp: m.timestamp,
                        afPrediction: m.afPrediction,
                      ),
                    ),
                  ],
                ),
              ),
            ),
    );
  }

  BoxDecoration _cardDecoration() => BoxDecoration(
    color: Theme.of(context).colorScheme.surface,
    borderRadius: BorderRadius.circular(20),
    border: Border.all(color: Theme.of(context).dividerColor),
  );

  Widget _buildSummaryCard() {
    final total = _measurements.length;
    final afCount = _measurements.where((m) => m.afPrediction == 1).length;
    final normalCount = total - afCount;
    final avgHR =
        _measurements.map((m) => m.heartRate).reduce((a, b) => a + b) / total;
    final afPercent = (afCount / total * 100).toStringAsFixed(0);
    final normalPercent = (normalCount / total * 100).toStringAsFixed(0);

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: _cardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Rhythm Summary',
            style: GoogleFonts.inter(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: Theme.of(context).colorScheme.onSurface,
            ),
          ),
          Text(
            'Based on $total total readings',
            style: GoogleFonts.inter(
              fontSize: 13,
              color: Theme.of(context).colorScheme.onSurface.withOpacity(0.6),
            ),
          ),
          const SizedBox(height: 20),
          _buildBar(
            'Normal',
            normalCount,
            normalPercent,
            AppTheme.success,
            total,
          ),
          const SizedBox(height: 16),
          _buildBar('Possible AF', afCount, afPercent, AppTheme.danger, total),
          const SizedBox(height: 16),
          const Divider(),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(
                Icons.favorite_rounded,
                color: AppTheme.danger,
                size: 16,
              ),
              const SizedBox(width: 6),
              Text(
                'Avg Heart Rate: ${avgHR.toStringAsFixed(0)} BPM',
                style: GoogleFonts.inter(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: Theme.of(context).colorScheme.onSurface,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildBar(
    String label,
    int count,
    String percent,
    Color color,
    int total,
  ) {
    final fraction = total > 0 ? count / total : 0.0;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              label,
              style: GoogleFonts.inter(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: Theme.of(context).colorScheme.onSurface,
              ),
            ),
            Text(
              '$count readings ($percent%)',
              style: GoogleFonts.inter(
                fontSize: 13,
                color: Theme.of(context).colorScheme.onSurface.withOpacity(0.6),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        ClipRRect(
          borderRadius: BorderRadius.circular(6),
          child: LinearProgressIndicator(
            value: fraction,
            minHeight: 10,
            backgroundColor: Theme.of(context).dividerColor,
            valueColor: AlwaysStoppedAnimation<Color>(color),
          ),
        ),
      ],
    );
  }

  Widget _buildHeartRateTrend() {
    final data = _measurements.take(10).toList().reversed.toList();
    final hrValues = data.map((m) => m.heartRate).toList();
    final minHR = hrValues.reduce((a, b) => a < b ? a : b);
    final maxHR = hrValues.reduce((a, b) => a > b ? a : b);
    final range = (maxHR - minHR).clamp(10.0, double.infinity);

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: _cardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Heart Rate Trend',
            style: GoogleFonts.inter(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: Theme.of(context).colorScheme.onSurface,
            ),
          ),
          Text(
            'Last ${data.length} readings',
            style: GoogleFonts.inter(
              fontSize: 13,
              color: Theme.of(context).colorScheme.onSurface.withOpacity(0.6),
            ),
          ),
          const SizedBox(height: 24),
          SizedBox(
            height: 120,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: data.asMap().entries.map((entry) {
                final m = entry.value;
                final normalized = (m.heartRate - minHR) / range;
                final isAF = m.afPrediction == 1;
                final color = isAF ? AppTheme.danger : AppTheme.primary;
                return Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 2),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        Text(
                          m.heartRate.toStringAsFixed(0),
                          style: GoogleFonts.inter(
                            fontSize: 9,
                            color: color,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Container(
                          height: 80 * normalized.clamp(0.1, 1.0),
                          decoration: BoxDecoration(
                            color: color.withOpacity(0.8),
                            borderRadius: BorderRadius.circular(4),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${m.timestamp.day}/${m.timestamp.month}',
                          style: GoogleFonts.inter(
                            fontSize: 9,
                            color: Theme.of(
                              context,
                            ).colorScheme.onSurface.withOpacity(0.6),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              _legendDot(AppTheme.primary, 'Normal'),
              const SizedBox(width: 16),
              _legendDot(AppTheme.danger, 'Possible AF'),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildRhythmStreak() {
    final data = _measurements.reversed.toList();
    int streak = 1;
    final latestIsNormal = data.last.afPrediction == 0;
    for (int i = data.length - 2; i >= 0; i--) {
      if ((data[i].afPrediction == 0) == latestIsNormal) {
        streak++;
      } else {
        break;
      }
    }

    final streakColor = latestIsNormal ? AppTheme.success : AppTheme.danger;
    final streakLabel = latestIsNormal
        ? '$streak consecutive Normal reading${streak > 1 ? 's' : ''}'
        : '$streak consecutive Possible AF reading${streak > 1 ? 's' : ''}';

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: _cardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Rhythm Streak',
            style: GoogleFonts.inter(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: Theme.of(context).colorScheme.onSurface,
            ),
          ),
          Text(
            'Each block = one reading, oldest → newest',
            style: GoogleFonts.inter(
              fontSize: 13,
              color: Theme.of(context).colorScheme.onSurface.withOpacity(0.6),
            ),
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 4,
            runSpacing: 4,
            children: data.map((m) {
              final isAF = m.afPrediction == 1;
              return Tooltip(
                message:
                    '${m.timestamp.day}/${m.timestamp.month}  ${m.heartRate.toStringAsFixed(0)} BPM  ${m.rhythm}',
                child: Container(
                  width: 20,
                  height: 20,
                  decoration: BoxDecoration(
                    color: isAF
                        ? AppTheme.danger.withOpacity(0.85)
                        : AppTheme.success.withOpacity(0.75),
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              _legendDot(AppTheme.success, 'Normal'),
              const SizedBox(width: 16),
              _legendDot(AppTheme.danger, 'Possible AF'),
            ],
          ),
          const SizedBox(height: 16),
          const Divider(),
          const SizedBox(height: 12),
          Row(
            children: [
              Icon(
                latestIsNormal
                    ? Icons.check_circle_outline
                    : Icons.warning_amber_rounded,
                color: streakColor,
                size: 20,
              ),
              const SizedBox(width: 10),
              Text(
                streakLabel,
                style: GoogleFonts.inter(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: streakColor,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _legendDot(Color color, String label) {
    return Row(
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 6),
        Text(
          label,
          style: GoogleFonts.inter(
            fontSize: 12,
            color: Theme.of(context).colorScheme.onSurface.withOpacity(0.6),
          ),
        ),
      ],
    );
  }
}
