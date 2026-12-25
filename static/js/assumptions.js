// Assumptions page: while a value is being typed, ask the server (without saving anything)
// what it would change for the saved fits, and show that in one line under the field.
(() => {
  const timers = new WeakMap();
  document.addEventListener("input", e => {
    const form = e.target.closest?.(".assume-form");
    if (!form || e.target.name !== "value") return;
    clearTimeout(timers.get(form));
    const line = form.parentElement.querySelector(".preview");
    timers.set(form, setTimeout(async () => {
      try {
        const body = new FormData(form);
        const r = await fetch(form.dataset.preview, { method: "POST", body, headers: { "X-CSRF-Token": body.get("csrf") } });
        const d = await r.json();
        line.textContent = d.error ? d.error : d.lines.length ? "This would change: " + d.lines.slice(0, 4).join("; ") +
          (d.lines.length > 4 ? ` and ${d.lines.length - 4} more.` : ".") : "No saved fit changes.";
        line.classList.toggle("problem", !!d.error);
      } catch (err) { line.textContent = ""; }
    }, 350));
  });
})();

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
