import 'package:flutter/material.dart';
import 'package:hive_ce_flutter/hive_flutter.dart';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_analytics/firebase_analytics.dart';

import 'api_service.dart';
import 'local_database.dart';
import 'meal.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp();
  await Hive.initFlutter();
  await Hive.openBox("meals");
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorSchemeSeed: Colors.teal,
        scaffoldBackgroundColor: const Color(0xFFF8F9FA),
      ),
      home: const HomeScreen(),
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
  String currentFilter = "wszystkie";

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

        // Pobranie danych z API
        await FirebaseAnalytics.instance.logEvent(name: "fetch_seafood_data");

      } catch (e) {
        if (LocalDatabase.isEmpty()) throw e;
      }
    }
    return LocalDatabase.getMeals();
  }

  void manualRefresh() {
    setState(() {
      mealsFuture = loadData(forceRefresh: true);
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Text("Dane odświeżone ręcznie"),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: const Color(0xFFF8F9FA),
        elevation: 0,
        toolbarHeight: 260,
        title: Text(
          "theMealApp",
          style: TextStyle(
            fontWeight: FontWeight.w900,
            fontSize: 40,
            height: 1,
            letterSpacing: 1,
            color: Colors.teal.shade900.withOpacity(0.15),
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: manualRefresh,
          ),
          IconButton(
            icon: const Icon(Icons.person_outline),
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (context) => const ProfileScreen()),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.settings),
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (context) => const SettingsScreen()),
            ),
          )
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.only(left: 16.0, top: 8.0, bottom: 16.0),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.start,
              children: [
                ChoiceChip(
                  label: const Text("Wszystkie"),
                  selected: currentFilter == "wszystkie",
                  onSelected: (selected) => setState(() => currentFilter = "wszystkie"),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                  showCheckmark: false,
                ),
                const SizedBox(width: 8),
                ChoiceChip(
                  label: const Text("Ulubione"),
                  selected: currentFilter == "ulubione",
                  onSelected: (selected) => setState(() => currentFilter = "ulubione"),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                  showCheckmark: false,
                ),
              ],
            ),
          ),
          Expanded(
            child: FutureBuilder<List<Meal>>(
              future: mealsFuture,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (snapshot.hasError) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.error_outline, size: 48, color: Colors.redAccent),
                        const SizedBox(height: 16),
                        Text("Błąd: ${snapshot.error}", style: const TextStyle(color: Colors.grey)),
                      ],
                    ),
                  );
                }

                final meals = snapshot.data ?? [];
                final filteredMeals = currentFilter == "ulubione"
                    ? meals.where((m) => m.isFavorite).toList()
                    : meals;

                if (filteredMeals.isEmpty) {
                  return const Center(
                    child: Text("Brak dań do wyświetlenia.", style: TextStyle(fontSize: 16, color: Colors.grey)),
                  );
                }

                return ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  itemCount: filteredMeals.length,
                  itemBuilder: (context, index) {
                    final meal = filteredMeals[index];
                    return Dismissible(
                      key: ValueKey(meal.id),
                      direction: DismissDirection.endToStart,
                      background: Container(
                        alignment: Alignment.centerRight,
                        padding: const EdgeInsets.only(right: 20),
                        margin: const EdgeInsets.symmetric(vertical: 6),
                        decoration: BoxDecoration(
                          color: Colors.redAccent,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(Icons.delete, color: Colors.white),
                      ),
                      onDismissed: (direction) async {
                        meal.isFavorite = false;
                        await LocalDatabase.updateMeal(meal);

                        //  Usunięcie z ulubionych gestem swipe
                        await FirebaseAnalytics.instance.logEvent(
                          name: "toggle_favorite",
                          parameters: {"action": "removed_by_swipe", "meal_name": meal.name},
                        );

                        setState(() { mealsFuture = loadData(); });
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text("Usunięto z ulubionych"),
                            behavior: SnackBarBehavior.floating,
                          ),
                        );
                      },
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 6.0),
                        child: Container(
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(12),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withOpacity(0.03),
                                blurRadius: 8,
                                offset: const Offset(0, 2),
                              ),
                            ],
                          ),
                          child: ListTile(
                            contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                            leading: ClipRRect(
                              borderRadius: BorderRadius.circular(8),
                              child: Image.network(
                                meal.thumbUrl,
                                width: 50,
                                height: 50,
                                fit: BoxFit.cover,
                              ),
                            ),
                            title: Text(
                              meal.name,
                              style: const TextStyle(
                                fontWeight: FontWeight.w500,
                                fontSize: 16,
                                color: Color(0xFF212529),
                              ),
                            ),
                            trailing: IconButton(
                              icon: Icon(
                                meal.isFavorite ? Icons.star : Icons.star_border,
                                color: meal.isFavorite ? Colors.amber : Colors.grey.shade400,
                              ),
                              onPressed: () async {
                                meal.isFavorite = !meal.isFavorite;
                                await LocalDatabase.updateMeal(meal);

                                // Zdarzenie Firebase: Kliknięcie gwiazdki na liście
                                await FirebaseAnalytics.instance.logEvent(
                                  name: "toggle_favorite",
                                  parameters: {"action": meal.isFavorite ? "added" : "removed", "meal_name": meal.name},
                                );

                                setState(() { mealsFuture = loadData(); });
                              },
                            ),
                            onTap: () async {
                              await Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (context) => MealDetailScreen(meal: meal),
                                ),
                              );
                              setState(() { mealsFuture = loadData(); });
                            },
                          ),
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

class MealDetailScreen extends StatefulWidget {
  final Meal meal;
  const MealDetailScreen({super.key, required this.meal});

  @override
  State<MealDetailScreen> createState() => _MealDetailScreenState();
}

class _MealDetailScreenState extends State<MealDetailScreen> {
  late Future<Map<String, dynamic>> detailsFuture;

  @override
  void initState() {
    super.initState();
    detailsFuture = ApiService.fetchMealDetails(widget.meal.id);

    // Wejście w widok szczegółów dania
    FirebaseAnalytics.instance.logEvent(
      name: "view_meal",
      parameters: {"meal_id": widget.meal.id, "meal_name": widget.meal.name},
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FA),
      appBar: AppBar(
        backgroundColor: const Color(0xFFF8F9FA),
        elevation: 0,
        title: const Text(
          "Przepis",
          style: TextStyle(fontWeight: FontWeight.w600, fontSize: 18),
        ),
        centerTitle: true,
      ),
      body: FutureBuilder<Map<String, dynamic>>(
        future: detailsFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return const Center(child: Text("Błąd pobierania danych", style: TextStyle(color: Colors.red)));
          }

          final details = snapshot.data!;
          return SingleChildScrollView(
            child: Padding(
              padding: const EdgeInsets.all(24.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 200,
                      height: 200,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(24),
                        border: Border.all(color: Colors.grey.shade200, width: 2),
                      ),
                      padding: const EdgeInsets.all(12),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(16),
                        child: Image.network(
                          widget.meal.thumbUrl,
                          fit: BoxFit.cover,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 32),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.02),
                          blurRadius: 10,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: Text(
                                widget.meal.name,
                                style: const TextStyle(
                                  fontSize: 24,
                                  fontWeight: FontWeight.bold,
                                  color: Color(0xFF212529),
                                  height: 1.2,
                                ),
                              ),
                            ),
                            const SizedBox(width: 16),
                            IconButton(
                              style: IconButton.styleFrom(
                                backgroundColor: Colors.teal.shade50,
                                padding: const EdgeInsets.all(12),
                              ),
                              icon: Icon(
                                widget.meal.isFavorite ? Icons.star : Icons.star_border,
                                color: widget.meal.isFavorite ? Colors.amber : Colors.teal,
                                size: 24,
                              ),
                              onPressed: () async {
                                widget.meal.isFavorite = !widget.meal.isFavorite;
                                await LocalDatabase.updateMeal(widget.meal);

                                // Ustawienie ulubionego na ekranie detali
                                await FirebaseAnalytics.instance.logEvent(
                                  name: "toggle_favorite",
                                  parameters: {"action": widget.meal.isFavorite ? "added" : "removed", "meal_name": widget.meal.name},
                                );

                                setState(() {});
                              },
                            ),
                          ],
                        ),
                        const SizedBox(height: 24),
                        const Text(
                          "Instrukcje przygotowania",
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                            color: Colors.teal,
                            letterSpacing: 0.5,
                          ),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          details["strInstructions"] ?? "Brak instrukcji.",
                          style: const TextStyle(
                            fontSize: 15,
                            height: 1.7,
                            color: Color(0xFF495057),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Ustawienia")),
      body: Center(
        child: ElevatedButton.icon(
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.redAccent,
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            elevation: 0,
          ),
          icon: const Icon(Icons.delete_forever),
          label: const Text("Wyczyść lokalną bazę danych"),
          onPressed: () {
            showDialog(
              context: context,
              builder: (context) {
                return AlertDialog(
                  title: const Text("Potwierdzenie"),
                  content: const Text("Czy na pewno chcesz usunąć wszystkie zapisane przepisy i ulubione?"),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(context),
                      child: const Text("Anuluj", style: TextStyle(color: Colors.grey)),
                    ),
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.redAccent,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                      ),
                      onPressed: () async {
                        await LocalDatabase.clearDatabase();
                        Navigator.pop(context);
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text("Baza wyczyszczona")),
                        );
                      },
                      child: const Text("Usuń"),
                    ),
                  ],
                );
              },
            );
          },
        ),
      ),
    );
  }
}

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FA),
      appBar: AppBar(
        backgroundColor: const Color(0xFFF8F9FA),
        elevation: 0,
        title: const Text(
          "Profil Autora",
          style: TextStyle(fontWeight: FontWeight.w600, fontSize: 18, color: Color(0xFF212529)),
        ),
        centerTitle: true,
      ),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: Colors.teal.shade200, width: 2),
              ),
              child: CircleAvatar(
                radius: 50,
                backgroundColor: Colors.teal.shade50,
                child: const Icon(Icons.person, size: 50, color: Colors.teal),
              ),
            ),
            const SizedBox(height: 24),
            const Text(
              "Maciej Węglarz",
              style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Color(0xFF212529)),
            ),
            const SizedBox(height: 8),
            const Text(
              "Uniwersytet Komisji Edukacji Narodowej w Krakowie",
              style: TextStyle(fontSize: 16, color: Colors.teal),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 4),
            const Text(
              "Informatyka - Projekt Zaliczeniowy",
              style: TextStyle(fontSize: 14, color: Colors.grey),
            ),
          ],
        ),
      ),
    );
  }
}