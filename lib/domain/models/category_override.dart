import 'package:isar/isar.dart';

part 'category_override.g.dart';

@collection
class CategoryOverride {
  Id id = Isar.autoIncrement;

  @Index(unique: true)
  final String merchantName;

  final int categoryId;

  CategoryOverride({
    required this.merchantName,
    required this.categoryId,
  });
}
