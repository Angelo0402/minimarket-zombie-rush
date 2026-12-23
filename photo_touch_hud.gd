extends RefCounted
# Art only. Input ownership, centers, radii, and dead zones remain with the game.
const LINE:=Color(1.0,1.0,1.0,0.82)
const GLASS:=Color(0.07,0.09,0.11,0.58)
const ACCENT:=Color("#53e6e0")

static func circle(c:Control,p:Vector2,r:float)->void:
	c.draw_circle(p,r,GLASS,true,-1,true)
	c.draw_arc(p,r,0,TAU,56,LINE,2.5,true)
	c.draw_arc(p,r-4,0,TAU,56,Color(ACCENT,0.35),1.5,true)

static func movement(c:Control,p:Vector2,d:Vector2,r:float)->void:
	circle(c,p,r)
	for i in 4:
		var heading:=Vector2.UP.rotated(float(i)*PI*0.5)
		var edge:=p+heading*(r-7.0)
		var base:=edge-heading*8.0
		var wing:=heading.orthogonal()*5.0
		c.draw_colored_polygon(PackedVector2Array([edge,base+wing,base-wing]),LINE)
	c.draw_circle(p+d,25,Color(0.98,0.99,1.0,0.52),true,-1,true)
	c.draw_arc(p+d,25,0,TAU,40,LINE,2.0,true)

static func fire(c:Control,p:Vector2,r:float)->void:
	circle(c,p,r)
	c.draw_arc(p,26,0,TAU,36,LINE,4.0,true)
	for i in 4:
		var heading:=Vector2.UP.rotated(float(i)*PI*0.5)
		c.draw_line(p+heading*14.0,p+heading*37.0,LINE,4.0,true)
	c.draw_circle(p,3,LINE,true,-1,true)
