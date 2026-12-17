import 'package:flutter/material.dart';

class RatingBarDisplay extends StatelessWidget {
  final double rating;
  final int maxStars;
  final double starSize;

  const RatingBarDisplay({
    super.key,
    required this.rating,
    this.maxStars = 5,
    this.starSize = 22,
  });

  @override
  Widget build(BuildContext context) {
    final scaled = (rating / 2.0).clamp(0.0, maxStars.toDouble());
    const goldColor = Color(0xFFFBBF24);

    return IgnorePointer(
      key: const Key('movie_rating_bar'),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: List<Widget>.generate(maxStars, (index) {
          final starPosition = index + 1;
          final IconData icon;
          if (scaled >= starPosition) {
            icon = Icons.star_rounded;
          } else if (scaled >= starPosition - 0.5) {
            icon = Icons.star_half_rounded;
          } else {
            icon = Icons.star_border_rounded;
          }

          return Icon(
            icon,
            color: goldColor,
            size: starSize,
          );
        }),
      ),
    );
  }
}