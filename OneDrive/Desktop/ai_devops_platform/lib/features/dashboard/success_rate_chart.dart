import 'package:flutter/material.dart';

class SuccessRateChart extends StatelessWidget {
  final List<dynamic> data;
  const SuccessRateChart({super.key, required this.data});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 200,
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 20),
      child: CustomPaint(painter: _ChartPainter(data)),
    );
  }
}

class _ChartPainter extends CustomPainter {
  final List<dynamic> data;
  _ChartPainter(this.data);

  @override
  void paint(Canvas canvas, Size size) {
    if (data.isEmpty) return;

    final paint = Paint()
      ..color = Colors.cyanAccent
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3;

    final fillPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          Colors.cyanAccent.withOpacity(0.3),
          Colors.cyanAccent.withOpacity(0),
        ],
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height));

    final path = Path();
    final fillPath = Path();

    double xStep = size.width / (data.length - 1);

    // Calculate points
    List<Offset> points = [];
    for (int i = 0; i < data.length; i++) {
      double rate = (data[i]['rate'] as num).toDouble();
      double y = size.height - (rate / 100 * size.height);
      points.add(Offset(i * xStep, y));
    }

    // Draw lines
    path.moveTo(points[0].dx, points[0].dy);
    fillPath.moveTo(points[0].dx, size.height);
    fillPath.lineTo(points[0].dx, points[0].dy);

    for (int i = 1; i < points.length; i++) {
      path.lineTo(points[i].dx, points[i].dy);
      fillPath.lineTo(points[i].dx, points[i].dy);
    }

    fillPath.lineTo(points.last.dx, size.height);
    fillPath.close();

    // Draw shadow/fill
    canvas.drawPath(fillPath, fillPaint);
    // Draw line
    canvas.drawPath(path, paint);

    // Draw points
    final dotPaint = Paint()..color = Colors.white;
    for (var point in points) {
      canvas.drawCircle(point, 4, dotPaint);
      canvas.drawCircle(point, 6, paint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}
