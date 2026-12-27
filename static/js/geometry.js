// Geometry page: the brand filter shows and hides the models; a ticked bike (a frame in one size)
// takes the first free colour, goes onto the drawing (dashboard.js) and into the table below it.
// What is ticked is kept in the browser (localStorage) so it is still there on the next visit.
(() => {
  const KEY = "bikefit.geometry";
  const COLORS = 8;
  // label, key in setup.geo, unit
  const ROWS = [
    ["Stack", "stack", "mm"], ["Reach", "reach", "mm"], ["Stack / reach", "ratio", ""],
    ["Head tube angle", "hta", "°"], ["Seat tube angle", "sta", "°"],
    ["Seat tube length", "stl", "mm"], ["Head tube length", "htl", "mm"],
    ["Chainstay", "cs", "mm"], ["Wheelbase", "wb", "mm"], ["Bottom bracket drop", "bbd", "mm"],
    ["Stock stem / cockpit length", "stem", "mm"], ["Stock Hx", "hx", "mm"], ["Stock Hy", "hy", "mm"],
    ["Seatpost setback", "setback", "mm"],
  ];
  window.GeoColors = new Map();                                  // setup id -> colour number, read by dashboard.js
  const order = [];                                              // ticked ids, in the order ticked

  function init() {
    const root = document.getElementById("geo");
    if (!root || root.dataset.ready) return;
    root.dataset.ready = "1";
    const data = JSON.parse(document.getElementById("plot-data").textContent);
    const bar = document.getElementById("geo-filter");
    const chips = [...root.querySelectorAll(".geo-size")];
    const ticks = chips.map(c => c.querySelector(".tick"));
    const card = document.getElementById("geo-table-card"), table = document.getElementById("geo-table");
    GeoColors.clear(); order.length = 0;

    const chipOf = id => chips.find(c => +c.dataset.id === id);
    const el = (tag, text, cls) => { const e = document.createElement(tag); if (text != null) e.textContent = text; if (cls) e.className = cls; return e; };
    const num = v => v == null ? "–" : String(+v.toFixed(2));

    function paint() {
      for (const id of [...GeoColors.keys()]) if (!order.includes(id)) GeoColors.delete(id);
      for (const id of order) if (!GeoColors.has(id)) {
        const used = new Set(GeoColors.values());
        let n = 1; while (used.has(n) && n < COLORS) n++;
        GeoColors.set(id, n);
      }
      for (const chip of chips) chip.style.setProperty("--c", GeoColors.has(+chip.dataset.id) ? `var(--acc-${GeoColors.get(+chip.dataset.id)})` : "");
      const shown = order.filter(id => !chipOf(id).closest("[hidden]")).map(id => data.setups[id - 1]);   // a bike of a hidden brand keeps its tick but is left out
      card.hidden = !shown.length;
      table.replaceChildren();
      if (!shown.length) return;
      const head = table.createTHead().insertRow();
      head.append(el("th"));
      shown.forEach(s => {
        const th = el("th"), c = GeoColors.get(s.id);
        th.style.setProperty("--c", `var(--acc-${c})`);
        th.append(el("span", null, "sw"), `${s.brand} ${s.name}`, el("small", `Size ${s.size}`));
        head.append(th);
      });
      const body = table.createTBody();
      for (const [label, key, unit] of ROWS) {
        const tr = body.insertRow();
        tr.append(el("td", label));
        shown.forEach(s => {
          const td = el("td", num(s.geo[key]));
          if (unit && s.geo[key] != null) td.append(el("span", unit, "unit"));
          tr.append(td);
        });
      }
    }

    function save() {
      try { localStorage.setItem(KEY, JSON.stringify(order.map(id => chipOf(id).dataset.key))); } catch (e) {}
    }

    // Capture phase: the colour must be known before dashboard.js redraws on the same change.
    root.addEventListener("change", e => {
      const t = e.target.closest(".tick"); if (!t) return;
      const id = +t.value, i = order.indexOf(id);
      if (t.checked && i < 0) order.push(id);
      if (!t.checked && i >= 0) order.splice(i, 1);
      paint(); save();
    }, true);

    const f = PillFilter(bar, () => {
      for (const m of root.querySelectorAll(".geo-model")) m.hidden = !f.has("brand", m.dataset.brand);
      paint();
      document.dispatchEvent(new Event("bikefilter"));          // the drawing leaves out bikes that are hidden
    });

    try {
      for (const key of JSON.parse(localStorage.getItem(KEY)) || []) {
        const i = chips.findIndex(c => c.dataset.key === key);
        if (i >= 0) { ticks[i].checked = true; order.push(+chips[i].dataset.id); }
      }
    } catch (e) {}
    paint();
    document.dispatchEvent(new Event("bikefilter"));
  }
  document.addEventListener("DOMContentLoaded", init);
  document.addEventListener("htmx:load", init);
})();
