import 'package:material_ui/material_ui.dart';

import '../../../app/app_controller.dart';
import '../../../core/security/input_validator.dart';

/// Modal dialogs for configuring or disabling the PBKDF2-SHA256 App Lock PIN.
Future<void> showEnablePinDialog(
  BuildContext context,
  AppController controller,
) {
  return showDialog<void>(
    context: context,
    builder: (_) => _EnablePinDialog(controller: controller),
  );
}

Future<void> showDisablePinDialog(
  BuildContext context,
  AppController controller,
) {
  return showDialog<void>(
    context: context,
    builder: (_) => _DisablePinDialog(controller: controller),
  );
}

class _EnablePinDialog extends StatefulWidget {
  const _EnablePinDialog({required this.controller});
  final AppController controller;

  @override
  State<_EnablePinDialog> createState() => _EnablePinDialogState();
}

class _EnablePinDialogState extends State<_EnablePinDialog> {
  final _pinController = TextEditingController();
  final _confirmController = TextEditingController();
  String? _error;
  bool _saving = false;

  @override
  void dispose() {
    _pinController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final pin = _pinController.text.trim();
    final confirm = _confirmController.text.trim();
    final check = InputValidator.validatePin(pin);
    if (check.isFailure) {
      setState(() => _error = check.failureOrNull!.message);
      return;
    }
    if (pin != confirm) {
      setState(() => _error = 'PIN entries do not match.');
      return;
    }

    setState(() {
      _saving = true;
      _error = null;
    });
    final res = await widget.controller.enablePinLock(pin);
    if (!mounted) return;
    setState(() => _saving = false);
    res.when(
      success: (_) {
        Navigator.of(context).pop();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('App Lock enabled using PBKDF2-SHA256 verification.'),
          ),
        );
      },
      failure: (err) => setState(() => _error = err.message),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Enable 4-Digit App Lock'),
      content: SizedBox(
        width: 360,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Stored exclusively as a CSPRNG-salted PBKDF2-SHA256 hash in secure platform storage.',
            ),
            const SizedBox(height: 14),
            TextField(
              controller: _pinController,
              obscureText: true,
              maxLength: 4,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'New 4-digit PIN',
                counterText: '',
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _confirmController,
              obscureText: true,
              maxLength: 4,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Confirm PIN',
                counterText: '',
              ),
            ),
            if (_error != null) ...[
              const SizedBox(height: 8),
              Text(
                _error!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: _saving ? null : _submit,
          child: const Text('Enable Lock'),
        ),
      ],
    );
  }
}

class _DisablePinDialog extends StatefulWidget {
  const _DisablePinDialog({required this.controller});
  final AppController controller;

  @override
  State<_DisablePinDialog> createState() => _DisablePinDialogState();
}

class _DisablePinDialogState extends State<_DisablePinDialog> {
  final _pinController = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _pinController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final res = await widget.controller.disablePinLock(_pinController.text.trim());
    if (!mounted) return;
    res.when(
      success: (_) {
        Navigator.of(context).pop();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('App Lock disabled.')),
        );
      },
      failure: (err) => setState(() => _error = err.message),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Disable App Lock'),
      content: SizedBox(
        width: 340,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Enter your current PIN to turn off App Lock.'),
            const SizedBox(height: 12),
            TextField(
              controller: _pinController,
              obscureText: true,
              maxLength: 4,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Current PIN',
                counterText: '',
              ),
            ),
            if (_error != null) ...[
              const SizedBox(height: 8),
              Text(
                _error!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(onPressed: _submit, child: const Text('Disable')),
      ],
    );
  }
}
