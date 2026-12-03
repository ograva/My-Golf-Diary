/// Name and signed difference for a finished hole, e.g. ("Bogey", "+1").
///
/// [long] is the golf name when one exists; past triple bogey it falls back
/// to the signed difference, so [long] and [short] match.
({String long, String short}) scoreDescriptor({
  required int par,
  required int gross,
}) {
  final diff = gross - par;
  final short = diff == 0 ? 'E' : (diff > 0 ? '+$diff' : '$diff');
  if (gross == 1) return (long: 'Ace', short: short);
  final long = switch (diff) {
    <= -4 => 'Condor',
    -3 => 'Albatross',
    -2 => 'Eagle',
    -1 => 'Birdie',
    0 => 'Par',
    1 => 'Bogey',
    2 => 'Double bogey',
    3 => 'Triple bogey',
    _ => short,
  };
  return (long: long, short: short);
}
