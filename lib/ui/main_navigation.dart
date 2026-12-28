import 'package:flutter/material.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:patrimoine360/services/biometric_service.dart';

import '../l10n/app_localizations.dart';
import 'home_page.dart';
import 'analysis_page.dart';
import 'budget_page.dart';
import 'simulators_page.dart';
import 'profile_page.dart';

class MainNavigation extends StatefulWidget {
  const MainNavigation({super.key});

  @override
  State<MainNavigation> createState() => _MainNavigationState();
}

class _MainNavigationState extends State<MainNavigation>
    with WidgetsBindingObserver {
  int _currentIndex = 0;

  String appVersion = '';
  String appName = 'Patrimoine 360';

  // Couleur officielle
  static const Color colorBlueMain = Color(0xFF0D71EE);

  final GlobalKey<HomePageState> _homeKey = GlobalKey<HomePageState>();

  bool _isAuthenticating = false;
  bool _hasAuthenticated = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _loadAppInfo();
    _checkBiometricAuth();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _checkBiometricAuth();
    } else if (state == AppLifecycleState.paused || state == AppLifecycleState.inactive) {
      _hasAuthenticated = false;
    }
  }

  Future<void> _checkBiometricAuth() async {
    if (_isAuthenticating || _hasAuthenticated) return;

    final isEnabled = await BiometricService().isEnabled();
    if (!isEnabled) return;

    _isAuthenticating = true;
    try {
      final success = await BiometricService().authenticate(
        localizedReason: 'Déverrouillez pour accéder à votre patrimoine',
      );
      if (success) {
        _hasAuthenticated = true;
      }
    } finally {
      _isAuthenticating = false;
    }
  }

  Future<void> _loadAppInfo() async {
    try {
      final packageInfo = await PackageInfo.fromPlatform();

      if (mounted) {
        setState(() {
          appName = packageInfo.appName;
          appVersion = 'v${packageInfo.version}';
        });
      }
    } catch (e) {
      debugPrint('Erreur infos app : $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    final List<Widget> pages = [
      HomePage(key: _homeKey, appName: appName, appVersion: appVersion),
      const AnalysisPage(),
      const BudgetPage(),
      const SimulatorsPage(),
      ProfilePage(appVersion: appVersion),
    ];

    final l10n = AppLocalizations.of(context)!;

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      body: IndexedStack(index: _currentIndex, children: pages),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        onTap: (index) {
          setState(() {
            _currentIndex = index;
          });
        },
        backgroundColor: theme.cardColor,
        selectedItemColor: colorBlueMain,
        unselectedItemColor:
            isDark ? Colors.white.withValues(alpha: 0.4) : Colors.black26,
        type: BottomNavigationBarType.fixed,
        showUnselectedLabels: true,
        selectedFontSize: 12,
        unselectedFontSize: 12,
        items: [
          BottomNavigationBarItem(
            icon: const Icon(Icons.business_center),
            label: l10n.navHome,
          ),
          BottomNavigationBarItem(
            icon: const Icon(Icons.bar_chart),
            label: l10n.navAnalysis,
          ),
          BottomNavigationBarItem(
            icon: const Icon(Icons.pie_chart_rounded),
            label: l10n.navBudget,
          ),
          BottomNavigationBarItem(
            icon: const Icon(Icons.rocket_launch_rounded),
            label: l10n.navSimulators,
          ),
          BottomNavigationBarItem(
            icon: const Icon(Icons.menu),
            label: l10n.navProfile,
          ),
        ],
      ),
    );
  }
}
