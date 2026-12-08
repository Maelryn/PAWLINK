import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/router/app_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../shared/widgets/primary_button.dart';
import '../providers.dart';
import 'widgets/auth_scaffold.dart';

/// Dedicated sign-up page (`/inscription`): the account form, then the SMS code
/// that confirms the phone number.
class RegisterScreen extends ConsumerStatefulWidget {
  const RegisterScreen({super.key});

  @override
  ConsumerState<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends ConsumerState<RegisterScreen> {
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _phone = TextEditingController();
  final _password = TextEditingController();
  final _code = TextEditingController();

  bool _submitting = false;
  bool _awaitingCode = false;
  String? _pendingPhone;
  String? _devCode;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _phone.dispose();
    _password.dispose();
    _code.dispose();
    super.dispose();
  }

  Future<void> _register() async {
    FocusScope.of(context).unfocus();
    setState(() => _submitting = true);
    final sent = await ref
        .read(authControllerProvider.notifier)
        .register(
          name: _name.text,
          email: _email.text,
          phone: _phone.text,
          password: _password.text,
        );
    if (!mounted) return;
    setState(() {
      _submitting = false;
      if (sent != null) {
        _awaitingCode = true;
        _pendingPhone = sent.phone.isNotEmpty ? sent.phone : _phone.text.trim();
        _devCode = sent.code;
      }
    });
  }

  Future<void> _verify() async {
    final phone = _pendingPhone;
    if (phone == null) return;
    FocusScope.of(context).unfocus();
    setState(() => _submitting = true);
    final ok = await ref
        .read(authControllerProvider.notifier)
        .verifyPhone(phone: phone, code: _code.text);
    if (!mounted) return;
    setState(() => _submitting = false);
    if (ok) _close();
  }

  Future<void> _resend() async {
    final phone = _pendingPhone;
    final repository = ref.read(authRepositoryProvider);
    if (phone == null || repository == null) return;
    try {
      final sent = await repository.resendCode(phone);
      if (mounted) setState(() => _devCode = sent.code);
    } catch (_) {
      // Nothing extra to show: the next submit reports the API's message.
    }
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
      title: _awaitingCode ? 'Vérifier le numéro' : 'Créer un compte',
      subtitle:
          _awaitingCode
              ? 'Saisissez le code reçu par SMS pour activer votre compte.'
              : 'Signalez un animal, proposez votre aide et adoptez près de chez vous.',
      children:
          _awaitingCode
              ? _codeForm(busy, state.error)
              : _accountForm(busy, state.error),
    );
  }

  List<Widget> _accountForm(bool busy, String? error) => [
    AuthField(controller: _name, label: 'Nom complet', hint: 'Nour Benali'),
    const SizedBox(height: 12),
    AuthField(
      controller: _email,
      label: 'Email',
      hint: 'vous@exemple.dz',
      keyboardType: TextInputType.emailAddress,
    ),
    const SizedBox(height: 12),
    AuthField(
      controller: _phone,
      label: 'Téléphone',
      hint: '+213 555 12 34 56',
      keyboardType: TextInputType.phone,
    ),
    const SizedBox(height: 12),
    AuthField(
      controller: _password,
      label: 'Mot de passe',
      hint: '8 caractères minimum',
      obscure: true,
    ),
    if (error != null) AuthError(message: error),
    const SizedBox(height: 18),
    PrimaryButton(
      label: busy ? 'Création…' : 'Créer mon compte',
      onPressed: busy ? null : _register,
    ),
    const SizedBox(height: 6),
    Center(
      child: TextButton(
        onPressed: busy ? null : () => context.pushReplacement(AppRoutes.login),
        child: const Text('Déjà un compte ? Se connecter'),
      ),
    ),
  ];

  List<Widget> _codeForm(bool busy, String? error) {
    final colors = context.colors;
    return [
      Text(
        'Code envoyé au ${_pendingPhone ?? ''}',
        style: TextStyle(color: colors.textSecondary, fontSize: 13),
      ),
      if (_devCode != null) ...[
        const SizedBox(height: 6),
        Text(
          'Mode local : le code est $_devCode (SMS console).',
          style: TextStyle(color: colors.textTertiary, fontSize: 12),
        ),
      ],
      const SizedBox(height: 12),
      AuthField(
        controller: _code,
        label: 'Code à 6 chiffres',
        hint: '123456',
        keyboardType: TextInputType.number,
      ),
      if (error != null) AuthError(message: error),
      const SizedBox(height: 18),
      PrimaryButton(
        label: busy ? 'Vérification…' : 'Vérifier et activer',
        onPressed: busy ? null : _verify,
      ),
      TextButton(
        onPressed: busy ? null : _resend,
        child: const Text('Renvoyer le code'),
      ),
    ];
  }
}
