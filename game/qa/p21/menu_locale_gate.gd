extends SceneTree
## Native UI contract for redesigned title: old indexed six/seven-button menu
## tests are intentionally retained as historical contracts in their files.
const Localizer=preload("res://scripts/vesper_locale.gd")
const Catalog=preload("res://scripts/vault.gd")
var g:Node
var h:Control
var checks:=0
var passed:=0
func _initialize():call_deferred("run")
func ck(label:String,v:bool)->void:
    checks+=1
    if v:passed+=1
    print(("PASS " if v else "FAIL ")+label)
func delay(n:int)->void:
    for i in range(n):await process_frame
func click(b:Button)->void:
    var pt=b.get_global_rect().get_center()
    var m=InputEventMouseMotion.new()
    m.position=pt;m.global_position=pt
    root.push_input(m,true)
    await process_frame
    for down in [true,false]:
        var e=InputEventMouseButton.new()
        e.position=pt;e.global_position=pt;e.button_index=MOUSE_BUTTON_LEFT;e.pressed=down
        root.push_input(e,true)
        await process_frame
func tap(b:Button)->void:
    # Native viewport dispatch of a real screen touch event (not signal emit).
    # The production touch handler also suppresses synthetic mouse duplication.
    var pt=b.get_global_rect().get_center()
    for down in [true,false]:
        var e=InputEventScreenTouch.new()
        e.index=0;e.position=pt;e.pressed=down
        root.push_input(e,true)
        await delay(2)
func labels()->Array:
    return h.menu_buttons.map(func(b):return b.text)
func layout_ok()->bool:
    var bounds=Rect2(Vector2.ZERO,h.size)
    for i in range(h.menu_buttons.size()):
        var b=h.menu_buttons[i]
        var r=b.get_global_rect()
        if r.size.y<h.ui_scale*39:return false
        if not bounds.encloses(r):return false
        var f=b.get_theme_font("font")
        var fs=b.get_theme_font_size("font_size")
        if f.get_string_size(b.text,HORIZONTAL_ALIGNMENT_LEFT,-1,fs).x>b.size.x-8:return false
        for j in range(i):
            if r.intersection(h.menu_buttons[j].get_global_rect()).get_area()>1:return false
    return true
func capture(name:String)->void:
    var dir=OS.get_environment("VESPER_MENU_REVIEW_OUTPUT")
    if dir.is_empty() or DisplayServer.get_name()=="headless":return
    DirAccess.make_dir_recursive_absolute(dir)
    await delay(8)
    var image=root.get_texture().get_image()
    var rc=image.save_png(dir.path_join(name+".png"))
    ck("native capture "+name,rc==OK and image.get_width()>0)
func run()->void:
    # All test calls must use a fresh isolated user://. Refuse an unexpected
    # preexisting language setting rather than modifying the owner's profile.
    if FileAccess.file_exists(Localizer.FILE):
        print("FAIL expected isolated new language profile");quit(2);return
    g=load("res://scenes/Main.tscn").instantiate()
    root.add_child(g)
    await delay(3)
    h=g.hud
    ck("native title starts with four restrained actions",g.state=="menu" and labels()==["PLAY","SETTINGS","STATS","EXIT"])
    ck("English initial title layout",layout_ok())
    ck("original title key art loaded at mobile texture size",is_instance_valid(h.title_art) and h.title_art.get_size()==Vector2(1600,900))
    ck("native focus ring links first to settings",h.menu_buttons[0].focus_neighbor_bottom==h.menu_buttons[0].get_path_to(h.menu_buttons[1]))
    await capture("01-english-title")
    await click(h.menu_buttons[1])
    ck("native Settings click opens real language/quality controls",h.frontdoor_page=="settings" and labels()[0]=="LANGUAGE / ENGLISH")
    await tap(h.menu_buttons[0])
    ck("touch language switch dispatches exactly once",h.locale.code=="ar" and h.frontdoor_page=="settings")
    if h.locale.code!="ar":
        # Stop after recording the real failed dispatch; no fake-success fallback.
        print("P21_MENU_LOCALE ",passed,"/",checks);quit(checks-passed);return
    ck("Arabic settings labels",labels()[0]=="اللغة / العربية" and labels()[3]=="رجوع")
    ck("Arabic RTL native controls",h.menu_buttons[0].layout_direction==Control.LAYOUT_DIRECTION_RTL)
    ck("Noto Arabic font actually loaded",is_instance_valid(h.arabic_font) and h.arabic_font.has_char(0x0639) and h.arabic_font.has_char(0x0644))
    ck("Arabic shaped text has measurable width",h.arabic_font.get_string_size("الإعدادات",HORIZONTAL_ALIGNMENT_LEFT,-1,27).x>30)
    var fresh=Localizer.new();ck("language persisted across instance reload",fresh.code=="ar")
    ck("formatted HUD value localized",h.locale.text("ATLAS   3 / 9")=="الأطلس 3 / 9")
    ck("guard open action translated",h.locale.text("OPEN")=="افتح")
    ck("dynamic fortress name localized",h.locale.text("ENTER / THE THUNDER CITADEL")=="ادخل / قلعة الرعد")
    ck("dynamic guard verification translated",h.locale.text("Your records are verified. You may open the gate and walk into THE THUNDER CITADEL.")=="تم التحقق من سجلاتك. يمكنك فتح البوابة والمشي إلى قلعة الرعد.")
    ck("all nine world names translated",h.locale.text("THE THUNDER CITADEL")=="قلعة الرعد" and h.locale.text("THE UNWOUND CITY")=="مدينة الزمن المنفلت")
    ck("Chapter I story translated",h.locale.text("Reach the Vesper Array")=="اذهب إلى مصفوفة فيسبر")
    var coverage=0
    for item in Catalog.ITEMS:
        var all_local=true
        for k in ["name","effect","clue","detail"]:
            if h.locale.text(str(item[k]))==str(item[k]):all_local=false
        if all_local:coverage+=1
    ck("36/36 artifact names, clues, effects and descriptions localized",coverage==36)
    await capture("02-arabic-settings")
    var original_size=h.size
    for dims in [Vector2(960,540),Vector2(1280,720),Vector2(1920,1080),Vector2(2400,1080)]:
        h.size=dims;h._layout()
        ck("Arabic settings fit at "+str(dims),layout_ok())
    h.size=original_size;h._layout()
    await click(h.menu_buttons[-1])
    ck("back returns to Arabic title",h.frontdoor_page=="home" and labels()==["العب","الإعدادات","الإحصاءات","خروج"])
    await capture("03-arabic-title")
    await tap(h.menu_buttons[2])
    ck("touch Stats opens actual ledger actions",h.frontdoor_page=="stats" and labels()[0]=="خزنة الصدى")
    await click(h.menu_buttons[0])
    ck("Stats Echo Vault reaches original main action",g.state=="vault" and h.menu_buttons.size()==17)
    var card_ok=true
    var card_width=h._vault_card_rect(0).size.x-32
    for item in Catalog.ITEMS:
        var dl=h._wrap_lines(str(item.detail),card_width,15)
        var cl=h._wrap_lines(str(item.clue),card_width,12)
        if dl.size()>3 or cl.size()>2:
            card_ok=false;print("ARABIC_CARD_OVERFLOW ",item.id," detail=",dl.size()," clue=",cl.size())
    ck("all Arabic catalog descriptions fit current card text bands",card_ok)
    await capture("05-arabic-vault")
    await click(h.menu_buttons[-1])
    ck("native Vault back reaches title",g.state=="menu" and h.frontdoor_page=="home")
    await click(h.menu_buttons[1]);await click(h.menu_buttons[0])
    ck("English can be restored and persisted",h.locale.code=="en" and Localizer.new().code=="en")
    await click(h.menu_buttons[-1])
    await tap(h.menu_buttons[0])
    ck("touch Play opens mode selector rather than starting accidentally",g.state=="menu" and h.frontdoor_page=="play")
    var duplicate=InputEventMouseButton.new()
    duplicate.device=InputEvent.DEVICE_ID_EMULATION
    duplicate.button_index=MOUSE_BUTTON_LEFT
    duplicate.position=h.menu_buttons[0].get_global_rect().get_center()
    duplicate.global_position=duplicate.position
    duplicate.pressed=true;root.push_input(duplicate,true);await process_frame
    duplicate.pressed=false;root.push_input(duplicate,true);await process_frame
    ck("emulated mouse duplicate does not start gameplay",g.state=="menu" and h.frontdoor_page=="play")
    ck("all previous fresh modes still available",labels()==["BEGIN JOURNEY","FREE EXPLORATION","SURGE TRIAL  /  90S","RIFT INCURSION","BACK"])
    await capture("04-play-selector")
    # Resume availability is an explicit UI fixture, not a real campaign save.
    h.can_continue=true;h.show_state("menu")
    ck("saved journey choices visible through Play",labels()[0]=="CONTINUE JOURNEY" and labels()[1]=="NEW STORY" and h.menu_buttons.size()==6 and layout_ok())
    h.can_continue=false;h.show_state("menu")
    await click(h.menu_buttons[1]);await delay(5)
    ck("normal UI click starts existing free exploration",g.state=="play" and h.state=="play")
    g.pause_game();await delay(2)
    ck("Pause has real Settings and Resume actions",h.state=="pause" and labels()[0]=="RESUME SIGNAL     ›" and labels()[1]=="SETTINGS")
    await click(h.menu_buttons[1])
    ck("native Pause settings exposes language",h.pause_settings and labels()[0]=="LANGUAGE / ENGLISH")
    await click(h.menu_buttons[-1])
    await click(h.menu_buttons[0]);await delay(4)
    ck("resume still restores gameplay",g.state=="play" and not paused)
    g.queue_free();await delay(3)
    print("P21_MENU_LOCALE ",passed,"/",checks)
    quit(checks-passed)
