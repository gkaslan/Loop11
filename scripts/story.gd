class_name Story
extends RefCounted
## All story text lives here. Each entry is used from loop "from" on,
## until a later entry takes over. Keep lines short (about 2 lines in the box).

const TEXT := {
	"guard": [
		{"from": 1, "lines": [
			"Halt. This mansion is closed. Who let you in?",
			"...The Bureau sent you? About the Core in the garage?",
			"The panel opens the garage. The security room needs power from the switch, and a key. The generator needs a battery.",
		]},
		{"from": 3, "lines": [
			"You again. No, wait, I've never seen you. Why do I feel like I have?",
			"I keep waking up with the same thought: 'not again.'",
			"Whatever you're doing, the garage is the way. I just know it.",
		]},
		{"from": 5, "lines": [
			"You're fast. I saw you cross this room just now. Twice. Both of you.",
			"My memory resets and yours doesn't. That's it, isn't it?",
			"Then listen carefully, because I won't remember this.",
		]},
		{"from": 7, "lines": [
			"I remember now. Not all of it. A man in a long coat, down in the garage.",
			"Dr. Marlowe. He turned the Core past its limit. 'Cranked to eleven,' he said.",
			"Eleven loops. That's all this place can take.",
		]},
		{"from": 9, "lines": [
			"The Core isn't broken. It's doing exactly what he asked: one more day. Again and again.",
			"The man in the coat wore a red scarf. And a hat like yours.",
			"Those shadows following you are not strangers.",
		]},
		{"from": 11, "lines": [
			"Last loop. I won't remember this. You will.",
			"Whatever you decide down there... decide it.",
		]},
	],
	"diary": [
		{"from": 1, "lines": [
			"Dr. Marlowe's diary. Day 412: the Core hums louder every night.",
			"The Bureau wants it shut down. I can't. If the morning never comes, I never have to say goodbye.",
		]},
		{"from": 6, "lines": [
			"Dr. Marlowe's diary. The handwriting is slanted and hurried.",
			"It looks exactly like yours.",
		]},
	],
	"log": [
		{"from": 1, "lines": [
			"Security log. 02:14 garage panel opened by Dr. Marlowe. 02:15 Core set to level 11.",
			"02:16 Marlowe leaves the garage. Long coat. Hat. Red scarf.",
		]},
		{"from": 8, "lines": [
			"A new line, in your handwriting: 'Next time, don't come back. Let it end.'",
		]},
	],
	"crate": [
		{"from": 1, "lines": [
			"A crate of old letters. All addressed to Elena. None were sent.",
			"'The day you left was the worst of my life. I will not live it twice.' He did. Hundreds of times.",
		]},
	],
	"crank": [
		{"from": 1, "lines": [
			"The dial is right there. Eleven. One more day, one more day with her.",
			"You pull the lever. The coat feels familiar on your shoulders.",
		]},
	],
	"core": [
		{"from": 1, "lines": [
			"The Core hums. It sounds almost like a goodbye.",
			"You reach for the controls...",
		]},
	],
}


static func lines(id: String, cycle: int) -> PackedStringArray:
	var result := PackedStringArray()
	for entry in TEXT.get(id, []):
		if cycle >= entry["from"]:
			result = PackedStringArray(entry["lines"])
	return result
