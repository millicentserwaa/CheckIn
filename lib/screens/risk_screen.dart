import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../models/measurement.dart';
import '../models/user_profile.dart';
import '../services/firestore_service.dart';
import '../services/risk_service.dart';
import '../services/tts_service.dart';
import '../theme/app_theme.dart';
import '../widgets/shared_widgets.dart';
import '../widgets/tts_button.dart';

class RiskScreen extends StatefulWidget {
  const RiskScreen({super.key});

  @override
  State<RiskScreen> createState() => _RiskScreenState();
}

class _RiskScreenState extends State<RiskScreen> {
  final TtsService _ttsService = TtsService();

  UserProfile? _profile;
  List<Measurement> _measurements = [];
  bool _loading = true;
  bool _actionsExpanded = true;
  bool _lifestyleExpanded = false;

  @override
  void initState() {
    super.initState();
    _ttsService.init();
    _loadData();
  }

  @override
  void dispose() {
    _ttsService.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    setState(() => _loading = true);
    final profile = await FirestoreService.getUserProfile();
    final measurements = await FirestoreService.getMeasurements();
    if (!mounted) return;
    setState(() {
      _profile = profile;
      _measurements = measurements;
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Stroke Risk'),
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
          : _profile == null
          ? EmptyState(
              icon: Icons.shield_outlined,
              title: 'No profile found',
              subtitle:
                  'Please complete your profile in settings to see your stroke risk assessment.',
            )
          : SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildScoreCard(_profile!),
                  const SizedBox(height: 20),
                  _buildScoreBreakdown(_profile!),
                  const SizedBox(height: 20),
                  _buildCombinedAnalysis(_profile!),
                  const SizedBox(height: 16),
                  _buildActionsCard(_profile!),
                  const SizedBox(height: 16),
                  _buildLifestyleCard(_profile!),
                  const SizedBox(height: 20),
                  _buildDisclaimer(),
                ],
              ),
            ),
    );
  }

  Widget _buildScoreCard(UserProfile profile) {
    final score = profile.strokeRiskScore;
    final riskLevel = profile.strokeRiskLevel;
    final color = AppTheme.riskColor(riskLevel);
    final description = RiskService.getRiskDescription(profile);

    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [color.withOpacity(0.15), color.withOpacity(0.05)],
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'CHA\u2082DS\u2082-VASc Score',
                    style: GoogleFonts.inter(
                      fontSize: 13,
                      color: Theme.of(
                        context,
                      ).colorScheme.onSurface.withOpacity(0.6),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Text(
                        '$riskLevel Risk',
                        style: GoogleFonts.inter(
                          fontSize: 22,
                          fontWeight: FontWeight.w700,
                          color: color,
                        ),
                      ),
                      const SizedBox(width: 8),
                      TtsButton(
                        onSpeak: () => _ttsService.speakRiskScore(profile),
                      ),
                    ],
                  ),
                ],
              ),
              Container(
                width: 72,
                height: 72,
                decoration: BoxDecoration(
                  color: color.withOpacity(0.15),
                  shape: BoxShape.circle,
                  border: Border.all(color: color.withOpacity(0.4), width: 2),
                ),
                child: Center(
                  child: Text(
                    '$score',
                    style: GoogleFonts.inter(
                      fontSize: 32,
                      fontWeight: FontWeight.w700,
                      color: color,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            description,
            style: GoogleFonts.inter(
              fontSize: 14,
              color: Theme.of(context).colorScheme.onSurface.withOpacity(0.6),
              height: 1.6,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildScoreBreakdown(UserProfile profile) {
    final items = [
      _ScoreItem(
        'Heart Failure',
        profile.hasHeartFailure ? 1 : 0,
        profile.hasHeartFailure,
      ),
      _ScoreItem(
        'Hypertension',
        profile.hasHypertension ? 1 : 0,
        profile.hasHypertension,
      ),
      _ScoreItem(
        'Age ${profile.age} years',
        profile.age >= 75
            ? 2
            : profile.age >= 65
            ? 1
            : 0,
        profile.age >= 65,
        note: profile.age >= 75
            ? '(+2 for age \u226575)'
            : profile.age >= 65
            ? '(+1 for age 65\u201374)'
            : '(no points below 65)',
      ),
      _ScoreItem('Diabetes', profile.hasDiabetes ? 1 : 0, profile.hasDiabetes),
      _ScoreItem(
        'Prior Stroke / TIA',
        profile.hasPriorStroke ? 2 : 0,
        profile.hasPriorStroke,
        note: profile.hasPriorStroke ? '(+2 double weight)' : null,
      ),
      _ScoreItem(
        'Vascular Disease',
        profile.hasVascularDisease ? 1 : 0,
        profile.hasVascularDisease,
      ),
      _ScoreItem(
        'Female Sex',
        profile.gender == 'Female' ? 1 : 0,
        profile.gender == 'Female',
      ),
    ];

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Theme.of(context).dividerColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Score Breakdown',
            style: GoogleFonts.inter(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: Theme.of(context).colorScheme.onSurface,
            ),
          ),
          const SizedBox(height: 16),
          ...items.map((item) => _buildScoreRow(item)),
          const Divider(height: 24),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Total Score',
                style: GoogleFonts.inter(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: Theme.of(context).colorScheme.onSurface,
                ),
              ),
              Text(
                '${profile.strokeRiskScore} / 9',
                style: GoogleFonts.inter(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.primary,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildScoreRow(_ScoreItem item) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          Container(
            width: 24,
            height: 24,
            decoration: BoxDecoration(
              color: item.active
                  ? AppTheme.primary.withOpacity(0.1)
                  : AppTheme.divider.withOpacity(0.5),
              shape: BoxShape.circle,
            ),
            child: Icon(
              item.active ? Icons.check_rounded : Icons.remove_rounded,
              size: 14,
              color: item.active ? AppTheme.primary : AppTheme.textSecondary,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.label,
                  style: GoogleFonts.inter(
                    fontSize: 14,
                    color: item.active
                        ? AppTheme.textPrimary
                        : AppTheme.textSecondary,
                    fontWeight: item.active ? FontWeight.w600 : FontWeight.w400,
                  ),
                ),
                if (item.note != null)
                  Text(
                    item.note!,
                    style: GoogleFonts.inter(
                      fontSize: 12,
                      color: Theme.of(
                        context,
                      ).colorScheme.onSurface.withOpacity(0.6),
                    ),
                  ),
              ],
            ),
          ),
          Text(
            item.active ? '+${item.points}' : '0',
            style: GoogleFonts.inter(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: item.active ? AppTheme.primary : AppTheme.textSecondary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCombinedAnalysis(UserProfile profile) {
    final state = RiskService.getCombinedState(profile, _measurements);
    final interpretation = RiskService.getCombinedInterpretation(
      profile,
      _measurements,
    );
    final stateLabel = RiskService.getCombinedStateLabel(state);
    final bannerColor = _stateColor(state);
    final afBurden = RiskService.getAFBurden(_measurements);
    final afCount = _measurements.where((m) => m.afPrediction == 1).length;
    final totalCount = _measurements.length;
    final chaLabel = profile.strokeRiskLevel;

    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.surface,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: Theme.of(context).dividerColor),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'AF Burden',
                      style: GoogleFonts.inter(
                        fontSize: 12,
                        color: Theme.of(
                          context,
                        ).colorScheme.onSurface.withOpacity(0.6),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      '${afBurden.toStringAsFixed(0)}%',
                      style: GoogleFonts.inter(
                        fontSize: 26,
                        fontWeight: FontWeight.w700,
                        color: afBurden >= 20
                            ? AppTheme.danger
                            : AppTheme.success,
                      ),
                    ),
                    const SizedBox(height: 6),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: LinearProgressIndicator(
                        value: (afBurden / 100).clamp(0.0, 1.0),
                        minHeight: 6,
                        backgroundColor: Theme.of(context).dividerColor,
                        color: afBurden >= 20
                            ? AppTheme.danger
                            : AppTheme.success,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '$afCount of $totalCount readings flagged',
                      style: GoogleFonts.inter(
                        fontSize: 11,
                        color: Theme.of(
                          context,
                        ).colorScheme.onSurface.withOpacity(0.6),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.surface,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: Theme.of(context).dividerColor),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'CHA\u2082DS\u2082-VASc',
                      style: GoogleFonts.inter(
                        fontSize: 12,
                        color: Theme.of(
                          context,
                        ).colorScheme.onSurface.withOpacity(0.6),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      '${profile.strokeRiskScore} / 9',
                      style: GoogleFonts.inter(
                        fontSize: 26,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.riskColor(chaLabel),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: AppTheme.riskColor(chaLabel).withOpacity(0.12),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        '$chaLabel Risk',
                        style: GoogleFonts.inter(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: AppTheme.riskColor(chaLabel),
                        ),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      profile.gender == 'Female'
                          ? 'High if score \u22653'
                          : 'High if score \u22652',
                      style: GoogleFonts.inter(
                        fontSize: 11,
                        color: Theme.of(
                          context,
                        ).colorScheme.onSurface.withOpacity(0.6),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: bannerColor.withOpacity(0.1),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: bannerColor.withOpacity(0.35),
              width: 1.5,
            ),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: bannerColor.withOpacity(0.15),
                  shape: BoxShape.circle,
                ),
                child: Icon(_stateIcon(state), color: bannerColor, size: 20),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      stateLabel,
                      style: GoogleFonts.inter(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: bannerColor,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      interpretation,
                      style: GoogleFonts.inter(
                        fontSize: 13,
                        color: Theme.of(context).colorScheme.onSurface,
                        height: 1.5,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildActionsCard(UserProfile profile) {
    final actions = RiskService.getActions(profile, _measurements);

    return Container(
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Theme.of(context).dividerColor),
      ),
      child: Column(
        children: [
          InkWell(
            onTap: () => setState(() => _actionsExpanded = !_actionsExpanded),
            borderRadius: BorderRadius.circular(20),
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: AppTheme.primary.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(
                      Icons.checklist_rounded,
                      color: AppTheme.primary,
                      size: 18,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'What to do next',
                      style: GoogleFonts.inter(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: Theme.of(context).colorScheme.onSurface,
                      ),
                    ),
                  ),
                  TtsButton(
                    onSpeak: () => _ttsService.speakRecommendations(actions),
                  ),
                  const SizedBox(width: 8),
                  Icon(
                    _actionsExpanded
                        ? Icons.keyboard_arrow_up_rounded
                        : Icons.keyboard_arrow_down_rounded,
                    color: Theme.of(
                      context,
                    ).colorScheme.onSurface.withOpacity(0.6),
                  ),
                ],
              ),
            ),
          ),
          if (_actionsExpanded)
            Padding(
              padding: const EdgeInsets.only(left: 20, right: 20, bottom: 20),
              child: Column(
                children: actions
                    .asMap()
                    .entries
                    .map(
                      (e) => _buildListItem(
                        number: e.key + 1,
                        text: e.value,
                        color: AppTheme.primary,
                        onSpeak: () => _ttsService.speakSingleRecommendation(
                          e.key + 1,
                          e.value,
                        ),
                      ),
                    )
                    .toList(),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildLifestyleCard(UserProfile profile) {
    final tips = RiskService.getLifestyleTips(profile, _measurements);

    return Container(
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Theme.of(context).dividerColor),
      ),
      child: Column(
        children: [
          InkWell(
            onTap: () =>
                setState(() => _lifestyleExpanded = !_lifestyleExpanded),
            borderRadius: BorderRadius.circular(20),
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: AppTheme.success.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(
                      Icons.favorite_outline_rounded,
                      color: AppTheme.success,
                      size: 18,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Lifestyle tips',
                      style: GoogleFonts.inter(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: Theme.of(context).colorScheme.onSurface,
                      ),
                    ),
                  ),
                  TtsButton(
                    onSpeak: () => _ttsService.speakRecommendations(tips),
                  ),
                  const SizedBox(width: 8),
                  Icon(
                    _lifestyleExpanded
                        ? Icons.keyboard_arrow_up_rounded
                        : Icons.keyboard_arrow_down_rounded,
                    color: Theme.of(
                      context,
                    ).colorScheme.onSurface.withOpacity(0.6),
                  ),
                ],
              ),
            ),
          ),
          if (_lifestyleExpanded)
            Padding(
              padding: const EdgeInsets.only(left: 20, right: 20, bottom: 20),
              child: Column(
                children: tips
                    .asMap()
                    .entries
                    .map(
                      (e) => _buildListItem(
                        number: e.key + 1,
                        text: e.value,
                        color: AppTheme.success,
                        onSpeak: () async => _ttsService
                            .speakSingleRecommendation(e.key + 1, e.value),
                      ),
                    )
                    .toList(),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildListItem({
    required int number,
    required String text,
    required Color color,
    required Future<void> Function() onSpeak,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 26,
            height: 26,
            decoration: BoxDecoration(
              color: color.withOpacity(0.1),
              shape: BoxShape.circle,
            ),
            child: Center(
              child: Text(
                '$number',
                style: GoogleFonts.inter(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: color,
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              text,
              style: GoogleFonts.inter(
                fontSize: 14,
                color: Theme.of(context).colorScheme.onSurface.withOpacity(0.6),
                height: 1.6,
              ),
            ),
          ),
          const SizedBox(width: 8),
          TtsButton(size: 18, onSpeak: onSpeak),
        ],
      ),
    );
  }

  Widget _buildDisclaimer() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Theme.of(context).dividerColor),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.info_outline_rounded,
            size: 18,
            color: Theme.of(context).colorScheme.onSurface.withOpacity(0.6),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'This assessment is for screening purposes only and does not constitute medical advice. '
              'Always consult a qualified healthcare professional for diagnosis and treatment.',
              style: GoogleFonts.inter(
                fontSize: 12,
                color: Theme.of(context).colorScheme.onSurface.withOpacity(0.6),
                height: 1.6,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Color _stateColor(CombinedRiskState state) {
    switch (state) {
      case CombinedRiskState.lowBurdenLowScore:
        return AppTheme.success;
      case CombinedRiskState.lowBurdenHighScore:
        return AppTheme.warning;
      case CombinedRiskState.highBurdenLowScore:
        return const Color(0xFFE65100);
      case CombinedRiskState.highBurdenHighScore:
        return AppTheme.danger;
    }
  }

  IconData _stateIcon(CombinedRiskState state) {
    switch (state) {
      case CombinedRiskState.lowBurdenLowScore:
        return Icons.check_circle_outline_rounded;
      case CombinedRiskState.lowBurdenHighScore:
        return Icons.warning_amber_rounded;
      case CombinedRiskState.highBurdenLowScore:
        return Icons.monitor_heart_outlined;
      case CombinedRiskState.highBurdenHighScore:
        return Icons.emergency_rounded;
    }
  }
}

class _ScoreItem {
  final String label;
  final int points;
  final bool active;
  final String? note;

  _ScoreItem(this.label, this.points, this.active, {this.note});
}
