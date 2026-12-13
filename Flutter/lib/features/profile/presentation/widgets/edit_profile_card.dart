import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/network/api_exception.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text.dart';
import '../../../../core/utils/device_time_zone.dart';
import '../../../../core/utils/validators.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/primary_pill_button.dart';
import '../../../../core/widgets/segmented_choice.dart';
import '../../../dashboard/presentation/providers/dashboard_provider.dart';
import '../../domain/entities/user_profile.dart';
import '../providers/profile_provider.dart';
import 'settings_kit.dart';

class EditProfileCard extends ConsumerStatefulWidget {
  final UserProfile profile;
  final VoidCallback onDone;
  const EditProfileCard({super.key, required this.profile, required this.onDone});

  @override
  ConsumerState<EditProfileCard> createState() => _EditProfileCardState();
}

class _EditProfileCardState extends ConsumerState<EditProfileCard> {
  late final _name = TextEditingController(text: widget.profile.fullName);
  late final _age = TextEditingController(text: '${widget.profile.age}');
  late int _gender = _genders.indexOf(widget.profile.gender).clamp(0, 2);
  late int _year = (widget.profile.academicYear - 1).clamp(0, 3);
  bool _saving = false;
  String? _error;
  Map<String, String> _errs = {};

  static const _genders = ['male', 'female', 'prefer_not_to_say'];
  static const _genderLabels = ['Male', 'Female', 'Prefer not'];

  @override
  void dispose() {
    _name.dispose();
    _age.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final errs = <String, String>{};
    final nameErr = validateFullName(_name.text);
    final ageErr = validateAge(_age.text);
    if (nameErr != null) errs['name'] = nameErr;
    if (ageErr != null) errs['age'] = ageErr;
    final name = _name.text.trim();
    final age = int.tryParse(_age.text.trim());
    setState(() {
      _errs = errs;
      _error = null;
    });
    if (errs.isNotEmpty) return;

    setState(() => _saving = true);
    try {
      final tz = await deviceTimeZone(); // sent on every profile update
      await ref.read(profileProvider.notifier).save(ProfileUpdate(
        fullName: name,
        age: age!,
        gender: _genders[_gender],
        academicYear: _year + 1,
        timeZone: tz,
      ));
      ref.invalidate(dashboardProvider);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Profile updated')));
      widget.onDone();
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.fullMessage);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Widget _label(String t) => Padding(
    padding: const EdgeInsets.fromLTRB(4, 0, 4, 4),
    child: Align(
      alignment: Alignment.centerLeft,
      child: Text(t, style: AppText.body(12, context.colors.textSecondary, w: FontWeight.w500, ls: 0.24)),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return SettingsCard(
      child: Column(
        children: [
          AppTextField(
            controller: _name,
            label: 'Full Name',
            hint: 'Your full name',
            prefixIcon: Icons.person_outline,
            maxLength: 100,
            errorText: _errs['name'],
          ),
          const SizedBox(height: 16),
          AppTextField(
            controller: _age,
            label: 'Age',
            hint: '18 – 60',
            prefixIcon: Icons.cake_outlined,
            keyboardType: TextInputType.number,
            maxLength: 2,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            errorText: _errs['age'],
          ),
          const SizedBox(height: 16),
          _label('Gender'),
          SegmentedChoice(
              labels: _genderLabels, selected: _gender, onChanged: (i) => setState(() => _gender = i)),
          const SizedBox(height: 16),
          _label('Academic Year'),
          SegmentedChoice(
            large: true,
            labels: const ['1', '2', '3', '4'],
            selected: _year,
            onChanged: (i) => setState(() => _year = i),
          ),
          const SizedBox(height: 16),
          InsetBox(
            child: Row(
              children: [
                Icon(Icons.lock_outline, size: 16, color: c.textSecondary),
                const SizedBox(width: 8),
                Expanded(
                  child: Text('Email and password can’t be changed. Your time zone is taken from this device.',
                      style: AppText.body(12, c.textSecondary, h: 18 / 12)),
                ),
              ],
            ),
          ),
          if (_error != null) ...[
            const SizedBox(height: 12),
            Align(
              alignment: Alignment.centerLeft,
              child: Text(_error!, style: AppText.body(12, c.danger, h: 18 / 12)),
            ),
          ],
          const SizedBox(height: 16),
          PrimaryPillButton(
            label: _saving ? 'Saving…' : 'Save changes',
            onPressed: _saving ? null : _save,
          ),
          TextButton(onPressed: _saving ? null : widget.onDone, child: const Text('Cancel')),
        ],
      ),
    );
  }
}