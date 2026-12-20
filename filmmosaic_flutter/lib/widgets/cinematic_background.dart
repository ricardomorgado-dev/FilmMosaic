import 'package:flutter/material.dart';

class CinematicBackground extends StatelessWidget {
  const CinematicBackground({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        const Positioned.fill(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: RadialGradient(
                colors: [Color(0xFF3A080C), Color(0xFF11111A), Color(0xFF07070A)],
                center: Alignment.topLeft,
                radius: 1.25,
              ),
            ),
          ),
        ),
        const Positioned.fill(child: _PosterMosaic()),
        Positioned.fill(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [Color(0x99000000), Color(0xCC000000), Color(0xFF08080C)],
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
              ),
            ),
          ),
        ),
        child,
      ],
    );
  }
}

class _PosterMosaic extends StatelessWidget {
  const _PosterMosaic();

  @override
  Widget build(BuildContext context) {
    final colors = [
      const Color(0xFF2B2B3A),
      const Color(0xFF4A1016),
      const Color(0xFF1F2937),
      const Color(0xFF312E81),
      const Color(0xFF3B1D1D),
      const Color(0xFF1F3A2E),
      const Color(0xFF3A2D1F),
      const Color(0xFF3B233B),
    ];

    return Opacity(
      opacity: 0.28,
      child: Transform.rotate(
        angle: -0.08,
        child: GridView.builder(
          physics: const NeverScrollableScrollPhysics(),
          padding: const EdgeInsets.symmetric(horizontal: 70, vertical: 20),
          gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
            maxCrossAxisExtent: 140,
            childAspectRatio: 0.68,
            crossAxisSpacing: 20,
            mainAxisSpacing: 20,
          ),
          itemCount: 48,
          itemBuilder: (context, index) {
            return Container(
              decoration: BoxDecoration(
                color: colors[index % colors.length],
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: Colors.white10),
                boxShadow: const [BoxShadow(blurRadius: 22, offset: Offset(0, 12), color: Colors.black45)],
              ),
              child: Center(
                child: Icon(index.isEven ? Icons.movie_creation_outlined : Icons.local_movies_outlined,
                    color: Colors.white24, size: 34),
              ),
            );
          },
        ),
      ),
    );
  }
}
