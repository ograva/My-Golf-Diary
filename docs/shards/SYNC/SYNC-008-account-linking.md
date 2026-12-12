# SHARD-SYNC-008: Link anonymous data

| Field | Value |
| :--- | :--- |
| **Shard ID** | SYNC-008 |
| **Module** | SYNC — Cloud sync |
| **Story Ref** | SYNC-008 |
| **Priority** | High |
| **Status** | Completed |
| **Complexity** | L |
| **Depends On** | SYNC-003, SYNC-005, SYNC-006 |

## Description

When this install is anonymous and already has a diary, Google or email sign-in should `linkWithCredential` so `users/{uid}` stays put. That link attempt is in `AccountAuthController`. If the credential is already in use, the login sheet opens the conflict dialog (`account_link_conflict_dialog.dart`): **Upload this device, then download** (`resolveLinkConflictUploadFirst` → `CloudSyncService.uploadLocalThenDownload`), **Download and sync**, **Replace this device with the account** (second confirm, `replaceLocalWithRemote`), and Cancel. Cancel does not sign the player into the other account. Legacy `users/local_user` is still not migrated.

## Acceptance Criteria

- [x] Anonymous Google or email sign-in calls `linkWithCredential` before creating a second user.
- [x] `credential-already-in-use` and `email-already-in-use` on that link return the conflict marker (`isAccountLinkConflict`).
- [x] The conflict dialog offers **Upload this device, then download** (push local rows, then LWW pull) and **Replace this device with the account** (pull only, second confirm before local rows are removed).
- [x] Cancel closes the dialog. Neither copy is discarded by opening the dialog. `users/local_user` is not migrated.

## Test coverage

- [x] **Unit/widget:** `test/sync_account_shards_test.dart` group `SYNC-008` covers the conflict marker; `test/account_link_conflict_test.dart` covers the dialog choices. The dialog key `account-conflict-upload-first` is only built after a live Firebase link failure, so the suite does not tap it.
- [ ] **Integration (follow-up, not blocking):** Anonymous install with a local club, then sign-in to an email that already exists: Cancel leaves the anonymous session; Upload then Download round-trips the club.
- [x] **Keys:** `account-conflict-upload-first` on the upload action in `account_login_sheet.dart`. Replace uses `account-conflict-replace-local`, then `account-conflict-replace-confirm` / `account-conflict-replace-cancel`; Download and sync uses `account-conflict-download-sync`; Cancel `account-conflict-cancel`. Eunice: add these to `Wireframe_Settings.md`.

## Dev notes

- `golf_diary_app/lib/services/account_auth_controller.dart` (`signInWithGoogle`, `signInWithEmail`, `resolveLinkConflictUploadFirst`, `isAccountLinkConflict`)
- `golf_diary_app/lib/widgets/account_login_sheet.dart` (`_showLinkConflictDialog`)
- Do not drop local SQLite on Cancel or on a failed link.
- Architecture §6 linking. No silent data loss (PRD SYNC-008).
