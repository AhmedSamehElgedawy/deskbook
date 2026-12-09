import 'dart:math' as math;
import 'dart:ui' show PathMetric;

import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

class DeskBookLoader extends StatefulWidget {
  const DeskBookLoader({super.key, this.height = 132});

  final double height;

  @override
  State<DeskBookLoader> createState() => _DeskBookLoaderState();
}

class _DeskBookLoaderState extends State<DeskBookLoader>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 3000),
  );

  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduce = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (reduce) {
      _controller.stop();
      _started = false;
    } else if (!_started) {
      _controller.repeat();
      _started = true;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduce = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final width =
        widget.height * (_BuildingPainter.viewW / _BuildingPainter.viewH);
    return Semantics(
      label: 'Loading',
      child: RepaintBoundary(
        child: SizedBox(
          width: width,
          height: widget.height,
          child: AnimatedBuilder(
            animation: _controller,
            builder: (context, _) => CustomPaint(
              painter: _BuildingPainter(reduce ? 0.9 : _controller.value),
            ),
          ),
        ),
      ),
    );
  }
}

class LoadingView extends StatelessWidget {
  const LoadingView({super.key, this.message, this.height = 132});

  final String? message;
  final double height;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        physics: const NeverScrollableScrollPhysics(),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            DeskBookLoader(height: height),
            if (message != null) ...[
              const SizedBox(height: 12),
              Text(
                message!,
                style: Theme.of(context).textTheme.bodyMedium
                    ?.copyWith(color: AppColors.tertiary),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _Win {
  const _Win(this.row, this.col, this.rrect);
  final int row;
  final int col;
  final RRect rrect;
}

class _BuildingPainter extends CustomPainter {
  _BuildingPainter(this.t);

  final double t;

  static const double viewX = 272;
  static const double viewY = 222;
  static const double viewW = 484;
  static const double viewH = 588;

  static final Path _body = Path()
    ..moveTo(460, 788)
    ..lineTo(303, 788)
    ..arcToPoint(const Offset(303, 758), radius: const Radius.circular(15))
    ..lineTo(322, 758)
    ..lineTo(322, 462)
    ..arcToPoint(const Offset(336, 448), radius: const Radius.circular(14))
    ..lineTo(356, 448)
    ..lineTo(356, 392)
    ..arcToPoint(const Offset(373, 375), radius: const Radius.circular(17))
    ..lineTo(679, 375)
    ..arcToPoint(const Offset(696, 392), radius: const Radius.circular(17))
    ..lineTo(696, 758)
    ..lineTo(720, 758)
    ..arcToPoint(const Offset(720, 788), radius: const Radius.circular(15))
    ..lineTo(563, 788)
    ..lineTo(563, 688)
    ..arcToPoint(
      const Offset(541, 666),
      radius: const Radius.circular(22),
      clockwise: false,
    )
    ..lineTo(482, 666)
    ..arcToPoint(
      const Offset(460, 688),
      radius: const Radius.circular(22),
      clockwise: false,
    )
    ..lineTo(460, 788);

  static final Path _roofBlock = Path()
    ..moveTo(394, 334)
    ..lineTo(394, 365)
    ..lineTo(651, 365)
    ..lineTo(651, 270);

  static final Path _roofBarPlaced =
      (Path()..addRRect(
            RRect.fromRectAndRadius(
              Rect.fromCenter(center: Offset.zero, width: 297, height: 24),
              const Radius.circular(12),
            ),
          ))
          .transform(
            (Matrix4.translationValues(
              511,
              281,
              0,
            )..rotateZ(-15 * math.pi / 180)).storage,
          );

  static const List<double> _cols = [353, 418, 483, 548, 613];
  static const List<double> _rows = [411, 482, 551];
  static const List<double> _rowH = [63, 63, 64];
  static const double _winW = 57;

  static final List<_Win> _windows = () {
    final list = <_Win>[];
    for (var r = 0; r < 3; r++) {
      for (var c = 0; c < 5; c++) {
        if (r == 0 && c == 0) {
          continue;
        }
        final rect = Rect.fromLTWH(_cols[c], _rows[r], _winW, _rowH[r]);
        final rr = r == 0 && c == 1
            ? RRect.fromRectAndCorners(
                rect,
                topLeft: const Radius.circular(15),
                topRight: const Radius.circular(8),
                bottomLeft: const Radius.circular(8),
                bottomRight: const Radius.circular(8),
              )
            : r == 0 && c == 4
            ? RRect.fromRectAndCorners(
                rect,
                topLeft: const Radius.circular(8),
                topRight: const Radius.circular(15),
                bottomLeft: const Radius.circular(8),
                bottomRight: const Radius.circular(8),
              )
            : RRect.fromRectAndRadius(rect, const Radius.circular(8));
        list.add(_Win(r, c, rr));
      }
    }
    return list;
  }();

  static final List<Path> _windowPaths = [
    for (final w in _windows) Path()..addRRect(w.rrect),
  ];

  static final Path _desk = Path()
    ..addRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(428, 565, 22, 15),
        const Radius.circular(2),
      ),
    )
    ..moveTo(439, 580)
    ..lineTo(439, 591)
    ..moveTo(388, 592)
    ..lineTo(478, 592)
    ..moveTo(430, 592)
    ..lineTo(430, 614)
    ..moveTo(470, 592)
    ..lineTo(470, 614)
    ..moveTo(507, 574)
    ..quadraticBezierTo(511, 590, 504, 600)
    ..moveTo(490, 600)
    ..lineTo(510, 600)
    ..moveTo(500, 600)
    ..lineTo(500, 614);

  static List<PathMetric> _metricsOf(Path p) => p.computeMetrics().toList();

  static final Map<Path, List<PathMetric>> _metricCache = {};

  static List<PathMetric> _metrics(Path p) =>
      _metricCache.putIfAbsent(p, () => _metricsOf(p));

  static double _seg(double t, double start, double end) =>
      ((t - start) / (end - start)).clamp(0.0, 1.0).toDouble();

  static void _strokePartial(Canvas canvas, Path path, double f, Paint paint) {
    if (f <= 0) return;
    if (f >= 1) {
      canvas.drawPath(path, paint);
      return;
    }
    for (final m in _metrics(path)) {
      canvas.drawPath(m.extractPath(0, m.length * f), paint);
    }
  }

  @override
  void paint(Canvas canvas, Size size) {
    final scale = math.min(size.width / viewW, size.height / viewH);
    canvas.save();
    canvas.translate(
      (size.width - viewW * scale) / 2,
      (size.height - viewH * scale) / 2,
    );
    canvas.scale(scale);
    canvas.translate(-viewX, -viewY);

    final fadeOut = 1 - _seg(t, 0.94, 1.0);
    if (fadeOut <= 0) {
      canvas.restore();
      return;
    }

    Color ink(double lit) => Color.lerp(
      AppColors.secondary,
      AppColors.primaryBright,
      lit,
    )!.withValues(alpha: fadeOut);

    Paint stroke(Color c, double w) => Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = w
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..color = c;

    double ease(double v) => Curves.easeInOutCubic.transform(v);

    final outline = stroke(ink(0), 3.4);
    _strokePartial(canvas, _body, ease(_seg(t, 0.00, 0.28)), outline);
    _strokePartial(canvas, _roofBlock, ease(_seg(t, 0.16, 0.30)), outline);
    _strokePartial(canvas, _roofBarPlaced, ease(_seg(t, 0.20, 0.34)), outline);

    for (var i = 0; i < _windows.length; i++) {
      final w = _windows[i];
      final draw = ease(_seg(t, 0.22 + i * 0.012, 0.36 + i * 0.012));
      final wave = (w.row * 2 + w.col) * 0.075;
      final lit = ease(((t - 0.58) / 0.14 - wave).clamp(0.0, 1.0).toDouble());
      final isDeskWindow = w.row == 2 && w.col == 0;
      final extra = isDeskWindow ? ease(_seg(t, 0.80, 0.88)) : 0.0;

      final fillAlpha = (0.16 * lit + 0.30 * extra) * fadeOut;
      if (fillAlpha > 0) {
        canvas.drawRRect(
          w.rrect,
          Paint()..color = AppColors.primaryBright.withValues(alpha: fillAlpha),
        );
      }
      _strokePartial(
        canvas,
        _windowPaths[i],
        draw,
        stroke(ink(math.max(lit * 0.8, extra)), 3),
      );
    }

    final deskLit = ease(_seg(t, 0.80, 0.88));
    _strokePartial(
      canvas,
      _desk,
      ease(_seg(t, 0.46, 0.60)),
      stroke(ink(deskLit), 3),
    );

    canvas.restore();
  }

  @override
  bool shouldRepaint(_BuildingPainter oldDelegate) => oldDelegate.t != t;
}
