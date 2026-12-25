// Folding: a link to an entry (Bikes page, a saved value) opens it and the groups around it;
// "Expand all" and "Collapse all" do what they say.
(() => {
  const openTarget = () => {
    const el = location.hash && document.getElementById(decodeURIComponent(location.hash.slice(1)));
    if (!el) return;
    for (let p = el; p; p = p.parentElement) if (p.tagName === "DETAILS") p.open = true;
    el.scrollIntoView({ block: "center" });
  };
  window.addEventListener("hashchange", openTarget);
  document.addEventListener("DOMContentLoaded", openTarget);
  document.addEventListener("htmx:load", openTarget);
  document.addEventListener("click", e => {
    const b = e.target.closest?.("[data-fold-all]");
    if (!b) return;
    const open = b.dataset.foldAll === "open";
    document.querySelectorAll("details.fold, details.assume").forEach(d => { d.open = open; });
  });
})();
