// All game rules. Pure functions, no DOM. Mirrors HWFWMSheet/Model (Swift).

export const ATTRIBUTES = ["power", "speed", "spirit", "recovery"];
export const ATTRIBUTE_NAMES = { power: "Power", speed: "Speed", spirit: "Spirit", recovery: "Recovery" };
export const ATTRIBUTE_SHORT = { power: "PWR", speed: "SPD", spirit: "SPI", recovery: "REC" };
export const DICE = [8, 10, 12, 20];
export const MAX_HP = 5;
export const ESSENCE_COUNT = 3;
export const ABILITY_COUNT = 5;
export const MAX_EXPLOSIONS = 100;

export const DAMAGE_KINDS = {
  regular: { hpLoss: 1, label: "Regular (-1)" },
  ability: { hpLoss: 2, label: "Ability (-2)" },
};

export const uuid = () =>
  globalThis.crypto?.randomUUID?.() ??
  "xxxxxxxx-xxxx-4xxx-yxxx-xxxxxxxxxxxx".replace(/[xy]/g, (c) => {
    const r = (Math.random() * 16) | 0;
    return (c === "x" ? r : (r & 0x3) | 0x8).toString(16);
  });

export const short = (a) => ATTRIBUTE_SHORT[a] ?? String(a).toUpperCase();
export const signed = (n) => (n >= 0 ? `+${n}` : `${n}`);
export const dieAverage = (sides) => (sides + 1) / 2;

/** Standard D&D modifier: floor((score - 10) / 2). */
export const modifierFor = (score) => Math.floor((score - 10) / 2);

// ---------- model factories ----------

export const newAbility = (o = {}) => ({ id: uuid(), name: "", details: "", dice: "", isHeal: false, ...o });

export const newEssence = (o = {}) => ({
  id: uuid(),
  name: "",
  linkedAttribute: "power",
  abilities: Array.from({ length: ABILITY_COUNT }, () => newAbility()),
  ...o,
});

export const newCharacter = (o = {}) => ({
  id: uuid(),
  name: "New Character",
  rank: "Iron",
  notes: "",
  stats: Object.fromEntries(ATTRIBUTES.map((a) => [a, { die: 8, score: 10 }])),
  hp: MAX_HP,
  inCombat: false,
  essences: Array.from({ length: ESSENCE_COUNT }, () => newEssence()),
  confluence: newEssence(),
  ...o,
});

/** Fills in anything missing so older or hand-edited data can't break the UI. */
export function normalizeCharacter(raw) {
  const base = newCharacter();
  const c = { ...base, ...(raw && typeof raw === "object" ? raw : {}) };
  c.id = typeof c.id === "string" && c.id ? c.id : uuid();
  for (const k of ["name", "rank", "notes"]) c[k] = typeof c[k] === "string" ? c[k] : base[k];
  const stats = {};
  for (const a of ATTRIBUTES) {
    const s = c.stats?.[a] ?? {};
    stats[a] = {
      die: DICE.includes(s.die) ? s.die : 8,
      score: Number.isFinite(s.score) ? Math.min(30, Math.max(1, Math.round(s.score))) : 10,
    };
  }
  c.stats = stats;
  c.hp = Number.isFinite(c.hp) ? Math.min(MAX_HP, Math.max(0, Math.round(c.hp))) : MAX_HP;
  c.inCombat = !!c.inCombat;
  const essences = Array.isArray(c.essences) ? c.essences : [];
  c.essences = Array.from({ length: ESSENCE_COUNT }, (_, i) => normalizeEssence(essences[i]));
  c.confluence = normalizeEssence(c.confluence);
  return c;
}

function normalizeEssence(raw) {
  const e = { ...newEssence(), ...(raw && typeof raw === "object" ? raw : {}) };
  e.id = typeof e.id === "string" && e.id ? e.id : uuid();
  e.name = typeof e.name === "string" ? e.name : "";
  if (!ATTRIBUTES.includes(e.linkedAttribute)) e.linkedAttribute = "power";
  const abilities = Array.isArray(e.abilities) ? e.abilities : [];
  e.abilities = Array.from({ length: ABILITY_COUNT }, (_, i) => {
    const a = { ...newAbility(), ...(abilities[i] && typeof abilities[i] === "object" ? abilities[i] : {}) };
    for (const k of ["name", "details", "dice"]) a[k] = typeof a[k] === "string" ? a[k] : "";
    a.isHeal = !!a.isHeal;
    if (typeof a.id !== "string" || !a.id) a.id = uuid();
    return a;
  });
  return e;
}

export const stat = (character, attribute) => character.stats[attribute] ?? { die: 8, score: 10 };
export const modifier = (character, attribute) => modifierFor(stat(character, attribute).score);

/** e.g. "PWR d8 +2" */
export const statSummary = (character, attribute) =>
  `${short(attribute)} d${stat(character, attribute).die} ${signed(modifier(character, attribute))}`;

export function takeDamage(character, amount) {
  character.hp = Math.max(0, character.hp - amount);
}
export function heal(character, amount) {
  character.hp = Math.min(MAX_HP, character.hp + amount);
}

// ---------- dice expressions ----------

/** Parses "2d6+1", "d20", "1d8-1". Returns {count, sides, modifier} or null. */
export function parseDice(text) {
  const s = String(text ?? "").toLowerCase().replace(/\s+/g, "");
  const m = /^(\d*)d(\d+)([+-]\d+)?$/.exec(s);
  if (!m) return null;
  const count = m[1] === "" ? 1 : parseInt(m[1], 10);
  const sides = parseInt(m[2], 10);
  const mod = m[3] ? parseInt(m[3], 10) : 0;
  if (count < 1 || count > 100 || sides < 2 || sides > 1000) return null;
  return { count, sides, modifier: mod };
}

export const diceToString = (e) => `${e.count}d${e.sides}${e.modifier ? signed(e.modifier) : ""}`;

// ---------- rolling ----------

/** Returns 1..sides. Swap for scripted rolls in tests. */
export const systemRoll = (sides) => {
  if (globalThis.crypto?.getRandomValues) {
    const buf = new Uint32Array(1);
    const limit = Math.floor(0x100000000 / sides) * sides;
    do globalThis.crypto.getRandomValues(buf); while (buf[0] >= limit);
    return (buf[0] % sides) + 1;
  }
  return Math.floor(Math.random() * sides) + 1;
};

/** Rolls a die; every max result is rolled again and added. */
export function explode(sides, roll = systemRoll) {
  const chain = [];
  do {
    const v = roll(sides);
    chain.push(v);
    if (v < sides) break;
  } while (chain.length < MAX_EXPLOSIONS);
  return chain;
}

/** If the die's average plus the modifier meets the DC, the check passes without rolling. */
export const isAutoPass = (st, dc) => dieAverage(st.die) + modifierFor(st.score) >= dc;

export const rollTotal = (r) => r.chain.reduce((a, b) => a + b, 0) + r.modifier;
export const isSuccess = (r) => r.outcome === "pass" || r.outcome === "autoPass";

/** A stat check: exploding stat die + stat modifier, optionally against a DC (null = none). */
export function check(label, attribute, st, dc, roll = systemRoll) {
  const base = {
    id: uuid(), label, attribute, die: st.die, modifier: modifierFor(st.score), dc,
    chain: [], outcome: "noDC", extraDice: null, extraRolls: [], extraTotal: null,
    isHeal: false, note: null, date: Date.now(),
  };
  if (dc != null && isAutoPass(st, dc)) return { ...base, outcome: "autoPass" };
  const chain = explode(st.die, roll);
  const r = { ...base, chain };
  if (dc != null) r.outcome = rollTotal(r) >= dc ? "pass" : "fail";
  return r;
}

/** Rolls a plain (non-exploding) dice expression. */
export function rollExpression(e, roll = systemRoll) {
  const rolls = Array.from({ length: e.count }, () => roll(e.sides));
  return { rolls, total: rolls.reduce((a, b) => a + b, 0) + e.modifier };
}

/** An essence/confluence ability: check with the linked stat, plus the ability's extra dice. */
export function abilityRoll(ability, essence, character, dc, roll = systemRoll) {
  const r = check(ability.name || "Ability", essence.linkedAttribute,
    stat(character, essence.linkedAttribute), dc, roll);
  const e = parseDice(ability.dice);
  if (e) {
    const rolled = rollExpression(e, roll);
    r.extraDice = diceToString(e);
    r.extraRolls = rolled.rolls;
    r.extraTotal = rolled.total;
  }
  r.isHeal = ability.isHeal;
  return r;
}

/** Roll against damage. Failing costs 1 HP (regular) or 2 HP (ability). Mutates character. */
export function damageCheck(character, attribute, dc, kind, roll = systemRoll) {
  const r = check("Damage check", attribute, stat(character, attribute), dc, roll);
  if (isSuccess(r)) {
    r.note = "Resisted - no damage";
  } else {
    const before = character.hp;
    takeDamage(character, DAMAGE_KINDS[kind].hpLoss);
    r.note = `Lost ${before - character.hp} HP`;
  }
  return r;
}

/** One out-of-combat recovery roll. Each pass restores 1 HP. Mutates character. */
export function recoveryRoll(character, attribute, dc, roll = systemRoll) {
  const r = check("Recovery", attribute, stat(character, attribute), dc, roll);
  if (isSuccess(r)) {
    heal(character, 1);
    r.note = "Recovered 1 HP";
  } else {
    r.note = "Recovery ended";
  }
  return r;
}

/** Recovery continues while out of combat, below max HP, and the last roll passed. */
export function canKeepRecovering(character, last) {
  if (character.inCombat || character.hp >= MAX_HP) return false;
  return last ? isSuccess(last) : true;
}

// ---------- ability text ----------

const isTypeTag = (t) => t.length <= 60 && !t.includes("\n") && /\p{L}/u.test(t) && t === t.toUpperCase();

/** Splits "TYPE\n\nDescription\n\nProposed rules: ..." into {type, description, rules}. */
export function parseDetails(text) {
  let paragraphs = String(text ?? "").split("\n\n").map((p) => p.trim()).filter(Boolean);
  let type = null;
  if (paragraphs.length > 1 && isTypeTag(paragraphs[0])) type = paragraphs.shift();
  const desc = [], rules = [];
  for (const p of paragraphs) {
    const m = /^(proposed rules:|rules:)/i.exec(p);
    if (m) rules.push(p.slice(m[0].length).trim());
    else desc.push(p);
  }
  return { type, description: desc.join("\n\n"), rules: rules.length ? rules.join("\n\n") : null };
}

/** Segment label: essence name without "(Type)", e.g. "Gun (Power)" -> "Gun". */
export function shortEssenceName(essence, fallback) {
  const base = (essence.name.split("(")[0] ?? "").trim();
  return base || fallback;
}

/** Human-readable breakdown of a roll result. */
export function rollBreakdown(r) {
  const base = `${short(r.attribute)} d${r.die}`;
  const mod = signed(r.modifier);
  if (r.outcome === "autoPass" && r.dc != null) {
    return `${base}: avg ${dieAverage(r.die)} ${mod} meets DC ${r.dc} - automatic pass`;
  }
  const chainText = r.chain.join(" + ");
  let text = r.chain.length > 1
    ? `${base}: (${chainText}) exploded! ${mod} = ${rollTotal(r)}`
    : `${base}: ${chainText} ${mod} = ${rollTotal(r)}`;
  if (r.dc != null) text += ` vs DC ${r.dc}`;
  return text;
}

export function extraLine(r) {
  if (r.extraDice == null || r.extraTotal == null) return null;
  return `${r.isHeal ? "Heal" : "Effect"} ${r.extraDice}: [${r.extraRolls.join(", ")}] = ${r.extraTotal}`;
}
