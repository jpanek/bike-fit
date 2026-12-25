// Components page: filter by type and brand (single choice each, "All" clears), and open the card a
// link points to, even when a filter would hide it.
(() => {
  const bar = document.getElementById("comp-filter");
  if (!bar) return;
  const sel = { kind: "", brand: "" };
  const apply = () => {
    for (const k of document.querySelectorAll(".comp-kind")) {
      let any = false;
      for (const bd of k.querySelectorAll(".comp-brand")) {
        const show = (!sel.kind || k.dataset.kind === sel.kind) && (!sel.brand || bd.dataset.brand === sel.brand);
        bd.hidden = !show; if (show) any = true;
      }
      k.hidden = !any;
    }
    for (const row of bar.querySelectorAll(".filter-row"))
      for (const b of row.querySelectorAll(".pill")) b.setAttribute("aria-pressed", String(b.dataset.value === sel[row.dataset.axis]));
  };
  bar.addEventListener("click", e => {
    const b = e.target.closest(".pill"); if (!b) return;
    sel[b.closest(".filter-row").dataset.axis] = b.dataset.value; apply();
  });
  const goto = () => {
    const t = location.hash.length > 1 && document.getElementById(decodeURIComponent(location.hash.slice(1)));
    if (!t || !t.classList.contains("comp")) return;
    if (t.closest("[hidden]")) { sel.kind = ""; sel.brand = ""; apply(); }
    t.open = true; t.scrollIntoView({ block: "center" });
  };
  window.addEventListener("hashchange", goto);
  apply(); goto();
})();
