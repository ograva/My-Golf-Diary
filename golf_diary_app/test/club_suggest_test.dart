import 'package:flutter_test/flutter_test.dart';
import 'package:golf_diary_app/models/golf_models.dart';
import 'package:golf_diary_app/on_course/club_suggest.dart';

Club club(String id, String category, [double avg = 0]) =>
    Club(id: id, name: id, category: category, avgDistance: avg);

void main() {
  final bag = [
    club('driver', 'wood', 240),
    club('3w', 'wood', 215),
    club('5h', 'hybrid', 190),
    club('7i', 'iron', 150),
    club('pw', 'wedge', 110),
    club('putter', 'putter', 10),
  ];

  test('bag average wins over the range median', () {
    final c = club('6i', 'iron', 160);
    expect(suggestYards(c, [140, 150, 170]), 160);
  });

  test('range median is used when there is no bag average', () {
    expect(suggestYards(club('6i', 'iron'), [140, 0, 170, 150]), 150);
    expect(suggestYards(club('6i', 'iron'), [140, 170]), 155);
  });

  test('clubs with neither are left out', () {
    final known =
        suggestibleClubs([...bag, club('4i', 'iron')], {'4i': const []});
    expect(known.map((e) => e.club.id), isNot(contains('4i')));
    expect(known.map((e) => e.club.id), isNot(contains('putter')));
    expect(known.first.club.id, 'driver');
  });

  test('par 3 picks the shortest club that reaches', () {
    expect(suggestTeeClub(distanceYards: 150, par: 3, clubs: bag)!.id, '7i');
    expect(suggestTeeClub(distanceYards: 195, par: 3, clubs: bag)!.id, '5h');
    expect(suggestTeeClub(distanceYards: 112, par: 3, clubs: bag)!.id, 'pw');
  });

  test('long par 4 and par 5 take the driver', () {
    expect(
        suggestTeeClub(distanceYards: 520, par: 5, clubs: bag)!.id, 'driver');
    expect(
        suggestTeeClub(distanceYards: 380, par: 4, clubs: bag)!.id, 'driver');
  });

  test('short par 4 can suggest less than driver', () {
    expect(suggestTeeClub(distanceYards: 210, par: 4, clubs: bag)!.id, '3w');
  });

  test('range data stands in for a missing bag average', () {
    final clubs = [club('driver', 'wood'), club('7i', 'iron')];
    expect(
        suggestTeeClub(distanceYards: 150, par: 3, clubs: clubs, trends: {
          '7i': [148, 152]
        })!
            .id,
        '7i');
  });

  test('no distances gives no suggestion', () {
    expect(
        suggestTeeClub(
            distanceYards: 380, par: 4, clubs: [club('driver', 'wood')]),
        isNull);
    expect(suggestTeeClub(distanceYards: 380, par: 4, clubs: const []), isNull);
  });
}
