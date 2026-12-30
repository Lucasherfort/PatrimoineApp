import 'dart:io' show Platform;
import 'package:flutter/foundation.dart' show kIsWeb;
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
      return canAuthenticateWithBiometrics || await _auth.isDeviceSupported();
    } catch (_) {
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
        biometricOnly: false, // Permet le repli sur le code PIN/schéma
        persistAcrossBackgrounding: true,
      );
      return didAuthenticate ? null : "Authentification annulée ou échouée.";
    } on LocalAuthException catch (e) {
      switch (e.code) {
        case LocalAuthExceptionCode.userCanceled:
        case LocalAuthExceptionCode.systemCanceled:
        case LocalAuthExceptionCode.timeout:
          return "Authentification annulée ou échouée.";
        case LocalAuthExceptionCode.noBiometricsEnrolled:
          return "Aucune empreinte ou visage enregistré sur cet appareil. Veuillez configurer le verrouillage dans les paramètres de votre téléphone.";
        case LocalAuthExceptionCode.noBiometricHardware:
        case LocalAuthExceptionCode.biometricHardwareTemporarilyUnavailable:
          return "La biométrie n'est pas disponible sur cet appareil.";
        case LocalAuthExceptionCode.noCredentialsSet:
          return "Aucun code PIN / verrouillage d'écran configuré sur l'appareil.";
        case LocalAuthExceptionCode.temporaryLockout:
          return "Trop de tentatives échouées. Réessayez plus tard.";
        case LocalAuthExceptionCode.biometricLockout:
          return "Biométrie verrouillée. Déverrouillez l'appareil avec votre code PIN.";
        default:
          return "Erreur d'authentification (${e.description ?? e.code.name})";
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
