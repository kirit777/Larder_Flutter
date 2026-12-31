import 'dart:async';
import 'dart:io';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../core/theme/app_theme.dart';
import '../services/image_cache_service.dart';

class LarderFadeSlide extends StatefulWidget {
  final Widget child;
  final int delayMs;
  final Offset offset;
  final double beginScale;

  const LarderFadeSlide({
    super.key,
    required this.child,
    this.delayMs = 0,
    this.offset = const Offset(0, 18),
    this.beginScale = 0.965,
  });

  @override
  State<LarderFadeSlide> createState() => _LarderFadeSlideState();
}

class _LarderFadeSlideState extends State<LarderFadeSlide>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _opacity;
  late final Animation<Offset> _slide;
  late final Animation<double> _scale;
  Timer? _delayTimer;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 520),
    );
    _opacity = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.0, 0.78, curve: Curves.easeOut),
    );
    _slide = Tween<Offset>(begin: widget.offset, end: Offset.zero).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic),
    );
    _scale = Tween<double>(begin: widget.beginScale, end: 1.0).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeOutBack),
    );

    if (widget.delayMs == 0) {
      _controller.forward();
    } else {
      _delayTimer = Timer(Duration(milliseconds: widget.delayMs), () {
        if (mounted) _controller.forward();
      });
    }
  }

  @override
  void dispose() {
    _delayTimer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) => Opacity(
        opacity: _opacity.value.clamp(0.0, 1.0),
        child: Transform.translate(
          offset: _slide.value,
          child: Transform.scale(
            scale: _scale.value,
            child: child,
          ),
        ),
      ),
      child: widget.child,
    );
  }
}

class LarderPulse extends StatefulWidget {
  final Widget child;
  final double minScale;
  final double maxScale;

  const LarderPulse({
    super.key,
    required this.child,
    this.minScale = 0.97,
    this.maxScale = 1.03,
  });

  @override
  State<LarderPulse> createState() => _LarderPulseState();
}

class _LarderPulseState extends State<LarderPulse>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _scale;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
    )..repeat(reverse: true);
    _scale = Tween<double>(begin: widget.minScale, end: widget.maxScale).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOutSine),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ScaleTransition(scale: _scale, child: widget.child);
  }
}

class LarderShimmer extends StatefulWidget {
  final double? width;
  final double? height;
  final BorderRadius borderRadius;

  const LarderShimmer({
    super.key,
    this.width,
    this.height,
    this.borderRadius = BorderRadius.zero,
  });

  @override
  State<LarderShimmer> createState() => _LarderShimmerState();
}

class _LarderShimmerState extends State<LarderShimmer>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1300),
    )..repeat();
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
        final slide = -1.0 + (_controller.value * 3.0);
        return Container(
          width: widget.width,
          height: widget.height,
          decoration: BoxDecoration(
            borderRadius: widget.borderRadius,
            gradient: LinearGradient(
              begin: Alignment(slide - 1.0, -0.3),
              end: Alignment(slide, 0.3),
              colors: const [
                LarderColors.surfaceWarm,
                LarderColors.surface,
                LarderColors.surfaceWarm,
              ],
            ),
          ),
        );
      },
    );
  }
}

class LarderPressScale extends StatefulWidget {
  final Widget child;
  final VoidCallback? onTap;
  final bool enableHaptics;

  const LarderPressScale({
    super.key,
    required this.child,
    this.onTap,
    this.enableHaptics = true,
  });

  @override
  State<LarderPressScale> createState() => _LarderPressScaleState();
}

class _LarderPressScaleState extends State<LarderPressScale> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: widget.onTap == null ? null : (_) => setState(() => _pressed = true),
      onTapUp: widget.onTap == null ? null : (_) => setState(() => _pressed = false),
      onTapCancel: () => setState(() => _pressed = false),
      onTap: widget.onTap == null
          ? null
          : () {
              if (widget.enableHaptics) {
                HapticFeedback.selectionClick();
              }
              widget.onTap?.call();
            },
      child: AnimatedScale(
        scale: _pressed ? 0.955 : 1.0,
        duration: const Duration(milliseconds: 140),
        curve: Curves.easeOutBack,
        child: widget.child,
      ),
    );
  }
}

class LarderCircleButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback? onTap;
  final double size;
  final Color? backgroundColor;
  final Color? iconColor;

  const LarderCircleButton({
    super.key,
    required this.icon,
    this.onTap,
    this.size = 40,
    this.backgroundColor,
    this.iconColor,
  });

  @override
  Widget build(BuildContext context) {
    return LarderPressScale(
      onTap: onTap,
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: backgroundColor ?? LarderColors.surface,
          shape: BoxShape.circle,
          border: Border.all(color: LarderColors.border),
        ),
        child: Icon(
          icon,
          size: size * 0.48,
          color: iconColor ?? LarderColors.textPrimary,
        ),
      ),
    );
  }
}

/// Renders the exact app icon image from `assets/icons/app_icon.png` everywhere the logo is shown.
class LarderLogoMark extends StatelessWidget {
  final double size;
  final bool pulse;

  const LarderLogoMark({
    super.key,
    this.size = 76,
    this.pulse = true,
  });

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(size * 0.26);
    final mark = Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: LarderColors.terracotta,
        borderRadius: radius,
        boxShadow: [
          BoxShadow(
            color: LarderColors.terracotta.withValues(alpha: 0.22),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Image.asset(
        'assets/icons/app_icon.png',
        width: size,
        height: size,
        fit: BoxFit.cover,
        filterQuality: FilterQuality.high,
      ),
    );

    if (!pulse) return mark;
    return LarderPulse(
      minScale: 0.98,
      maxScale: 1.03,
      child: mark,
    );
  }
}

class LarderAvatar extends StatelessWidget {
  final String name;
  final String? avatarPath;
  final double radius;
  final VoidCallback? onTap;

  const LarderAvatar({
    super.key,
    required this.name,
    this.avatarPath,
    this.radius = 22,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final hasFile = !kIsWeb &&
        avatarPath != null &&
        avatarPath!.isNotEmpty &&
        File(avatarPath!).existsSync();

    final initials = name
        .trim()
        .split(RegExp(r'\s+'))
        .where((e) => e.isNotEmpty)
        .take(2)
        .map((e) => e[0].toUpperCase())
        .join();

    final avatar = Container(
      width: radius * 2,
      height: radius * 2,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: LarderColors.surfaceWarm,
        border: Border.all(color: LarderColors.border, width: 1.5),
        image: hasFile
            ? DecorationImage(
                image: FileImage(File(avatarPath!)),
                fit: BoxFit.cover,
              )
            : null,
      ),
      child: hasFile
          ? null
          : Center(
              child: initials.isEmpty
                  ? Icon(
                      Icons.person_outline_rounded,
                      size: radius * 0.95,
                      color: LarderColors.terracotta,
                    )
                  : Text(
                      initials,
                      style: LarderTheme.serif(
                        size: radius * 0.72,
                        color: LarderColors.terracotta,
                      ),
                    ),
            ),
    );

    if (onTap == null) return avatar;
    return LarderPressScale(onTap: onTap, child: avatar);
  }
}

class LarderRecipeImage extends StatelessWidget {
  final String imageUrl;
  final String? localImagePath;
  final double? width;
  final double? height;
  final BorderRadius borderRadius;

  const LarderRecipeImage({
    super.key,
    required this.imageUrl,
    this.localImagePath,
    this.width,
    this.height,
    this.borderRadius = const BorderRadius.all(Radius.circular(16)),
  });

  @override
  Widget build(BuildContext context) {
    final hasLocal = !kIsWeb &&
        localImagePath != null &&
        localImagePath!.isNotEmpty &&
        File(localImagePath!).existsSync();

    Widget img;
    if (hasLocal) {
      img = Image.file(
        File(localImagePath!),
        width: width,
        height: height,
        fit: BoxFit.cover,
        gaplessPlayback: true,
      );
    } else if (imageUrl.isNotEmpty) {
      img = CachedNetworkImage(
        imageUrl: imageUrl,
        cacheManager: LarderImageCache.instance,
        width: width,
        height: height,
        fit: BoxFit.cover,
        memCacheWidth: 800,
        maxWidthDiskCache: 1000,
        fadeInDuration: const Duration(milliseconds: 220),
        fadeOutDuration: const Duration(milliseconds: 120),
        useOldImageOnUrlChange: true,
        placeholder: (context, _) => LarderShimmer(
          width: width,
          height: height,
        ),
        errorWidget: (context, _, __) => _placeholder(),
      );
    } else {
      img = _placeholder();
    }

    return ClipRRect(
      borderRadius: borderRadius,
      child: img,
    );
  }

  Widget _placeholder() {
    return Container(
      width: width,
      height: height,
      color: LarderColors.surfaceWarm,
      child: Center(
        child: ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: Opacity(
            opacity: 0.72,
            child: Image.asset(
              'assets/icons/app_icon.png',
              width: 38,
              height: 38,
              fit: BoxFit.cover,
            ),
          ),
        ),
      ),
    );
  }
}

class LarderPrimaryButton extends StatelessWidget {
  final String label;
  final IconData? trailingIcon;
  final IconData? leadingIcon;
  final VoidCallback? onPressed;
  final Color? backgroundColor;
  final Color? foregroundColor;

  const LarderPrimaryButton({
    super.key,
    required this.label,
    this.trailingIcon,
    this.leadingIcon,
    this.onPressed,
    this.backgroundColor,
    this.foregroundColor,
  });

  @override
  Widget build(BuildContext context) {
    final bg = backgroundColor ?? LarderColors.terracotta;
    final fg = foregroundColor ?? Colors.white;
    return LarderPressScale(
      onTap: onPressed,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        constraints: const BoxConstraints(minHeight: 54),
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
        decoration: BoxDecoration(
          color: onPressed == null ? bg.withValues(alpha: 0.5) : bg,
          borderRadius: BorderRadius.circular(28),
          boxShadow: onPressed == null
              ? const []
              : [
                  BoxShadow(
                    color: bg.withValues(alpha: 0.22),
                    blurRadius: 14,
                    offset: const Offset(0, 6),
                  ),
                ],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            if (leadingIcon != null) ...[
              Icon(leadingIcon, size: 18, color: fg),
              const SizedBox(width: 8),
            ],
            Flexible(
              child: Text(
                label,
                maxLines: 2,
                textAlign: TextAlign.center,
                softWrap: true,
                overflow: TextOverflow.ellipsis,
                style: LarderTheme.sans(
                  size: 14.5,
                  weight: FontWeight.w600,
                  color: fg,
                  height: 1.25,
                ),
              ),
            ),
            if (trailingIcon != null) ...[
              const SizedBox(width: 8),
              Icon(trailingIcon, size: 18, color: fg),
            ],
          ],
        ),
      ),
    );
  }
}

class LarderPageDots extends StatelessWidget {
  final int total;
  final int currentIndex;

  const LarderPageDots({
    super.key,
    required this.total,
    required this.currentIndex,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(total, (index) {
        final active = index == currentIndex;
        return AnimatedContainer(
          duration: const Duration(milliseconds: 280),
          curve: Curves.easeOutBack,
          margin: const EdgeInsetsDirectional.only(end: 6),
          width: active ? 22 : 7,
          height: 7,
          decoration: BoxDecoration(
            color: active ? LarderColors.terracotta : LarderColors.border,
            borderRadius: BorderRadius.circular(8),
          ),
        );
      }),
    );
  }
}
