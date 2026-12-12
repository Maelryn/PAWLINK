import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/router/app_router.dart';
import '../../../shared/widgets/primary_button.dart';
import '../providers.dart';
import 'widgets/auth_scaffold.dart';
import '../../../core/i18n/app_strings.dart';

/// Dedicated sign-in page (`/connexion`).
class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _submitting = false;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    setState(() => _submitting = true);
    final ok = await ref
        .read(authControllerProvider.notifier)
        .login(email: _email.text, password: _password.text);
    if (!mounted) return;
    setState(() => _submitting = false);
    if (ok) _close();
  }

  void _close() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(AppRoutes.settings);
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(authControllerProvider);
    final busy = _submitting || state.busy;

    return AuthScaffold(
      title: context.s['settings.login'],
      subtitle: context.s['auth.loginSubtitle'],
      children: [
        AuthField(
          controller: _email,
          label: context.s['auth.email'],
          hint: context.s['auth.emailHint'],
          keyboardType: TextInputType.emailAddress,
          textInputAction: TextInputAction.next,
        ),
        const SizedBox(height: 12),
        AuthField(
          controller: _password,
          label: context.s['auth.password'],
          hint: '••••••••',
          obscure: true,
          textInputAction: TextInputAction.done,
          onSubmitted: (_) => busy ? null : _submit(),
        ),
        if (state.error != null) AuthError(message: state.error!),
        const SizedBox(height: 18),
        PrimaryButton(
          label: busy ? context.s['auth.loggingIn'] : context.s['settings.login'],
          onPressed: busy ? null : _submit,
        ),
        const SizedBox(height: 6),
        Center(
          child: TextButton(
            onPressed:
                busy ? null : () => context.pushReplacement(AppRoutes.register),
            child: Text(context.s['auth.noAccount']),
          ),
        ),
      ],
    );
  }
}
