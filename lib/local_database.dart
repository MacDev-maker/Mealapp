import 'package:hive_ce/hive.dart';
import 'meal.dart';

class LocalDatabase {
  static Box get _box => Hive.box("meals");

  static List<Meal> getMeals() {
    return _box.values.map((item) {
      return Meal.fromMap(Map<String, dynamic>.from(item));
    }).toList();
  }

  static Future<void> saveMeals(List<Meal> meals) async {
    for (final meal in meals) {
      if (!_box.containsKey(meal.id)) {
        await _box.put(meal.id, meal.toMap());
      }
    }
  }

  static Future<void> updateMeal(Meal meal) async {
    await _box.put(meal.id, meal.toMap());
  }

  static Future<void> clearDatabase() async {
    await _box.clear();
  }

  static bool isEmpty() => _box.isEmpty;
}