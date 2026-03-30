import 'package:flutter/material.dart';
import 'package:local_auth/local_auth.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../service_locator.dart';

class AppLockScreen extends StatefulWidget {
  final VoidCallback onUnlocked;

  const AppLockScreen({super.key, required this.onUnlocked});

  @override
  State<AppLockScreen> createState() => _AppLockScreenState();
}

class _AppLockScreenState extends State<AppLockScreen> {
  final _localAuth = LocalAuthentication();
  final List<String> _enteredDigits = [];
  String? _errorMessage;
  bool _biometricAttempted = false;

  static const int _pinLength = 4;

  @override
  void initState() {
    super.initState();
    // Auto-attempt biometric if it is enabled
    if (ServiceLocator.hiveConfigStore.biometricEnabled) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _tryBiometric());
    }
  }

  Future<void> _tryBiometric() async {
    if (_biometricAttempted) return;
    _biometricAttempted = true;
    try {
      final authenticated = await _localAuth.authenticate(
        localizedReason: 'Unlock Fynnix to view your finances',
        options: const AuthenticationOptions(
          biometricOnly: true,
          stickyAuth: true,
        ),
      );
      if (authenticated && mounted) {
        widget.onUnlocked();
      }
    } catch (_) {
      // Fall through to PIN entry
    }
  }

  void _onDigitTap(String digit) {
    if (_enteredDigits.length >= _pinLength) return;
    setState(() {
      _enteredDigits.add(digit);
      _errorMessage = null;
    });
    if (_enteredDigits.length == _pinLength) {
      _verifyPin();
    }
  }

  void _onDelete() {
    if (_enteredDigits.isEmpty) return;
    setState(() => _enteredDigits.removeLast());
  }

  void _verifyPin() {
    final pin = _enteredDigits.join();
    if (ServiceLocator.hiveConfigStore.verifyPin(pin)) {
      widget.onUnlocked();
    } else {
      setState(() {
        _enteredDigits.clear();
        _errorMessage = 'Incorrect PIN. Try again.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 40),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Spacer(),
              // Lock icon
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: AppTheme.accentAmber.withOpacity(0.1),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.lock_outline,
                    color: AppTheme.accentAmber, size: 40),
              ),
              const SizedBox(height: 24),
              Text('Enter PIN', style: AppTextStyles.headingLarge),
              const SizedBox(height: 8),
              Text(
                'Your data is encrypted and protected',
                style: AppTextStyles.bodyMedium
                    .copyWith(color: AppTheme.textSecondary),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 40),

              // PIN dots
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(_pinLength, (i) {
                  final filled = i < _enteredDigits.length;
                  return Container(
                    margin: const EdgeInsets.symmetric(horizontal: 10),
                    width: 16,
                    height: 16,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: filled ? AppTheme.accentAmber : Colors.transparent,
                      border: Border.all(
                        color: filled
                            ? AppTheme.accentAmber
                            : AppTheme.borderColor,
                        width: 1.5,
                      ),
                    ),
                  );
                }),
              ),

              if (_errorMessage != null) ...[
                const SizedBox(height: 16),
                Text(_errorMessage!,
                    style: AppTextStyles.bodyMedium
                        .copyWith(color: AppTheme.dangerRed)),
              ],

              const SizedBox(height: 40),

              // Numpad
              _buildNumpad(),

              const Spacer(),

              // Biometric fallback button
              if (ServiceLocator.hiveConfigStore.biometricEnabled)
                TextButton.icon(
                  onPressed: () {
                    _biometricAttempted = false;
                    _tryBiometric();
                  },
                  icon: const Icon(Icons.fingerprint,
                      color: AppTheme.accentAmber),
                  label: Text('Use biometrics',
                      style: AppTextStyles.bodyMedium
                          .copyWith(color: AppTheme.accentAmber)),
                ),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildNumpad() {
    final rows = [
      ['1', '2', '3'],
      ['4', '5', '6'],
      ['7', '8', '9'],
      ['', '0', 'del'],
    ];

    return Column(
      children: rows.map((row) {
        return Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: row.map((key) {
            if (key.isEmpty) return const SizedBox(width: 72, height: 72);
            return GestureDetector(
              onTap: () => key == 'del' ? _onDelete() : _onDigitTap(key),
              child: Container(
                width: 72,
                height: 72,
                margin: const EdgeInsets.symmetric(vertical: 6),
                decoration: BoxDecoration(
                  color: AppTheme.elevatedSurfaceColor,
                  borderRadius: BorderRadius.circular(36),
                  border: Border.all(color: AppTheme.borderColor),
                ),
                child: Center(
                  child: key == 'del'
                      ? const Icon(Icons.backspace_outlined,
                          color: AppTheme.textSecondary, size: 22)
                      : Text(key,
                          style: AppTextStyles.headingMedium
                              .copyWith(color: AppTheme.textPrimary)),
                ),
              ),
            );
          }).toList(),
        );
      }).toList(),
    );
  }
}
