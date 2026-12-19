class_name KitClear
extends RefCounted
static func run(node: Node) -> void:
	for c in node.get_children():
		node.remove_child(c)
		c.queue_free()
