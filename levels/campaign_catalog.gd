extends RefCounted
## The array order is the one-way campaign. Stable 1-based IDs are also
## stored in checkpoints and scene exports; append new districts at the end.
const LEVELS: Array[Dictionary]=[
	{"name":"Minimarket Street","path":"res://main.tscn"},
	{"name":"Service Yard","path":"res://levels/service_lot.tscn"},
	{"name":"Frozen Depot","path":"res://levels/frozen_depot.tscn","ambient":"depot_wind"},
	{"name":"Boiler Tunnels","path":"res://levels/boiler_tunnels.tscn","ambient":"boiler_air"},
	{"name":"Freight Yard","path":"res://levels/freight_yard.tscn","art":"res://levels/freight_yard.gd","ambient":"depot_wind"},
	{"name":"Neon Arcade","path":"res://levels/neon_arcade.tscn","art":"res://levels/neon_arcade.gd"},
	{"name":"Metro Station","path":"res://levels/metro_station.tscn","art":"res://levels/metro_station.gd","ambient":"boiler_air"},
	{"name":"Rooftop Relay","path":"res://levels/rooftop_relay.tscn","art":"res://levels/rooftop_relay.gd","ambient":"depot_wind"},
	{"name":"Night District","path":"res://levels/night_district.tscn","art":"res://levels/night_district_art.gd","ambient":"depot_wind"}
]

static func name_at(index:int)->String:
	return String(LEVELS[index-1].name)

static func path_at(index:int)->String:
	return String(LEVELS[index-1].path)

static func ambient_at(index:int)->String:
	return "res://audio/%s.wav" % String(LEVELS[index-1].get("ambient","fridge"))

static func build_geometry(index:int,g:Node3D,world:WorldEnvironment)->void:
	var layout:Script=load(String(LEVELS[index-1].art))
	layout.build(g,world)

static func has_next(index:int)->bool:
	return index<LEVELS.size()
