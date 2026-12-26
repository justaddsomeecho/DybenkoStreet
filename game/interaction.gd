extends Label

var w
var controller=false

func prepare(world):
 w=world
 mouse_filter=Control.MOUSE_FILTER_IGNORE
 set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
 grow_horizontal=Control.GROW_DIRECTION_BOTH
 position.y-=104
 var panel=StyleBoxFlat.new()
 panel.bg_color=Color.BLACK
 panel.set_content_margin_all(10.)
 panel.content_margin_left=19.
 panel.content_margin_right=19.
 add_theme_stylebox_override("normal",panel)
 add_theme_color_override("font_color",Color.WHITE)
 add_theme_font_size_override("font_size",19)
 controller=w.pad>=0
 hide()

func eggs_available():
 return w.opening==null and w.focused and not w.kiosk.active and w.pickup.egg==null and w.egg_event_start<0. and w.district.store.can_inspect_eggs(w.player.position)

func refresh():
 if w.exit_prompt.visible:
  hide()
 elif eggs_available():
  text="[ A ]  Осмотреть яйца" if controller else "[ F ]  Осмотреть яйца"
  show()
 elif w.kiosk.available():
  text="[ A ] - Постучать" if controller else "[ F ] - Постучать"
  show()
 elif w.vrach and w.vrach.can_talk():
  text="[ A ] - Поговорить" if controller else "[ F ] - Поговорить"
  show()
 else:
  hide()

func handle(e):
 var pressed=false
 if e is InputEventKey and e.pressed and not e.echo:
  controller=false
  pressed=e.physical_keycode==KEY_F or e.keycode==KEY_F
 elif e is InputEventJoypadButton and e.pressed:
  controller=true
  pressed=e.button_index==JOY_BUTTON_A
 elif e is InputEventJoypadMotion and absf(e.axis_value)>w.STICK_DEADZONE:
  controller=true
 elif e is InputEventMouseButton or e is InputEventMouseMotion:
  controller=false
 if not pressed:return
 if eggs_available():
  w.pickup.start()
 elif w.kiosk.available():
  w.kiosk.knock()
 elif w.vrach and w.vrach.can_talk() and not w.exit_prompt.visible:
  w.talk_to_oleg()
 else:
  return
 hide()
