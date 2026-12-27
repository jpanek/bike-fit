// Compatibility page: the picker at the top is a box you can type in (it replaces the plain list
// that the page sends, which stays as it is without JavaScript), and the filters (type, brand,
// answer) show and hide the rows of the table.
(() => {
  // Typing finds entries by brand or model in any order, ignoring case and accents.
  const norm = window.bikeNorm || (t => t.normalize("NFD").replace(/[\u0300-\u036f]/g, "").toLowerCase());   // the same one as the bike filter

  function combo(select) {
    const entries = [];                                        // {value, label, group, key}
    for (const o of select.options) entries.push({ value: o.value, label: o.textContent.trim(), group: o.parentElement.label || "", key: norm(o.textContent) });
    const current = entries.find(e => e.value === select.value) || entries[0];
    const id = "combo-" + select.name;
    const wrap = document.createElement("div"); wrap.className = "combo";
    const input = document.createElement("input");
    Object.assign(input, { type: "text", autocomplete: "off", spellcheck: false, value: current.label });
    input.className = "combo-input"; input.id = id;
    input.setAttribute("role", "combobox"); input.setAttribute("aria-autocomplete", "list");
    input.setAttribute("aria-expanded", "false"); input.setAttribute("aria-controls", id + "-list");
    input.setAttribute("aria-label", select.getAttribute("aria-label") || "");
    const hidden = document.createElement("input");
    Object.assign(hidden, { type: "hidden", name: select.name, value: current.value });
    const list = document.createElement("ul"); list.className = "combo-list"; list.id = id + "-list"; list.hidden = true;
    list.setAttribute("role", "listbox"); list.setAttribute("aria-label", select.getAttribute("aria-label") || "");
    wrap.append(input, hidden, list);
    select.replaceWith(wrap);

    let shown = [], active = -1;
    const close = () => { list.hidden = true; input.setAttribute("aria-expanded", "false"); input.removeAttribute("aria-activedescendant"); active = -1; };
    const setActive = n => {
      active = n;
      list.querySelectorAll("[role=option]").forEach((li, i) => {
        li.setAttribute("aria-selected", String(i === n));
        if (i === n) { input.setAttribute("aria-activedescendant", li.id); li.scrollIntoView({ block: "nearest" }); }
      });
    };
    const pick = e => {
      hidden.value = e.value; input.value = e.label; close();
      if (e.value !== current.value) hidden.form.requestSubmit();
    };
    const render = typed => {
      const tokens = typed ? norm(typed).split(/\s+/).filter(Boolean) : [];
      shown = entries.filter(e => tokens.every(t => e.key.includes(t)));
      list.textContent = ""; let group = null;
      shown.forEach((e, i) => {
        if (e.group && e.group !== group) {
          group = e.group;
          const h = document.createElement("li"); h.className = "combo-group"; h.setAttribute("role", "presentation"); h.textContent = group; list.appendChild(h);
        }
        const li = document.createElement("li"); li.id = id + "-" + i; li.className = "combo-option"; li.textContent = e.label;
        li.setAttribute("role", "option"); li.setAttribute("aria-selected", "false");
        li.addEventListener("mousedown", ev => { ev.preventDefault(); pick(e); });
        list.appendChild(li);
      });
      if (!shown.length) { const n = document.createElement("li"); n.className = "combo-none"; n.setAttribute("role", "presentation"); n.textContent = "No match"; list.appendChild(n); }
      list.hidden = false; input.setAttribute("aria-expanded", "true");
      setActive(shown.length && tokens.length ? 0 : -1);
    };
    input.addEventListener("focus", () => { input.select(); render(""); });
    input.addEventListener("click", () => { if (list.hidden) { input.select(); render(""); } });
    input.addEventListener("input", () => render(input.value));
    input.addEventListener("blur", () => { close(); input.value = entries.find(e => e.value === hidden.value).label; });
    input.addEventListener("keydown", ev => {
      if (ev.key === "ArrowDown" || ev.key === "ArrowUp") {
        ev.preventDefault();
        if (list.hidden) render("");
        if (shown.length) setActive((active + (ev.key === "ArrowDown" ? 1 : -1) + shown.length) % shown.length);
      } else if (ev.key === "Enter") {
        ev.preventDefault();
        if (!list.hidden && shown.length) pick(shown[active >= 0 ? active : 0]);
      } else if (ev.key === "Escape") {
        if (!list.hidden) { ev.preventDefault(); close(); input.value = entries.find(e => e.value === hidden.value).label; }
      }
    });
  }

  function init() {
    const bar = document.getElementById("comp-filter");
    const table = document.getElementById("compat-table");
    if (!bar || !table || bar.dataset.ready) return;
    bar.dataset.ready = "1";
    bar.querySelectorAll("select[data-autosubmit]").forEach(combo);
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
