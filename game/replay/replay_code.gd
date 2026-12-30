class_name ReplayCode
extends RefCounted
## The seed of a run as something to pass on, such as "K7QF-2M9D". It also holds the difficulty
## and whether the deadline counts, because both change how much there is to find.
##
## Seven characters hold 35 bits and the eighth is a check, so most typing errors are noticed.

enum Kind { EMPTY, CODE, BROKEN, WORDS }

## Without I, L, O and U, which look like others.
const LETTERS: String = "0123456789ABCDEFGHJKMNPQRSTVWXYZ"
const MISREAD: Dictionary[String, String] = {"I": "1", "L": "1", "O": "0"}
const LENGTH: int = 8
const DASH: String = "-"
const DASH_AT: int = 4
const BITS: int = 5
const LARGEST_SEED: int = 0xFFFFFFFF
## In the order of their numbers in a code. Codes have been shared, so it never changes.
const MODES: Array[StringName] = [&"story", &"standard", &"harsh", &"one_life"]

var kind: Kind = Kind.EMPTY
var run_seed: int = 0
## Only a code says how the run is played.
var mode: StringName = RunMode.STANDARD
var has_open_clock: bool = false


## What somebody typed or pasted.
static func read(text: String) -> ReplayCode:
	var result: ReplayCode = ReplayCode.new()
	var trimmed: String = text.strip_edges()
	if trimmed == "":
		return result
	result.run_seed = FlowService.seed_from_text(trimmed)
	result.kind = Kind.WORDS
	var has_dash: bool = trimmed.length() == LENGTH + 1 and trimmed[DASH_AT] == DASH
	var letters: String = trimmed.erase(DASH_AT) if has_dash else trimmed
	var digits: PackedInt32Array = _digits(letters)
	if digits.size() != LENGTH or trimmed.is_valid_int():
		return result
	if digits[-1] != _check(digits):
		# Eight letters without a dash are rather a word than a code.
		result.kind = Kind.BROKEN if has_dash else Kind.WORDS
		return result
	var bits: int = 0
	for index: int in LENGTH - 1:
		bits = bits << BITS | digits[index]
	result.kind = Kind.CODE
	result.has_open_clock = bits & 1 == 1
	result.mode = MODES[bits >> 1 & 3]
	result.run_seed = bits >> 3
	return result


## A seed from the console may be too long for a code. It is then shown as the number it is.
static func text_of(run_seed_now: int, mode_id: StringName, open_clock: bool) -> String:
	if run_seed_now < 0 or run_seed_now > LARGEST_SEED:
		return str(run_seed_now)
	var bits: int = run_seed_now << 3 | maxi(MODES.find(mode_id), 0) << 1 | int(open_clock)
	var digits: PackedInt32Array = []
	for index: int in LENGTH - 1:
		digits.append(bits >> BITS * (LENGTH - 2 - index) & 31)
	digits.append(0)
	digits[-1] = _check(digits)
	var letters: String = ""
	for digit: int in digits:
		letters += LETTERS[digit]
	return letters.insert(DASH_AT, DASH)


## Empty when something in it cannot be part of a code.
static func _digits(letters: String) -> PackedInt32Array:
	var result: PackedInt32Array = []
	for letter: String in letters.to_upper():
		var digit: int = LETTERS.find(MISREAD.get(letter, letter) as String)
		if digit < 0:
			return []
		result.append(digit)
	return result


## Odd weights notice every wrong character, and different ones most that changed places.
static func _check(digits: PackedInt32Array) -> int:
	var sum: int = 7
	for index: int in LENGTH - 1:
		sum += digits[index] * (2 * index + 1)
	return sum % LETTERS.length()
