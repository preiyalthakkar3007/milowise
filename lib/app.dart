import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'core/theme/app_theme.dart';
import 'core/constants/app_colors.dart';
import 'features/auth/screens/splash_screen.dart';
import 'features/auth/screens/onboarding_screen.dart';
import 'features/auth/screens/login_screen.dart';
import 'features/home/screens/home_screen.dart';
import 'features/voice_logging/screens/voice_screen.dart';
import 'features/receipt_scanner/screens/scanner_screen.dart';
import 'features/bank_import/screens/import_screen.dart';
import 'features/transactions/screens/transactions_screen.dart';
import 'features/insights/screens/insights_screen.dart';
import 'features/gamification/screens/league_screen.dart';
import 'features/gamification/screens/wardrobe_screen.dart';
import 'features/profile/screens/profile_screen.dart';
import 'shared/providers/refresh_providers.dart';
import 'shared/widgets/bottom_nav_bar.dart';
import 'shared/widgets/log_options_sheet.dart';

class MilowiseApp extends StatelessWidget {
  const MilowiseApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Milowise',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.darkTheme,
      initialRoute: '/',
      routes: {
        '/': (_) => const SplashScreen(),
        '/onboarding': (_) => const OnboardingScreen(),
        '/login': (_) => const LoginScreen(),
        '/home': (_) => const MainShell(),
        '/wardrobe': (_) => const WardrobeScreen(),
        '/league': (_) => const LeagueScreen(),
        '/import': (_) => const ImportScreen(),
        '/scanner': (_) => const ScannerScreen(),
        '/voice': (_) => const VoiceScreen(),
      },
      onGenerateRoute: (settings) {
        return MaterialPageRoute(
          builder: (_) => const SplashScreen(),
        );
      },
    );
  }
}

class MainShell extends ConsumerStatefulWidget {
  const MainShell({super.key});

  @override
  ConsumerState<MainShell> createState() => _MainShellState();
}

class _MainShellState extends ConsumerState<MainShell> {
  int _currentIndex = 0;

  // Map nav tab index → IndexedStack index (tab 2 is FAB, so we skip it)
  int get _stackIndex {
    switch (_currentIndex) {
      case 0: return 0; // Home
      case 1: return 1; // Transactions
      case 3: return 2; // Insights
      case 4: return 3; // Profile
      default: return 0;
    }
  }

  void switchToTab(int tabIndex) {
    setState(() => _currentIndex = tabIndex);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: IndexedStack(
        index: _stackIndex,
        children: [
          HomeScreen(onViewAllTransactions: () => switchToTab(1)),
          const TransactionsScreen(),
          const InsightsScreen(),
          const ProfileScreen(),
        ],
      ),
      bottomNavigationBar: MiloBottomNavBar(
        currentIndex: _currentIndex,
        onTap: (index) async {
          if (index == 2) {
            final saved = await showLogOptionsSheet(context);
            if (saved && mounted) {
              ref.notifyTransactionsChanged();
              setState(() => _currentIndex = 0);
            }
          } else {
            setState(() => _currentIndex = index);
          }
        },
      ),
    );
  }
}
