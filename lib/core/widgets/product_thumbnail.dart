import 'package:flutter/material.dart';

/// Renders the domain's symbolic [icon] string as a placeholder thumbnail.
///
/// The project ships no image assets on purpose — products are mock data, and
/// bundling stock photos would add weight without demonstrating anything. The
/// mapping from a domain string to a Flutter icon belongs here, at the UI
/// edge, so no entity ever references `IconData`.
class ProductThumbnail extends StatelessWidget {
  const ProductThumbnail({super.key, required this.icon, this.size = 56});

  final String icon;
  final double size;

  static const Map<String, IconData> _icons = {
    'headphones': Icons.headphones_rounded,
    'keyboard': Icons.keyboard_alt_rounded,
    'hub': Icons.usb_rounded,
    'laptop': Icons.laptop_mac_rounded,
    'mouse': Icons.mouse_rounded,
    'mat': Icons.crop_landscape_rounded,
    'monitor': Icons.desktop_windows_rounded,
    'camera': Icons.videocam_rounded,
  };

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: scheme.secondaryContainer,
        borderRadius: BorderRadius.circular(size * 0.25),
      ),
      child: Icon(
        _icons[icon] ?? Icons.inventory_2_rounded,
        size: size * 0.5,
        color: scheme.onSecondaryContainer,
      ),
    );
  }
}
