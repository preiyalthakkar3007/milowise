import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import '../../../core/constants/app_colors.dart';
import '../../../shared/widgets/milo_painter.dart';
import '../../../shared/widgets/gradient_button.dart';
import '../../../shared/services/supabase_service.dart';
import '../../auth/providers/auth_provider.dart';
import '../../../shared/widgets/level_up_dialog.dart';
import '../../voice_logging/widgets/parsed_chips_widget.dart';
import '../../voice_logging/services/voice_parser_service.dart';
import '../services/ocr_service.dart';

class ScannerScreen extends ConsumerStatefulWidget {
  const ScannerScreen({super.key});

  @override
  ConsumerState<ScannerScreen> createState() => _ScannerScreenState();
}

class _ScannerScreenState extends ConsumerState<ScannerScreen>
    with SingleTickerProviderStateMixin {
  File? _imageFile;
  OcrResult? _ocrResult;
  bool _processing = false;
  bool _saving = false;
  bool _saved = false;
  String? _error;
  late AnimationController _scanController;
  late Animation<double> _scanAnimation;

  @override
  void initState() {
    super.initState();
    _scanController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2000),
    )..repeat(reverse: true);
    _scanAnimation = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(parent: _scanController, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _scanController.dispose();
    super.dispose();
  }

  Future<void> _pickImage(ImageSource source) async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(source: source, imageQuality: 90);
    if (picked == null) return;

    setState(() {
      _imageFile = File(picked.path);
      _processing = true;
      _ocrResult = null;
      _error = null;
    });

    try {
      final result = await OcrService.processImage(_imageFile!);
      setState(() {
        _ocrResult = result;
        _processing = false;
      });
    } catch (e) {
      setState(() {
        _error = 'Could not process image: $e';
        _processing = false;
      });
    }
  }

  Future<void> _save() async {
    if (_ocrResult == null || _ocrResult!.amount == null) return;
    final user = SupabaseService.currentUser;
    if (user == null) return;

    setState(() => _saving = true);
    try {
      final json = {
        'user_id': user.id,
        'amount': _ocrResult!.amount,
        'category': 'Other',
        'merchant': _ocrResult!.merchant ?? 'Receipt',
        'date': (_ocrResult!.date ?? DateTime.now()).toIso8601String().split('T')[0],
        'log_method': 'receipt',
      };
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
          'Scan Receipt',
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
            // Camera viewfinder or image preview
            Container(
              height: 240,
              width: double.infinity,
              decoration: BoxDecoration(
                color: AppColors.cardBackground,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: AppColors.primary.withAlpha(60)),
              ),
              clipBehavior: Clip.antiAlias,
              child: Stack(
                children: [
                  if (_imageFile != null)
                    Image.file(
                      _imageFile!,
                      width: double.infinity,
                      height: double.infinity,
                      fit: BoxFit.cover,
                    )
                  else
                    Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(Icons.camera_alt_outlined,
                              color: AppColors.textSecondary, size: 48),
                          const SizedBox(height: 12),
                          Text(
                            'Tap below to scan or upload',
                            style: GoogleFonts.inter(
                              color: AppColors.textSecondary,
                              fontSize: 14,
                            ),
                          ),
                        ],
                      ),
                    ),

                  // Corner brackets
                  ..._buildCornerBrackets(),

                  // Scan beam animation
                  if (_processing)
                    AnimatedBuilder(
                      animation: _scanAnimation,
                      builder: (context, _) {
                        return Positioned(
                          top: 240 * _scanAnimation.value,
                          left: 0,
                          right: 0,
                          child: Container(
                            height: 2,
                            decoration: const BoxDecoration(
                              gradient: LinearGradient(
                                colors: [
                                  Colors.transparent,
                                  AppColors.cyan,
                                  Colors.transparent,
                                ],
                              ),
                            ),
                          ),
                        );
                      },
                    ),

                  if (_processing)
                    const Center(
                      child: CircularProgressIndicator(color: AppColors.cyan),
                    ),
                ],
              ),
            ),

            const SizedBox(height: 20),

            // Action buttons
            if (!_saved) ...[
              Row(
                children: [
                  Expanded(
                    child: _ActionButton(
                      label: 'Camera',
                      icon: Icons.camera_alt,
                      onTap: () => _pickImage(ImageSource.camera),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _ActionButton(
                      label: 'Gallery',
                      icon: Icons.photo_library,
                      onTap: () => _pickImage(ImageSource.gallery),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
            ],

            // OCR Results
            if (_ocrResult != null) ...[
              ParsedChipsWidget(
                parsed: ParsedTransaction(
                  amount: _ocrResult!.amount,
                  merchant: _ocrResult!.merchant,
                  category: 'Other',
                  rawText: _ocrResult!.rawText,
                ),
              ),
              const SizedBox(height: 20),
            ],

            // Error
            if (_error != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 16),
                child: Text(
                  _error!,
                  style: const TextStyle(color: AppColors.expenseRed, fontSize: 13),
                ),
              ),

            // Milo reaction
            if (_ocrResult != null) ...[
              MiloWidget(
                size: 90,
                mood: _saved ? MiloMood.excited : MiloMood.happy,
              ),
              const SizedBox(height: 8),
              MiloSpeechBubble(
                message: _saved ? 'Receipt logged! +10 XP 🎉' : 'Got your receipt! 📷',
              ),
              const SizedBox(height: 20),
            ],

            // Save button
            if (_ocrResult != null && _ocrResult!.amount != null && !_saved)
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

  List<Widget> _buildCornerBrackets() {
    const color = AppColors.primary;
    const size = 24.0;
    const thickness = 3.0;
    const offset = 12.0;

    Widget bracket({
      double? top,
      double? left,
      double? right,
      double? bottom,
      required bool flipH,
      required bool flipV,
    }) {
      return Positioned(
        top: top,
        left: left,
        right: right,
        bottom: bottom,
        child: Transform.scale(
          scaleX: flipH ? -1 : 1,
          scaleY: flipV ? -1 : 1,
          child: const CustomPaint(
            size: Size(size, size),
            painter: _BracketPainter(color: color, thickness: thickness),
          ),
        ),
      );
    }

    return [
      bracket(top: offset, left: offset, flipH: false, flipV: false),
      bracket(top: offset, right: offset, flipH: true, flipV: false),
      bracket(bottom: offset, left: offset, flipH: false, flipV: true),
      bracket(bottom: offset, right: offset, flipH: true, flipV: true),
    ];
  }
}

class _BracketPainter extends CustomPainter {
  final Color color;
  final double thickness;

  const _BracketPainter({required this.color, required this.thickness});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = thickness
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    canvas.drawLine(Offset(0, size.height), const Offset(0, 0), paint);
    canvas.drawLine(const Offset(0, 0), Offset(size.width, 0), paint);
  }

  @override
  bool shouldRepaint(_BracketPainter old) => false;
}

class _ActionButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final VoidCallback onTap;

  const _ActionButton({
    required this.label,
    required this.icon,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(
          color: AppColors.cardBackground,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.primary.withAlpha(80)),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: AppColors.primary, size: 20),
            const SizedBox(width: 8),
            Text(
              label,
              style: GoogleFonts.inter(
                color: AppColors.textPrimary,
                fontSize: 14,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
