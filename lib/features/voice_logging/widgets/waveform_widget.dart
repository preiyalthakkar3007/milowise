import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';

class WaveformWidget extends StatefulWidget {
  final bool isListening;

  const WaveformWidget({super.key, required this.isListening});

  @override
  State<WaveformWidget> createState() => _WaveformWidgetState();
}

class _WaveformWidgetState extends State<WaveformWidget>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );
    if (widget.isListening) _controller.repeat();
  }

  @override
  void didUpdateWidget(WaveformWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isListening && !_controller.isAnimating) {
      _controller.repeat();
    } else if (!widget.isListening && _controller.isAnimating) {
      _controller.stop();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        return SizedBox(
          height: 80,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: List.generate(14, (i) {
              final phase = (i / 14) * 2 * math.pi;
              final t = _controller.value * 2 * math.pi;
              double heightFactor;
              if (widget.isListening) {
                heightFactor = 0.2 + 0.8 * math.pow((math.sin(t + phase) + 1) / 2, 1.5);
              } else {
                heightFactor = 0.15 + 0.1 * math.sin(phase);
              }
              final h = 10 + (60 * heightFactor);
              return Container(
                margin: const EdgeInsets.symmetric(horizontal: 3),
                width: 5,
                height: h,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: widget.isListening
                        ? [AppColors.primary, AppColors.cyan]
                        : [AppColors.inactive, AppColors.inactive],
                    begin: Alignment.bottomCenter,
                    end: Alignment.topCenter,
                  ),
                  borderRadius: BorderRadius.circular(3),
                ),
              );
            }),
          ),
        );
      },
    );
  }
}
