import 'package:flutter/material.dart';

import '../core/constants/app_colors.dart';

/// Reusable centered operation-result message.
/// Visual design reused from the existing success dialog used in
/// add_class_screen.dart / add_session_screen.dart:
/// - white card, borderRadius 16
/// - icon: check_circle (success) / error (failure), size 55
/// - success color: Color(0xFF059669) / AppColors.success
/// - error color: AppColors.error
/// - title typography: fontSize 18, FontWeight.bold, centered
/// - padding/spacing matching the dialog content
class AppMessage {
  static OverlayEntry? _entry;

  static void showSuccess(BuildContext context, String message) {
    _show(context, message: message, isSuccess: true);
  }

  static void showError(BuildContext context, String message) {
    _show(context, message: message, isSuccess: false);
  }

  static void _show(
    BuildContext context, {
    required String message,
    required bool isSuccess,
  }) {
    final overlay = Overlay.of(context, rootOverlay: true);

    _removeCurrent();

    late OverlayEntry entry;
    entry = OverlayEntry(
      builder: (context) => _CenterMessageOverlay(
        message: message,
        isSuccess: isSuccess,
        onDismissed: () {
          if (_entry == entry) {
            _entry?.remove();
            _entry = null;
          }
        },
      ),
    );

    _entry = entry;
    overlay.insert(entry);
  }

  static void _removeCurrent() {
    _entry?.remove();
    _entry = null;
  }
}

class _CenterMessageOverlay extends StatefulWidget {
  final String message;
  final bool isSuccess;
  final VoidCallback onDismissed;

  const _CenterMessageOverlay({
    required this.message,
    required this.isSuccess,
    required this.onDismissed,
  });

  @override
  State<_CenterMessageOverlay> createState() => _CenterMessageOverlayState();
}

class _CenterMessageOverlayState extends State<_CenterMessageOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _opacity;
  late final Animation<double> _scale;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 200),
      reverseDuration: const Duration(milliseconds: 200),
    );
    _opacity = CurvedAnimation(parent: _controller, curve: Curves.easeOut);
    _scale = Tween<double>(begin: 0.95, end: 1.0).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeOut),
    );

    _controller.forward();
    _autoDismiss();
  }

  Future<void> _autoDismiss() async {
    await Future.delayed(const Duration(milliseconds: 1800));
    if (!mounted) return;
    await _controller.reverse();
    if (mounted) widget.onDismissed();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Reuse existing centered success-dialog design: success icon used #059669.
    final color = widget.isSuccess ? const Color(0xFF059669) : AppColors.error;
    final icon = widget.isSuccess ? Icons.check_circle : Icons.error;

    return Positioned.fill(
      child: IgnorePointer(
        ignoring: true,
        child: SafeArea(
          child: Center(
            child: FadeTransition(
              opacity: _opacity,
              child: ScaleTransition(
                scale: _scale,
                child: Material(
                  color: Colors.transparent,
                  child: Container(
                    constraints: const BoxConstraints(maxWidth: 320),
                    margin: const EdgeInsets.symmetric(horizontal: 32),
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: const [
                        BoxShadow(
                          color: Color(0x1A000000),
                          blurRadius: 12,
                          offset: Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          icon,
                          color: color,
                          size: 55,
                        ),
                        const SizedBox(height: 15),
                        Text(
                          widget.message,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: AppColors.textPrimary,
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
      ),
    );
  }
}
