import 'package:flutter/material.dart';
import 'package:hive_ce_flutter/hive_flutter.dart';

import 'api_service.dart';
import 'local_database.dart';
import 'meal.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Hive.initFlutter();
  await Hive.openBox("meals");
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});
  @override
  Widget build(BuildContext context) {
    return const MaterialApp(
      home: HomeScreen(),
    );
  }
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  late Future<List<Meal>> mealsFuture;
  String currentFilter = "wszystkie"; // Obsługa filtrowania

  @override
  void initState() {
    super.initState();
    mealsFuture = loadData();
  }

  Future<List<Meal>> loadData({bool forceRefresh = false}) async {
    if (LocalDatabase.isEmpty() || forceRefresh) {
      try {
        final apiMeals = await ApiService.fetchSeafood();
        await LocalDatabase.saveMeals(apiMeals);
        // Firebase event na pobranie danych
      } catch (e) {
        if (LocalDatabase.isEmpty()) throw e;
      }
    }
    return LocalDatabase.getMeals();
  }

  // Manualne odświeżanie
  void manualRefresh() {
    setState(() {
      mealsFuture = loadData(forceRefresh: true);
    });
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text("Dane odświeżone ręcznie")),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("TheMealDB"),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: manualRefresh,
          ),
          IconButton(
            icon: const Icon(Icons.settings),
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (context) => const SettingsScreen()), // Użycie Navigator.push
            ),
          )
        ],
      ),
      body: Column(
        children: [
          // Zmiana filtrów (Wszystkie / Ulubione)
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              TextButton(
                onPressed: () => setState(() => currentFilter = "wszystkie"),
                child: const Text("Wszystkie"),
              ),
              TextButton(
                onPressed: () => setState(() => currentFilter = "ulubione"),
                child: const Text("Ulubione"),
              ),
            ],
          ),
          Expanded(
            child: FutureBuilder<List<Meal>>(
              future: mealsFuture,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator()); // Obsługa ładowania
                }
                if (snapshot.hasError) {
                  return Center(child: Text("Błąd: ${snapshot.error}")); // Obsługa błędów
                }

                final meals = snapshot.data ?? [];
                final filteredMeals = currentFilter == "ulubione"
                    ? meals.where((m) => m.isFavorite).toList() // Logika filtrowania
                    : meals;

                return ListView.builder(
                  itemCount: filteredMeals.length,
                  itemBuilder: (context, index) {
                    final meal = filteredMeals[index];
                    return Dismissible(
                      key: ValueKey(meal.id),
                      direction: DismissDirection.endToStart,
                      onDismissed: (direction) async {
                        // Usuwanie z ulubionych gestem swipe [cite: 253]
                        meal.isFavorite = false;
                        await LocalDatabase.updateMeal(meal);
                        setState(() {
                          mealsFuture = loadData();
                        });
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text("Usunięto z ulubionych")),
                        );
                      },
                      child: Card(
                        child: ListTile(
                          title: Text(meal.name),
                          trailing: Icon(
                            meal.isFavorite ? Icons.star : Icons.star_border,
                          ),
                          onTap: () async {
                            // Przejście do szczegółów dania
                            await Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) => MealDetailScreen(meal: meal),
                              ),
                            );
                            setState(() { mealsFuture = loadData(); }); // Odświeżenie po powrocie
                          },
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}