extends Node

# ===== sofa instead of the handsaw =====
const SOFA_NAME = "ДИВАН"
const SOFA_TEXT = "какой диван лучше в 2к26 покупать?"
var sofa_scene : Node3D

func sofa_setup():
	var doc = GLTFDocument.new()
	var state = GLTFState.new()
	var path = OS.get_executable_path().get_base_dir().path_join("sofa.glb")
	if doc.append_from_file(path, state) != OK:
		return
	sofa_scene = doc.generate_scene(state)
	if sofa_scene == null:
		return
	get_tree().node_added.connect(sofa_on_node)
	sofa_scan.call_deferred()

func sofa_scan():
	for n in get_tree().root.find_children("*", "MeshInstance3D", true, false):
		sofa_on_node(n)

func sofa_on_node(n):
	if not (n is MeshInstance3D):
		return
	var nm = String(n.name)
	if nm == "handsaw blade" and n.get_parent() is MeshInstance3D:
		sofa_replace.call_deferred(n.get_parent())
	elif nm == "hand saw dealer hand":
		sofa_replace.call_deferred(n)

# bounding box of all meshes under node, in the space of the top node
func sofa_bounds(node, xf, acc):
	if node is MeshInstance3D and node.mesh != null:
		var b : AABB = xf * node.get_aabb()
		acc.append(b)
	for c in node.get_children():
		if c is Node3D:
			sofa_bounds(c, xf * c.transform, acc)

func sofa_merge(list) -> AABB:
	var box : AABB = list[0]
	for b in list:
		box = box.merge(b)
	return box

# the sofa gets a copy of the saw's own material, so it looks like every other item
func sofa_paint(node, base, layers):
	if node is MeshInstance3D:
		node.layers = layers
		for i in node.mesh.get_surface_count():
			var src = node.mesh.surface_get_material(i)
			var mat = base.duplicate() if base is BaseMaterial3D else StandardMaterial3D.new()
			mat.next_pass = null
			mat.albedo_color = Color(1, 1, 1)
			mat.normal_enabled = false
			mat.metallic = 0.0
			mat.metallic_texture = null
			mat.roughness = 1.0
			mat.roughness_texture = null
			mat.ao_enabled = false
			mat.uv1_scale = Vector3.ONE
			mat.uv1_offset = Vector3.ZERO
			mat.uv1_triplanar = false
			mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
			if src is BaseMaterial3D and src.albedo_texture != null:
				var img = src.albedo_texture.get_image()
				if img.is_compressed():
					img.decompress()
				img.resize(128, 128, Image.INTERPOLATE_BILINEAR)
				img.generate_mipmaps()
				mat.albedo_texture = ImageTexture.create_from_image(img)
			else:
				mat.albedo_texture = null
				mat.albedo_color = Color(0.85, 0.65, 0.1)
			node.set_surface_override_material(i, mat)
	for c in node.get_children():
		sofa_paint(c, base, layers)

func sofa_replace(saw):
	if not is_instance_valid(saw) or saw.has_meta("sofa") or saw.mesh == null:
		return
	saw.set_meta("sofa", true)
	var parts = []
	sofa_bounds(saw, Transform3D.IDENTITY, parts)
	var target = sofa_merge(parts)
	var base = saw.get_active_material(0)
	var layers = saw.layers
	for m in saw.find_children("*", "MeshInstance3D", true, false):
		m.layers = 0
	saw.layers = 0
	for c in saw.get_children():
		if c.get("itemName") != null and c.get("itemDescription") != null:
			c.itemName = SOFA_NAME
			c.itemDescription = SOFA_TEXT

	var sofa = sofa_scene.duplicate()
	var src_parts = []
	sofa_bounds(sofa, Transform3D.IDENTITY, src_parts)
	var src = sofa_merge(src_parts)
	# sofa width goes along the longest side of the saw, sofa height along its thinnest
	var long_axis = target.get_longest_axis_index()
	var up_axis = target.get_shortest_axis_index()
	var x = Vector3.ZERO
	var y = Vector3.ZERO
	x[long_axis] = 1.0
	y[up_axis] = 1.0
	if (saw.global_transform.basis * y).y < 0.0:
		y = -y
	var k = target.size[long_axis] / src.size.x * 0.9
	var turn = Basis(x, y, x.cross(y)).scaled(Vector3.ONE * k)
	var holder = Node3D.new()
	holder.name = "sofa"
	holder.add_child(sofa)
	holder.transform = Transform3D(turn, target.get_center() - turn * src.get_center())
	sofa_paint(holder, base, layers)
	saw.add_child(holder)

func _ready():
	sofa_setup()
