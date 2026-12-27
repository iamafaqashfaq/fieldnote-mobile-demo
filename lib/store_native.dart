import 'package:flutter/services.dart';
import 'store.dart';

class DeviceStore implements JsonStore {
  static const channel = MethodChannel('dev.fieldnote.demo/storage');
  @override
  Future<String?> read(String key) =>
      channel.invokeMethod<String>('read', {'key': key});
  @override
  Future<void> write(String key, String value) =>
      channel.invokeMethod<void>('write', {'key': key, 'value': value});
}
