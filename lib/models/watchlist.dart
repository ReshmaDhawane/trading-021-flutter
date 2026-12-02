class Watchlist {
  Watchlist({required this.id, required this.name, List<String>? symbols})
      : symbols = symbols ?? <String>[];

  final String id;
  String name;

  /// Ordered list of symbols. Order is user-controlled (drag to reorder).
  final List<String> symbols;

  Map<String, dynamic> toJson() => {'id': id, 'name': name, 'symbols': symbols};

  factory Watchlist.fromJson(Map<String, dynamic> j) => Watchlist(
        id: j['id'] as String,
        name: j['name'] as String,
        symbols: (j['symbols'] as List).cast<String>().toList(),
      );
}
