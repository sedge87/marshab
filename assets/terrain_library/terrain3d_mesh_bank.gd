extends RefCounted
## Appends scatter entries to the live Terrain3DAssets resource.
## Pass the project resource root that contains manifest.json and assets/.
## Call once, from the region's asset setup. Returned IDs are for placement.
static func append_scatter(terrain_assets: Resource, first_slot: int, library_root: String) -> Dictionary:
    var slots := {}
    if terrain_assets == null or not terrain_assets.has_method("set_mesh_asset"):
        push_error("A Terrain3DAssets resource is required")
        return slots
    if not ClassDB.class_exists("Terrain3DMeshAsset"):
        push_error("Terrain3D extension is unavailable")
        return slots
    var manifest: Variant = JSON.parse_string(FileAccess.get_file_as_string(library_root.path_join("manifest.json")))
    if not manifest is Array or first_slot < 0:
        push_error("Invalid geology manifest or first slot")
        return slots
    var pending: Array[Resource] = []
    for entry: Dictionary in manifest:
        if entry.usage != "scatter":
            continue
        var packed := load(library_root.path_join("assets/%s.gltf" % entry.id)) as PackedScene
        if packed == null:
            push_error("Missing geology scene: " + str(entry.id))
            return {}
        var asset := ClassDB.instantiate("Terrain3DMeshAsset") as Resource
        asset.set("name", entry.id)
        asset.set("scene_file", packed)
        asset.set("lod0_range", float(entry.visibility_m))
        asset.set("fade_margin", minf(22.0, float(entry.visibility_m) * 0.15))
        pending.append(asset)
    for offset in pending.size():
        var slot := first_slot + offset
        if terrain_assets.has_method("get_mesh_asset") and terrain_assets.call("get_mesh_asset", slot) != null:
            push_error("Geology registration would overwrite mesh slot %d" % slot)
            return {}
    for offset in pending.size():
        var slot := first_slot + offset
        var asset: Resource = pending[offset]
        terrain_assets.call("set_mesh_asset", slot, asset)
        slots[asset.get("name")] = slot
    return slots
