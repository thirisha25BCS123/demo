import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../../app/app_controller.dart';
import '../../../core/theme/app_spacing.dart';

/// Privacy lock screen gated by a PBKDF2-SHA256 4-digit caregiver PIN with
/// brute-force lockout backoff.
class PinLockScreen extends StatefulWidget {
  const PinLockScreen({super.key, required this.controller});
  final AppController controller;

  @override
  State<PinLockScreen> createState() => _PinLockScreenState();
}

class _PinLockScreenState extends State<PinLockScreen> {
  final _pinController = TextEditingController();
  String? _error;
  bool _verifying = false;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _syncLockoutTimer();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _pinController.dispose();
    super.dispose();
  }

  void _syncLockoutTimer() {
    _timer?.cancel();
    if (!widget.controller.isInPinLockout) return;
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (!widget.controller.isInPinLockout) {
        timer.cancel();
        setState(() => _error = null);
      } else {
        setState(() {});
      }
    });
  }

  Future<void> _unlock() async {
    final pin = _pinController.text.trim();
    if (pin.length != 4) {
      setState(() => _error = 'Enter your 4-digit PIN.');
      return;
    }

    setState(() {
      _verifying = true;
      _error = null;
    });

    final result = await widget.controller.unlockWithPin(pin);
    if (!mounted) return;
    setState(() => _verifying = false);

    result.when(
      success: (matched) {
        if (!matched) {
          _pinController.clear();
          _syncLockoutTimer();
          setState(() {
            _error = widget.controller.isInPinLockout
                ? 'Too many incorrect attempts. Locked for ${widget.controller.remainingLockoutSeconds}s.'
                : 'Incorrect PIN. Please try again.';
          });
        }
      },
      failure: (err) {
        _syncLockoutTimer();
        setState(() => _error = err.message);
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final lockedOut = widget.controller.isInPinLockout;
    final remaining = widget.controller.remainingLockoutSeconds;

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(AppSpacing.xl),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 400),
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.xl),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 64,
                        height: 64,
                        decoration: BoxDecoration(
                          color: theme.colorScheme.primary.withValues(alpha: 0.14),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          Icons.lock_rounded,
                          size: 30,
                          color: theme.colorScheme.primary,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      Text(
                        'PlayPath is Locked',
                        style: theme.textTheme.headlineSmall,
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Enter your 4-digit caregiver PIN to view child milestones and notes.',
                        textAlign: TextAlign.center,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                      if (widget.controller.bannerError != null) ...[
                        const SizedBox(height: AppSpacing.sm),
                        Text(
                          widget.controller.bannerError!,
                          textAlign: TextAlign.center,
                          style: TextStyle(color: theme.colorScheme.error),
                        ),
                      ],
                      const SizedBox(height: AppSpacing.lg),
                      TextField(
                        controller: _pinController,
                        enabled: !lockedOut && !_verifying,
                        obscureText: true,
                        maxLength: 4,
                        keyboardType: TextInputType.number,
                        textAlign: TextAlign.center,
                        style: theme.textTheme.headlineSmall?.copyWith(
                          letterSpacing: 12,
                        ),
                        decoration: const InputDecoration(
                          counterText: '',
                          hintText: '••••',
                        ),
                        onSubmitted: (_) => _unlock(),
                      ),
                      if (lockedOut) ...[
                        const SizedBox(height: 10),
                        Text(
                          'Try again in ${remaining}s',
                          style: TextStyle(
                            color: theme.colorScheme.error,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ] else if (_error != null) ...[
                        const SizedBox(height: 10),
                        Text(
                          _error!,
                          textAlign: TextAlign.center,
                          style: TextStyle(color: theme.colorScheme.error),
                        ),
                      ],
                      const SizedBox(height: AppSpacing.lg),
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton(
                          onPressed: lockedOut || _verifying ? null : _unlock,
                          child: _verifying
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(strokeWidth: 2),
                                )
                              : const Text('Unlock Workspace'),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
