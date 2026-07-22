class Favorite {
  final List<String> announces;
  final List<String> markets;

  Favorite({required this.announces, required this.markets});

  Map<String, dynamic> toMap() {
    return {'announces': announces, 'markets': markets};
  }

  factory Favorite.fromMap(Map<String, dynamic> map) {
    return Favorite(
      announces: (map['announces'] is List)
          ? (map['announces'] as List).whereType<String>().toList()
          : [],
      markets: (map['markets'] is List)
          ? (map['markets'] as List).whereType<String>().toList()
          : [],
    );
  }
}
