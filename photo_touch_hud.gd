extends RefCounted
# Art only. Input ownership, centers, radii, and dead zones remain with the game.
const LINE:=Color(1.0,1.0,1.0,0.62)
const GLASS:=Color(0.94,0.98,1.0,0.12)
const KNOB:=Color(0.98,0.99,1.0,0.38)

static func circle(c:Control,p:Vector2,r:float)->void:
	c.draw_circle(p,r,GLASS,true,-1,true)
	c.draw_arc(p,r,0,TAU,56,LINE,2.0,true)

static func movement(c:Control,p:Vector2,d:Vector2,r:float)->void:
	# Clean joystick: one glass ring + knob only, no arrows/marks (foto).
	circle(c,p,r)
	c.draw_circle(p+d,22,KNOB,true,-1,true)
	c.draw_arc(p+d,22,0,TAU,40,LINE,1.5,true)

static func fire(c:Control,p:Vector2,r:float)->void:
	circle(c,p,r)
	c.draw_arc(p,26,0,TAU,36,LINE,3.0,true)
	for i in 4:
		var heading:=Vector2.UP.rotated(float(i)*PI*0.5)
		c.draw_line(p+heading*16.0,p+heading*34.0,LINE,3.0,true)
	c.draw_circle(p,3,LINE,true,-1,true)
