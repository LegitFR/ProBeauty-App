// ignore_for_file: use_build_context_synchronously

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:probeauty_app/l10n/app_localizations.dart';
import 'package:probeauty_app/resources/AppColors.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:probeauty_app/services/apple_auth_service.dart';
import 'package:probeauty_app/services/google_auth_service.dart';
import 'package:probeauty_app/widgets/apple_sign_in_button.dart';

class DecisionScreen extends StatefulWidget {
  const DecisionScreen({super.key});

  @override
  State<DecisionScreen> createState() => _DecisionScreenState();
}

class _DecisionScreenState extends State<DecisionScreen> {
  bool _shrink = false;
  bool _showContent = false;
  bool _isGoogleLoading = false;

  @override
  void initState() {
    super.initState();

    Future.delayed(const Duration(milliseconds: 300), () {
      if (mounted) setState(() => _shrink = true);
    });

    Future.delayed(const Duration(milliseconds: 900), () {
      if (mounted) setState(() => _showContent = true);
    });
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
        statusBarBrightness: Brightness.dark,
      ),
      child: Scaffold(
        backgroundColor: AppColors.softIvory,
        body: Stack(
          children: [
            AnimatedPositioned(
              duration: const Duration(milliseconds: 650),
              curve: Curves.easeInOutCubic,
              left: 0,
              right: 0,
              top: _shrink ? size.height * 0.34 : 0,
              bottom: _shrink ? size.height * 0.08 : 0,
              child: Container(
                padding: EdgeInsets.symmetric(
                  horizontal: size.width * 0.06,
                  vertical: size.height * 0.03,
                ),
                decoration: BoxDecoration(
                  color: AppColors.rusticSunset,
                  borderRadius: BorderRadius.circular(_shrink ? 50 : 0),
                ),
                child: AnimatedOpacity(
                  duration: const Duration(milliseconds: 400),
                  opacity: _showContent ? 1 : 0,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Align(
                        alignment: Alignment.centerLeft,
                        child: Text(
                          AppLocalizations.of(context)!.decisionGreeting,
                          style: TextStyle(
                            fontSize: size.width * 0.075,
                            color: Colors.white,
                            fontFamily: "PlayfairDisplayBold",
                          ),
                        ),
                      ),
                      SizedBox(height: size.height * 0.02),
                      Align(
                        alignment: Alignment.centerLeft,
                        child: Text(
                          AppLocalizations.of(context)!.decisionSubtitle,
                          style: TextStyle(
                            fontSize: size.width * 0.035,
                            color: Colors.white,
                            fontFamily: "PoppinsRegular",
                          ),
                        ),
                      ),
                      SizedBox(height: size.height * 0.03),
                      SizedBox(
                        width: size.width * 0.65,
                        height: 45,
                        child: ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(15),
                            ),
                          ),
                          onPressed: () {
                            Navigator.pushNamed(context, '/login');
                          },
                          child: Text(
                            AppLocalizations.of(context)!.loginButton,
                            style: TextStyle(
                              fontFamily: 'PoppinsRegular',
                              fontSize: size.width * 0.04,
                              color: AppColors.rusticSunset,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 20),
                      SizedBox(
                        width: size.width * 0.65,
                        height: 45,
                        child: OutlinedButton(
                          style: OutlinedButton.styleFrom(
                            side: const BorderSide(
                                color: Colors.white, width: 1.5),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(15),
                            ),
                          ),
                          onPressed: () {
                            Navigator.pushNamed(context, '/signup');
                          },
                          child: Text(
                            AppLocalizations.of(context)!.signupButton,
                            style: TextStyle(
                              fontFamily: 'PoppinsRegular',
                              fontSize: size.width * 0.04,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ),
                      SizedBox(height: size.height * 0.04),
                      Text(
                        AppLocalizations.of(context)!.signInWith,
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: size.width * 0.03,
                          fontFamily: "PoppinsBold",
                        ),
                      ),
                      SizedBox(height: size.height * 0.015),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          GestureDetector(
                            onTap: () async {
                              if (_isGoogleLoading) return;

                              setState(() => _isGoogleLoading = true);

                              try {
                                final success =
                                    await GoogleAuthService.signInWithGoogle();

                                if (!success) return;

                                if (!mounted) return;

                                Navigator.pushReplacementNamed(
                                    context, '/home');
                              } catch (e) {
                                debugPrint("GOOGLE SIGN IN ERROR: $e");

                                if (!mounted) return;

                                String message =
                                    "Unable to sign in right now. Please try again later.";

                                final error = e.toString().toLowerCase();

                                if (error.contains("network")) {
                                  message =
                                      "Please check your internet connection and try again.";
                                } else if (error.contains("cancel")) {
                                  message = "Google sign-in was cancelled.";
                                }

                                ScaffoldMessenger.of(context)
                                    .hideCurrentSnackBar();

                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(message),
                                  ),
                                );
                              } finally {
                                if (mounted) {
                                  setState(() => _isGoogleLoading = false);
                                }
                              }
                            },
                            child: AnimatedOpacity(
                              duration: const Duration(milliseconds: 200),
                              opacity: _isGoogleLoading ? 0.5 : 1,
                              child: SizedBox(
                                width: 25,
                                height: 25,
                                child: _isGoogleLoading
                                    ? const CircularProgressIndicator(
                                        strokeWidth: 2.5,
                                        color: Colors.white,
                                      )
                                    : SvgPicture.asset(
                                        "assets/images/icons/google.svg",
                                      ),
                              ),
                            ),
                          ),
                          if (AppleAuthService.isSupported) ...[
                            const SizedBox(width: 24),
                            AppleSignInButton(
                              color: Colors.white,
                              onSuccess: () {
                                Navigator.pushReplacementNamed(context, '/home');
                              },
                            ),
                          ],
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
            Positioned(
              top: size.height * 0.1,
              left: 0,
              right: 0,
              child: Center(
                child: SvgPicture.asset(
                  "assets/images/logos/probeauty_app_logo.svg",
                  width: size.width * 0.2,
                  height: size.height * 0.1,
                  fit: BoxFit.contain,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
