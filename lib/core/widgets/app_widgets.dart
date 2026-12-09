import 'package:flutter/material.dart';

import '../config/app_info.dart';
import '../theme/app_colors.dart';

export 'app_scaffold.dart';
export 'app_text_field.dart';

class AppHeader extends StatelessWidget {
  const AppHeader({super.key, required this.title, this.actions = const []});

  final String title;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 8, 8),
      child: Row(
        children: [
          Expanded(
            child: Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.headlineMedium
                  ?.copyWith(fontSize: 26, letterSpacing: -0.4, height: 1.2),
            ),
          ),
          ...actions,
        ],
      ),
    );
  }
}

class AppCard extends StatelessWidget {
  const AppCard({
    super.key,
    required this.child,
    this.onTap,
    this.padding = const EdgeInsets.all(16),
    this.margin = const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
  });

  final Widget child;
  final VoidCallback? onTap;
  final EdgeInsetsGeometry padding;
  final EdgeInsetsGeometry margin;

  @override
  Widget build(BuildContext context) {
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(AppRadius.core),
      side: const BorderSide(color: AppColors.outline),
    );
    return Padding(
      padding: margin,
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(AppRadius.core),
          boxShadow: AppShadows.level1,
        ),
        child: Material(
          color: AppColors.card,
          shape: shape,
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: Padding(padding: padding, child: child),
          ),
        ),
      ),
    );
  }
}

enum PillKind { success, danger, neutral }

class StatusPill extends StatelessWidget {
  const StatusPill(this.label, {super.key, this.kind = PillKind.success});

  final String label;
  final PillKind kind;

  @override
  Widget build(BuildContext context) {
    final (bg, fg) = switch (kind) {
      PillKind.success => (
        AppColors.primaryContainer,
        AppColors.onPrimaryContainer,
      ),
      PillKind.danger => (AppColors.errorContainer, AppColors.onErrorContainer),
      PillKind.neutral => (
        AppColors.neutralContainer,
        AppColors.onSurfaceVariant,
      ),
    };
    return DecoratedBox(
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(AppRadius.capsule),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
        child: Text(
          label,
          style: Theme.of(context).textTheme.labelMedium?.copyWith(
            color: fg,
            fontWeight: FontWeight.w600,
            fontSize: 12.5,
            height: 1.2,
          ),
        ),
      ),
    );
  }
}

class AppChip extends StatelessWidget {
  const AppChip({
    super.key,
    required this.label,
    required this.selected,
    this.onTap,
    this.disabled = false,
    this.height = 36,
    this.radius = AppRadius.capsule,
    this.minWidth = 0,
    this.showCheck = true,
    this.trailing,
  });

  final String label;
  final bool selected;
  final VoidCallback? onTap;
  final bool disabled;
  final double height;
  final double radius;
  final double minWidth;
  final bool showCheck;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final Color bg;
    final Color fg;
    final Color border;
    if (disabled) {
      bg = AppColors.neutralContainer;
      fg = AppColors.unselected;
      border = AppColors.neutralContainer;
    } else if (selected) {
      bg = AppColors.primary;
      fg = Colors.white;
      border = AppColors.primary;
    } else {
      bg = AppColors.card;
      fg = AppColors.secondary;
      border = AppColors.outline;
    }
    return Semantics(
      button: true,
      selected: selected,
      enabled: !disabled,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: disabled ? null : onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: Center(
            widthFactor: 1,
            heightFactor: 1,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 160),
              height: height,
              constraints: BoxConstraints(minWidth: minWidth),
              padding: const EdgeInsets.symmetric(horizontal: 16),
              decoration: BoxDecoration(
                color: bg,
                borderRadius: BorderRadius.circular(radius),
                border: Border.all(color: border),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (selected && showCheck && !disabled) ...[
                    Icon(Icons.check, size: 18, color: fg),
                    const SizedBox(width: 6),
                  ],
                  Text(
                    label,
                    maxLines: 1,
                    softWrap: false,
                    style: TextStyle(
                      color: fg,
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                  if (trailing != null) ...[
                    const SizedBox(width: 4),
                    trailing!,
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class ButtonSpinner extends StatelessWidget {
  const ButtonSpinner({super.key, this.color = Colors.white});

  final Color color;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: 20,
    width: 20,
    child: CircularProgressIndicator(strokeWidth: 2, color: color),
  );
}

class DeskGlyph extends StatelessWidget {
  const DeskGlyph({
    super.key,
    this.size = 32,
    this.color = AppColors.onPrimaryContainer,
  });

  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) =>
      CustomPaint(size: Size.square(size), painter: _DeskGlyphPainter(color));
}

class _DeskGlyphPainter extends CustomPainter {
  _DeskGlyphPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width / 24;
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.2 * s
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTRB(8 * s, 4.5 * s, 16 * s, 9 * s),
        Radius.circular(1 * s),
      ),
      paint,
    );
    canvas.drawLine(Offset(2.5 * s, 9 * s), Offset(21.5 * s, 9 * s), paint);
    canvas.drawLine(Offset(5 * s, 9 * s), Offset(5 * s, 19.5 * s), paint);
    canvas.drawLine(Offset(19 * s, 9 * s), Offset(19 * s, 19.5 * s), paint);
  }

  @override
  bool shouldRepaint(_DeskGlyphPainter old) => old.color != color;
}

class AppLogo extends StatelessWidget {
  const AppLogo({super.key, this.width = 240});

  final double width;

  @override
  Widget build(BuildContext context) {
    return Image.asset(
      'assets/images/deskbook_logo.png',
      width: width,
      fit: BoxFit.contain,
      semanticLabel: kAppName,
      errorBuilder: (context, error, stackTrace) =>
          Text(kAppName, style: Theme.of(context).textTheme.headlineMedium),
    );
  }
}

class SectionLabel extends StatelessWidget {
  const SectionLabel(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => Text(
    text,
    style: Theme.of(context).textTheme.titleMedium?.copyWith(
      fontFamily: Theme.of(context).textTheme.titleMedium?.fontFamily,
      fontSize: 16,
      fontWeight: FontWeight.w700,
    ),
  );
}

class ErrorText extends StatelessWidget {
  const ErrorText(this.message, {super.key});

  final String message;

  @override
  Widget build(BuildContext context) => Text(
    message,
    style: const TextStyle(color: AppColors.error, fontSize: 14),
  );
}
