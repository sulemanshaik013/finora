import 'package:flutter/material.dart';
import '../../domain/models/category.dart';

class CategoryConstants {
  static final List<Category> seedCategories = [
    Category(
      id: 1,
      name: 'Food',
      colorHex: '#FF6B6B',
      iconCodepoint: Icons.restaurant.codePoint,
      isSystem: true,
    ),
    Category(
      id: 2,
      name: 'Transport',
      colorHex: '#4ECDC4',
      iconCodepoint: Icons.directions_car.codePoint,
      isSystem: true,
    ),
    Category(
      id: 3,
      name: 'Rent',
      colorHex: '#45B7D1',
      iconCodepoint: Icons.home.codePoint,
      isSystem: true,
    ),
    Category(
      id: 4,
      name: 'Entertainment',
      colorHex: '#96CEB4',
      iconCodepoint: Icons.movie.codePoint,
      isSystem: true,
    ),
    Category(
      id: 5,
      name: 'Subscriptions',
      colorHex: '#FFEAA7',
      iconCodepoint: Icons.refresh.codePoint,
      isSystem: true,
    ),
    Category(
      id: 6,
      name: 'Shopping',
      colorHex: '#DDA0DD',
      iconCodepoint: Icons.shopping_bag.codePoint,
      isSystem: true,
    ),
    Category(
      id: 7,
      name: 'Health',
      colorHex: '#98D8C8',
      iconCodepoint: Icons.favorite.codePoint,
      isSystem: true,
    ),
    Category(
      id: 8,
      name: 'Other',
      colorHex: '#B0BEC5',
      iconCodepoint: Icons.grid_view.codePoint,
      isSystem: true,
    ),
  ];

  static const int otherCategoryId = 8;
}
