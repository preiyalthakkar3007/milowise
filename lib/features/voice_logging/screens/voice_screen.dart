import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:speech_to_text/speech_to_text.dart';
import '../../../core/constants/app_colors.dart';
import '../../../shared/widgets/milo_painter.dart';
import '../../../shared/widgets/gradient_button.dart';
import '../../../shared/services/supabase_service.dart';
import '../../../shared/models/transaction_model.dart';
import '../../auth/providers/auth_provider.dart';
import '../services/voice_parser_service.dart';
import '../../../shared/widgets/level_up_dialog.dart';
import '../widgets/waveform_widget.dart';
import '../widgets/parsed_chips_widget.dart';

class VoiceScreen extends ConsumerStatefulWidget {
  const VoiceScreen({super.key});

  @override
  ConsumerState<VoiceScreen> createState() => _VoiceScreenState();
}

class _VoiceScreenState extends ConsumerState<VoiceScreen> {
  final SpeechToText _speech = SpeechToText();
  bool _isListening = false;
  bool _speechAvailable = false;
  String _transcript = '';
  ParsedTransaction? _parsed;
  bool _saving = false;
  bool _saved = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _initSpeech();
  }

  Future<void> _initSpeech() async {
    _speechAvailable = await _speech.initialize(
      onError: (error) => setState(() => _error = error.errorMsg),
      onStatus: (status) {
        if (status == 'done' || status == 'notListening') {
          setState(() => _isListening = false);
        }
      },
    );
    setState(() {});
  }

  Future<void> _toggleListening() async {
    if (_isListening) {
      await _speech.stop();
      setState(() => _isListening = false);
    } else {
      if (!_speechAvailable) {
        setState(() => _error = 'Speech recognition not available');
        return;
      }
      setState(() {
        _isListening = true;
        _transcript = '';
        _parsed = null;
        _error = null;
      });
      await _speech.listen(
        onResult: (result) {
          setState(() {
            _transcript = result.recognizedWords;
            if (result.finalResult && _transcript.isNotEmpty) {
              _parsed = VoiceParserService.parse(_transcript);
              _isListening = false;
            }
          });
        },
        listenFor: const Duration(seconds: 30),
        pauseFor: const Duration(seconds: 3),
      );
    }
  }

  Future<void> _save() async {
    if (_parsed == null || _parsed!.amount == null) return;
    final user = SupabaseService.currentUser;
    if (user == null) return;

    setState(() => _saving = true);
    try {
      final transaction = TransactionModel(
        id: '',
        userId: user.id,
        amount: _parsed!.amount!,
        category: _parsed!.category ?? 'Other',
        merchant: _parsed!.merchant ?? 'Unknown',
        date: DateTime.now(),
        logMethod: 'voice',
        createdAt: DateTime.now(),
      );

      final json = transaction.toJson();
      json.remove('id');
      json.remove('created_at');

      await SupabaseService.client.from('transactions').insert(json);
      final newLevel = await SupabaseService.addXp(user.id, 10);
      await SupabaseService.updateStreak(user.id);
      await ref.read(profileProvider.notifier).refresh(user.id);

      setState(() {
        _saving = false;
        _saved = true;
      });

      if (mounted && newLevel != null) {
        await showLevelUpDialog(context, newLevel);
      }
      await Future.delayed(const Duration(milliseconds: 1000));
      if (mounted) Navigator.of(context).pop(true);
    } catch (e) {
      setState(() {
        _saving = false;
        _error = 'Failed to save: $e';
      });
    }
  }

  @override
  void dispose() {
    _speech.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        leading: IconButton(
          icon: const Icon(Icons.close, color: AppColors.textPrimary),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Text(
          'Voice Log',
          style: GoogleFonts.poppins(
            color: AppColors.textPrimary,
            fontWeight: FontWeight.w600,
          ),
        ),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            const SizedBox(height: 20),

            // Waveform
            WaveformWidget(isListening: _isListening),

            const SizedBox(height: 24),

            // Hint text
            if (_transcript.isEmpty && !_isListening)
              Text(
                '"Spent \$12 on coffee at Starbucks"',
                style: GoogleFonts.inter(
                  color: AppColors.textSecondary,
                  fontSize: 14,
                  fontStyle: FontStyle.italic,
                ),
                textAlign: TextAlign.center,
              ),

            // Transcript bubble
            if (_transcript.isNotEmpty) ...[
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.cardBackground,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.primary.withAlpha(80)),
                ),
                child: Text(
                  '"$_transcript"',
                  style: GoogleFonts.inter(
                    color: AppColors.textPrimary,
                    fontSize: 16,
                    fontStyle: FontStyle.italic,
                  ),
                  textAlign: TextAlign.center,
                ),
              ),
              const SizedBox(height: 20),
            ],

            // Parsed chips
            if (_parsed != null) ...[
              ParsedChipsWidget(parsed: _parsed!),
              const SizedBox(height: 24),
            ],

            // Error
            if (_error != null) ...[
              Text(
                _error!,
                style: const TextStyle(color: AppColors.expenseRed, fontSize: 13),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
            ],

            // Milo reaction
            if (_parsed != null) ...[
              MiloWidget(
                size: 100,
                mood: _saved ? MiloMood.excited : MiloMood.happy,
              ),
              const SizedBox(height: 8),
              MiloSpeechBubble(
                message: _saved
                    ? 'Saved! +10 XP 🎉'
                    : 'Milo heard you! Looks good! 🐾',
              ),
              const SizedBox(height: 24),
            ],

            // Mic button
            if (!_saved) ...[
              GestureDetector(
                onTap: _toggleListening,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  width: 80,
                  height: 80,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: _isListening
                          ? [AppColors.expenseRed, const Color(0xFFDC2626)]
                          : [AppColors.primary, AppColors.accent],
                    ),
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: (_isListening ? AppColors.expenseRed : AppColors.primary)
                            .withAlpha(100),
                        blurRadius: 20,
                        spreadRadius: 4,
                      ),
                    ],
                  ),
                  child: Icon(
                    _isListening ? Icons.stop_rounded : Icons.mic_rounded,
                    color: Colors.white,
                    size: 36,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Text(
                _isListening ? 'Listening... tap to stop' : 'Tap to speak',
                style: GoogleFonts.inter(
                  color: AppColors.textSecondary,
                  fontSize: 13,
                ),
              ),
            ],

            const SizedBox(height: 32),

            // Save button
            if (_parsed != null && _parsed!.amount != null && !_saved)
              _saving
                  ? const CircularProgressIndicator(color: AppColors.primary)
                  : GradientButton(
                      label: 'Save  +10 XP',
                      onPressed: _save,
                    ),
          ],
        ),
      ),
    );
  }
}
