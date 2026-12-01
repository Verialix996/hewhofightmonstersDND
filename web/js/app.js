import * as R from "./rules.js";
import { Store } from "./store.js";
import { EXAMPLES } from "./examples.js";

const store = new Store();
const app = document.getElementById("app");
const modal = document.getElementById("modal");
const HISTORY_LIMIT = 20;

/** Per-session UI state (not saved, same as the iOS app). */
/** editing: the sheet's Edit mode. openInEdit: a just-created character to open in Edit mode. */
const ui = { charId: null, tab: "sheet", useDC: false, dc: 10, history: new Map(), editing: false, openInEdit: null };
/** What the modal is showing, or null. */
let m = null;

// ---------- helpers ----------

const esc = (s) =>
  String(s ?? "").replace(/[&<>"']/g, (c) => ({ "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" })[c]);

const svg = (body, cls = "icon") =>
  `<svg class="${cls}" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true">${body}</svg>`;
const I = {
  dice: svg('<rect x="3" y="3" width="18" height="18" rx="3"/><circle cx="8" cy="8" r="1.2" fill="currentColor"/><circle cx="16" cy="16" r="1.2" fill="currentColor"/><circle cx="16" cy="8" r="1.2" fill="currentColor"/><circle cx="8" cy="16" r="1.2" fill="currentColor"/><circle cx="12" cy="12" r="1.2" fill="currentColor"/>'),
  heart: svg('<path d="M12 21s-7.5-4.6-9.5-9.3C1 8 3.4 4.5 7 4.5c2 0 3.6 1.1 5 3 1.4-1.9 3-3 5-3 3.6 0 6 3.5 4.5 7.2C19.5 16.4 12 21 12 21z" fill="currentColor"/>', "icon heart full"),
  heartEmpty: svg('<path d="M12 21s-7.5-4.6-9.5-9.3C1 8 3.4 4.5 7 4.5c2 0 3.6 1.1 5 3 1.4-1.9 3-3 5-3 3.6 0 6 3.5 4.5 7.2C19.5 16.4 12 21 12 21z"/>', "icon heart empty"),
  cross: svg('<path d="M9 3h6v6h6v6h-6v6H9v-6H3V9h6z" fill="currentColor" stroke="none"/>', "icon heal"),
  shield: svg('<path d="M12 3l8 3v6c0 5-3.5 8-8 9-4.5-1-8-4-8-9V6z"/><path d="M12 3v18"/>'),
  bed: svg('<path d="M3 19V6M3 14h18v5M21 14v-2a3 3 0 0 0-3-3h-7v5"/><circle cx="7" cy="11" r="2"/>'),
  chevron: svg('<path d="M9 6l6 6-6 6"/>', "icon chevron"),
  back: svg('<path d="M15 5l-7 7 7 7"/>'),
  plus: svg('<path d="M12 5v14M5 12h14"/>'),
  trash: svg('<path d="M4 7h16M10 11v6M14 11v6M6 7l1 13h10l1-13M9 7V4h6v3"/>'),
  download: svg('<path d="M12 4v11M7 10l5 5 5-5M5 20h14"/>'),
  upload: svg('<path d="M12 16V5M7 10l5-5 5 5M5 20h14"/>'),
};

function getPath(obj, path) {
  return path.split(".").reduce((o, k) => (o == null ? o : o[k]), obj);
}
function setPath(obj, path, value) {
  const keys = path.split(".");
  const last = keys.pop();
  const target = keys.reduce((o, k) => o[k], obj);
  target[last] = value;
}

const current = () => store.get(ui.charId);
const essenceAt = (c, key) => (key === "c" ? c.confluence : c.essences[Number(key)]);
const essencePlaceholder = (key) => (key === "c" ? "Confluence" : `Essence ${Number(key) + 1}`);
const essenceLabel = (e, key) => e.name || essencePlaceholder(key);
const activeDC = () => (ui.useDC ? ui.dc : null);

function rootFor(name) {
  if (name === "ui") return ui;
  if (name === "modal") return m;
  if (name === "ability") {
    const c = store.get(m.charId);
    return essenceAt(c, m.essKey).abilities[m.index];
  }
  return current();
}

function history(id) {
  if (!ui.history.has(id)) ui.history.set(id, []);
  return ui.history.get(id);
}
function addToHistory(id, result) {
  const h = history(id);
  h.unshift(result);
  h.length = Math.min(h.length, HISTORY_LIMIT);
}

// ---------- small components ----------

function hpBar(hp, small = false) {
  const hearts = Array.from({ length: R.MAX_HP }, (_, i) => (i < hp ? I.heart : I.heartEmpty)).join("");
  return `<div class="hp ${small ? "small" : ""}" role="img" aria-label="Health ${hp} of ${R.MAX_HP}">${hearts}<span class="hp-text">${hp}/${R.MAX_HP}</span></div>`;
}

function stepper({ root = "char", path, min, max, label = "", value, suffix = "", disabled = false }) {
  const v = value ?? getPath(rootFor(root), path);
  const d = disabled ? "disabled" : "";
  return `<div class="stepper-row">
    ${label ? `<span class="label">${label}</span>` : ""}
    <span class="stepper-value">${esc(v)}${suffix}</span>
    <div class="stepper">
      <button type="button" data-action="step" data-root="${root}" data-path="${path}" data-delta="-1" data-min="${min}" data-max="${max}" aria-label="Decrease" ${v <= min || disabled ? "disabled" : ""}>−</button>
      <button type="button" data-action="step" data-root="${root}" data-path="${path}" data-delta="1" data-min="${min}" data-max="${max}" aria-label="Increase" ${v >= max || disabled ? "disabled" : ""}>+</button>
    </div>
  </div>`;
}

function toggle({ root = "char", path, label, disabled = false }) {
  const on = !!getPath(rootFor(root), path);
  return `<label class="row toggle-row"><span>${label}</span>
    <input type="checkbox" class="switch" data-root="${root}" data-bind="${path}" data-type="bool" ${on ? "checked" : ""} ${disabled ? "disabled" : ""}></label>`;
}

function statSelect({ root, path, character, disabled = false, label = "Stat" }) {
  const v = getPath(rootFor(root), path);
  const opts = R.ATTRIBUTES.map(
    (a) => `<option value="${a}" ${a === v ? "selected" : ""}>${esc(R.statSummary(character, a))}</option>`
  ).join("");
  return `<label class="row"><span>${label}</span><select data-root="${root}" data-bind="${path}" ${disabled ? "disabled" : ""}>${opts}</select></label>`;
}

function section(title, body, footer = "") {
  return `<section class="group">
    ${title ? `<h2>${title}</h2>` : ""}
    <div class="card">${body}</div>
    ${footer ? `<p class="footer">${footer}</p>` : ""}
  </section>`;
}

function badge(outcome) {
  const map = { pass: ["PASS", "pass"], fail: ["FAIL", "fail"], autoPass: ["AUTO", "auto"] };
  if (!map[outcome]) return "";
  const [text, cls] = map[outcome];
  return `<span class="badge ${cls}">${text}</span>`;
}

function rollSummary(r, compact = false) {
  const extra = R.extraLine(r);
  return `<div class="roll-summary ${compact ? "compact" : ""}">
    <div class="roll-head"><strong>${esc(r.label)}</strong>${badge(r.outcome)}</div>
    <div class="muted">${esc(R.rollBreakdown(r))}</div>
    ${extra ? `<div>${esc(extra)}</div>` : ""}
    ${r.note ? `<div class="note">${esc(r.note)}</div>` : ""}
  </div>`;
}

// ---------- pages ----------

function renderList() {
  document.title = "Characters · HWFWM Sheet";
  const rows = store.characters
    .map(
      (c) => `<div class="row list-row">
        <a class="list-link" href="#/c/${encodeURIComponent(c.id)}">
          <div class="list-main">
            <div class="list-name">${esc(c.name || "Unnamed")}</div>
            <div class="list-sub"><span class="muted">${esc(c.rank)}</span>${hpBar(c.hp, true)}</div>
          </div>
          ${I.chevron}
        </a>
        <button class="icon-btn danger" data-action="ask-delete" data-id="${esc(c.id)}" aria-label="Delete ${esc(c.name)}">${I.trash}</button>
      </div>`
    )
    .join("");

  app.innerHTML = `
    <header class="bar"><div class="bar-side"></div><h1>Characters</h1>
      <div class="bar-side right"><button class="icon-btn accent" data-action="open-add" aria-label="Add character">${I.plus}</button></div>
    </header>
    <main>
      ${
        store.characters.length
          ? section("", rows)
          : `<div class="empty"><div class="empty-title">No Characters</div><p class="muted">Tap + to create your first character.</p></div>`
      }
      ${section(
        "Your data",
        `<button class="row action" data-action="export-all" ${store.characters.length ? "" : "disabled"}>${I.download}<span>Export all characters</span></button>
         <button class="row action" data-action="import">${I.upload}<span>Import from file</span></button>`,
        "Characters are saved only in this browser on this device. Export a backup now and then, and use it to move characters to another device. Files from the iOS app can be imported too."
      )}
    </main>`;
}

function renderSheet() {
  const c = current();
  if (!c) {
    location.hash = "#/";
    return;
  }
  document.title = `${c.name || "Character"} · HWFWM Sheet`;
  const tabs = [
    ["sheet", "Sheet"],
    ...c.essences.map((e, i) => [String(i), R.shortEssenceName(e, `Ess. ${i + 1}`)]),
    ["c", R.shortEssenceName(c.confluence, "Confl.")],
  ];
  const tabsHtml = tabs
    .map(
      ([key, label]) =>
        `<button role="tab" data-action="tab" data-tab="${key}" data-label="tab-${key}" aria-selected="${ui.tab === key}" class="${ui.tab === key ? "on" : ""}">${esc(label)}</button>`
    )
    .join("");

  app.innerHTML = `
    <header class="bar">
      <div class="bar-side"><a href="#/" class="back">${I.back}<span>Characters</span></a></div>
      <h1 data-label="title">${esc(c.name || "Character")}</h1>
      <div class="bar-side right"><button class="text-btn ${ui.editing ? "strong" : ""}" data-action="toggle-edit">${ui.editing ? "Done" : "Edit"}</button></div>
    </header>
    <nav class="segmented" role="tablist">${tabsHtml}</nav>
    <main>${ui.tab === "sheet" ? sheetTab(c) : essenceTab(c, ui.tab)}</main>`;
  autoGrowAll(app);
}

function dcSection() {
  return section(
    "Rolls",
    toggle({ root: "ui", path: "useDC", label: "Roll against a DC" }) +
      (ui.useDC ? stepper({ root: "ui", path: "dc", min: 1, max: 99, label: "DC" }) : ""),
    "A max roll explodes: roll again and add. If the die's average meets the DC, it's an automatic pass."
  );
}

function sheetTab(c) {
  const character = section(
    "Character",
    ui.editing
      ? `<label class="row field"><span>Name</span><input data-bind="name" value="${esc(c.name)}" placeholder="Name" autocomplete="off"></label>
     <label class="row field"><span>Rank</span><input data-bind="rank" value="${esc(c.rank)}" placeholder="e.g. Iron" autocomplete="off"></label>
     <label class="row field column"><span>Notes</span><textarea data-bind="notes" rows="2" placeholder="Notes">${esc(c.notes)}</textarea></label>`
      : `<div class="row kv"><span>Name</span><span class="muted">${esc(c.name || "-")}</span></div>
     <div class="row kv"><span>Rank</span><span class="muted">${esc(c.rank || "-")}</span></div>
     ${c.notes ? `<div class="row prose">${esc(c.notes)}</div>` : ""}`,
    ui.editing ? "" : "Tap Edit to change the name, rank, notes, stat dice and essences."
  );

  const health = section(
    "Health",
    `<div class="row">${hpBar(c.hp)}</div>
     ${toggle({ path: "inCombat", label: "In Combat" })}
     <button class="row action" data-action="open-damage">${I.shield}<span>Damage Check</span></button>
     <button class="row action" data-action="open-recovery" ${c.inCombat || c.hp >= R.MAX_HP ? "disabled" : ""}>${I.bed}<span>Recovery Check</span></button>
     ${stepper({ path: "hp", min: 0, max: R.MAX_HP, label: "Manual HP adjust" })}`,
    c.inCombat
      ? "In combat, HP can only be restored by abilities marked Heals."
      : "Out of combat, roll recovery against the GM's DC. Each pass restores 1 HP and lets you roll again."
  );

  const attrs = R.ATTRIBUTES.map((a) => {
    const s = R.stat(c, a);
    const dieOpts = R.DICE.map((d) => `<option value="${d}" ${d === s.die ? "selected" : ""}>d${d}</option>`).join("");
    return `<div class="row attr">
      <div class="attr-name"><strong>${R.short(a)}</strong><span class="muted small">${R.ATTRIBUTE_NAMES[a]}</span></div>
      ${ui.editing
        ? `<select class="die-select" data-bind="stats.${a}.die" data-type="int" aria-label="${R.ATTRIBUTE_NAMES[a]} die">${dieOpts}</select>`
        : `<span class="die-label">d${s.die}</span>`}
      <button class="icon-btn accent" data-action="roll-attr" data-attr="${a}" aria-label="Roll ${R.ATTRIBUTE_NAMES[a]}">${I.dice}</button>
    </div>`;
  }).join("");

  const h = history(c.id);
  const recent = h.length
    ? section(
        "Recent Rolls",
        h.map((r) => `<div class="row">${rollSummary(r, true)}</div>`).join("") +
          `<button class="row action danger" data-action="clear-history">Clear History</button>`
      )
    : "";

  const exportOne = section(
    "",
    `<button class="row action" data-action="export-one">${I.download}<span>Export this character</span></button>`
  );

  return character + health + dcSection() + section("Attributes", attrs) + recent + exportOne;
}

function essenceTab(c, key) {
  const e = essenceAt(c, key);
  const base = key === "c" ? "confluence" : `essences.${key}`;
  const placeholder = essencePlaceholder(key);
  const abilities = e.abilities
    .map(
      (a, i) => `<div class="row ability-row">
        <button class="ability-open" data-action="open-ability" data-ess="${key}" data-index="${i}">
          <div class="ability-text">
            <div class="ability-name ${a.name ? "" : "muted"}">${esc(a.name || `Ability ${i + 1} - tap to view`)} ${a.isHeal ? I.cross : ""}</div>
            ${a.details ? `<div class="muted small clamp">${esc(a.details)}</div>` : ""}
            ${a.dice ? `<div class="mono small accent-text">Effect: ${esc(a.dice)}</div>` : ""}
          </div>
          ${I.chevron}
        </button>
        <button class="icon-btn accent" data-action="roll-ability" data-ess="${key}" data-index="${i}" aria-label="Roll ${esc(a.name || "ability")}">${I.dice}</button>
      </div>`
    )
    .join("");

  return (
    dcSection() +
    section(
      `${esc(placeholder)} • HP ${c.hp}/${R.MAX_HP}`,
      `${ui.editing
        ? `<label class="row field"><input class="headline" data-bind="${base}.name" value="${esc(e.name)}" placeholder="${esc(placeholder)} name" autocomplete="off"></label>
       ${statSelect({ root: "char", path: `${base}.linkedAttribute`, character: c, label: "Linked stat" })}`
        : `<div class="row"><strong class="${e.name ? "" : "muted"}">${esc(e.name || `${placeholder} (no name)`)}</strong></div>
       <div class="row kv"><span>Linked stat</span><span class="muted">${esc(R.statSummary(c, e.linkedAttribute))}</span></div>`}
       <button class="row action" data-action="roll-essence" data-ess="${key}">${I.dice}<span>Roll check (${esc(R.statSummary(c, e.linkedAttribute))})</span></button>
       ${abilities}`
    )
  );
}

// ---------- modal ----------

function renderModal() {
  if (!m) return;
  const c = store.get(m.charId);
  let title = "", body = "", left = "";
  const done = `<button class="text-btn strong" data-action="close-modal">Done</button>`;

  switch (m.kind) {
    case "add":
      title = "Add Character";
      body = section(
        "",
        `<button class="row action" data-action="add-new">${I.plus}<span>New Character</span></button>`
      ) +
        section(
          "Examples",
          EXAMPLES.map(
            (e, i) => `<button class="row action" data-action="add-example" data-index="${i}"><span>${esc(e.name)}</span></button>`
          ).join("")
        );
      break;

    case "confirm-delete": {
      const target = store.get(m.id);
      title = "Delete Character";
      body = `<p class="confirm-text">Delete <strong>${esc(target?.name || "Unnamed")}</strong>? This can't be undone.</p>` +
        section("", `<button class="row action danger center" data-action="confirm-delete">Delete</button>
                    <button class="row action center" data-action="close-modal">Cancel</button>`);
      break;
    }

    case "result":
      title = "Roll";
      body = resultBody(m);
      break;

    case "ability":
      ({ title, body, left } = abilityBody(c, m));
      break;

    case "damage":
      title = "Damage Check";
      body = damageBody(c);
      break;

    case "recovery":
      title = "Recovery";
      body = recoveryBody(c);
      break;
  }

  const scroll = modal.querySelector(".sheet-body")?.scrollTop ?? 0;
  modal.innerHTML = `<div class="sheet" tabindex="-1">
    <header class="bar modal-bar"><div class="bar-side">${left}</div><h1>${title}</h1><div class="bar-side right">${done}</div></header>
    <div class="sheet-body">${body}</div>
  </div>`;
  modal.querySelector(".sheet-body").scrollTop = scroll;
  autoGrowAll(modal);
}

function resultBody(s) {
  const r = s.result;
  const big = r.outcome === "autoPass" ? `<div class="big auto">AUTO PASS</div>` : `<div class="big">${R.rollTotal(r)}</div>`;
  let html = section("", `<div class="result-hero">${big}${badge(r.outcome)}</div><div class="row">${rollSummary(r)}</div>`);
  if (r.isHeal) {
    const opts = store.characters
      .map((c) => `<option value="${esc(c.id)}" ${c.id === s.healTarget ? "selected" : ""}>${esc(c.name || "Unnamed")}</option>`)
      .join("");
    html += section(
      "Heal",
      `<label class="row"><span>Target</span><select data-root="modal" data-bind="healTarget">${opts}</select></label>
       ${stepper({ root: "modal", path: "healAmount", min: 1, max: R.MAX_HP, label: "Amount", suffix: " HP" })}
       <button class="row action" data-action="apply-heal" ${s.healMessage ? "disabled" : ""}>${I.cross}<span>Apply Heal</span></button>
       ${s.healMessage ? `<div class="row good">${esc(s.healMessage)}</div>` : ""}`
    );
  }
  return html;
}

function abilityBody(c, s) {
  const e = essenceAt(c, s.essKey);
  const a = e.abilities[s.index];
  const path = (s.essKey === "c" ? "confluence" : `essences.${s.essKey}`) + `.abilities.${s.index}`;

  if (s.editing) {
    const invalid = a.dice && !R.parseDice(a.dice);
    return {
      title: "Edit Ability",
      left: "",
      body:
        section(
          "Ability",
          `<label class="row field"><input data-root="ability" data-bind="name" value="${esc(a.name)}" placeholder="Name" autocomplete="off"></label>
           <label class="row field"><textarea data-root="ability" data-bind="details" rows="4" placeholder="Description">${esc(a.details)}</textarea></label>`
        ) +
        section(
          "Effect dice (optional)",
          `<label class="row field"><input class="mono" data-root="ability" data-bind="dice" value="${esc(a.dice)}" placeholder="e.g. 2d6+1" autocomplete="off" autocapitalize="off" spellcheck="false"></label>
           <div class="row bad small" data-label="dice-error" ${invalid ? "" : "hidden"}>Not a valid dice expression</div>`,
          "Rolled alongside the stat check, e.g. damage or the amount healed."
        ) +
        section("", toggle({ root: "ability", path: "isHeal", label: "Heals" }), "Heal abilities are the only way to restore HP during combat."),
    };
  }

  const parsed = R.parseDetails(a.details);
  const st = R.stat(c, e.linkedAttribute);
  const effect = R.parseDice(a.dice);
  let explain = `Rolls the ${R.short(e.linkedAttribute)} die (d${st.die}). A max roll explodes: roll again and add.`;
  if (effect) explain += ` The effect dice (${R.diceToString(effect)}) are rolled alongside and don't explode.`;
  if (a.isHeal) explain += " As a heal, the result can restore HP to any character, even in combat.";

  let body = section(
    "",
    `<div class="row column ability-hero">
      <div class="title2">${esc(a.name || "Unnamed ability")} ${a.isHeal ? I.cross : ""}</div>
      <div class="muted">${esc(essenceLabel(e, s.essKey))}</div>
      ${parsed.type ? `<span class="tag">${esc(parsed.type)}</span>` : ""}
    </div>`
  );
  if (parsed.description) body += section("Description", `<div class="row prose">${esc(parsed.description)}</div>`);
  if (parsed.rules) body += section("Rules", `<div class="row prose">${esc(parsed.rules)}</div>`);
  if (!parsed.description && !parsed.rules)
    body += section("Description", `<div class="row muted">No description yet. Tap Edit to add one.</div>`);
  body += section(
    "How it rolls",
    `<div class="row kv"><span>Check</span><span class="muted">${R.ATTRIBUTE_NAMES[e.linkedAttribute]} d${st.die}</span></div>
     <div class="row kv"><span>Effect dice</span><span class="muted">${effect ? R.diceToString(effect) : "None"}</span></div>
     ${a.isHeal ? `<div class="row kv"><span>Heals</span><span class="muted">Yes</span></div>` : ""}
     <button class="row action" data-action="roll-ability" data-ess="${s.essKey}" data-index="${s.index}">${I.dice}<span>Roll ${esc(a.name || "ability")}</span></button>`,
    esc(explain)
  );
  return { title: "Ability", left: `<button class="text-btn" data-action="edit-ability">Edit</button>`, body };
}

function damageBody(c) {
  const st = R.stat(c, m.attribute);
  const kinds = Object.entries(R.DAMAGE_KINDS)
    .map(
      ([k, v]) =>
        `<button data-action="set-modal" data-path="damageKind" data-value="${k}" class="${m.damageKind === k ? "on" : ""}" aria-pressed="${m.damageKind === k}">${v.label}</button>`
    )
    .join("");
  return (
    section("", `<div class="row">${hpBar(c.hp)}</div>`) +
    section(
      "Check",
      `${statSelect({ root: "modal", path: "attribute", character: c })}
       ${stepper({ root: "modal", path: "dc", min: 1, max: 99, label: "DC" })}
       <div class="row column"><span>Damage from</span><div class="segmented inline">${kinds}</div></div>
       ${R.isAutoPass(st, m.dc) ? `<div class="row info small">The die's average beats this DC, so it's an automatic pass.</div>` : ""}`
    ) +
    section("", `<button class="row action" data-action="roll-damage" ${c.hp === 0 ? "disabled" : ""}>${I.dice}<span>Roll Damage Check</span></button>`) +
    (m.result ? section("Result", `<div class="row">${rollSummary(m.result)}</div>`) : "")
  );
}

function recoveryBody(c) {
  const last = m.results[m.results.length - 1];
  const canRoll = R.canKeepRecovering(c, last);
  const locked = m.results.length > 0;
  const end = c.inCombat
    ? "You can't roll recovery during combat."
    : c.hp >= R.MAX_HP
      ? "Fully recovered!"
      : "Failed the DC - recovery is over.";
  return (
    section("", `<div class="row">${hpBar(c.hp)}</div>`) +
    section(
      "Recovery check",
      statSelect({ root: "modal", path: "attribute", character: c, disabled: locked }) +
        stepper({ root: "modal", path: "dc", min: 1, max: 99, label: "DC", disabled: locked }),
      "Use the DC the GM gives you. The stat and DC are locked once you start rolling."
    ) +
    section(
      "",
      `<button class="row action" data-action="roll-recovery" ${canRoll ? "" : "disabled"}>${I.dice}<span>${locked ? "Roll Again" : "Roll Recovery"}</span></button>
       ${canRoll ? "" : `<div class="row ${c.hp >= R.MAX_HP ? "good" : "muted"}">${end}</div>`}`
    ) +
    (locked
      ? section("Rolls", [...m.results].reverse().map((r) => `<div class="row">${rollSummary(r, true)}</div>`).join(""))
      : "")
  );
}

function openModal(state) {
  m = state;
  renderModal();
  if (!modal.open) {
    modal.showModal();
    // Focus the sheet itself, not the first button, so no focus ring shows on open.
    modal.querySelector(".sheet")?.focus();
  }
  modal.querySelector(".sheet-body")?.scrollTo(0, 0);
}

function closeModal() {
  if (modal.open) modal.close();
}

modal.addEventListener("close", () => {
  m = null;
  modal.innerHTML = "";
  render();
});
// Tap on the backdrop closes the modal.
modal.addEventListener("click", (ev) => {
  if (ev.target === modal) closeModal();
});

// ---------- actions ----------

function showResult(result, ownerId) {
  addToHistory(ownerId, result);
  openModal({
    kind: "result",
    charId: ownerId,
    result,
    healTarget: ownerId,
    healAmount: Math.max(1, Math.min(R.MAX_HP, result.extraTotal ?? 1)),
    healMessage: null,
  });
  render();
}

function download(filename, text) {
  const url = URL.createObjectURL(new Blob([text], { type: "application/json" }));
  const a = Object.assign(document.createElement("a"), { href: url, download: filename });
  document.body.append(a);
  a.click();
  a.remove();
  setTimeout(() => URL.revokeObjectURL(url), 1000);
}

const slug = (s) => (s || "character").toLowerCase().replace(/[^a-z0-9]+/g, "-").replace(/^-|-$/g, "") || "character";
const today = () => new Date().toISOString().slice(0, 10);

const actions = {
  "open-add": () => openModal({ kind: "add" }),
  "add-new": () => {
    const c = store.add();
    ui.openInEdit = c.id;
    closeModal();
    location.hash = `#/c/${encodeURIComponent(c.id)}`;
  },
  "add-example": (el) => {
    store.add(EXAMPLES[Number(el.dataset.index)].make());
    closeModal();
  },
  "ask-delete": (el) => openModal({ kind: "confirm-delete", id: el.dataset.id }),
  "confirm-delete": () => {
    store.remove(m.id);
    ui.history.delete(m.id);
    closeModal();
  },
  "close-modal": closeModal,

  "toggle-edit": () => {
    ui.editing = !ui.editing;
    if (!ui.editing) store.save();
    render();
  },

  tab: (el) => {
    ui.tab = el.dataset.tab;
    render();
    window.scrollTo(0, 0);
  },

  step: (el) => {
    const root = rootFor(el.dataset.root);
    const { path } = el.dataset;
    const v = Number(getPath(root, path)) + Number(el.dataset.delta);
    setPath(root, path, Math.min(Number(el.dataset.max), Math.max(Number(el.dataset.min), v)));
    if (el.dataset.root !== "ui" && el.dataset.root !== "modal") store.changed();
    renderAll();
  },

  "set-modal": (el) => {
    m[el.dataset.path] = el.dataset.value;
    renderModal();
  },

  "roll-attr": (el) => {
    const c = current();
    const a = el.dataset.attr;
    showResult(R.check(`${R.ATTRIBUTE_NAMES[a]} check`, a, R.stat(c, a), activeDC()), c.id);
  },
  "roll-essence": (el) => {
    const c = current();
    const e = essenceAt(c, el.dataset.ess);
    showResult(R.check(`${essenceLabel(e, el.dataset.ess)} check`, e.linkedAttribute, R.stat(c, e.linkedAttribute), activeDC()), c.id);
  },
  "roll-ability": (el) => {
    const c = current();
    const e = essenceAt(c, el.dataset.ess);
    showResult(R.abilityRoll(e.abilities[Number(el.dataset.index)], e, c, activeDC()), c.id);
  },
  "open-ability": (el) =>
    openModal({ kind: "ability", charId: ui.charId, essKey: el.dataset.ess, index: Number(el.dataset.index), editing: false }),
  "edit-ability": () => {
    m.editing = true;
    renderModal();
  },

  "apply-heal": () => {
    const target = store.get(m.healTarget);
    if (!target) return;
    const before = target.hp;
    R.heal(target, m.healAmount);
    store.changed();
    m.healMessage = `${target.name} healed ${target.hp - before} HP (now ${target.hp}/${R.MAX_HP})`;
    renderAll();
  },

  "open-damage": () =>
    openModal({ kind: "damage", charId: ui.charId, attribute: "recovery", dc: 10, damageKind: "regular", result: null }),
  "roll-damage": () => {
    const c = store.get(m.charId);
    m.result = R.damageCheck(c, m.attribute, m.dc, m.damageKind);
    addToHistory(c.id, m.result);
    store.changed();
    renderAll();
  },
  "open-recovery": () => openModal({ kind: "recovery", charId: ui.charId, attribute: "recovery", dc: 10, results: [] }),
  "roll-recovery": () => {
    const c = store.get(m.charId);
    const r = R.recoveryRoll(c, m.attribute, m.dc);
    m.results.push(r);
    addToHistory(c.id, r);
    store.changed();
    renderAll();
  },

  "clear-history": () => {
    ui.history.set(ui.charId, []);
    render();
  },

  "export-all": () => download(`hwfwm-characters-${today()}.json`, store.exportJSON()),
  "export-one": () => {
    const c = current();
    download(`${slug(c.name)}-${today()}.json`, store.exportJSON([c.id]));
  },
  import: () => fileInput.click(),
};

document.addEventListener("click", (ev) => {
  const el = ev.target.closest("[data-action]");
  if (!el || el.disabled) return;
  const fn = actions[el.dataset.action];
  if (fn) {
    ev.preventDefault();
    fn(el);
  }
});

function readValue(el) {
  if (el.dataset.type === "bool") return el.checked;
  if (el.dataset.type === "int") return parseInt(el.value, 10);
  return el.value;
}

function writeBinding(el) {
  const rootName = el.dataset.root || "char";
  setPath(rootFor(rootName), el.dataset.bind, readValue(el));
  if (rootName === "char" || rootName === "ability") store.changed();
  return rootName;
}

// Typing: update the data without re-rendering, so focus and the keyboard stay put.
document.addEventListener("input", (ev) => {
  const el = ev.target;
  if (!el.dataset?.bind || el.tagName === "SELECT" || el.type === "checkbox") return;
  writeBinding(el);
  if (el.tagName === "TEXTAREA") autoGrow(el);
  refreshLabels();
});

// Pickers and switches: update and re-render.
document.addEventListener("change", (ev) => {
  const el = ev.target;
  if (!el.dataset?.bind || !(el.tagName === "SELECT" || el.type === "checkbox")) return;
  writeBinding(el);
  renderAll();
});

/** Updates the text that depends on a field being typed in, without touching inputs. */
function refreshLabels() {
  const c = current();
  if (c) {
    const title = app.querySelector('[data-label="title"]');
    if (title) title.textContent = c.name || "Character";
    c.essences.forEach((e, i) => {
      const t = app.querySelector(`[data-label="tab-${i}"]`);
      if (t) t.textContent = R.shortEssenceName(e, `Ess. ${i + 1}`);
    });
    const t = app.querySelector('[data-label="tab-c"]');
    if (t) t.textContent = R.shortEssenceName(c.confluence, "Confl.");
  }
  if (m?.kind === "ability" && m.editing) {
    const a = rootFor("ability");
    const err = modal.querySelector('[data-label="dice-error"]');
    if (err) err.hidden = !(a.dice && !R.parseDice(a.dice));
  }
}

function autoGrow(el) {
  el.style.height = "auto";
  el.style.height = `${el.scrollHeight + 2}px`;
}
function autoGrowAll(rootEl) {
  rootEl.querySelectorAll("textarea").forEach(autoGrow);
}

// ---------- import ----------

const fileInput = Object.assign(document.createElement("input"), { type: "file", accept: ".json,application/json", hidden: true });
document.body.append(fileInput);
fileInput.addEventListener("change", async () => {
  const file = fileInput.files?.[0];
  fileInput.value = "";
  if (!file) return;
  try {
    const n = store.importJSON(await file.text());
    toast(`Imported ${n} character${n === 1 ? "" : "s"}`);
  } catch (err) {
    console.error(err);
    toast("That file isn't a character export");
  }
  render();
});

function toast(text) {
  const t = Object.assign(document.createElement("div"), { className: "toast", textContent: text, role: "status" });
  document.body.append(t);
  setTimeout(() => t.classList.add("hide"), 2200);
  setTimeout(() => t.remove(), 2700);
}

// ---------- routing ----------

function route() {
  const match = /^#\/c\/(.+)$/.exec(location.hash);
  const id = match ? decodeURIComponent(match[1]) : null;
  if (id !== ui.charId) {
    ui.charId = id;
    ui.tab = "sheet";
    ui.editing = id != null && id === ui.openInEdit;
    ui.openInEdit = null;
    window.scrollTo(0, 0);
  }
  render();
}

function render() {
  if (ui.charId) renderSheet();
  else renderList();
}

function renderAll() {
  render();
  renderModal();
}

window.addEventListener("hashchange", route);
// Flush the debounced save when the page is hidden or closed.
document.addEventListener("visibilitychange", () => {
  if (document.visibilityState === "hidden") store.save();
});
window.addEventListener("pagehide", () => store.save());
// Another tab changed the data: reload it.
window.addEventListener("storage", (ev) => {
  if (ev.key && ev.key.startsWith("hwfwm.")) {
    store.load();
    renderAll();
  }
});

route();

// Ask the browser not to evict our data, and work offline.
navigator.storage?.persist?.().catch(() => {});
const hadController = !!navigator.serviceWorker?.controller;
if ("serviceWorker" in navigator && location.protocol !== "file:") {
  navigator.serviceWorker
    .register("./sw.js", { updateViaCache: "none" })
    .then((reg) => reg.update())
    .catch((err) => console.warn("Service worker:", err));
  // When a new version takes over, reload once so the page isn't left running old code.
  let reloaded = false;
  navigator.serviceWorker.addEventListener("controllerchange", () => {
    if (reloaded || !hadController) return;
    reloaded = true;
    location.reload();
  });
}
