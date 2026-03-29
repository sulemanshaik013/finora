import '../models/category.dart';

abstract interface class CategoryRepository {
  Future<List<Category>> getAll();
  Future<Category?> getById(int id);
  Future<void> saveOverride(String merchantName, int categoryId);
  Future<int?> getOverrideCategoryId(String merchantName);
  Future<void> deleteAll();
  Future<Map<String, int>> getAllOverrides();
  Future<void> seed();
}
