class_name RunSummary
extends RefCounted
## The "how did that trip go" block shown on the extracted and went-down panels:
## a two-column grid of label and value, in the HUD's warm dark glass look
## (docs/art_style.md). The numbers come from `main.gd run_stats()`; this class only
## formats and lays them out, so a test can check the rows without a screen.


## Rows [label, value] for a finished trip. `stats` keys (all optional): outcome
## ("extracted" or "died"), seconds, best_s, new_best, value, weight, bolts, height,
## sent (Array of route names), storm_sec, lost_value, cause.
static func rows(stats: Dictionary) -> Array:
	var out: Array = []
	var died: bool = str(stats.get("outcome", "")) == "died"
	out.append(["Time out", fmt_time(float(stats.get("seconds", 0.0)))])
	if not died:
		out.append(["Climb time", fmt_time(float(stats.get("run_s", 0.0))) + ("   NEW BEST" if bool(stats.get("new_best", false)) else "")])
		if float(stats.get("best_s", 0.0)) > 0.0:
			out.append(["Best climb", fmt_time(float(stats.best_s))])
	out.append(["Highest point", "%d m" % int(stats.get("height", 0.0))])
	var sent: Array = stats.get("sent", [])
	out.append(["Routes sent", "%d" % sent.size() if sent.is_empty() else "%d  (%s)" % [sent.size(), ", ".join(PackedStringArray(sent))]])
	var storm := float(stats.get("storm_sec", 0.0))
	out.append(["In the storm", "no" if storm < 1.0 else fmt_time(storm)])
	if died:
		out.append(["Lost in the bag", "%d Bolts worth" % int(stats.get("lost_value", 0))])
		var cause := str(stats.get("cause", ""))
		if cause != "":
			out.append(["Went down to", cause])
	else:
		out.append(["Loot kept", "%d Bolts worth,  %.1f kg" % [int(stats.get("value", 0)), float(stats.get("weight", 0.0))]])
		out.append(["Bolts banked", "%d" % int(stats.get("bolts", 0))])
	return out


static func fmt_time(t: float) -> String:
	return "%d:%02d" % [int(t) / 60, int(t) % 60]


## The grid for a stats dictionary.
static func grid(stats: Dictionary) -> GridContainer:
	var g := GridContainer.new()
	g.columns = 2
	g.add_theme_constant_override("h_separation", 28)
	g.add_theme_constant_override("v_separation", 5)
	for r: Array in rows(stats):
		var k := Label.new()
		k.text = str(r[0])
		k.add_theme_font_size_override("font_size", 16)
		k.add_theme_color_override("font_color", UiStyle.MUTED)
		g.add_child(k)
		var v := Label.new()
		v.text = str(r[1])
		v.add_theme_font_size_override("font_size", 16)
		v.add_theme_color_override("font_color", UiStyle.CREAM)
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		v.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		g.add_child(v)
	return g
