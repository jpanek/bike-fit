// The one filter used on Components and Compatibility: rows of pills, any number on at once, and
// All and None in each row. A row is `.filter-row[data-axis]`; its pills carry data-value and
// aria-pressed (the page decides which start on); All / None are `.pill-all[data-all="1|0"]`.
// PillFilter(bar, onChange) returns {has(axis, value), setAll(axis, on)}.
window.PillFilter = (bar, onChange) => {
  const rows = [...bar.querySelectorAll(".filter-row[data-axis]")];
  const pills = row => [...row.querySelectorAll(".pill[data-value]")];
  const sel = {};
  for (const row of rows) sel[row.dataset.axis] = new Set(pills(row).filter(b => b.getAttribute("aria-pressed") === "true").map(b => b.dataset.value));
  const paint = () => {
    for (const row of rows) {
      const set = sel[row.dataset.axis], all = pills(row);
      for (const b of all) b.setAttribute("aria-pressed", String(set.has(b.dataset.value)));
      for (const b of row.querySelectorAll(".pill-all")) b.disabled = b.dataset.all === "1" ? set.size === all.length : set.size === 0;
    }
  };
  const setAll = (axis, on) => {
    const row = rows.find(r => r.dataset.axis === axis);
    sel[axis] = new Set(on ? pills(row).map(b => b.dataset.value) : []);
    paint(); onChange();
  };
  bar.addEventListener("click", e => {
    const b = e.target.closest(".pill"); if (!b || !bar.contains(b)) return;
    const row = b.closest(".filter-row[data-axis]"); if (!row) return;
    const axis = row.dataset.axis;
    if (b.dataset.all != null) { setAll(axis, b.dataset.all === "1"); return; }
    if (sel[axis].has(b.dataset.value)) sel[axis].delete(b.dataset.value); else sel[axis].add(b.dataset.value);
    paint(); onChange();
  });
  paint();
  return { has: (axis, v) => !sel[axis] || sel[axis].has(v), setAll };
};
