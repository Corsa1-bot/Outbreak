-- Redeem codes (death screen ENTER CODE box). Keys are upper case. Money = $ added once per player.
-- Expires = os.time() after which the code stops working (nil = never).
return {
	OUTBREAK = { Money = 250 },
	DAWN = { Money = 250 }, -- (the game was renamed DAWN on 2026-12-02; the old code still works)
	LASTSTOP = { Money = 150 },
	RELEASE = { Money = 500, Expires = os.time({ year = 2027, month = 3, day = 1 }) },
}
