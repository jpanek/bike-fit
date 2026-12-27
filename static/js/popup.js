// The pop-up of a part. One piece of code for every page: anything with data-part="<anchor>" (and
// optionally data-focus="<frame id>") opens it. A page address with ?open=<anchor> (after a save)
// or #<anchor> (a link from the Bikes page) opens it too.
(() => {
  const dialog = () => document.getElementById("part-dialog");
  const here = () => { const u = new URL(location.href); u.searchParams.delete("open"); u.searchParams.delete("focus"); u.hash = ""; return u.pathname + u.search; };

  async function open(anchor, focus) {
    const d = dialog(); if (!d) return;
    const url = `/components/${encodeURIComponent(anchor)}/popup?next=${encodeURIComponent(here())}${focus ? "&focus=" + encodeURIComponent(focus) : ""}`;
    let html;
    try { const r = await fetch(url, { headers: { "HX-Request": "false" } }); if (!r.ok) return; html = await r.text(); } catch (e) { return; }
    d.innerHTML = html;
    d.classList.remove("confirm");
    if (!d.open) d.showModal();
    document.dispatchEvent(new CustomEvent("showpart", { detail: anchor }));
    d.querySelector(".fit.focus, .fit-add select")?.scrollIntoView?.({ block: "nearest" });
  }

  document.addEventListener("click", e => {
    const d = dialog();
    if (d && e.target === d) { d.close(); return; }                       // the backdrop
    if (e.target.closest("[data-close]")) { d?.close(); return; }
    const t = e.target.closest("[data-part]");
    if (t && !t.closest("dialog")) open(t.dataset.part, t.dataset.focus || "");
  });

  // A form with data-confirm="question" asks first, in the same dialog; "data-confirm-ok" names the button.
  let pending = null;
  document.addEventListener("submit", e => {
    const f = e.target, d = dialog();
    if (!d || !f.dataset.confirm || f === pending) return;
    e.preventDefault();
    pending = f;
    d.innerHTML = '<div class="pop"><h2 class="title" id="pop-title"></h2><div class="pop-actions">'
      + '<button type="button" class="btn btn-quiet btn-sm" data-close>Cancel</button>'
      + '<button type="button" class="btn btn-ink btn-sm" data-confirm-go></button></div></div>';
    d.querySelector("#pop-title").textContent = f.dataset.confirm;
    d.querySelector("[data-confirm-go]").textContent = f.dataset.confirmOk || "Yes";
    d.classList.add("confirm");
    d.showModal();
    d.querySelector("[data-close]").focus();
  });
  document.addEventListener("click", e => {
    if (!e.target.closest("[data-confirm-go]")) return;
    const f = pending; pending = null;
    dialog()?.close();
    if (f) f.submit();
  });
  document.addEventListener("close", e => { if (e.target.id === "part-dialog") pending = null; }, true);

  function init() {
    const u = new URL(location.href);
    const anchor = u.searchParams.get("open") || (/^#c-/.test(location.hash) ? decodeURIComponent(location.hash.slice(1)) : "");
    if (!anchor) return;
    const focus = u.searchParams.get("focus") || "";
    u.searchParams.delete("open"); u.searchParams.delete("focus"); u.hash = "";
    history.replaceState(null, "", u.pathname + u.search);
    open(anchor, focus);
  }
  document.addEventListener("DOMContentLoaded", init);
  document.addEventListener("htmx:load", e => { if (e.target === document.body) init(); });
})();
