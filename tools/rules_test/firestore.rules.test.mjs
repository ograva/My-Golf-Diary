// Firestore rules tests for caddy channels and flights (MGDV-6-015 hardening).
// Run: cd tools/rules_test && npm test
import { readFileSync } from 'node:fs';
import { after, before, beforeEach, describe, it } from 'node:test';
import {
  assertFails,
  assertSucceeds,
  initializeTestEnvironment,
} from '@firebase/rules-unit-testing';
import {
  collection, doc, getDoc, getDocs, setDoc, updateDoc,
} from 'firebase/firestore';

let env;
const db = (uid) => (uid ? env.authenticatedContext(uid) : env.unauthenticatedContext()).firestore();
const seed = (path, data) => env.withSecurityRulesDisabled((ctx) => setDoc(doc(ctx.firestore(), path), data));

before(async () => {
  env = await initializeTestEnvironment({
    projectId: 'demo-golf-diary',
    firestore: { rules: readFileSync(new URL('../../firestore.rules', import.meta.url), 'utf8') },
  });
});
after(() => env.cleanup());
beforeEach(() => env.clearFirestore());

const channel = (over = {}) => ({
  channel_id: 'ch1', request_token: 'ch1', golfer_uid: 'golfer', round_id: 'r1',
  course_name: 'X', status: 'pending', expires_at_ms: Date.now() + 3_600_000,
  created_at_ms: 1, updated_at_ms: 1, ...over,
});
const event = { updated_at_ms: 5, hole: 1 };

describe('caddy_round_channels', () => {
  it('signed-in user can get a channel by id but not list', async () => {
    await seed('caddy_round_channels/ch1', channel());
    await assertSucceeds(getDoc(doc(db('caddy'), 'caddy_round_channels/ch1')));
    await assertFails(getDocs(collection(db('caddy'), 'caddy_round_channels')));
    await assertFails(getDoc(doc(db(null), 'caddy_round_channels/ch1')));
  });

  it('golfer creates own pending channel only', async () => {
    await assertSucceeds(setDoc(doc(db('golfer'), 'caddy_round_channels/ch1'), channel()));
    await assertFails(setDoc(doc(db('other'), 'caddy_round_channels/ch2'), channel({ channel_id: 'ch2' })));
  });

  it('caddy redeems once, unexpired', async () => {
    await seed('caddy_round_channels/ch1', channel());
    await assertSucceeds(updateDoc(doc(db('caddy'), 'caddy_round_channels/ch1'), { status: 'active', caddy_uid: 'caddy' }));
    await assertFails(updateDoc(doc(db('thief'), 'caddy_round_channels/ch1'), { status: 'active', caddy_uid: 'thief' }));
  });

  it('expired channel cannot be redeemed', async () => {
    await seed('caddy_round_channels/ch1', channel({ expires_at_ms: Date.now() - 1000 }));
    await assertFails(updateDoc(doc(db('caddy'), 'caddy_round_channels/ch1'), { status: 'active', caddy_uid: 'caddy' }));
  });

  it('golfer cannot reassign the caddy', async () => {
    await seed('caddy_round_channels/ch1', channel({ status: 'active', caddy_uid: 'caddy' }));
    await assertSucceeds(updateDoc(doc(db('golfer'), 'caddy_round_channels/ch1'), { status: 'closed' }));
    await assertFails(updateDoc(doc(db('golfer'), 'caddy_round_channels/ch1'), { caddy_uid: 'friend' }));
  });

  it('events are limited to golfer and bound caddy', async () => {
    await seed('caddy_round_channels/ch1', channel({ status: 'active', caddy_uid: 'caddy' }));
    await assertSucceeds(setDoc(doc(db('caddy'), 'caddy_round_channels/ch1/events/e1'), event));
    await assertSucceeds(setDoc(doc(db('golfer'), 'caddy_round_channels/ch1/events/e2'), event));
    await assertSucceeds(getDocs(collection(db('golfer'), 'caddy_round_channels/ch1/events')));
    await assertFails(setDoc(doc(db('other'), 'caddy_round_channels/ch1/events/e3'), event));
    await assertFails(getDocs(collection(db('other'), 'caddy_round_channels/ch1/events')));
  });
});

const player = (id) => ({ player_id: id, display_name: id, round_id: 'r', hole_gross: [] });
const flight = (ids, over = {}) => ({
  flight_id: 'f1', host_uid: 'host', course_name: 'X', scoring_format: 'gross', status: 'open',
  players: ids.map(player), member_uids: ids, ...over,
});

describe('flights', () => {
  it('get by id, no listing', async () => {
    await seed('flights/f1', flight(['host']));
    await assertSucceeds(getDoc(doc(db('stranger'), 'flights/f1')));
    await assertFails(getDocs(collection(db('stranger'), 'flights')));
  });

  it('host creates with only themselves', async () => {
    await assertSucceeds(setDoc(doc(db('host'), 'flights/f1'), flight(['host'])));
    await assertFails(setDoc(doc(db('x'), 'flights/f2'), flight(['host'], { flight_id: 'f2' })));
  });

  it('joiner adds only themselves, up to four', async () => {
    await seed('flights/f1', flight(['host']));
    await assertSucceeds(setDoc(doc(db('b'), 'flights/f1'), flight(['host', 'b'])));
    await assertFails(setDoc(doc(db('c'), 'flights/f1'), flight(['host', 'b', 'c', 'd'])));
    await assertFails(setDoc(doc(db('c'), 'flights/f1'), flight(['b', 'c'])));
  });

  it('members update scores; strangers cannot', async () => {
    await seed('flights/f1', flight(['host', 'b']));
    await assertSucceeds(setDoc(doc(db('b'), 'flights/f1'), flight(['host', 'b'], { status: 'done' })));
    await assertFails(setDoc(doc(db('host'), 'flights/f1'), flight(['host', 'b'], { host_uid: 'b' })));
    await assertFails(updateDoc(doc(db('stranger'), 'flights/f1'), { status: 'hacked' }));
  });

  it('flight is capped at four players', async () => {
    await seed('flights/f1', flight(['host', 'b', 'c', 'd']));
    await assertFails(setDoc(doc(db('e'), 'flights/f1'), flight(['host', 'b', 'c', 'd', 'e'])));
  });
});
