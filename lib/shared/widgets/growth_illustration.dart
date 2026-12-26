import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';

/// A lightweight, friendly garden illustration made from Flutter shapes.
class GrowthIllustration extends StatelessWidget {
  const GrowthIllustration({super.key, this.width = 132, this.height = 126});

  final double width;
  final double height;

  @override
  Widget build(BuildContext context) {
    final scale = width / 132;
    return Semantics(
      image: true,
      label: 'A little one growing in a colorful garden',
      child: ExcludeSemantics(
        child: SizedBox(
          width: width,
          height: height,
          child: Stack(
            alignment: Alignment.center,
            children: [
              const Positioned.fill(
                child: CustomPaint(painter: _GardenPainter()),
              ),
              Positioned(
                top: height * 0.15,
                left: width * 0.16,
                child: Icon(
                  Icons.auto_awesome_rounded,
                  size: 18 * scale,
                  color: AppColors.peach.withValues(alpha: 0.9),
                ),
              ),
              Positioned(
                top: height * 0.19,
                right: width * 0.17,
                child: Icon(
                  Icons.star_rounded,
                  size: 15 * scale,
                  color: AppColors.sky.withValues(alpha: 0.9),
                ),
              ),
              Container(
                width: 66 * scale,
                height: 66 * scale,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [AppColors.lavender, Color(0xFF9385CA)],
                  ),
                  borderRadius: BorderRadius.circular(24 * scale),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.lavender.withValues(alpha: 0.22),
                      blurRadius: 16 * scale,
                      offset: Offset(0, 7 * scale),
                    ),
                  ],
                ),
                child: Icon(
                  Icons.child_care_rounded,
                  color: Colors.white,
                  size: 38 * scale,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _GardenPainter extends CustomPainter {
  const _GardenPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final bounds = Offset.zero & size;
    final background = RRect.fromRectAndRadius(
      bounds.deflate(3),
      const Radius.circular(38),
    );
    canvas.drawRRect(
      background,
      Paint()..color = AppColors.lavender.withValues(alpha: 0.09),
    );

    canvas.drawCircle(
      Offset(size.width * 0.76, size.height * 0.3),
      size.width * 0.105,
      Paint()..color = AppColors.peach.withValues(alpha: 0.45),
    );

    final backHill = Path()
      ..moveTo(0, size.height * 0.78)
      ..quadraticBezierTo(
        size.width * 0.27,
        size.height * 0.54,
        size.width * 0.52,
        size.height * 0.79,
      )
      ..quadraticBezierTo(
        size.width * 0.78,
        size.height * 0.97,
        size.width,
        size.height * 0.68,
      )
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(
      backHill,
      Paint()..color = AppColors.sky.withValues(alpha: 0.22),
    );

    final frontHill = Path()
      ..moveTo(0, size.height * 0.88)
      ..quadraticBezierTo(
        size.width * 0.3,
        size.height * 0.69,
        size.width * 0.58,
        size.height * 0.88,
      )
      ..quadraticBezierTo(
        size.width * 0.82,
        size.height * 1.02,
        size.width,
        size.height * 0.82,
      )
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(
      frontHill,
      Paint()..color = AppColors.mint.withValues(alpha: 0.2),
    );
  }

  @override
  bool shouldRepaint(_GardenPainter oldDelegate) => false;
}
