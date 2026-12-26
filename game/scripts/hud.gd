extends Control
## Vesper-specific touch UX. A contextual primary power, radial selection chips, dynamic joystick.
const VaultPreview=preload("res://scripts/vault_preview.gd")
const Locale=preload("res://scripts/vesper_locale.gd")
var locale=Locale.new()
var frontdoor_page:="home"
var pause_settings:=false
var locale_notice:=""
var title_stats_best:=0
var arabic_font:Font
var title_art:Texture2D
var menu_focus_buttons:Array[Button]=[]
var menu_touch_index:=-1
var menu_touch_target:Button
var menu_touch_suppress_until:=0

var vault_preview_instances:Array=[]
const VaultCatalog=preload("res://scripts/vault.gd")
const FrontierRelicArt=preload("res://scripts/frontier_relic_art.gd")
var frontier_archive:=false
var frontier_page:=0
var world_selection:=0
var frontier_tools:Dictionary={}
var frontier_lore:Dictionary={}
var frontier_truth_texts:Dictionary={}
const Population=preload("res://scripts/chronology_population.gd")
var design_size:=Vector2(1280,720)
var ui_scale:=1.0
var ui_offset:=Vector2.ZERO
var vault_tier:=0
var vault_mastery:=0
var vault_notice:=""
var vault_notice_time:=0.0
var vault_preview_hold:=0.0
var frontier_anomalies:Dictionary={}
const Chronology=preload("res://scripts/chronology_data.gd")
var frontier_realms:Dictionary={}
var frontier_market_lore:Dictionary={}
var frontier_market_services:Dictionary={}
var frontier_concord:=""
var frontier_southline:Dictionary={}
var expedition_instrument:=""
var realm_data:Dictionary={}
var realm_local:=Vector3.ZERO
var realm_seals:Dictionary={}
var realm_contract:Dictionary={}
var realm_testimony:=""
var realm_contract_state:="FIELDWORK"
var realm_guardian:=Vector3.INF
var realm_status:=""
var reach_objective:=""
var bidi_fraction_regex:RegEx
var reach_name:=""
var realm_name:=""
var realm_color:=Color.CYAN
var frontier_relic_images:Array[Texture2D]=[]
var frontier_atlas_texture:Texture2D
var southline_atlas_texture:Texture2D
const FrontierAnomaly=preload("res://scripts/frontier_anomaly.gd")
const FrontierEnc=preload("res://scripts/frontier_encounters.gd")
const FrontierMap=preload("res://scripts/frontier_map.gd")
var frontier_mode:=false
var frontier_region:=-1
var frontier_southern:=false
var frontier_hp:=120.0
var frontier_max_hp:=120.0
var frontier_danger:=""
var frontier_discovered:Dictionary={}
var frontier_pos:=Vector3.ZERO
var frontier_relics:Dictionary={}
var frontier_scout:=false
var frontier_warden:=false
var frontier_arrays:Dictionary={}
var frontier_records:Dictionary={}
var frontier_complete:=false
var frontier_boss:Dictionary={}
var vault_page:=0
var low_flash:=false
var rift_forecast:=""
var compass_line:=""
signal flash_requested(enabled:bool)

signal start_requested(story:bool)
signal pause_requested
signal resume_requested
signal menu_requested
signal quality_requested(high:bool)
signal intro_skip
signal new_chapter
signal continue_requested
signal listen_requested
signal journal_requested
signal journal_close_requested
signal rift_requested
signal rift_retry_requested
var rift_mode:=false
var rift_wave:=0
var rift_max_wave:=3
var rift_hp:=120.0
var rift_max_hp:=120.0
var rift_remaining:=0
var rift_message:=""
var rift_boss_hp:=0.0
var rift_boss_max:=1.0
var rift_boss_name:=""
var rift_boss_guard:=0.0
var rift_boss_guard_max:=1.0
var rift_kills:=0
var rift_success:=false
var rift_reward:=0
var rift_allies:Array=[]
signal rush_requested
signal rush_retry_requested
signal vault_requested
signal vault_close_requested
signal purchase_requested(id:String)
var player:Node
var state:String="menu"
var quality:=true
var font:Font
var title_font:Font
var menu_gradient:GradientTexture2D
var ui:Control
var objective:String="Restore the Echo relays"
var speaker:String=""
var dialogue:String=""
var line_time:float=0
var style_cache:Dictionary={}
var wrap_cache:Dictionary={}
var menu_buttons:Array[Button]=[]
var touch_move:int=-1
var touch_look:int=-1
var touch_primary:int=-1
var touch_hook:int=-1
var touch_sprint:int=-1
var hook_touch_age:=0.0
var joy_origin:=Vector2(130,565)
var joy_current:=joy_origin
var aim_status:String=""
var score:int=0
var relay_count:int=0
var action_notice:String=""
var can_continue:=false
var waypoint_visible:=false
var waypoint_point:=Vector2.ZERO
var waypoint_distance:=0.0
var waypoint_label:String=""
var waypoint_offscreen:=false
var notice_time:float=0
var hud_phase:=0.0
var previous_score:=0
var score_pulse:=0.0
var interaction_available:=false
var interaction_label:="LISTEN"
var witness_records:Array=[false,false,false]
var rush_mode:=false
var rush_time:=90.0
var rush_started:=false
var rush_multiplier:=1
var rush_best:=0
var rush_reward:=0
var rush_contract:=""
var vault_items:Array=[]
var vault_credits:=0
var vault_runs:=0
var vault_owned:Dictionary={}
var vault_rewarded:Dictionary={}
var rush_marks:Array=[false,false,false,false,false]
var witness_titles:Array=[]
var witness_lines:Array=[]
var ending_copy:="The signal came from below the water. Vesper has answered, but the mystery has only begun."

const INK=Color(.019,.046,.065,.92)
const PANEL=Color(.035,.087,.10,.86)
const MINT=Color(.44,.97,.86)
const AMBER=Color(1,.69,.33)
const PALE=Color(.89,.95,.96)
const MUTED=Color(.62,.75,.77)

func _ready()->void:
    mouse_filter=Control.MOUSE_FILTER_IGNORE
    font=load("res://assets/fonts/SpaceGrotesk.ttf")
    title_font=load("res://assets/fonts/BarlowCondensed.ttf")
    if font==null:font=ThemeDB.fallback_font
    if title_font==null:title_font=font
    arabic_font=load("res://assets/fonts/NotoSansArabic-Regular.ttf")
    title_art=load("res://assets/ui/vesper_accord_title.jpg")
    if arabic_font!=null:
        var body_fallbacks:Array[Font]=font.fallbacks.duplicate()
        if not body_fallbacks.has(arabic_font):body_fallbacks.append(arabic_font);font.fallbacks=body_fallbacks
        var title_fallbacks:Array[Font]=title_font.fallbacks.duplicate()
        if not title_fallbacks.has(arabic_font):title_fallbacks.append(arabic_font);title_font.fallbacks=title_fallbacks
    var gradient:=Gradient.new()
    gradient.offsets=PackedFloat32Array([0.0,.28,.53,1.0])
    gradient.colors=PackedColorArray([Color(.012,.035,.050,.97),Color(.012,.035,.050,.92),Color(.012,.035,.050,.37),Color(.012,.035,.050,0)])
    menu_gradient=GradientTexture2D.new()
    menu_gradient.gradient=gradient
    menu_gradient.width=512;menu_gradient.height=8
    menu_gradient.fill_from=Vector2.ZERO;menu_gradient.fill_to=Vector2(1,0)
    ui=Control.new()
    ui.mouse_filter=Control.MOUSE_FILTER_IGNORE
    ui.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
    add_child(ui)
    # Lazy creation of only the three visible previews; no shop rendering during gameplay.
    resized.connect(_layout)
    show_state("menu")

func _style(bg:Color, border:Color, thickness:int=1)->StyleBoxFlat:
    var key=[bg,border,thickness]
    if style_cache.has(key):return style_cache[key]
    var s:=StyleBoxFlat.new()
    s.bg_color=bg
    s.set_corner_radius_all(7)
    s.set_border_width_all(thickness)
    s.border_color=border
    s.content_margin_left=16
    s.content_margin_right=14
    if style_cache.size()<96:style_cache[key]=s
    return s

func _button(text:String, pos:Vector2, extent:Vector2, action:Callable, primary:bool=false)->Button:
    var b:=Button.new()
    b.text=locale.text(text)
    b.text_direction=Control.TEXT_DIRECTION_AUTO
    # Atlas panels have explicit physical positions shared with native draw
    # calls. Mirror text alignment only there; title/menu retains RTL layout.
    b.layout_direction=Control.LAYOUT_DIRECTION_RTL if locale.is_arabic() and state!="frontier_map" else Control.LAYOUT_DIRECTION_LTR
    b.position=pos
    b.size=extent
    b.clip_text=true
    b.alignment=HORIZONTAL_ALIGNMENT_RIGHT if locale.is_arabic() else HORIZONTAL_ALIGNMENT_LEFT
    b.add_theme_font_override("font",arabic_font if locale.is_arabic() and arabic_font!=null else title_font)
    b.add_theme_font_size_override("font_size",23)
    b.add_theme_constant_override("h_separation",12)
    b.add_theme_constant_override("icon_max_width",44)
    b.add_theme_color_override("font_color",Color(.04,.10,.11) if primary else PALE)
    b.add_theme_color_override("font_hover_color",PALE)
    var is_rush=text.contains("SURGE")
    var is_rift=text.contains("RIFT")
    var is_explore=text.contains("EXPLORE")
    var icon_name="vault" if text.contains("VAULT") else "ledger" if text.contains("WORLD") or text.contains("CHRONICLE") else "rift" if is_rift else "rush" if is_rush else "explore" if is_explore else "quality" if text.contains("QUALITY") or text.contains("GRAPHICS") else "back" if text.contains("RETURN") or text.contains("BACK") else "archive" if text.contains("JOURNAL") else "resume" if text.contains("RESUME") else "story"
    var tint=Color(.67,.32,1.0) if is_rift else Color(.90,.38,.10) if is_rush else Color(.16,.63,.65) if is_explore else AMBER if primary else Color(.27,.50,.51,.85)
    b.icon=load("res://assets/ui/"+icon_name+".svg")
    var normal=_style(Color(.035,.082,.112,.98) if not primary else Color(.11,.22,.21,.98),tint,2).duplicate() as StyleBoxFlat
    normal.border_width_left=5
    normal.shadow_color=Color(tint.r,tint.g,tint.b,.23);normal.shadow_size=5
    b.add_theme_color_override("font_color",PALE)
    b.add_theme_stylebox_override("normal",normal)
    b.add_theme_stylebox_override("hover",_style(Color(.14,.29,.31,.98),tint,3))
    b.add_theme_stylebox_override("pressed",_style(Color(.17,.39,.39,.98),tint,3))
    b.add_theme_stylebox_override("focus",_style(Color(0,0,0,0),MINT,2))
    b.add_theme_stylebox_override("disabled",_style(Color(.034,.050,.066,.97),Color(.19,.27,.32),1))
    b.add_theme_color_override("font_disabled_color",Color(.64,.71,.73))
    b.focus_mode=Control.FOCUS_ALL
    b.pressed.connect(action)
    ui.add_child(b)
    b.pivot_offset=extent*.5
    b.button_down.connect(func():
        if is_instance_valid(b):b.scale=Vector2(.975,.975);b.modulate=Color(1.12,1.12,1.12))
    b.button_up.connect(func():
        if is_instance_valid(b):b.scale=Vector2.ONE;b.modulate=Color.WHITE)
    menu_buttons.append(b)
    return b

func _safe_rect_for(actual:Vector2,display:Vector2,safe:Rect2)->Rect2:
    # DisplayServer's mobile safe area is in physical-screen pixels.
    # Convert it to the logical canvas coordinate space; reject bad OS values.
    var full=Rect2(Vector2.ZERO,actual)
    if minf(display.x,display.y)<=0 or safe.size.x<=0 or safe.size.y<=0:return full
    var px=safe.intersection(Rect2(Vector2.ZERO,display))
    if px.size.x<display.x*.65 or px.size.y<display.y*.65:return full
    var ratio=actual/display
    return Rect2(px.position*ratio,px.size*ratio)

func _apply_safe_layout(area:Rect2)->void:
    ui_scale=minf(area.size.x/1280.,area.size.y/720.)
    design_size=area.size/maxf(ui_scale,.001)
    ui_offset=area.position
    if is_instance_valid(ui):
        ui.position=ui_offset;ui.size=design_size;ui.scale=Vector2.ONE*ui_scale

func _measure_ui()->void:
    var actual=size
    if actual.x<1 or actual.y<1:return
    var area=Rect2(Vector2.ZERO,actual)
    if OS.get_name() in ["Android","iOS"]:
        var display=Vector2(DisplayServer.screen_get_size())
        var window_pixels=Vector2(DisplayServer.window_get_size())
        # Only inset when the surface spans the physical display. A system-
        # inset window already excludes notches/navigation bars.
        if display.distance_to(window_pixels)<5.:
            area=_safe_rect_for(actual,display,Rect2(DisplayServer.get_display_safe_area()))
    _apply_safe_layout(area)
func to_design(point:Vector2)->Vector2:return (point-ui_offset)/maxf(ui_scale,.001)
func _layout()->void:
    if ui!=null:_measure_ui();show_state(state)
func _world_inspect(i:int)->void:
    world_selection=clampi(i,0,Chronology.ALL_REALMS.size()-1);show_state("frontier_map")
func _map_page(i:int)->void:
    frontier_page=i;frontier_archive=i==1;show_state("frontier_map")
func _vault_card_rect(index:int)->Rect2:
    var margin=34.
    var gap=14.
    var cw=(design_size.x-2*margin-2*gap)/3.
    return Rect2(margin+index*(cw+gap),203.,cw,design_size.y-304.)


func vault_visible()->Array:
    return vault_items.filter(func(item):return int(item.category)==vault_page)

func _vault_sealed(item:Dictionary)->bool:
    var needed=String(item.get("requires",""))
    return vault_tier<int(item.runs) or (not needed.is_empty() and not vault_rewarded.has(needed))
func _vault_requirement(item:Dictionary)->String:
    var needed=String(item.get("requires",""))
    if not needed.is_empty() and not vault_rewarded.has(needed):return needed.replace(":", " / ").replace("_"," ").to_upper()
    return "MASTERY %d"%int(item.runs)
func _vault_category(i:int)->void:
    vault_page=i
    show_state("vault")

func _flash_toggle()->void:
    low_flash=not low_flash
    flash_requested.emit(low_flash)
    show_state(state)

func _frontdoor_set(page:String)->void:
    locale_notice=""
    frontdoor_page=page
    if page=="stats":
        var trial=ConfigFile.new()
        title_stats_best=rush_best
        if trial.load("user://vesper_surge.cfg")==OK:title_stats_best=int(trial.get_value("trial","best",0))
    show_state("menu")
func _language_switch()->void:
    var target="en" if locale.is_arabic() else "ar"
    locale_notice="LANGUAGE SAVED" if locale.set_language(target) else "COULD NOT SAVE LANGUAGE"
    wrap_cache.clear()
    show_state(state)
func _pause_config()->void:
    pause_settings=not pause_settings
    locale_notice=""
    show_state("pause")
func _frontdoor_button(text:String, y:float, action:Callable, emphasized:bool=false)->Button:
    var width=minf(420.,design_size.x*.58)
    var b=_button(text,Vector2((design_size.x-width)*.5,y),Vector2(width,54),action,emphasized)
    b.icon=null
    b.alignment=HORIZONTAL_ALIGNMENT_CENTER
    b.add_theme_font_override("font",arabic_font if locale.is_arabic() and arabic_font!=null else font)
    b.add_theme_font_size_override("font_size",27 if locale.is_arabic() else 25)
    b.add_theme_color_override("font_color",AMBER if emphasized else PALE)
    b.add_theme_color_override("font_hover_color",AMBER)
    b.add_theme_color_override("font_pressed_color",AMBER)
    b.add_theme_color_override("font_focus_color",AMBER)
    var base:=StyleBoxEmpty.new()
    b.add_theme_stylebox_override("normal",base)
    var active:=StyleBoxFlat.new()
    active.bg_color=Color(.012,.028,.04,.36)
    active.border_width_top=1
    active.border_width_bottom=1
    active.border_color=Color(.91,.64,.36,.72)
    b.add_theme_stylebox_override("hover",active)
    b.add_theme_stylebox_override("pressed",active)
    var focused:=active.duplicate() as StyleBoxFlat
    focused.bg_color=Color(.02,.05,.07,.25)
    b.add_theme_stylebox_override("focus",focused)
    menu_focus_buttons.append(b)
    return b
func _menu_rows(rows:Array, center_y:float)->void:
    var step=minf(65.,(design_size.y-265.)/maxf(1.,rows.size()))
    step=maxf(step,55.)
    var y=center_y-(rows.size()-1)*step*.5
    for row in rows:
        _frontdoor_button(str(row[0]),y,row[1],bool(row[2]) if row.size()>2 else false)
        y+=step
    for i in range(menu_focus_buttons.size()):
        var b=menu_focus_buttons[i]
        b.focus_neighbor_top=b.get_path_to(menu_focus_buttons[posmod(i-1,menu_focus_buttons.size())])
        b.focus_neighbor_bottom=b.get_path_to(menu_focus_buttons[(i+1)%menu_focus_buttons.size()])
func _title_rows()->void:
    var rows:Array=[]
    match frontdoor_page:
        "home":
            rows=[["PLAY",func():_frontdoor_set("play"),true],["SETTINGS",func():_frontdoor_set("settings")],["STATS",func():_frontdoor_set("stats")],["EXIT",func():_frontdoor_set("exit")]]
        "play":
            if can_continue:
                rows.append(["CONTINUE JOURNEY",func():continue_requested.emit(),true])
                rows.append(["NEW STORY",func():start_requested.emit(true)])
            else:
                rows.append(["BEGIN JOURNEY",func():start_requested.emit(true),true])
            rows.append_array([["FREE EXPLORATION",func():start_requested.emit(false)],["SURGE TRIAL  /  90S",func():rush_requested.emit()],["RIFT INCURSION",func():rift_requested.emit()],["BACK",func():_frontdoor_set("home")]])
        "settings":
            rows=[["LANGUAGE / "+("ARABIC" if locale.is_arabic() else "ENGLISH"),_language_switch,true],["QUALITY / "+("CINEMATIC" if quality else "BALANCED"),_toggle_quality],["EFFECTS / "+("REDUCED FLASH" if low_flash else "FULL"),_flash_toggle],["BACK",func():_frontdoor_set("home")]]
        "stats":
            rows=[["ECHO VAULT",func():vault_requested.emit(),true],["BACK",func():_frontdoor_set("home")]]
        "exit":
            rows=[["BACK",func():_frontdoor_set("home"),true],["EXIT GAME",func():get_tree().quit()]]
    _menu_rows(rows,design_size.y*(.72 if frontdoor_page=="stats" else .60 if frontdoor_page=="play" else .55)-28.)
func show_state(next:String)->void:
    var old=state
    if next=="menu" and old!="menu":frontdoor_page="home";locale_notice=""
    if next=="pause" and old!="pause":pause_settings=false;locale_notice=""
    if next=="vault" and state!="vault":vault_page=0;vault_notice="";vault_notice_time=0.
    if next=="frontier_map" and state!="frontier_map":frontier_archive=false;frontier_page=3 if frontier_pos.z>=640.0 and realm_data.is_empty() else 0
    state=next
    if next=="menu":notice_time=0;action_notice="";line_time=0
    if next=="vault" and DisplayServer.get_name()!="headless":
        var visible_items=vault_visible()
        if vault_preview_instances.is_empty():
            for i in range(visible_items.size()):vault_preview_instances.append(VaultPreview.create(self,int(visible_items[i].design)))
        else:
            for i in range(mini(vault_preview_instances.size(),visible_items.size())):VaultPreview.change(vault_preview_instances[i],int(visible_items[i].design))
    for preview in vault_preview_instances:preview.viewport.render_target_update_mode=SubViewport.UPDATE_ALWAYS if state=="vault" else SubViewport.UPDATE_DISABLED
    if ui==null:return
    _measure_ui()
    for b in menu_buttons:
        if is_instance_valid(b):
            ui.remove_child(b)
            b.queue_free()
    menu_buttons.clear()
    menu_focus_buttons.clear()
    menu_touch_index=-1;menu_touch_target=null
    if player!=null and touch_primary>=0:player.cancel_primary()
    touch_move=-1;touch_look=-1;touch_primary=-1;touch_hook=-1;touch_sprint=-1
    if player!=null:
        player.move_touch=Vector2.ZERO;player.sprint_touch=false
    var w=design_size.x
    var h=design_size.y
    if w<300 or h<200:return
    var x=70.0
    var bw=minf(390,w*.41)
    if next=="menu":
        _title_rows()
    elif next=="intro":
        _button("SKIP TRANSMISSION   ›",Vector2(w-286,h-82),Vector2(250,45),func():intro_skip.emit())
    elif next=="pause":
        if pause_settings:
            _menu_rows([["LANGUAGE / "+("ARABIC" if locale.is_arabic() else "ENGLISH"),_language_switch,true],["QUALITY / "+("CINEMATIC" if quality else "BALANCED"),_toggle_quality],["EFFECTS / "+("REDUCED FLASH" if low_flash else "FULL"),_flash_toggle],["BACK",_pause_config]],h*.57-20)
        else:
            _button("RESUME SIGNAL     ›",Vector2(w*.5-190,h*.36),Vector2(380,56),func():resume_requested.emit(),true)
            _button("SETTINGS",Vector2(w*.5-190,h*.36+68),Vector2(380,52),_pause_config)
            _button("WITNESS JOURNAL",Vector2(w*.5-190,h*.36+132),Vector2(380,52),func():journal_requested.emit())
            _button("ECHO VAULT",Vector2(w*.5-190,h*.36+196),Vector2(380,52),func():vault_requested.emit())
            _button("RETURN TO TITLE",Vector2(w*.5-190,h*.36+260),Vector2(380,52),func():menu_requested.emit())
    elif next=="frontier_map":
        if frontier_page==2:
            var roww=minf(374.,w*.30)
            var rowh=minf(75.,(h-200.)/float(Chronology.ALL_REALMS.size()))
            for i in range(Chronology.ALL_REALMS.size()):
                var d=Chronology.ALL_REALMS[i]
                var state0="TRUTH RESTORED" if frontier_realms.has(d.id) else "FORTRESS CLEARED" if Chronology.eligible(d,frontier_anomalies,frontier_realms,frontier_southline,frontier_concord) else "SEALED"
                var label=("%02d  "%(i+1))+str(d.name)
                var b=_button(label,Vector2(34,108+i*rowh),Vector2(roww,rowh-9),func():_world_inspect(i),i==world_selection)
                b.icon=null;b.add_theme_font_size_override("font_size",15);b.add_theme_stylebox_override("normal",_style(Color(.09,.17,.19) if i==world_selection else Color(.035,.065,.086),d.color if i==world_selection else Color(.18,.28,.33),2))
                b.size=Vector2(roww,rowh-9);b.tooltip_text=locale.text(state0)
        var tabs=[["MAP",0],["RELIC ARCHIVE",1],["WORLDS",2],["FORTRESSES",3]]
        var button_w=minf(168.,(w-310.)/4.-12.)
        var start=w-(button_w+10.)*4.-252.
        for i in range(4):
            var tab=tabs[i];var page:int=tab[1]
            var btn=_button(tab[0],Vector2(start+i*(button_w+10),h-60),Vector2(button_w,44),func():_map_page(page),frontier_page==page)
            btn.icon=null;btn.alignment=HORIZONTAL_ALIGNMENT_CENTER;btn.add_theme_font_size_override("font_size",16)
        var back=_button("BACK TO PLAY",Vector2(w-237,h-60),Vector2(205,44),func():journal_close_requested.emit(),true)
        back.icon=null;back.alignment=HORIZONTAL_ALIGNMENT_CENTER;back.add_theme_font_size_override("font_size",17)
    elif next=="journal":
        _button("BACK TO SIGNAL  ›",Vector2(w-250,h-70),Vector2(224,48),func():journal_close_requested.emit(),true)
    elif next=="rift_end":
        _button("RETRY RIFT",Vector2(w*.5-190,h*.68),Vector2(380,56),func():rift_retry_requested.emit(),true)
        _button("ECHO VAULT",Vector2(w*.5-190,h*.68+68),Vector2(380,48),func():vault_requested.emit())
        _button("RETURN TO TITLE",Vector2(w*.5-190,h*.68+124),Vector2(380,48),func():menu_requested.emit())
    elif next=="rush_end":
        _button("RETRY SURGE   ›",Vector2(w*.5-190,h*.68),Vector2(380,56),func():rush_retry_requested.emit(),true)
        _button("ECHO VAULT",Vector2(w*.5-190,h*.68+68),Vector2(380,48),func():vault_requested.emit())
        _button("RETURN TO TITLE",Vector2(w*.5-190,h*.68+124),Vector2(380,48),func():menu_requested.emit())
    elif next=="vault":
        var items=vault_visible()
        # Stable first three native purchase buttons; all gear pieces share
        # twelve category tabs and live viewport art.
        for i in range(items.size()):
            var item=items[i];var id:String=item.id;var rect=_vault_card_rect(i)
            var owned:bool=bool(vault_owned.get(id,false));var sealed=_vault_sealed(item)
            var label="INSTALLED" if owned else ("RECORD REQUIRED" if sealed and not String(item.get("requires","")).is_empty() else "MASTERY %d REQUIRED"%int(item.runs) if sealed else ("NEED %d MORE"%(int(item.cost)-vault_credits) if vault_credits<int(item.cost) else "INSTALL  /  %d SHARDS"%int(item.cost)))
            var b=_button(label,Vector2(rect.position.x+16,rect.end.y-60),Vector2(rect.size.x-32,44),func():purchase_requested.emit(id),not owned and not sealed and vault_credits>=int(item.cost))
            b.disabled=owned or sealed or vault_credits<int(item.cost)
            b.add_theme_font_size_override("font_size",21)
            b.icon=null;b.alignment=HORIZONTAL_ALIGNMENT_CENTER
        var tabw=(w-68.)/6.
        for i in range(VaultCatalog.CATEGORIES.size()):
            var b=_button(VaultCatalog.CATEGORIES[i],Vector2(34+(i%6)*tabw,106+floori(float(i)/6.)*45.),Vector2(tabw-7,40),func():_vault_category(i),i==vault_page)
            b.icon=load("res://assets/ui/"+VaultCatalog.CATEGORIES[i].to_lower()+".svg")
            b.alignment=HORIZONTAL_ALIGNMENT_CENTER;b.add_theme_font_size_override("font_size",18)
            b.add_theme_constant_override("icon_max_width",22);b.add_theme_constant_override("h_separation",5)
            if i==vault_page:b.add_theme_stylebox_override("normal",_style(Color(.11,.20,.23,.98),MINT,2))
        var flash=_button("FX / "+("LOW" if low_flash else "FULL"),Vector2(w-415,23),Vector2(135,42),_flash_toggle)
        flash.icon=load("res://assets/ui/flash.svg");flash.alignment=HORIZONTAL_ALIGNMENT_CENTER;flash.add_theme_font_size_override("font_size",17);flash.add_theme_constant_override("icon_max_width",23)
        _button("BACK TO SIGNAL",Vector2(w-260,h-57),Vector2(230,45),func():vault_close_requested.emit(),true)
    elif next=="ending":
        _button("CONTINUE MAIN JOURNEY   ›",Vector2(x,h*.64),Vector2(bw,60),func():resume_requested.emit(),true)
        _button("RETURN TO TITLE",Vector2(x,h*.64+73),Vector2(bw,50),func():menu_requested.emit())
    if not menu_buttons.is_empty():menu_buttons[0].grab_focus()
    queue_redraw()

func _toggle_quality()->void:
    quality=not quality
    quality_requested.emit(quality)
    show_state(state)

func transmit(who:String,line:String)->void:
    speaker=who
    dialogue=line
    line_time=7.5
    queue_redraw()

func inform(line:String)->void:
    action_notice=line
    notice_time=2.3

func _process(delta:float)->void:
    hud_phase+=delta
    if state=="vault":
        vault_preview_hold=maxf(0.,vault_preview_hold-delta)
        if vault_preview_hold<=0.:
            for preview in vault_preview_instances:preview.artifact.rotate_y(delta*.24 if not low_flash else 0.)
    if score!=previous_score:score_pulse=1.0;previous_score=score
    score_pulse=maxf(0.0,score_pulse-delta*2)
    if line_time>0:line_time-=delta
    if touch_hook>=0:hook_touch_age+=delta
    if notice_time>0:notice_time-=delta
    if vault_notice_time>0:vault_notice_time-=delta
    elif not vault_notice.is_empty():vault_notice_time=3.0;action_notice=vault_notice;vault_notice=""
    queue_redraw()

func _wrap_lines(text:String,width:float,fontsize:int)->Array[String]:
    text=locale.text(text)
    var key=[text,roundi(width),fontsize]
    if wrap_cache.has(key):return wrap_cache[key]
    var lines:Array[String]=[]
    var line=""
    for word in text.split(" "):
        var candidate=word if line.is_empty() else line+" "+word
        if font.get_string_size(candidate,HORIZONTAL_ALIGNMENT_LEFT,-1,fontsize).x>width and not line.is_empty():
            lines.append(line);line=word
        else:line=candidate
    if not line.is_empty():lines.append(line)
    if wrap_cache.size()>=96:wrap_cache.clear()
    wrap_cache[key]=lines
    return lines
func _contains_arabic(text:String)->bool:
    for i in range(text.length()):
        var c=text.unicode_at(i)
        if c>=0x600 and c<=0x6ff:return true
    return false
func _paragraph(text:String,position:Vector2,width:float,fontsize:int,color:Color)->float:
    var lines=_wrap_lines(text,width,fontsize)
    var y=position.y
    for l in lines:
        var rtl=locale.is_arabic() and _contains_arabic(l)
        draw_string(font,Vector2(position.x,y),l,HORIZONTAL_ALIGNMENT_RIGHT if rtl else HORIZONTAL_ALIGNMENT_LEFT,width if rtl else -1,fontsize,color)
        y+=fontsize*1.25
    return y

func _display_text(source:String)->String:
    var localized=locale.text(source)
    if not locale.is_arabic():return localized
    if bidi_fraction_regex==null:
        bidi_fraction_regex=RegEx.new();bidi_fraction_regex.compile("[0-9٠-٩]+\\s*/\\s*[0-9٠-٩]+")
    # Left-to-right numeric fractions are isolated inside RTL prose, so 1/9
    # cannot look like 9/1. Keep stored translation strings unchanged.
    return bidi_fraction_regex.sub(localized,String.chr(0x2066)+"$0"+String.chr(0x2069),true)
func _label(pos:Vector2,text:String,fs:int,c:Color=PALE,large:bool=false)->void:
    text=_display_text(text)
    draw_string(title_font if large else font,pos,text,HORIZONTAL_ALIGNMENT_LEFT,-1,fs,c)

func _fit(pos:Vector2,text:String,fs:int,width:float,c:Color=PALE,large:bool=false)->void:
    text=locale.text(text)
    var f=title_font if large else font
    var used=fs
    while used>12 and f.get_string_size(_display_text(text),HORIZONTAL_ALIGNMENT_LEFT,-1,used).x>width:used-=1
    _label(pos,text,used,c,large)
func _center(pos:Vector2,text:String,fs:int,c:Color=PALE)->void:
    text=locale.text(text)
    var s=font.get_string_size(_display_text(text),HORIZONTAL_ALIGNMENT_LEFT,-1,fs)
    _label(pos-Vector2(s.x/2,0),text,fs,c)

func _panel(rect:Rect2,bg:Color=PANEL,border:Color=Color(.28,.52,.53,.7))->void:
    draw_style_box(_style(bg,border),rect)

func _icon(c:Vector2,kind:int,r:float,col:Color)->void:
    if kind==0:
        draw_arc(c,r*.63,-PI*.8,PI*.8,24,col,2.7,true)
        draw_circle(c,r*.19,col)
        draw_line(c+Vector2(-r*.75,0),c+Vector2(-r*.47,0),col,2,true)
        draw_line(c+Vector2(r*.47,0),c+Vector2(r*.75,0),col,2,true)
    elif kind==1:
        draw_arc(c,r*.62,0,TAU,36,col,2.5,true)
        draw_arc(c,r*.30,0,TAU,24,col,2,true)
        for a in range(4):
            var v=Vector2.from_angle(a*PI/2)
            draw_line(c+v*r*.7,c+v*r*.96,col,2,true)
    elif kind==2:
        # Knife slot has its own angled blade silhouette, never the hook.
        var v=Vector2(.7,-.7)*r
        var u=Vector2(.7,.7)*r
        draw_colored_polygon(PackedVector2Array([c+v,c-v*.25+u*.24,c-v*.57,c-v*.25-u*.24]),col)
        draw_line(c-v*.2-u*.35,c-v*.2+u*.35,col,2.2,true)
        draw_line(c-v*.44,c-v*.90,col,3.2,true)
    elif kind==3:
        for k in range(3):
            draw_arc(c,r*(.25+k*.25),k*.75,k*.75+PI*1.55,24,col,2.3,true)
    elif kind==4:
        draw_line(c+Vector2(-r*.75,r*.7),c+Vector2(r*.75,-r*.7),col,3.4,true)
        draw_line(c+Vector2(-r*.35,r*.9),c+Vector2(r*.9,-r*.35),col,1.4,true)
    else:
        draw_polyline(PackedVector2Array([c+Vector2(r*.2,-r*.9),c+Vector2(-r*.48,.1*r),c+Vector2(r*.43,-.1*r),c+Vector2(-r*.12,r*.95)]),col,3,true)

func _primary_center()->Vector2:return Vector2(design_size.x-112,design_size.y-83)
func _chip_center(i:int)->Vector2:
    return Vector2(design_size.x*.5-157.5+i*63,design_size.y-39)
func _pause_center()->Vector2:return Vector2(design_size.x-45,43)
func _journal_center()->Vector2:return Vector2(design_size.x*.5,42)
func _listen_center()->Vector2:return Vector2(design_size.x-107,design_size.y-345)
func _fortress_prompt()->bool:return interaction_available and interaction_label in ["CHECK REQUIREMENTS","REQUEST ENTRY","OPEN"]
func _civic_prompt()->bool:return interaction_available and interaction_label in ["ASK ROAD WATCH","HEAR LOCAL ACCOUNT","REDEEM HOSPITALITY","SPEAK TO TRADER"]
func _reticle_center()->Vector2:
    # Aim is the camera's optical centre, not the centre of an asymmetrically
    # inset HUD. The safe layout affects controls, never the projectile ray.
    return to_design(size*.5)
func _fortress_prompt_rect()->Rect2:
    var at=_reticle_center()+Vector2(54.,24.)
    at.x=clampf(at.x,16.,design_size.x-238.)
    at.y=clampf(at.y,16.,design_size.y-82.)
    return Rect2(at,Vector2(222.,66.))
func _hook_center()->Vector2:return Vector2(design_size.x-64,design_size.y-262)
func _jump_center()->Vector2:return Vector2(design_size.x-154,design_size.y-262)
func _sprint_center()->Vector2:return Vector2(design_size.x-154,design_size.y-181)
func _crouch_center()->Vector2:return Vector2(design_size.x-64,design_size.y-181)
func _move_center()->Vector2:return Vector2(137,design_size.y-122)
func _mobility_button(c:Vector2,label:String,kind:int,active:bool=false)->void:
    var col=MINT if active else Color(.48,.85,1)
    draw_circle(c,32,Color(.018,.049,.064,.92));draw_arc(c,31,0,TAU,48,col,1.8,true)
    var top=c+Vector2(0,-6)
    if kind==0: # jump
        draw_circle(top+Vector2(5,-12),4,PALE)
        draw_polyline(PackedVector2Array([top+Vector2(-13,-8),top+Vector2(-2,-2),top+Vector2(9,-7),top+Vector2(-2,-2),top+Vector2(-7,12),top+Vector2(8,6)]),PALE,2.4,true)
    elif kind==1: # hook
        draw_polyline(PackedVector2Array([top+Vector2(-12,12),top+Vector2(0,-12),top+Vector2(12,12)]),PALE,2.8,true)
    elif kind==2: # sprint
        draw_circle(top+Vector2(8,-10),4,PALE)
        draw_polyline(PackedVector2Array([top+Vector2(-12,-5),top+Vector2(-1,-5),top+Vector2(5,3),top+Vector2(15,11),top+Vector2(4,3),top+Vector2(-7,10)]),PALE,2.8,true)
        for j in range(2):draw_line(top+Vector2(-17,-9+j*6),top+Vector2(-10,-9+j*6),PALE,1.5,true)
    else: # crouch
        draw_circle(top+Vector2(5,-10),4,PALE)
        draw_polyline(PackedVector2Array([top+Vector2(3,-4),top+Vector2(-7,4),top+Vector2(5,7),top+Vector2(0,13),top+Vector2(12,13),top+Vector2(5,7)]),PALE,2.8,true)
    _center(c+Vector2(0,22),label,10,PALE)


func _draw_frontdoor(w:float,h:float)->void:
    # Original painted title key art: not a gameplay render. Fit a single compressed
    # texture by cover crop; title imagery is independent of streamed terrain.
    # The restrained nine-node chronology insignia is still live vector UI.
    if title_art!=null:
        var ts=title_art.get_size()
        var cover=maxf(w/ts.x,h/ts.y)
        var span=Vector2(w,h)/cover
        draw_texture_rect_region(title_art,Rect2(0,0,w,h),Rect2((ts-span)*.5,span))
        draw_rect(Rect2(0,0,w,h),Color(.005,.010,.022,.18))
    else:
        draw_rect(Rect2(0,0,w,h),Color(.005,.010,.022,.74))
    var center=Vector2(w*.5,h*.53)
    var radius=minf(265.,h*.38)
    draw_circle(center,radius+5,Color(.004,.012,.022,.36))
    for r in [radius,radius*.85,radius*.39]:
        draw_arc(center,r,0,TAU,128,Color(.51,.74,.79,.12),1.4,true)
    for i in range(9):
        var a=-PI*.5+TAU*i/9
        var u=Vector2.from_angle(a)
        var v=Vector2.from_angle(a+TAU*4/9.)
        draw_line(center+u*radius*.85,center+v*radius*.85,Color(.39,.65,.69,.055),1.,true)
        draw_circle(center+u*radius,2.6,Color(.84,.62,.38,.24))
    draw_line(Vector2(w*.5-132,69),Vector2(w*.5+132,69),Color(.75,.52,.30,.44),1.,true)
    var t=title_font.get_string_size("V E S P E R",HORIZONTAL_ALIGNMENT_LEFT,-1,68)
    draw_string(title_font,Vector2(w*.5-t.x*.5,139),"V E S P E R",HORIZONTAL_ALIGNMENT_LEFT,-1,68,PALE)
    _center(Vector2(w*.5,171),"SIGNAL ZERO",17,AMBER)
    if frontdoor_page=="home":
        _center(Vector2(w*.5,h-91),"NINE WORLDS. ONE FRACTURED HISTORY.",14,MUTED)
    elif frontdoor_page=="play":
        _center(Vector2(w*.5,212),"SELECT MODE",14,MUTED)
    elif frontdoor_page=="settings":
        _center(Vector2(w*.5,209),"SETTINGS",16,MUTED)
        if not locale_notice.is_empty():_center(Vector2(w*.5,h-110),locale_notice,15,MINT)
    elif frontdoor_page=="stats":
        _center(Vector2(w*.5,209),"STATS",16,MUTED)
        var ty=h*.42
        _center(Vector2(w*.5,ty-47),"RELICS INSTALLED   %d / %d"%[vault_owned.size(),vault_items.size()],21,PALE)
        _center(Vector2(w*.5,ty-4),"ECHO SHARDS   %d"%vault_credits,21,AMBER)
        _center(Vector2(w*.5,ty+39),"PERSONAL BEST  %08d"%title_stats_best,20,PALE)
    elif frontdoor_page=="exit":
        _center(Vector2(w*.5,260),"ARE YOU SURE?",22,AMBER)
    _center(Vector2(w*.5,h-42),"OFFLINE ADVENTURE",11,Color(.63,.72,.76,.64))
    _label(Vector2(w-105,33),"ACCORD",12,Color(.63,.72,.76,.64))
func _draw()->void:
    if font==null:return
    if state!="play" and state!="pause" and (ui_offset.length()>.5 or (design_size*ui_scale).distance_to(size)>.5):draw_rect(Rect2(Vector2.ZERO,size),Color(.005,.010,.022,.96))
    draw_set_transform(ui_offset,0.,Vector2.ONE*ui_scale)
    var w=design_size.x;var h=design_size.y
    if state=="menu":
        _draw_frontdoor(w,h)
        return
    if state=="ending":
        draw_texture_rect(menu_gradient,Rect2(Vector2.ZERO,design_size),false)
        _label(Vector2(48,47),"VESPER",26,AMBER,true)
        _label(Vector2(43,h*.27),"VESPER",108,PALE,true)
        _label(Vector2(51,h*.34),"SIGNAL ZERO",27,AMBER,true)
        _paragraph(ending_copy,Vector2(72,h*.45),minf(490,w*.45),23,PALE)
        _label(Vector2(72,h*.56),"CHAPTER 01 COMPLETE  /  THE WORLDS AWAIT",21,MINT)
        return
    if state=="vault":
        _draw_vault(w,h)
        return
    if state=="rift_end":
        draw_rect(Rect2(Vector2.ZERO,design_size),Color(.012,.018,.04,.96))
        draw_rect(Rect2(0,0,w,7),Color(.64,.32,1))
        _center(Vector2(w*.5,h*.17),"R I F T   /   "+("S E A L E D" if rift_success else "L O S T"),30,MINT if rift_success else Color(1,.37,.25))
        _center(Vector2(w*.5,h*.36),"%d  HOSTILES DISPERSED"%rift_kills,43,PALE)
        _center(Vector2(w*.5,h*.49),"+%d ECHO SHARDS"%rift_reward,27,AMBER)
        _center(Vector2(w*.5,h*.59),"The Alliance is safe." if rift_success else "The breach remains open. Try a different power.",19,MUTED)
        return
    if state=="rush_end":
        draw_rect(Rect2(Vector2.ZERO,design_size),Color(.012,.028,.041,.96))
        draw_rect(Rect2(0,0,w,7),AMBER)
        _center(Vector2(w*.5,h*.16),"S U R G E    /    T R I A L   C O M P L E T E",24,MINT)
        _center(Vector2(w*.5,h*.35),"%08d"%score,62,AMBER)
        _center(Vector2(w*.5,h*.43),"PERSONAL BEST  %08d"%rush_best,19,PALE)
        _center(Vector2(w*.5,h*.51),"STUNTS  %d / 5"%rush_marks.count(true),20,MINT)
        _center(Vector2(w*.5,h*.59),"+%d ECHO SHARDS  /  VAULT UNLOCKS"%rush_reward,19,MINT)
        return
    if state=="intro":
        draw_rect(Rect2(0,0,w,56),Color(0,0,0,.84));draw_rect(Rect2(0,h-160,w,160),Color(0,0,0,.84))
        _label(Vector2(36,37),"VESPER  /  CHAPTER 01   —   QUAY 07",20,AMBER,true)
        _label(Vector2(55,h-114),speaker,17,MINT)
        _paragraph(dialogue,Vector2(55,h-80),w-390,21,PALE)
        return
    if state=="frontier_map":
        if frontier_page==2:_draw_world_ledger(w,h)
        elif frontier_page==3:_draw_reach_map(w,h)
        elif frontier_archive:_draw_relic_archive(w,h)
        else:_draw_frontier_map(w,h)
        return
    if state=="journal":
        draw_rect(Rect2(Vector2.ZERO,design_size),Color(.009,.022,.035,.97))
        draw_rect(Rect2(0,0,w,7),AMBER)
        _label(Vector2(36,56),"V E S P E R    /    W I T N E S S   A R C H I V E",23,AMBER,true)
        _label(Vector2(36,92),"%d OF 3 RECORDINGS DECODED"%witness_records.count(true),15,MINT)
        var card_w=(w-104)/3
        for i in range(3):
            var x=36+i*(card_w+16)
            var known:bool=bool(witness_records[i])
            _panel(Rect2(x,128,card_w,h-245),Color(.035,.08,.105,.98),MINT if known else Color(.24,.34,.40))
            _label(Vector2(x+18,164),"WITNESS   /   %02d"%(i+1),15,MUTED)
            _label(Vector2(x+18,196),"DECODED" if known else "SIGNAL LOST",26,MINT if known else AMBER,true)
            if i<witness_titles.size() and known:
                _paragraph(str(witness_titles[i]),Vector2(x+18,235),card_w-36,17,AMBER)
                _paragraph(str(witness_lines[i]),Vector2(x+18,285),card_w-36,18,PALE)
            else:
                var clues=["West forecourt / factory doors.","East loading lane / across the quay.","West approach / before the Array."]
                _paragraph(clues[i]+" Approach, face the witness and listen.",Vector2(x+18,242),card_w-36,18,MUTED)
            # Archival waveform is an intentional UI illustration, not a recorded audio waveform.
            var y0=h-226
            draw_line(Vector2(x+18,y0),Vector2(x+card_w-18,y0),Color(.22,.35,.41),1)
            for j in range(34):
                var a=3.0+24.0*absf(sin(float(j)*.46+i*1.7)*cos(float(j)*.19+i)) if known else 3.0
                var xx=x+22+j*(card_w-44)/33
                draw_line(Vector2(xx,y0-a),Vector2(xx,y0+a),MINT if known else Color(.24,.34,.39),2.0,true)
            _label(Vector2(x+18,y0+48),"FORENSIC RECORD" if known else "AWAITING CONTACT",14,AMBER if known else MUTED)
        _label(Vector2(36,h-44),"DISCOVER THE TRUTH  /  YOUR PATH IS YOURS.",14,MUTED)
        return
    if state=="pause":
        draw_rect(Rect2(Vector2.ZERO,design_size),Color(.008,.025,.036,.82))
        _panel(Rect2(w*.5-224,h*.14,448,h*.79),Color(.011,.028,.042,.94),Color(.38,.65,.63,.78))
        draw_rect(Rect2(w*.5-224,h*.14,448,3),MINT)
        _center(Vector2(w*.5,h*.22),"SETTINGS" if pause_settings else "SIGNAL PAUSED",28,MINT)
        _center(Vector2(w*.5,h*.30),"Your journey is preserved",17,PALE)
        if pause_settings and not locale_notice.is_empty():_center(Vector2(w*.5,h*.88),locale_notice,14,MINT)
        return
    if state!="play" or player==null:return
    var c=_reticle_center()
    # Objective and mission state: concise, no large permanent text box.
    var zone_color:Color=realm_color if frontier_mode and not realm_name.is_empty() else FrontierMap.REGIONS[clampi(frontier_region,0,2)].color if frontier_mode else MINT
    # Reference composition: vitality and stamina above the objective, score at top right.
    var hp_ratio=clampf(frontier_hp/maxf(1.,frontier_max_hp) if frontier_mode else rift_hp/maxf(1.,rift_max_hp) if rift_mode else 1.,0.,1.)
    var emblem=Vector2(57,51)
    var diamond=PackedVector2Array([emblem+Vector2(0,-30),emblem+Vector2(30,0),emblem+Vector2(0,30),emblem+Vector2(-30,0)])
    draw_colored_polygon(diamond,Color(.10,.16,.20,.94));diamond.append(diamond[0]);draw_polyline(diamond,AMBER,1.6,true)
    for i in range(8):
        var d=Vector2.from_angle(i*TAU/8.)
        draw_line(emblem+d*5,emblem+d*(17 if i%2==0 else 9),AMBER,1.5,true)
    draw_circle(emblem,4,AMBER)
    draw_rect(Rect2(87,35,180,13),Color(.09,.13,.17,.88));draw_rect(Rect2(89,37,176*hp_ratio,9),Color(.82,.19,.17))
    if frontier_mode or rift_mode:_label(Vector2(95,29),"%d / %d"%[ceili(frontier_hp if frontier_mode else rift_hp),roundi(frontier_max_hp if frontier_mode else rift_max_hp)],11,PALE)
    draw_rect(Rect2(87,55,150,8),Color(.10,.13,.15,.86));draw_rect(Rect2(89,57,146*clampf(player.stamina,0.,1.),4),AMBER)
    _panel(Rect2(22,105,300 if frontier_mode else 367,78 if not frontier_mode else 65),Color(.015,.035,.048,.82),zone_color.darkened(.45))
    if frontier_mode:draw_rect(Rect2(22,113,3,48),zone_color)
    _label(Vector2(40,128),"OBJECTIVE" if not reach_objective.is_empty() else "CHRONOLOGY  /  ECHO WORLD" if frontier_mode and not realm_name.is_empty() else "FRONTIERS  /  EXPEDITION" if frontier_mode else "THE BREACH   /   RIFT INCURSION" if rift_mode else "BREAKWATER   /   SURGE" if rush_mode else "QUAY 07     /     RELAY NETWORK",14,MUTED)
    _fit(Vector2(40,155),reach_objective if not reach_objective.is_empty() else (realm_name if frontier_mode and not realm_name.is_empty() else (["SALTWORKS REACH","IRIS TERRACES","SUNFALL RIDGE"][frontier_region] if frontier_southern else str(FrontierMap.REGIONS[frontier_region].name)) if frontier_region>=0 else "EAST GATE") if frontier_mode else ("WAVE %d / %d   •   %d HOSTILES"%[rift_wave,rift_max_wave,rift_remaining]) if rift_mode else ("TIME %02d  /  COMBO ×%d"%[ceili(rush_time),rush_multiplier] if rush_started else "FIRST CAST STARTS THE TRIAL") if rush_mode else objective,19,267. if frontier_mode else 333.,PALE)
    for i in range(5 if rush_mode else 3):
        draw_rect(Rect2(40+i*32,160 if frontier_mode else 165,24,3 if frontier_mode else 4),MINT if (bool(rush_marks[i]) if rush_mode else i<=frontier_region if frontier_mode else i<rift_wave if rift_mode else i<relay_count) else Color(.24,.34,.37))
    _panel(Rect2(w-264,20,178,58),Color(.02,.055,.07,.82),Color(.27,.50,.51,.72))
    _label(Vector2(w-245,38),"SIGNAL POINTS",13,MUTED)
    _label(Vector2(w-245,66),"%06d"%score,25,AMBER.lerp(Color.WHITE,score_pulse*.8),true)
    if frontier_mode:_label(Vector2(w-245,95),"ECHO SHARDS   %d"%vault_credits,12,AMBER)
    if rush_mode and rush_started:
        var combo_color=AMBER if rush_multiplier>1 else MINT
        _label(Vector2(38,212),"×%d"%rush_multiplier,35,combo_color,true)
        _label(Vector2(95,205),"CHAIN",13,MUTED)
        _label(Vector2(40,245),"CONTRACT: "+rush_contract,13,AMBER)
        draw_rect(Rect2(40,221,190,4),Color(.17,.25,.29))
        draw_rect(Rect2(40,221,190*clampf(rush_time/90.0,0,1),4),combo_color)
    if frontier_mode:
        # Compact, one glance expedition cluster. Full names/progress stay in Atlas.
        var owned=0
        for e in frontier_relics.values():
            if e.status in ["claimed","bonded"]:owned+=1
        # Only contextual expedition information lives beneath the objective;
        # vitality already has its permanent reference-position bar.
        var info_y=177.
        if not reach_name.is_empty() or not realm_status.is_empty():
            _panel(Rect2(22,info_y,300,26),Color(.012,.033,.044,.65),zone_color.darkened(.55))
            _fit(Vector2(36,info_y+18),reach_name if not reach_name.is_empty() else realm_status,12,272.,PALE)
            info_y+=30.
        if not expedition_instrument.is_empty():
            _panel(Rect2(22,info_y,305,26),Color(.012,.028,.045,.75),AMBER)
            _fit(Vector2(36,info_y+18),expedition_instrument,12,276.,AMBER,true)
            info_y+=30.
        var companion="RETURN TO ROAD" if not realm_name.is_empty() else "SCOUT ACTIVE" if frontier_scout else "WARDEN ACTIVE" if frontier_warden else "SIGNAL RESTORED" if frontier_complete else ""
        if not companion.is_empty():
            _label(Vector2(36,info_y+16),companion,11,zone_color);info_y+=24.
        if not frontier_danger.is_empty():
            _panel(Rect2(22,info_y,300,29),Color(.13,.054,.025,.90),AMBER)
            _fit(Vector2(36,info_y+20),frontier_danger,14,270,AMBER)
        if not frontier_boss.is_empty():
            _panel(Rect2(w*.5-208,70,416,58),Color(.07,.027,.025,.94),Color(.92,.49,.23,.85))
            _center(Vector2(w*.5,89),str(frontier_boss.name),16,PALE)
            draw_rect(Rect2(w*.5-191,99,382,8),Color(.25,.11,.08))
            draw_rect(Rect2(w*.5-191,99,382*clampf(frontier_boss.hp/frontier_boss.max,0,1),8),Color(1,.48,.18))
            draw_rect(Rect2(w*.5-191,111,382*clampf(frontier_boss.guard/maxf(1,frontier_boss.guard_max),0,1),4),Color(.29,.78,1))
    if rift_mode:
        _panel(Rect2(22,190,367,74),Color(.025,.045,.065,.94),Color(.62,.30,.95,.8))
        _label(Vector2(40,212),"VITALITY",14,PALE)
        _label(Vector2(293,212),"%d / %d"%[ceili(rift_hp),int(rift_max_hp)],14,MINT)
        draw_rect(Rect2(40,223,329,10),Color(.17,.20,.28))
        draw_rect(Rect2(40,223,329*clampf(rift_hp/rift_max_hp,0,1),10),MINT.lerp(Color(1,.28,.24),1.0-rift_hp/rift_max_hp))
        _label(Vector2(40,253),rift_message,13,AMBER)
        for i in range(mini(3,rift_allies.size())):
            var a=rift_allies[i];var ay=271+i*31
            _panel(Rect2(22,ay,260,28),Color(.017,.034,.048,.82),Color(.18,.38,.37,.65))
            _label(Vector2(31,ay+18),str(a.name).split(" / ")[0],13,MINT)
            draw_rect(Rect2(125,ay+10,143,7),Color(.19,.24,.29))
            draw_rect(Rect2(125,ay+10,143*clampf(float(a.hp)/maxf(1,float(a.max)),0,1),7),Color(.33,.78,.72))
        if rift_boss_hp>0:
            _panel(Rect2(w*.5-215,98,430,48),Color(.025,.025,.065,.93),Color(.72,.28,.92,.8))
            _center(Vector2(w*.5,116),rift_boss_name,16,PALE)
            draw_rect(Rect2(w*.5-195,126,390,7),Color(.20,.11,.22))
            draw_rect(Rect2(w*.5-195,126,390*clampf(rift_boss_hp/rift_boss_max,0,1),7),Color(.76,.32,1))
            draw_rect(Rect2(w*.5-195,136,390*clampf(rift_boss_guard/rift_boss_guard_max,0,1),3),Color(.35,.84,1))
    var jc=_journal_center()
    if frontier_mode:
        _panel(Rect2(jc-Vector2(86,22),Vector2(172,44)),Color(.02,.06,.08,.88),MINT)
        _center(jc+Vector2(0,5),"ATLAS   %d / %d"%[frontier_realms.size(),Chronology.ALL_REALMS.size()],15,MINT)
    elif not rift_mode and not rush_mode:
        _panel(Rect2(jc-Vector2(74,22),Vector2(148,44)),Color(.02,.06,.08,.88))
        _center(jc+Vector2(0,5),"ARCHIVE  %d / 3"%witness_records.count(true),15,MINT)
    elif rift_mode and not rift_forecast.is_empty():
        _panel(Rect2(jc-Vector2(215,20),Vector2(430,36)),Color(.05,.025,.08,.90),Color(.60,.32,.9,.7))
        _center(jc+Vector2(0,3),rift_forecast,13,AMBER)
        if not compass_line.is_empty():_center(jc+Vector2(0,33),compass_line,13,MINT)
    var pc=_pause_center()
    draw_circle(pc,29,INK)
    draw_arc(pc,28,0,TAU,32,MUTED,1.4,true)
    draw_rect(Rect2(pc+Vector2(-7,-9),Vector2(4,18)),PALE)
    draw_rect(Rect2(pc+Vector2(3,-9),Vector2(4,18)),PALE)
    # Crosshair with discrete brackets: clear target state without permanently cluttering view.
    var ret=MINT if player.aim_label!="" else Color(.94,.97,.97,.76)
    for i in range(4):
        var d=Vector2.from_angle(i*PI/2)
        draw_line(c+d*6,c+d*13,ret,2,true)
    draw_circle(c,1.7,ret)
    if not player.aim_label.is_empty():
        _center(c+Vector2(0,34),player.aim_label,15,ret)
    if player.charging:
        draw_arc(c,26,-PI/2,-PI/2+TAU*player.charge,64,AMBER,4,true)
        _center(c+Vector2(0,58),"RELEASE  /  %d%%"%int(player.charge*100),14,AMBER)
    if waypoint_visible:
        var wp=waypoint_point
        var r=13.0
        draw_colored_polygon(PackedVector2Array([wp+Vector2(0,-r),wp+Vector2(r,0),wp+Vector2(0,r),wp+Vector2(-r,0)]),Color(.03,.08,.10,.82))
        draw_polyline(PackedVector2Array([wp+Vector2(0,-r),wp+Vector2(r,0),wp+Vector2(0,r),wp+Vector2(-r,0),wp+Vector2(0,-r)]),AMBER,2,true)
        _center(wp+Vector2(0,-21),waypoint_label,13,AMBER)
        _center(wp+Vector2(0,31),"%dm"%int(waypoint_distance),13,PALE)
    # Floating dialogue subtitles, objective remains optional.
    if line_time>0:
        # Subtitles occupy only as much height as their actual wrapped text.
        # Keep the touch power strip and central reticle completely clear.
        var sub_width=minf(530.0,w*.47)
        var lines=_wrap_lines(dialogue,sub_width-32,16)
        var sub_h=30.0+lines.size()*20.0
        var top=h-110.0-sub_h
        _panel(Rect2(w*.5-sub_width*.5,top,sub_width,sub_h),Color(.012,.026,.037,.73),Color(.18,.38,.40,.55))
        draw_rect(Rect2(w*.5-sub_width*.5,top+9,3,sub_h-18),zone_color)
        _label(Vector2(w*.5-sub_width*.5+15,top+18),speaker,12,zone_color)
        for i in range(lines.size()):
            _label(Vector2(w*.5-sub_width*.5+15,top+38+i*20),lines[i],16,PALE)
    if notice_time>0:
        _center(Vector2(w*.5,h*.27),action_notice,20,AMBER)
    var j=joy_origin if touch_move>=0 else _move_center()
    var k=joy_current if touch_move>=0 else j
    draw_circle(j,59,Color(.01,.06,.08,.34))
    draw_arc(j,58,0,TAU,48,Color(.54,.77,.78,.46),1.9,true)
    for i in range(4):
        var d=Vector2.from_angle(i*PI*.5);var u=Vector2(-d.y,d.x)
        draw_colored_polygon(PackedVector2Array([j+d*52,j+d*43+u*6,j+d*43-u*6]),Color(.88,.92,.91,.48))
    draw_circle(k,26,Color(.52,.61,.61,.40))
    draw_arc(k,25,0,TAU,32,Color(.64,.92,.89,.71),1.6,true)
    var p=_primary_center()
    var palette=[MINT,AMBER,Color(.48,.85,1),Color(.76,.38,1),Color(1,.36,.24),Color(.33,.65,1)]
    var active_col:Color=palette[player.mode]
    draw_circle(p,63,Color(active_col.r,active_col.g,active_col.b,.09+sin(hud_phase*3.5)*.025))
    draw_circle(p,57,Color(.014,.059,.079,.94))
    draw_circle(p,44,Color(active_col.r,active_col.g,active_col.b,.12))
    draw_arc(p,56,0,TAU,64,active_col.darkened(.32),2,true)
    for i in range(12):
        var phase=TAU*i/12.0-PI/2
        draw_arc(p,55,phase,phase+.34,7,active_col if player.power_cooldown<=0 else active_col.darkened(.5),2.7,true)
    for arc_i in range(4):
        var arc=PI*.5*arc_i+hud_phase*.30
        draw_arc(p,62,arc,arc+.33,10,active_col,2.4,true)
    if player.power_cooldown>0:
        draw_arc(p,49,-PI*.5,-PI*.5+TAU*clampf(player.power_cooldown/.46,0,1),48,AMBER,4,true)
    if player.charging:draw_arc(p,63,-PI/2,-PI/2+player.charge*TAU,64,AMBER,5,true)
    if player.mode==4:
        draw_arc(p,49,-PI*.5,-PI*.5+TAU*clampf(player.shear_heat,0,1),48,Color(1,.31,.15),5,true)
        _center(p+Vector2(0,-75),"COOLING" if player.shear_overheated else "HEAT %d%%"%int(player.shear_heat*100),13,AMBER)
        if player.shearing:
            draw_arc(c,19,-PI*.5,-PI*.5+TAU*(1.0-player.shear_heat),48,Color(1,.23,.12),3,true)
            if player.shear_contact_time>0:
                var hitcol=Color(1,.86,.43) if player.shear_hit_confirm>0 else Color(.90,.58,.30)
                for v in [Vector2(-1,-1),Vector2(1,-1),Vector2(-1,1),Vector2(1,1)]:
                    draw_line(c+v*9,c+v*(16 if player.shear_hit_confirm>0 else 12),hitcol,2.4,true)
                _center(c+Vector2(0,46),"CUT CONFIRMED" if player.shear_hit_confirm>0 else "SURFACE CONTACT",12,hitcol)
    _icon(p-Vector2(0,7),player.mode,22,active_col)
    var label=player.ability_names[player.mode]
    if player.mode==0 and is_instance_valid(player.held_actor):label="THROW ENTITY"
    elif player.mode==0 and is_instance_valid(player.held):
        var ds:String=player.world.dock_state(player.held)
        label="DOCK" if ds=="ready" else ("BLOCKED" if ds=="blocked" else "THROW")
    if player.mode==4:label="HOLD / CUT" if not player.shearing else "CUTTING"
    _center(p+Vector2(0,31),label,13,active_col)
    _panel(Rect2(w*.5-196,h-76,392,72),Color(.013,.035,.05,.97),Color(.20,.46,.50,.95))
    # Cut-corner tab and frame, anchored to the same six touch slots.
    var tab=PackedVector2Array([Vector2(w*.5-105,h-102),Vector2(w*.5+105,h-102),Vector2(w*.5+116,h-90),Vector2(w*.5+105,h-78),Vector2(w*.5-105,h-78),Vector2(w*.5-116,h-90)])
    draw_colored_polygon(tab,Color(.023,.047,.065,.97));tab.append(tab[0]);draw_polyline(tab,Color(.45,.65,.69,.8),1.2,true)
    _center(Vector2(w*.5,h-85),"WEAPONS BAG",13,PALE)
    for side in [-1.,1.]:
        var x=w*.5+side*196
        draw_polyline(PackedVector2Array([Vector2(x,h-20),Vector2(x,h-62),Vector2(x-side*14,h-76),Vector2(x-side*36,h-76)]),MINT,3.,true)
    for i in range(6):
        var v=_chip_center(i)-Vector2(0,7)
        var col:Color=palette[i] if i==player.mode else MUTED
        var hex=PackedVector2Array()
        for hex_i in range(6):hex.append(v+Vector2.from_angle(hex_i*TAU/6+PI/6)*25.5)
        draw_colored_polygon(hex,Color(col.r,col.g,col.b,.22 if i==player.mode else .065))
        hex.append(hex[0]);draw_polyline(hex,col,2.8 if i==player.mode else 1.1,true)
        if i==player.mode:draw_rect(Rect2(v.x-12,v.y-29,24,2),col)
        _icon(v,i,13,col)
        _center(v+Vector2(0,32),player.ability_names[i],10,col)
    _mobility_button(_jump_center(),"JUMP",0)
    _mobility_button(_hook_center(),"HOOK",1,player.grapple_on)
    _mobility_button(_sprint_center(),"SPRINT",2,player.sprint_active)
    _mobility_button(_crouch_center(),"CROUCH",3,player.crouched)
    if _fortress_prompt() or _civic_prompt():
        var r=_fortress_prompt_rect();var icon=r.position+Vector2(27.,26.)
        _panel(Rect2(r.position+Vector2(20,3),Vector2(r.size.x-20,44)),Color(.07,.075,.08,.91),Color(.86,.70,.42,.84))
        draw_circle(icon,25,Color(.055,.06,.068,.96));draw_arc(icon,25,0,TAU,48,AMBER,2.8,true)
        if _civic_prompt():
            if interaction_label=="REDEEM HOSPITALITY":
                draw_line(icon+Vector2(-10.,0.),icon+Vector2(10.,0.),MINT,3.,true)
                draw_line(icon+Vector2(0.,-10.),icon+Vector2(0.,10.),MINT,3.,true)
            else:
                # A conversation symbol, visually distinct from the gate.
                var outline=PackedVector2Array([icon+Vector2(-12,-8),icon+Vector2(12,-8),icon+Vector2(12,7),icon+Vector2(-1,7),icon+Vector2(-7,13),icon+Vector2(-7,7),icon+Vector2(-12,7),icon+Vector2(-12,-8)])
                draw_polyline(outline,PALE,1.8,true)
                for x in [-5.,0.,5.]:draw_circle(icon+Vector2(x,-.5),1.2,PALE)
        else:
            # Door silhouette, not one of the combat power glyphs.
            draw_rect(Rect2(icon+Vector2(-10,-13),Vector2(22,26)),Color(.92,.87,.75),false,1.8)
            draw_colored_polygon(PackedVector2Array([icon+Vector2(-7,-11),icon+Vector2(5,-7),icon+Vector2(5,12),icon+Vector2(-7,9)]),PALE)
            draw_circle(icon+Vector2(2,1),1.6,INK)
        var localized=locale.text(interaction_label)
        var fs=19
        while fs>12 and font.get_string_size(localized,HORIZONTAL_ALIGNMENT_LEFT,-1,fs).x>154.:fs-=1
        _center(r.position+Vector2(127,31),localized,fs,PALE)
        _center(r.position+Vector2(127,63),"INTERACT / R",12,AMBER)
    elif interaction_available:
        var lc=_listen_center()
        _panel(Rect2(lc-Vector2(91,29),Vector2(182,58)),Color(.10,.13,.15,.95),AMBER)
        var fsize=16 if frontier_mode else 19
        while fsize>11 and font.get_string_size(locale.text(interaction_label),HORIZONTAL_ALIGNMENT_LEFT,-1,fsize).x>168:fsize-=1
        _center(lc+Vector2(0,2),interaction_label,fsize,AMBER)
        _center(lc+Vector2(0,21),("EXPEDITION  /  R" if frontier_mode else "WITNESS  /  R"),11,PALE)
    _center(_move_center()+Vector2(0,76),"MOVE",12,PALE)
    _center(Vector2(w-112,h-9),"POWER",10,PALE)

func _vault_stage(rect:Rect2,col:Color)->void:
    # Intentional technical exhibit: actual product in lit 3D viewport.
    var inner=Rect2(rect.position+Vector2(16,63),Vector2(rect.size.x-32,143))
    draw_rect(inner,Color(.013,.024,.042,.98))
    var c=inner.get_center()
    for j in range(4):
        var ratio=1.-j*.16
        var pts=PackedVector2Array([c+Vector2(-91*ratio,67*ratio),c+Vector2(0,83*ratio),c+Vector2(91*ratio,67*ratio),c+Vector2(0,51*ratio),c+Vector2(-91*ratio,67*ratio)])
        draw_polyline(pts,Color(col.r,col.g,col.b,.11),1,true)
    # etched radial arcs and fine detailing, no misleading live graphic
    draw_arc(c,61,0,TAU,64,Color(col.r,col.g,col.b,.24),1.2,true)
    draw_arc(c,68,0,PI*1.2,48,Color(col.r,col.g,col.b,.32),1.8,true)
    for j in range(8):
        var dir=Vector2.from_angle(j*TAU/8.)
        draw_line(c+dir*63,c+dir*69,Color(col.r,col.g,col.b,.5),1.5,true)
    draw_line(inner.position+Vector2(0,4),inner.position+Vector2(28,4),col,2,true)
    draw_line(inner.end-Vector2(28,4),inner.end-Vector2(0,4),col,2,true)
func _draw_vault(w:float,h:float)->void:
    draw_rect(Rect2(Vector2.ZERO,design_size),Color(.008,.020,.032,.99))
    var teal=Color(.34,.89,.78);var bronze=Color(.95,.72,.36)
    draw_rect(Rect2(0,0,w,5),teal)
    _label(Vector2(34,45),"ECHO VAULT",36,PALE,true)
    _label(Vector2(36,70),"FORGED RELICS   /   EARNED THROUGH PLAY",13,MUTED)
    _label(Vector2(w*.43,45),"MASTERY  %d / 3"%mini(vault_tier,3),16,teal)
    _label(Vector2(w*.43,69),"%02d / %02d INSTALLED   •   %d WORLD MASTERY"%[vault_owned.size(),VaultCatalog.ITEMS.size(),vault_mastery],12,MUTED)
    for i in range(3):draw_rect(Rect2(w*.43+i*38,80,31,4),teal if i<mini(vault_tier,3) else Color(.17,.29,.34))
    _panel(Rect2(w-258,16,225,74),Color(.075,.082,.087),bronze)
    _label(Vector2(w-242,40),"ECHO SHARDS",13,MUTED)
    _label(Vector2(w-242,70),str(vault_credits),30,bronze,true)
    draw_line(Vector2(34,96),Vector2(w-34,96),Color(.20,.39,.44),1,true)
    var items=vault_visible()
    for i in range(items.size()):
        var item=items[i];var rect=_vault_card_rect(i);var x=rect.position.x;var y=rect.position.y
        var col=VaultPreview.palette(int(item.design));var owned=bool(vault_owned.get(item.id,false));var sealed=_vault_sealed(item)
        _panel(rect,Color(.022,.044,.063,.98),teal if owned else Color(col.r,col.g,col.b,.57))
        draw_rect(Rect2(x+13,y+14,3,39),col)
        _fit(Vector2(x+25,y+31),str(item.name),27,rect.size.x-45,PALE,true)
        _label(Vector2(x+25,y+51),("INSTALLED  •  PERMANENT" if owned else "SEALED • "+_vault_requirement(item) if sealed else "AVAILABLE  •  PERMANENT"),12,teal if owned else bronze if sealed else MUTED)
        _vault_stage(rect,col)
        var p=rect.position+Vector2(rect.size.x*.5,133.)
        if i<vault_preview_instances.size():
            draw_texture_rect(vault_preview_instances[i].texture,Rect2(p-Vector2(110,71),Vector2(220,142)),false,Color(.76,.79,.82,.95) if sealed else Color.WHITE)
        else:_icon(p,int(item.design)%6,43,col)
        _fit(Vector2(x+16,y+222),str(item.effect),22,rect.size.x-32,col,true)
        _paragraph(str(item.detail),Vector2(x+16,y+244),rect.size.x-32,15,PALE)
        _paragraph(str(item.clue),Vector2(x+16,y+299),rect.size.x-32,12,MUTED)
        draw_line(Vector2(x+16,rect.end.y-95),Vector2(rect.end.x-16,rect.end.y-95),Color(.23,.38,.44,.72),1,true)
        _label(Vector2(x+16,rect.end.y-72),"INSTALLED" if owned else "%d SHARDS"%int(item.cost),16,teal if owned else bronze)
        var state0="ACTIVE" if owned else "SEALED" if sealed else "AFFORDABLE" if vault_credits>=int(item.cost) else "INSUFFICIENT"
        var txtwidth=font.get_string_size(locale.text(state0),HORIZONTAL_ALIGNMENT_LEFT,-1,12).x
        _label(Vector2(rect.end.x-16-txtwidth,rect.end.y-72),state0,12,teal if owned else MUTED)
    var upcoming:Dictionary={}
    for item in vault_items:
        if not vault_owned.get(item.id,false) and _vault_sealed(item):
            if upcoming.is_empty() or int(item.runs)<int(upcoming.runs):upcoming=item
    _label(Vector2(34,h-68),VaultCatalog.CATEGORY_NOTES[vault_page],13,teal)
    _fit(Vector2(34,h-43),action_notice if vault_notice_time>0 else "NEXT SIGNAL  /  "+str(upcoming.name)+" • "+_vault_requirement(upcoming) if not upcoming.is_empty() else "ALL TIERS OPEN — EVERY INSTALL HAS A REAL EFFECT",18,w-320,PALE,true)
    _label(Vector2(34,h-22),"EARN SHARDS FROM WORLD TRUTHS, FIELDWORK, RELICS OR TRIALS. NO REAL MONEY.",11,MUTED)
func _realm_mark(c:Vector2,id:String,radius:float,tint:Color)->void:
    draw_arc(c,radius,0,TAU,36,Color(tint.r,tint.g,tint.b,.55),1.6,true)
    match id:
        "clockwork":
            for j in range(8):
                var v=Vector2.from_angle(j*TAU/8)
                draw_line(c+v*radius*.56,c+v*radius*.88,tint,3,true)
            draw_arc(c,radius*.42,0,TAU,24,tint,3,true)
            draw_line(c,c+Vector2(-radius*.12,-radius*.32),tint,2,true)
        "verdant":
            var path=PackedVector2Array([c+Vector2(-radius*.56,radius*.49),c+Vector2(-radius*.52,-radius*.12),c+Vector2(radius*.62,-radius*.64),c+Vector2(radius*.42,radius*.22),c+Vector2(-radius*.56,radius*.49)])
            draw_polyline(path,tint,2,true);draw_line(path[0],path[2],tint,2,true)
        "cairn":
            draw_circle(c,radius*.29,tint)
            for j in range(7):
                var v=Vector2.from_angle(j*TAU/7)
                draw_line(c+v*radius*.43,c+v*radius*.74,tint,2,true)
        "tide":
            for j in range(2):
                var pts=PackedVector2Array()
                for k in range(21):
                    var t=float(k)/20.
                    pts.append(c+Vector2((t-.5)*radius*1.24,sin(t*TAU)*radius*.15+(j-.5)*radius*.40))
                draw_polyline(pts,tint,2.5,true)
        "mirage":
            var pts=PackedVector2Array([c+Vector2(0,-radius*.74),c+Vector2(radius*.53,0),c+Vector2(0,radius*.74),c+Vector2(-radius*.53,0),c+Vector2(0,-radius*.74)])
            draw_polyline(pts,tint,2,true);draw_line(pts[1],pts[3],tint,2,true);draw_line(pts[0],pts[2],tint,1.4,true)
        "stormworks":
            var pts=PackedVector2Array([c+Vector2(-radius*.21,-radius*.72),c+Vector2(radius*.36,-radius*.19),c+Vector2(-radius*.05,-radius*.19),c+Vector2(radius*.22,radius*.71),c+Vector2(-radius*.36,radius*.10),c+Vector2(radius*.0,radius*.10),c+Vector2(-radius*.21,-radius*.72)])
            draw_polyline(pts,tint,2.5,true)
        "silva":
            for side in [-1,1]:
                draw_arc(c+Vector2(side*radius*.20,0),radius*.48,-PI*.95,PI*.95,24,tint,2,true)
            draw_line(c+Vector2(0,-radius*.65),c+Vector2(0,radius*.64),tint,2,true)
        "embervault":
            for j in range(6):
                var v=Vector2.from_angle(j*TAU/6);draw_line(c+v*radius*.33,c+v*radius*.80,tint,2,true)
            draw_circle(c,radius*.24,tint)
        "astral":
            for j in range(4):
                var v=Vector2.from_angle(j*TAU/4.)
                draw_line(c,c+v*radius*.72,tint,2.5,true)
            draw_arc(c,radius*.29,0,TAU,24,tint,1.5,true)
func _draw_world_ledger(w:float,h:float)->void:
    draw_rect(Rect2(Vector2.ZERO,design_size),Color(.009,.024,.039,.99))
    draw_rect(Rect2(0,0,w,5),AMBER)
    _label(Vector2(34,48),"CHRONOLOGY / WORLD LEDGER",33,PALE,true)
    _label(Vector2(35,77),"NECESSARY TRUTHS  %d / 9    •    HISTORIC ARCHIVES  %d / 6    •    FIELD TOOLS  %d / 3"%[frontier_realms.size(),frontier_anomalies.size(),frontier_tools.size()],14,MINT)
    var roww=minf(374.,w*.30)
    var rowh=minf(75.,(h-200.)/float(Chronology.ALL_REALMS.size()))
    for i in range(Chronology.ALL_REALMS.size()):
        var d0=Chronology.ALL_REALMS[i];var yy=108+i*rowh
        var restored=frontier_realms.has(d0.id)
        var can_enter=Chronology.eligible(d0,frontier_anomalies,frontier_realms,frontier_southline,frontier_concord)
        var col=d0.color if can_enter else MUTED
        draw_rect(Rect2(34,yy,3,rowh-9),d0.color if restored or can_enter else Color(.2,.28,.32))
        var state0="TRUTH RESTORED" if restored else "FORTRESS CLEARED" if can_enter else "SEALED"
        _label(Vector2(44,yy+rowh-14),state0,10,col)
    var d=Chronology.ALL_REALMS[clampi(world_selection,0,Chronology.ALL_REALMS.size()-1)]
    var right=34+roww+25.
    var panel=Rect2(right,108,w-right-34,h-202)
    _panel(panel,Color(.019,.037,.053,.98),d.color.darkened(.32))
    draw_rect(Rect2(right+12,120,4,55),d.color)
    _realm_mark(Vector2(panel.end.x-43,153),d.id,25,d.color)
    _fit(Vector2(right+26,142),str(d.name),31,panel.size.x-100,PALE,true)
    _label(Vector2(right+26,165),str(d.era),13,d.color)
    var restored=frontier_realms.has(d.id);var accessible=Chronology.eligible(d,frontier_anomalies,frontier_realms,frontier_southline,frontier_concord)
    var status="TRUTH RESTORED" if restored else "AVAILABLE / WALK TO FORTRESS" if accessible else "SEALED / COMPLETE REQUIREMENTS"
    _label(Vector2(right+26,197),status,15,MINT if restored else AMBER)
    var civic_status="LOCAL ACCOUNT / RECORDED" if frontier_market_lore.has(d.id) else "LOCAL ACCOUNT / UNKNOWN"
    var service_status="HOSPITALITY / REDEEMED" if frontier_market_services.has(d.id) else "HOSPITALITY / AVAILABLE" if restored else "HOSPITALITY / EARN TRUTH"
    _fit(Vector2(right+26,219),civic_status,12,panel.size.x*.48,MINT if frontier_market_lore.has(d.id) else MUTED)
    _fit(Vector2(right+panel.size.x*.5,219),service_status,12,panel.size.x*.45,AMBER if restored else MUTED)
    var nexty=_paragraph(str(d.lore),Vector2(right+26,243),panel.size.x-52,16,PALE)
    nexty=maxf(nexty+9,296.)
    var at=Chronology.gate_pos(d)
    _label(Vector2(right+26,nexty),"FORTRESS COORDINATES  X %dm  •  Z %dm"%[int(at.x),int(at.z)],13,MUTED)
    nexty+=23.
    var needs=PackedStringArray()
    for id in d.req:
        var mark="✓" if frontier_anomalies.has(id) else "○"
        needs.append(mark+" "+String(id).replace("_"," ").to_upper())
    if d.has("southline_req"):
        needs.append(("✓ " if frontier_southline.has(d.southline_req) else "○ ")+String(d.southline_req).replace("_"," ").to_upper())
        needs.append(("✓ " if not frontier_concord.is_empty() else "○ ")+"CORE CONCORD")
    if d.has("previous"):needs.append(("✓ " if frontier_realms.has(d.previous) else "○ ")+String(Chronology.get_realm(d.previous).name))
    _fit(Vector2(right+26,nexty),"REQUIRED  /  "+"    •    ".join(needs),14,panel.size.x-52,MINT if accessible else MUTED)
    nexty+=32.
    _fit(Vector2(right+26,nexty),"UTILITY  /  "+str(d.reward),19,panel.size.x-52,d.color,true)
    nexty+=25.
    var truth=String(frontier_truth_texts.get(d.id,"")) if restored else "This world holds a necessary part of the shared history. Its truth is unknown until earned."
    nexty=_paragraph(truth,Vector2(right+26,nexty),panel.size.x-52,14,PALE)
    if Population.CONTRACTS.has(d.id):
        var field=Population.CONTRACTS[d.id];var installed=frontier_tools.has(field.key)
        nexty+=9.
        _fit(Vector2(right+26,nexty),"FIELDWORK  /  "+field.title+" • "+("INSTALLED" if installed else "UNDISCOVERED"),16,panel.size.x-52,MINT if installed else d.color,true)
        nexty+=21.
        _fit(Vector2(right+26,nexty),field.utility,13,panel.size.x-52,MUTED)
        nexty+=22.
        if frontier_lore.has(d.id):
            _paragraph(String(field.story),Vector2(right+26,nexty),panel.size.x-52,12,PALE)
        else:_label(Vector2(right+26,nexty),"TESTIMONY NOT YET RECORDED — SPEAK TO THE LOCAL HISTORIAN",12,MUTED)
    var lane_y=panel.end.y-45.
    if nexty<lane_y-35.:
        draw_line(Vector2(right+44,lane_y),Vector2(panel.end.x-195,lane_y),Color(.32,.48,.53,.48),2,true)
        for i in range(Chronology.ALL_REALMS.size()):
            var dd=Chronology.ALL_REALMS[i]
            var xx=lerpf(right+44,panel.end.x-195,float(i)/float(Chronology.ALL_REALMS.size()-1))
            _realm_mark(Vector2(xx,lane_y),dd.id,17,dd.color if frontier_realms.has(dd.id) else MUTED.darkened(.42))
        _label(Vector2(panel.end.x-165,lane_y-7),"THE CONCORD",13,AMBER)
        _fit(Vector2(panel.end.x-165,lane_y+15),"SEALED / %d OF 6"%frontier_realms.size() if frontier_realms.size()<6 else "CHOOSE COVENANT" if frontier_concord.is_empty() else frontier_concord.to_upper(),13,150,MINT)
    _label(Vector2(34,h-26),"6 CORE + 3 SECOND ACT TRUTHS  /  LIVING ACCORD",12,MUTED)

func _input(event:InputEvent)->void:
    # Native touch menus are deliberately independent of Android's mouse emulation.
    # Otherwise a synthetic mouse release can activate the next page's button.
    if event is InputEventMouseButton and event.device==InputEvent.DEVICE_ID_EMULATION and (state!="play" or Time.get_ticks_msec()<menu_touch_suppress_until):
        get_viewport().set_input_as_handled();return
    if event is InputEventScreenTouch and state!="play" and not menu_buttons.is_empty():
        if event.pressed and menu_touch_index<0:
            for b in menu_buttons:
                if not is_instance_valid(b) or b.disabled or not b.is_visible_in_tree() or not b.get_global_rect().has_point(event.position):continue
                menu_touch_index=event.index;menu_touch_target=b
                b.grab_focus();b.button_down.emit()
                get_viewport().set_input_as_handled();return
        elif not event.pressed and event.index==menu_touch_index:
            var b=menu_touch_target
            menu_touch_target=null;menu_touch_index=-1
            menu_touch_suppress_until=Time.get_ticks_msec()+180
            if is_instance_valid(b):
                b.button_up.emit()
                if not event.canceled and not b.disabled and b.get_global_rect().has_point(event.position):b.pressed.emit()
            get_viewport().set_input_as_handled();return
    if event is InputEventScreenDrag and event.index==menu_touch_index:
        get_viewport().set_input_as_handled();return
    if state=="menu" and event.is_action_pressed("pause") and frontdoor_page!="home":
        _frontdoor_set("home");get_viewport().set_input_as_handled();return
    if state=="pause" and event.is_action_pressed("pause"):
        if pause_settings:_pause_config()
        else:resume_requested.emit()
        get_viewport().set_input_as_handled();return
    if state=="vault" and event is InputEventScreenDrag:
        var q=to_design(event.position)
        for i in range(vault_preview_instances.size()):
            var r=_vault_card_rect(i)
            if Rect2(r.position+Vector2(16,65),Vector2(r.size.x-32,174)).has_point(q):
                vault_preview_instances[i].artifact.rotate_y(event.relative.x/maxf(ui_scale,.001)*.012)
                vault_preview_hold=2.
                get_viewport().set_input_as_handled();return
    if state=="vault" and event.is_action_pressed("pause"):
        vault_close_requested.emit();get_viewport().set_input_as_handled();return
    if state in ["journal","frontier_map"] and (event.is_action_pressed("journal") or event.is_action_pressed("pause")):
        journal_close_requested.emit();get_viewport().set_input_as_handled();return
    if state!="play" or player==null:return
    if event.is_action_pressed("journal"):
        journal_requested.emit();get_viewport().set_input_as_handled();return
    if event.is_action_pressed("listen"):
        listen_requested.emit();get_viewport().set_input_as_handled();return
    if event is InputEventScreenTouch:
        var point=to_design(event.position)
        if event.pressed:
            if not Rect2(Vector2.ZERO,design_size).has_point(point):return
            if not rift_mode and not rush_mode and point.distance_to(_journal_center())<74 and absf(point.y-_journal_center().y)<27:
                journal_requested.emit();get_viewport().set_input_as_handled();return
            if (_fortress_prompt() or _civic_prompt()) and _fortress_prompt_rect().has_point(point):
                listen_requested.emit();get_viewport().set_input_as_handled();return
            if interaction_available and not _fortress_prompt() and not _civic_prompt() and absf(point.x-_listen_center().x)<91 and absf(point.y-_listen_center().y)<33:
                listen_requested.emit();get_viewport().set_input_as_handled();return
            if point.distance_to(_jump_center())<35:
                player.jump_requested=true;get_viewport().set_input_as_handled();return
            if point.distance_to(_sprint_center())<35:
                if touch_sprint<0:touch_sprint=event.index;player.sprint_touch=true
                get_viewport().set_input_as_handled();return
            if point.distance_to(_crouch_center())<35:
                player.crouch_requested=not player.crouch_requested
                get_viewport().set_input_as_handled();return
            if point.distance_to(_pause_center())<43:
                pause_requested.emit();get_viewport().set_input_as_handled();return
            if point.distance_to(_hook_center())<36:
                if touch_hook<0:touch_hook=event.index;hook_touch_age=0;player.anchor(true)
                get_viewport().set_input_as_handled();return
            if point.distance_to(_primary_center())<66:
                if touch_primary<0:touch_primary=event.index;_primary_pressed()
                get_viewport().set_input_as_handled();return
            for i in range(6):
                if point.distance_to(_chip_center(i))<33:
                    player.select_mode(i);get_viewport().set_input_as_handled();return
            if point.x<design_size.x*.42 and point.y>design_size.y*.40 and touch_move<0:
                touch_move=event.index;joy_origin=point;joy_current=point
            elif touch_look<0:touch_look=event.index
        else:
            if event.index==touch_move:
                touch_move=-1;player.move_touch=Vector2.ZERO
            if event.index==touch_look:touch_look=-1
            if event.index==touch_primary:
                touch_primary=-1
                if event.canceled:player.cancel_primary()
                else:_primary_released()
            if event.index==touch_hook:
                touch_hook=-1
                if event.canceled:player.grapple_on=false
                else:player.hook_release(hook_touch_age)
            if event.index==touch_sprint:
                touch_sprint=-1;player.sprint_touch=false
        get_viewport().set_input_as_handled()
    elif event is InputEventScreenDrag:
        if event.index==touch_move:
            var d=(to_design(event.position)-joy_origin).limit_length(64)
            joy_current=joy_origin+d;player.move_touch=Vector2(d.x,-d.y)/64
        elif event.index==touch_look or event.index==touch_primary:player.turn(event.relative/maxf(ui_scale,.001))
        get_viewport().set_input_as_handled()
    elif event is InputEventMouseButton and Input.mouse_mode==Input.MOUSE_MODE_CAPTURED:
        if event.button_index==MOUSE_BUTTON_LEFT:
            if event.pressed:_primary_pressed()
            else:_primary_released()
        elif event.pressed and event.button_index==MOUSE_BUTTON_WHEEL_UP:player.select_mode((player.mode+1)%player.ability_names.size())
        elif event.pressed and event.button_index==MOUSE_BUTTON_WHEEL_DOWN:player.select_mode((player.mode+player.ability_names.size()-1)%player.ability_names.size())
    elif event.is_action_pressed("pause"):
        pause_requested.emit()

func _primary_pressed()->void:
    match player.mode:
        0:player.tether()
        1:player.begin_pulse()
        2:player.cast_knife()
        3:player.cast_vortex()
        4:player.begin_shear()
        5:player.cast_arc()

func _primary_released()->void:
    if player.charging:player.end_pulse()
    if player.shearing:player.end_shear()


func _map_pos(x:float,z:float,area:Rect2)->Vector2:
    return area.position+Vector2((x-FrontierMap.START_X)/FrontierMap.WIDTH,z/FrontierMap.DEPTH)*area.size

func _draw_realm_map(w:float,h:float)->void:
    draw_rect(Rect2(Vector2.ZERO,design_size),Color(.009,.017,.029,.99))
    draw_rect(Rect2(0,0,w,5),realm_color)
    _label(Vector2(34,46),realm_name,32,PALE,true)
    _label(Vector2(35,78),String(realm_data.get("era","")),14,realm_color)
    var map_h=minf(h-200,500.0)
    var ext=Chronology.extent(String(realm_data.get("id","")))
    var map_w=map_h*ext.x*2.0/(ext.y+3.0)
    var area=Rect2(w*.5-map_w*.5,104,map_w,map_h)
    _panel(area,realm_color.darkened(.86),realm_color)
    for j in range(7):
        var yy=area.position.y+area.size.y*j/6.0
        draw_line(Vector2(area.position.x,yy),Vector2(area.end.x,yy),Color(.40,.50,.52,.17),1)
    var convert=func(x:float,z:float)->Vector2:return area.position+Vector2((x+ext.x)/(ext.x*2.0),(z+3.0)/(ext.y+3.0))*area.size
    if realm_data.id=="tide":
        for i in range(2):
            var z=[31.,60.][i]
            var a=convert.call(-ext.x,z-5.);var b=convert.call(ext.x,z+5.)
            draw_rect(Rect2(a,b-a),Color(.05,.26,.34,.75))
            var x=[-6.,7.][i]
            var l=convert.call(x,z-7.);var r=convert.call(x,z+7.)
            draw_line(l,r,MINT if realm_seals.has(i) else MUTED,5,true)
    elif realm_data.id=="astral":
        for j in range(10):
            var z=10.+j*10.;var a=convert.call(-ext.x,z);var b=convert.call(ext.x,z)
            draw_line(a,b,Color(.55,.70,.92,.26),1,true)
    var gate=convert.call(0,0);draw_circle(gate,8,realm_color);_center(gate+Vector2(0,18),"RETURN TO ROAD",12,PALE)
    for i in range(realm_data.sites.size()):
        var q:Vector2=realm_data.sites[i];var at=convert.call(q.x,q.y)
        draw_circle(at,7,MINT if realm_seals.has(i) else AMBER);_center(at+Vector2(0,-13),str(realm_data.symbols[i]),12,PALE)
    var finish=Chronology.terminal(String(realm_data.id));var heart=convert.call(finish.x,finish.y);draw_circle(heart,8,realm_color);_center(heart+Vector2(0,20),"RECLAMATION",12,PALE)
    if realm_guardian.is_finite():
        var at=convert.call(realm_guardian.x,realm_guardian.z);draw_circle(at,6,Color(1,.32,.17));_center(at+Vector2(0,-12),"GUARDIAN",12,AMBER)
    if not realm_contract.is_empty():
        var q:Vector2=realm_contract.contact
        var mark=convert.call(q.x,q.y)
        draw_arc(mark,6,0,TAU,20,MINT if realm_contract_state=="RESTORED" else AMBER,2,true)
        draw_circle(mark,2.5,MINT if realm_contract_state=="RESTORED" else AMBER)
        _label(Vector2(32,h-78),realm_contract.title+" / "+realm_contract_state+" / "+realm_contract.utility,12,PALE)
        if not realm_testimony.is_empty() and area.position.x>215:
            var x0=22.;var maxw=area.position.x-38.
            _label(Vector2(x0,116),"HISTORIC TESTIMONY",13,MINT)
            var words=realm_testimony.split(" ");var line="";var yy=139.
            for word in words:
                var next=(line+" "+word).strip_edges()
                if ThemeDB.fallback_font.get_string_size(next,HORIZONTAL_ALIGNMENT_LEFT,-1,12).x>maxw:
                    _label(Vector2(x0,yy),line,12,PALE);yy+=17;line=word
                else:line=next
            if not line.is_empty():_label(Vector2(x0,yy),line,12,PALE)
    var here=convert.call(clampf(realm_local.x,-ext.x,ext.x),clampf(realm_local.z,-3,ext.y));draw_circle(here,6,Color.WHITE);draw_arc(here,11,0,TAU,32,realm_color,2,true)
    _center(here+Vector2(0,21),"YOU",12,Color.WHITE)
    _label(Vector2(32,h-42),("◇ RETURN  ·  ● MECHANISMS  ·  CURRENT WORLD  /  " if Chronology.extended(realm_data.id) else "◇ RETURN  ·  ● SEALS  ·  CURRENT WORLD  /  ")+str(realm_seals.size())+" / "+str(realm_data.sites.size()),13,MINT)
func _draw_frontier_map(w:float,h:float)->void:
    if not realm_data.is_empty() and not realm_name.is_empty():_draw_realm_map(w,h);return
    draw_rect(Rect2(Vector2.ZERO,design_size),Color(.009,.017,.029,.99))
    draw_rect(Rect2(0,0,w,5),MINT)
    _label(Vector2(34,46),"F R O N T I E R   A T L A S",32,PALE,true)
    _label(Vector2(35,80),"%d m × %d m  /  3 NORTHERN & 3 SOUTHERN DISTRICTS  /  SITES %d/%d  /  RECORDS %d/6"%[FrontierMap.WIDTH,FrontierMap.DEPTH,frontier_discovered.size(),FrontierMap.POIS.size(),frontier_southline.size()],14,MUTED)
    var ratio=FrontierMap.WIDTH/FrontierMap.DEPTH
    var width=minf(w-100,(h-270)*ratio)
    var area=Rect2((w-width)*.5,142,width,width/ratio)
    for i in range(3):
        var r=FrontierMap.REGIONS[i];var c:Color=r.color
        var rr=Rect2(area.position+Vector2(i*area.size.x/3,0),Vector2(area.size.x/3,area.size.y))
        _panel(rr,Color(c.r*.10,c.g*.10,c.b*.10,.95),Color(c.r,c.g,c.b,.5))
        _label(rr.position+Vector2(5,-14),["ION","VEIL","CROWN"][i],16,c,true)
        for j in range(1,5):
            draw_line(rr.position+Vector2(rr.size.x*j/5.0,0),rr.position+Vector2(rr.size.x*j/5.0,rr.size.y),Color(c.r,c.g,c.b,.14),1)
    if not is_instance_valid(frontier_atlas_texture):frontier_atlas_texture=load("res://assets/textures/frontier_atlas.png")
    if is_instance_valid(frontier_atlas_texture):
        var historic=Rect2(area.position,Vector2(area.size.x,area.size.y*FrontierMap.LEGACY_DEPTH/FrontierMap.DEPTH))
        draw_texture_rect(frontier_atlas_texture,historic,false)
        if not is_instance_valid(southline_atlas_texture):
            # Low-resolution topographic preview uses the actual terrain formula.
            var im=Image.create_empty(72,48,false,Image.FORMAT_RGB8)
            for py in range(im.get_height()):
                for px in range(im.get_width()):
                    var gx=FrontierMap.START_X+FrontierMap.WIDTH*float(px)/(im.get_width()-1);var gz=320.0+320.0*float(py)/(im.get_height()-1)
                    var ri=FrontierMap.region_index(gx);var elevation=FrontierMap.height(gx,gz)
                    var col=[Color(.30,.46,.54),Color(.30,.49,.40),Color(.57,.33,.24)][ri]
                    var relief=clampf(elevation*.024,-.15,.32)
                    col=col.lightened(relief) if relief>=0.0 else col.darkened(-relief)
                    im.set_pixel(px,py,col)
            southline_atlas_texture=ImageTexture.create_from_image(im)
        draw_texture_rect(southline_atlas_texture,Rect2(Vector2(area.position.x,historic.end.y),Vector2(area.size.x,area.end.y-historic.end.y)),false)
        draw_line(Vector2(area.position.x,historic.end.y),Vector2(area.end.x,historic.end.y),Color(.83,.89,.88,.7),1.5)
        draw_rect(area,Color(.45,.61,.62,.85),false,1.5)
        for ri in range(1,3):
            var x=area.position.x+ri*area.size.x/3.0
            draw_dashed_line(Vector2(x,area.position.y),Vector2(x,area.end.y),Color(.72,.82,.78,.65),1.5,8.0,true)
    for j in range(1,5):
        draw_line(area.position+Vector2(0,area.size.y*j/5.0),area.position+Vector2(area.size.x,area.size.y*j/5.0),Color(.46,.60,.62,.15),1)
    var route=PackedVector2Array()
    for i in range(97):
        var x=FrontierMap.START_X+5.0*i
        route.append(_map_pos(x,FrontierMap.route_z(x),area))
    draw_polyline(route,Color(.73,.84,.77,.90),3,true)
    var south=PackedVector2Array()
    for i in range(97):
        var x=FrontierMap.START_X+5.0*i
        south.append(_map_pos(x,FrontierMap.south_route_z(x),area))
    draw_polyline(south,Color(.67,.77,.68,.8),2,true)
    for px in FrontierMap.SOUTH_PASSES:
        draw_dashed_line(_map_pos(px,FrontierMap.route_z(px),area),_map_pos(px,FrontierMap.south_route_z(px),area),Color(.73,.84,.77,.8),2,5,true)
    for branch in range(2):
        var ridge=PackedVector2Array()
        for i in range(97):
            var x=FrontierMap.START_X+5.0*i
            ridge.append(_map_pos(x,FrontierMap.southline_route_z(x,branch),area))
        draw_polyline(ridge,Color(.84,.77,.52,.85),2,true)
    for px in FrontierMap.SOUTHLINE_PASSES:
        draw_dashed_line(_map_pos(px,FrontierMap.south_route_z(px),area),_map_pos(px,FrontierMap.southline_route_z(px,1),area),Color(.84,.77,.52,.8),2,5,true)
    for poi in FrontierMap.POIS:
        var at=_map_pos(float(poi.x),float(poi.z),area)
        var known=frontier_discovered.get(poi.id,false);var c:Color=FrontierMap.REGIONS[int(poi.region)].color
        var revealed=frontier_anomalies.has(poi.id)
        var synced=frontier_arrays.has(poi.id) or revealed or frontier_southline.has(poi.id)
        if synced:c=MINT;known=true
        draw_circle(at,7,Color(.02,.045,.065,.98));draw_arc(at,7,0,TAU,24,c if known else MUTED,2,true)
        if known:draw_circle(at,3.1,c)
        var symbol="◆" if known else "?"
        _center(at+Vector2(0,4),symbol,10,c if known else MUTED)
        _center(at+Vector2(0,-12),"RECORD" if frontier_southline.has(poi.id) else "REVEALED" if revealed else "SYNCED" if synced else poi.name if known else "SIGNAL",9 if poi.kind!="southline" else 10,c if known else MUTED)
        if poi.kind=="southline":draw_dashed_line(at,_map_pos(float(poi.x),FrontierMap.southline_route_z(float(poi.x),0 if poi.z<480 else 1),area),Color(.82,.74,.48,.5),1.4,4.0,true)
        elif poi.kind not in ["entry","checkpoint","anomaly"]:
            draw_dashed_line(at,_map_pos(float(poi.x)-12,FrontierMap.route_z(float(poi.x)-12),area),Color(c.r,c.g,c.b,.23),1.3,5.0,true)
    # Compact chronology ledger: never expose unknown rewards as earned.
    if area.position.x>225.0 and w-area.end.x>225.0:
        var side_w=minf(228.0,area.position.x-45.0)
        var left=Vector2(26,area.position.y)
        _panel(Rect2(left,Vector2(side_w,area.size.y)),Color(.022,.038,.052,.96),Color(.30,.46,.48,.7))
        _label(left+Vector2(14,26),"HISTORIC STRATA",16,MINT,true)
        var yy=48.0
        for id in ["hollow_cairn","moon_archive","glass_grove","ash_observatory","signal_vault","echo_silo"]:
            var known=frontier_anomalies.has(id)
            var detail=FrontierAnomaly.LORE[id]
            var parts=String(detail[0]).split(" / ")
            var col=MINT if known else MUTED
            _label(left+Vector2(14,yy),parts[0]+"  /  "+("DECODED" if known else "UNKNOWN"),12,col)
            _label(left+Vector2(14,yy+17),parts[1] if known else "Unresolved archive",11,PALE if known else MUTED)
            if known:_label(left+Vector2(14,yy+32),String(detail[2]).split(" / ")[0],11,MINT)
            yy+=maxf(48.0,(area.size.y-48.0)/6.0)
        var right=Vector2(area.end.x+16,area.position.y)
        _panel(Rect2(right,Vector2(minf(228,w-right.x-25),134)),Color(.022,.038,.052,.96),Color(.30,.46,.48,.7))
        _label(right+Vector2(12,26),"SOUTHERN EXPEDITIONS",13,MINT,true)
        _label(right+Vector2(12,50),"3 passes into the hinterland",12,PALE)
        _label(right+Vector2(12,70),"6 essential historic archives",12,PALE)
        _label(right+Vector2(12,91),"Choose your route · every world matters",11,MUTED)
        _label(right+Vector2(12,115),"REVEALED %d / 6"%frontier_anomalies.size(),15,MINT)
        var lower=right+Vector2(0,148)
        _panel(Rect2(lower,Vector2(minf(228,w-right.x-25),190)),Color(.022,.038,.052,.96),Color(.54,.48,.28,.7))
        _label(lower+Vector2(12,24),"SOUTHLINE CULTURAL RECORDS",12,AMBER,true)
        for i in range(FrontierMap.SOUTHLINE_POIS.size()):
            var d=FrontierMap.SOUTHLINE_POIS[i]
            var recorded=frontier_southline.has(d.id)
            _fit(lower+Vector2(12,48+i*19),("✓ " if recorded else "◇ ")+d.name,11,200,MINT if recorded else PALE)
        _label(lower+Vector2(12,174),"%d / 6  •  COVENANT"%frontier_southline.size(),13,AMBER)
    # The old atlas still covers its actual surveyed 480×640m terrain.
    # Physical Reach destinations are on a dedicated next map, not squeezed
    # into old coordinates or drawn outside this map.
    var join=_map_pos(316.,640.,area)
    draw_line(join-Vector2(0,15),join+Vector2(0,5),AMBER,3,true)
    _center(join+Vector2(0,15),"TO THE NINE FORTRESSES",12,AMBER)
    var concord_at=_map_pos(318.0,287.0,area)
    draw_circle(concord_at,7,AMBER if frontier_realms.size()>=Chronology.REALMS.size() else MUTED)
    _center(concord_at+Vector2(0,20),"CONCORD / "+("SEALED %d/%d"%[frontier_realms.size(),Chronology.REALMS.size()] if frontier_realms.size()<Chronology.REALMS.size() else frontier_concord.to_upper() if not frontier_concord.is_empty() else "CHOOSE"),10,PALE)
    var here=_map_pos(clampf(frontier_pos.x,76,556),clampf(frontier_pos.z,0,FrontierMap.DEPTH),area)
    draw_circle(here,8,AMBER);draw_arc(here,12,0,TAU,32,PALE,2,true)
    _center(here+Vector2(0,25),"YOU",13,AMBER)
    for d in FrontierEnc.DEFS:
        var state0=str(frontier_relics.get(d.id,{}).get("status",""))
        if state0.is_empty():continue
        var point:Vector3=frontier_relics[d.id].point
        var at=_map_pos(point.x,point.z,area)
        var col=AMBER if state0=="pending" else MINT
        draw_rect(Rect2(at-Vector2(4,4),Vector2(8,8)),col,false,2)
    var owned_names=PackedStringArray()
    for d in FrontierEnc.DEFS:
        if str(frontier_relics.get(d.id,{}).get("status","")) in ["claimed","bonded"]:owned_names.append(d.loot)
    _label(area.position+Vector2(8,area.size.y+25),"RELICS %d/9   •    "%owned_names.size()+("  /  ".join(owned_names.slice(0,4)) if owned_names.size()>0 else "Defeat a guardian, then recover its relic."),14,MUTED)
    _label(area.position+Vector2(8,area.size.y+45),"WORLD ARRAYS %d/3 / RECORDS %d/3  •  "%[frontier_arrays.size(),frontier_records.size()]+"SCOUT: "+("ACTIVE" if frontier_scout else "WARDEN ACTIVE" if frontier_warden else "BOND AT SWITCHYARD OR SHRINE"),12,MINT)
    _fit(Vector2(35,h-26),"◆ DISCOVERED  •  ? UNKNOWN  •  TERRAIN RELIEF",12,w-905.,MINT)


func _draw_reach_map(w:float,h:float)->void:
    draw_rect(Rect2(Vector2.ZERO,design_size),Color(.009,.019,.030,.99))
    draw_rect(Rect2(0,0,w,5),AMBER)
    _label(Vector2(34,47),"ACCORD REACH / THE NINE FORTRESSES",30,PALE,true)
    _label(Vector2(35,77),"ONE CONTINUOUS WORLD  •  WALK THE COMMON ROAD",15,MINT)
    var area_h=h-194.
    var area_w=area_h*(480./740.)
    var area=Rect2(Vector2((w-area_w)*.5,107.),Vector2(area_w,area_h))
    _panel(area,Color(.055,.087,.085),MUTED.darkened(.28))
    var point=func(x:float,z:float)->Vector2:return area.position+Vector2((x-76.)/480.,(z-640.)/740.)*area.size
    for x in [82.,236.,396.,550.]:
        draw_line(point.call(x,640.),point.call(x,1380.),Color(.58,.55,.42,.68),2.4,true)
    for z in [680.,920.,1160.]:
        draw_line(point.call(76.,z),point.call(556.,z),Color(.65,.59,.43,.8),2.4,true)
    for d in Chronology.ALL_REALMS:
        var at=Chronology.gate_pos(d);var ext=Chronology.extent(d.id)
        var a=point.call(at.x-ext.x,at.z);var b=point.call(at.x+ext.x,at.z+ext.y)
        var available=Chronology.eligible(d,frontier_anomalies,frontier_realms,frontier_southline,frontier_concord)
        var col=d.color if available or frontier_realms.has(d.id) else MUTED.darkened(.22)
        var box=Rect2(a,b-a)
        draw_rect(box,Color(col.r,col.g,col.b,.14));draw_rect(box,col,false,1.8)
        var gate=point.call(at.x,at.z);draw_circle(gate,5,AMBER if available else MUTED)
        _realm_mark(box.get_center(),d.id,12,col)
        var marker="%02d"%(Chronology.ALL_REALMS.find(d)+1)
        _center(box.get_center()+Vector2(0,23),marker,12,PALE)
    var join=point.call(316.,640.)
    _center(join-Vector2(0,6),"FRONTIER ROAD",12,AMBER)
    var left=Vector2(34,111);var maxw=area.position.x-57.
    _label(left+Vector2(0,13),"FORTRESS ACCESS",17,AMBER,true)
    _paragraph("Reach the door on foot. The guards check your earned records before they allow you to open it.",left+Vector2(0,38),maxw,15,PALE)
    _label(left+Vector2(0,132),"● OPEN AFTER GUARD CHECK",13,MINT)
    _label(left+Vector2(0,156),"◇ LOCKED / TASKS REQUIRED",13,MUTED)
    _label(left+Vector2(0,195),"DISTANCE TO YOUR DESTINATIONS",13,AMBER)
    var right=Vector2(area.end.x+20.,111.)
    var rightw=w-right.x-30.
    for i in range(9):
        var d=Chronology.ALL_REALMS[i];var y=right.y+i*(area_h/9.)
        var at=Chronology.gate_pos(d)
        var available=Chronology.eligible(d,frontier_anomalies,frontier_realms,frontier_southline,frontier_concord)
        var done=frontier_realms.has(d.id)
        var c=d.color if done or available else MUTED
        _fit(Vector2(right.x,y+16),"%02d  "%(i+1)+locale.text(d.name),17,rightw,c,true)
        var distance=roundi(Vector2(frontier_pos.x-at.x,frontier_pos.z-at.z).length())
        var status="TRUTH RESTORED" if done else "REQUEST ENTRY" if available else "FORTRESS LOCKED"
        _fit(Vector2(right.x,y+34),locale.text(status)+"   •   %dm"%distance,13,rightw,PALE if available else MUTED)
        draw_line(Vector2(right.x,y+43),Vector2(w-30.,y+43),Color(.3,.4,.42,.22),1)
    var here=point.call(clampf(frontier_pos.x,76.,556.),clampf(frontier_pos.z,640.,1380.))
    draw_circle(here,6,AMBER);draw_arc(here,10.,0,TAU,24,PALE,2,true)
    _center(here+Vector2(0,16),"YOU" if frontier_pos.z>=640. else "SOUTH OF ROAD",12,AMBER)

func _draw_relic_archive(w:float,h:float)->void:
    if frontier_relic_images.is_empty():
        for j in range(9):frontier_relic_images.append(load("res://assets/textures/frontier_relics/relic_%02d.png"%j))
    draw_rect(Rect2(Vector2.ZERO,design_size),Color(.010,.017,.031,.99))
    draw_rect(Rect2(0,0,w,5),AMBER)
    _label(Vector2(34,47),"R E L I C   A R C H I V E",31,PALE,true)
    _label(Vector2(35,78),"EXPEDITION ARTIFACTS  /  EACH GUARDIAN HOLDS A DISTINCT ABILITY",14,MUTED)
    var cw=(w-88)/3.0
    var ch=(h-208)/3.0
    for j in range(9):
        var d=FrontierEnc.DEFS[j]
        var status0=str(frontier_relics.get(d.id,{}).get("status",""))
        var owned=status0 in ["claimed","bonded"]
        var pending=status0=="pending"
        var col:Color=FrontierRelicArt.PALETTES[j]
        var x=32+(j%3)*cw
        var y=105+floori(j/3.0)*ch
        _panel(Rect2(x,y,cw-13,ch-10),Color(.025,.040,.061,.98),col if owned else Color(col.r,col.g,col.b,.40))
        var at=Vector2(x+60,y+(ch-10)*.49)
        for ring in range(3):draw_circle(at,42-ring*9,Color(col.r,col.g,col.b,.033))
        draw_arc(at,43,0,TAU,32,col if owned or pending else Color(col.r,col.g,col.b,.35),1.6,true)
        if is_instance_valid(frontier_relic_images[j]):
            draw_texture_rect(frontier_relic_images[j],Rect2(at-Vector2(65,65),Vector2(130,130)),false,Color.WHITE if owned or pending else Color(.64,.69,.74,.95))
        else:_relic_icon(at,j,col)
        _label(Vector2(x+118,y+27),str(d.loot),19,PALE,true)
        _label(Vector2(x+118,y+47),("INSTALLED" if owned else "RECOVER RELIC" if pending else "UNDISCOVERED")+"  /  "+str(FrontierMap.REGIONS[d.region].name),10,col if owned or pending else MUTED)
        _paragraph(str(d.effect),Vector2(x+118,y+72),cw-140,14,PALE if owned else MUTED)
        _label(Vector2(x+118,y+ch-24),str(d.name),11,col)
    var scout_state="ACTIVE" if frontier_scout else "BONDED" if frontier_relics.get("null_scout",{}).get("status","")=="bonded" else "SEALED"
    var warden_state="ACTIVE" if frontier_warden else "BONDED" if frontier_relics.get("veil_hunter",{}).get("status","")=="bonded" else "SEALED"
    _fit(Vector2(35,h-67),"SCOUT / "+scout_state+"  •  WARDEN / "+warden_state,14,w-80.,MINT)
    _fit(Vector2(35,h-26),"ONE COMPANION ACTIVE / BOND AT SHRINES",12,w-903.,MUTED)

func _relic_icon(at:Vector2,i:int,col:Color)->void:
    match i:
        0:
            draw_circle(at,10,col);draw_arc(at,21,0,TAU,24,col,3,true);draw_line(at+Vector2(-24,0),at+Vector2(24,0),col,2,true)
        1:
            for j in range(5):draw_rect(Rect2(at+Vector2(-15,-20+j*8),Vector2(30,4)),col)
        2:
            draw_rect(Rect2(at-Vector2(12,22),Vector2(24,44)),col,false,3);draw_rect(Rect2(at-Vector2(6,12),Vector2(12,24)),col)
        3:
            for j in range(5):draw_circle(at+Vector2.from_angle(j*TAU/5)*10,9,col)
        4:
            draw_colored_polygon(PackedVector2Array([at+Vector2(0,-23),at+Vector2(20,0),at+Vector2(0,23),at+Vector2(-20,0)]),col)
            draw_line(at+Vector2(-10,0),at+Vector2(10,0),Color(.05,.08,.1),3,true)
        5:
            draw_arc(at-Vector2(0,5),16,0,TAU,32,col,4,true);draw_line(at+Vector2(0,11),at+Vector2(0,27),col,5,true)
        6:
            draw_colored_polygon(PackedVector2Array([at+Vector2(-20,-15),at+Vector2(20,-15),at+Vector2(13,8),at+Vector2(0,24),at+Vector2(-13,8)]),col)
        7:
            for j in range(3):draw_colored_polygon(PackedVector2Array([at+Vector2(-19+j*13,19),at+Vector2(-14+j*13,-21+j*5),at+Vector2(-4+j*13,13)]),col)
        8:
            draw_colored_polygon(PackedVector2Array([at+Vector2(-24,-15),at+Vector2(-12,0),at+Vector2(0,-23),at+Vector2(12,0),at+Vector2(24,-15),at+Vector2(18,18),at+Vector2(-18,18)]),col)
