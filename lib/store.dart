/// Atomic replacement of a JSON string per key; no personal data is stored.
abstract interface class JsonStore {
  Future<String?> read(String key);
  Future<void> write(String key, String value);
}

class MemoryStore implements JsonStore {
  final Map<String, String> data = {};
  @override
  Future<String?> read(String key) async => data[key];
  @override
  Future<void> write(String key, String value) async {
    data[key] = value;
  }
}
