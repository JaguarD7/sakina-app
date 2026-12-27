import 'package:flutter_test/flutter_test.dart';
import 'package:sakina/data/repositories/athkar_repository.dart';

void main() {
  test('all 6 Athkar categories are populated with authentic references', () {
    expect(AthkarRepository.categories.length, 6);
    for (final cat in AthkarRepository.categories) {
      final items = AthkarRepository.itemsForCategory(cat.id);
      expect(items, isNotEmpty, reason: 'Category ${cat.id} must have items');
      for (final item in items) {
        expect(item.arabicText.trim(), isNotEmpty);
        expect(item.reference.trim(), isNotEmpty,
            reason: 'Every dhikr (${item.id}) must cite an authentic source');
        expect(item.targetCount, greaterThan(0));
      }
    }
  });

  test('morning and evening Athkar have rich verified collections', () {
    expect(AthkarRepository.itemsForCategory('morning').length, greaterThanOrEqualTo(14));
    expect(AthkarRepository.itemsForCategory('evening').length, greaterThanOrEqualTo(14));
    expect(AthkarRepository.itemsForCategory('after_prayer').length, greaterThanOrEqualTo(8));
    expect(AthkarRepository.itemsForCategory('sleep_wake').length, greaterThanOrEqualTo(8));
    expect(AthkarRepository.itemsForCategory('quran_duas').length, greaterThanOrEqualTo(10));
    expect(AthkarRepository.itemsForCategory('prophetic_duas').length, greaterThanOrEqualTo(10));
  });
}
