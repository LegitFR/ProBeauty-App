import 'dart:convert';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:probeauty_app/l10n/app_localizations.dart';
import 'package:probeauty_app/pages/decision_screen.dart';
import 'package:probeauty_app/pages/language_selection_screen.dart';
import 'package:probeauty_app/resources/AppColors.dart';
import 'package:probeauty_app/services/api_client.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final ScrollController _scrollController = ScrollController();

  String userName = "";
  String userEmail = "";

  @override
  void initState() {
    super.initState();
    _loadUserData();
  }

  Future<void> _loadUserData() async {
    final prefs = await SharedPreferences.getInstance();

    setState(() {
      userName = prefs.getString("userName") ?? "User";
      userEmail = prefs.getString("userEmail") ?? "";
    });
  }

  Future<void> _contactSupport() async {
    final l10n = AppLocalizations.of(context)!;
    final uri = Uri(
      scheme: 'mailto',
      path: 'support@probeautyapp.com',
      query: 'subject=ProBeauty%20Support',
    );

    var opened = false;
    try {
      opened = await launchUrl(uri);
    } catch (_) {
      opened = false;
    }

    if (!opened && mounted) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(l10n.supportEmailUnavailable)));
    }
  }

  Future<void> _deleteAccount() async {
    final l10n = AppLocalizations.of(context)!;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.softIvory,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: Text(
          l10n.deleteAccountTitle,
          style: const TextStyle(
            fontFamily: "PoppinsSemiBold",
            color: Colors.black,
          ),
        ),
        content: Text(
          l10n.deleteAccountMessage,
          style: const TextStyle(
            fontFamily: "PoppinsRegular",
            color: Colors.black87,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(
              l10n.deleteAccountCancel,
              style: const TextStyle(
                color: Colors.black54,
                fontFamily: "PoppinsMedium",
              ),
            ),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red.shade700,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            onPressed: () => Navigator.pop(context, true),
            child: Text(
              l10n.deleteAccountConfirm,
              style: const TextStyle(
                color: Colors.white,
                fontFamily: "PoppinsSemiBold",
              ),
            ),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => const Center(child: CircularProgressIndicator()),
    );

    String? errorMessage;
    try {
      final response = await ApiClient.delete("/api/v1/user/me");

      if (response.statusCode != 200) {
        try {
          final body = jsonDecode(response.body);
          errorMessage = body is Map ? body["message"] as String? : null;
        } catch (_) {}
        errorMessage ??= l10n.deleteAccountFailed;
      }
    } catch (_) {
      errorMessage = l10n.deleteAccountFailed;
    }

    if (!mounted) return;
    Navigator.of(context, rootNavigator: true).pop(); // close the loader

    if (errorMessage != null) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(errorMessage)));
      return;
    }

    // Best-effort sign-out of the social providers, then wipe the local session.
    try {
      await GoogleSignIn().signOut();
      await FirebaseAuth.instance.signOut();
    } catch (_) {}

    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();

    if (!mounted) return;

    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => const DecisionScreen()),
      (_) => false,
    );
  }

  String _getInitials(String name) {
    if (name.trim().isEmpty) return "";

    final parts = name.trim().split(" ");
    if (parts.length == 1) {
      return parts[0][0].toUpperCase();
    }
    return (parts[0][0] + parts[1][0]).toUpperCase();
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final screenHeight = MediaQuery.of(context).size.height;

    return Scaffold(
      backgroundColor: AppColors.softIvory,
      body: SafeArea(
        bottom: true,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 18.0),
          child: ListView(
            controller: _scrollController,
            physics: const BouncingScrollPhysics(),
            children: [
              SizedBox(height: screenHeight * 0.04),

              // Title
              Text(
                l10n.profileTitle,
                style: TextStyle(
                  fontFamily: 'PlayfairDisplayBold',
                  color: Colors.black,
                  fontSize: screenHeight * 0.04,
                ),
              ),

              SizedBox(height: screenHeight * 0.03),

              // Profile card
              GestureDetector(
                onTap: () async {
                  final updated = await Navigator.pushNamed(
                    context,
                    "/profile_details",
                  );

                  if (updated == true) {
                    _loadUserData();
                  }
                },
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 18, vertical: 30),
                  decoration: BoxDecoration(
                    color: AppColors.softIvory,
                    border: Border.all(color: Colors.black, width: 2.5),
                    borderRadius: BorderRadius.circular(22),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.05),
                        blurRadius: 8,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Row(
                    children: [
                      // Profile Initials Circle
                      Container(
                        width: 65,
                        height: 65,
                        decoration: const BoxDecoration(
                          shape: BoxShape.circle,
                          color: AppColors.rusticSunset,
                        ),
                        child: Center(
                          child: Text(
                            _getInitials(userName),
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 30,
                              fontFamily: "PoppinsMedium",
                            ),
                          ),
                        ),
                      ),

                      const SizedBox(width: 18),

                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // Username
                            Text(
                              userName,
                              style: const TextStyle(
                                fontSize: 18,
                                fontFamily: 'PoppinsSemiBold',
                                color: Colors.black,
                              ),
                            ),
                            const SizedBox(height: 6),

                            // Subtitle
                            Row(
                              children: [
                                Text(
                                  l10n.profileEdit,
                                  style: const TextStyle(
                                    fontSize: 14,
                                    color: Colors.black,
                                    fontFamily: 'PoppinsRegular',
                                  ),
                                ),
                                const SizedBox(width: 6),
                                const Icon(
                                  Icons.edit_outlined,
                                  size: 16,
                                  color: AppColors.rusticSunset,
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 25),

              // Menu items
              _buildMenuItem(Icons.favorite_border, l10n.profileMenuFavourites,
                  () {
                Navigator.pushNamed(context, "/favourites");
              }),
              _buildMenuItem(
                  Icons.location_on_outlined, l10n.profileMenuSavedAddresses,
                  () {
                Navigator.pushNamed(context, "/saved_address");
              }),
              _buildMenuItem(
                  Icons.shopping_bag_outlined, l10n.profileMenuOrders, () {
                Navigator.pushNamed(context, "/orders");
              }),
              // _buildMenuItem(Icons.credit_card_outlined,
              //     l10n.profileMenuPaymentMethods, () {}),
              // _buildMenuItem(Icons.card_giftcard_outlined,
              //     l10n.profileMenuGiftCard, () {}),
              _buildMenuItem(
                  Icons.notifications_outlined, l10n.profileMenuNotifications,
                  () {
                Navigator.pushNamed(context, "/notification");
              }),
              // _buildMenuItem(
              //     Icons.settings_outlined, l10n.profileMenuSettings, () {}),

              const SizedBox(height: 8),

              // Language & Support Row
              Row(
                mainAxisAlignment: MainAxisAlignment.start,
                children: [
                  TextButton.icon(
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const LanguageSelectionScreen(),
                        ),
                      );
                    },
                    icon: SvgPicture.asset(
                      'assets/images/icons/english_icon.svg',
                      height: 22,
                      colorFilter: const ColorFilter.mode(
                        AppColors.rusticSunset,
                        BlendMode.srcIn,
                      ),
                    ),
                    label: Text(
                      l10n.profileLanguageEnglish,
                      style: const TextStyle(
                        color: AppColors.rusticSunset,
                        fontFamily: 'PoppinsMedium',
                      ),
                    ),
                  ),
                  const SizedBox(width: 15),
                  TextButton.icon(
                    onPressed: _contactSupport,
                    icon: SvgPicture.asset(
                      'assets/images/icons/support_icon.svg',
                      height: 22,
                      colorFilter: const ColorFilter.mode(
                        AppColors.rusticSunset,
                        BlendMode.srcIn,
                      ),
                    ),
                    label: Text(
                      l10n.profileSupport,
                      style: const TextStyle(
                        color: AppColors.rusticSunset,
                        fontFamily: 'PoppinsMedium',
                      ),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 8),

              // Logout Button
              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton(
                  onPressed: () async {
                    final shouldLogout = await showDialog<bool>(
                      context: context,
                      builder: (context) {
                        return AlertDialog(
                          backgroundColor: AppColors.softIvory,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(18),
                          ),
                          title: const Text(
                            "Log out",
                            style: TextStyle(
                              fontFamily: "PoppinsSemiBold",
                              color: Colors.black,
                            ),
                          ),
                          content: const Text(
                            "Are you sure you want to log out?",
                            style: TextStyle(
                              fontFamily: "PoppinsRegular",
                              color: Colors.black87,
                            ),
                          ),
                          actions: [
                            TextButton(
                              onPressed: () {
                                Navigator.pop(context, false);
                              },
                              child: const Text(
                                "Cancel",
                                style: TextStyle(
                                  color: Colors.black54,
                                  fontFamily: "PoppinsMedium",
                                ),
                              ),
                            ),
                            ElevatedButton(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.rusticSunset,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(10),
                                ),
                              ),
                              onPressed: () {
                                Navigator.pop(context, true);
                              },
                              child: const Text(
                                "Log out",
                                style: TextStyle(
                                  color: Colors.white,
                                  fontFamily: "PoppinsSemiBold",
                                ),
                              ),
                            ),
                          ],
                        );
                      },
                    );

                    if (shouldLogout != true) return;

                    final prefs = await SharedPreferences.getInstance();

                    await prefs.clear();

                    if (!mounted) return;

                    Navigator.pushAndRemoveUntil(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const DecisionScreen(),
                      ),
                      (_) => false,
                    );
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.rusticSunset,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(15),
                    ),
                  ),
                  child: Text(
                    l10n.profileLogout,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontFamily: 'PoppinsSemiBold',
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 8),

              // Delete account (required by App Store guideline 5.1.1(v))
              Center(
                child: TextButton(
                  onPressed: _deleteAccount,
                  child: Text(
                    l10n.deleteAccountButton,
                    style: TextStyle(
                      color: Colors.red.shade700,
                      fontFamily: 'PoppinsMedium',
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 25),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMenuItem(IconData icon, String title, VoidCallback onTap) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 7),
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: AppColors.softIvory,
        borderRadius: BorderRadius.circular(18),
        boxShadow: const [
          BoxShadow(
            color: Colors.black12,
            offset: Offset(0, 1),
            blurRadius: 2,
          ),
        ],
      ),
      child: ListTile(
        leading: Icon(icon, color: Colors.black),
        title: Text(
          title,
          style: const TextStyle(
            fontSize: 17,
            fontFamily: 'PoppinsMedium',
            color: Colors.black,
          ),
        ),
        trailing: const Icon(Icons.chevron_right, color: Colors.black),
        onTap: onTap,
      ),
    );
  }
}
