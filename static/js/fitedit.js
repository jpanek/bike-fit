// Fit page: "Edit numbers" turns the four figures into fields. A changed number reloads the page
// with it in the address, so the matches and plots follow; only the Save button writes it down.
(() => {
  document.addEventListener("click", e => {
    const b = e.target.closest?.("[data-edit-numbers]");
    if (!b) return;
    const form = document.getElementById("numbers");
    const on = form.toggleAttribute("data-editing");
    b.textContent = on ? "Done" : "Edit numbers";
    if (on) form.querySelector(".num-input")?.focus();
  });
  document.addEventListener("change", e => {
    const f = e.target.closest?.(".figures-form");
    if (f && e.target.matches(".num-input")) f.requestSubmit();
  });
  document.addEventListener("htmx:afterSettle", () => {
    const b = document.querySelector("[data-edit-numbers]");
    if (b) b.textContent = document.getElementById("numbers").hasAttribute("data-editing") ? "Done" : "Edit numbers";
  });
})();
