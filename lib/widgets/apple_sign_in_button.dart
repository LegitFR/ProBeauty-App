import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:probeauty_app/services/apple_auth_service.dart';

/// Icon-only "Sign in with Apple" button. Renders nothing on platforms where
/// Sign in with Apple is unavailable (everything except iOS).
class AppleSignInButton extends StatefulWidget {
  const AppleSignInButton({
    super.key,
    required this.onSuccess,
    this.color = Colors.black,
  });

  final VoidCallback onSuccess;
  final Color color;

  @override
  State<AppleSignInButton> createState() => _AppleSignInButtonState();
}

class _AppleSignInButtonState extends State<AppleSignInButton> {
  bool _loading = false;

  Future<void> _signIn() async {
    if (_loading) return;
    setState(() => _loading = true);

    final result = await AppleAuthService.signInWithApple();

    if (!mounted) return;
    setState(() => _loading = false);

    switch (result) {
      case AppleSignInResult.success:
        widget.onSuccess();
        break;
      case AppleSignInResult.cancelled:
        break;
      case AppleSignInResult.failed:
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            const SnackBar(content: Text("Unable to sign in with Apple.")),
          );
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!AppleAuthService.isSupported) return const SizedBox.shrink();

    return Semantics(
      button: true,
      label: "Sign in with Apple",
      child: GestureDetector(
        onTap: _signIn,
        child: AnimatedOpacity(
          duration: const Duration(milliseconds: 200),
          opacity: _loading ? 0.5 : 1,
          child: SizedBox(
            width: 25,
            height: 25,
            child: _loading
                ? CircularProgressIndicator(
                    strokeWidth: 2.5, color: widget.color)
                : SvgPicture.asset(
                    "assets/images/icons/apple.svg",
                    colorFilter:
                        ColorFilter.mode(widget.color, BlendMode.srcIn),
                  ),
          ),
        ),
      ),
    );
  }
}
