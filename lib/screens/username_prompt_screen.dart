import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../state/reminder_store.dart';
import '../theme/app_theme.dart';
import '../widgets/smooth_motion.dart';

/// Clean first-launch onboarding screen asking for the user's name before
/// showing the main reminders dashboard.
class UsernamePromptScreen extends StatefulWidget {
  const UsernamePromptScreen({super.key, required this.store});

  final ReminderStore store;

  @override
  State<UsernamePromptScreen> createState() => _UsernamePromptScreenState();
}

class _UsernamePromptScreenState extends State<UsernamePromptScreen> {
  final TextEditingController _controller = TextEditingController();
  final FocusNode _focusNode = FocusNode();
  String? _error;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _focusNode.requestFocus();
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_saving) return;
    final clean = _controller.text.trim();
    if (clean.isEmpty) {
      setState(() => _error = 'Please enter your name');
      return;
    }
    setState(() {
      _error = null;
      _saving = true;
    });
    if (widget.store.settings.hapticsEnabled) {
      HapticFeedback.lightImpact();
    }
    await widget.store.updateSettings(
      widget.store.settings.copyWith(userName: clean),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Scaffold(
      backgroundColor: scheme.surface,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(AppSpacing.xl),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: SmoothFadeSlideIn(
                offsetY: 16,
                duration: const Duration(milliseconds: 380),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'WELCOME TO',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                        letterSpacing: 1.8,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(
                        'REMAINDER',
                        style: AppTypography.displayLg(scheme.onSurface),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xl),
                    Text(
                      'What should we call you?',
                      style: theme.textTheme.headlineMedium,
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      'Your name will greet you right above your focus board.',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    TextField(
                      controller: _controller,
                      focusNode: _focusNode,
                      textCapitalization: TextCapitalization.words,
                      textInputAction: TextInputAction.done,
                      style: theme.textTheme.bodyLarge,
                      onChanged: (_) {
                        if (_error != null) setState(() => _error = null);
                      },
                      onSubmitted: (_) => _submit(),
                      decoration: InputDecoration(
                        hintText: 'Enter your name',
                        errorText: _error,
                        prefixIcon: Icon(
                          Icons.person_outline_rounded,
                          color: scheme.onSurfaceVariant,
                        ),
                        border: const OutlineInputBorder(
                          borderRadius: AppRadii.borderFull,
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: AppRadii.borderFull,
                          borderSide: BorderSide(color: scheme.outlineVariant),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: AppRadii.borderFull,
                          borderSide: BorderSide(
                            color: scheme.primary,
                            width: 1.5,
                          ),
                        ),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.md,
                          vertical: 16,
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    SmoothPressScale(
                      scale: 0.97,
                      hoverScale: 1.015,
                      child: FilledButton(
                        onPressed: _saving ? null : _submit,
                        style: FilledButton.styleFrom(
                          backgroundColor: scheme.primary,
                          foregroundColor: scheme.onPrimary,
                          shape: const StadiumBorder(),
                          padding: const EdgeInsets.symmetric(vertical: 16),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              'Continue',
                              style: theme.textTheme.titleMedium?.copyWith(
                                color: scheme.onPrimary,
                              ),
                            ),
                            const SizedBox(width: AppSpacing.sm),
                            Icon(
                              Icons.arrow_forward_rounded,
                              size: 18,
                              color: scheme.onPrimary,
                            ),
                          ],
                        ),
                      ),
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
