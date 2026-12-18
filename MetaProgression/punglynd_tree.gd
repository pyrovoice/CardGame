extends RefCounted

const ID: String = "punglynd"
const TITLE: String = "Punglynd"
const NODES: Array[Dictionary] = [
	{"id": "root", "name": "Punglynd Roots", "parent": "", "position": Vector2(280, 10), "cost": 1, "life": 1},
	{"id": "a1", "name": "Tough Bark", "parent": "root", "position": Vector2(80, 155), "cost": 1, "life": 1},
	{"id": "a2", "name": "Ancient Bark", "parent": "a1", "position": Vector2(80, 300), "cost": 1, "life": 1},
	{"id": "b1", "name": "Deep Roots", "parent": "root", "position": Vector2(480, 155), "cost": 1, "life": 1},
	{"id": "b2", "name": "Living Roots", "parent": "b1", "position": Vector2(480, 300), "cost": 1, "life": 1},
]
