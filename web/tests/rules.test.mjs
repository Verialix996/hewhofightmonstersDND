// Run with: node --test web/tests
// Ports of the iOS unit tests, so both versions follow the same rules.
import { test } from "node:test";
import assert from "node:assert/strict";
import * as R from "../js/rules.js";
import { timELess } from "../js/examples.js";
import { Store } from "../js/store.js";

/** Returns scripted values in order; returns 1 once exhausted. */
const scripted = (values) => () => (values.length ? values.shift() : 1);

class MemoryStorage {
  constructor() { this.data = new Map(); }
  getItem(k) { return this.data.has(k) ? this.data.get(k) : null; }
  setItem(k, v) { this.data.set(k, String(v)); }
}

// ---------- ability details ----------

test("parses example ability format", () => {
  const p = R.parseDetails("ACTIVE / CONJURATION\n\nManifest firearms.\n\nProposed rules: One action.");
  assert.deepEqual(p, { type: "ACTIVE / CONJURATION", description: "Manifest firearms.", rules: "One action." });
});

test("free-form text is description", () => {
  assert.deepEqual(R.parseDetails("Deals fire damage to one target."),
    { type: null, description: "Deals fire damage to one target.", rules: null });
});

test("single all-caps line is not a type", () => {
  assert.deepEqual(R.parseDetails("FIREBALL"), { type: null, description: "FIREBALL", rules: null });
  assert.deepEqual(R.parseDetails(""), { type: null, description: "", rules: null });
});

test("every example ability has type, description and rules", () => {
  const c = timELess();
  for (const a of [...c.essences, c.confluence].flatMap((e) => e.abilities)) {
    const p = R.parseDetails(a.details);
    assert.ok(p.type, a.name);
    assert.ok(p.description, a.name);
    assert.ok(p.rules, a.name);
  }
});

// ---------- dice ----------

test("parses valid dice expressions", () => {
  assert.deepEqual(R.parseDice("d20"), { count: 1, sides: 20, modifier: 0 });
  assert.deepEqual(R.parseDice("2d6+1"), { count: 2, sides: 6, modifier: 1 });
  assert.deepEqual(R.parseDice("1d8-1"), { count: 1, sides: 8, modifier: -1 });
  assert.deepEqual(R.parseDice(" 3D4 + 2 "), { count: 3, sides: 4, modifier: 2 });
});

test("rejects invalid dice expressions", () => {
  for (const t of ["", "abc", "2d", "d", "0d6", "2d6+", "2d1", "-1d6", "2d6+1+2", "2x6"]) {
    assert.equal(R.parseDice(t), null, t);
  }
});

test("dice description", () => {
  assert.equal(R.diceToString({ count: 2, sides: 6, modifier: 1 }), "2d6+1");
  assert.equal(R.diceToString({ count: 1, sides: 8, modifier: -1 }), "1d8-1");
  assert.equal(R.diceToString({ count: 1, sides: 20, modifier: 0 }), "1d20");
});

test("modifier table", () => {
  const expected = { 1: -5, 8: -1, 9: -1, 10: 0, 11: 0, 12: 1, 18: 4, 20: 5 };
  for (const [score, mod] of Object.entries(expected)) assert.equal(R.modifierFor(Number(score)), mod, score);
});

test("die averages", () => {
  assert.deepEqual(R.DICE.map(R.dieAverage), [4.5, 5.5, 6.5, 10.5]);
});

test("rollExpression uses injected roller", () => {
  assert.deepEqual(R.rollExpression({ count: 2, sides: 6, modifier: 1 }, scripted([4, 2])), { rolls: [4, 2], total: 7 });
});

test("system roll stays in range", () => {
  for (let i = 0; i < 500; i++) {
    const v = R.systemRoll(6);
    assert.ok(v >= 1 && v <= 6);
  }
});

// ---------- persistence ----------

test("new character has fixed slots", () => {
  const c = R.newCharacter();
  assert.equal(c.essences.length, 3);
  assert.ok(c.essences.every((e) => e.abilities.length === 5));
  assert.equal(c.confluence.abilities.length, 5);
  assert.equal(Object.keys(c.stats).length, 4);
  assert.equal(c.hp, 5);
});

test("store saves and reloads", () => {
  const storage = new MemoryStorage();
  const store = new Store(storage);
  store.characters = [];
  store.add().name = "Farrah";
  store.save();
  const reloaded = new Store(storage);
  assert.deepEqual(reloaded.characters.map((c) => c.name), ["Farrah"]);
});

test("first launch seeds example, but not after deleting it", () => {
  const storage = new MemoryStorage();
  const store = new Store(storage);
  assert.deepEqual(store.characters.map((c) => c.name), ["Tim E. Less"]);
  store.remove(store.characters[0].id);
  assert.equal(new Store(storage).characters.length, 0);
});

test("unreadable data is backed up, not overwritten", () => {
  const storage = new MemoryStorage();
  storage.setItem("hwfwm.characters.v1", "{broken");
  const store = new Store(storage);
  assert.equal(store.characters.length, 0);
  assert.equal(storage.getItem("hwfwm.characters.backup"), "{broken");
});

test("export/import round trip gives copies with new ids", () => {
  const store = new Store(new MemoryStorage());
  const json = store.exportJSON();
  assert.equal(store.importJSON(json), 1);
  assert.equal(store.characters.length, 2);
  assert.notEqual(store.characters[0].id, store.characters[1].id);
  assert.deepEqual({ ...store.characters[1], id: 0 }, { ...store.characters[0], id: 0 });
});

test("imports the iOS app's characters.json format", () => {
  const ios = JSON.stringify([{
    id: "6F1C3A0E-0000-4000-8000-000000000001", name: "Jason", rank: "Iron", notes: "", hp: 3, inCombat: false,
    stats: { spirit: { die: 12, score: 18 }, str: { die: 20, score: 30 } },
    essences: [{ id: "A", name: "Dark", linkedAttribute: "speed",
      abilities: [{ id: "B", name: "Cloak of Night", details: "Shadow form", dice: "2d6", isHeal: false }] }],
    confluence: { id: "C", name: "Doom", linkedAttribute: "str" /* legacy attribute */, abilities: [] },
  }]);
  const store = new Store(new MemoryStorage());
  store.characters = [];
  store.importJSON(ios);
  const c = store.characters[0];
  assert.equal(c.name, "Jason");
  assert.equal(c.hp, 3);
  assert.deepEqual(c.stats.spirit, { die: 12, score: 18 });
  assert.deepEqual(c.stats.power, { die: 8, score: 10 }); // missing stats get defaults
  assert.deepEqual(Object.keys(c.stats), R.ATTRIBUTES); // legacy D&D stats are dropped
  assert.equal(c.essences[0].linkedAttribute, "speed");
  assert.equal(c.confluence.linkedAttribute, "power"); // legacy linked attribute falls back
  assert.equal(c.essences.length, 3);
  assert.equal(c.essences[0].abilities[0].name, "Cloak of Night");
  assert.equal(c.essences[0].abilities.length, 5);
  assert.equal(c.confluence.abilities.length, 5);
});

test("Tim E. Less matches the sheet", () => {
  const tim = timELess();
  assert.equal(tim.rank, "Diamond");
  assert.deepEqual(R.ATTRIBUTES.map((a) => tim.stats[a].score), [17, 15, 17, 17]);
  assert.deepEqual(tim.essences.map((e) => e.linkedAttribute), ["power", "speed", "recovery"]);
  assert.equal(tim.confluence.linkedAttribute, "spirit");
  assert.deepEqual(tim.essences.map((e) => R.statSummary(tim, e.linkedAttribute)), ["PWR d12 +3", "SPD d10 +2", "REC d8 +3"]);
  assert.equal(R.statSummary(tim, tim.confluence.linkedAttribute), "SPI d20 +3");
  const all = [...tim.essences, tim.confluence].flatMap((e) => e.abilities);
  assert.ok(all.length === 20 && all.every((a) => a.name));
  assert.deepEqual(new Set(all.filter((a) => a.isHeal).map((a) => a.name)), new Set(["Temporal Rewind", "Divide the Wound"]));
  assert.ok(tim.notes.startsWith("The Man Outside Time"));
  assert.ok(!tim.notes.includes("\\"));
});

// ---------- roll engine ----------

test("explodes on max and sums chain", () => {
  assert.deepEqual(R.explode(6, scripted([6, 6, 2])), [6, 6, 2]);
  assert.deepEqual(R.explode(8, scripted([7])), [7]);
  assert.equal(R.explode(4, () => 4).length, R.MAX_EXPLOSIONS);
});

test("auto pass when average meets DC", () => {
  const st = { die: 8, score: 12 }; // 4.5 + 1 = 5.5
  assert.ok(R.isAutoPass(st, 5));
  assert.ok(!R.isAutoPass(st, 6));
  const r = R.check("x", "power", st, 5, () => assert.fail("auto-pass must not roll"));
  assert.equal(r.outcome, "autoPass");
  assert.deepEqual(r.chain, []);
});

test("check rolls and adds modifier", () => {
  const st = { die: 8, score: 12 };
  const fail = R.check("x", "power", st, 6, scripted([3]));
  assert.equal(R.rollTotal(fail), 4);
  assert.equal(fail.outcome, "fail");
  const pass = R.check("x", "power", st, 6, scripted([8, 2]));
  assert.deepEqual(pass.chain, [8, 2]);
  assert.equal(R.rollTotal(pass), 11);
  assert.equal(pass.outcome, "pass");
  const noDC = R.check("x", "speed", { die: 8, score: 8 }, null, scripted([5]));
  assert.equal(R.rollTotal(noDC), 4);
  assert.equal(noDC.outcome, "noDC");
});

test("ability roll uses linked stat and extra dice", () => {
  const c = R.newCharacter();
  c.stats.spirit = { die: 10, score: 16 };
  const e = R.newEssence({ linkedAttribute: "spirit" });
  const r = R.abilityRoll(R.newAbility({ name: "Mend", dice: "1d4+1", isHeal: true }), e, c, null, scripted([7, 3]));
  assert.equal(r.attribute, "spirit");
  assert.equal(R.rollTotal(r), 10);
  assert.deepEqual(r.extraRolls, [3]);
  assert.equal(r.extraTotal, 4);
  assert.ok(r.isHeal);
});

test("damage check costs 1 or 2 HP, never below zero, nothing on pass", () => {
  const c = R.newCharacter();
  R.damageCheck(c, "recovery", 10, "regular", scripted([2]));
  assert.equal(c.hp, 4);
  R.damageCheck(c, "recovery", 10, "ability", scripted([2]));
  assert.equal(c.hp, 2);
  const pass = R.damageCheck(c, "recovery", 5, "ability", scripted([5]));
  assert.equal(pass.outcome, "pass");
  assert.equal(c.hp, 2);
  c.hp = 1;
  R.damageCheck(c, "recovery", 20, "ability", scripted([1]));
  assert.equal(c.hp, 0);
});

test("recovery heals one per pass until full, stops on failure and in combat", () => {
  const c = R.newCharacter({ hp: 3 });
  let last = null;
  assert.ok(R.canKeepRecovering(c, last));
  last = R.recoveryRoll(c, "recovery", 5, scripted([5]));
  assert.equal(c.hp, 4);
  assert.ok(R.canKeepRecovering(c, last));
  last = R.recoveryRoll(c, "recovery", 5, scripted([5]));
  assert.equal(c.hp, 5);
  assert.ok(!R.canKeepRecovering(c, last));

  const d = R.newCharacter({ hp: 2 });
  last = R.recoveryRoll(d, "recovery", 10, scripted([1]));
  assert.equal(d.hp, 2);
  assert.ok(!R.canKeepRecovering(d, last));
  d.inCombat = true;
  assert.ok(!R.canKeepRecovering(d, null));
});

test("heal is clamped to max", () => {
  const c = R.newCharacter({ hp: 4 });
  R.heal(c, 3);
  assert.equal(c.hp, R.MAX_HP);
});

test("roll breakdown text", () => {
  const st = { die: 8, score: 12 };
  assert.equal(R.rollBreakdown(R.check("x", "power", st, 6, scripted([8, 2]))), "PWR d8: (8 + 2) exploded! +1 = 11 vs DC 6");
  assert.equal(R.rollBreakdown(R.check("x", "power", st, 5)), "PWR d8: avg 4.5 +1 meets DC 5 - automatic pass");
});

test("an old save of Tim E. Less gets the new stats", () => {
  const old = timELess();
  old.stats = { str: { die: 8, score: 13 }, dex: { die: 12, score: 17 } };
  old.essences.forEach((e) => { e.linkedAttribute = "dex"; });
  old.confluence.linkedAttribute = "int";
  old.hp = 2;
  const storage = new MemoryStorage();
  storage.setItem("hwfwm.characters.v1", JSON.stringify([old]));
  const tim = new Store(storage).characters[0];
  assert.deepEqual(tim.stats, timELess().stats);
  assert.deepEqual(tim.essences.map((e) => e.linkedAttribute), ["power", "speed", "recovery"]);
  assert.equal(tim.confluence.linkedAttribute, "spirit");
  assert.equal(tim.hp, 2); // everything else is kept
});
