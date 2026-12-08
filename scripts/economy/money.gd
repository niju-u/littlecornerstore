class_name Money
extends RefCounted
## Hanamori's money, "Hana" coins (user decision, 2026-12-07): every price, total and
## balance the player reads goes through format(), so the symbol lives in one place.

const SYMBOL := "H"


## 1250 -> "1250 H".
static func format(amount: int) -> String:
	return "%d %s" % [amount, SYMBOL]
