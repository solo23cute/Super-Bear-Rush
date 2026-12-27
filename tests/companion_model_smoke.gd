extends SceneTree

const MODEL_DIR := "res://assets/companions"
const EXPECTED_MODELS := 13

func _initialize() -> void:
    var names := DirAccess.get_files_at(MODEL_DIR)
    names.sort()
    var models: Array[String] = []
    for filename in names:
        if filename.ends_with(".glb.b64"):
            models.append(filename)

    if models.size() != EXPECTED_MODELS:
        push_error("Expected %d companion models, found %d" % [EXPECTED_MODELS, models.size()])
        quit(1)
        return

    for filename in models:
        var path := MODEL_DIR + "/" + filename
        var file := FileAccess.open(path, FileAccess.READ)
        if file == null:
            push_error("Could not open " + path)
            quit(1)
            return

        var raw := Marshalls.base64_to_raw(file.get_as_text().strip_edges())
        file.close()
        if raw.is_empty():
            push_error("Decoded model is empty: " + filename)
            quit(1)
            return

        var document := GLTFDocument.new()
        var state := GLTFState.new()
        var parse_error := document.append_from_buffer(raw, "", state)
        if parse_error != OK:
            push_error("Godot GLTFDocument could not parse %s (error %d)" % [filename, parse_error])
            quit(1)
            return

        var scene := document.generate_scene(state)
        if scene == null:
            push_error("Godot could not generate a scene for " + filename)
            quit(1)
            return

        var mesh_nodes := scene.find_children("*", "MeshInstance3D", true, false)
        if mesh_nodes.is_empty():
            push_error("No MeshInstance3D was generated for " + filename)
            scene.free()
            quit(1)
            return

        print("MODEL_RUNTIME_OK ", filename, " meshes=", mesh_nodes.size())
        scene.free()

    print("MODEL_RUNTIME_ALL_OK: ", models.size(), " companion GLBs loaded through Godot.")
    quit(0)
