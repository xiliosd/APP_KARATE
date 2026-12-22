import 'package:flutter/material.dart';

/// A small circle in the belt's colour. Decorative: the grade's name already
/// says which belt it is.
class BeltSwatch extends StatelessWidget {
  const BeltSwatch({super.key, required this.beltColor});

  /// `#RRGGBB`; anything else is drawn grey instead of failing.
  final String beltColor;

  static const double _size = 24;

  Color get _color {
    final hex = beltColor.startsWith('#') ? beltColor.substring(1) : beltColor;
    final value = hex.length == 6 ? int.tryParse(hex, radix: 16) : null;
    return value == null ? Colors.grey : Color(0xFF000000 | value);
  }

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: Container(
        width: _size,
        height: _size,
        decoration: BoxDecoration(
          color: _color,
          shape: BoxShape.circle,
          border: Border.all(color: Theme.of(context).colorScheme.outline),
        ),
      ),
    );
  }
}
