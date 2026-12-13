class_name EvaFirstView
extends RefCounted
## First view of an opened project or episode (spec §15.11 + operator amendment 2026-12-12).
##
## Target: the nodes from START up to the first convergence after the first CHOICE / BRANCH
## (all nodes when there is none). If they fit the safe rect at zoom >= MIN_ZOOM, they are
## centred (zoom capped at MAX_ZOOM). Otherwise START is pinned 32 px from the left edge and
## the zoom is the largest value >= MIN_ZOOM that shows only whole cards from START.

const MIN_ZOOM: float = 0.75
## Slightly lower zoom floor used only when MIN_ZOOM shows a single row and the first branch
## column fits cleanly with >= 2 rows (R-P1-03: 1440x960 shows START -> SPEECH -> CHOICE + branches).
const BRANCH_MIN_ZOOM: float = 0.64
const MAX_ZOOM: float = 1.0
const FIT_MARGIN_PX: float = 48.0
const EDGE_PX: float = 32.0
## Extra right clearance so output port hotzones stay clear of the right canvas edge / scrollbar (R-P2-05).
const EDGE_RIGHT_PX: float = 48.0
const ROW_BAND_PX: float = 40.0

var zoom: float = 1.0
var scroll_offset: Vector2 = Vector2.ZERO
## Ids of the cards the view was framed on (for tests and captures).
var framed_ids: Array[String] = []


## Ids from START to the first convergence after the first CHOICE / BRANCH.
static func target_ids(ep: EpisodeDef) -> Array[String]:
	var all_ids: Array[String] = []
	for nd: NodeDef in ep.nodes:
		all_ids.append(nd.id)
	var start_id: String = start_node_id(ep)
	if start_id.is_empty():
		return all_ids
	var next: Dictionary[String, Array] = _successors(ep)
	var fork_id: String = ""
	var order: Array[String] = _bfs_order(start_id, next, "")
	for nid: String in order:
		var nd: NodeDef = ep.get_node_by_id(nid)
		if (
			nd != null
			and (nd.node_type == NodeDef.TYPE_CHOICE or nd.node_type == NodeDef.TYPE_BRANCH)
		):
			fork_id = nid
			break
	if fork_id.is_empty():
		return all_ids
	var join_id: String = _convergence(fork_id, next)
	if join_id.is_empty():
		return all_ids
	return _bfs_order(start_id, next, join_id)


static func start_node_id(ep: EpisodeDef) -> String:
	for nd: NodeDef in ep.nodes:
		if nd.node_type == NodeDef.TYPE_START:
			return nd.id
	return ""


## `rects`: graph-space card rects by id; `safe`: canvas rect below the toolbar band.
static func compute(
	rects: Dictionary[String, Rect2],
	start_id: String,
	targets: Array[String],
	safe: Rect2,
) -> EvaFirstView:
	var view: EvaFirstView = EvaFirstView.new()
	var target_rect: Rect2 = _bounds(rects, targets)
	if target_rect.size.x <= 0.0 or safe.size.x <= 1.0 or safe.size.y <= 1.0:
		return view
	var avail: Vector2 = (safe.size - Vector2(FIT_MARGIN_PX, FIT_MARGIN_PX) * 2.0).max(Vector2.ONE)
	var fit_v: Vector2 = avail / target_rect.size.max(Vector2.ONE)
	var fit: float = minf(fit_v.x, fit_v.y)
	if fit >= MIN_ZOOM or not rects.has(start_id):
		view.zoom = clampf(fit, MIN_ZOOM if rects.has(start_id) else 0.1, MAX_ZOOM)
		view.scroll_offset = target_rect.get_center() * view.zoom - safe.get_center()
		view.framed_ids = targets.duplicate()
		return view

	# Read from START: whole cards only, zoom >= MIN_ZOOM (or BRANCH_MIN_ZOOM to include the
	# first branching column when targets span 2+ rows, R-P1-03), with >= 48 px right clearance.
	var start_left: float = rects[start_id].position.x
	var width_px: float = maxf(safe.size.x - EDGE_PX - EDGE_RIGHT_PX, 1.0)
	var eff_min_zoom: float = MIN_ZOOM
	var reach: float = _reach_for_budget(rects, start_id, start_left, width_px / MIN_ZOOM)
	var visible: Array[String] = _visible_in_reach(rects, start_left, reach)
	if _distinct_rows(rects, targets) >= 2 and _distinct_rows(rects, visible) < 2:
		var branch_reach: float = _reach_for_budget(
			rects,
			start_id,
			start_left,
			width_px / BRANCH_MIN_ZOOM,
		)
		var branch_visible: Array[String] = _visible_in_reach(rects, start_left, branch_reach)
		if _distinct_rows(rects, branch_visible) >= 2:
			eff_min_zoom = BRANCH_MIN_ZOOM
			reach = branch_reach
			visible = branch_visible
	view.zoom = clampf(width_px / reach, eff_min_zoom, MAX_ZOOM)
	# Ensure the first card past `reach` never peeks into the right edge of `safe`.
	var next_rel_x: float = _next_column_rel_x(rects, start_left, reach)
	if next_rel_x > 0.0 and EDGE_PX + next_rel_x * view.zoom < safe.size.x + 1.0:
		var push_zoom: float = clampf(
			(safe.size.x + 1.0 - EDGE_PX) / next_rel_x,
			view.zoom,
			MAX_ZOOM,
		)
		if EDGE_PX + reach * push_zoom <= safe.size.x - 16.0:
			view.zoom = push_zoom
	var vis_rect: Rect2 = _bounds(rects, visible)
	view.framed_ids = visible
	var scroll_x: float = start_left * view.zoom - (safe.position.x + EDGE_PX)
	var scroll_y: float
	if vis_rect.size.y * view.zoom <= safe.size.y - EDGE_PX * 2.0:
		scroll_y = vis_rect.get_center().y * view.zoom - safe.get_center().y
	else:
		scroll_y = vis_rect.position.y * view.zoom - (safe.position.y + EDGE_PX)
	view.scroll_offset = Vector2(scroll_x, scroll_y)
	return view


static func _reach_for_budget(
	rects: Dictionary[String, Rect2],
	start_id: String,
	start_left: float,
	budget: float,
) -> float:
	var reach: float = rects[start_id].size.x
	for nid: String in rects.keys():
		var r: Rect2 = rects[nid]
		var right_rel: float = r.end.x - start_left
		if r.position.x >= start_left - 0.5 and right_rel <= budget:
			reach = maxf(reach, right_rel)
	return reach


static func _visible_in_reach(
	rects: Dictionary[String, Rect2],
	start_left: float,
	reach: float,
) -> Array[String]:
	var visible: Array[String] = []
	for nid: String in rects.keys():
		var r: Rect2 = rects[nid]
		if r.position.x >= start_left - 0.5 and r.end.x - start_left <= reach + 0.5:
			visible.append(nid)
	return visible


static func _next_column_rel_x(
	rects: Dictionary[String, Rect2],
	start_left: float,
	reach: float,
) -> float:
	var best: float = -1.0
	for nid: String in rects.keys():
		var r: Rect2 = rects[nid]
		if r.end.x - start_left > reach + 0.5:
			var rel_x: float = r.position.x - start_left
			if rel_x > 0.0 and (best < 0.0 or rel_x < best):
				best = rel_x
	return best


static func _distinct_rows(rects: Dictionary[String, Rect2], ids: Array[String]) -> int:
	var rows: Array[float] = []
	for nid: String in ids:
		if not rects.has(nid):
			continue
		var y: float = rects[nid].position.y
		var seen: bool = false
		for ry: float in rows:
			if absf(ry - y) < ROW_BAND_PX:
				seen = true
				break
		if not seen:
			rows.append(y)
	return rows.size()


static func _bounds(rects: Dictionary[String, Rect2], ids: Array[String]) -> Rect2:
	var has_any: bool = false
	var out: Rect2 = Rect2()
	for nid: String in ids:
		if not rects.has(nid):
			continue
		out = rects[nid] if not has_any else out.merge(rects[nid])
		has_any = true
	return out


static func _successors(ep: EpisodeDef) -> Dictionary[String, Array]:
	var next: Dictionary[String, Array] = { }
	for c: ConnectionDef in ep.connections:
		if not next.has(c.from_node):
			next[c.from_node] = []
		var outs: Array = next[c.from_node]
		if not outs.has(c.to_node):
			outs.append(c.to_node)
	return next


## Breadth-first order from `from_id`; `stop_id` is included but not expanded.
static func _bfs_order(
	from_id: String,
	next: Dictionary[String, Array],
	stop_id: String,
) -> Array[String]:
	var order: Array[String] = [from_id]
	var head: int = 0
	while head < order.size():
		var cur: String = order[head]
		head += 1
		if cur == stop_id or not next.has(cur):
			continue
		for to_id: String in next[cur]:
			if not order.has(to_id):
				order.append(to_id)
	return order


static func _distances(from_id: String, next: Dictionary[String, Array]) -> Dictionary[String, int]:
	var dist: Dictionary[String, int] = { from_id: 0 }
	var queue: Array[String] = [from_id]
	var head: int = 0
	while head < queue.size():
		var cur: String = queue[head]
		head += 1
		if not next.has(cur):
			continue
		for to_id: String in next[cur]:
			if not dist.has(to_id):
				dist[to_id] = dist[cur] + 1
				queue.append(to_id)
	return dist


## First node reached by every branch of `fork_id` (smallest worst-case distance).
static func _convergence(fork_id: String, next: Dictionary[String, Array]) -> String:
	if not next.has(fork_id):
		return ""
	var heads: Array = next[fork_id]
	if heads.size() < 2:
		return ""
	var maps: Array[Dictionary] = []
	for head_id: String in heads:
		maps.append(_distances(head_id, next))
	var best_id: String = ""
	var best_cost: int = 1 << 30
	var first: Dictionary = maps[0]
	for nid: String in first.keys():
		if nid == fork_id:
			continue
		var worst: int = 0
		var in_all: bool = true
		for m: Dictionary in maps:
			if not m.has(nid):
				in_all = false
				break
			var d: int = m[nid]
			worst = maxi(worst, d)
		if in_all and worst < best_cost:
			best_cost = worst
			best_id = nid
	return best_id
