import 'package:isar/isar.dart';
import 'package:flutter/material.dart';
import '../../domain/models/category.dart';
import '../../domain/models/category_override.dart';
import '../../domain/repositories/category_repository.dart';

class IsarCategoryRepository implements CategoryRepository {
  final Isar _isar;

  IsarCategoryRepository(this._isar);

  @override
  Future<List<Category>> getAll() async {
    return _isar.categorys.where().findAll();
  }

  @override
  Future<Category?> getById(int id) async {
    return _isar.categorys.get(id);
  }

  @override
  Future<void> saveOverride(String merchantName, int categoryId) async {
    final existing = await _isar.categoryOverrides.where().merchantNameEqualTo(merchantName).findFirst();
    final overrideStr = CategoryOverride(
      merchantName: merchantName,
      categoryId: categoryId,
    );
    if (existing != null) {
      overrideStr.id = existing.id;
    }
    await _isar.writeTxn(() async {
      await _isar.categoryOverrides.put(overrideStr);
    });
  }

  @override
  Future<int?> getOverrideCategoryId(String merchantName) async {
    final overrideStr = await _isar.categoryOverrides.where().merchantNameEqualTo(merchantName).findFirst();
    return overrideStr?.categoryId;
  }

  @override
  Future<void> deleteAll() async {
    await _isar.writeTxn(() => _isar.categoryOverrides.clear());
  }

  @override
  Future<Map<String, int>> getAllOverrides() async {
    final overrides = await _isar.categoryOverrides.where().findAll();
    return {for (var o in overrides) o.merchantName: o.categoryId};
  }

  @override
  Future<void> seed() async {
    final existing = await _isar.categorys.count();
    if (existing > 0) return;

    final List<Category> defaultCategories = [
      Category(id: 1, name: 'Food & Dining', iconCodepoint: Icons.restaurant.codePoint, colorHex: '#FF7043'),
      Category(id: 2, name: 'Transport', iconCodepoint: Icons.directions_car.codePoint, colorHex: '#42A5F5'),
      Category(id: 3, name: 'Housing & Rent', iconCodepoint: Icons.home.codePoint, colorHex: '#66BB6A'),
      Category(id: 4, name: 'Entertainment', iconCodepoint: Icons.movie.codePoint, colorHex: '#AB47BC'),
      Category(id: 5, name: 'Subscriptions', iconCodepoint: Icons.subscriptions.codePoint, colorHex: '#FFCA28'),
      Category(id: 6, name: 'Shopping', iconCodepoint: Icons.shopping_bag.codePoint, colorHex: '#26A69A'),
      Category(id: 7, name: 'Health', iconCodepoint: Icons.medical_services.codePoint, colorHex: '#EF5350'),
      Category(id: 8, name: 'Other', iconCodepoint: Icons.grid_view.codePoint, colorHex: '#B0BEC5', isSystem: true),
    ];

    await _isar.writeTxn(() async {
      await _isar.categorys.putAll(defaultCategories);
    });
  }
}
