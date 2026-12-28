import 'dart:io' show Platform;
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/services.dart';
import 'package:local_auth/local_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';

class BiometricService {
  static final BiometricService _instance = BiometricService._internal();
  factory BiometricService() => _instance;
  BiometricService._internal();

  final LocalAuthentication _auth = LocalAuthentication();
  static const String _keyBiometricEnabled = 'is_biometric_enabled';

  /// Vérifie si l'appareil supporte la biométrie et si du matériel est disponible (Android / iOS uniquement)
  Future<bool> isAvailable() async {
    if (kIsWeb || (!Platform.isAndroid && !Platform.isIOS)) {
      return false;
    }
    try {
      final bool canAuthenticateWithBiometrics = await _auth.canCheckBiometrics;
      final bool canAuthenticate =
          canAuthenticateWithBiometrics || await _auth.isDeviceSupported();
      return canAuthenticate;
    } on PlatformException catch (_) {
      return false;
    }
  }

  /// Récupère la préférence enregistrée par l'utilisateur
  Future<bool> isEnabled() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_keyBiometricEnabled) ?? false;
  }

  /// Active ou désactive la sécurité biométrique
  Future<void> setEnabled(bool enabled) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_keyBiometricEnabled, enabled);
  }

  /// Déclenche l'authentification biométrique et retourne un message d'erreur explicite en cas d'échec
  Future<String?> authenticateWithDetailedResult(
      {required String localizedReason}) async {
    try {
      final bool didAuthenticate = await _auth.authenticate(
        localizedReason: localizedReason,
        options: const AuthenticationOptions(
          biometricOnly:
              false, // Permet le repli sur le code PIN/schéma si la biométrie n'est pas configurée
          stickyAuth: true,
          useErrorDialogs: true,
        ),
      );
      return didAuthenticate ? null : "Authentification annulée ou échouée.";
    } on PlatformException catch (e) {
      switch (e.code) {
        case 'NotEnrolled':
          return "Aucune empreinte, visage ou code PIN enregistré sur cet appareil. Veuillez configurer le verrouillage dans les paramètres de votre téléphone.";
        case 'NotAvailable':
          return "La biométrie n'est pas disponible sur cet appareil.";
        case 'PasscodeNotSet':
          return "Aucun code PIN / verrouillage d'écran configuré sur l'appareil.";
        case 'LockedOut':
          return "Trop de tentatives échouées. Réessayez plus tard.";
        case 'PermanentlyLockedOut':
          return "Biométrie verrouillée. Déverrouillez l'appareil avec votre code PIN.";
        default:
          return "Erreur d'authentification (${e.message ?? e.code})";
      }
    }
  }

  /// Méthode de compatibilité simple
  Future<bool> authenticate({required String localizedReason}) async {
    final result =
        await authenticateWithDetailedResult(localizedReason: localizedReason);
    return result == null;
  }
}
