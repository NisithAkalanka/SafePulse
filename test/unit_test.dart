//Student ID: IT23601888
// Evidence for Testing Tool Usage - SafePulse Project

import 'package:flutter_test/flutter_test.dart';

String getShortName(String fullName) {
  if (fullName.trim().isEmpty) return 'User';
  return fullName.trim().split(' ').first;
}

void main() {
  group('SafePulse Logic Unit Tests', () {
    test('Should return only the first name from a full name', () {
      final result = getShortName("Nisith Akalanka");
      expect(result, "Nisith");
    });

    test('Should return "User" if the input name is empty', () {
      final result = getShortName("");
      expect(result, "User");
    });

    test('Should handle names with leading or trailing spaces', () {
      final result = getShortName("  Amal Perera  ");
      expect(result, "Amal");
    });
  });
}
