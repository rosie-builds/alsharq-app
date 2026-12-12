import 'package:flutter/material.dart';

import '../core/config.dart';
import '../core/strings.dart';
import '../core/theme.dart';
import '../data/repository.dart';
import '../state/app_scope.dart';
import '../widgets/app_button.dart';
import '../widgets/app_text_field.dart';
import '../widgets/language_toggle.dart';
import 'home_shell.dart';

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _name = TextEditingController();
  final TextEditingController _email = TextEditingController();
  final TextEditingController _phone = TextEditingController();
  final TextEditingController _password = TextEditingController();
  final TextEditingController _confirm = TextEditingController();

  bool _registering = false;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    for (final TextEditingController c in <TextEditingController>[
      _name,
      _email,
      _phone,
      _password,
      _confirm,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() => _error = null);
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() => _busy = true);
    try {
      final app = AppScope.of(context);
      if (_registering) {
        await app.signUp(
          email: _email.text,
          password: _password.text,
          fullName: _name.text,
          phone: _phone.text,
        );
      } else {
        await app.signIn(email: _email.text, password: _password.text);
      }
      if (!mounted) return;
      Navigator.of(context).pushReplacement(
        MaterialPageRoute<void>(builder: (_) => const HomeShell()),
      );
    } on AppException catch (e) {
      setState(() => _error = _messageFor(e));
    } catch (e) {
      setState(() => _error = context.t('auth_failed'));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  String _messageFor(AppException e) {
    switch (e.code) {
      case 'invalid_email':
        return context.t('email_invalid');
      case 'weak_password':
        return context.t('password_too_short');
      default:
        return e.message.isEmpty ? context.t('auth_failed') : e.message;
    }
  }

  Future<void> _guest() async {
    setState(() => _busy = true);
    try {
      await AppScope.of(context).continueAsGuest();
      if (!mounted) return;
      Navigator.of(context).pushReplacement(
        MaterialPageRoute<void>(builder: (_) => const HomeShell()),
      );
    } catch (_) {
      setState(() => _error = context.t('auth_failed'));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final bool demo = !AppConfig.hasSupabase;
    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(Space.x5, Space.x2, Space.x5, Space.x8),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    const Spacer(),
                    const LanguageToggle(compact: true),
                  ],
                ),
                const SizedBox(height: Space.x6),
                Center(
                  child: Container(
                    width: 88,
                    height: 88,
                    padding: const EdgeInsets.all(3),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: AppColors.gold.withValues(alpha: 0.55)),
                    ),
                    child: ClipOval(child: Image.asset('assets/brand/logo.png', fit: BoxFit.cover)),
                  ),
                ),
                const SizedBox(height: Space.x4),
                Text(
                  context.t('welcome_title'),
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.headlineMedium,
                ),
                const SizedBox(height: Space.x2),
                Text(
                  context.t('welcome_sub'),
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
                const SizedBox(height: Space.x6),
                _segmented(context),
                const SizedBox(height: Space.x5),
                if (_registering) ...<Widget>[
                  AppTextField(
                    controller: _name,
                    label: context.t('full_name'),
                    icon: Icons.person_outline_rounded,
                    textInputAction: TextInputAction.next,
                    validator: _required,
                  ),
                  const SizedBox(height: Space.x3),
                ],
                AppTextField(
                  controller: _email,
                  label: context.t('email'),
                  icon: Icons.alternate_email_rounded,
                  keyboardType: TextInputType.emailAddress,
                  textInputAction: TextInputAction.next,
                  autofillHints: const <String>[AutofillHints.email],
                  validator: (String? v) {
                    final String value = (v ?? '').trim();
                    if (value.isEmpty) return context.t('required_field');
                    if (!value.contains('@') || !value.contains('.')) {
                      return context.t('email_invalid');
                    }
                    return null;
                  },
                ),
                if (_registering) ...<Widget>[
                  const SizedBox(height: Space.x3),
                  AppTextField(
                    controller: _phone,
                    label: context.t('phone'),
                    icon: Icons.phone_outlined,
                    keyboardType: TextInputType.phone,
                    textInputAction: TextInputAction.next,
                  ),
                ],
                const SizedBox(height: Space.x3),
                AppTextField(
                  controller: _password,
                  label: context.t('password'),
                  icon: Icons.lock_outline_rounded,
                  obscure: true,
                  textInputAction: _registering ? TextInputAction.next : TextInputAction.done,
                  onSubmitted: _registering ? null : (_) => _submit(),
                  validator: (String? v) =>
                      (v ?? '').length < 6 ? context.t('password_too_short') : null,
                ),
                if (_registering) ...<Widget>[
                  const SizedBox(height: Space.x3),
                  AppTextField(
                    controller: _confirm,
                    label: context.t('confirm_password'),
                    icon: Icons.lock_outline_rounded,
                    obscure: true,
                    textInputAction: TextInputAction.done,
                    onSubmitted: (_) => _submit(),
                    validator: (String? v) =>
                        v != _password.text ? context.t('passwords_dont_match') : null,
                  ),
                ],
                if (_error != null) ...<Widget>[
                  const SizedBox(height: Space.x3),
                  Container(
                    padding: const EdgeInsets.all(Space.x3),
                    decoration: BoxDecoration(
                      color: AppColors.danger.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(Radii.sm),
                      border: Border.all(color: AppColors.danger.withValues(alpha: 0.35)),
                    ),
                    child: Row(
                      children: <Widget>[
                        const Icon(Icons.error_outline_rounded, size: 16, color: AppColors.danger),
                        const SizedBox(width: Space.x2),
                        Expanded(
                          child: Text(
                            _error!,
                            style: const TextStyle(color: AppColors.danger, fontSize: 12.5),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: Space.x5),
                AppButton(
                  label: _registering ? context.t('create_account') : context.t('login'),
                  loading: _busy,
                  onPressed: _submit,
                ),
                const SizedBox(height: Space.x4),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: <Widget>[
                    Text(
                      _registering ? context.t('have_account') : context.t('no_account'),
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    TextButton(
                      onPressed: _busy
                          ? null
                          : () => setState(() {
                                _registering = !_registering;
                                _error = null;
                              }),
                      child: Text(
                        _registering ? context.t('login') : context.t('register'),
                        style: const TextStyle(color: AppColors.gold, fontWeight: FontWeight.w600),
                      ),
                    ),
                  ],
                ),
                const Divider(height: Space.x6),
                const SizedBox(height: Space.x2),
                TextButton.icon(
                  onPressed: _busy ? null : _guest,
                  icon: const Icon(Icons.person_outline_rounded, size: 18, color: AppColors.textMuted),
                  label: Text(
                    context.t('continue_as_guest'),
                    style: const TextStyle(color: AppColors.textMuted),
                  ),
                ),
                if (demo) ...<Widget>[
                  const SizedBox(height: Space.x4),
                  Container(
                    padding: const EdgeInsets.all(Space.x3),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(Radii.md),
                      border: Border.all(color: AppColors.strokeSoft),
                    ),
                    child: Row(
                      children: <Widget>[
                        const Icon(Icons.science_outlined, size: 16, color: AppColors.gold),
                        const SizedBox(width: Space.x2),
                        Expanded(
                          child: Text(
                            context.t('demo_mode_notice'),
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  String? _required(String? value) =>
      (value ?? '').trim().isEmpty ? context.t('required_field') : null;

  Widget _segmented(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(Radii.pill),
        border: Border.all(color: AppColors.stroke),
      ),
      child: Row(
        children: <Widget>[
          _segment(context, context.t('login'), !_registering, () {
            setState(() {
              _registering = false;
              _error = null;
            });
          }),
          _segment(context, context.t('register'), _registering, () {
            setState(() {
              _registering = true;
              _error = null;
            });
          }),
        ],
      ),
    );
  }

  Widget _segment(BuildContext context, String label, bool selected, VoidCallback onTap) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          height: 40,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: selected ? AppColors.gold : Colors.transparent,
            borderRadius: BorderRadius.circular(Radii.pill),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w600,
              color: selected ? AppColors.ink : AppColors.textMuted,
            ),
          ),
        ),
      ),
    );
  }
}
