import 'package:isar/isar.dart';
import 'package:path_provider/path_provider.dart';
import '../../domain/models/transaction.dart';
import '../../domain/models/category.dart';
import '../../domain/models/budget.dart';
import '../../domain/models/account.dart';
import '../../domain/models/category_override.dart';

class IsarDatabase {
  static Isar? _instance;

  static Future<Isar> getInstance() async {
    if (_instance != null) return _instance!;

    final dir = await getApplicationDocumentsDirectory();
    _instance = await Isar.open(
      [
        TransactionSchema,
        CategorySchema,
        BudgetSchema,
        AccountSchema,
        CategoryOverrideSchema,
      ],
      directory: dir.path,
    );

    return _instance!;
  }
}
