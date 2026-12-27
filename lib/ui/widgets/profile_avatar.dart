import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';

class ProfileAvatar extends StatelessWidget {
  const ProfileAvatar({
    super.key,
    required this.name,
    this.imageUrl,
    this.radius = 22,
    this.backgroundColor,
    this.foregroundColor,
  });

  final String name;
  final String? imageUrl;
  final double radius;
  final Color? backgroundColor;
  final Color? foregroundColor;

  @override
  Widget build(BuildContext context) {
    final initial = name.trim().isEmpty ? 'U' : name.trim()[0].toUpperCase();
    final url = imageUrl?.trim();
    final fallbackBackground =
        backgroundColor ?? AppTheme.primary.withValues(alpha: 0.12);
    final fallbackForeground = foregroundColor ?? AppTheme.primary;
    final size = radius * 2;

    return ClipOval(
      child: SizedBox(
        width: size,
        height: size,
        child: Stack(
          fit: StackFit.expand,
          children: [
            ColoredBox(color: fallbackBackground),
            Center(
              child: Text(
                initial,
                style: TextStyle(
                  color: fallbackForeground,
                  fontSize: radius * 0.76,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            if (url != null && url.isNotEmpty)
              Image.network(
                url,
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) =>
                    const SizedBox.shrink(),
              ),
          ],
        ),
      ),
    );
  }
}
