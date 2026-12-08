class_name ConditionalSetting
extends GameSetting

var inner: GameSetting
var condition: String

func _init(condition_: String, inner_: GameSetting):
	condition = condition_
	inner = inner_
	super("cond_" + inner.key)

func create_row():
	var e = inner.create_row()
	Settings.hook_changed_init(condition, nskey, func(v):
		if e is SettingsRow:
			var vn = e.value_node
			if vn is SpinBox: vn.editable = not v
	)
	return e

func set_parent(parent: GameSetting):
	super(parent)
	inner.set_parent(parent)

func load(d: Dictionary):
	inner.load(d)
func save(d: Dictionary):
	inner.save(d)

func _update_disabled(node: Node, value: bool):
	if node is SpinBox: node.editable = value
	for c in node.get_children(): _update_disabled(c, value)
