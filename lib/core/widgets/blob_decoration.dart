import 'package:flutter/material.dart';

class BlobDecoration extends StatelessWidget {
  final double opacity;
  final Alignment alignment;
  final double size;
  final String imageUrl;

  const BlobDecoration({
    super.key,
    this.opacity = 0.15,
    required this.alignment,
    this.size = 280,
    this.imageUrl = 'https://images.unsplash.com/photo-1490645935967-10de6ba17061?auto=format&fit=crop&w=500&q=60',
  });

  @override
  Widget build(BuildContext context) {
    final isRight = alignment == Alignment.topRight || alignment == Alignment.bottomRight;
    final isTop = alignment == Alignment.topRight || alignment == Alignment.topLeft;

    return Align(
      alignment: alignment,
      child: Opacity(
        opacity: opacity,
        child: ClipRRect(
          borderRadius: BorderRadius.only(
            topLeft: Radius.circular(isRight ? size * 0.8 : isTop ? size * 0.3 : size * 0.8),
            topRight: Radius.circular(isRight ? isTop ? size * 0.3 : size * 0.8 : size * 0.8),
            bottomLeft: Radius.circular(isRight ? size * 0.3 : isTop ? size * 0.8 : size * 0.3),
            bottomRight: Radius.circular(isRight ? isTop ? size * 0.8 : size * 0.3 : size * 0.3),
          ),
          child: Image.network(
            imageUrl,
            width: size,
            height: size,
            fit: BoxFit.cover,
            errorBuilder: (_, __, ___) => const SizedBox.shrink(),
          ),
        ),
      ),
    );
  }
}
