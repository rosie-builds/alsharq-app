import 'package:flutter/material.dart';

import '../core/config.dart';
import '../core/format.dart';
import '../core/strings.dart';
import '../core/theme.dart';
import '../data/models.dart';
import '../state/app_scope.dart';
import '../widgets/app_button.dart';
import '../widgets/app_text_field.dart';
import '../widgets/language_toggle.dart';
import '../widgets/status.dart';
import 'auth_screen.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final TextEditingController _name = TextEditingController();
  final TextEditingController _phone = TextEditingController();
  final TextEditingController _address = TextEditingController();
  bool _saving = false;
  bool _initialised = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final Profile? profile = AppScope.of(context).profile;
    if (!_initialised && profile != null) {
      _name.text = profile.fullName;
      _phone.text = profile.phone;
      _address.text = profile.address;
      _initialised = true;
    }
  }

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    _address.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final state = AppScope.of(context);
    final Profile? profile = state.profile;
    if (profile == null) return;
    final String savedMessage = context.t('profile_saved');
    setState(() => _saving = true);
    try {
      await state.saveProfile(profile.copyWith(
        fullName: _name.text.trim(),
        phone: _phone.text.trim(),
        address: _address.text.trim(),
      ));
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(savedMessage)));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _signOut() async {
    final state = AppScope.of(context);
    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext dialogContext) => AlertDialog(
        title: Text(context.t('sign_out')),
        content: Text(context.t('sign_out_confirm')),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(context.t('cancel'), style: const TextStyle(color: AppColors.textMuted)),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(context.t('sign_out'), style: const TextStyle(color: AppColors.danger)),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    await state.signOut();
    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute<void>(builder: (_) => const AuthScreen()),
      (Route<dynamic> route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final Profile? profile = state.profile;
    final TextTheme text = Theme.of(context).textTheme;
    final RestaurantSettings settings = state.settings;
    final bool guest = profile?.isGuest ?? true;

    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(Space.x5, Space.x4, Space.x5, Space.x8),
        children: <Widget>[
          Text(context.t('profile'), style: text.displayMedium),
          const SizedBox(height: Space.x5),
          Container(
            padding: const EdgeInsets.all(Space.x4),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(Radii.lg),
              border: Border.all(color: AppColors.strokeSoft),
            ),
            child: Row(
              children: <Widget>[
                Container(
                  width: 56,
                  height: 56,
                  decoration: const BoxDecoration(
                    gradient: AppColors.goldGradient,
                    shape: BoxShape.circle,
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    Fmt.initials(profile?.displayName ?? context.t('guest')),
                    style: const TextStyle(
                      color: AppColors.ink,
                      fontWeight: FontWeight.w700,
                      fontSize: 19,
                    ),
                  ),
                ),
                const SizedBox(width: Space.x3),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        (profile?.displayName ?? '').isEmpty ? context.t('guest') : profile!.displayName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: text.titleLarge,
                      ),
                      if ((profile?.email ?? '').isNotEmpty)
                        Text(profile!.email, style: text.bodySmall),
                    ],
                  ),
                ),
                if (AppScope.repoOf(context).isDemo)
                  Pill(
                    label: context.t('demo_badge'),
                    icon: Icons.science_outlined,
                    color: AppColors.gold,
                  ),
              ],
            ),
          ),
          if (guest) ...<Widget>[
            const SizedBox(height: Space.x3),
            Container(
              padding: const EdgeInsets.all(Space.x4),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(Radii.md),
                border: Border.all(color: AppColors.strokeSoft),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(context.t('login_required'), style: text.titleMedium),
                  const SizedBox(height: Space.x2),
                  Text(context.t('welcome_sub'), style: text.bodySmall),
                  const SizedBox(height: Space.x3),
                  AppButton(
                    label: context.t('login'),
                    height: 44,
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(builder: (_) => const AuthScreen()),
                    ),
                  ),
                ],
              ),
            ),
          ] else ...<Widget>[
            const SizedBox(height: Space.x5),
            Text(context.t('edit_profile'), style: text.titleLarge),
            const SizedBox(height: Space.x3),
            AppTextField(controller: _name, label: context.t('name'), icon: Icons.person_outline_rounded),
            const SizedBox(height: Space.x3),
            AppTextField(
              controller: _phone,
              label: context.t('phone'),
              icon: Icons.phone_outlined,
              keyboardType: TextInputType.phone,
            ),
            const SizedBox(height: Space.x3),
            AppTextField(
              controller: _address,
              label: context.t('address'),
              icon: Icons.location_on_outlined,
              maxLines: 2,
            ),
            const SizedBox(height: Space.x4),
            AppButton(
              label: context.t('save'),
              icon: Icons.check_rounded,
              loading: _saving,
              onPressed: _save,
            ),
          ],
          const SizedBox(height: Space.x6),
          Text(context.t('language'), style: text.titleLarge),
          const SizedBox(height: Space.x3),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: Space.x4, vertical: Space.x3),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(Radii.md),
              border: Border.all(color: AppColors.strokeSoft),
            ),
            child: Row(
              children: <Widget>[
                const Icon(Icons.translate_rounded, size: 18, color: AppColors.textFaint),
                const SizedBox(width: Space.x3),
                Expanded(
                  child: Text(context.t('language'), style: text.bodyMedium),
                ),
                const LanguageToggle(),
              ],
            ),
          ),
          const SizedBox(height: Space.x6),
          Text(context.t('restaurant_info'), style: text.titleLarge),
          const SizedBox(height: Space.x3),
          Container(
            padding: const EdgeInsets.all(Space.x4),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(Radii.md),
              border: Border.all(color: AppColors.strokeSoft),
            ),
            child: Column(
              children: <Widget>[
                _infoRow(context, Icons.schedule_rounded, context.t('opening_hours'),
                    settings.hours(context.isArabic)),
                _infoRow(context, Icons.call_outlined, context.t('call_us'), settings.phone, ltr: true),
                _infoRow(context, Icons.place_outlined, context.t('address'),
                    settings.address(context.isArabic)),
              ],
            ),
          ),
          const SizedBox(height: Space.x6),
          Text(context.t('about'), style: text.titleLarge),
          const SizedBox(height: Space.x3),
          Container(
            padding: const EdgeInsets.all(Space.x4),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(Radii.md),
              border: Border.all(color: AppColors.strokeSoft),
            ),
            child: Column(
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Text(context.t('version'), style: text.bodyMedium),
                    const Spacer(),
                    Text(AppConfig.appVersion, style: text.bodyMedium?.copyWith(color: AppColors.text)),
                  ],
                ),
                const SizedBox(height: Space.x2),
                Row(
                  children: <Widget>[
                    Text('Supabase', style: text.bodyMedium),
                    const Spacer(),
                    Pill(
                      label: AppConfig.hasSupabase ? 'connected' : 'demo',
                      color: AppConfig.hasSupabase ? AppColors.success : AppColors.warning,
                    ),
                  ],
                ),
              ],
            ),
          ),
          if (!guest) ...<Widget>[
            const SizedBox(height: Space.x6),
            AppButton(
              label: context.t('sign_out'),
              variant: AppButtonVariant.ghost,
              onPressed: _signOut,
            ),
          ],
        ],
      ),
    );
  }

  Widget _infoRow(BuildContext context, IconData icon, String label, String value,
      {bool ltr = false}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: Space.x3),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Icon(icon, size: 17, color: AppColors.textFaint),
          const SizedBox(width: Space.x3),
          Text(label, style: Theme.of(context).textTheme.bodyMedium),
          const Spacer(),
          Flexible(
            child: Text(
              value.isEmpty ? '—' : value,
              textDirection: ltr ? TextDirection.ltr : null,
              textAlign: TextAlign.end,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: AppColors.text),
            ),
          ),
        ],
      ),
    );
  }
}
