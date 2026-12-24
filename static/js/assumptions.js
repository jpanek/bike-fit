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
