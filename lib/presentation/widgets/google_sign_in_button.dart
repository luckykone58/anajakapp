import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../data/services/google_auth_service.dart';
import '../providers/app_providers.dart';
import '../routing/app_router.dart';

/// Branded-style "Continue with Google" control: white surface, G logo, shadow, loading state.
class GoogleSignInButton extends ConsumerStatefulWidget {
  const GoogleSignInButton({
    super.key,
    this.enabled = true,
    this.width,
  });

  /// When false, taps are ignored (e.g. while parent form is submitting).
  final bool enabled;

  final double? width;

  @override
  ConsumerState<GoogleSignInButton> createState() => _GoogleSignInButtonState();
}

class _GoogleSignInButtonState extends ConsumerState<GoogleSignInButton> {
  bool _busy = false;

  Future<void> _onPressed() async {
    if (!widget.enabled || _busy) return;

    setState(() => _busy = true);
    final google = ref.read(googleAuthServiceProvider);
    final auth = ref.read(authServiceProvider);

    final googleResult = await google.signIn();
    if (!mounted) return;

    GoogleSignInCredentials? cred;
    googleResult.when(
      success: (c) => cred = c,
      failure: (msg, _) {
        if (!mounted) return;
        setState(() => _busy = false);
        if (msg != 'Sign in cancelled') {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(msg), behavior: SnackBarBehavior.floating),
          );
        }
      },
    );
    if (cred == null) return;

    final credentials = cred!;
    final apiResult = await auth.loginWithGoogle(
      email: credentials.email,
      idToken: credentials.idToken,
      accessToken:
          credentials.accessToken.isEmpty ? null : credentials.accessToken,
      emailVerified: credentials.emailVerified,
    );

    if (!mounted) return;
    setState(() => _busy = false);

    apiResult.when(
      success: (_) {
        ref.read(authStateNotifierProvider).setLoggedIn(true);
        // Post-frame + router ref: avoids stale [BuildContext] after native Google Sign-In activity.
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!context.mounted) return;
          ref.read(goRouterProvider).go(AppRoutes.home);
        });
      },
      failure: (message, _) async {
        await google.signOut();
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              message.isNotEmpty ? message : 'Login failed',
            ),
            behavior: SnackBarBehavior.floating,
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final canTap = widget.enabled && !_busy;

    return SizedBox(
      width: widget.width ?? double.infinity,
      height: 52,
      child: Material(
        color: Colors.white,
        elevation: canTap ? 1 : 0,
        shadowColor: Colors.black26,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
          side: BorderSide(
            color: canTap ? const Color(0xFF747775) : Colors.grey.shade400,
            width: 1,
          ),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(8),
          onTap: canTap ? _onPressed : null,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (_busy)
                  const SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(strokeWidth: 2.2),
                  )
                else
                  _GoogleMark(size: 22),
                const SizedBox(width: 12),
                Flexible(
                  child: Text(
                    'Continue with Google',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.roboto(
                      fontSize: 15,
                      fontWeight: FontWeight.w500,
                      color: canTap ? const Color(0xFF1F1F1F) : Colors.grey,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Multi-color G (simplified) when network logo fails — keeps layout stable.
class _GoogleMark extends StatelessWidget {
  const _GoogleMark({required this.size});

  final double size;

  static const String _logoUrl =
      'https://developers.google.com/identity/images/g-logo.png';

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: Image.network(
        _logoUrl,
        fit: BoxFit.contain,
        errorBuilder: (_, __, ___) => DecoratedBox(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(4),
            border: Border.all(color: const Color(0xFFdadce0)),
          ),
          child: Center(
            child: Text(
              'G',
              style: TextStyle(
                color: const Color(0xFF4285F4),
                fontSize: size * 0.55,
                fontWeight: FontWeight.w600,
                height: 1,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
