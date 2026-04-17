import 'package:flutter/material.dart';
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
import 'shared/widgets/bottom_nav_bar.dart';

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

class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _currentIndex = 0;

  final List<Widget> _screens = [
    const HomeScreen(),
    const TransactionsScreen(),
    const SizedBox(), // placeholder for FAB
    const InsightsScreen(),
    const ProfileScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: IndexedStack(
        index: _currentIndex == 2 ? 0 : _currentIndex,
        children: [
          _screens[0],
          _screens[1],
          _screens[3],
          _screens[4],
        ],
      ),
      bottomNavigationBar: MiloBottomNavBar(
        currentIndex: _currentIndex,
        onTap: (index) {
          if (index == 2) {
            // Open voice screen
            Navigator.of(context).push(
              _fadeRoute(const VoiceScreen()),
            ).then((saved) {
              if (saved == true) {
                setState(() => _currentIndex = 0);
              }
            });
          } else {
            setState(() => _currentIndex = index);
          }
        },
      ),
    );
  }

  PageRoute _fadeRoute(Widget page) {
    return PageRouteBuilder(
      pageBuilder: (context, animation, secondaryAnimation) => page,
      transitionsBuilder: (context, animation, secondaryAnimation, child) {
        return FadeTransition(opacity: animation, child: child);
      },
      transitionDuration: const Duration(milliseconds: 300),
    );
  }
}
