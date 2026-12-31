class_name Hints
extends RefCounted
## Help in three steps, for each thing that can hold a player up: where to look, which rule to remember,
## what exactly to do. The last step is said only to those who ask for it. The words are in texts.gd.

const STEPS := {
	# the first night
	"tower": ["hi_tower1", "goto"],
	"door": ["hi_door1", "nudge_stairs", "hi_door3"],
	"room": ["hi_room1", "nudge_room", "hi_room3"],
	"plate": ["sit", "hi_plate2", "hi_plate3"],
	# the village
	"pick2": ["hi_pick1", "hi_pick2", "hi_pick3"],
	"fig": ["hi_fig1", "nudge_orchard", "hi_fig3"],
	"climb": ["hi_climb1", "nudge_orchard", "hi_climb3"],
	"scales": ["scale", "nudge_scale", "hi_scales3"],
	"tin": ["hi_tin1", "nudge_orchard2", "hi_tin3"],
	"slate": ["nudge_cafe0", "hi_slate2", "hi_slate3"],
	"day": ["hi_day1", "nudge_cafe", "hi_day3"],
	"key": ["hi_key1", "hi_key2", "hi_key3"],
	"counter": ["counter", "nudge_counter", "hi_counter3"],
	"cart": ["hi_cart1", "nudge_school", "hi_cart3"],
	"window": ["hi_window1", "hi_window2", "hi_window3"],
	"board": ["hi_board1", "nudge_school2", "hi_board3"],
	"bench": ["both_done", "hi_bench3"],
	# the cove
	"pick1": ["hi_cove1", "hi_pick2", "hi_pick3"],
	"bed": ["hi_bed1", "nudge_cove", "hi_bed3"],
	"log": ["hi_log1", "nudge_log", "hi_log3"],
	"note": ["hi_note1", "hi_words", "hi_note3"],
	"rest": ["chapel_after", "hi_rest3"],
	"raft": ["hi_raft1", "nudge_raft", "hi_raft3"],
	"rise": ["hi_rise1", "nudge_cove", "hi_rise3"],
	"words": ["hi_boat1", "hi_words", "hi_boat3"],
	"deck": ["boat_after", "hi_deck3"],
	# the rock
	"tar": ["hi_tar1", "r_n1", "hi_tar3"],
	"twig": ["hi_twig1", "r_n2", "hi_twig3"],
	"rails": ["hi_rails1", "r_n3", "hi_rails3"],
	"tree": ["r_n4", "hi_tree2", "hi_tree3"],
	"crank": ["hi_crank1"],
	# the last light
	"fill": ["hi_fill1"],
	"wheel": ["hi_wheel1"],
	"aim": ["l_aim", "hi_aim2", "hi_aim3"],
	"home": ["h_in", "hi_plate3"],
	"lead": ["b_go", "b_wait", "hi_lead3"],
	"last": ["b_last", "hi_last2", "hi_last3"],
	"far": ["s_glimmer", "hi_far2", "hi_far3"],
}
