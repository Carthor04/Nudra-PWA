import 'package:flutter/material.dart';

class DiagonalClipPath extends CustomClipper<Path> {
  @override
  Path getClip(Size size) {
    final path = Path();
    path.moveTo(size.width * 0.3, 0);
    path.lineTo(size.width, 0);
    path.lineTo(size.width, size.height);
    path.lineTo(0, size.height);
    path.close();
    return path;
  }

  @override
  bool shouldReclip(CustomClipper<Path> oldClipper) => false;
}

class DecorativeCornerImage extends StatelessWidget {
  final String imageUrl;
  final double? top;
  final double? bottom;
  final double? left;
  final double? right;
  final double opacity;
  final double widthFactor;

  const DecorativeCornerImage({
    super.key,
    required this.imageUrl,
    this.top = 0,
    this.bottom,
    this.left,
    this.right = 0,
    this.opacity = 0.18,
    this.widthFactor = 0.6,
  });

  @override
  Widget build(BuildContext context) {
    return Positioned(
      top: top,
      bottom: bottom,
      left: left,
      right: right,
      width: MediaQuery.of(context).size.width * widthFactor,
      height: 200,
      child: Transform.scale(
        scaleX: (left != null && right == null) ? -1 : 1,
        child: Opacity(
          opacity: opacity,
          child: ClipPath(
            clipper: DiagonalClipPath(),
            child: Image.network(
              imageUrl,
              fit: BoxFit.cover,
              errorBuilder: (context, error, stackTrace) => Container(color: Colors.grey[300]),
            ),
          ),
        ),
      ),
    );
  }
}
