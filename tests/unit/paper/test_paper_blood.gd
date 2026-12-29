extends GutTest
## What comes of the blood test, for every kind of blood and both ways to give it.

const OWN: bool = false
const VIAL: bool = true


func test_the_result_follows_viral_load_and_sample() -> void:
	var table: Array[Array] = [
		# load, gives, suspected, result
		[0.0, OWN, false, PaperBlood.Result.CLEAN],
		[19.9, OWN, false, PaperBlood.Result.CLEAN],
		[19.9, OWN, true, PaperBlood.Result.CLEAN],
		[20.0, OWN, false, PaperBlood.Result.POSITIVE],
		[60.0, OWN, false, PaperBlood.Result.POSITIVE],
		[75.0, OWN, false, PaperBlood.Result.EYES],
		[0.0, VIAL, false, PaperBlood.Result.SWAPPED],
		[20.0, VIAL, false, PaperBlood.Result.SWAPPED],
		[74.9, VIAL, false, PaperBlood.Result.SWAPPED],
		[74.9, VIAL, true, PaperBlood.Result.NOTICED],
		[75.0, VIAL, false, PaperBlood.Result.EYES],
		[100.0, VIAL, true, PaperBlood.Result.EYES],
	]
	for row: Array in table:
		var result: PaperBlood.Result = PaperBlood.judge(
			row[0] as float, row[1] as bool, row[2] as bool
		)
		assert_eq(result, row[3] as PaperBlood.Result, str(row))


func test_only_two_results_let_the_player_through() -> void:
	for name_of: String in PaperBlood.Result:
		var result: PaperBlood.Result = PaperBlood.Result[name_of]
		assert_eq(PaperBlood.passes(result), name_of in ["CLEAN", "SWAPPED"], name_of)
