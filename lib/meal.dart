class Meal {
  final String id;
  final String name;
  final String thumbUrl;
  bool isFavorite;

  Meal({
    required this.id,
    required this.name,
    required this.thumbUrl,
    this.isFavorite = false,
  });

  Map<String, dynamic> toMap() {
    return {
      "id": id,
      "name": name,
      "thumbUrl": thumbUrl,
      "isFavorite": isFavorite,
    };
  }

  factory Meal.fromMap(Map map) {
    return Meal(
      id: map["id"],
      name: map["name"],
      thumbUrl: map["thumbUrl"],
      isFavorite: map["isFavorite"] ?? false,
    );
  }
}