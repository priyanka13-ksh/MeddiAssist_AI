import 'package:flutter/material.dart';
import '../theme/app_colors.dart';

/// Reusable MedVision AI Logo widget with optional glow & pulse animations.
class AppLogo extends StatefulWidget {
  final double size;
  final bool animate;
  final bool showText;
  final String? subtitle;

  const AppLogo({
    super.key,
    this.size = 64.0,
    this.animate = true,
    this.showText = false,
    this.subtitle,
  });

  @override
  State<AppLogo> createState() => _AppLogoState();
}

class _AppLogoState extends State<AppLogo> with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _pulse;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    );

    _pulse = Tween<double>(begin: 0.96, end: 1.04).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOut),
    );

    if (widget.animate) {
      _controller.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    Widget logoGraphic = Container(
      width: widget.size,
      height: widget.size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withOpacity(0.35),
            blurRadius: widget.size * 0.3,
            spreadRadius: widget.size * 0.05,
          ),
        ],
      ),
      child: ClipOval(
        child: Image.asset(
          'assets/images/app_logo.png',
          width: widget.size,
          height: widget.size,
          fit: BoxFit.cover,
          errorBuilder: (context, error, stackTrace) {
            // Fallback vector logo if image asset is loading
            return Container(
              padding: EdgeInsets.all(widget.size * 0.22),
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: AppColors.aiGradient,
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
              ),
              child: Icon(
                Icons.health_and_safety_rounded,
                color: Colors.white,
                size: widget.size * 0.55,
              ),
            );
          },
        ),
      ),
    );

    if (widget.animate) {
      logoGraphic = ScaleTransition(
        scale: _pulse,
        child: logoGraphic,
      );
    }

    if (!widget.showText) {
      return logoGraphic;
    }

    final textColor = Theme.of(context).textTheme.headlineMedium?.color ?? Colors.white;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        logoGraphic,
        SizedBox(height: widget.size * 0.25),
        Text(
          'MedVision AI',
          style: TextStyle(
            fontSize: widget.size * 0.38,
            fontWeight: FontWeight.bold,
            letterSpacing: -0.5,
            color: textColor,
          ),
        ),
        if (widget.subtitle != null) ...[
          const SizedBox(height: 4),
          Text(
            widget.subtitle!,
            style: TextStyle(
              fontSize: widget.size * 0.18,
              color: AppColors.lightTextMuted,
            ),
          ),
        ],
      ],
    );
  }
}
