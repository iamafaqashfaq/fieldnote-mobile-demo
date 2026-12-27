import 'package:web/web.dart' as web;
import 'store.dart';

class DeviceStore implements JsonStore {
  String _key(String key) => 'fieldnote.demo.$key';
  @override
  Future<String?> read(String key) async =>
      web.window.localStorage.getItem(_key(key));
  @override
  Future<void> write(String key, String value) async {
    web.window.localStorage.setItem(_key(key), value);
  }
}
