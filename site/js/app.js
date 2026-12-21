// POSTMORTEM site: Atlas, incident view, routing. Plain module, no dependencies.
// The art is drawn by vendor/rawglitch.js (window.RawGlitch), the reference for the contract.
// Wallet and RPC code (js/mint.js, about 350 KB with its library) loads only when asked for.
import { CONFIG } from "../vendor/config.js";

const READINGS = ["Integrity", "Anomaly", "Fracture", "Absence", "Residue", "Echo", "Reconstruction", "Memory"];
const EDITIONS = 8;
const READING_NOTES = ["The block stands whole.", "One slab slips.", "The halves tear apart.", "One side is gone.", "Fragments along the break.", "The outline repeats after it.", "Only the drawing remains, stapled shut.", "Seen through gaps, in reversed colours."];
const SCALE = ["", "under $3 million", "$3 to 10 million", "$10 to 40 million", "$40 to 150 million", "over $150 million"];
const FORMS = [
  [0, "Reentrancy", "The block contains itself."], [1, "Oracle manipulation", "The two halves disagree."],
  [2, "Access control", "A doorway stands open."], [3, "Bridge", "A span over a void."],
  [4, "Logic error", "The parts lock wrongly."], [5, "Key compromise", "A hole bored through."],
  [6, "Flash loan", "A mass balanced on a point."], [7, "Other", "The courses slide loose."],
];
const MONTHS = ["January", "February", "March", "April", "May", "June", "July", "August", "September", "October", "November", "December"];
const NETWORKS = {
  8453: { name: "Base", explorer: "https://basescan.org" },
  84532: { name: "Base Sepolia", explorer: "https://sepolia.basescan.org", test: true },
};
const NET = NETWORKS[CONFIG.chainId] || { name: "Chain " + CONFIG.chainId, test: true };
const REPO = "https://github.com/kingassune/postmortem";

const $ = (id) => document.getElementById(id);
const reducedMotion = window.matchMedia("(prefers-reduced-motion: reduce)");

function el(tag, props, ...kids) {
  const node = document.createElement(tag);
  for (const [k, v] of Object.entries(props || {})) {
    if (v === null || v === undefined || v === false) continue;
    if (k === "class") node.className = v;
    else if (k === "text") node.textContent = v;
    else node.setAttribute(k, v === true ? "" : v);
  }
  node.append(...kids.filter((k) => k !== null && k !== undefined));
  return node;
}
const pad3 = (n) => String(n).padStart(3, "0");
const cap = (s) => s.charAt(0).toUpperCase() + s.slice(1);
function longDate(iso) {
  const [y, m, d] = iso.split("-").map(Number);
  return `${d} ${MONTHS[m - 1]} ${y}`;
}
function extLink(href, text) {
  return el("a", { href, target: "_blank", rel: "noopener noreferrer", text });
}

// ------------------------------------------------------------------ art
// Each image is its own SVG document behind a blob: URL, shown in an <img>. That keeps the
// vector sharp at any size, keeps the SVG's internal ids from colliding, and lets the browser
// cache each drawing instead of re-running its filters while the page scrolls.
function svgFor(inc, edition, still) {
  const svg = window.RawGlitch.render({ txHash: inc.txHash, year: inc.year, chainId: inc.chainId, vulnClass: inc.clsId, lossTier: inc.tier, label: inc.label }, edition);
  return still ? svg.replace(/<animate\b[^>]*\/>/g, "") : svg; // display only: the still frame of the same drawing
}
function blobUrl(inc, edition, still) {
  return URL.createObjectURL(new Blob([svgFor(inc, edition, still)], { type: "image/svg+xml" }));
}
function setArt(img, inc, edition, still) {
  const old = img.dataset.url;
  img.src = img.dataset.url = blobUrl(inc, edition, still);
  if (old) URL.revokeObjectURL(old);
}
function altFor(inc, edition) {
  return `${inc.label}, ${inc.year}. Reading ${edition + 1}, ${READINGS[edition]}: ${READING_NOTES[edition]}`;
}

// ---------------------------------------------------------------- hand
// The title and the year heads use the same angular hand as the struck years on the plates.
const HAND = {
  0: "M2 1 12 0 14 20 0 21z", 1: "M3 4 8 0V21", 2: "M0 4 7 0 13 5 0 21H14", 3: "M0 1H12L5 9 13 14 8 21 0 19", 4: "M9 21V0L0 14H14",
  5: "M13 0H2L1 9 11 8 13 16 7 21 0 19", 6: "M11 0 1 12 3 21 12 20 13 12 2 11", 7: "M0 1H13L4 21", 8: "M4 9 1 3 7 0 12 4 1 16 6 21 13 17z", 9: "M12 10 2 9 1 2 10 0 13 4 9 21",
  P: "M2 21 1 1 12 0 13 10 2 12", O: "M2 1 12 0 14 20 0 21z", S: "M13 1 3 0 1 8 12 12 11 20 0 21", T: "M0 1 14 0M7 0 6 21", M: "M0 21 2 0 7 13 12 1 14 21",
  R: "M1 21 2 0 12 1 12 9 2 11 14 21", E: "M13 0 2 1 1 20 13 21M2 10 10 11",
};
const NS = "http://www.w3.org/2000/svg";
function scrawl(word, struck) {
  const w = word.length * 18 + 2, svg = document.createElementNS(NS, "svg");
  svg.setAttribute("viewBox", `-4 -4 ${w + 4} 29`);
  svg.setAttribute("class", "hand");
  svg.setAttribute("aria-hidden", "true");
  const stroke = (cls, dx) => {
    const g = document.createElementNS(NS, "g");
    g.setAttribute("class", cls);
    g.setAttribute("transform", `translate(${dx} 0)`);
    [...word].forEach((c, i) => {
      const p = document.createElementNS(NS, "path");
      p.setAttribute("d", HAND[c]); p.setAttribute("transform", `translate(${i * 18} 0)`);
      g.append(p);
    });
    svg.append(g);
  };
  stroke("off-r", -0.7); stroke("off-c", 0.7); stroke("on", 0);
  if (struck) {
    const p = document.createElementNS(NS, "path");
    p.setAttribute("class", "strike"); p.setAttribute("d", `M-3 12.5L${w - 3} 9`);
    svg.append(p);
  }
  return svg;
}

// ---------------------------------------------------------------- state
let incidents = [], meta = null;
const state = { reading: 0, order: "time", year: "", chain: "", cls: "", q: "", current: null, paused: reducedMotion.matches, live: false, atlasScroll: 0 };
const tiles = []; // index -> { a, img, edition (drawn) }

// ---------------------------------------------------------------- atlas
const queue = new Set();
let pumping = false;
function pump() {
  let n = 0;
  for (const i of queue) {
    queue.delete(i);
    const t = tiles[i];
    if (t.edition !== state.reading) { setArt(t.img, incidents[i], state.reading, true); t.edition = state.reading; }
    if (++n >= 12) break;
  }
  if (queue.size) requestAnimationFrame(pump); else pumping = false;
}
const tileWatch = "IntersectionObserver" in window ? new IntersectionObserver((entries) => {
  for (const e of entries) {
    const i = Number(e.target.dataset.i);
    if (e.isIntersecting) queue.add(i); else queue.delete(i);
  }
  if (queue.size && !pumping) { pumping = true; requestAnimationFrame(pump); }
}, { rootMargin: "700px 0px" }) : null;

function defaultStatus() {
  const shown = tiles.filter((t) => !t.a.hidden).length;
  const filtered = shown !== incidents.length;
  return `${filtered ? `${shown} of ${incidents.length} incidents` : `${incidents.length} incidents`} \u00b7 Reading ${state.reading + 1}, ${READINGS[state.reading]}`;
}
function tileStatus(inc) {
  return `${pad3(inc.i)} \u00b7 ${inc.label} \u00b7 ${longDate(inc.date)} \u00b7 ${inc.chain} \u00b7 ${inc.cls} \u00b7 ${SCALE[inc.tier]}`;
}

function buildAtlas() {
  const wall = $("wall"), status = $("atlas-status");
  for (const inc of incidents) {
    const img = el("img", { alt: "", decoding: "async", width: 1000, height: 1000 });
    const a = el("a", { class: "tile t" + inc.tier, href: "#i" + inc.i, "data-i": inc.i }, img);
    tiles.push({ a, img, edition: -1 });
    wall.append(a);
  }
  const show = (e) => { const a = e.target.closest(".tile"); if (a) status.textContent = tileStatus(incidents[Number(a.dataset.i)]); };
  const clear = () => { status.textContent = defaultStatus(); };
  wall.addEventListener("pointerover", show);
  wall.addEventListener("focusin", show);
  wall.addEventListener("pointerleave", clear);
  wall.addEventListener("focusout", clear);

  const seg = $("reading-buttons");
  READINGS.forEach((name, k) => {
    const b = el("button", { type: "button", "aria-pressed": String(k === state.reading) }, el("span", { class: "n", text: String(k + 1) }), el("span", { class: "name", text: name }));
    b.addEventListener("click", () => setReading(k));
    seg.append(b);
  });

  const fill = (id, values) => values.forEach(([value, text]) => $(id).append(el("option", { value, text })));
  const tally = (key) => { const m = new Map(); for (const x of incidents) m.set(x[key], (m.get(x[key]) || 0) + 1); return m; };
  fill("f-year", [...tally("year")].sort((a, b) => a[0] - b[0]).map(([y, n]) => [String(y), `${y} (${n})`]));
  fill("f-chain", [...tally("chain")].sort((a, b) => b[1] - a[1] || a[0].localeCompare(b[0])).map(([c, n]) => [c, `${c} (${n})`]));
  fill("f-class", [...tally("cls")].sort((a, b) => b[1] - a[1] || a[0].localeCompare(b[0])).map(([c, n]) => [c, `${cap(c)} (${n})`]));

  $("f-order").addEventListener("change", (e) => { state.order = e.target.value; applyOrder(); });
  $("f-year").addEventListener("change", (e) => { state.year = e.target.value; applyFilters(); });
  $("f-chain").addEventListener("change", (e) => { state.chain = e.target.value; applyFilters(); });
  $("f-class").addEventListener("change", (e) => { state.cls = e.target.value; applyFilters(); });
  $("f-search").addEventListener("input", (e) => { state.q = e.target.value.trim().toLowerCase(); applyFilters(); });
  $("f-reset").addEventListener("click", () => {
    state.year = state.chain = state.cls = state.q = "";
    for (const id of ["f-year", "f-chain", "f-class", "f-search"]) $(id).value = "";
    applyFilters();
    $("f-search").focus();
  });
  applyOrder();
  applyFilters();
}

function labelTile(i) {
  const inc = incidents[i];
  tiles[i].a.setAttribute("aria-label", `${inc.label}, ${inc.year}, ${inc.chain}. Reading ${state.reading + 1}, ${READINGS[state.reading]}.`);
}
function watchTiles() {
  tiles.forEach((t, i) => {
    labelTile(i);
    if (!tileWatch) { queue.add(i); return; }
    tileWatch.unobserve(t.a);
    if (!t.a.hidden) tileWatch.observe(t.a);
  });
  if (!tileWatch && !pumping) { pumping = true; requestAnimationFrame(pump); }
}
function setReading(k) {
  state.reading = k;
  [...$("reading-buttons").children].forEach((b, j) => b.setAttribute("aria-pressed", String(j === k)));
  queue.clear();
  watchTiles();
  $("atlas-status").textContent = defaultStatus();
}
const years = []; // { node, year, count }
function applyOrder() {
  const wall = $("wall"), timeline = state.order === "time";
  wall.className = timeline ? "wall timeline" : "wall";
  years.length = 0;
  if (!timeline) wall.replaceChildren(...tiles.map((t) => t.a));
  else {
    const order = incidents.map((x) => x.i).sort((a, b) => incidents[a].date.localeCompare(incidents[b].date) || a - b);
    wall.replaceChildren();
    for (const year of new Set(order.map((i) => incidents[i].year))) {
      const count = el("span", { class: "count" }), plates = el("div", { class: "year-wall" }, ...order.filter((i) => incidents[i].year === year).map((i) => tiles[i].a));
      const head = el("h3", { class: "year-head", "aria-label": String(year) }, scrawl(String(year), true), count);
      const mine = incidents.filter((x) => x.year === year), area = mine.reduce((n, x) => n + [0, 1, 1, 4, 4, 16][x.tier], 0);
      const width = area > 32 ? "" : mine.some((x) => x.tier === 5) ? " half" : area <= 16 ? " quarter" : "";
      const node = el("section", { class: "year" + width }, head, plates);
      wall.append(node);
      years.push({ node, year, count });
    }
  }
  countYears();
  watchTiles();
}
function countYears() {
  for (const y of years) {
    const n = incidents.filter((x) => x.year === y.year && !tiles[x.i].a.hidden).length;
    y.node.hidden = n === 0;
    y.count.textContent = `${n} incident${n === 1 ? "" : "s"}`;
  }
}
function applyFilters() {
  let shown = 0;
  for (const inc of incidents) {
    const ok = (!state.year || String(inc.year) === state.year) && (!state.chain || inc.chain === state.chain)
      && (!state.cls || inc.cls === state.cls)
      && (!state.q || inc.label.toLowerCase().includes(state.q) || (inc.name || "").toLowerCase().includes(state.q));
    tiles[inc.i].a.hidden = !ok;
    if (ok) shown++;
  }
  $("atlas-empty").hidden = shown > 0;
  countYears();
  $("atlas-status").textContent = defaultStatus();
  watchTiles();
}

// ----------------------------------------------------------- opening plate
const LEAD = [17, 40, 34, 20, 38]; // incidents shown in the opening, one after another
function buildLead() {
  $("scrawl").replaceChildren(scrawl("POSTMORTEM", true));
  let step = 0, timer = null, playing = !reducedMotion.matches;
  const draw = () => {
    const i = LEAD[Math.floor(step / EDITIONS) % LEAD.length], k = step % EDITIONS, inc = incidents[i];
    setArt($("lead-img"), inc, k, true);
    $("lead-img").alt = altFor(inc, k);
    $("lead-link").href = "#t" + (i * EDITIONS + k);
    $("lead-cap").textContent = `${inc.label}, ${inc.year}. ${READINGS[k]}: ${READING_NOTES[k]}`;
  };
  const tick = () => { if (!document.hidden && !$("view-atlas").hidden && window.scrollY < window.innerHeight) { step++; draw(); } };
  const play = (on) => {
    playing = on;
    clearInterval(timer);
    if (on) timer = setInterval(tick, 2600);
    $("lead-toggle").textContent = on ? "Pause" : "Play";
    $("lead-toggle").setAttribute("aria-pressed", String(!on));
  };
  $("lead-toggle").addEventListener("click", () => play(!playing));
  draw();
  play(playing);
}

// ------------------------------------------------------------------ guide
function buildGuide() {
  const card = (inc, k, title, note) => {
    const img = el("img", { alt: "", width: 1000, height: 1000, decoding: "async" });
    const a = el("a", { class: "card", href: "#t" + (inc.i * EDITIONS + k) }, img, el("strong", { text: title }), el("span", { text: note }), el("small", { text: `${inc.label}, ${inc.year}` }));
    lazyArt(img, inc, k);
    return a;
  };
  const known = new Set();
  const pick = (test) => { const x = incidents.find((y) => test(y) && !known.has(y.i)) || incidents.find(test); known.add(x.i); return x; };
  $("guide-scale").append(...[1, 2, 3, 4, 5].map((t) => card(pick((x) => x.tier === t && x.clsId === 5), 0, cap(SCALE[t]), `${t} of 5`)));
  $("guide-class").append(...FORMS.map(([c, name, note]) => card(pick((x) => x.clsId === c && (x.tier === 4 || (c === 3 && x.tier >= 3 && x.tier < 5))), 0, name, note)));
  $("guide-reading").append(...READINGS.map((name, k) => card(incidents[17], k, name, READING_NOTES[k])));
}
function lazyArt(img, inc, k) {
  if (!("IntersectionObserver" in window)) { setArt(img, inc, k, true); return; }
  new IntersectionObserver((entries, o) => { if (entries.some((e) => e.isIntersecting)) { o.disconnect(); setArt(img, inc, k, true); } }, { rootMargin: "600px 0px" }).observe(img);
}

// ------------------------------------------------------------- incident
const CONFIDENCE = {
  high: "High. At least two sources on different sites, one of them the affected party\u2019s own report or an official document.",
  medium: "Medium. Two independent sources, or one primary source alone.",
  low: "Low. A single independent source, or sources that disagree on essentials. Treat this account as provisional.",
};
const RELATIONSHIP = {
  "corroborated": (v) => v.roleChecked
    ? "Corroborated. A reviewer read a cited page that names this transaction for this event, and checked the role it gives it."
    : "Corroborated. A cited page contains this exact transaction reference. The role stated for the transaction was not checked.",
  "plausible from on-chain data": () => "Plausible from on-chain data. The on-chain facts fit the listing, but no page that was read names this transaction.",
  "unconfirmed": () => "Unconfirmed. The cited page that could be read does not contain this transaction reference.",
  "not reviewed": () => "Not reviewed.",
};

// "about $127 million", "about $645,000", "about $3.5 billion"
function money(m) {
  if (m >= 1000) return `$${+(m / 1000).toFixed(1)} billion`;
  if (m >= 10) return `$${Math.round(m).toLocaleString("en-US")} million`;
  if (m >= 1) return `$${+m.toFixed(1)} million`;
  return `$${(Math.round(m * 1000) * 1000).toLocaleString("en-US")}`;
}
// Scale line: the tier, then the figure in words. Funds that were frozen are said to be frozen, not stolen.
function scaleLine(inc) {
  let amount = SCALE[inc.tier];
  if (inc.amountM > 0) amount = inc.frozen ? `at least ${money(inc.amountM)} frozen, not stolen` : `about ${money(inc.amountM)}`;
  const note = inc.amountNote ? `; ${inc.amountNote}` : "";
  return `${inc.tier} of 5, ${amount} (this archive\u2019s estimate at the time${note})`;
}

function renderIncident(i, edition, focus) {
  const inc = incidents[i];
  state.current = i;
  state.reading = edition;
  $("back-link").dataset.from = "#i" + i;
  const tokenId = i * EDITIONS + edition;
  document.title = `${inc.label} \u00b7 POSTMORTEM`;

  $("inc-kicker").textContent = `Incident ${i} of 0\u2013${incidents.length - 1} \u00b7 Tokens ${i * EDITIONS}\u2013${i * EDITIONS + 7}`;
  $("inc-title").textContent = inc.label;
  $("inc-type").textContent = inc.type || "";
  $("inc-type").hidden = !inc.type;
  $("inc-date").textContent = longDate(inc.date);
  $("inc-chain").textContent = inc.chain;
  $("inc-class").textContent = cap(inc.cls);
  $("inc-scale").textContent = scaleLine(inc);
  const tx = $("inc-tx");
  tx.textContent = inc.chainId === 0 ? inc.txHash.slice(2) : inc.txHash;
  tx.href = inc.explorer;
  tx.setAttribute("aria-label", `Transaction ${tx.textContent}, opens the block explorer in a new tab`);

  // account
  const narrated = !inc.pending;
  $("inc-notice").textContent = narrated
    ? "Proposed record, pending human review. It reports what the cited sources say and goes no further than its confidence rating."
    : "No account yet. No reliable source was confirmed for this incident, so the record is left open.";
  $("inc-summary").textContent = narrated ? inc.summary : inc.pending;
  $("inc-significance").textContent = narrated ? inc.significance : "";
  $("inc-significance").hidden = !narrated;
  for (const id of ["conf-sec", "disp-sec", "src-sec"]) $(id).hidden = !narrated;

  if (narrated) {
    $("inc-confidence").textContent = inc.confidence ? CONFIDENCE[inc.confidence]
      : "Not rated. This is one of three pilot records written before ratings were introduced.";

    const disputed = $("inc-disputed");
    disputed.replaceChildren();
    if (inc.contested) disputed.append(el("div", { class: "disputed-item" }, el("span", { class: "label", text: "Between sources" }), el("p", { text: inc.contested })));
    if (inc.discrepancy) disputed.append(el("div", { class: "disputed-item" }, el("span", { class: "label", text: "Against this archive\u2019s own listing" }), el("p", { text: inc.discrepancy })));
    if (!inc.contested && !inc.discrepancy) {
      disputed.append(el("p", { text: inc.pilot
        ? "Not assessed. Pilot records were written before disagreements between sources were recorded."
        : "Nothing noted. The cited sources did not differ on dates, amounts or what happened, and none conflicts with this archive\u2019s listing." }));
    }

    const list = $("inc-sources");
    list.replaceChildren();
    for (const s of inc.sources) {
      const bits = [s.publisher, s.kind === "primary" ? "affected party\u2019s own report" : s.kind === "official" ? "official document" : s.kind === "independent" ? "independent" : null, s.accessed ? `read ${s.accessed}` : null].filter(Boolean);
      list.append(el("li", null, extLink(s.url, s.label), el("span", { class: "meta", text: bits.join(" \u00b7 ") }), s.supports ? el("span", { class: "supports", text: "Supports: " + s.supports }) : null));
    }
  }

  // verification (only when the ledger was present at build time)
  const v = inc.verification;
  $("ver-sec").hidden = !v;
  if (v) {
    const explain = RELATIONSHIP[v.relationship];
    $("inc-verify").replaceChildren(
      el("dt", { text: "Transaction" }), el("dd", { text: `${cap(v.disposition)}. ${cap(v.reason)}.` }),
      el("dt", { text: "Link to event" }), el("dd", { text: explain ? explain(v) : cap(v.relationship) + "." }),
    );
    const scope = $("inc-verify-scope");
    scope.replaceChildren("An automated check, run separately from the listing. It covers the transaction only: not the account above, the amounts, the class or the artwork. ",
      extLink(`${REPO}/blob/main/creative/review/LEDGER.md`, "Full ledger"), ".");
  }

  // pager
  const link = (id, j, word) => {
    const a = $(id), other = incidents[j];
    a.href = "#i" + j;
    a.replaceChildren(el("span", { text: word }), el("strong", { text: other.label }));
  };
  link("prev", (i + incidents.length - 1) % incidents.length, "\u2190 Previous");
  link("next", (i + 1) % incidents.length, "Next \u2192");

  // strip of eight readings
  const strip = $("strip");
  if (strip.children.length === 0) {
    READINGS.forEach((name, k) => {
      const b = el("button", { type: "button" }, el("img", { alt: "", width: 1000, height: 1000, decoding: "async" }));
      b.addEventListener("click", () => {
        history.replaceState(null, "", "#t" + (state.current * EDITIONS + k));
        renderIncident(state.current, k, false);
      });
      strip.append(b);
    });
  }
  [...strip.children].forEach((b, k) => {
    b.setAttribute("aria-pressed", String(k === edition));
    b.setAttribute("aria-label", `Reading ${k + 1}, ${READINGS[k]}, token ${i * EDITIONS + k}`);
    if (b.dataset.i !== String(i)) { setArt(b.firstChild, inc, k, true); b.dataset.i = String(i); }
  });

  drawPlate();
  $("inc-token").textContent = `No. ${tokenId} \u00b7 Reading ${edition + 1} of 8, ${READINGS[edition]}`;
  tokenStatus(tokenId);
  if (focus) { window.scrollTo(0, 0); $("inc-title").focus({ preventScroll: true }); }
}

function drawPlate() {
  const inc = incidents[state.current], img = $("plate-img");
  setArt(img, inc, state.reading, state.paused);
  img.alt = altFor(inc, state.reading);
  $("plate-cap").textContent = `${READINGS[state.reading]} \u00b7 Reading ${state.reading + 1} of 8 \u00b7 Token ${state.current * EDITIONS + state.reading}`;
  const btn = $("motion-toggle");
  btn.textContent = state.paused ? "Play motion" : "Pause motion";
  btn.setAttribute("aria-pressed", String(state.paused));
}

// -------------------------------------------------------- token on-chain
let mintModule = null, tokenAsk = 0;
const loadMint = () => (mintModule ??= import("./mint.js"));
const SEQUENCE_NOTE = " Tokens are issued in a fixed order, so a mint returns the next one in that order, which may not be this one.";

async function tokenStatus(tokenId, ask) {
  const out = $("tok-status"), my = ++tokenAsk;
  if (!state.live && !ask) {
    out.textContent = `Token ${tokenId} on ${NET.name}. Not checked. This page reads from the network only when asked.`;
    return;
  }
  out.textContent = `Token ${tokenId}: asking ${NET.name}\u2026`;
  try {
    const m = await loadMint();
    const owner = await m.ownerOf(tokenId);
    state.live = true;
    if (my !== tokenAsk) return;
    out.textContent = owner
      ? `Token ${tokenId} has been issued. Held by ${owner}.`
      : `Token ${tokenId} has not been issued yet.` + SEQUENCE_NOTE;
  } catch (e) {
    if (my === tokenAsk) out.textContent = `Token ${tokenId}: could not be checked. ${shortError(e)}`;
  }
}
function shortError(e) {
  return String((e && (e.shortMessage || e.message)) || e).split("\n")[0].slice(0, 200);
}

// ------------------------------------------------------------ mint panel
function say(text, err) {
  $("m-status").textContent = text;
  $("m-status").className = "m-status" + (err ? " err" : "");
}
function showMintState(s) {
  $("m-supply").textContent = `${s.supply} of ${s.max}`;
  $("m-price").textContent = `${s.priceText} ETH each${NET.test ? " (test ETH)" : ""}`;
  if (s.account) $("m-you").textContent = `${s.account} \u00b7 minted ${s.mine} of ${s.perWallet}`;
  $("m-mint").disabled = !(s.account && s.open && s.left > 0);
  $("m-qty").options[1].disabled = s.account ? s.left < 2 : false;
  if (!s.locked) return "Minting has not opened yet.";
  if (s.supply >= s.max) return "All tokens have been issued.";
  if (s.account && s.left <= 0) return "This wallet has reached its limit of 2.";
  if (s.account && s.wrongChain) return `Your wallet is on another network. Mint will ask it to switch to ${NET.name}.`;
  return s.account ? "" : "Contract read. Connect a wallet to mint.";
}
async function showNext(m) {
  const ids = await m.nextIds();
  $("m-next").hidden = ids.length === 0;
  $("m-next-plates").replaceChildren(...ids.map((id) => {
    const inc = incidents[Math.floor(id / EDITIONS)], k = id % EDITIONS;
    const img = el("img", { alt: "", width: 1000, height: 1000, decoding: "async" });
    setArt(img, inc, k, true);
    return el("a", { class: "card", href: "#t" + id }, img, el("strong", { text: inc.label }), el("span", { text: `${READINGS[k]}, token ${id}` }));
  }));
}
function setupMint() {
  $("m-net").textContent = NET.name + (NET.test ? " (test network)" : "");
  $("m-testnote").hidden = !NET.test;
  const addr = $("m-addr");
  if (NET.explorer) addr.replaceChildren(extLink(`${NET.explorer}/address/${CONFIG.token}`, CONFIG.token)); else addr.textContent = CONFIG.token;
  const undeployed = /^0x0{40}$/i.test(CONFIG.token);
  if (undeployed) {
    say("The contract is not deployed yet.");
    for (const id of ["m-read", "m-connect", "tok-check"]) $(id).disabled = true;
    return;
  }
  const busy = async (btn, work) => {
    btn.disabled = true;
    try { await work(); } catch (e) { say(shortError(e), true); } finally { btn.disabled = false; }
  };
  $("m-read").addEventListener("click", (e) => busy(e.currentTarget, async () => {
    say(`Reading from ${NET.name}\u2026`);
    const m = await loadMint();
    say(showMintState(await m.readState()));
    await showNext(m);
    state.live = true;
  }));
  $("m-connect").addEventListener("click", (e) => busy(e.currentTarget, async () => {
    if (!window.ethereum) { say("No wallet was found in this browser. Install a wallet extension, or open this page inside a wallet app. Everything else on the page works without one.", true); return; }
    const m = await loadMint();
    say("Waiting for your wallet\u2026");
    const s = await m.connect(() => m.readState().then((x) => say(showMintState(x))).catch(() => {}));
    state.live = true;
    $("m-connect").textContent = "Connected";
    say(showMintState(s));
    await showNext(m);
  }));
  $("m-mint").addEventListener("click", async () => {
    const btn = $("m-mint");
    btn.disabled = true;
    try {
      const m = await loadMint();
      const ids = await m.mint(Number($("m-qty").value), (t) => say(t));
      say(`Minted token ${ids.join(" and ")}.`);
      for (const id of ids) {
        const inc = incidents[Math.floor(id / EDITIONS)], ed = id % EDITIONS;
        $("m-minted").append(el("li", null, el("a", { href: "#t" + id, text: `Token ${id}: ${inc ? inc.label : "?"}, reading ${ed + 1}, ${READINGS[ed]}` })));
      }
    } catch (e) { say("The mint was not completed. " + shortError(e), true); }
    try { const m = await loadMint(); const text = showMintState(await m.readState()); await showNext(m); if (text && !$("m-status").textContent.startsWith("Minted") && !$("m-status").classList.contains("err")) say(text); } catch { /* keep the message already shown */ }
  });
  $("tok-check").addEventListener("click", (e) => busy(e.currentTarget, () => tokenStatus(state.current * EDITIONS + state.reading, true)));
  $("tok-to-mint").addEventListener("click", () => { $("mint").scrollIntoView(); $("mint-h").setAttribute("tabindex", "-1"); $("mint-h").focus({ preventScroll: true }); });
}

// --------------------------------------------------------------- routing
function parseHash() {
  const m = /^#([it])(\d{1,4})$/.exec(location.hash);
  if (!m) return null;
  const n = Number(m[2]);
  if (m[1] === "i") return n < incidents.length ? { i: n, edition: state.reading } : null;
  return n < incidents.length * EDITIONS ? { i: Math.floor(n / EDITIONS), edition: n % EDITIONS } : null;
}
function showView(incidentView) {
  const atlas = $("view-atlas"), view = $("view-incident");
  if (incidentView && view.hidden) state.atlasScroll = window.scrollY;
  atlas.hidden = incidentView;
  view.hidden = !incidentView;
}
function route(first) {
  const target = parseHash();
  if (target) {
    showView(true);
    renderIncident(target.i, target.edition, true);
    return;
  }
  const hash = location.hash.slice(1);
  if (hash === "" || hash === "atlas" || /^[it]\d*$/.test(hash)) {
    const returning = !$("view-incident").hidden;
    showView(false);
    document.title = "POSTMORTEM";
    state.current = null;
    if (returning) {
      setReading(state.reading); // the Atlas follows the reading last looked at
      window.scrollTo(0, state.atlasScroll);
      const t = tiles.find((x) => x.a.getAttribute("href") === $("back-link").dataset.from);
      if (t && !t.a.hidden) t.a.focus({ preventScroll: true });
    } else if (first && hash === "atlas") $("atlas").scrollIntoView();
    return;
  }
  // any other anchor (#mint, #made, #record) lives below both views: leave the view as it is
  const node = document.getElementById(hash);
  if (node && first) node.scrollIntoView();
}

// ------------------------------------------------------------------ boot
async function boot() {
  if (!window.RawGlitch) throw new Error("the drawing routine did not load");
  const [a, b] = await Promise.all([fetch("data/incidents.json"), fetch("data/meta.json")]);
  if (!a.ok || !b.ok) throw new Error("the incident data did not load");
  incidents = await a.json();
  meta = await b.json();

  buildAtlas();
  buildLead();
  buildGuide();
  setupMint();

  const c = meta.counts, unrated = c.narrated - c.confidence.high - c.confidence.medium - c.confidence.low;
  $("record-counts").textContent = `Of ${meta.incidents} accounts, ${c.confidence.high} are rated high, ${c.confidence.medium} medium and ${c.confidence.low} low`
    + (unrated ? `; ${unrated} pilot records are not rated` : "") + (c.pending ? `; ${c.pending} are still open` : "")
    + `. ${c.contested} carry a note on a disagreement between sources, and ${c.discrepancy} a note against this archive\u2019s own listing.`;
  if (meta.ledger) {
    const d = meta.ledger.counts.disposition;
    const rest = Object.entries(d).filter(([k, n]) => k !== "approved" && n > 0).map(([k, n]) => `${n} ${k}`);
    $("record-ledger").replaceChildren(`A separate automated check looked up every transaction on its own network through two independently run sources. ${d.approved || 0} passed`
      + (rest.length ? `; ${rest.join(", ")}` : "") + ". It covers the transaction, not the account. ", extLink(`${REPO}/blob/main/creative/review/LEDGER.md`, "Ledger"), ".");
    $("record-ledger").hidden = $("record-ledger-h").hidden = false;
  }

  $("motion-toggle").addEventListener("click", () => { state.paused = !state.paused; drawPlate(); });
  reducedMotion.addEventListener?.("change", (e) => { state.paused = e.matches; if (state.current !== null) drawPlate(); });
  document.addEventListener("keydown", (e) => {
    if (state.current === null || e.altKey || e.ctrlKey || e.metaKey || e.shiftKey) return;
    if (/^(INPUT|SELECT|TEXTAREA|BUTTON)$/.test(e.target.tagName)) return;
    if (e.key === "ArrowLeft") $("prev").click();
    if (e.key === "ArrowRight") $("next").click();
  });
  window.addEventListener("hashchange", () => route(false));
  route(true);
}

boot().catch((e) => {
  const p = el("p", { class: "note", role: "alert", text: "This page could not start: " + shortError(e) + ". If you opened the file directly, serve the folder over http instead." });
  $("wall").before(p);
});
