// Retain the course's Material API across Flutter SDK versions.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

class ProductImage extends StatelessWidget {
  final String url;
  final String title;
  const ProductImage({super.key, required this.url, required this.title});

  @override
  Widget build(BuildContext context) {
    if (url.startsWith('assets/images/')) {
      return Image.asset(
        url,
        fit: BoxFit.contain,
        semanticLabel: title,
        errorBuilder: (_, _, _) => const Icon(Icons.broken_image_outlined),
      );
    }
    final uri = Uri.tryParse(url);
    if (uri == null ||
        !uri.hasAuthority ||
        (uri.scheme != 'https' && uri.scheme != 'http')) {
      return const Center(child: Icon(Icons.image_not_supported_outlined));
    }
    return Image.network(
      url,
      fit: BoxFit.contain,
      semanticLabel: title,
      loadingBuilder: (context, child, progress) => progress == null
          ? child
          : const Center(
              child: SizedBox.square(
                dimension: 24,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            ),
      errorBuilder: (context, error, stackTrace) => const Center(
        child: Tooltip(
          message: 'Image unavailable',
          child: Icon(Icons.broken_image_outlined, size: 36),
        ),
      ),
    );
  }
}
