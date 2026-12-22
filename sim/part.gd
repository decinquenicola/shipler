class_name Part
extends RefCounted
## Un componente fisico del gioco: stato manomissibile + elementi elettrici che comanda.

var id := ""
var kind := ""
var name := ""
var desc := ""
var loc := ""
## Stato persistente (tagliato, scollegato, rotto, rimosso, forzato, usura...).
var st := {}
## Regolazioni: chiave -> {label, val, def, min, max, step, unit, tool}
var props := {}
## Elementi elettrici: indice nella rete e polarita' (+1 NA, -1 NC).
var els: Array[int] = []
var pol: Array[int] = []
var base := true
var vmax := 0.0
var rated := 0.0
var imax := 70.0      # corrente oltre la quale un filo scalda
var heat := 0.0
var node := ""

func prop(k: String, label: String, val: float, mn: float, mx: float, step: float, unit: String, tool: int) -> Part:
	props[k] = {"label": label, "val": val, "def": val, "min": mn, "max": mx, "step": step, "unit": unit, "tool": tool}
	return self

func pv(k: String) -> float:
	return props[k].val

func has(k: String) -> bool:
	return st.get(k, false)

func usable() -> bool:
	return not (st.get("cut", false) or st.get("off", false) or st.get("broken", false) or st.get("removed", false))

func acting() -> bool:
	var f: int = st.get("force", 0)
	return true if f == 1 else (false if f == -1 else base)

func pristine() -> bool:
	for k in ["cut", "off", "broken", "removed", "force", "bridge", "oily", "dry", "crack", "loose", "wear"]:
		var v = st.get(k, 0)
		if v is bool and v:
			return false
		if (v is float or v is int) and absf(v) > 0.3:
			return false
	return true

## Numero in coda all'identificativo: LDOOR12 -> 12.
func idx() -> int:
	var i := id.length()
	while i > 0 and id.unicode_at(i - 1) in range(48, 58):
		i -= 1
	return int(id.substr(i))
