import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/localization/generated/app_localizations.dart';
import '../../../core/api/api_result.dart';
import '../../../core/design_system/components/buttons.dart';
import '../../../core/design_system/components/motif.dart';
import '../../../core/design_system/components/fields.dart';
import '../../../core/design_system/components/glass.dart';
import '../../../core/design_system/components/surfaces.dart';
import '../../../core/design_system/tokens.dart';
import '../../../core/design_system/typography.dart';
import '../../../core/errors/app_error.dart';
import '../../../core/errors/error_copy.dart';
import 'auth_controller.dart';

/// Centered, calm auth frame used by every unauthenticated screen.
class AuthScaffold extends StatelessWidget {
  const AuthScaffold(
      {super.key,
      required this.title,
      this.subtitle,
      required this.child,
      this.footer});

  final String title;
  final String? subtitle;
  final Widget child;
  final Widget? footer;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.type;
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      backgroundColor: c.canvas,
      body: AmbientBackground(
        child: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(Space.xl),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 400),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const BrandMark(size: 36),
                      const SizedBox(width: Space.sm),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(l10n.daftarShab, style: t.heading),
                          Text(l10n.appName, style: t.caption),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: Space.xl),
                  GlassReveal(
                    child: GlassSurface(
                      borderRadius: Radii.allXl,
                      blur: Glass.blurDialog,
                      child: Padding(
                        padding: const EdgeInsets.all(Space.xl),
                        child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(title, style: t.pageTitle),
                        if (subtitle != null) ...[
                          const SizedBox(height: Space.xs),
                          Text(subtitle!, style: t.bodySecondary),
                        ],
                        const SizedBox(height: Space.lg),
                          child,
                        ],
                        ),
                      ),
                    ),
                  ),
                  if (footer != null) ...[
                    const SizedBox(height: Space.lg),
                    footer!
                  ],
                ],
              ),
            ),
          ),
        ),
        ),
      ),
    );
  }
}

String? _validateEmail(AppLocalizations l10n, String? value) {
  final v = value?.trim() ?? '';
  if (v.isEmpty) return l10n.validationEmailRequired;
  final ok = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(v);
  return ok ? null : l10n.validationEmailInvalid;
}

String? _validatePassword(AppLocalizations l10n, String? value) {
  final v = value ?? '';
  if (v.isEmpty) return l10n.validationPasswordRequired;
  if (v.length < 8) return l10n.validationPasswordShort;
  return null;
}

class LoginPage extends ConsumerStatefulWidget {
  const LoginPage({super.key});
  @override
  ConsumerState<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends ConsumerState<LoginPage> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _loading = false;
  AppError? _error;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_loading) return;
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    final error = await ref.read(authControllerProvider.notifier).login(
          email: _email.text,
          password: _password.text,
        );
    if (!mounted) return;
    setState(() {
      _loading = false;
      _error = error;
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final t = context.type;
    // Surface why the user landed here after a session expiry instead
    // of silently presenting a bare login form.
    final auth = ref.watch(authControllerProvider);
    final sessionExpired = auth is AuthUnauthenticated && auth.expired;
    return AuthScaffold(
      title: l10n.loginTitle,
      subtitle: l10n.loginSubtitle,
      footer: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(l10n.noAccount, style: t.bodySecondary),
          const SizedBox(width: Space.xs),
          AppButton(
              label: l10n.createAccount,
              variant: AppButtonVariant.link,
              onPressed: () => context.go('/register')),
        ],
      ),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (_error != null) ...[
              AppNotice(
                  message: localizedErrorMessage(l10n, _error!),
                  tone: BadgeTone.error),
              const SizedBox(height: Space.md),
            ] else if (sessionExpired) ...[
              AppNotice(
                  message: l10n.errorSessionExpired, tone: BadgeTone.warning),
              const SizedBox(height: Space.md),
            ],
            AppTextField(
              label: l10n.emailLabel,
              controller: _email,
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.next,
              autofillHints: const [AutofillHints.email],
              validator: (v) => _validateEmail(l10n, v),
            ),
            const SizedBox(height: Space.md),
            AppTextField(
              label: l10n.passwordLabel,
              controller: _password,
              obscureText: true,
              textInputAction: TextInputAction.done,
              autofillHints: const [AutofillHints.password],
              validator: (v) => v == null || v.isEmpty
                  ? l10n.validationPasswordRequired
                  : null,
              onSubmitted: (_) => _submit(),
            ),
            const SizedBox(height: Space.sm),
            Align(
              alignment: AlignmentDirectional.centerEnd,
              child: AppButton(
                label: l10n.forgotPassword,
                variant: AppButtonVariant.link,
                onPressed: () => context.go('/forgot-password'),
              ),
            ),
            const SizedBox(height: Space.lg),
            AppButton(
              label: _loading ? l10n.signingIn : l10n.signIn,
              loading: _loading,
              expand: true,
              onPressed: _loading ? null : _submit,
            ),
          ],
        ),
      ),
    );
  }
}

class RegisterPage extends ConsumerStatefulWidget {
  const RegisterPage({super.key});
  @override
  ConsumerState<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends ConsumerState<RegisterPage> {
  final _formKey = GlobalKey<FormState>();
  final _first = TextEditingController();
  final _last = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  bool _loading = false;
  AppError? _error;
  String? _sentTo;

  @override
  void dispose() {
    _first.dispose();
    _last.dispose();
    _email.dispose();
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_loading) return;
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    final res = await ref.read(authControllerProvider.notifier).register(
          email: _email.text,
          password: _password.text,
          passwordConfirm: _confirm.text,
          firstName: _first.text,
          lastName: _last.text,
        );
    if (!mounted) return;
    setState(() {
      _loading = false;
      if (res is ApiSuccess) {
        _sentTo = _email.text.trim();
      } else {
        _error = res.errorOrNull;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    if (_sentTo != null) {
      return AuthScaffold(
        title: l10n.registerCheckEmailTitle,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(l10n.registerCheckEmailBody(_sentTo!),
                style: context.type.body),
            const SizedBox(height: Space.lg),
            AppButton(
                label: l10n.backToSignIn,
                expand: true,
                onPressed: () => context.go('/login')),
          ],
        ),
      );
    }
    return AuthScaffold(
      title: l10n.registerTitle,
      subtitle: l10n.registerSubtitle,
      footer: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(l10n.haveAccount, style: context.type.bodySecondary),
          const SizedBox(width: Space.xs),
          AppButton(
              label: l10n.signInInstead,
              variant: AppButtonVariant.link,
              onPressed: () => context.go('/login')),
        ],
      ),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (_error != null) ...[
              AppNotice(
                  message: localizedErrorMessage(l10n, _error!),
                  tone: BadgeTone.error),
              const SizedBox(height: Space.md),
            ],
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                    child: AppTextField(
                        label: l10n.firstNameLabel, controller: _first)),
                const SizedBox(width: Space.sm),
                Expanded(
                    child: AppTextField(
                        label: l10n.lastNameLabel, controller: _last)),
              ],
            ),
            const SizedBox(height: Space.md),
            AppTextField(
              label: l10n.emailLabel,
              controller: _email,
              keyboardType: TextInputType.emailAddress,
              validator: (v) => _validateEmail(l10n, v),
            ),
            const SizedBox(height: Space.md),
            AppTextField(
              label: l10n.passwordLabel,
              controller: _password,
              obscureText: true,
              validator: (v) => _validatePassword(l10n, v),
            ),
            const SizedBox(height: Space.md),
            AppTextField(
              label: l10n.confirmPasswordLabel,
              controller: _confirm,
              obscureText: true,
              validator: (v) =>
                  v != _password.text ? l10n.validationPasswordMismatch : null,
              onSubmitted: (_) => _submit(),
            ),
            const SizedBox(height: Space.lg),
            AppButton(
              label: _loading ? l10n.signingIn : l10n.registerCta,
              loading: _loading,
              expand: true,
              onPressed: _loading ? null : _submit,
            ),
          ],
        ),
      ),
    );
  }
}

class ForgotPasswordPage extends ConsumerStatefulWidget {
  const ForgotPasswordPage({super.key});
  @override
  ConsumerState<ForgotPasswordPage> createState() => _ForgotPasswordPageState();
}

class _ForgotPasswordPageState extends ConsumerState<ForgotPasswordPage> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  bool _loading = false;
  bool _sent = false;

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_loading || !(_formKey.currentState?.validate() ?? false)) return;
    setState(() => _loading = true);
    await ref
        .read(authControllerProvider.notifier)
        .requestPasswordReset(_email.text);
    if (!mounted) return;
    // Always report the same outcome: the backend never reveals account existence.
    setState(() {
      _loading = false;
      _sent = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return AuthScaffold(
      title: l10n.resetPasswordTitle,
      subtitle: l10n.resetPasswordSubtitle,
      child: _sent
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                AppNotice(message: l10n.resetSent, tone: BadgeTone.success),
                const SizedBox(height: Space.lg),
                AppButton(
                    label: l10n.backToSignIn,
                    expand: true,
                    onPressed: () => context.go('/login')),
              ],
            )
          : Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  AppTextField(
                    label: l10n.emailLabel,
                    controller: _email,
                    keyboardType: TextInputType.emailAddress,
                    validator: (v) => _validateEmail(l10n, v),
                    onSubmitted: (_) => _submit(),
                  ),
                  const SizedBox(height: Space.lg),
                  AppButton(
                      label: l10n.sendResetLink,
                      loading: _loading,
                      expand: true,
                      onPressed: _loading ? null : _submit),
                  const SizedBox(height: Space.sm),
                  AppButton(
                      label: l10n.backToSignIn,
                      variant: AppButtonVariant.ghost,
                      onPressed: () => context.go('/login')),
                ],
              ),
            ),
    );
  }
}

class ResetPasswordPage extends ConsumerStatefulWidget {
  const ResetPasswordPage({super.key, required this.token});
  final String token;

  @override
  ConsumerState<ResetPasswordPage> createState() => _ResetPasswordPageState();
}

class _ResetPasswordPageState extends ConsumerState<ResetPasswordPage> {
  final _formKey = GlobalKey<FormState>();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  bool _loading = false;
  bool _done = false;
  AppError? _error;

  @override
  void dispose() {
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_loading || !(_formKey.currentState?.validate() ?? false)) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    final res =
        await ref.read(authControllerProvider.notifier).confirmPasswordReset(
              token: widget.token,
              newPassword: _password.text,
              newPasswordConfirm: _confirm.text,
            );
    if (!mounted) return;
    setState(() {
      _loading = false;
      if (res is ApiSuccess) {
        _done = true;
      } else {
        _error = res.errorOrNull;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    if (widget.token.isEmpty) {
      return AuthScaffold(
        title: l10n.resetPasswordTitle,
        child: Column(
          children: [
            AppNotice(message: l10n.errorNotFound, tone: BadgeTone.error),
            const SizedBox(height: Space.lg),
            AppButton(
                label: l10n.backToSignIn,
                expand: true,
                onPressed: () => context.go('/login')),
          ],
        ),
      );
    }
    return AuthScaffold(
      title: l10n.resetPasswordTitle,
      child: _done
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                AppNotice(
                    message: l10n.passwordResetDone, tone: BadgeTone.success),
                const SizedBox(height: Space.lg),
                AppButton(
                    label: l10n.backToSignIn,
                    expand: true,
                    onPressed: () => context.go('/login')),
              ],
            )
          : Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (_error != null) ...[
                    AppNotice(
                        message: localizedErrorMessage(l10n, _error!),
                        tone: BadgeTone.error),
                    const SizedBox(height: Space.md),
                  ],
                  AppTextField(
                      label: l10n.newPasswordLabel,
                      controller: _password,
                      obscureText: true,
                      validator: (v) => _validatePassword(l10n, v)),
                  const SizedBox(height: Space.md),
                  AppTextField(
                    label: l10n.confirmPasswordLabel,
                    controller: _confirm,
                    obscureText: true,
                    validator: (v) => v != _password.text
                        ? l10n.validationPasswordMismatch
                        : null,
                    onSubmitted: (_) => _submit(),
                  ),
                  const SizedBox(height: Space.lg),
                  AppButton(
                      label: l10n.resetPasswordCta,
                      loading: _loading,
                      expand: true,
                      onPressed: _loading ? null : _submit),
                ],
              ),
            ),
    );
  }
}

class VerifyEmailPage extends ConsumerStatefulWidget {
  const VerifyEmailPage({super.key, required this.token});
  final String token;

  @override
  ConsumerState<VerifyEmailPage> createState() => _VerifyEmailPageState();
}

class _VerifyEmailPageState extends ConsumerState<VerifyEmailPage> {
  late Future<bool> _future;

  @override
  void initState() {
    super.initState();
    _future = _verify();
  }

  Future<bool> _verify() async {
    if (widget.token.isEmpty) return false;
    final user = await ref
        .read(authControllerProvider.notifier)
        .verifyEmail(widget.token);
    return user != null;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return AuthScaffold(
      title: l10n.verifyEmailTitle,
      child: FutureBuilder<bool>(
        future: _future,
        builder: (context, snap) {
          if (snap.connectionState != ConnectionState.done) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(Space.xl),
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            );
          }
          final ok = snap.data ?? false;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AppNotice(
                  message:
                      ok ? l10n.verifyEmailSuccess : l10n.verifyEmailFailed,
                  tone: ok ? BadgeTone.success : BadgeTone.error),
              const SizedBox(height: Space.lg),
              AppButton(
                  label: l10n.backToSignIn,
                  expand: true,
                  onPressed: () => context.go('/login')),
            ],
          );
        },
      ),
    );
  }
}
