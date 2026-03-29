import 'package:flutter/material.dart';
import 'package:isar/isar.dart';

part 'category.g.dart';

@collection
class Category {
  Id id; // Manual ID for seeding (1-8)

  final String name;
  final int iconCodepoint;
  final String colorHex;
  final bool isSystem;

  Category({
    required this.id,
    required this.name,
    required this.iconCodepoint,
    required this.colorHex,
    this.isSystem = false,
  });

  @ignore
  Color get color {
    final hexCode = colorHex.replaceAll('#', '');
    return Color(int.parse('FF$hexCode', radix: 16));
  }

}
