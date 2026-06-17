import 'dart:convert';
import 'package:http/http.dart' as http;
import 'meal.dart';

class ApiService {
  static const String baseUrl = "https://www.themealdb.com/api/json/v1/1";
  // Lista dan
  static Future<List<Meal>> fetchSeafood() async {
    final response = await http.get(Uri.parse("$baseUrl/filter.php?c=Seafood"));
    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      final List meals = data["meals"];
      return meals.map((m) => Meal(
        id: m["idMeal"],
        name: m["strMeal"],
        thumbUrl: m["strMealThumb"],
      )).toList();
    } else {
      throw Exception("Błąd pobierania danych");
    }
  }

  // Szczegóły dania
  static Future<Map<String, dynamic>> fetchMealDetails(String id) async {
    final response = await http.get(Uri.parse("$baseUrl/lookup.php?i=$id"));
    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      return data["meals"][0];
    } else {
      throw Exception("Błąd pobierania szczegółów");
    }
  }
}