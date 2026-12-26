// Components page: filter by type and brand. Several of each can be on at once; All and None
// switch every one of a row on or off. Also opens the card a link points to, even when a filter
// would hide it.
(() => {
  const bar = document.getElementById("comp-filter");
  if (!bar) return;
  const values = axis => [...bar.querySelectorAll(`[data-axis="${axis}"] .pill[data-value]`)].map(b => b.dataset.value);
  const sel = { kind: new Set(values("kind")), brand: new Set(values("brand")) };
  const apply = () => {
    for (const k of document.querySelectorAll(".comp-kind")) {
      let any = false;
      for (const bd of k.querySelectorAll(".comp-brand")) {
        const show = sel.kind.has(k.dataset.kind) && sel.brand.has(bd.dataset.brand);
        bd.hidden = !show; if (show) any = true;
      }
      k.hidden = !any;
    }
    for (const row of bar.querySelectorAll(".filter-row")) {
      const set = sel[row.dataset.axis], all = values(row.dataset.axis);
      for (const b of row.querySelectorAll(".pill[data-value]")) b.setAttribute("aria-pressed", String(set.has(b.dataset.value)));
      for (const b of row.querySelectorAll(".pill-all")) b.disabled = b.dataset.all === "1" ? set.size === all.length : set.size === 0;
    }
  };
  bar.addEventListener("click", e => {
    const b = e.target.closest(".pill"); if (!b) return;
    const axis = b.closest(".filter-row").dataset.axis;
    if (b.dataset.all != null) sel[axis] = new Set(b.dataset.all === "1" ? values(axis) : []);
    else if (sel[axis].has(b.dataset.value)) sel[axis].delete(b.dataset.value); else sel[axis].add(b.dataset.value);
    apply();
  });
  const goto = () => {
    const t = location.hash.length > 1 && document.getElementById(decodeURIComponent(location.hash.slice(1)));
    if (!t || !t.classList.contains("comp")) return;
    if (t.closest("[hidden]")) { sel.kind = new Set(values("kind")); sel.brand = new Set(values("brand")); apply(); }
    t.open = true; t.scrollIntoView({ block: "center" });
  };
  window.addEventListener("hashchange", goto);
  apply(); goto();
})();
