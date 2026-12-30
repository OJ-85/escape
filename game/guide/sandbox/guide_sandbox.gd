class_name GuideSandbox
extends Sandbox
## A yard with somebody asleep in it, for meeting them and reading about it in the pause menu.

var book: GuideLog = GuideLog.new()


func _ready() -> void:
	super()
	add_child(book)
	InventoryComponent.of(player).give(ItemStack.create(&"item.pipe_wrench", 1))
	InventoryComponent.of(player).give(ItemStack.create(&"item.cloth", 8))


## Opens the pause menu at the field guide.
func open_guide() -> GuidePage:
	var menu: UiPauseMenu = world.find_children("*", "UiPauseMenu", true, false)[0]
	menu.open()
	for tab: int in menu.screen.tabs.page_count():
		menu.screen.tabs.open(tab)
		for page: Node in menu.screen.tabs.find_children("*", "GuidePage", true, false):
			if (page as Control).is_visible_in_tree():
				return page as GuidePage
	return null


## `params.chapter` is opened, and `params.entry` is the number of the entry in it.
func golden_setup(params: Dictionary) -> void:
	UiGallery.stretch(get_viewport())
	super(params)
	Debug.execute("glyphs keyboard")
	book.find_item(&"item.cloth")
	var page: GuidePage = open_guide()
	var chapter: StringName = StringName(params["chapter"] as String)
	page.open_chapter(chapter)
	# After the page has given it to the first entry.
	await get_tree().process_frame
	(page.entries_of(chapter)[int(params.get("entry", 0.0) as float)] as Button).grab_focus()
