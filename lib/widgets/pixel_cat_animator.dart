import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../models/cat_mood.dart';

class PixelCatAnimator extends StatefulWidget {
  const PixelCatAnimator({
    super.key,
    required this.mood,
    this.size = 164,
  });

  final CatMood mood;
  final double size;

  @override
  State<PixelCatAnimator> createState() => _PixelCatAnimatorState();
}

class _PixelCatAnimatorState extends State<PixelCatAnimator>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2400),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: widget.size,
      height: widget.size * (30 / 32),
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) {
          return CustomPaint(
            painter: _PixelCatPainter(
              mood: widget.mood,
              t: _controller.value,
            ),
          );
        },
      ),
    );
  }
}

class _PixelCatPainter extends CustomPainter {
  _PixelCatPainter({
    required this.mood,
    required this.t,
  });

  final CatMood mood;
  final double t;

  static const int _gridW = 32;
  static const int _gridH = 30;

  // Palette matching android/app/src/main/res/drawable/cat_*.png
  static const Color _outline = Color(0xFF4A2C1D);
  static const Color _ginger = Color(0xFFF58B3D);
  static const Color _apricot = Color(0xFFFFB270);
  static const Color _stripe = Color(0xFFC95F22);
  static const Color _cream = Color(0xFFFFF1DE);
  static const Color _pinkEar = Color(0xFFFFA8B2);
  static const Color _blush = Color(0xFFFF8091);
  static const Color _nose = Color(0xFFE06674);
  static const Color _white = Color(0xFFFFFFFF);
  static const Color _eye = Color(0xFF3A2218);

  static const Color _orange = Color(0xFFFF7F1F);
  static const Color _orangeLight = Color(0xFFFFBE58);
  static const Color _orangeDark = Color(0xFFDB5C0F);
  static const Color _stem = Color(0xFF6B4226);
  static const Color _leaf = Color(0xFF5EB64A);
  static const Color _leafDark = Color(0xFF3E8933);

  static const Color _heartDeep = Color(0xFFA8183E);
  static const Color _heart = Color(0xFFE8345F);
  static const Color _heartLight = Color(0xFFFF7A9C);
  static const Color _heartHi = Color(0xFFFFD4E0);

  static const Color _sparkleGold = Color(0xFFFFC648);
  static const Color _sparklePale = Color(0xFFFFF4B8);

  static const Color _zDark = Color(0xFF7281CC);
  static const Color _zLight = Color(0xFFA4B0E8);

  static const Map<String, Color> _catPalette = {
    'O': _outline,
    'G': _ginger,
    'L': _apricot,
    'S': _stripe,
    'C': _cream,
    'P': _pinkEar,
    'B': _blush,
    'N': _nose,
    'W': _white,
    'E': _eye,
  };

  static const Map<String, Color> _orangePalette = {
    'O': _outline,
    'R': _orange,
    'L': _orangeLight,
    'D': _orangeDark,
    'S': _stem,
    'F': _leaf,
    'G': _leafDark,
  };

  static const List<String> _catBodyRows = [
    '..OO........OO..',
    '.OGPO......OPGO.',
    '.OGPGOOOOOOGPGO.',
    'OGGGGSGLLGSGGGGO',
    'OSGGGLSGGSLGGGSO',
    'OGGGGGGGGGGGGGGO',
    'OSGGGGGGGGGGGGSO',
    'OGBBGGCCCCGGBBGO',
    '.OGGGCCCCCCGGGO.',
    '..OGGGCCCCGGGO..',
    '..OGGGGGGGGGGO..',
    '.OGGGCCCCCCGGGO.',
    '.OSGGCCCCCCGGSO.',
    '.OGGGCCCCCCGGGO.',
    '.OGGGGCCCCGGGGO.',
    '.OCCOGGGGGGOCCO.',
    '..OO.OOOOOO.OO..',
  ];

  static const List<String> _tailRows = [
    '.OO..',
    'OSGO.',
    'OGGO.',
    'OCSGO',
    '.OOO.',
  ];

  static const List<String> _sideOrangeRows = [
    '...SFF.',
    '...SG..',
    '..OOOO.',
    '.OLRRRO',
    'OLRRRDO',
    'ORRRRDO',
    '.ODDDDO',
    '..OOOO.',
  ];

  static const List<String> _miniOrangeRows = [
    '...SFF.',
    '...SG..',
    '..OOOO.',
    '.OLRRDO',
    'OLRRRDO',
    '.ODDDDO',
    '..OOOO.',
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final pxW = size.width / _gridW;
    final pxH = size.height / _gridH;
    final paint = Paint()..isAntiAlias = false;

    void put(num x, num y, Color color, [double alpha = 1.0]) {
      final col = alpha < 1.0
          ? color.withValues(alpha: (color.a * alpha).clamp(0.0, 1.0))
          : color;
      paint.color = col;
      // Slightly overdraw by 0.35px so adjacent grid cells never show hairline seams
      canvas.drawRect(
        Rect.fromLTWH(x * pxW, y * pxH, pxW + 0.35, pxH + 0.35),
        paint,
      );
    }

    void paintRows(
      num x0,
      num y0,
      List<String> rows,
      Map<String, Color> map, [
      double alpha = 1.0,
    ]) {
      for (var dy = 0; dy < rows.length; dy++) {
        final row = rows[dy];
        for (var dx = 0; dx < row.length; dx++) {
          final ch = row[dx];
          final color = map[ch];
          if (color != null) {
            put(x0 + dx, y0 + dy, color, alpha);
          }
        }
      }
    }

    void drawHeartSmall(num x0, num y0, [double alpha = 1.0]) {
      const rows = [
        '.1.1.',
        '13211',
        '12111',
        '.111.',
        '..1..',
      ];
      paintRows(
        x0,
        y0,
        rows,
        {'1': _heart, '2': _heartLight, '3': _heartHi},
        alpha,
      );
    }

    void drawHeartTiny(num x0, num y0, [double alpha = 1.0]) {
      const rows = [
        '1.1',
        '121',
        '.1.',
      ];
      paintRows(x0, y0, rows, {'1': _heart, '2': _heartLight}, alpha);
    }

    void drawSparkle(num x0, num y0, bool big, [double alpha = 1.0]) {
      if (big) {
        const rows = [
          '..1..',
          '..2..',
          '12W21',
          '..2..',
          '..1..',
        ];
        paintRows(
          x0,
          y0,
          rows,
          {'1': _sparkleGold, '2': _sparklePale, 'W': _white},
          alpha,
        );
      } else {
        put(x0 + 1, y0, _sparkleGold, alpha);
        put(x0, y0 + 1, _sparkleGold, alpha);
        put(x0 + 1, y0 + 1, _white, alpha);
        put(x0 + 2, y0 + 1, _sparkleGold, alpha);
        put(x0 + 1, y0 + 2, _sparkleGold, alpha);
      }
    }

    // Subtle breathing / bounce cycle
    final wave = math.sin(t * math.pi * 2);
    final bobY = switch (mood) {
      CatMood.sleep => (wave > 0.35 ? 0.3 : 0.0),
      CatMood.hug => (wave > 0 ? -0.45 : 0.0),
      CatMood.orange => (wave > 0.1 ? -0.35 : 0.0),
      _ => (wave > 0.45 ? -0.25 : 0.0),
    };

    // Soft ground shadows
    paint.color = _outline.withValues(alpha: 0.14);
    canvas.drawRect(
      Rect.fromLTWH(4 * pxW, 26 * pxH, 17 * pxW, pxH),
      paint,
    );
    canvas.drawRect(
      Rect.fromLTWH(23 * pxW, 26 * pxH, 6 * pxW, pxH),
      paint,
    );

    // Side pixel orange fruit (always gently sitting beside the cat)
    final orangeBob = mood == CatMood.orange ? (wave < -0.2 ? -0.35 : 0.0) : 0.0;
    paintRows(23, 18 + orangeBob, _sideOrangeRows, _orangePalette);

    // Gently wagging tail
    final tailShiftY = (mood == CatMood.hug ? 21 : 20) +
        (mood == CatMood.sleep ? 0.0 : (wave > 0.25 ? -0.6 : 0.0));
    paintRows(0, tailShiftY + bobY * 0.5, _tailRows, _catPalette);

    // Core cat body
    paintRows(4, 9 + bobY, _catBodyRows, _catPalette);

    // Nose & mouth
    put(11, 17 + bobY, _nose);
    put(12, 17 + bobY, _nose);
    if (mood == CatMood.sleep) {
      put(11, 18 + bobY, _outline);
      put(12, 18 + bobY, _outline);
    } else {
      put(10, 18 + bobY, _outline);
      put(11, 18 + bobY, _cream);
      put(12, 18 + bobY, _cream);
      put(13, 18 + bobY, _outline);
    }

    // Mood-specific eyes, paws, and floating pixel animations
    switch (mood) {
      case CatMood.love:
        final pulse = t % 0.5 < 0.25 ? 0.0 : -0.35;
        const heartEye = [
          '1.1',
          '1W1',
          '010',
          '.0.',
        ];
        final heartEyeMap = {'0': _heartDeep, '1': _heart, 'W': _white};
        paintRows(6, 13 + bobY, heartEye, heartEyeMap);
        paintRows(15, 13 + bobY, heartEye, heartEyeMap);
        put(7, 15 + bobY, _heart);
        put(16, 15 + bobY, _heart);

        final drift1 = (t * 2.5) % 1.0;
        final drift2 = (t * 2.5 + 0.45) % 1.0;
        final drift3 = (t * 2.5 + 0.78) % 1.0;
        drawHeartSmall(9, 4.2 - drift1 * 2.6 + pulse * 0.3, math.sin(drift1 * math.pi).clamp(0.35, 1.0));
        drawHeartTiny(2, 7.6 - drift2 * 2.4, math.sin(drift2 * math.pi).clamp(0.25, 1.0));
        drawHeartTiny(22, 7.6 - drift3 * 2.4, math.sin(drift3 * math.pi).clamp(0.25, 1.0));

      case CatMood.miss:
        // Waving right paw!
        final pawFrame = (t * 4).floor() % 2 == 0;
        final pawY = (pawFrame ? 14.4 : 15.6) + bobY;
        const wavePaw = [
          '.OO.',
          'OCCO',
          'OGGO',
          '.OO.',
        ];
        paintRows(19, pawY, wavePaw, _catPalette);
        put(20, pawY + 1, _pinkEar);
        put(21, pawY + 1, _pinkEar);
        put(19, 18 + bobY, _ginger);
        put(20, 18 + bobY, _ginger);

        // Occasional cute blink
        final blinking = t > 0.88 && t < 0.94;
        if (blinking) {
          put(7, 15 + bobY, _eye);
          put(8, 15 + bobY, _eye);
          put(15, 15 + bobY, _eye);
          put(16, 15 + bobY, _eye);
        } else {
          put(7, 14 + bobY, _white);
          put(8, 14 + bobY, _eye);
          put(7, 15 + bobY, _eye);
          put(8, 15 + bobY, _eye);
          put(15, 14 + bobY, _white);
          put(16, 14 + bobY, _eye);
          put(15, 15 + bobY, _eye);
          put(16, 15 + bobY, _eye);
        }

        // Twinkling sparkles
        final s1 = (wave + 1) / 2;
        final s2 = (1 - s1);
        drawSparkle(2, 4, s1 > 0.4, 0.45 + 0.55 * s1);
        drawSparkle(21, 5, s2 > 0.4, 0.45 + 0.55 * s2);
        drawSparkle(11, 2, false, 0.45 + 0.55 * math.sin(t * math.pi * 4).abs());

      case CatMood.hug:
        // Both paws raised for a big hug!
        final pawLift = math.sin(t * math.pi * 4) * 0.6;
        const raisedPaw = [
          '.OO.',
          'OCCO',
          'OGGO',
          '.OO.',
        ];
        paintRows(1, 15 + pawLift + bobY, raisedPaw, _catPalette);
        put(2, 16 + pawLift + bobY, _pinkEar);
        put(3, 16 + pawLift + bobY, _pinkEar);
        put(3, 18 + bobY, _ginger);
        put(4, 18 + bobY, _ginger);

        paintRows(19, 15 + pawLift + bobY, raisedPaw, _catPalette);
        put(20, 16 + pawLift + bobY, _pinkEar);
        put(21, 16 + pawLift + bobY, _pinkEar);
        put(19, 18 + bobY, _ginger);
        put(20, 18 + bobY, _ginger);

        // Joyful ^ ^ eyes
        put(6, 15 + bobY, _eye);
        put(7, 14 + bobY, _eye);
        put(8, 14 + bobY, _eye);
        put(9, 15 + bobY, _eye);
        put(14, 15 + bobY, _eye);
        put(15, 14 + bobY, _eye);
        put(16, 14 + bobY, _eye);
        put(17, 15 + bobY, _eye);

        drawHeartSmall(9, 2.2 - (wave.abs() * 1.1));
        drawHeartTiny(22, 9 - ((1 - wave.abs()) * 0.9), 0.75 + 0.25 * wave.abs());
        drawSparkle(2, 8, false, 0.5 + 0.5 * wave.abs());

      case CatMood.orange:
        // Happy ^ ^ eyes
        put(6, 15 + bobY, _eye);
        put(7, 14 + bobY, _eye);
        put(8, 14 + bobY, _eye);
        put(9, 15 + bobY, _eye);
        put(14, 15 + bobY, _eye);
        put(15, 14 + bobY, _eye);
        put(16, 14 + bobY, _eye);
        put(17, 15 + bobY, _eye);

        // Extra happy pixel orange perched right on top of the cat's head!
        final hatBounce = math.sin(t * math.pi * 4) > 0.35 ? -0.6 : 0.0;
        paintRows(9, 4.8 + bobY + hatBounce, _miniOrangeRows, _orangePalette);
        drawSparkle(2, 6, false, 0.45 + 0.55 * ((wave + 1) / 2));
        drawSparkle(21, 7, false, 0.45 + 0.55 * ((1 - wave) / 2));

      case CatMood.sleep:
        // Peaceful closed u u eyes
        put(6, 14 + bobY, _eye);
        put(7, 15 + bobY, _eye);
        put(8, 15 + bobY, _eye);
        put(9, 14 + bobY, _eye);
        put(14, 14 + bobY, _eye);
        put(15, 15 + bobY, _eye);
        put(16, 15 + bobY, _eye);
        put(17, 14 + bobY, _eye);

        // Floating Zzz drifting gently upward
        final zPhase = (t * 1.6) % 1.0;
        const bigZ = [
          'ZZZZ',
          '..ZL',
          '.ZL.',
          'ZZZZ',
        ];
        const smallZ = [
          'ZZZ',
          '.Z.',
          'ZZZ',
        ];
        final zMap = {'Z': _zDark, 'L': _zLight};

        final a1 = (math.sin(zPhase * math.pi)).clamp(0.25, 1.0);
        paintRows(24 + zPhase * 1.2, 4.5 - zPhase * 2.2, bigZ, zMap, a1);

        final zPhase2 = (zPhase + 0.45) % 1.0;
        final a2 = (math.sin(zPhase2 * math.pi)).clamp(0.2, 0.95);
        paintRows(20 + zPhase2 * 0.9, 9.2 - zPhase2 * 1.8, smallZ, zMap, a2);

        put(18, 11, _zLight, 0.75);
        put(19, 11, _zLight, 0.75);
        put(18, 12, _zDark, 0.75);
        put(19, 12, _zDark, 0.75);
    }
  }

  @override
  bool shouldRepaint(covariant _PixelCatPainter oldDelegate) {
    return oldDelegate.mood != mood || oldDelegate.t != t;
  }
}
