import 'package:flutter/material.dart';

/// Non-web fallback for the intro video: cinematic navy/amber gradient
/// with a sun glow, matching the video poster's mood.
class VideoBackground extends StatelessWidget {
  const VideoBackground({super.key});
  @override
  Widget build(BuildContext context) => Stack(fit: StackFit.expand, children: [
        const DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0xFF0B1A2C), Color(0xFF1B3A5C), Color(0xFF8A5A10)],
              stops: [0, .55, 1],
            ),
          ),
        ),
        PositionedDirectional(
          top: 90,
          end: 40,
          child: Container(
            width: 190,
            height: 190,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(colors: [
                const Color(0xFFFBBF24).withValues(alpha: .95),
                const Color(0xFFF59E0B).withValues(alpha: .35),
                Colors.transparent,
              ]),
            ),
          ),
        ),
      ]);
}
