extends PanelContainer

const Farm = preload("res://scripts/farm.gd")
const Equipment = preload("res://scripts/equipment.gd")
var buttons: Dictionary = {}
var quantities: Dictionary = {}
var status: Label
var signature = ""

func setup(equip_callback: Callable,close_callback: Callable) -> void:
	var margin = MarginContainer.new()
	for side in ["top","bottom","left","right"]:
		margin.add_theme_constant_override("margin_"+side,10)
	add_child(margin)
	var layout = VBoxContainer.new()
	layout.add_theme_constant_override("separation",3)
	margin.add_child(layout)
	var top = HBoxContainer.new()
	layout.add_child(top)
	var title = Label.new()
	title.text = "MOCHILA"
	title.add_theme_font_size_override("font_size",20)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(title)
	var close = Button.new()
	close.text = "Fechar"
	close.focus_mode = Control.FOCUS_NONE
	close.pressed.connect(close_callback)
	top.add_child(close)
	status = Label.new()
	layout.add_child(status)
	var grid = GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation",8)
	layout.add_child(grid)
	for item in Farm.STORAGE:
		var label = Label.new()
		label.text = Farm.NAMES.get(item,item)
		label.add_theme_font_size_override("font_size",13)
		grid.add_child(label)
		var amount = Label.new()
		amount.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		grid.add_child(amount)
		quantities[item] = amount
	var tools = Label.new()
	tools.text = "EQUIPAMENTOS • escolha para equipar"
	layout.add_child(tools)
	for item in Equipment.ITEMS:
		var button = Button.new()
		button.focus_mode = Control.FOCUS_NONE
		button.pressed.connect(equip_callback.bind(item))
		layout.add_child(button)
		buttons[item] = button
	visible = false

func refresh(bag: Dictionary,wear: Dictionary,equipped: String,loaded: int) -> void:
	var next_signature = str([bag,wear,equipped,loaded])
	if signature==next_signature:
		return
	signature = next_signature
	status.text = "Equipado: "+Equipment.NAMES[equipped]
	for item in quantities:
		quantities[item].text = str(int(bag.get(item,0)))
	for item in buttons:
		var button = buttons[item]
		var owned = Equipment.available(item,bag)
		var detail = ""
		if item in Equipment.DURABILITY and owned:
			detail = "  %d/%d" % [int(wear.get(item,0)),Equipment.DURABILITY[item]]
		elif item=="pistol" and owned:
			detail = "  %d/%d" % [loaded,Equipment.MAGAZINE]
		button.text = ("✓ " if equipped==item else "")+Equipment.NAMES[item]+detail
		button.disabled = not owned
