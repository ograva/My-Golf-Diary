/// Named Firestore database created for this app. Not the `(default)` database.
const String kFirestoreDatabaseId = 'my-golf-diary';

/// Order matters: `golf_rounds` pulls before `round_scores`, so a pulled hole
/// row finds the real round instead of creating a newer placeholder.
const List<String> kSyncTables = [
  'clubs',
  'shots',
  'golf_rounds',
  'round_scores',
  'range_drills',
  'practice_drills',
  ...kSwingDiarySyncTables,
];

/// Local primary key per synced table. Firestore documents always carry `id`.
String syncKeyColumn(String table) =>
    table == 'golf_rounds' ? 'round_id' : 'id';

/// Device-only columns: never uploaded, and kept when a remote row is pulled.
/// Attestation files live under `attestations/{roundId}/` on this device.
const Map<String, List<String>> kLocalOnlySyncColumns = {
  'golf_rounds': [
    'attest_signature_path',
    'attest_selfie_path',
    'attest_combined_path',
    'attest_payload_path',
    'attest_pdf_path',
    'flight_id',
  ],
};

/// Swing diary thread, replies, context notes, and the compiled range
/// sessions they cite. `diary_settings` stays local.
const List<String> kSwingDiarySyncTables = [
  'range_sessions',
  'diary_context_notes',
  'swing_diary_messages',
  'range_evaluations',
];
