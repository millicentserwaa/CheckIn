import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../models/measurement.dart';
import '../services/auth_service.dart';
import '../services/firestore_service.dart';
import '../services/notification_service.dart';
import '../services/pdf_service.dart';
import '../models/user_profile.dart';
import '../theme/app_theme.dart';
import '../main.dart';
import 'edit_profile_screen.dart';
import '../utils/validators.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final NotificationService _notificationService = NotificationService();

  List<Measurement> _measurements = [];
  UserProfile? _profile;
  bool _loading = true;
  bool _reminderEnabled = false;
  int _reminderHour = 9;
  int _reminderMinute = 0;
  double _fontScale = 1.0;
  String _emergencyContactName = '';
  String _emergencyContactPhone = '';

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => _loading = true);
    final profile = await FirestoreService.getUserProfile();
    final measurements = await FirestoreService.getMeasurements();
    final contact = await FirestoreService.getEmergencyContact();
    if (!mounted) return;
    setState(() {
      _loading = false;
      _profile = profile;
      _measurements = measurements;
      _emergencyContactName = contact?['name'] ?? '';
      _emergencyContactPhone = contact?['phone'] ?? '';
    });
  }

  Future<void> _selectReminderTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: _reminderHour, minute: _reminderMinute),
    );
    if (picked != null) {
      setState(() {
        _reminderHour = picked.hour;
        _reminderMinute = picked.minute;
      });
      await _notificationService.scheduleDailyReminder(
        hour: picked.hour,
        minute: picked.minute,
      );
    }
  }

  Future<void> _signOut() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(
          'Sign out?',
          style: GoogleFonts.inter(fontWeight: FontWeight.w700),
        ),
        content: Text(
          'You will need to sign in again to access your data.',
          style: GoogleFonts.inter(
            color: Theme.of(context).colorScheme.onSurface.withOpacity(0.6),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(
              'Cancel',
              style: GoogleFonts.inter(
                color: Theme.of(context).colorScheme.onSurface.withOpacity(0.6),
              ),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(
              'Sign Out',
              style: GoogleFonts.inter(color: AppTheme.danger),
            ),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await AuthService.signOut();
      if (!mounted) return;
      Navigator.pushReplacementNamed(context, '/login');
    }
  }

  Future<void> _confirmClearAllData() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(
          'Clear all measurements?',
          style: GoogleFonts.inter(fontWeight: FontWeight.w700),
        ),
        content: Text(
          'This will permanently delete all your measurement history.',
          style: GoogleFonts.inter(
            color: Theme.of(context).colorScheme.onSurface.withOpacity(0.6),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(
              'Cancel',
              style: GoogleFonts.inter(
                color: Theme.of(context).colorScheme.onSurface.withOpacity(0.6),
              ),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(
              'Clear',
              style: GoogleFonts.inter(color: AppTheme.danger),
            ),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      for (final m in _measurements) {
        await FirestoreService.deleteMeasurement(m.id);
      }
      setState(() => _measurements = []);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('All measurements cleared')),
        );
      }
    }
  }

  void _showEmergencyContactSheet() {
    final nameController = TextEditingController(text: _emergencyContactName);
    final phoneController = TextEditingController(text: _emergencyContactPhone);
    String? nameError;
    String? phoneError;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => StatefulBuilder(
        builder: (context, setModalState) => Padding(
          padding: EdgeInsets.fromLTRB(
            24,
            24,
            24,
            MediaQuery.of(context).viewInsets.bottom + 24,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Emergency Contact',
                style: GoogleFonts.inter(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: Theme.of(context).colorScheme.onSurface,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'This contact will receive an SMS if AF is detected every day for 7 consecutive days.',
                style: GoogleFonts.inter(
                  fontSize: 13,
                  color: Theme.of(
                    context,
                  ).colorScheme.onSurface.withOpacity(0.6),
                  height: 1.5,
                ),
              ),
              const SizedBox(height: 24),

              // ── Name field with inline error ──────────────────────
              TextField(
                controller: nameController,
                textCapitalization: TextCapitalization.words,
                onChanged: (_) {
                  if (nameError != null) {
                    setModalState(() => nameError = null);
                  }
                },
                decoration: InputDecoration(
                  labelText: 'Contact Name',
                  prefixIcon: const Icon(Icons.person_outline_rounded),
                  errorText: nameError,
                ),
              ),
              const SizedBox(height: 16),

              // ── Phone field with inline error ─────────────────────
              TextField(
                controller: phoneController,
                keyboardType: TextInputType.phone,
                onChanged: (_) {
                  if (phoneError != null) {
                    setModalState(() => phoneError = null);
                  }
                },
                decoration: InputDecoration(
                  labelText: 'Phone Number',
                  prefixIcon: const Icon(Icons.phone_outlined),
                  hintText: '+233 XX XXX XXXX',
                  errorText: phoneError,
                ),
              ),
              const SizedBox(height: 24),

              Row(
                children: [
                  // ── Remove button ───────────────────────────────
                  if (_emergencyContactName.isNotEmpty) ...[
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () async {
                          await FirestoreService.saveEmergencyContact(
                            name: '',
                            phone: '',
                          );
                          if (!mounted) return;
                          setState(() {
                            _emergencyContactName = '';
                            _emergencyContactPhone = '';
                          });
                          Navigator.pop(context);
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Emergency contact removed'),
                            ),
                          );
                        },
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppTheme.danger,
                          side: const BorderSide(color: AppTheme.danger),
                        ),
                        child: const Text('Remove'),
                      ),
                    ),
                    const SizedBox(width: 12),
                  ],

                  // ── Save button ─────────────────────────────────
                  Expanded(
                    flex: 2,
                    child: ElevatedButton(
                      onPressed: () async {
                        final name = nameController.text.trim();
                        final phone = phoneController.text.trim();

                        final nError = Validators.validateName(name);
                        final pError = Validators.validatePhone(phone);

                        if (nError != null || pError != null) {
                          setModalState(() {
                            nameError = nError;
                            phoneError = pError;
                          });
                          return;
                        }

                        await FirestoreService.saveEmergencyContact(
                          name: name,
                          phone: phone,
                        );
                        if (!mounted) return;
                        setState(() {
                          _emergencyContactName = name;
                          _emergencyContactPhone = phone;
                        });
                        Navigator.pop(context);
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Emergency contact saved'),
                          ),
                        );
                      },
                      child: const Text('Save Contact'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final email = AuthService.currentUser?.email ?? '';
    final formattedTime = TimeOfDay(
      hour: _reminderHour,
      minute: _reminderMinute,
    ).format(context);
    final canExport = _profile != null && _measurements.isNotEmpty;
    final isDark = CheckInApp.of(context)?.isDarkMode ?? false;

    return Scaffold(
      body: _loading
          ? const Center(
              child: CircularProgressIndicator(color: AppTheme.primary),
            )
          : ListView(
              children: [
                // ── Account ─────────────────────────────────────────
                _sectionHeader('Account'),
                _buildGroup([
                  _buildNavTile(
                    icon: Icons.person_outline_rounded,
                    title: 'Edit Profile',
                    subtitle: _profile?.name ?? 'Set up your profile',
                    onTap: () async {
                      await Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const EditProfileScreen(),
                        ),
                      );
                      _loadData();
                    },
                  ),
                  _buildDivider(),
                  _buildNavTile(
                    icon: Icons.emergency_share_outlined,
                    title: 'Emergency Contact',
                    subtitle: _emergencyContactName.isNotEmpty
                        ? _emergencyContactName
                        : 'No contact set',
                    onTap: () => _showEmergencyContactSheet(),
                  ),
                  _buildDivider(),
                  _buildNavTile(
                    icon: Icons.logout_rounded,
                    title: 'Sign Out',
                    subtitle: email,
                    iconColor: AppTheme.danger,
                    titleColor: AppTheme.danger,
                    onTap: _signOut,
                    showChevron: false,
                  ),
                ]),

                // ── Notifications ────────────────────────────────────
                _sectionHeader('Notifications'),
                _buildGroup([
                  _buildToggleTile(
                    icon: Icons.notifications_outlined,
                    title: 'Daily Reminder',
                    subtitle: 'Remind me to take a reading each day',
                    value: _reminderEnabled,
                    onChanged: (v) async {
                      setState(() => _reminderEnabled = v);
                      if (v) {
                        await _notificationService.scheduleDailyReminder(
                          hour: _reminderHour,
                          minute: _reminderMinute,
                        );
                      } else {
                        await _notificationService.cancelReminder();
                      }
                    },
                  ),
                  if (_reminderEnabled) ...[
                    _buildDivider(),
                    _buildNavTile(
                      icon: Icons.access_time_rounded,
                      title: 'Reminder Time',
                      trailing: formattedTime,
                      onTap: _selectReminderTime,
                    ),
                  ],
                ]),

                // ── Appearance ───────────────────────────────────────
                _sectionHeader('Appearance'),
                _buildGroup([
                  _buildToggleTile(
                    icon: Icons.dark_mode_outlined,
                    title: 'Dark Mode',
                    subtitle: 'Switch to dark theme',
                    value: isDark,
                    onChanged: (v) {
                      CheckInApp.of(context)?.toggleDarkMode(v);
                      setState(() {});
                    },
                  ),
                  _buildDivider(),
                  _buildNavTile(
                    icon: Icons.text_fields_rounded,
                    title: 'Font Size',
                    trailing: _fontScale <= 1.0
                        ? 'Normal'
                        : _fontScale <= 1.2
                        ? 'Large'
                        : 'Extra Large',
                    onTap: () => _showFontSizePicker(),
                  ),
                ]),

                // ── Health Data ──────────────────────────────────────
                _sectionHeader('Health Data'),
                _buildGroup([
                  _buildNavTile(
                    icon: Icons.picture_as_pdf_outlined,
                    title: 'Export PDF Report',
                    subtitle: canExport
                        ? '${_measurements.length} measurement${_measurements.length == 1 ? '' : 's'} ready'
                        : _profile == null
                        ? 'Complete your profile first'
                        : 'No measurements yet',
                    iconColor: canExport
                        ? AppTheme.primary
                        : AppTheme.textSecondary,
                    onTap: canExport
                        ? () async {
                            await PdfService.exportReport(
                              context: context,
                              profile: _profile!,
                              measurements: _measurements,
                            );
                          }
                        : null,
                  ),
                  _buildDivider(),
                  _buildNavTile(
                    icon: Icons.delete_outline_rounded,
                    title: 'Clear All Measurements',
                    subtitle: 'Permanently delete your reading history',
                    iconColor: AppTheme.danger,
                    titleColor: AppTheme.danger,
                    onTap: _measurements.isEmpty ? null : _confirmClearAllData,
                    showChevron: false,
                  ),
                ]),

                // ── About ────────────────────────────────────────────
                _sectionHeader('About'),
                _buildGroup([
                  _buildInfoTile('App Version', '1.0.0'),
                  _buildDivider(),
                  _buildInfoTile(
                    'Algorithm',
                    'CHA\u2082DS\u2082-VASc (ESC 2020)',
                  ),
                  _buildDivider(),
                  _buildInfoTile('Developed by', 'Millicent Serwaa Bonsu'),
                  _buildDivider(),
                  _buildInfoTile('Institution', 'Ashesi University, Ghana'),
                  _buildDivider(),
                  _buildInfoTile('Disclaimer', 'Screening purposes only'),
                ]),

                const SizedBox(height: 40),
              ],
            ),
    );
  }

  // ── Helpers ───────────────────────────────────────────────────────────────

  Widget _sectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 24, 16, 8),
      child: Text(
        title.toUpperCase(),
        style: GoogleFonts.inter(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: Theme.of(context).colorScheme.onSurface.withOpacity(0.5),
          letterSpacing: 0.8,
        ),
      ),
    );
  }

  Widget _buildGroup(List<Widget> children) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Theme.of(context).dividerColor),
      ),
      child: Column(children: children),
    );
  }

  Widget _buildDivider() {
    return Divider(
      height: 1,
      indent: 16,
      endIndent: 0,
      color: Theme.of(context).dividerColor,
    );
  }

  Widget _buildNavTile({
    required IconData icon,
    required String title,
    String? subtitle,
    String? trailing,
    Color? iconColor,
    Color? titleColor,
    VoidCallback? onTap,
    bool showChevron = true,
  }) {
    return ListTile(
      leading: Icon(icon, color: iconColor ?? AppTheme.primary, size: 22),
      title: Text(
        title,
        style: GoogleFonts.inter(
          fontSize: 15,
          color: titleColor ?? Theme.of(context).colorScheme.onSurface,
        ),
      ),
      subtitle: subtitle != null
          ? Text(
              subtitle,
              style: GoogleFonts.inter(
                fontSize: 13,
                color: Theme.of(context).colorScheme.onSurface.withOpacity(0.5),
              ),
            )
          : null,
      trailing: trailing != null
          ? Text(
              trailing,
              style: GoogleFonts.inter(
                fontSize: 14,
                color: Theme.of(context).colorScheme.onSurface.withOpacity(0.5),
              ),
            )
          : showChevron
          ? Icon(
              Icons.chevron_right_rounded,
              color: Theme.of(context).colorScheme.onSurface.withOpacity(0.4),
            )
          : null,
      onTap: onTap,
    );
  }

  Widget _buildToggleTile({
    required IconData icon,
    required String title,
    String? subtitle,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) {
    return SwitchListTile(
      secondary: Icon(icon, color: AppTheme.primary, size: 22),
      title: Text(
        title,
        style: GoogleFonts.inter(
          fontSize: 15,
          color: Theme.of(context).colorScheme.onSurface,
        ),
      ),
      subtitle: subtitle != null
          ? Text(
              subtitle,
              style: GoogleFonts.inter(
                fontSize: 13,
                color: Theme.of(context).colorScheme.onSurface.withOpacity(0.5),
              ),
            )
          : null,
      value: value,
      onChanged: onChanged,
      activeColor: AppTheme.primary,
    );
  }

  Widget _buildInfoTile(String label, String value) {
    return ListTile(
      title: Text(
        label,
        style: GoogleFonts.inter(
          fontSize: 15,
          color: Theme.of(context).colorScheme.onSurface,
        ),
      ),
      trailing: Text(
        value,
        style: GoogleFonts.inter(
          fontSize: 14,
          color: Theme.of(context).colorScheme.onSurface.withOpacity(0.5),
        ),
      ),
    );
  }

  void _showFontSizePicker() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => StatefulBuilder(
        builder: (context, setModalState) => Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Font Size',
                style: GoogleFonts.inter(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 24),
              Slider(
                value: _fontScale,
                min: 1.0,
                max: 1.4,
                divisions: 2,
                activeColor: AppTheme.primary,
                label: _fontScale <= 1.0
                    ? 'Normal'
                    : _fontScale <= 1.2
                    ? 'Large'
                    : 'Extra Large',
                onChanged: (value) {
                  setModalState(() {});
                  setState(() => _fontScale = value);
                },
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: ['Normal', 'Large', 'Extra Large']
                    .map(
                      (l) => Text(
                        l,
                        style: GoogleFonts.inter(
                          fontSize: 13,
                          color: Theme.of(
                            context,
                          ).colorScheme.onSurface.withOpacity(0.6),
                        ),
                      ),
                    )
                    .toList(),
              ),
              const SizedBox(height: 16),
            ],
          ),
        ),
      ),
    );
  }
}
