// Saves characters in the browser's localStorage. Nothing leaves the device.
// The JSON shape matches the iOS app's characters.json, so files can move between them.
import { normalizeCharacter, newCharacter, ATTRIBUTES } from "./rules.js";
import { EXAMPLES } from "./examples.js";

const KEY = "hwfwm.characters.v1";
const BACKUP_KEY = "hwfwm.characters.backup";

/** Normalizes, and gives an old save of a built-in example (e.g. Tim E. Less) its new stats. */
export function migrateCharacter(raw) {
  const c = normalizeCharacter(raw);
  const isLegacy = Object.keys(raw?.stats ?? {}).some((k) => !ATTRIBUTES.includes(k));
  const example = isLegacy && EXAMPLES.find((e) => e.name === c.name);
  if (example) {
    const fresh = example.make();
    c.stats = fresh.stats;
    c.essences.forEach((e, i) => { e.linkedAttribute = fresh.essences[i].linkedAttribute; });
    c.confluence.linkedAttribute = fresh.confluence.linkedAttribute;
  }
  return c;
}

export class Store {
  constructor(storage = globalThis.localStorage) {
    this.storage = storage;
    this.characters = [];
    this.listeners = new Set();
    this.timer = null;
    this.load();
  }

  load() {
    const raw = this.storage.getItem(KEY);
    if (raw == null) {
      // First launch: start empty so each player creates their own character.
      // Examples can still be added from the + menu.
      this.characters = [];
      return;
    }
    try {
      const data = JSON.parse(raw);
      if (!Array.isArray(data)) throw new Error("not an array");
      this.characters = data.map(migrateCharacter);
    } catch (err) {
      // Keep the unreadable data so a later save can't silently destroy it.
      this.storage.setItem(BACKUP_KEY, raw);
      console.error("Store: failed to read saved data, backed up to", BACKUP_KEY, err);
      this.characters = [];
    }
  }

  save() {
    clearTimeout(this.timer);
    this.timer = null;
    try {
      this.storage.setItem(KEY, JSON.stringify(this.characters));
    } catch (err) {
      console.error("Store: failed to save", err);
    }
  }

  /** Debounced save, for typing. */
  changed() {
    clearTimeout(this.timer);
    this.timer = setTimeout(() => this.save(), 300);
    for (const fn of this.listeners) fn();
  }

  get(id) {
    return this.characters.find((c) => c.id === id);
  }

  add(character = newCharacter()) {
    this.characters.push(character);
    this.save();
    return character;
  }

  remove(id) {
    this.characters = this.characters.filter((c) => c.id !== id);
    this.save();
  }

  exportJSON(ids = null) {
    const list = ids ? this.characters.filter((c) => ids.includes(c.id)) : this.characters;
    return JSON.stringify(list, null, 2);
  }

  /** Adds characters from an export (one character or a list). Returns how many were added. */
  importJSON(text) {
    let data = JSON.parse(text);
    if (!Array.isArray(data)) data = [data];
    const existing = new Set(this.characters.map((c) => c.id));
    const added = data.map(migrateCharacter).map((c) => {
      // Importing the same file twice gives copies instead of clashing ids.
      if (existing.has(c.id)) c.id = newCharacter().id;
      existing.add(c.id);
      return c;
    });
    this.characters.push(...added);
    this.save();
    return added.length;
  }
}
