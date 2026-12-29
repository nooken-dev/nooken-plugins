extends PanelContainer
## Pip stays alongside an open menu and below the action on the island.
const U := preload("res://ui/paint.gd")
const Book := preload("res://ui/menu_book.gd")

var _title: Label
var _instruction: Label
var _count: Label
var _progress: HBoxContainer
var _key: PanelContainer
var _skip: Button
var skip_windows: Button
var _action: Button
var skip_step: Button
var sample: Button
var _sample_icon: TextureRect
var _sample_name: Label
var _turn_labels := ["",""]
var _active_key := -1
var _held_key := -1
var _meter: ProgressBar
var _reading: Label
var _status: HBoxContainer
var _picture: TextureRect
var _mark: TextureRect
var artwork := preload("art.gd").new()
var _gesture: Control
var _strip: Control
var _cue: Label
var _lesson: Control
var _extras: VBoxContainer
var _agent_choices: HFlowContainer
var _agent_status: Label
var _install_progress: ProgressBar
var _agent_prompt: Label
var _agent_tools: HFlowContainer
var _providers := {}
var _check_agent: Button
var _copy_request: Button
var _drag := INF
var _side := false
var _art := ""
var _words := ""
var _age := 0.


func setup(skip: Callable, action: Callable, windows: Callable, pass_lesson: Callable) -> void:
    name = "TourCard"
    mouse_filter = MOUSE_FILTER_STOP
    var sheet := U.sheet(self,U.PAPER,U.R_DIALOG,U.XL,U.LG)
    add_theme_stylebox_override("panel",StyleBoxEmpty.new())
    var body := U.col(sheet,U.GAP)
    var header := U.row(body,U.MD)
    _title = U.wrap(U.txt(header,"",U.TITLE,U.HEADING_INK,U.HEAVY))
    _title.name = "LessonTitle"
    _count = U.txt(header,"",U.SMALL,U.SOFT,U.HEAVY)
    _progress = U.row(body,U.XS)
    artwork.refresh()
    U.watch_palette(self,artwork.refresh)
    _strip = U.sheet(body,&"tutorial.hint_background",U.R_CONTROL,U.LG,U.SNUG)
    var demonstration := U.row(_strip,U.XL)
    _gesture = Control.new()
    demonstration.add_child(_gesture)
    _gesture.mouse_filter = MOUSE_FILTER_IGNORE
    U.min_width(_gesture,U.LIMIT)
    U.min_height(_gesture,U.TILE_SM)
    _gesture.size_flags_vertical = U.MID
    _gesture.draw.connect(_draw_gesture)
    U.watch_draw(_gesture)
    sample = U.button(demonstration,"",Callable(),U.FACE,U.INK,"",U.TILE_SM)
    sample.name = "PracticeItem"
    U.min_width(sample,U.PICKER)
    sample.mouse_default_cursor_shape = Control.CURSOR_DRAG
    var contents := U.row(sample,U.SM)
    contents.alignment = BoxContainer.ALIGNMENT_CENTER
    U.fill(contents,U.SNUG)
    _sample_icon = U.texture(contents,null,U.EMBLEM)
    _sample_name = U.txt(contents,"",U.BODY,U.INK,U.HEAVY)
    _cue = U.wrap(U.txt(demonstration,"",U.LEAD,&"tutorial.key_hint",U.HEAVY))
    _lesson = U.row(body,U.LG)
    _picture = U.texture(_lesson,null,U.BADGE)
    _instruction = U.wrap(U.txt(_lesson,"",U.BODY,U.INK,U.STRONG))
    _instruction.name = "LessonInstruction"
    _extras = U.col(body,U.MD)
    _agent_choices = HFlowContainer.new()
    _extras.add_child(_agent_choices)
    U.separation(_agent_choices,U.SM,&"h_separation")
    U.separation(_agent_choices,U.SM,&"v_separation")
    var prompt_sheet := U.sheet(_extras,U.FOG,U.R_CONTROL,U.MD,U.SM)
    _agent_prompt = U.wrap(U.txt(prompt_sheet,"",U.BODY,U.INK,U.STRONG))
    _agent_status = U.wrap(U.txt(_extras,"",U.SMALL,U.SOFT,U.STRONG))
    _agent_status.name = "AgentLessonStatus"
    _install_progress = U.progress_bar(_extras,U.SM,1.,.01,&"tutorial.pending_dot",&"tutorial.complete_dot")
    _install_progress.accessibility_name = L10n.text("Agent installation progress")
    _install_progress.indeterminate = true
    _install_progress.hide()
    _agent_tools = HFlowContainer.new()
    _extras.add_child(_agent_tools)
    U.separation(_agent_tools,U.SM,&"h_separation")
    U.separation(_agent_tools,U.SM,&"v_separation")
    _extras.hide()
    _status = U.row(body,U.MD)
    _meter = U.progress_bar(_status,U.SM,1.,.001,&"tutorial.pending_dot",&"tutorial.complete_dot")
    U.stretch(_meter)
    _meter.size_flags_vertical = U.MID
    _reading = U.txt(_status,"",U.SMALL,U.HEADING_INK,U.HEAVY)
    var actions := U.row(body,U.SM)
    _skip = U.button(actions,L10n.text("Skip tutorial"),skip,U.FACE,U.INK,"",U.TOOL)
    _skip.name = "SkipTutorial"
    skip_step = U.button(actions,L10n.text("Skip step"),pass_lesson,U.FACE,U.INK,"",U.TOOL)
    skip_step.name = "SkipStep"
    skip_windows = U.button(actions,L10n.text("Skip windows"),windows,U.FACE,U.INK,"",U.TOOL)
    skip_windows.name = "SkipWindows"
    U.gap(actions)
    _key = U.key(actions,"",U.FRAME_RIM,U.KEYCAP)
    _action = U.button(actions,"",action,U.ACTIVE,U.ACTIVE_INK,"",U.ACTION)
    _action.name = "TutorialAction"
    _mark = U.texture(U.layer(self),Book.MARK,0.)
    _mark.name = "TourMark"
    get_parent().resized.connect(_layout)
    minimum_size_changed.connect(_layout)
    U.watch_palette(self,_layout)


func present(index: int, count: int, title: String, words: String, button: String,
        key: String, art: String, picture: Texture2D, side: bool) -> void:
    _side = side
    _words = words
    _art = art
    _title.text = title
    _instruction.text = words
    _cue.text = words
    _drag = INF
    _count.text = L10n.text("%d of %d") % [index,count]
    action_label(button)
    _action.accessibility_description = words
    _key.visible = not key.is_empty() and not side
    _key.get_child(0).text = key
    _status.hide()
    _gesture.visible = art in artwork.mouse or art == "keys"
    U.min_height(_gesture,U.TILE_LG if art == "keys" else U.TILE_SM)
    sample.visible = art in ["paper","chair"]
    if sample.visible:
        _sample_icon.texture = U.Art.icon(art)
        _sample_name.text = L10n.text("Pip.txt") if art == "paper" else L10n.text("Chair")
        sample.accessibility_name = L10n.text("Drag ") + _sample_name.text + L10n.text(" onto open ground")
    _strip.visible = _gesture.visible or sample.visible
    _lesson.visible = not _strip.visible
    _picture.texture = picture
    _picture.visible = picture != null and not side
    _extras.hide()
    accessibility_name = "%s, %s. %s" % [_count.text,title,words]
    U.clear(_progress)
    for number in count:
        var paint := &"tutorial.pending_dot"
        if number+1 == index: paint = &"tutorial.current_dot"
        elif number+1 < index: paint = &"tutorial.complete_dot"
        var segment := U.panel(_progress,paint,U.R_TRACK)
        U.stretch(segment)
        U.min_height(segment,U.SNUG)
    _age = 0.
    _gesture.queue_redraw()
    set_process(_gesture.visible)
    # Progress and actions can restore the previous lesson's height in the
    # same frame, so minimum_size_changed may never fire.
    _layout.call_deferred()
    U.motion(self,func(value: float): modulate.a = value,.55,1.,.18)


func _layout() -> void:
    var area: Vector2 = get_parent().size
    var margin := U.px(U.XXL)
    var width := U.px(U.LIMIT)*2.
    if _strip.visible or skip_windows.visible or _extras.visible: width = U.px(U.BOOK_WIDTH) + U.px(U.TILE_SM)
    if _side: width = minf(U.px(U.LIMIT)+U.px(U.LARGE), (area.x-U.px(U.BOOK_WIDTH))*.5-margin*2.)
    size = Vector2(minf(width,area.x-margin*2.),0.)
    position = Vector2(area.x-margin-size.x,(area.y-size.y)*.5) if _side else Vector2((area.x-size.x)*.5,area.y-size.y-margin)
    Book.place_mark(_mark,U.px(U.SECTION), U.px(U.EMBLEM))


func action_label(words: String) -> void:
    _action.visible = not words.is_empty()
    _action.text = words
    _action.accessibility_name = words


func agent_controls(providers: Dictionary, select: Callable, check: Callable, copy: Callable) -> void:
    for id: String in providers:
        var button := U.button(_agent_choices,"",select.bind(id),U.FACE,U.INK,"",U.ACTION)
        button.name = "ChooseAgent" + id.capitalize()
        button.tooltip_text = providers[id][0]
        U.min_width(button,U.TILE_SM)
        U.min_height(button,U.TILE_SM)
        var content := U.col(button,U.TIGHT,BoxContainer.ALIGNMENT_CENTER)
        U.fill(content,U.XS)
        var icon := U.texture(content,load("res://assets/badges/agent_apps/" + providers[id][2]),U.BADGE)
        icon.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
        var caption := U.txt(content,providers[id][1],U.SMALL,U.INK,U.HEAVY,HORIZONTAL_ALIGNMENT_CENTER)
        caption.name = "AgentCaption"
        _providers[id] = button
    _check_agent = U.button(_agent_tools,L10n.text("Check sign-in"),check,U.FACE,U.INK,"history",U.TOOL)
    _check_agent.name = "CheckAgentSignIn"
    _copy_request = U.button(_agent_tools,L10n.text("Copy prompt"),copy,U.FACE,U.INK,"copy",U.TOOL)
    _copy_request.name = "CopyAgentRequest"


func show_agent(setup_page: bool, provider: String, status: String, words: String, request: String) -> void:
    _extras.show()
    _agent_choices.visible = setup_page and status != "unsupported"
    var working := status in ["downloading","installing"]
    for id: String in _providers:
        var tile: Button = _providers[id]
        var selected := id == provider
        U.set_choice(tile,selected,false)
        U.font_color(tile.find_child("AgentCaption",true,false),U.ACTIVE_INK if selected else U.INK)
        tile.accessibility_name = tile.tooltip_text + (L10n.text(", selected") if selected else "")
        tile.disabled = working
    _agent_prompt.get_parent().visible = not request.is_empty()
    _agent_prompt.text = request
    _agent_status.text = words
    _agent_status.visible = not words.is_empty()
    _install_progress.visible = setup_page and working and not U.reduced_motion
    _check_agent.visible = setup_page and provider != "" and provider != "t3" and status in ["signin","unavailable"]
    _copy_request.visible = not request.is_empty()
    _agent_tools.visible = _check_agent.visible or _copy_request.visible
    skip_step.text = L10n.text("Set up later") if setup_page else L10n.text("Skip build")
    skip_step.accessibility_name = skip_step.text
    _layout()

func progress(amount: float, label: String, words: String) -> void:
    _status.show()
    _meter.value = amount
    _meter.accessibility_name = label
    _reading.text = label
    if _strip.visible: _cue.text = words
    else: _instruction.text = words


func turn_keys(left: String, right: String, second: bool) -> void:
    _turn_labels = [left,right]
    _active_key = 1 if second else 0
    _held_key = -1
    _age = 0.
    _gesture.queue_redraw()


func press_key(index: int) -> void:
    if _held_key == index: return
    _held_key = index
    _age = 0.
    _gesture.queue_redraw()


func finish_keys() -> void:
    _active_key = -1
    press_key(-1)
    _gesture.queue_redraw()


func drag_hint(fraction: float) -> void:
    _drag = fraction
    _gesture.queue_redraw()


func _process(delta: float) -> void:
    if U.reduced_motion: return
    _age += delta
    _gesture.queue_redraw()


func _draw_gesture() -> void:
    if _art == "keys": artwork.keyboard(_gesture,_turn_labels,_active_key,_held_key,_age)
    elif _art in artwork.mouse: artwork.gesture(_gesture,_art,_age,_drag)
