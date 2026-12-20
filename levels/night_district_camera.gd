extends RefCounted
## One static view heading and shared mapping for both screen-space sticks.
const VIEW_YAW:=35.0*PI/180.0
const HEIGHT:=33.0
const DEPTH:=18.0
const LOW_TILT:=48.0*PI/180.0
const LOW_DEPTH:=24.0
const LOW_HEIGHT:=LOW_DEPTH*tan(LOW_TILT)
const FOLLOW_SPEED:=13.0
const MAX_LAG:=0.57
const SNAP_DISTANCE:=5.0
const VIEW_HEIGHT:=23.0
const FLOOR_UP_PROJECTED:=HEIGHT/sqrt(HEIGHT*HEIGHT+DEPTH*DEPTH)
const SCREEN_TO_WORLD:=Basis(Vector3.UP,VIEW_YAW)

static func configure_camera(camera:Camera3D)->void:
	camera.projection=Camera3D.PROJECTION_ORTHOGONAL
	camera.keep_aspect=Camera3D.KEEP_HEIGHT
	camera.size=VIEW_HEIGHT

static func screen_to_ground(v:Vector2,low:=false)->Vector3:
	# Undo orthographic foreshortening, then rotate out of camera space.
	# Keep the analog length so diagonal correction cannot boost sprint speed.
	return SCREEN_TO_WORLD*Vector3(v.x,0.0,v.y/(sin(LOW_TILT) if low else FLOOR_UP_PROJECTED)).normalized()*v.length()

static func aim_yaw(v:Vector2,low:=false)->float:
	var forward:=screen_to_ground(v,low)
	return atan2(-forward.x,-forward.z)

static func frame(camera:Camera3D,character:Node3D,facing:float,low:=false,dt:float=-1.0)->void:
	var offset:=SCREEN_TO_WORLD*Vector3(0.0,LOW_HEIGHT if low else HEIGHT,LOW_DEPTH if low else DEPTH)
	var center:=character.global_position+SCREEN_TO_WORLD*Vector3(0.0,0.50,-2.1)
	var desired:=center+offset
	var previous:=camera.global_position
	if low and dt>0.0 and previous.distance_to(desired)<SNAP_DISTANCE:
		var eased:=previous.lerp(desired,1.0-exp(-FOLLOW_SPEED*dt))
		camera.global_position=desired+(eased-desired).limit_length(MAX_LAG)
	else:
		camera.global_position=desired
	# Keep the axes fixed so both touch sticks preserve screen-relative direction.
	camera.look_at(camera.global_position-offset,Vector3.UP)
	character.rotation.y=facing
