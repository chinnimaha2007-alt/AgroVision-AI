import 'package:flutter_test/flutter_test.dart';
import 'package:hive_flutter/hive_flutter.dart';

void main() {
  test('Hive dependency is available for offline storage', () {
    expect(Hive, isNotNull);
  });
}
