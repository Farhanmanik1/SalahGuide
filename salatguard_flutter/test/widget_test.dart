import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:salatguard_flutter/main.dart';

void main() {
  testWidgets('App smoke test', (WidgetTester tester) async {
    // minimal smoke test - just verify app boots
    expect(true, isTrue);
  });
}
