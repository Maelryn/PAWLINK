import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../shared/widgets/app_background.dart';
import '../../../shared/widgets/primary_button.dart';
import '../providers.dart';

/// Compte tab entry: sign in, create an account, or see the signed-in profile.
class AccountScreen extends ConsumerStatefulWidget {
  const AccountScreen({super.key});

  @override
  ConsumerState<AccountScreen> createState() => _AccountScreenState();
}

enum _Mode { login, register, verify }

class _AccountScreenState extends ConsumerState<AccountScreen> {
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _name = TextEditingController();
  final _phone = TextEditingController();
  final _code = TextEditingController();

  _Mode _mode = _Mode.login;
  String? _pendingPhone;
  String? _devCode;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    _name.dispose();
    _phone.dispose();
    _code.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(authControllerProvider);
    final colors = context.colors;

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: AppBackground(
        child: SafeArea(
          child: ListView(
            padding: AppSpacing.screenPadding,
            children: [
              Row(
                children: [
                  IconButton(
                    onPressed: () => Navigator.of(context).maybePop(),
                    icon: const Icon(Icons.arrow_back),
                    tooltip: 'Retour',
                  ),
                  const SizedBox(width: 4),
                  Text(
                    'Mon compte',
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      color: colors.textPrimary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              if (state.signedIn)
                _ProfileCard(state: state)
              else if (ref.watch(authRepositoryProvider) == null)
                const _DemoNotice()
              else ...[
                _ModeSwitch(
                  mode: _mode,
                  onChanged: (mode) => setState(() => _mode = mode),
                ),
                const SizedBox(height: 16),
                if (_mode == _Mode.verify)
                  _verifyForm(state)
                else
                  _credentialsForm(state),
                if (state.error != null) ...[
                  const SizedBox(height: 12),
                  Text(
                    state.error!,
                    style: TextStyle(color: colors.urgent, fontSize: 13),
                  ),
                ],
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _credentialsForm(AuthState state) {
    final creating = _mode == _Mode.register;
    return _Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (creating) ...[
            _Field(
              controller: _name,
              label: 'Nom complet',
              hint: 'Nour Benali',
            ),
            const SizedBox(height: 12),
          ],
          _Field(
            controller: _email,
            label: 'Email',
            hint: 'vous@exemple.dz',
            keyboardType: TextInputType.emailAddress,
          ),
          const SizedBox(height: 12),
          if (creating) ...[
            _Field(
              controller: _phone,
              label: 'Téléphone',
              hint: '+213 555 12 34 56',
              keyboardType: TextInputType.phone,
            ),
            const SizedBox(height: 12),
          ],
          _Field(
            controller: _password,
            label: 'Mot de passe',
            hint: creating ? '8 caractères minimum' : '••••••••',
            obscure: true,
          ),
          const SizedBox(height: 18),
          PrimaryButton(
            label: creating ? 'Créer mon compte' : 'Se connecter',
            onPressed:
                state.busy ? null : () => creating ? _register() : _login(),
          ),
        ],
      ),
    );
  }

  Widget _verifyForm(AuthState state) {
    final colors = context.colors;
    return _Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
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
          _Field(
            controller: _code,
            label: 'Code à 6 chiffres',
            hint: '123456',
            keyboardType: TextInputType.number,
          ),
          const SizedBox(height: 18),
          PrimaryButton(
            label: state.busy ? 'Vérification…' : 'Vérifier',
            onPressed: state.busy ? null : _verify,
          ),
          const SizedBox(height: 8),
          TextButton(
            onPressed: state.busy ? null : _resend,
            child: const Text('Renvoyer le code'),
          ),
        ],
      ),
    );
  }

  Future<void> _login() async {
    await ref
        .read(authControllerProvider.notifier)
        .login(email: _email.text, password: _password.text);
  }

  Future<void> _register() async {
    final sent = await ref
        .read(authControllerProvider.notifier)
        .register(
          name: _name.text,
          email: _email.text,
          phone: _phone.text,
          password: _password.text,
        );
    if (!mounted || sent == null) return;
    setState(() {
      _pendingPhone = sent.phone.isNotEmpty ? sent.phone : _phone.text.trim();
      _devCode = sent.code;
      _mode = _Mode.verify;
    });
  }

  Future<void> _verify() async {
    final phone = _pendingPhone;
    if (phone == null) return;
    await ref
        .read(authControllerProvider.notifier)
        .verifyPhone(phone: phone, code: _code.text);
  }

  Future<void> _resend() async {
    final phone = _pendingPhone;
    if (phone == null) return;
    final repository = ref.read(authRepositoryProvider);
    if (repository == null) return;
    try {
      final sent = await repository.resendCode(phone);
      if (mounted) setState(() => _devCode = sent.code);
    } catch (_) {
      // The screen already shows the controller's error state on submit.
    }
  }
}

class _ModeSwitch extends StatelessWidget {
  const _ModeSwitch({required this.mode, required this.onChanged});

  final _Mode mode;
  final ValueChanged<_Mode> onChanged;

  @override
  Widget build(BuildContext context) {
    final creating = mode == _Mode.register;
    return Row(
      children: [
        _pill(context, 'Connexion', !creating, () => onChanged(_Mode.login)),
        const SizedBox(width: 8),
        _pill(
          context,
          'Créer un compte',
          creating,
          () => onChanged(_Mode.register),
        ),
      ],
    );
  }

  Widget _pill(
    BuildContext context,
    String label,
    bool selected,
    VoidCallback tap,
  ) {
    final colors = context.colors;
    return InkWell(
      borderRadius: BorderRadius.circular(999),
      onTap: tap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? colors.primary : colors.surfaceVariant,
          borderRadius: BorderRadius.circular(999),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: selected ? colors.onPrimary : colors.textSecondary,
          ),
        ),
      ),
    );
  }
}

class _ProfileCard extends ConsumerWidget {
  const _ProfileCard({required this.state});

  final AuthState state;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = state.user!;
    final colors = context.colors;
    return _Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 26,
                backgroundColor: colors.primaryContainer,
                child: Text(
                  user.initial,
                  style: TextStyle(
                    color: colors.primary,
                    fontWeight: FontWeight.w800,
                    fontSize: 20,
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      user.name,
                      style: TextStyle(
                        color: colors.textPrimary,
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      user.roleLabel,
                      style: TextStyle(
                        color: colors.textSecondary,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (user.email != null) ...[
            const SizedBox(height: 16),
            Text(
              user.email!,
              style: TextStyle(color: colors.textSecondary, fontSize: 14),
            ),
          ],
          if (user.phone != null) ...[
            const SizedBox(height: 6),
            Text(
              user.phoneVerified ? '${user.phone} · vérifié' : user.phone!,
              style: TextStyle(color: colors.textTertiary, fontSize: 13),
            ),
          ],
          const SizedBox(height: 20),
          PrimaryButton(
            label: state.busy ? 'Déconnexion…' : 'Se déconnecter',
            onPressed:
                state.busy
                    ? null
                    : () => ref.read(authControllerProvider.notifier).logout(),
          ),
        ],
      ),
    );
  }
}

class _DemoNotice extends StatelessWidget {
  const _DemoNotice();

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return _Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Mode démo',
            style: TextStyle(
              color: colors.textPrimary,
              fontSize: 16,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'La connexion nécessite le serveur. Lancez l\'app avec '
            '--dart-define=API_BASE_URL=… et --dart-define=API_FEATURES=auth,cases.',
            style: TextStyle(
              color: colors.textSecondary,
              fontSize: 13,
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }
}

class _Card extends StatelessWidget {
  const _Card({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: context.colors.glass,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: context.colors.glassBorder),
      ),
      child: child,
    );
  }
}

class _Field extends StatelessWidget {
  const _Field({
    required this.controller,
    required this.label,
    this.hint,
    this.obscure = false,
    this.keyboardType,
  });

  final TextEditingController controller;
  final String label;
  final String? hint;
  final bool obscure;
  final TextInputType? keyboardType;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return TextField(
      controller: controller,
      obscureText: obscure,
      keyboardType: keyboardType,
      autocorrect: false,
      style: TextStyle(color: colors.textPrimary, fontSize: 15),
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        labelStyle: TextStyle(color: colors.textSecondary, fontSize: 13),
        hintStyle: TextStyle(color: colors.textMuted, fontSize: 14),
        filled: true,
        fillColor: colors.surfaceVariant,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: colors.outline),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: colors.outline),
        ),
      ),
    );
  }
}
