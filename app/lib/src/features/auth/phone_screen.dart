import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../config/app_config.dart';
import '../../l10n/app_localizations.dart';
import 'auth_messages.dart';
import 'auth_repository.dart';
import 'otp_screen.dart';
import 'phone_number.dart';

class PhoneScreen extends ConsumerStatefulWidget {
  const PhoneScreen({super.key});

  @override
  ConsumerState<PhoneScreen> createState() => _PhoneScreenState();
}

class _PhoneScreenState extends ConsumerState<PhoneScreen> {
  final _formKey = GlobalKey<FormState>();
  final _controller = TextEditingController();
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final l = AppLocalizations.of(context);
    setState(() => _error = null);
    if (!_formKey.currentState!.validate()) return;
    final phone = toIndianE164(_controller.text)!;
    setState(() => _busy = true);
    try {
      final result = await ref.read(authRepositoryProvider).requestOtp(phone);
      if (!mounted) return;
      if (result is OtpCodeSent) {
        context.push('/otp', extra: OtpArgs(phone, result.verificationId, result.resendToken));
      }
      // OtpAutoVerified: the router redirects to home on the auth-state change.
    } on AuthException catch (e) {
      setState(() => _error = authFailureMessage(l, e.failure));
    } catch (_) {
      setState(() => _error = l.genericError);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final configured = ref.watch(authRepositoryProvider).isConfigured;
    final theme = Theme.of(context);

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(AppConfig.appName,
                        style: theme.textTheme.displaySmall?.copyWith(color: theme.colorScheme.primary),
                        textAlign: TextAlign.center),
                    if (!AppConfig.isProd)
                      Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Text(l.envBadge(AppConfig.env),
                            style: theme.textTheme.labelSmall, textAlign: TextAlign.center),
                      ),
                    const SizedBox(height: 32),
                    Text(l.loginTitle, style: theme.textTheme.headlineSmall),
                    const SizedBox(height: 8),
                    Text(l.loginSubtitle, style: theme.textTheme.bodyMedium),
                    const SizedBox(height: 24),
                    if (!configured)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 16),
                        child: Card(
                          color: theme.colorScheme.errorContainer,
                          child: Padding(
                            padding: const EdgeInsets.all(12),
                            child: Text(l.firebaseNotConfigured,
                                style: TextStyle(color: theme.colorScheme.onErrorContainer)),
                          ),
                        ),
                      ),
                    TextFormField(
                      key: const Key('phoneField'),
                      controller: _controller,
                      keyboardType: TextInputType.phone,
                      autofillHints: const [AutofillHints.telephoneNumberNational],
                      inputFormatters: [
                        FilteringTextInputFormatter.allow(RegExp(r'[0-9 +\-]')),
                        LengthLimitingTextInputFormatter(16),
                      ],
                      decoration: InputDecoration(
                        labelText: l.phoneLabel,
                        prefixText: '${l.phonePrefix} ',
                        border: const OutlineInputBorder(),
                      ),
                      validator: (v) => toIndianE164(v ?? '') == null ? l.phoneInvalid : null,
                      onFieldSubmitted: (_) => _submit(),
                    ),
                    if (_error != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 12),
                        child: Text(_error!, style: TextStyle(color: theme.colorScheme.error)),
                      ),
                    const SizedBox(height: 24),
                    FilledButton(
                      key: const Key('sendOtpButton'),
                      onPressed: _busy || !configured ? null : _submit,
                      child: _busy
                          ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2))
                          : Text(l.sendOtp),
                    ),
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
