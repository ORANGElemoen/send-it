class_name ClimberLook
extends Resource
## One outfit for the climber: every colour on the body and its gear.
## Edit the .tres files in characters/climber_look/looks/ in the Inspector to
## restyle a climber; ClimberDresser applies them to the UAL mannequin.

@export var display_name := "Climber"

@export_group("Body")
@export var skin := Color("b97a56")
## Torso, shoulders and upper arms.
@export var top := Color("2f7f86")
## Forearms: same as top for long sleeves, skin for rolled-up sleeves.
@export var sleeve := Color("2f7f86")
## Palms and backs of the hands (fingers stay skin: fingerless gloves).
@export var glove := Color("3a3f4b")
@export var bottom := Color("4a5563")
## Shins: same as bottom for full-length trousers, or a gaiter/sock colour.
@export var shin := Color("4a5563")
@export var shoe := Color("2b2d35")
## Rubber toe caps.
@export var shoe_trim := Color("ff7a1a")
## Neck buff or collar.
@export var neck := Color("ff7a1a")

@export_group("Gear")
@export var helmet := Color("ff7a1a")
@export var helmet_trim := Color("2b2d35")
@export var lens := Color("1d2430")
@export var pack := Color("3b3f4a")
@export var pack_lid := Color("ff7a1a")
@export var bedroll := Color("e9d8b4")
@export var rope := Color("f4efe6")
@export var harness := Color("ff7a1a")
@export var chalk_bag := Color("2f7f86")
## Carabiners, buckles and the headlamp body.
@export var hardware := Color("d9dde3")
## Quickdraw and cam slings on the harness gear loops (the rack).
@export var rack_a := Color("ffc93c")
@export var rack_b := Color("2fa7a0")
@export var rack_c := Color("e5483a")
