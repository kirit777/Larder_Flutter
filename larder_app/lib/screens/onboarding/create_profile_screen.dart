import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/responsive.dart';
import '../../l10n/app_localizations.dart';
import '../../providers/app_provider.dart';
import '../../widgets/larder_widgets.dart';

class CreateProfileScreen extends StatefulWidget {
  const CreateProfileScreen({super.key});

  @override
  State<CreateProfileScreen> createState() => _CreateProfileScreenState();
}

class _CreateProfileScreenState extends State<CreateProfileScreen> {
  late final TextEditingController _nameController;
  late final TextEditingController _usernameController;
  String? _avatarPath;
  String _comfortLevel = 'Everyday';
  final Set<String> _dietaryPrefs = {};

  final List<String> _comfortOptions = ['Beginner', 'Everyday', 'Foodie'];
  final List<String> _dietaryOptions = [
    'Vegetarian',
    'Dairy-Free',
    'Gluten-Free',
    'Under 30 min',
  ];

  @override
  void initState() {
    super.initState();
    final p = context.read<AppProvider>().profile;
    _nameController = TextEditingController(text: p.name);
    _usernameController = TextEditingController(text: p.username);
    _avatarPath = p.avatarPath;
    _comfortLevel = p.comfortLevel;
    _dietaryPrefs
      ..clear()
      ..addAll(p.dietaryPreferences);
  }

  Future<void> _pickPhoto() async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(
      source: ImageSource.gallery,
      maxWidth: 600,
      imageQuality: 85,
    );
    if (picked != null && mounted) {
      setState(() => _avatarPath = picked.path);
    }
  }

  Future<void> _submit() async {
    final provider = context.read<AppProvider>();
    final name = _nameController.text.trim().isEmpty
        ? 'Chef'
        : _nameController.text.trim();
    var username = _usernameController.text.trim();
    if (username.isEmpty) {
      username = '@${name.toLowerCase().replaceAll(RegExp(r'\s+'), '')}';
    } else if (!username.startsWith('@')) {
      username = '@$username';
    }

    await provider.updateProfile(
      provider.profile.copyWith(
        name: name,
        username: username,
        avatarPath: _avatarPath,
        comfortLevel: _comfortLevel,
        dietaryPreferences: _dietaryPrefs.toList(),
        onboardingCompleted: true,
      ),
    );
    if (!mounted) return;
    Navigator.of(context).pushNamedAndRemoveUntil('/home', (_) => false);
  }

  String _localizedComfort(AppLocalizations loc, String key) {
    switch (key) {
      case 'Beginner':
        return loc.t('beginner');
      case 'Foodie':
        return loc.t('foodie');
      default:
        return loc.t('everyday');
    }
  }

  String _localizedDiet(AppLocalizations loc, String key) {
    switch (key) {
      case 'Vegetarian':
        return loc.t('vegetarian');
      case 'Dairy-Free':
        return loc.t('dairy_free');
      case 'Gluten-Free':
        return loc.t('gluten_free');
      default:
        return loc.t('under_30');
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _usernameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context);

    return Scaffold(
      backgroundColor: LarderColors.background,
      body: SafeArea(
        child: ResponsiveContainer(
          maxWidth: Responsive.maxFormWidth(context),
          child: Column(
            children: [
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  LarderCircleButton(
                    icon: Icons.arrow_back_rounded,
                    onTap: () => Navigator.of(context).maybePop(),
                  ),
                  Text(
                    '04 / 04',
                    style: LarderTheme.mono(
                      size: 12,
                      color: LarderColors.textMuted,
                    ),
                  ),
                ],
              ),
              Expanded(
                child: SingleChildScrollView(
                  physics: const BouncingScrollPhysics(),
                  padding: const EdgeInsets.only(top: 20, bottom: 20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      LarderFadeSlide(
                        delayMs: 40,
                        child: Text(
                          loc.t('create_profile_title'),
                          style: LarderTheme.serif(size: 30, height: 1.24),
                        ),
                      ),
                      const SizedBox(height: 8),
                      LarderFadeSlide(
                        delayMs: 90,
                        child: Text(
                          loc.t('create_profile_desc'),
                          style: LarderTheme.sans(
                            size: 13.5,
                            color: LarderColors.textSecondary,
                          ),
                        ),
                      ),
                      const SizedBox(height: 22),
                      LarderFadeSlide(
                        delayMs: 140,
                        child: Row(
                          children: [
                            LarderAvatar(
                              name: _nameController.text,
                              avatarPath: _avatarPath,
                              radius: 28,
                              onTap: _pickPhoto,
                            ),
                            const SizedBox(width: 14),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  loc.t('profile_photo'),
                                  style: LarderTheme.sans(
                                    size: 14,
                                    weight: FontWeight.w600,
                                  ),
                                ),
                                const SizedBox(height: 3),
                                GestureDetector(
                                  onTap: _pickPhoto,
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      const Icon(
                                        Icons.photo_camera_outlined,
                                        size: 14,
                                        color: LarderColors.terracotta,
                                      ),
                                      const SizedBox(width: 5),
                                      Text(
                                        loc.t('change_photo'),
                                        style: LarderTheme.sans(
                                          size: 12.5,
                                          weight: FontWeight.w600,
                                          color: LarderColors.terracotta,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 22),
                      _fieldLabel(loc.t('your_name')),
                      const SizedBox(height: 6),
                      TextField(
                        controller: _nameController,
                        onChanged: (_) => setState(() {}),
                        decoration: InputDecoration(hintText: loc.t('your_name')),
                      ),
                      const SizedBox(height: 16),
                      _fieldLabel(loc.t('username')),
                      const SizedBox(height: 6),
                      TextField(
                        controller: _usernameController,
                        decoration: const InputDecoration(hintText: '@username'),
                      ),
                      const SizedBox(height: 20),
                      _fieldLabel(loc.t('comfort_level')),
                      const SizedBox(height: 10),
                      Row(
                        children: _comfortOptions.map((option) {
                          final selected = _comfortLevel == option;
                          return Expanded(
                            child: Padding(
                              padding: EdgeInsetsDirectional.only(
                                end: option == _comfortOptions.last ? 0 : 8,
                              ),
                              child: LarderPressScale(
                                onTap: () => setState(() => _comfortLevel = option),
                                child: AnimatedContainer(
                                  duration: const Duration(milliseconds: 200),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 11,
                                  ),
                                  decoration: BoxDecoration(
                                    color: selected
                                        ? LarderColors.terracotta
                                        : LarderColors.surface,
                                    borderRadius: BorderRadius.circular(22),
                                    border: Border.all(
                                      color: selected
                                          ? LarderColors.terracotta
                                          : LarderColors.border,
                                    ),
                                  ),
                                  child: Center(
                                    child: FittedBox(
                                      fit: BoxFit.scaleDown,
                                      child: Text(
                                        _localizedComfort(loc, option),
                                        textAlign: TextAlign.center,
                                        maxLines: 1,
                                        style: LarderTheme.sans(
                                          size: 13,
                                          weight: FontWeight.w600,
                                          color: selected
                                              ? Colors.white
                                              : LarderColors.textPrimary,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 20),
                      _fieldLabel(loc.t('dietary_prefs')),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: _dietaryOptions.map((pref) {
                          final selected = _dietaryPrefs.contains(pref);
                          return LarderPressScale(
                            onTap: () {
                              setState(() {
                                if (selected) {
                                  _dietaryPrefs.remove(pref);
                                } else {
                                  _dietaryPrefs.add(pref);
                                }
                              });
                            },
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 200),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 9,
                              ),
                              decoration: BoxDecoration(
                                color: selected
                                    ? LarderColors.sage
                                    : LarderColors.surface,
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(
                                  color: selected
                                      ? LarderColors.sage
                                      : LarderColors.border,
                                ),
                              ),
                              child: Text(
                                _localizedDiet(loc, pref),
                                style: LarderTheme.sans(
                                  size: 12.5,
                                  weight: FontWeight.w600,
                                  color: selected
                                      ? LarderColors.sageDark
                                      : LarderColors.textPrimary,
                                ),
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 8),
              const Align(
                alignment: AlignmentDirectional.centerStart,
                child: LarderPageDots(total: 4, currentIndex: 3),
              ),
              const SizedBox(height: 14),
              LarderPrimaryButton(
                label: loc.t('start_cooking'),
                trailingIcon: Icons.check_rounded,
                onPressed: _submit,
              ),
              const SizedBox(height: 18),
            ],
          ),
        ),
      ),
    );
  }

  Widget _fieldLabel(String text) {
    return Text(
      text,
      style: LarderTheme.sans(
        size: 12.5,
        weight: FontWeight.w600,
        color: LarderColors.textSecondary,
      ),
    );
  }
}
