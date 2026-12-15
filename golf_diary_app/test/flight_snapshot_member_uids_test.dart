import 'package:flutter_test/flutter_test.dart';
import 'package:golf_diary_app/models/flight_session.dart';

FlightPlayerScore _player(String id) => FlightPlayerScore(
      playerId: id,
      displayName: id,
      roundId: 'r',
      holeGross: const [4],
      updatedAtMs: 1,
    );

void main() {
  test('toMap writes member_uids matching players for Firestore rules', () {
    final flight = FlightSnapshot(
      flightId: 'f1',
      hostUid: 'host',
      courseName: 'X',
      format: 'gross',
      players: [_player('host'), _player('b')],
    );
    final map = flight.toMap();
    expect(map['member_uids'], ['host', 'b']);
    final back = FlightSnapshot.fromMap(Map<String, dynamic>.from(map));
    expect(back.players.map((p) => p.playerId), ['host', 'b']);
  });
}
