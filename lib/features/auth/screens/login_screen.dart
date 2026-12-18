import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show AuthException;
import '../../../core/constants/app_colors.dart';
import '../../../shared/widgets/milo_painter.dart';
import '../../../shared/widgets/gradient_button.dart';
import '../../../shared/services/supabase_service.dart';
import '../providers/auth_provider.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _isLogin = true;
  bool _isLoading = false;
  bool _obscurePassword = true;
  String? _error;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final email = _emailController.text.trim();
    final password = _passwordController.text.trim();

    if (email.isEmpty || password.isEmpty) {
      setState(() => _error = 'Please fill in all fields');
      return;
    }

    if (!_isLogin && password.length < 8) {
      setState(() => _error = 'Use at least 8 characters for your password');
      return;
    }

    setState(() {
      _isLoading = true;
      _error = null;
    });

    final navigator = Navigator.of(context);
    final profileNotifier = ref.read(profileProvider.notifier);

    try {
      // The profile row is created by a database trigger on sign up.
      final response = _isLogin
          ? await SupabaseService.signIn(email, password)
          : await SupabaseService.signUp(email, password);

      final user = response.user;
      if (user == null || response.session == null) {
        if (mounted) {
          setState(() => _error = 'Check your inbox to confirm your email, then sign in.');
        }
        return;
      }

      await profileNotifier.loadProfile(user.id);
      navigator.pushReplacementNamed('/home');
    } on AuthException catch (e) {
      if (mounted) setState(() => _error = _friendlyAuthError(e));
    } catch (_) {
      if (mounted) {
        setState(() => _error = "Couldn't reach the server. Check your connection and try again.");
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  String _friendlyAuthError(AuthException e) {
    final msg = e.message.toLowerCase();
    if (msg.contains('invalid login')) return 'That email and password don\'t match.';
    if (msg.contains('already registered')) return 'There\'s already an account with that email. Try signing in.';
    if (msg.contains('password')) return e.message;
    if (msg.contains('email')) return 'That email doesn\'t look right.';
    return e.message;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Milo in corner
              Align(
                alignment: Alignment.topRight,
                child: MiloWidget(
                  size: 80,
                  mood: _error != null ? MiloMood.worried : MiloMood.happy,
                  animate: true,
                ),
              ),

              const SizedBox(height: 20),
              Text(
                _isLogin ? 'Welcome back!' : 'Join Milowise',
                style: GoogleFonts.poppins(
                  color: AppColors.textPrimary,
                  fontSize: 30,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                _isLogin
                    ? "Milo missed you! Let's check your finances."
                    : "Create your account and start saving smarter.",
                style: GoogleFonts.inter(
                  color: AppColors.textSecondary,
                  fontSize: 14,
                ),
              ),

              const SizedBox(height: 40),

              // Email field
              TextField(
                controller: _emailController,
                keyboardType: TextInputType.emailAddress,
                style: const TextStyle(color: AppColors.textPrimary),
                decoration: const InputDecoration(
                  labelText: 'Email',
                  hintText: 'you@example.com',
                  prefixIcon: Icon(Icons.email_outlined, color: AppColors.textSecondary),
                ),
              ),

              const SizedBox(height: 16),

              // Password field
              TextField(
                controller: _passwordController,
                obscureText: _obscurePassword,
                style: const TextStyle(color: AppColors.textPrimary),
                decoration: InputDecoration(
                  labelText: 'Password',
                  hintText: '••••••••',
                  prefixIcon: const Icon(Icons.lock_outline, color: AppColors.textSecondary),
                  suffixIcon: IconButton(
                    icon: Icon(
                      _obscurePassword ? Icons.visibility_off : Icons.visibility,
                      color: AppColors.textSecondary,
                    ),
                    onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
                  ),
                ),
                onSubmitted: (_) => _submit(),
              ),

              if (_error != null) ...[
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.expenseRed.withAlpha(30),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: AppColors.expenseRed.withAlpha(80)),
                  ),
                  child: Text(
                    _error!,
                    style: const TextStyle(color: AppColors.expenseRed, fontSize: 13),
                  ),
                ),
              ],

              const SizedBox(height: 32),

              _isLoading
                  ? const Center(child: CircularProgressIndicator(color: AppColors.primary))
                  : GradientButton(
                      label: _isLogin ? 'Sign In' : 'Create Account',
                      onPressed: _submit,
                    ),

              const SizedBox(height: 20),

              // Toggle
              GestureDetector(
                onTap: () => setState(() {
                  _isLogin = !_isLogin;
                  _error = null;
                }),
                child: Center(
                  child: RichText(
                    text: TextSpan(
                      style: GoogleFonts.inter(
                          color: AppColors.textSecondary, fontSize: 14),
                      children: [
                        TextSpan(
                          text: _isLogin
                              ? "Don't have an account? "
                              : "Already have an account? ",
                        ),
                        TextSpan(
                          text: _isLogin ? 'Sign up' : 'Sign in',
                          style: const TextStyle(
                            color: AppColors.primary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
