// Brand and model filter above the bike tiles. It only shows and hides tiles (and tells the charts
// to redraw): a hidden bike keeps its tick, its number and its colour. What is switched OFF is
// remembered in the browser (localStorage), so a new brand or model starts visible.
// One brand among the matches: its model families are plain pills. Two or more: a pill for each
// brand, with an arrow that opens that brand's families.
(() => {
  let KEY = "bikefit.filter";          // the Geometry page keeps its own (data-key on the filter box)
  let off = { brands: [], families: [], types: [] };       // families as "Brand|Family"
  let open = null;                              // brand whose families are showing

  const load = () => {
    try { const v = JSON.parse(localStorage.getItem(KEY)); if (v && Array.isArray(v.brands) && Array.isArray(v.families)) return { types: [], ...v }; } catch (e) {}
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

  function catalog(tiles) {                     // brand -> [family, ...] in tile order
    const c = new Map();
    for (const t of tiles) {
      const b = t.dataset.brand, f = t.dataset.family;
      if (!c.has(b)) c.set(b, []);
      if (!c.get(b).includes(f)) c.get(b).push(f);
    }
    return c;
  }

  function apply(tiles) {
    let shown = 0;
    for (const t of tiles) {
      const hide = off.brands.includes(t.dataset.brand) || off.types.includes(t.dataset.type) || off.families.includes(t.dataset.brand + "|" + t.dataset.family);
      t.hidden = hide;
      if (!hide) shown++;
    }
    for (const g of document.querySelectorAll("[data-brand-group]")) g.hidden = !tiles.some(t => !t.hidden && g.contains(t));
    const empty = document.getElementById("filter-empty");
    if (empty) empty.hidden = shown > 0;
    document.dispatchEvent(new CustomEvent("bikefilter"));
  }

  function render(root, tiles) {
    const cat = catalog(tiles);
    root.textContent = "";
    const row = el("div", { class: "filter-row" }, null);
    const types = [...new Set(tiles.map(t => t.dataset.type).filter(Boolean))].sort();   // what the database has
    const pickBrand = !(cat.size === 1 && [...cat][0][1].length < 2);                  // else nothing to choose between
    const anyOff = off.brands.some(b => cat.has(b)) ||           // only what this page can show; the rest
      off.families.some(k => { const [b, f] = k.split("|"); return cat.has(b) && cat.get(b).includes(f); });   // stays remembered
    const refresh = () => { apply(tiles); render(root, tiles); };
    const famKeys = [...cat].flatMap(([b, fs]) => fs.map(f => b + "|" + f));
    const setAll = on => {                                       // only what this page can show
      off.brands = off.brands.filter(b => !cat.has(b));
      off.families = off.families.filter(k => !famKeys.includes(k));
      if (!on) { if (cat.size === 1) off.families.push(...famKeys); else off.brands.push(...cat.keys()); }
      save(); refresh();
    };
    if (pickBrand) for (const [label, on] of [["All", true], ["None", false]]) {
      const b = el("button", { type: "button", class: "pill pill-all", "aria-pressed": "false" }, label);
      b.disabled = on ? !anyOff : (cat.size === 1 ? famKeys.every(k => off.families.includes(k)) : [...cat.keys()].every(x => off.brands.includes(x)));
      b.addEventListener("click", () => setAll(on));
      row.appendChild(b);
    }

    if (cat.size === 1) {
      const [brand, fams] = [...cat][0];
      if (pickBrand) for (const f of fams) {
        const key = brand + "|" + f;
        const b = el("button", { type: "button", class: "pill", "aria-pressed": String(!off.families.includes(key)) }, f);
        b.addEventListener("click", () => { toggle(off.families, key); save(); refresh(); });
        row.appendChild(b);
      }
    } else {
      for (const [brand, fams] of cat) {
        const brandOn = !off.brands.includes(brand);
        const offFams = fams.filter(f => off.families.includes(brand + "|" + f)).length;
        const group = el("span", { class: "pill-group" });
        const label = brandOn && offFams ? `${brand} \u00b7 ${fams.length - offFams} of ${fams.length}` : brand;
        const b = el("button", { type: "button", class: "pill", "aria-pressed": String(brandOn) }, label);
        b.addEventListener("click", () => { toggle(off.brands, brand); save(); refresh(); });
        const a = el("button", { type: "button", class: "pill pill-arrow", "aria-expanded": String(open === brand),
                                 "aria-controls": "filter-models", "aria-label": `Models of ${brand}` });
        a.appendChild(el("span", { class: "chev", "aria-hidden": "true" }));
        a.addEventListener("click", () => { open = open === brand ? null : brand; render(root, tiles); });
        group.append(b, a);
        row.appendChild(group);
      }
    }
    if (pickBrand) root.appendChild(row);

    if (types.length > 1) {                                      // bike type: its own row, All and None included
      const trow = el("div", { class: "filter-row", "aria-label": "Bike type" }, null);
      const offHere = off.types.filter(x => types.includes(x));
      const setTypes = on => { off.types = off.types.filter(x => !types.includes(x)); if (!on) off.types.push(...types); save(); refresh(); };
      for (const [label, on] of [["All", true], ["None", false]]) {
        const b = el("button", { type: "button", class: "pill pill-all", "aria-pressed": "false" }, label);
        b.disabled = on ? offHere.length === 0 : offHere.length === types.length;
        b.addEventListener("click", () => setTypes(on));
        trow.appendChild(b);
      }
      for (const ty of types) {
        const b = el("button", { type: "button", class: "pill", "aria-pressed": String(!off.types.includes(ty)) }, ty.charAt(0).toUpperCase() + ty.slice(1));
        b.addEventListener("click", () => { toggle(off.types, ty); save(); refresh(); });
        trow.appendChild(b);
      }
      root.appendChild(trow);
    }

    if (cat.size > 1 && open && cat.has(open)) {
      const panel = el("div", { class: "filter-models", id: "filter-models", role: "group", "aria-label": `Models of ${open}` });
      for (const f of cat.get(open)) {
        const key = open + "|" + f;
        const b = el("button", { type: "button", class: "pill", "aria-pressed": String(!off.families.includes(key)) }, f);
        b.addEventListener("click", () => { toggle(off.families, key); save(); apply(tiles); render(root, tiles); });
        panel.appendChild(b);
      }
      root.appendChild(panel);
    }
    root.hidden = !pickBrand && types.length < 2;
  }

  function init() {
    const root = document.getElementById("bike-filter");
    if (!root) return;
    const tiles = [...document.querySelectorAll(".bike[data-brand], .miss[data-brand], .geo-tile[data-brand], details[data-brand][data-family]")];
    KEY = root.dataset.key || "bikefit.filter";
    open = null;
    off = load();
    apply(tiles);
    render(root, tiles);
    root.onkeydown = e => { if (e.key === "Escape" && open) { open = null; render(root, tiles); } };
  }

  document.addEventListener("DOMContentLoaded", init);
  document.addEventListener("htmx:load", e => { if (e.target === document.body || e.target.querySelector?.("#bike-filter")) init(); });
})();
