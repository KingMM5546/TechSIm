extends RefCounted
## For the three street-only walkers. Keep the full dressed mesh shared by
## customers and clone its packed surface, adding only the authored LOD table.
## No vertex, fabric mask, UV, skin or shader conversion.
static var _cache:={}

static func choose(who:String,source:ArrayMesh,dressed:ArrayMesh)->ArrayMesh:
	if who not in ["Sky","Mo","Pat"] or not source or not dressed:return dressed
	if _cache.has(dressed):return _cache[dressed]
	if source.get_surface_count()!=1 or dressed.get_surface_count()!=1:return dressed
	if dressed.get_blend_shape_count() or dressed.shadow_mesh:return dressed
	var native:Variant=source.get("_surfaces")
	var clothing:Variant=dressed.get("_surfaces")
	if not native is Array or not clothing is Array or native.size()!=1 or clothing.size()!=1:return dressed
	var original:Dictionary=native[0]
	var row:Dictionary=clothing[0].duplicate()
	var levels:Variant=original.get("lods")
	if not levels is Array or not levels.size() or levels.size()%2 or row.has("lods"):return dressed
	# Resident._fit adds a COLOR channel without renumbering any vertices.
	for key in ["primitive","vertex_count","index_count","index_data"]:
		if not original.has(key) or original[key]!=row.get(key):return dressed
	if not row.has("skin_data") or not row.has("attribute_data"):return dressed
	row["lods"]=levels
	var walker:=ArrayMesh.new()
	walker.set("_surfaces",[row])
	if walker.get_surface_count()!=1:return dressed
	walker.custom_aabb=dressed.custom_aabb
	_cache[dressed]=walker
	return walker
