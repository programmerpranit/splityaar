import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../core/theme.dart';

/// The chunky yellow button with an ink "pressed down" shadow.
class PressButton extends StatefulWidget {
  const PressButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.height = 56,
    this.color = Brand.yellow,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final double height;
  final Color color;

  @override
  State<PressButton> createState() => _PressButtonState();
}

class _PressButtonState extends State<PressButton> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onPressed != null;
    final drop = _down ? 0.0 : 4.0;
    return Semantics(
      button: true,
      enabled: enabled,
      label: widget.label,
      excludeSemantics: true,
      child: GestureDetector(
        onTapDown: enabled ? (_) => setState(() => _down = true) : null,
        onTapCancel: () => setState(() => _down = false),
        onTapUp: enabled
            ? (_) {
                setState(() => _down = false);
                widget.onPressed!();
              }
            : null,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 80),
          height: widget.height,
          margin: EdgeInsets.only(top: 4 - drop, bottom: drop),
          decoration: BoxDecoration(
            color: enabled ? widget.color : Brand.dash,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Brand.ink, width: 2),
            boxShadow: [BoxShadow(color: Brand.ink, offset: Offset(0, drop))],
          ),
          alignment: Alignment.center,
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (widget.icon != null) ...[
                Icon(widget.icon, size: 20, color: Brand.ink),
                const SizedBox(width: 8),
              ],
              Flexible(
                child: Text(
                  widget.label,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                      fontSize: 17, fontWeight: FontWeight.w800, color: Brand.ink),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A white card with an ink border, used for lists.
class InkCard extends StatelessWidget {
  const InkCard({
    super.key,
    required this.child,
    this.color = Brand.card,
    this.padding = const EdgeInsets.symmetric(horizontal: 14),
    this.shadow = false,
  });
  final Widget child;
  final Color color;
  final EdgeInsets padding;
  final bool shadow;

  @override
  Widget build(BuildContext context) => Container(
        padding: padding,
        decoration: BoxDecoration(
          // Cards sit on paper. Blend translucent tints onto it so the solid
          // ink shadow underneath never shows through the card.
          color: color.a < 1 ? Color.alphaBlend(color, Brand.paper) : color,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: Brand.ink, width: 2),
          boxShadow: shadow
              ? const [BoxShadow(color: Brand.ink, offset: Offset(0, 5))]
              : null,
        ),
        child: child,
      );
}

/// Round initial badge for a member.
class Avatar extends StatelessWidget {
  const Avatar(this.initial, {super.key, this.color = const Color(0xFF7ED3E6), this.size = 36});
  final String initial;
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) => Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: color,
          shape: BoxShape.circle,
          border: Border.all(color: Brand.ink, width: 2),
        ),
        child: Text(initial,
            style: TextStyle(
                fontWeight: FontWeight.w800,
                fontSize: size * 0.4,
                color: Brand.ink)),
      );
}

/// Dashed divider like the perforation on a ticket.
class DashLine extends StatelessWidget {
  const DashLine({super.key, this.color = Brand.dash});
  final Color color;

  @override
  Widget build(BuildContext context) => CustomPaint(
        size: const Size(double.infinity, 1.5),
        painter: _DashPainter(color),
      );
}

class _DashPainter extends CustomPainter {
  _DashPainter(this.color);
  final Color color;
  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = color
      ..strokeWidth = 1.5;
    var x = 0.0;
    while (x < size.width) {
      canvas.drawLine(Offset(x, 0), Offset(math.min(x + 5, size.width), 0), p);
      x += 9;
    }
  }

  @override
  bool shouldRepaint(_DashPainter old) => old.color != color;
}

/// The wavy "guilloche" engraving lines printed on banknotes, drawn behind
/// balance cards.
class Guilloche extends StatelessWidget {
  const Guilloche({super.key, required this.color, this.opacity = 0.9});
  final Color color;
  final double opacity;

  @override
  Widget build(BuildContext context) => IgnorePointer(
        child: CustomPaint(
          painter: _GuillochePainter(color.withValues(alpha: opacity)),
          size: Size.infinite,
        ),
      );
}

class _GuillochePainter extends CustomPainter {
  _GuillochePainter(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.9;
    const amps = [5.0, 8.5, 12.0];
    var row = 0;
    for (var y = 14.0; y < size.height + 20; y += 19, row++) {
      final path = Path();
      final amp = amps[row % 3];
      final shift = (row * 9) % 30;
      path.moveTo(-30.0 - shift, y);
      for (var x = -30.0 - shift; x < size.width + 30; x += 30) {
        path.quadraticBezierTo(x + 7.5, y - amp * 2, x + 15, y);
        path.quadraticBezierTo(x + 22.5, y + amp * 2, x + 30, y);
      }
      canvas.drawPath(path, p);
    }
  }

  @override
  bool shouldRepaint(_GuillochePainter old) => old.color != color;
}

/// The round rubber stamp shown when a payment is claimed or settled.
class RubberSeal extends StatelessWidget {
  const RubberSeal({
    super.key,
    required this.ring,
    required this.center,
    this.color = Brand.red,
    this.size = 112,
  });
  final String ring;
  final String center;
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) => Semantics(
        label: center,
        child: CustomPaint(
          size: Size.square(size),
          painter: _SealPainter(ring, center, color),
        ),
      );
}

class _SealPainter extends CustomPainter {
  _SealPainter(this.ring, this.center, this.color);
  final String ring;
  final String center;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.width / 2;
    final line = Paint()
      ..color = color
      ..style = PaintingStyle.stroke;
    canvas.drawCircle(c, r * 0.92, line..strokeWidth = 3);
    canvas.drawCircle(c, r * 0.52, line..strokeWidth = 1.5);

    // Ring text around the circle.
    final chars = ring.split('');
    final radius = r * 0.72;
    final step = 2 * math.pi / chars.length;
    for (var i = 0; i < chars.length; i++) {
      final angle = -math.pi / 2 + i * step;
      final tp = TextPainter(
        text: TextSpan(
          text: chars[i],
          style: TextStyle(
              color: color,
              fontSize: r * 0.2,
              fontWeight: FontWeight.w700,
              fontFamily: Fonts.mono),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      canvas.save();
      canvas.translate(c.dx + radius * math.cos(angle),
          c.dy + radius * math.sin(angle));
      canvas.rotate(angle + math.pi / 2);
      tp.paint(canvas, Offset(-tp.width / 2, -tp.height / 2));
      canvas.restore();
    }

    final mid = TextPainter(
      text: TextSpan(
        text: center,
        style: TextStyle(
            color: color, fontSize: r * 0.28, fontWeight: FontWeight.w900),
      ),
      textAlign: TextAlign.center,
      textDirection: TextDirection.ltr,
    )..layout(maxWidth: r);
    mid.paint(canvas, c - Offset(mid.width / 2, mid.height / 2));
  }

  @override
  bool shouldRepaint(_SealPainter old) =>
      old.ring != ring || old.center != center || old.color != color;
}

/// A seal that thumps down onto the page: scales from big and tilted to its
/// resting angle, the settle-up animation from the design.
class StampIn extends StatelessWidget {
  const StampIn({super.key, required this.child, required this.show});
  final Widget child;
  final bool show;

  @override
  Widget build(BuildContext context) => AnimatedOpacity(
        duration: const Duration(milliseconds: 200),
        opacity: show ? 0.95 : 0,
        child: AnimatedScale(
          duration: const Duration(milliseconds: 350),
          curve: const Cubic(.3, 1.8, .5, 1),
          scale: show ? 1 : 2.4,
          child: AnimatedRotation(
            duration: const Duration(milliseconds: 350),
            curve: const Cubic(.3, 1.8, .5, 1),
            turns: show ? -16 / 360 : -40 / 360,
            child: child,
          ),
        ),
      );
}

class SectionTitle extends StatelessWidget {
  const SectionTitle(this.text, {super.key, this.trailing});
  final String text;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 18, bottom: 8),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Expanded(
              child: Text(text,
                  style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w900,
                      letterSpacing: -0.5)),
            ),
            ?trailing,
          ],
        ),
      );
}

void showInfo(BuildContext context, String text,
    {String? actionLabel, VoidCallback? onAction}) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(
      content: Text(text),
      action: actionLabel == null
          ? null
          : SnackBarAction(label: actionLabel, onPressed: onAction ?? () {}),
    ));
}
