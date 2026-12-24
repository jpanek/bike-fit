// The dashboard plots on the results page. This file only draws and toggles: every number it
// draws (points, differences, tolerance) comes from the server as JSON (bikefit/plot.py).
// Coordinates are mm from the bottom bracket: x forward, y up. The SVGs are drawn at their real
// pixel size, so text stays the same size whatever the page width.
(() => {
  const NS = "http://www.w3.org/2000/svg";
  const NICE = [15, 20, 30, 40, 60, 80, 120, 160, 240, 320];     // half-widths (mm) of the zoomed views
  const COLORS = 8;                                          // accents in theme.css (c1..c8)
  let data = null, observer = null, lastWidth = {};

  const svgEl = (name, attrs, parent) => {
    const e = document.createElementNS(NS, name);
    for (const k in attrs || {}) e.setAttribute(k, attrs[k]);
    if (parent) parent.appendChild(e);
    return e;
  };
  const text = (parent, x, y, str, cls) => {
    const t = svgEl("text", { x, y, class: cls || "" }, parent);
    t.textContent = str;
    return t;
  };
  const cls = id => "c" + (((id - 1) % COLORS) + 1);
  const signed = v => {
    const a = Math.abs(v), r = a < 1 ? (Math.round(a * 10) / 10) : Math.round(a);       // 0.5 stays 0.5, 4.2 becomes 4
    return r === 0 ? "0" : (v > 0 ? "+" : "\u2212") + r;
  };

  function state() {
    const mode = (document.querySelector('input[name="mode"]:checked') || {}).value || "adjusted";
    const ticked = new Set([...document.querySelectorAll(".tick:checked")].map(t => +t.value));
    const shown = data.setups.filter(s => ticked.has(s.id) && s[mode]).map(s => ({ id: s.id, st: s[mode] }));
    return { mode, shown };
  }

  // The main plot sets its own height from its width; the zoomed views fill the box CSS gives them.
  function prepare(svg, height) {
    const w = Math.floor(svg.clientWidth);
    svg.replaceChildren();
    if (height) svg.style.height = height + "px";
    svg.setAttribute("viewBox", `0 0 ${w} ${height || Math.floor(svg.clientHeight)}`);
    return w;
  }

  function hatch(svg, id) {
    const defs = svgEl("defs", {}, svg);
    const p = svgEl("pattern", { id, width: 6, height: 6, patternUnits: "userSpaceOnUse", patternTransform: "rotate(45)" }, defs);
    svgEl("line", { x1: 0, y1: 0, x2: 0, y2: 6, class: "hatch-line" }, p);
  }

  // Places badges and tags where they do not cover each other. `placed` collects circles and boxes.
  function freeBadge(x, y, placed, bounds) {
    const around = [[0, 0]];
    for (const r of [19, 30, 41]) for (let a = -45; a < 315; a += 30) {
      const rad = a * Math.PI / 180;
      around.push([r * Math.cos(rad), r * Math.sin(rad)]);
    }
    for (const [dx, dy] of around) {
      const cx = x + dx, cy = y + dy;
      if (cx < 10 || cy < 10 || cx > bounds.w - 10 || cy > bounds.h - 10) continue;
      if (placed.circles.every(c => Math.hypot(c[0] - cx, c[1] - cy) >= c[2] + 11)) return [cx, cy];
    }
    return [x, y];
  }
  function freeTag(x, y, w, h, placed, bounds, gap) {
    // Rings of positions around the point, nearest first; each has the tag's nearest edge on the ring.
    for (const r of [gap, gap + 18, gap + 40, gap + 70]) for (const a of [0, 180, 270, 90, 315, 225, 45, 135, 340, 200, 20, 160]) {
      const t = Math.cos(a * Math.PI / 180), u = Math.sin(a * Math.PI / 180);
      const bx = x + r * t - w * (0.5 - 0.5 * t), by = y + r * u - h * (0.5 - 0.5 * u);
      if (bx < (bounds.x0 || 2) || by < 2 || bx + w > bounds.w - 2 || by + h > bounds.h - 2) continue;
      const hitsBox = placed.boxes.some(b => bx < b[0] + b[2] + 3 && bx + w > b[0] - 3 && by < b[1] + b[3] + 3 && by + h > b[1] - 3);
      const hitsDisc = placed.circles.some(c => c[0] > bx - c[2] - 2 && c[0] < bx + w + c[2] + 2 && c[1] > by - c[2] - 2 && c[1] < by + h + c[2] + 2);
      if (!hitsBox && !hitsDisc) return [bx, by, r];
    }
    return [x + gap, y - h / 2, gap];
  }
  function tag(svg, x, y, str, placed, bounds, extra, gap, colorId) {
    const w = str.length * 7 + 20 + (colorId ? 10 : 0), h = 24;
    const [bx, by, r] = freeTag(x, y, w, h, placed, bounds, gap || 12);
    placed.boxes.push([bx, by, w, h]);
    if (r > (gap || 12) + 1) {       // moved away from its point: join them with a thin line
      const nx = Math.max(bx, Math.min(x, bx + w)), ny = Math.max(by, Math.min(y, by + h));
      svgEl("line", { x1: x, y1: y, x2: nx, y2: ny, class: "guide" }, svg);
    }
    const g = svgEl("g", { class: "tag" + (extra === "fit" ? " fit" : "") + (colorId ? " " + cls(colorId) : "") }, svg);
    svgEl("rect", { x: bx, y: by, width: w, height: h, rx: h / 2 }, g);
    if (colorId) svgEl("circle", { cx: bx + 12, cy: by + h / 2, r: 4.5, class: "tag-dot" }, g);
    text(g, bx + 10 + (colorId ? 10 : 0), by + h / 2 + .5, str);
    return g;
  }
  // Leaders and dots go in the lower layer so a badge is never covered by another one's dot.
  function badge(layers, p, n, placed, bounds) {
    const [bx, by] = freeBadge(p[0], p[1], placed, bounds);
    placed.circles.push([bx, by, 10]);
    if (bx !== p[0] || by !== p[1]) {
      const u = svgEl("g", { class: cls(n) }, layers.under);
      svgEl("line", { x1: p[0], y1: p[1], x2: bx, y2: by, class: "leader" }, u);
      svgEl("circle", { cx: p[0], cy: p[1], r: 3.5, class: "mk-dot" }, u);
    }
    const g = svgEl("g", { class: cls(n) }, layers.over);
    svgEl("circle", { cx: bx, cy: by, r: 10, class: "mk" }, g);
    text(g, bx, by + .5, n, "mk-n");
    return [bx, by];
  }
  const makeLayers = svg => ({ under: svgEl("g", {}, svg), over: svgEl("g", {}, svg) });

  // ---- the whole side view ----
  function drawMain(svg, view) {
    const all = [data.fitted.h, data.fitted.s, [0, 0]];
    for (const s of data.setups) for (const m of ["adjusted", "stock"]) if (s[m]) { if (s[m].h) all.push(s[m].h); if (s[m].s) all.push(s[m].s); }
    const xmin = Math.min(...all.map(p => p[0])) - 45, xmax = Math.max(...all.map(p => p[0])) + 45;
    const ymin = -35, ymax = Math.max(...all.map(p => p[1])) + 40;
    const left = 34, right = 8, top = 8, bottom = 26;
    const w0 = Math.floor(svg.clientWidth);
    if (!w0) return;
    const k = (w0 - left - right) / (xmax - xmin);
    const h = Math.round((ymax - ymin) * k + top + bottom);
    const w = prepare(svg, h);
    const X = x => left + (x - xmin) * k, Y = y => top + (ymax - y) * k;
    hatch(svg, "hatch-main");
    const grid = svgEl("g", {}, svg);
    const every = k * 100 >= 40 ? 100 : 200;                  // label every 100 mm, or every 200 when narrow
    for (let x = Math.ceil(xmin / 100) * 100; x <= xmax; x += 100) {
      svgEl("line", { x1: X(x), y1: Y(ymax), x2: X(x), y2: Y(ymin), class: "grid-major" }, grid);
      if (x % every === 0) text(grid, X(x), Y(ymin) + 17, x, "dim-text");
    }
    for (let y = Math.ceil(ymin / 100) * 100; y <= ymax; y += 100) {
      svgEl("line", { x1: X(xmin), y1: Y(y), x2: X(xmax), y2: Y(y), class: "grid-major" }, grid);
      if (y % every === 0 && y > 0) { const t = text(grid, left - 8, Y(y) + 4, y, "dim-text"); t.setAttribute("text-anchor", "end"); }
    }
    // The bike drawing (bikefit/drawing.py) goes in this layer later, under the guides and markers.
    svgEl("g", { id: "bike-layer" }, svg);
    svgEl("line", { x1: X(0), y1: Y(ymax), x2: X(0), y2: Y(ymin), class: "axis" }, svg);
    svgEl("line", { x1: X(xmin), y1: Y(0), x2: X(xmax), y2: Y(0), class: "axis" }, svg);

    const [hx, hy] = data.fitted.h, [sx, sy] = data.fitted.s;
    for (const [px, py, nameX, nameY] of [[hx, hy, "Hx", "Hy"], [sx, sy, "Sx", "Sy"]]) {
      svgEl("line", { x1: X(0), y1: Y(py), x2: X(px), y2: Y(py), class: "guide" }, svg);
      svgEl("line", { x1: X(px), y1: Y(0), x2: X(px), y2: Y(py), class: "guide" }, svg);
      text(svg, (X(0) + X(px)) / 2, Y(py) - 7, `${nameX} ${Math.abs(px)}`, "dim-text");
      const t = text(svg, X(px) + (px > 0 ? -7 : 7), (Y(0) + Y(py)) / 2, `${nameY} ${py}`, "dim-text");
      t.setAttribute("text-anchor", px > 0 ? "end" : "start");
    }
    svgEl("circle", { cx: X(0), cy: Y(0), r: 5, class: "bb" }, svg);
    text(svg, X(0) + 9, Y(0) + 15, "BB", "dim-text").setAttribute("text-anchor", "start");

    const layers = makeLayers(svg);
    const bounds = { w, h, x0: left + 2 }, placed = { circles: [], boxes: [] };
    for (const [px, py] of [[hx, hy], [sx, sy]]) {      // keep tags off the guide labels
      placed.boxes.push([(X(0) + X(px)) / 2 - 26, Y(py) - 19, 52, 14]);
      placed.boxes.push([X(px) + (px > 0 ? -61 : 5), (Y(0) + Y(py)) / 2 - 8, 56, 14]);
    }
    const fitted = [["H", hx, hy], ["S", sx, sy]];
    for (const [name, x, y] of fitted) placed.circles.push([X(x), Y(y), 11]);
    for (const v of view.shown) for (const kind of ["h", "s"]) {
      const p = v.st[kind];
      if (p) badge(layers, [X(p[0]), Y(p[1])], v.id, placed, bounds);
    }
    for (const [name, x, y] of fitted) {
      svgEl("circle", { cx: X(x), cy: Y(y), r: 10, class: "fit-mark" }, svg);
      text(svg, X(x), Y(y) + .5, name, "fit-letter");
      tag(svg, X(x), Y(y), `Fitted ${name}`, { circles: placed.circles, boxes: placed.boxes }, bounds, "fit", 13);
    }
  }

  // ---- zoomed view around the fitted S or H ----
  function drawZoom(svg, kind, view) {
    const w0 = Math.floor(svg.clientWidth);
    if (!w0) return;
    const c = data.fitted[kind], tol = data.tolerance;
    const items = view.shown.filter(v => v.st[kind]);
    let far = tol;
    for (const v of items) far = Math.max(far, ...v.st["d" + kind].map(Math.abs));
    const R = NICE.find(r => r >= far * 1.35) || NICE[NICE.length - 1];
    const left = 32, right = 8, top = 8, bottom = 22;
    const w = prepare(svg);
    const h = Math.floor(svg.clientHeight);
    if (!h) return;
    // Equal scale on both axes: R mm must fit the shorter side, the longer side shows more.
    const k = Math.min((w - left - right) / (2 * R), (h - top - bottom) / (2 * R));
    const xHalf = (w - left - right) / 2 / k, yHalf = (h - top - bottom) / 2 / k;
    const cx = left + (w - left - right) / 2, cy = top + (h - top - bottom) / 2;
    const X = d => cx + d * k, Y = d => cy - d * k;
    const step = R <= 30 ? 5 : R <= 60 ? 10 : R <= 120 ? 20 : 40;
    hatch(svg, "hatch-" + kind);
    const gridG = svgEl("g", {}, svg);
    for (let d = -Math.floor(xHalf / step) * step; d <= xHalf; d += step) {
      svgEl("line", { x1: X(d), y1: Y(yHalf), x2: X(d), y2: Y(-yHalf), class: d === 0 ? "axis" : "grid-major" }, gridG);
      if (d % (2 * step) === 0 && d !== 0) text(gridG, X(d), h - 6, signed(d), "dim-text");
    }
    for (let d = -Math.floor(yHalf / step) * step; d <= yHalf; d += step) {
      svgEl("line", { x1: X(-xHalf), y1: Y(d), x2: X(xHalf), y2: Y(d), class: d === 0 ? "axis" : "grid-major" }, gridG);
      if (d % (2 * step) === 0 && d !== 0) { const t = text(gridG, left - 6, Y(d) + 4, signed(d), "dim-text"); t.setAttribute("text-anchor", "end"); }
    }
    svgEl("rect", { x: X(-tol), y: Y(tol), width: 2 * tol * k, height: 2 * tol * k, class: "tol", fill: "url(#hatch-" + kind + ")" }, svg);
    const t = text(svg, w - right - 2, top + 12, `grid ${step} mm`, "scale-text");
    t.setAttribute("text-anchor", "end");

    const layers = makeLayers(svg);
    const bounds = { w, h, x0: left + 2 }, placed = { circles: [[cx, cy, 11]], boxes: [] };
    const put = [];
    for (const v of items) {
      const d = v.st["d" + kind];
      const pos = badge(layers, [X(d[0]), Y(d[1])], v.id, placed, bounds);
      put.push([pos, d, v.id]);
    }
    svgEl("circle", { cx, cy, r: 10, class: "fit-mark" }, svg);
    text(svg, cx, cy + .5, kind.toUpperCase(), "fit-letter");
    for (const [pos, d, id] of put) tag(svg, pos[0], pos[1], `${signed(d[0])} / ${signed(d[1])}`, placed, bounds, null, 13, id);
  }

  function draw() {
    if (!data) return;
    document.body.dataset.mode = state().mode;
    const view = state();
    drawMain(document.getElementById("plot-main"), view);
    drawZoom(document.getElementById("plot-s"), "s", view);
    drawZoom(document.getElementById("plot-h"), "h", view);
  }

  function init() {
    const node = document.getElementById("plot-data");
    if (observer) observer.disconnect();
    data = node ? JSON.parse(node.textContent) : null;
    document.body.dataset.mode = "adjusted";
    if (!data) return;
    lastWidth = {};
    observer = new ResizeObserver(entries => {
      let again = false;
      for (const e of entries) {
        const size = e.target.id === "plot-main" ? Math.floor(e.contentRect.width)
                   : Math.floor(e.contentRect.width) + "x" + Math.floor(e.contentRect.height);
        if (lastWidth[e.target.id] !== size) { lastWidth[e.target.id] = size; again = true; }
      }
      if (again) draw();
    });
    for (const id of ["plot-main", "plot-s", "plot-h"]) observer.observe(document.getElementById(id));
    draw();
  }

  document.addEventListener("change", e => {
    if (e.target.matches(".tick, input[name=mode]")) draw();
  });
  document.addEventListener("DOMContentLoaded", init);
  document.addEventListener("htmx:load", e => { if (e.target === document.body || e.target.querySelector?.("#plot-data")) init(); });
})();
