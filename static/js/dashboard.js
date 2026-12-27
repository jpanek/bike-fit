// The dashboard plots on the results page. This file only draws and toggles: every number it
// draws (points, differences, tolerance) comes from the server as JSON (bikefit/plot.py).
// Coordinates are mm from the bottom bracket: x forward, y up. The SVGs are drawn at their real
// pixel size, so text stays the same size whatever the page width.
(() => {
  const NS = "http://www.w3.org/2000/svg";
  const NICE = [12, 15, 20, 30, 40, 60, 80, 120, 160, 240, 320];     // half-widths (mm) of the zoomed views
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
  // On the Geometry page a bike takes the first free colour when it is ticked (geometry.js keeps the map).
  const cls = id => "c" + ((((window.GeoColors && GeoColors.get(id)) || id) - 1) % COLORS + 1);
  const mm = v => { const a = Math.abs(v); return a < 1 ? Math.round(a * 10) / 10 : Math.round(a); };   // 0.5 stays 0.5, 4.2 becomes 4
  const signed = v => mm(v) === 0 ? "0" : (v > 0 ? "+" : "\u2212") + mm(v);

  function state() {
    const mode = (data && data.mode) || (document.querySelector('input[name="mode"]:checked') || {}).value || "adjusted";
    const ticked = new Set([...document.querySelectorAll(".tick:checked")].filter(t => !t.closest("[hidden]")).map(t => +t.value));
    const shown = data.setups.filter(s => ticked.has(s.id) && (data.compare || s[mode])).map(s => ({ id: s.id, st: s[mode], match: s.match !== false }));
    return { mode, shown, ids: ticked };
  }

  // Every chart fills the box CSS gives it and is drawn at that real pixel size.
  function prepare(svg) {
    const w = Math.floor(svg.clientWidth);
    svg.replaceChildren();
    svg.setAttribute("viewBox", `0 0 ${w} ${Math.floor(svg.clientHeight)}`);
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
  function badge(layers, p, n, placed, bounds, meta) {
    const [bx, by] = freeBadge(p[0], p[1], placed, bounds);
    placed.circles.push([bx, by, 10]);
    if (bx !== p[0] || by !== p[1]) {
      const u = svgEl("g", { class: cls(n) }, layers.under);
      svgEl("line", { x1: p[0], y1: p[1], x2: bx, y2: by, class: "leader" }, u);
      svgEl("circle", { cx: p[0], cy: p[1], r: 3.5, class: "mk-dot" }, u);
    }
    const g = svgEl("g", { class: cls(n) + " mark" + (meta.match === false ? " nomatch" : "") + (meta.off ? " off" : ""), tabindex: 0, role: "img", "data-id": n, "data-kind": meta.kind,
                           "data-dx": meta.d[0], "data-dy": meta.d[1], "data-flag": meta.flag || "", "aria-label": tipText(n, meta.kind, meta.d, meta.flag).replace("\n", ". ") }, layers.over);
    svgEl("circle", { cx: bx, cy: by, r: 10, class: "mk" }, g);
    text(g, bx, by + .5, n, "mk-n");
    svgEl("circle", { cx: bx, cy: by, r: 15, class: "hit-c" }, g);      // bigger target than the mark
    return [bx, by];
  }
  // Two lines: the bike, then the two signed differences from the fit (forward / up, mm).
  // Anything missing is left out.
  function tipText(id, kind, d, flag) {
    const s = data.setups[id - 1] || {};
    const title = [[s.brand, s.name].filter(Boolean).join(" "), s.size ? `size ${s.size}` : ""].filter(Boolean).join(", ");
    const second = flag ? `${signed(d[0])} forward, seatpost ${flag}` : `${signed(d[0])} / ${signed(d[1])} mm`;
    return `${title || "Bike"}${s.match === false ? " (no match)" : ""}\n${second}`;
  }
  const makeLayers = svg => ({ under: svgEl("g", {}, svg), over: svgEl("g", {}, svg) });

  // The faint neutral bike (from the server) behind everything, through the fitted S and H.
  // It is cut off at the bottom of the plot and fades out below the bottom bracket line.
  // `bikes` is [{bike: {lines, circles}, c: colour class or ""}]; the fade below the bottom bracket is
  // for the neutral bike only (the Geometry page draws whole bikes, wheels included).
  function drawBike(svg, X, Y, ylo, w, bikes, fade, sides) {
    const list = bikes || [{ bike: data.bike, c: "" }];
    if (!list.some(b => b.bike)) return;
    const defs = svgEl("defs", {}, svg);
    const clip = svgEl("clipPath", { id: "bike-clip" }, defs);
    svgEl("rect", { x: 0, y: 0, width: w, height: Y(ylo) }, clip);
    let holder = svg;
    if (sides) {      // cut the bike at the wheel axles: it fades out over the last bit before them
      const [a, b] = sides, fadeW = Math.min(60, (b - a) / 4);
      const grad = svgEl("linearGradient", { id: "bike-side-fade", gradientUnits: "userSpaceOnUse", x1: a, y1: 0, x2: b, y2: 0 }, defs);
      for (const [o, c] of [[0, "#000"], [fadeW / (b - a), "#fff"], [1 - fadeW / (b - a), "#fff"], [1, "#000"]]) svgEl("stop", { offset: o, "stop-color": c }, grad);
      const m = svgEl("mask", { id: "bike-side-mask", maskUnits: "userSpaceOnUse", x: 0, y: 0, width: w, height: Y(ylo) }, defs);
      svgEl("rect", { x: a, y: 0, width: b - a, height: Y(ylo), fill: "url(#bike-side-fade)" }, m);
      holder = svgEl("g", { mask: "url(#bike-side-mask)" }, svg);
    }
    let mask = null;
    if (fade !== false) {
      const grad = svgEl("linearGradient", { id: "bike-fade", gradientUnits: "userSpaceOnUse", x1: 0, y1: Y(60), x2: 0, y2: Y(ylo) }, defs);
      svgEl("stop", { offset: 0, "stop-color": "#fff" }, grad);
      svgEl("stop", { offset: 1, "stop-color": "#000" }, grad);
      const m = svgEl("mask", { id: "bike-mask", maskUnits: "userSpaceOnUse", x: 0, y: 0, width: w, height: Y(ylo) }, defs);
      svgEl("rect", { x: 0, y: 0, width: w, height: Y(ylo), fill: "url(#bike-fade)" }, m);
      mask = "url(#bike-mask)";
    }
    for (const { bike, c: colour } of list) {
      if (!bike) continue;
      const attrs = { class: "bike" + (colour ? " ride " + colour : ""), "clip-path": "url(#bike-clip)" };
      if (mask) { attrs.id = "bike-layer"; attrs.mask = mask; }
      const g = svgEl("g", attrs, holder);
      for (const [x1, y1, x2, y2, c] of bike.lines) svgEl("line", { x1: X(x1), y1: Y(y1), x2: X(x2), y2: Y(y2), class: "b-" + c }, g);
      for (const [cx, cy, r, c] of bike.circles) {
        const k = X(1) - X(0);                                   // px per mm
        svgEl("circle", { cx: X(cx), cy: Y(cy), r: r * k, class: "b-" + c }, g);
      }
    }
  }

  // ---- the whole side view ----
  // The Geometry page: no fit. The ticked bikes, each whole and in its colour, over the bottom bracket.
  function drawCompare(svg, view) {
    const bikes = view.shown.map(v => ({ bike: data.setups[v.id - 1].drawing, c: cls(v.id), id: v.id })).filter(b => b.bike);
    const xs = [0], ys = [0];
    for (const { bike } of bikes) {
      for (const [x1, y1, x2, y2] of bike.lines) { xs.push(x1, x2); ys.push(y1, y2); }
      for (const [cx, cy, r] of bike.circles) { xs.push(cx - r, cx + r); ys.push(cy - r, cy + r); }
    }
    if (!bikes.length) { xs.push(-450, 750); ys.push(-100, 1000); }
    const xmin = Math.min(...xs) - 30, xmax = Math.max(...xs) + 30, ymin = Math.min(...ys) - 30, ymax = Math.max(...ys) + 30;
    const left = 10, right = 10, top = 10, bottom = 10;
    const w = prepare(svg), h = Math.floor(svg.clientHeight);
    if (!w || !h) return;
    const k = Math.min((w - left - right) / (xmax - xmin), (h - top - bottom) / (ymax - ymin));
    const spareX = (w - left - right) - (xmax - xmin) * k, spareY = (h - top - bottom) - (ymax - ymin) * k;
    const X = x => left + spareX / 2 + (x - xmin) * k, Y = y => top + spareY / 2 + (ymax - y) * k;
    svgEl("line", { x1: 0, y1: Y(0), x2: w, y2: Y(0), class: "grid-major" }, svg);
    svgEl("line", { x1: X(0), y1: 0, x2: X(0), y2: h, class: "grid-major" }, svg);
    drawBike(svg, X, Y, ymin - spareY / 2 / k - 1000, w, bikes, false);
    svgEl("circle", { cx: X(0), cy: Y(0), r: 4, class: "bb" }, svg);
    if (bikes.length) {                                      // what each colour is, in the upper left
      const lg = svgEl("g", { class: "legend" }, svg);
      bikes.forEach(({ id, c }, i) => {
        const s = data.setups[id - 1], y = 18 + i * 20, g = svgEl("g", { class: c }, lg);
        svgEl("circle", { cx: 16, cy: y, r: 6, class: "mk" }, g);
        text(lg, 28, y, `${s.brand} ${s.name} \u00b7 ${s.size}`);
      });
    }
  }

  function drawMain(svg, view) {
    if (data.compare) return drawCompare(svg, view);
    const all = [data.fitted.h, data.fitted.s, [0, 0]];
    // The scale follows the matching bikes and whatever non-matching bike is ticked, so a far-off one
    // only moves it when it is asked for.
    for (const s of data.setups) if (s.match !== false || view.ids.has(s.id)) for (const m of ["adjusted", "stock"]) if (s[m]) { if (s[m].h) all.push(s[m].h); if (s[m].sreal || s[m].s) all.push(s[m].sreal || s[m].s); }
    // The sides are the wheel axles (the wheels fade out there), unless a fitted or ticked point lies beyond.
    const axles = ((data.bike && data.bike.circles) || []).filter(c => c[3] === "wheel").map(c => c[0]);
    const xs = all.map(p => p[0]).concat(axles);
    const xmin = Math.min(...xs) - 45, xmax = Math.max(...xs) + 45;
    const ymin = -35, ymax = Math.max(...all.map(p => p[1])) + 40;
    const left = 34, right = 10, top = 10, bottom = 26;
    const w0 = Math.floor(svg.clientWidth);
    if (!w0) return;
    // Narrow layouts take their height from the width (this ratio); the wide layout has a fixed height.
    const kw = (w0 - left - right) / (xmax - xmin);
    svg.parentElement.style.setProperty("--plot-ratio", w0 / ((ymax - ymin) * kw + top + bottom));
    const w = prepare(svg), h = Math.floor(svg.clientHeight);
    if (!h) return;
    // Equal axes. Spare width shows more range at the sides; that room is for the bike drawing later.
    const k = Math.min(kw, (h - top - bottom) / (ymax - ymin));
    const spareX = (w - left - right) - (xmax - xmin) * k, spareY = (h - top - bottom) - (ymax - ymin) * k;
    const X = x => left + spareX / 2 + (x - xmin) * k, Y = y => top + spareY / 2 + (ymax - y) * k;
    const xlo = xmin - spareX / 2 / k, xhi = xmax + spareX / 2 / k, ylo = ymin - spareY / 2 / k, yhi = ymax + spareY / 2 / k;
    hatch(svg, "hatch-main");
    const grid = svgEl("g", {}, svg);
    const every = k * 100 >= 40 ? 100 : 200;                  // label every 100 mm, or every 200 when narrow
    for (let x = Math.ceil(xlo / 100) * 100; x <= xhi; x += 100) {
      svgEl("line", { x1: X(x), y1: Y(yhi), x2: X(x), y2: Y(ylo), class: "grid-major" }, grid);
      if (x % every === 0) text(grid, X(x), Y(ylo) + 17, x, "dim-text");
    }
    for (let y = Math.ceil(ylo / 100) * 100; y <= yhi; y += 100) {
      svgEl("line", { x1: X(xlo), y1: Y(y), x2: X(xhi), y2: Y(y), class: "grid-major" }, grid);
      if (y % every === 0 && y > 0) { const t = text(grid, X(xlo) - 4, Y(y) + 4, y, "dim-text"); t.setAttribute("text-anchor", "start"); }
    }
    drawBike(svg, X, Y, ylo, w, null, true, axles.length ? [X(Math.min(...xs) - 15), X(Math.max(...xs) + 15)] : null);
    svgEl("line", { x1: X(0), y1: Y(yhi), x2: X(0), y2: Y(ylo), class: "axis" }, svg);
    svgEl("line", { x1: X(xlo), y1: Y(0), x2: X(xhi), y2: Y(0), class: "axis" }, svg);

    const [hx, hy] = data.fitted.h, [sx, sy] = data.fitted.s;
    for (const [px, py, nameX, nameY] of [[hx, hy, "Hx", "Hy"], [sx, sy, "Sx", "Sy"]]) {
      svgEl("line", { x1: X(0), y1: Y(py), x2: X(px), y2: Y(py), class: "guide" }, svg);
      svgEl("line", { x1: X(px), y1: Y(0), x2: X(px), y2: Y(py), class: "guide" }, svg);
      const lx = text(svg, X(0) + (px > 0 ? 5 : -5), Y(py) - 7, `${nameX} ${Math.abs(px)}`, "dim-text");   // by the axis, clear of the saddle and bars
      lx.setAttribute("text-anchor", px > 0 ? "start" : "end");
      const t = text(svg, X(px) + (px > 0 ? -7 : 7), (Y(0) + Y(py)) / 2, `${nameY} ${py}`, "dim-text");
      t.setAttribute("text-anchor", px > 0 ? "end" : "start");
    }
    svgEl("circle", { cx: X(0), cy: Y(0), r: 5, class: "bb" }, svg);
    text(svg, X(0) + 9, Y(0) + 15, "BB", "dim-text").setAttribute("text-anchor", "start");

    const layers = makeLayers(svg);
    const bounds = { w, h, x0: 4 }, placed = { circles: [], boxes: [] };
    for (const [px, py] of [[hx, hy], [sx, sy]]) {      // keep tags off the guide labels
      placed.boxes.push([px > 0 ? X(0) + 3 : X(0) - 57, Y(py) - 19, 54, 14]);
      placed.boxes.push([X(px) + (px > 0 ? -61 : 5), (Y(0) + Y(py)) / 2 - 8, 56, 14]);
    }
    const fitted = [["H", hx, hy], ["S", sx, sy]];
    for (const [name, x, y] of fitted) placed.circles.push([X(x), Y(y), 11]);
    for (const v of view.shown) for (const kind of ["h", "s"]) {
      const real = kind === "s" && v.st.sreal;          // a post that cannot reach: the saddle where it really sits
      const p = real || v.st[kind];
      if (p) badge(layers, [X(p[0]), Y(p[1])], v.id, placed, bounds, real
        ? { kind, d: v.st.dsreal, match: v.match, flag: v.st.sflag.text }
        : { kind, d: v.st["d" + kind], match: v.match });
    }
    for (const [name, x, y] of fitted) {
      svgEl("circle", { cx: X(x), cy: Y(y), r: 10, class: "fit-mark" }, svg);
      text(svg, X(x), Y(y) + .5, name, "fit-letter");
      tag(svg, X(x), Y(y), `Fitted ${name}`, { circles: placed.circles, boxes: placed.boxes }, bounds, "fit", 13);
    }
    // Legend of the ticked bikes in the empty lower part of the plot (not on a narrow screen).
    if (w >= 560 && view.shown.length) {
      const lg = svgEl("g", { class: "legend" }, svg);
      view.shown.forEach((v, i) => {
        const s = data.setups[v.id - 1], y = Y(0) - 22 - (view.shown.length - 1 - i) * 24, x = X(xlo) + 44;
        const c = svgEl("g", { class: cls(v.id) }, lg);
        svgEl("circle", { cx: x, cy: y, r: 9, class: "mk" }, c);
        text(c, x, y + .5, v.id, "mk-n");
        text(lg, x + 16, y, `${s.name} \u00b7 ${s.size}`);
      });
    }
  }

  // ---- zoomed view around the fitted S or H ----
  // The view is fitted to what is drawn (the fitted point, the tolerance box and the ticked bikes,
  // plus a small margin) with the same scale on both axes. The shorter side decides the scale; the
  // longer side just shows more of the grid around it.
  const STEPS = [1, 2, 5, 10, 20, 50, 100, 200, 500];
  function drawZoom(svg, kind, view) {
    const w0 = Math.floor(svg.clientWidth);
    if (!w0) return;
    const c = data.fitted[kind], [tx, ty] = data.tol[kind];
    const all = view.shown.filter(v => v.st[kind]);
    // A saddle whose seatpost cannot reach the fitted height is not drawn to scale: it sits at the
    // bottom or top edge with an arrow, and only its forward/back position counts for the range.
    const edge = v => kind === "s" && v.st.sflag;
    const items = all.filter(v => !edge(v)), flagged = all.filter(edge);
    const range = i => {
      const t = i === 0 ? tx : ty, vals = [0, -t, t, ...items.map(v => v.st["d" + kind][i])];
      if (i === 0) for (const v of flagged) vals.push(v.st.ds[0]);
      const lo = Math.min(...vals), hi = Math.max(...vals), pad = Math.max(2, (hi - lo) * 0.08);
      return [lo - pad, hi + pad];
    };
    const [xlo0, xhi0] = range(0), [ylo0, yhi0] = range(1);
    const left = 30, right = 8, top = 8, bottom = 20;
    const w = prepare(svg);
    const h = Math.floor(svg.clientHeight);
    if (!h) return;
    const pw = w - left - right, ph = h - top - bottom;
    const k = Math.min(pw / (xhi0 - xlo0), ph / (yhi0 - ylo0));
    const xmid = (xlo0 + xhi0) / 2, ymid = (ylo0 + yhi0) / 2;
    const xlo = xmid - pw / 2 / k, xhi = xmid + pw / 2 / k, ylo = ymid - ph / 2 / k, yhi = ymid + ph / 2 / k;
    const X = d => left + (d - xlo) * k, Y = d => top + (yhi - d) * k;
    const stepFor = kk => STEPS.find(st => st * kk >= 34) || STEPS[STEPS.length - 1];
    const sx = stepFor(k), sy = sx, kx = k, ky = k;
    hatch(svg, "hatch-" + kind);
    const gridG = svgEl("g", {}, svg);
    for (let d = Math.ceil(xlo / sx) * sx; d <= xhi; d += sx) {
      svgEl("line", { x1: X(d), y1: top, x2: X(d), y2: h - bottom, class: d === 0 ? "axis" : "grid-z" }, gridG);
      if (d !== 0) text(gridG, X(d), h - 6, signed(d), "dim-text");
    }
    for (let d = Math.ceil(ylo / sy) * sy; d <= yhi; d += sy) {
      svgEl("line", { x1: left, y1: Y(d), x2: w - right, y2: Y(d), class: d === 0 ? "axis" : "grid-z" }, gridG);
      if (d !== 0 && Y(d) > top + 10 && Y(d) < h - bottom - 6) { const t = text(gridG, left - 6, Y(d) + 4, signed(d), "dim-text"); t.setAttribute("text-anchor", "end"); }
    }
    svgEl("rect", { x: X(-tx), y: Y(ty), width: 2 * tx * kx, height: Math.max(2, 2 * ty * ky), class: "tol", fill: "url(#hatch-" + kind + ")" }, svg);
    const t = text(svg, w - right - 2, top + 12, `grid ${sx} mm`, "scale-text");
    t.setAttribute("text-anchor", "end");

    const layers = makeLayers(svg);
    const cx = X(0), cy = Y(0);
    const bounds = { w, h, x0: left + 2 }, placed = { circles: [[cx, cy, 11]], boxes: [] };
    for (const v of items) {
      const d = v.st["d" + kind];
      badge(layers, [X(d[0]), Y(d[1])], v.id, placed, bounds, { kind, d, match: v.match });
    }
    svgEl("circle", { cx, cy, r: 10, class: "fit-mark" }, svg);
    text(svg, cx, cy + .5, kind.toUpperCase(), "fit-letter");

    // The saddles that are off the chart: on a lane along the edge, label beside the mark, arrow outside it.
    const lanes = { "-1": [], "1": [] };
    const placedLanes = [];
    for (const v of flagged.slice().sort((a, b) => a.st.ds[0] - b.st.ds[0])) {
      const f = v.st.sflag, d = v.st.ds, x = Math.max(left + 14, Math.min(w - right - 14, X(d[0])));
      const lw = f.text.length * 6.4 + 18, onRight = x + 16 + lw < w - right;
      const box = onRight ? [x - 12, x + 16 + lw] : [x - 16 - lw, x + 12];
      const list = lanes[f.dir];
      let lane = 0;
      while (list.some(b => b.lane === lane && box[0] < b.box[1] + 4 && box[1] > b.box[0] - 4)) lane++;
      list.push({ lane, box });
      placedLanes.push({ v, f, d, x, lane, onRight });
    }
    // Lanes are 26 px apart, closer together when there are too many for the chart's height.
    const most = Math.max(0, ...placedLanes.map(p => p.lane)), step = Math.min(26, (h - top - bottom - 48) / Math.max(1, most));
    for (const { v, f, d, x, lane, onRight } of placedLanes) {
      const y = f.dir < 0 ? h - bottom - 24 - lane * step : top + 24 + lane * step;
      const g = svgEl("g", { class: cls(v.id) + " mark" + (v.match === false ? " nomatch" : ""), tabindex: 0, role: "img", "data-id": v.id, "data-kind": kind,
                             "data-dx": d[0], "data-dy": 0, "data-flag": f.text, "aria-label": tipText(v.id, kind, d, f.text).replace("\n", ". ") }, layers.over);
      svgEl("circle", { cx: x, cy: y, r: 10, class: "mk" }, g);
      text(g, x, y + .5, v.id, "mk-n");
      const ax = onRight ? x + 18 : x - 18;                          // an arrow pointing off the chart, then the words
      svgEl("path", { d: `M${ax - 4.5} ${y + f.dir * 3} L${ax + 4.5} ${y + f.dir * 3} L${ax} ${y - f.dir * 5} Z`, class: "edge-arrow" }, g);
      const t = text(g, onRight ? x + 27 : x - 27, y + .5, f.text, "edge-text");
      t.setAttribute("text-anchor", onRight ? "start" : "end");
      svgEl("circle", { cx: x, cy: y, r: 15, class: "hit-c" }, g);
    }
  }

  // ---- the floating label on a numbered mark: hover, keyboard focus or a tap ----
  let tipMark = null;
  function hideTip() {
    const tip = document.getElementById("chart-tip");
    if (tip) tip.hidden = true;
    if (tipMark) tipMark.classList.remove("on");
    document.querySelectorAll("[data-id].hl").forEach(t => t.classList.remove("hl"));
    tipMark = null;
  }
  function showTip(mark) {
    const tip = document.getElementById("chart-tip");
    if (!tip || !data) return;
    hideTip();
    tipMark = mark;
    mark.classList.add("on");
    const [title, line] = tipText(+mark.dataset.id, mark.dataset.kind, [+mark.dataset.dx, +mark.dataset.dy], mark.dataset.flag).split("\n");
    tip.replaceChildren();
    tip.append(Object.assign(document.createElement("strong"), { textContent: title }), Object.assign(document.createElement("span"), { textContent: line }));
    const box = mark.closest("svg").getBoundingClientRect();
    tip.style.maxWidth = Math.min(272, box.width - 8) + "px";                    // never wider than the chart
    tip.hidden = false;
    const m = mark.querySelector(".mk").getBoundingClientRect();
    const tw = tip.offsetWidth, th = tip.offsetHeight;
    let x = m.left + m.width / 2 - tw / 2, y = m.top - th - 8;
    if (y < box.top + 2) y = m.bottom + 8;                                       // no room above: go below
    x = Math.max(box.left + 4, Math.min(x, box.right - tw - 4));               // stay inside the chart
    y = Math.max(box.top + 2, Math.min(y, box.bottom - th - 2));
    tip.style.left = x + "px";
    tip.style.top = y + "px";
    const t = document.querySelector(`[data-id="${mark.dataset.id}"]`);
    if (t) t.classList.add("hl");
  }
  const markOf = e => e.target.closest && e.target.closest(".plot .mark");
  document.addEventListener("pointerover", e => { const m = markOf(e); if (m && e.pointerType === "mouse") showTip(m); });
  document.addEventListener("pointerout", e => { if (markOf(e) && e.pointerType === "mouse") hideTip(); });
  document.addEventListener("focusin", e => { const m = markOf(e); if (m) showTip(m); });
  document.addEventListener("focusout", e => { if (markOf(e)) hideTip(); });
  document.addEventListener("click", e => {                       // a tap on a phone
    const m = markOf(e);
    if (m && e.pointerType === "mouse") return;                    // the mouse already shows it on hover
    if (m && m !== tipMark) showTip(m); else hideTip();
  });
  document.addEventListener("scroll", hideTip, true);

  function draw() {
    if (!data) return;
    hideTip();
    document.body.dataset.mode = state().mode;
    const view = state();
    drawMain(document.getElementById("plot-main"), view);
    if (data.compare) return;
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
        const size = Math.floor(e.contentRect.width) + "x" + Math.floor(e.contentRect.height);
        if (lastWidth[e.target.id] !== size) { lastWidth[e.target.id] = size; again = true; }
      }
      if (again) draw();
    });
    for (const id of ["plot-main", "plot-s", "plot-h"]) { const e = document.getElementById(id); if (e) observer.observe(e); }
    draw();
  }

  document.addEventListener("bikefilter", draw);            // a brand or model was switched on or off
  document.addEventListener("change", e => {
    if (e.target.matches(".tick, input[name=mode]")) draw();
  });
  document.addEventListener("DOMContentLoaded", init);
  document.addEventListener("htmx:load", e => { if (e.target === document.body || e.target.querySelector?.("#plot-data")) init(); });
})();
