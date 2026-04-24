import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../models/measurement.dart';
import '../models/user_profile.dart';
import '../services/firestore_service.dart';
import '../services/tts_service.dart';
import '../theme/app_theme.dart';
import '../widgets/tts_button.dart';

class HealthTipsScreen extends StatefulWidget {
  const HealthTipsScreen({super.key});

  @override
  State<HealthTipsScreen> createState() => _HealthTipsScreenState();
}

class _HealthTipsScreenState extends State<HealthTipsScreen> {
  final TtsService _ttsService = TtsService();

  UserProfile? _profile;
  Measurement? _latestMeasurement;
  List<Measurement> _measurements = [];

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
    final profile = await FirestoreService.getUserProfile();
    final measurements = await FirestoreService.getMeasurements();
    if (!mounted) return;
    setState(() {
      _profile = profile;
      _measurements = measurements;
      _latestMeasurement = measurements.isNotEmpty ? measurements.first : null;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Health Tips')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildPersonalisedBanner(),
            const SizedBox(height: 8),
            _buildCitationNote(),
            const SizedBox(height: 24),
            _buildCategory(
              icon: Icons.favorite_rounded,
              color: AppTheme.danger,
              title: 'Atrial Fibrillation',
              tips: _afTips(),
            ),
            const SizedBox(height: 20),
            _buildCategory(
              icon: Icons.shield_rounded,
              color: AppTheme.primary,
              title: 'Stroke Prevention',
              tips: _strokeTips(),
            ),
            const SizedBox(height: 20),
            _buildCategory(
              icon: Icons.restaurant_rounded,
              color: Colors.orange,
              title: 'Diet & Nutrition',
              tips: _dietTips(),
              personalised:
                  _profile?.hasHypertension == true ||
                  _profile?.hasDiabetes == true,
              personalisedNote: _profile?.hasHypertension == true
                  ? 'Tailored for hypertension management.'
                  : _profile?.hasDiabetes == true
                  ? 'Tailored for diabetes management.'
                  : null,
            ),
            const SizedBox(height: 20),
            _buildCategory(
              icon: Icons.directions_run_rounded,
              color: Colors.green,
              title: 'Physical Activity',
              tips: _activityTips(),
            ),
            const SizedBox(height: 20),
            _buildCategory(
              icon: Icons.medication_rounded,
              color: Colors.purple,
              title: 'Medication Adherence',
              tips: _medicationTips(),
              personalised:
                  _profile?.hasHypertension == true ||
                  _profile?.hasDiabetes == true ||
                  _profile?.hasPriorStroke == true,
              personalisedNote:
                  'Consistent medication use is critical given your conditions.',
            ),
            const SizedBox(height: 20),
            _buildCategory(
              icon: Icons.no_drinks_rounded,
              color: Colors.brown,
              title: 'Alcohol & Smoking',
              tips: _lifestyleTips(),
            ),
            const SizedBox(height: 20),
            _buildCategory(
              icon: Icons.bedtime_rounded,
              color: Colors.indigo,
              title: 'Sleep & Stress',
              tips: _sleepTips(),
            ),
            const SizedBox(height: 20),
            _buildCategory(
              icon: Icons.local_hospital_rounded,
              color: AppTheme.danger,
              title: 'Emergency Signs',
              tips: _emergencyTips(),
            ),
            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }

  Widget _buildPersonalisedBanner() {
    final isAF = _latestMeasurement?.afPrediction == 1;
    final riskLevel = _profile?.strokeRiskLevel ?? 'Unknown';
    final riskScore = _profile?.strokeRiskScore ?? 0;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppTheme.primary, AppTheme.primary.withOpacity(0.8)],
        ),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Personalised for your results',
            style: GoogleFonts.inter(
              fontSize: 12,
              color: Colors.white.withOpacity(0.8),
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              _buildBannerBadge(
                isAF ? 'Possible AF' : 'Normal',
                isAF ? AppTheme.danger : AppTheme.success,
                isAF ? Icons.warning_amber_rounded : Icons.check_circle_rounded,
              ),
              const SizedBox(width: 8),
              if (_profile != null) ...[
                _buildBannerBadge(
                  'Score $riskScore',
                  Colors.white.withOpacity(0.3),
                  Icons.shield_outlined,
                ),
                const SizedBox(width: 8),
                _buildBannerBadge(
                  '$riskLevel Risk',
                  AppTheme.riskColor(riskLevel).withOpacity(0.8),
                  Icons.monitor_heart_outlined,
                ),
              ],
            ],
          ),
          const SizedBox(height: 8),
          Text(
            'Tips marked with ! are most relevant based on your latest reading.',
            style: GoogleFonts.inter(
              fontSize: 11,
              color: Colors.white.withOpacity(0.7),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBannerBadge(String label, Color color, IconData icon) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withOpacity(0.2),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withOpacity(0.5)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: Colors.white),
          const SizedBox(width: 4),
          Text(
            label,
            style: GoogleFonts.inter(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: Colors.white,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCitationNote() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Theme.of(context).dividerColor),
      ),
      child: Row(
        children: [
          Icon(
            Icons.info_outline_rounded,
            size: 14,
            color: Theme.of(context).colorScheme.onSurface.withOpacity(0.6),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              'All tips are based on WHO, ESC, JNC 8, ADA, and Ghana Standard Treatment Guidelines. '
              'This app does not replace professional medical advice.',
              style: GoogleFonts.inter(
                fontSize: 11,
                color: Theme.of(context).colorScheme.onSurface.withOpacity(0.6),
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCategory({
    required IconData icon,
    required Color color,
    required String title,
    required List<_Tip> tips,
    bool personalised = false,
    String? personalisedNote,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, color: color, size: 20),
            const SizedBox(width: 8),
            Text(
              title,
              style: GoogleFonts.inter(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: Theme.of(context).colorScheme.onSurface,
              ),
            ),
            if (personalised) ...[
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: AppTheme.primary.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: AppTheme.primary.withOpacity(0.3)),
                ),
                child: Text(
                  '✦ Personalised',
                  style: GoogleFonts.inter(
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.primary,
                  ),
                ),
              ),
            ],
          ],
        ),
        if (personalisedNote != null) ...[
          const SizedBox(height: 6),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: AppTheme.primary.withOpacity(0.06),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              personalisedNote,
              style: GoogleFonts.inter(fontSize: 11, color: AppTheme.primary),
            ),
          ),
        ],
        const SizedBox(height: 10),
        ...tips.map((tip) => _buildTipTile(tip)),
      ],
    );
  }

  Widget _buildTipTile(_Tip tip) {
    final isHighlighted = tip.priority && _isRelevant(tip);

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: isHighlighted
            ? AppTheme.danger.withOpacity(0.06)
            : Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isHighlighted
              ? AppTheme.danger.withOpacity(0.3)
              : Theme.of(context).dividerColor,
        ),
      ),
      child: ExpansionTile(
        tilePadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        childrenPadding: const EdgeInsets.only(left: 16, right: 16, bottom: 16),
        collapsedBackgroundColor: Colors.transparent,
        backgroundColor: Colors.transparent,
        leading: isHighlighted
            ? const Icon(
                Icons.priority_high_rounded,
                color: AppTheme.danger,
                size: 18,
              )
            : null,
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            TtsButton(
              size: 18,
              onSpeak: () => _ttsService.speakHealthTip(tip.title, tip.content),
            ),
            const SizedBox(width: 4),
            Icon(
              Icons.expand_more_rounded,
              color: Theme.of(context).colorScheme.onSurface.withOpacity(0.6),
              size: 20,
            ),
          ],
        ),
        title: Text(
          tip.title,
          style: GoogleFonts.inter(
            fontSize: 14,
            fontWeight: isHighlighted ? FontWeight.w700 : FontWeight.w500,
            color: isHighlighted
                ? AppTheme.danger
                : Theme.of(context).colorScheme.onSurface,
          ),
        ),
        children: [
          Text(
            tip.content,
            style: GoogleFonts.inter(
              fontSize: 13,
              color: Theme.of(context).colorScheme.onSurface.withOpacity(0.6),
              height: 1.6,
            ),
          ),
          if (tip.reference != null) ...[
            const SizedBox(height: 8),
            Text(
              'Ref: ${tip.reference}',
              style: GoogleFonts.inter(
                fontSize: 11,
                color: Theme.of(context).colorScheme.onSurface.withOpacity(0.6),
                fontStyle: FontStyle.italic,
              ),
            ),
          ],
        ],
      ),
    );
  }

  bool _isRelevant(_Tip tip) {
    final isAF = _latestMeasurement?.afPrediction == 1;
    final riskLevel = _profile?.strokeRiskLevel ?? 'Low';
    if (tip.relevantForAF && isAF) return true;
    if (tip.relevantForHighRisk && riskLevel == 'High') return true;
    if (tip.relevantForHypertension && _profile?.hasHypertension == true)
      return true;
    return false;
  }

  List<_Tip> _afTips() => [
    _Tip(
      title: 'Know the symptoms of AF',
      content:
          'Atrial fibrillation symptoms include palpitations, shortness of breath, '
          'dizziness, fatigue, and chest discomfort. Some people have no symptoms at all.',
      reference: 'ESC Guidelines on Atrial Fibrillation, 2020',
    ),
    _Tip(
      title: 'When to go to hospital immediately',
      content:
          'Seek emergency care if you experience sudden severe chest pain, '
          'difficulty breathing, fainting, sudden weakness or numbness on one side.',
      priority: true,
      relevantForAF: true,
      reference: 'Ghana Standard Treatment Guidelines, 7th Ed.',
    ),
    _Tip(
      title: 'Take anticoagulant medication as prescribed',
      content:
          'If prescribed blood thinners for AF, take them exactly as directed. '
          'Never stop without consulting your doctor.',
      reference: 'ESC Guidelines on Atrial Fibrillation, 2020',
    ),
    _Tip(
      title: 'Avoid AF triggers',
      content:
          'Common AF triggers include excessive alcohol, caffeine, stress, and lack of sleep.',
      reference: 'ESC Guidelines on Atrial Fibrillation, 2020',
    ),
  ];

  List<_Tip> _strokeTips() => [
    _Tip(
      title: 'FAST — Recognise stroke instantly',
      content:
          'Face drooping, Arm weakness, Speech difficulty, Time to call emergency services.',
      priority: true,
      relevantForHighRisk: true,
      reference: 'WHO Stroke Guidelines',
    ),
    _Tip(
      title: 'Control your blood pressure',
      content:
          'High blood pressure is the most important modifiable risk factor for stroke. '
          'Target below 130/80 mmHg.',
      priority: true,
      relevantForHypertension: true,
      reference: 'JNC 8 Guidelines',
    ),
    _Tip(
      title: 'Attend all follow-up appointments',
      content:
          'Regular check-ups allow your doctor to monitor risk factors and adjust treatment.',
      reference: 'Ghana Standard Treatment Guidelines, 7th Ed.',
    ),
  ];

  List<_Tip> _dietTips() => [
    _Tip(
      title: 'Reduce salt intake',
      content:
          'Limit salt to less than 5g per day. Avoid processed foods which are high in sodium.',
      priority: true,
      relevantForHypertension: true,
      reference: 'WHO Guidelines on Sodium Intake, 2012',
    ),
    _Tip(
      title: 'Eat heart-healthy fats',
      content:
          'Choose unsaturated fats from avocado, nuts, and fish. Avoid trans fats.',
      reference: 'ADA Standards of Medical Care, 2023',
    ),
    _Tip(
      title: 'Manage blood sugar through diet',
      content:
          'Choose low-glycaemic foods. Limit sugary drinks and refined carbohydrates.',
      reference: 'ADA Standards of Medical Care, 2023',
    ),
  ];

  List<_Tip> _activityTips() => [
    _Tip(
      title: 'Aim for 150 minutes of moderate exercise per week',
      content:
          'Brisk walking, cycling, or swimming 30 minutes a day, 5 days a week.',
      reference: 'WHO Global Guidelines on Physical Activity, 2020',
    ),
    _Tip(
      title: 'Avoid prolonged sitting',
      content: 'Take a short walk or stretch every 30-60 minutes.',
      reference: 'WHO Global Guidelines on Physical Activity, 2020',
    ),
  ];

  List<_Tip> _medicationTips() => [
    _Tip(
      title: 'Take medications at the same time every day',
      content:
          'Use a pill organiser or phone alarm. Missing doses increases complication risk.',
      reference: 'Ghana Standard Treatment Guidelines, 7th Ed.',
    ),
    _Tip(
      title: 'Never stop medication without consulting your doctor',
      content:
          'Stopping abruptly can be dangerous, especially blood pressure and anticoagulant medications.',
      priority: true,
      relevantForHighRisk: true,
      reference: 'Ghana Standard Treatment Guidelines, 7th Ed.',
    ),
  ];

  List<_Tip> _lifestyleTips() => [
    _Tip(
      title: 'Stop smoking',
      content:
          'Smoking doubles stroke risk. Benefits begin within 24 hours of quitting.',
      priority: true,
      relevantForHighRisk: true,
      reference: 'WHO Report on the Global Tobacco Epidemic, 2021',
    ),
    _Tip(
      title: 'Limit alcohol consumption',
      content:
          'Heavy alcohol use is a major AF trigger. Avoid binge drinking entirely.',
      reference: 'ESC Guidelines on Atrial Fibrillation, 2020',
    ),
  ];

  List<_Tip> _sleepTips() => [
    _Tip(
      title: 'Get 7-9 hours of quality sleep',
      content:
          'Poor sleep increases blood pressure and AF risk. Keep a consistent sleep schedule.',
      reference: 'ESC Guidelines on Cardiovascular Disease Prevention, 2021',
    ),
    _Tip(
      title: 'Manage stress actively',
      content:
          'Practice deep breathing, meditation, or regular physical activity.',
      reference: 'ESC Guidelines on Cardiovascular Disease Prevention, 2021',
    ),
  ];

  List<_Tip> _emergencyTips() => [
    _Tip(
      title: 'Ghana emergency contacts',
      content:
          'National Ambulance Service: 0302 775 931\n'
          'Police Emergency: 191\n'
          'Korle Bu Teaching Hospital: 0302 665 401\n'
          'Komfo Anokye Teaching Hospital: 0322 022 301',
      priority: true,
      relevantForAF: true,
      relevantForHighRisk: true,
    ),
    _Tip(
      title: 'What to do during a suspected AF episode',
      content:
          'Sit down and stay calm. If you have chest pain or fainting, call emergency services immediately.',
      relevantForAF: true,
      reference: 'ESC Guidelines on Atrial Fibrillation, 2020',
    ),
  ];
}

class _Tip {
  final String title;
  final String content;
  final String? reference;
  final bool priority;
  final bool relevantForAF;
  final bool relevantForHighRisk;
  final bool relevantForHypertension;

  _Tip({
    required this.title,
    required this.content,
    this.reference,
    this.priority = false,
    this.relevantForAF = false,
    this.relevantForHighRisk = false,
    this.relevantForHypertension = false,
  });
}
