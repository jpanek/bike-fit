// On the new-fit form, light up the matching length on the bike schematic while a field has focus.
const schematic = () => document.querySelector(".schematic");
const FIELDS = ["hx", "hy", "sx", "sy"];
document.addEventListener("focusin", e => {
  const s = schematic();
  if (s) s.dataset.focus = FIELDS.includes(e.target.name) ? e.target.name : "";
});
document.addEventListener("focusout", () => {
  const s = schematic();
  if (s) s.dataset.focus = "";
});
