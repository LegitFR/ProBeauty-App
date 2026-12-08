import 'dart:convert';
import 'dart:io' show Platform;
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sign_in_with_apple/sign_in_with_apple.dart';
import 'package:probeauty_app/services/api_client.dart';

enum AppleSignInResult { success, cancelled, failed }

class AppleAuthService {
  /// Sign in with Apple is only offered on iOS.
  static bool get isSupported => !kIsWeb && Platform.isIOS;

  static String _generateNonce([int length = 32]) {
    const chars =
        'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-._';
    final random = Random.secure();
    return List.generate(length, (_) => chars[random.nextInt(chars.length)])
        .join();
  }

  static Future<AppleSignInResult> signInWithApple() async {
    try {
      final rawNonce = _generateNonce();
      final hashedNonce = sha256.convert(utf8.encode(rawNonce)).toString();

      final credential = await SignInWithApple.getAppleIDCredential(
        scopes: [
          AppleIDAuthorizationScopes.email,
          AppleIDAuthorizationScopes.fullName,
        ],
        nonce: hashedNonce,
      );

      final identityToken = credential.identityToken;
      if (identityToken == null) {
        throw Exception("Apple identity token missing");
      }

      // Apple only returns the name on the very first authorization.
      final fullName = [credential.givenName, credential.familyName]
          .where((part) => part != null && part.trim().isNotEmpty)
          .join(' ');

      final response = await ApiClient.post(
        "/api/v1/auth/apple",
        body: {
          "identityToken": identityToken,
          "nonce": rawNonce,
          if (fullName.isNotEmpty) "fullName": fullName,
        },
      );

      final Map<String, dynamic> data =
          response.body.isNotEmpty ? jsonDecode(response.body) : {};

      if (response.statusCode != 200 && response.statusCode != 201) {
        debugPrint("APPLE LOGIN REJECTED: ${response.statusCode}");
        return AppleSignInResult.failed;
      }

      final prefs = await SharedPreferences.getInstance();
      await prefs.setString("accessToken", data["accessToken"]);
      await prefs.setString("refreshToken", data["refreshToken"]);

      final user = data["user"];
      if (user != null) {
        await prefs.setString("userId", user["id"]);
        await prefs.setString("userName", user["name"]);
        await prefs.setString("userEmail", user["email"]);
        if (user["phone"] != null) {
          await prefs.setString("userPhone", user["phone"]);
        }
      }

      return AppleSignInResult.success;
    } on SignInWithAppleAuthorizationException catch (e) {
      if (e.code == AuthorizationErrorCode.canceled) {
        return AppleSignInResult.cancelled;
      }
      debugPrint("APPLE SIGN IN ERROR = ${e.code}");
      return AppleSignInResult.failed;
    } catch (e) {
      debugPrint("APPLE SIGN IN ERROR = $e");
      return AppleSignInResult.failed;
    }
  }
}
