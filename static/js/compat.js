// Compatibility page: the pickers submit on change, and the filters (type, brand, answer) show and
// hide the rows of the table.
(() => {
  function init() {
    const bar = document.getElementById("comp-filter");
    const table = document.getElementById("compat-table");
    if (!bar || !table || bar.dataset.ready) return;
    bar.dataset.ready = "1";
    bar.querySelector("select[data-autosubmit]")?.addEventListener("change", e => e.target.form.requestSubmit());
    const rows = [...table.querySelectorAll(".crow[data-status]")];
    const apply = () => {
      let shown = 0;
      for (const r of rows) {
        const show = f.has("status", r.dataset.status) && f.has("brand", r.dataset.brand) && (r.dataset.kind == null || f.has("kind", r.dataset.kind));
        r.hidden = !show; if (show) shown++;
      }
      document.getElementById("compat-empty").hidden = shown > 0;
    };
    const f = PillFilter(bar, apply);
    apply();
  }
  document.addEventListener("DOMContentLoaded", init);
  document.addEventListener("htmx:load", init);
})();
