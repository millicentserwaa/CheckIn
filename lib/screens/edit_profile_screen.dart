import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../models/user_profile.dart';
import '../services/auth_service.dart';
import '../services/firestore_service.dart';
import '../theme/app_theme.dart';

class EditProfileScreen extends StatefulWidget {
  const EditProfileScreen({super.key});

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  final _nameController = TextEditingController();
  DateTime? _dateOfBirth;
  String _gender = 'Male';
  bool _hasHypertension = false;
  bool _hasDiabetes = false;
  bool _hasPriorStroke = false;
  bool _hasHeartFailure = false;
  bool _hasVascularDisease = false;
  bool _isSaving = false;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  Future<void> _loadProfile() async {
    final profile = await FirestoreService.getUserProfile();
    if (!mounted) return;
    setState(() {
      _loading = false;
      if (profile != null) {
        _nameController.text = profile.name;
        _dateOfBirth = profile.dateOfBirth;
        _gender = profile.gender;
        _hasHypertension = profile.hasHypertension;
        _hasDiabetes = profile.hasDiabetes;
        _hasPriorStroke = profile.hasPriorStroke;
        _hasHeartFailure = profile.hasHeartFailure;
        _hasVascularDisease = profile.hasVascularDisease;
      }
    });
  }

  Future<void> _saveProfile() async {
    if (_nameController.text.trim().isEmpty || _dateOfBirth == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please fill in all fields')),
      );
      return;
    }

    setState(() => _isSaving = true);

    await AuthService.updateUserProfile({
      'name': _nameController.text.trim(),
      'dateOfBirth': _dateOfBirth!.toIso8601String(),
      'gender': _gender,
      'hasHypertension': _hasHypertension,
      'hasDiabetes': _hasDiabetes,
      'hasPriorStroke': _hasPriorStroke,
      'hasHeartFailure': _hasHeartFailure,
      'hasVascularDisease': _hasVascularDisease,
    });

    if (!mounted) return;
    setState(() => _isSaving = false);

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Profile updated successfully')),
    );
    Navigator.pop(context);
  }

  Future<void> _selectDateOfBirth() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _dateOfBirth ?? DateTime(1970),
      firstDate: DateTime(1900),
      lastDate: DateTime.now().subtract(const Duration(days: 365 * 18)),
    );
    if (picked != null) setState(() => _dateOfBirth = picked);
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Edit Profile'),
        actions: [
          TextButton(
            onPressed: _isSaving ? null : _saveProfile,
            child: _isSaving
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: AppTheme.primary,
                    ),
                  )
                : Text(
                    'Save',
                    style: GoogleFonts.inter(
                      fontWeight: FontWeight.w700,
                      color: AppTheme.primary,
                      fontSize: 15,
                    ),
                  ),
          ),
        ],
      ),
      body: _loading
          ? const Center(
              child: CircularProgressIndicator(color: AppTheme.primary),
            )
          : SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // ── Personal Details ──────────────────────────────
                  _sectionHeader('Personal Details'),
                  _buildSettingsGroup([
                    _buildTextFieldTile(),
                    _buildDivider(),
                    _buildDateTile(),
                    _buildDivider(),
                    _buildGenderTile(),
                  ]),

                  // ── Medical History ───────────────────────────────
                  _sectionHeader('Medical History'),
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 4,
                    ),
                    child: Text(
                      'Used for CHA\u2082DS\u2082-VASc stroke risk calculation',
                      style: GoogleFonts.inter(
                        fontSize: 12,
                        color: Theme.of(
                          context,
                        ).colorScheme.onSurface.withOpacity(0.5),
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  _buildSettingsGroup([
                    _buildToggleTile(
                      'Hypertension',
                      'High blood pressure',
                      _hasHypertension,
                      (v) => setState(() => _hasHypertension = v),
                      isLast: false,
                    ),
                    _buildDivider(),
                    _buildToggleTile(
                      'Diabetes',
                      'Type 1 or Type 2',
                      _hasDiabetes,
                      (v) => setState(() => _hasDiabetes = v),
                      isLast: false,
                    ),
                    _buildDivider(),
                    _buildToggleTile(
                      'Prior Stroke or TIA',
                      'Previous stroke or mini-stroke',
                      _hasPriorStroke,
                      (v) => setState(() => _hasPriorStroke = v),
                      isLast: false,
                    ),
                    _buildDivider(),
                    _buildToggleTile(
                      'Heart Failure',
                      'Congestive heart failure',
                      _hasHeartFailure,
                      (v) => setState(() => _hasHeartFailure = v),
                      isLast: false,
                    ),
                    _buildDivider(),
                    _buildToggleTile(
                      'Vascular Disease',
                      'Prior heart attack or peripheral artery disease',
                      _hasVascularDisease,
                      (v) => setState(() => _hasVascularDisease = v),
                      isLast: true,
                    ),
                  ]),
                  const SizedBox(height: 40),
                ],
              ),
            ),
    );
  }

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

  Widget _buildSettingsGroup(List<Widget> children) {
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

  Widget _buildTextFieldTile() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: TextField(
        controller: _nameController,
        textCapitalization: TextCapitalization.words,
        style: GoogleFonts.inter(
          fontSize: 15,
          color: Theme.of(context).colorScheme.onSurface,
        ),
        decoration: InputDecoration(
          labelText: 'Full Name',
          border: InputBorder.none,
          enabledBorder: InputBorder.none,
          focusedBorder: InputBorder.none,
          filled: false,
          labelStyle: GoogleFonts.inter(
            color: Theme.of(context).colorScheme.onSurface.withOpacity(0.5),
          ),
        ),
      ),
    );
  }

  Widget _buildDateTile() {
    return ListTile(
      title: Text(
        'Date of Birth',
        style: GoogleFonts.inter(
          fontSize: 15,
          color: Theme.of(context).colorScheme.onSurface,
        ),
      ),
      trailing: Text(
        _dateOfBirth != null
            ? '${_dateOfBirth!.day}/${_dateOfBirth!.month}/${_dateOfBirth!.year}'
            : 'Select',
        style: GoogleFonts.inter(
          fontSize: 15,
          color: Theme.of(context).colorScheme.onSurface.withOpacity(0.5),
        ),
      ),
      onTap: _selectDateOfBirth,
    );
  }

  Widget _buildGenderTile() {
    return ListTile(
      title: Text(
        'Gender',
        style: GoogleFonts.inter(
          fontSize: 15,
          color: Theme.of(context).colorScheme.onSurface,
        ),
      ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: ['Male', 'Female'].map((g) {
          final selected = _gender == g;
          return GestureDetector(
            onTap: () => setState(() => _gender = g),
            child: Container(
              margin: const EdgeInsets.only(left: 8),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              decoration: BoxDecoration(
                color: selected
                    ? AppTheme.primary
                    : Theme.of(context).colorScheme.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                g,
                style: GoogleFonts.inter(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: selected
                      ? Colors.white
                      : Theme.of(
                          context,
                        ).colorScheme.onSurface.withOpacity(0.6),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildToggleTile(
    String title,
    String subtitle,
    bool value,
    ValueChanged<bool> onChanged, {
    required bool isLast,
  }) {
    return SwitchListTile(
      value: value,
      onChanged: onChanged,
      activeColor: AppTheme.primary,
      title: Text(
        title,
        style: GoogleFonts.inter(
          fontSize: 15,
          color: Theme.of(context).colorScheme.onSurface,
        ),
      ),
      subtitle: Text(
        subtitle,
        style: GoogleFonts.inter(
          fontSize: 13,
          color: Theme.of(context).colorScheme.onSurface.withOpacity(0.5),
        ),
      ),
    );
  }
}
