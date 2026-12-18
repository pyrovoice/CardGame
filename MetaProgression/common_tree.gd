extends RefCounted

const ID: String = "common"
const TITLE: String = "Common"
const NODES: Array[Dictionary] = [
	{"id": "root", "name": "Foundation", "parent": "", "position": Vector2(280, 10), "cost": 1, "life": 1},
	{"id": "a1", "name": "Fortitude", "parent": "root", "position": Vector2(80, 155), "cost": 1, "life": 1},
	{"id": "a2", "name": "Endurance", "parent": "a1", "position": Vector2(80, 300), "cost": 1, "life": 1},
	{"id": "b1", "name": "Resolve", "parent": "root", "position": Vector2(480, 155), "cost": 1, "life": 1},
	{"id": "b2", "name": "Vigor", "parent": "b1", "position": Vector2(480, 300), "cost": 1, "life": 1},
]
