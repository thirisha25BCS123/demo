import 'package:material_ui/material_ui.dart';

import '../../../app/app_controller.dart';
import '../../../core/security/input_validator.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../shared/widgets/growth_illustration.dart';

class ParentRegistrationScreen extends StatefulWidget {
  const ParentRegistrationScreen({
    super.key,
    required this.controller,
    required this.onBack,
    required this.onLogin,
    required this.onAccountCreated,
  });

  final AppController controller;
  final VoidCallback onBack;
  final VoidCallback onLogin;
  final VoidCallback onAccountCreated;

  @override
  State<ParentRegistrationScreen> createState() =>
      _ParentRegistrationScreenState();
}

class _ParentRegistrationScreenState extends State<ParentRegistrationScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmationController = TextEditingController();
  bool _hidePassword = true;
  bool _hideConfirmation = true;
  bool _submitting = false;
  bool _showValidation = false;
  String? _error;

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmationController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() {
      _showValidation = true;
      _error = null;
    });
    if (!(_formKey.currentState?.validate() ?? false)) return;

    setState(() => _submitting = true);
    final result = await widget.controller.registerParent(
      name: _nameController.text,
      email: _emailController.text,
      password: _passwordController.text,
    );
    if (!mounted) return;
    setState(() => _submitting = false);

    result.when(
      success: (_) => widget.onAccountCreated(),
      failure: (failure) => setState(() => _error = failure.message),
    );
  }

  String? _validateName(String? value) {
    final result = InputValidator.validateCaregiverName(value ?? '');
    return result.when(
      success: (name) =>
          name.length < 2 ? 'Please enter at least 2 characters.' : null,
      failure: (failure) => failure.message,
    );
  }

  String? _validateEmail(String? value) {
    return InputValidator.validateRequiredEmail(value ?? '').failureOrNull
        ?.message;
  }

  String? _validatePassword(String? value) {
    return InputValidator.validatePassword(value ?? '').failureOrNull?.message;
  }

  String? _validateConfirmation(String? value) {
    if (value == null || value.isEmpty) {
      return 'Please confirm your password.';
    }
    if (value != _passwordController.text) {
      return 'Those passwords don’t match yet.';
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      body: DecoratedBox(
        decoration: BoxDecoration(
          color: theme.scaffoldBackgroundColor,
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              AppColors.lavender.withValues(alpha: 0.07),
              theme.scaffoldBackgroundColor,
              AppColors.mint.withValues(alpha: 0.08),
            ],
          ),
        ),
        child: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final isWide = constraints.maxWidth >= 900;
              final content = isWide
                  ? Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Expanded(
                          child: Padding(
                            padding: const EdgeInsets.only(right: 44),
                            child: _WelcomePanel(onBack: widget.onBack),
                          ),
                        ),
                        SizedBox(
                          width: 460,
                          child: _RegistrationForm(
                            formKey: _formKey,
                            nameController: _nameController,
                            emailController: _emailController,
                            passwordController: _passwordController,
                            confirmationController: _confirmationController,
                            hidePassword: _hidePassword,
                            hideConfirmation: _hideConfirmation,
                            submitting: _submitting,
                            showValidation: _showValidation,
                            error: _error,
                            onTogglePassword: () => setState(
                              () => _hidePassword = !_hidePassword,
                            ),
                            onToggleConfirmation: () => setState(
                              () => _hideConfirmation = !_hideConfirmation,
                            ),
                            onSubmit: _submit,
                            onLogin: widget.onLogin,
                            validateName: _validateName,
                            validateEmail: _validateEmail,
                            validatePassword: _validatePassword,
                            validateConfirmation: _validateConfirmation,
                          ),
                        ),
                      ],
                    )
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _MobileHeader(onBack: widget.onBack),
                        const SizedBox(height: AppSpacing.md),
                        const _LocalAccountNotice(),
                        const SizedBox(height: AppSpacing.md),
                        _RegistrationForm(
                          formKey: _formKey,
                          nameController: _nameController,
                          emailController: _emailController,
                          passwordController: _passwordController,
                          confirmationController: _confirmationController,
                          hidePassword: _hidePassword,
                          hideConfirmation: _hideConfirmation,
                          submitting: _submitting,
                          showValidation: _showValidation,
                          error: _error,
                          onTogglePassword: () => setState(
                            () => _hidePassword = !_hidePassword,
                          ),
                          onToggleConfirmation: () => setState(
                            () => _hideConfirmation = !_hideConfirmation,
                          ),
                          onSubmit: _submit,
                          onLogin: widget.onLogin,
                          validateName: _validateName,
                          validateEmail: _validateEmail,
                          validatePassword: _validatePassword,
                          validateConfirmation: _validateConfirmation,
                        ),
                      ],
                    );

              return SingleChildScrollView(
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    minHeight: constraints.maxHeight,
                  ),
                  child: Align(
                    alignment: Alignment.center,
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 1120),
                      child: Padding(
                        padding: EdgeInsets.symmetric(
                          horizontal: isWide ? 36 : AppSpacing.md,
                          vertical: AppSpacing.md,
                        ),
                        child: content,
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

class _RegistrationForm extends StatelessWidget {
  const _RegistrationForm({
    required this.formKey,
    required this.nameController,
    required this.emailController,
    required this.passwordController,
    required this.confirmationController,
    required this.hidePassword,
    required this.hideConfirmation,
    required this.submitting,
    required this.showValidation,
    required this.error,
    required this.onTogglePassword,
    required this.onToggleConfirmation,
    required this.onSubmit,
    required this.onLogin,
    required this.validateName,
    required this.validateEmail,
    required this.validatePassword,
    required this.validateConfirmation,
  });

  final GlobalKey<FormState> formKey;
  final TextEditingController nameController;
  final TextEditingController emailController;
  final TextEditingController passwordController;
  final TextEditingController confirmationController;
  final bool hidePassword;
  final bool hideConfirmation;
  final bool submitting;
  final bool showValidation;
  final String? error;
  final VoidCallback onTogglePassword;
  final VoidCallback onToggleConfirmation;
  final VoidCallback onSubmit;
  final VoidCallback onLogin;
  final FormFieldValidator<String> validateName;
  final FormFieldValidator<String> validateEmail;
  final FormFieldValidator<String> validatePassword;
  final FormFieldValidator<String> validateConfirmation;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Form(
          key: formKey,
          autovalidateMode: showValidation
              ? AutovalidateMode.onUserInteraction
              : AutovalidateMode.disabled,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Create your account',
                style: theme.textTheme.headlineSmall?.copyWith(
                  color: AppColors.lavender,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'A few details to make this space yours.',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              TextFormField(
                key: const ValueKey('parent-name'),
                controller: nameController,
                enabled: !submitting,
                textCapitalization: TextCapitalization.words,
                autofillHints: const [AutofillHints.name],
                validator: validateName,
                decoration: const InputDecoration(
                  labelText: 'Your name',
                  hintText: 'e.g. Alex Morgan',
                  prefixIcon: Icon(Icons.person_outline_rounded),
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              TextFormField(
                key: const ValueKey('parent-email'),
                controller: emailController,
                enabled: !submitting,
                keyboardType: TextInputType.emailAddress,
                textCapitalization: TextCapitalization.none,
                autocorrect: false,
                autofillHints: const [AutofillHints.email],
                validator: validateEmail,
                decoration: const InputDecoration(
                  labelText: 'Email address',
                  hintText: 'you@example.com',
                  prefixIcon: Icon(Icons.mail_outline_rounded),
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              TextFormField(
                key: const ValueKey('parent-password'),
                controller: passwordController,
                enabled: !submitting,
                obscureText: hidePassword,
                autocorrect: false,
                enableSuggestions: false,
                autofillHints: const [AutofillHints.newPassword],
                validator: validatePassword,
                decoration: InputDecoration(
                  labelText: 'Password',
                  helperText: 'Use at least 8 characters.',
                  prefixIcon: const Icon(Icons.lock_outline_rounded),
                  suffixIcon: IconButton(
                    key: const ValueKey('toggle-password-visibility'),
                    tooltip: hidePassword ? 'Show password' : 'Hide password',
                    onPressed: submitting ? null : onTogglePassword,
                    icon: Icon(
                      hidePassword
                          ? Icons.visibility_outlined
                          : Icons.visibility_off_outlined,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              TextFormField(
                key: const ValueKey('parent-password-confirmation'),
                controller: confirmationController,
                enabled: !submitting,
                obscureText: hideConfirmation,
                autocorrect: false,
                enableSuggestions: false,
                validator: validateConfirmation,
                decoration: InputDecoration(
                  labelText: 'Confirm password',
                  prefixIcon: const Icon(Icons.lock_outline_rounded),
                  suffixIcon: IconButton(
                    key: const ValueKey('toggle-confirmation-visibility'),
                    tooltip: hideConfirmation
                        ? 'Show confirmation'
                        : 'Hide confirmation',
                    onPressed: submitting ? null : onToggleConfirmation,
                    icon: Icon(
                      hideConfirmation
                          ? Icons.visibility_outlined
                          : Icons.visibility_off_outlined,
                    ),
                  ),
                ),
              ),
              if (error != null) ...[
                const SizedBox(height: AppSpacing.md),
                Container(
                  padding: const EdgeInsets.all(AppSpacing.sm),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.errorContainer,
                    borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
                  ),
                  child: Text(
                    error!,
                    style: TextStyle(color: theme.colorScheme.onErrorContainer),
                  ),
                ),
              ],
              const SizedBox(height: AppSpacing.lg),
              SizedBox(
                height: 54,
                child: FilledButton.icon(
                  onPressed: submitting ? null : onSubmit,
                  icon: submitting
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.favorite_rounded, size: 18),
                  label: Text(
                    submitting ? 'Creating your account…' : 'Create Account',
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              Center(
                child: TextButton(
                  onPressed: submitting ? null : onLogin,
                  child: const Text('Already have a family space? Login'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _WelcomePanel extends StatelessWidget {
  const _WelcomePanel({required this.onBack});

  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        TextButton.icon(
          onPressed: onBack,
          icon: const Icon(Icons.arrow_back_rounded),
          label: const Text('Back'),
        ),
        const SizedBox(height: AppSpacing.xl),
        const GrowthIllustration(width: 190, height: 182),
        const SizedBox(height: AppSpacing.lg),
        Text(
          'A little more joy in every growing-up moment.',
          style: theme.textTheme.headlineMedium?.copyWith(
            color: AppColors.lavender,
            fontWeight: FontWeight.w800,
            height: 1.12,
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        Text(
          'Track milestones, keep the tiny stories, and bring your whole care circle along.',
          style: theme.textTheme.bodyLarge?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
            height: 1.55,
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        const _LocalAccountNotice(),
      ],
    );
  }
}

class _MobileHeader extends StatelessWidget {
  const _MobileHeader({required this.onBack});

  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        IconButton(
          tooltip: 'Back to welcome',
          onPressed: onBack,
          icon: const Icon(Icons.arrow_back_rounded),
        ),
        const SizedBox(width: 4),
        const Icon(
          Icons.child_care_rounded,
          color: AppColors.lavender,
          size: 26,
        ),
        const SizedBox(width: 8),
        Text(
          'PlayPath',
          style: Theme.of(context).textTheme.titleLarge?.copyWith(
                color: AppColors.lavender,
                fontWeight: FontWeight.w800,
              ),
        ),
        const Spacer(),
        const Text(
          'AGES 0–5',
          style: TextStyle(
            color: AppColors.mint,
            fontSize: 11,
            fontWeight: FontWeight.w800,
            letterSpacing: 0.7,
          ),
        ),
      ],
    );
  }
}

class _LocalAccountNotice extends StatelessWidget {
  const _LocalAccountNotice();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.mint.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
        border: Border.all(color: AppColors.mint.withValues(alpha: 0.18)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.verified_user_outlined,
            color: AppColors.mint,
            size: 20,
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              'Your password is saved as a secure hash on this device. PlayPath is currently offline-first; accounts do not sync between devices.',
              style: theme.textTheme.bodySmall?.copyWith(height: 1.45),
            ),
          ),
        ],
      ),
    );
  }
}
