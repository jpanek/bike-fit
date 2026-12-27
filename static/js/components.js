// Components page: filter the rows by type and brand (the shared pill filter, several on at once).
(() => {
  function init() {
    const bar = document.getElementById("comp-filter");
    if (!bar || !document.querySelector(".comp-board") || bar.dataset.ready) return;
    bar.dataset.ready = "1";
    const apply = () => {
      for (const panel of document.querySelectorAll(".comp-panel")) {
        let any = false;
        for (const row of panel.querySelectorAll(".crow[data-brand]")) {
          const show = f.has("kind", panel.dataset.kind) && f.has("brand", row.dataset.brand);
          row.hidden = !show; if (show) any = true;
        }
        panel.hidden = !any;
      }
    };
    const f = PillFilter(bar, apply);
    apply();
    document.addEventListener("showpart", e => {          // a part opened from a link: make sure its row is visible
      const row = document.getElementById(e.detail);
      if (row && row.hidden) { f.setAll("kind", true); f.setAll("brand", true); }
      document.getElementById(e.detail)?.scrollIntoView({ block: "center" });
    });
  }
  document.addEventListener("DOMContentLoaded", init);
  document.addEventListener("htmx:load", init);
})();
