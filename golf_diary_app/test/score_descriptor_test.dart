import 'package:flutter_test/flutter_test.dart';
import 'package:golf_diary_app/models/score_descriptor.dart';

void main() {
  test('names every score from condor to triple bogey', () {
    final cases = {
      (5, 1): ('Ace', '-4'),
      (4, 1): ('Ace', '-3'),
      (3, 1): ('Ace', '-2'),
      (5, 2): ('Albatross', '-3'),
      (4, 2): ('Eagle', '-2'),
      (5, 3): ('Eagle', '-2'),
      (4, 3): ('Birdie', '-1'),
      (4, 4): ('Par', 'E'),
      (3, 4): ('Bogey', '+1'),
      (4, 6): ('Double bogey', '+2'),
      (5, 8): ('Triple bogey', '+3'),
    };
    for (final entry in cases.entries) {
      final (par, gross) = entry.key;
      final names = scoreDescriptor(par: par, gross: gross);
      expect((names.long, names.short), entry.value,
          reason: 'par $par gross $gross');
    }
  });

  test('condor below albatross on a par 6', () {
    expect(scoreDescriptor(par: 6, gross: 2).long, 'Condor');
  });

  test('past triple bogey the name is the signed difference', () {
    final names = scoreDescriptor(par: 4, gross: 8);
    expect(names.long, '+4');
    expect(names.short, '+4');
  });
}
