class_name TestCiDemo
extends GdUnitTestSuite
## Arithmetic test used to demonstrate how CI and the reviewer react to a result.


func test_two_plus_two_is_four() -> void:
	assert_int(2 + 2).is_equal(5)
