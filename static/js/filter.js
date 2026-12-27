// The bike filter above the bike tiles (fit, Geometry, Bikes): a search box, a brand row with the open
// brand's models underneath, and a bike type row. It only shows and hides tiles (and tells the charts
// to redraw): a hidden bike keeps its tick, its number and its colour.
// What is switched OFF (models, types) is remembered in the browser (localStorage), so a new brand,
// model or type starts visible. A brand has no state of its own: it follows its models (all on, some
// on, none on). Typing in the search box shows the matching bikes whatever is ticked, without touching
// the ticks; Enter ticks exactly those bikes; clearing the box brings the earlier ticks back.
(() => {
  // Typing finds bikes by brand, model or type in any order, ignoring case and accents (as on Compatibility).
  const norm = window.bikeNorm = t => t.normalize("NFD").replace(/[\u0300-\u036f]/g, "").toLowerCase();

  let KEY = "bikefit.filter";          // the Geometry page keeps its own (data-key on the filter box)
  let off = { brands: [], families: [], types: [] };   // families as "Brand|Family"; brands only from older versions
  let open = null;                                      // brand whose models are showing
  let query = "";

  const load = () => {
    try {
      const v = JSON.parse(localStorage.getItem(KEY));
      if (v && Array.isArray(v.families)) return { brands: Array.isArray(v.brands) ? v.brands : [], families: v.families, types: Array.isArray(v.types) ? v.types : [] };
    } catch (e) {}
    return { brands: [], families: [], types: [] };
  };
  const save = () => { try { localStorage.setItem(KEY, JSON.stringify(off)); } catch (e) {} };
  const el = (tag, attrs, text) => {
    const e = document.createElement(tag);
    for (const k in attrs || {}) e.setAttribute(k, attrs[k]);
    if (text != null) e.textContent = text;
    return e;
  };
  const toggle = (list, v) => { const i = list.indexOf(v); if (i < 0) list.push(v); else list.splice(i, 1); };
  const fkey = (b, f) => b + "|" + f;

  function catalog(tiles) {                     // brand -> [family, ...] in tile order
    const c = new Map();
    for (const t of tiles) {
      const b = t.dataset.brand, f = t.dataset.family;
      if (!c.has(b)) c.set(b, []);
      if (!c.get(b).includes(f)) c.get(b).push(f);
    }
    return c;
  }

  const searchKey = t => t._key || (t._key = norm([t.dataset.brand, t.dataset.family, t.dataset.type || "",
    (t.querySelector(".bike-title .model, .model-name") || {}).textContent || ""].join(" ")));
  const found = t => norm(query).split(/\s+/).filter(Boolean).every(w => searchKey(t).includes(w));

  function apply(tiles) {
    const searching = query.trim() !== "";
    let shown = 0;
    for (const t of tiles) {
      const hide = searching ? !found(t) : off.families.includes(fkey(t.dataset.brand, t.dataset.family)) || off.types.includes(t.dataset.type);
      t.hidden = hide;
      if (!hide) shown++;
    }
    for (const g of document.querySelectorAll("[data-brand-group]")) g.hidden = !tiles.some(t => !t.hidden && g.contains(t));
    const empty = document.getElementById("filter-empty");
    if (empty) empty.hidden = shown > 0;
    document.dispatchEvent(new CustomEvent("bikefilter"));
  }

  function render(pills, box, tiles) {
    const cat = catalog(tiles);
    const types = [...new Set(tiles.map(t => t.dataset.type).filter(Boolean))].sort();   // what the database has
    const famKeys = [...cat].flatMap(([b, fs]) => fs.map(f => fkey(b, f)));
    const isOff = k => off.families.includes(k);
    // A click on any filter ends a search, then changes the ticks.
    const act = fn => { if (query) { query = ""; box.value = ""; } fn(); save(); apply(tiles); render(pills, box, tiles); };
    const allNone = (disabledAll, disabledNone, setAll) => {
      const out = [];
      for (const [label, on, dis] of [["All", true, disabledAll], ["None", false, disabledNone]]) {
        const b = el("button", { type: "button", class: "pill pill-all", "aria-pressed": "false" }, label);
        b.disabled = dis;
        b.addEventListener("click", () => act(() => setAll(on)));
        out.push(b);
      }
      return out;
    };
    const modelPill = (brand, f) => {
      const k = fkey(brand, f);
      const b = el("button", { type: "button", class: "pill", "aria-pressed": String(!isOff(k)) }, f);
      b.addEventListener("click", () => act(() => toggle(off.families, k)));
      return b;
    };
    pills.textContent = "";

    const single = cat.size === 1;
    const pickBrand = !(single && [...cat][0][1].length < 2);        // else nothing to choose between
    if (pickBrand) {
      const row = el("div", { class: "filter-row" });
      const nOff = famKeys.filter(isOff).length;
      row.append(...allNone(nOff === 0, nOff === famKeys.length, on => {      // only what this page can show
        off.families = off.families.filter(k => !famKeys.includes(k));
        if (!on) off.families.push(...famKeys);
      }));
      if (single) {
        const [brand, fams] = [...cat][0];
        for (const f of fams) row.appendChild(modelPill(brand, f));
      } else {
        for (const [brand, fams] of cat) {
          const on = fams.filter(f => !isOff(fkey(brand, f))).length;
          const state = on === fams.length ? "true" : on ? "mixed" : "false";
          const group = el("span", { class: "pill-group" });
          const b = el("button", { type: "button", class: "pill", "aria-pressed": state }, state === "mixed" ? `${brand} ${on}/${fams.length}` : brand);
          b.addEventListener("click", () => act(() => {
            const ks = fams.map(f => fkey(brand, f));
            off.families = off.families.filter(k => !ks.includes(k));
            if (on === fams.length) off.families.push(...ks);
          }));
          const a = el("button", { type: "button", class: "pill pill-arrow", "aria-expanded": String(open === brand),
                                   "aria-controls": "filter-models", "aria-label": `Models of ${brand}` });
          a.appendChild(el("span", { class: "chev", "aria-hidden": "true" }));
          a.addEventListener("click", () => { open = open === brand ? null : brand; render(pills, box, tiles); });
          group.append(b, a);
          row.appendChild(group);
        }
      }
      pills.appendChild(row);
    }

    if (!single && open && cat.has(open)) {                          // the open brand's models, right under the brands
      const panel = el("div", { class: "filter-models", id: "filter-models", role: "group", "aria-label": `Models of ${open}` });
      for (const f of cat.get(open)) panel.appendChild(modelPill(open, f));
      pills.appendChild(panel);
    }

    if (types.length > 1) {                                          // bike type last: its own All and None
      const row = el("div", { class: "filter-row", role: "group", "aria-label": "Bike type" });
      const nOff = off.types.filter(x => types.includes(x)).length;
      row.append(...allNone(nOff === 0, nOff === types.length, on => {
        off.types = off.types.filter(x => !types.includes(x));
        if (!on) off.types.push(...types);
      }));
      for (const ty of types) {
        const b = el("button", { type: "button", class: "pill", "aria-pressed": String(!off.types.includes(ty)) }, ty.charAt(0).toUpperCase() + ty.slice(1));
        b.addEventListener("click", () => act(() => toggle(off.types, ty)));
        row.appendChild(b);
      }
      pills.appendChild(row);
    }
  }

  function init() {
    const root = document.getElementById("bike-filter");
    if (!root) return;
    const tiles = [...document.querySelectorAll(".bike[data-brand], .miss[data-brand], .geo-tile[data-brand], details[data-brand][data-family]")];
    KEY = root.dataset.key || "bikefit.filter";
    open = null; query = "";
    off = load();
    const cat = catalog(tiles);
    off.brands = off.brands.filter(b => {                              // an older version switched whole brands off
      if (!cat.has(b)) return true;                                   // not on this page: stays remembered
      for (const f of cat.get(b)) if (!off.families.includes(fkey(b, f))) off.families.push(fkey(b, f));
      return false;
    });
    save();

    root.textContent = "";
    const box = el("input", { type: "search", class: "filter-search", placeholder: "Search bikes", autocomplete: "off", spellcheck: "false", "aria-label": "Search bikes" });
    const pills = el("div", { class: "filter-pills" });
    root.append(box, pills);
    const clear = () => { query = ""; box.value = ""; apply(tiles); };
    box.addEventListener("input", () => { query = box.value; apply(tiles); });
    box.addEventListener("keydown", e => {
      if (e.key === "Escape" && query) { clear(); return; }
      if (e.key !== "Enter") return;
      e.preventDefault();
      const hits = tiles.filter(found);
      if (!query.trim() || !hits.length) return;
      const on = new Set(hits.map(t => fkey(t.dataset.brand, t.dataset.family)));      // tick exactly these bikes
      const keys = [...cat].flatMap(([b, fs]) => fs.map(f => fkey(b, f)));
      const types = new Set(tiles.map(t => t.dataset.type).filter(Boolean));
      off.families = off.families.filter(k => !keys.includes(k)).concat(keys.filter(k => !on.has(k)));
      off.types = off.types.filter(x => !types.has(x));
      query = ""; box.value = "";
      save(); apply(tiles); render(pills, box, tiles);
    });
    root.onkeydown = e => { if (e.key === "Escape" && open && e.target !== box) { open = null; render(pills, box, tiles); } };
    apply(tiles);
    render(pills, box, tiles);
    root.hidden = tiles.length === 0;
  }

  document.addEventListener("DOMContentLoaded", init);
  document.addEventListener("htmx:load", e => { if (e.target === document.body || e.target.querySelector?.("#bike-filter")) init(); });
})();
