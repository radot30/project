extends Node

signal state_changed
signal auto_serve_changed(enabled: bool)
signal notification_pushed(text: String, is_error: bool)
signal sale_completed(customer_name: String, total_price: int, is_auto: bool)
signal day_finished(summary: Dictionary)

const SAVE_PATH := "user://waroeng_save_v2.json"

var warung_name: String = "Waroeng Berkah"
var penjaga_id: String = "ibu_sari"
var has_save: bool = false

# Pengaturan (termasuk Toggle Auto Melayani Pembeli)
var auto_serve_enabled: bool = false
var auto_serve_fast: bool = false
var sfx_enabled: bool = true

# Waktu, cuaca, energi, reputasi
var day: int = 1
var current_hour: float = 7.0
var weather: String = "Cerah"
var energy: float = 100.0
var max_energy: float = 100.0
var rating: float = 4.7

# Keuangan & Laba Harian
var cash: int = 250000
var daily_rent: int = 25000
var today_revenue: int = 0
var today_cogs: int = 0
var today_restock_cost: int = 0
var today_upgrade_cost: int = 0
var today_served: int = 0
var today_missed: int = 0
var today_restock_count: int = 0
var total_served_all: int = 0

var daily_history: Array = []
var recent_transactions: Array = []
var reviews: Array = []
var missions: Array = []

const PENJAGA_LIST := {
	"ibu_sari": {
		"name": "Ibu Sari",
		"title": "Ramah & Sabar",
		"bonus_desc": "Kesabaran pembeli +20%",
		"color": "#E57373",
		"patience_mult": 1.20,
		"restock_discount": 0.0,
		"auto_speed_mult": 1.0,
	},
	"mas_agus": {
		"name": "Mas Agus",
		"title": "Cekatan",
		"bonus_desc": "Auto Melayani 20% lebih cepat",
		"color": "#4FC3F7",
		"patience_mult": 1.0,
		"restock_discount": 0.0,
		"auto_speed_mult": 1.20,
	},
	"mbak_giska": {
		"name": "Mbak Giska",
		"title": "Jago Nego Grosir",
		"bonus_desc": "Diskon belanja kulakan 8%",
		"color": "#BA68C8",
		"patience_mult": 1.0,
		"restock_discount": 0.08,
		"auto_speed_mult": 1.0,
	},
	"kang_ujang": {
		"name": "Kang Ujang",
		"title": "Stamina Kuat",
		"bonus_desc": "Energi lebih awet 25%",
		"color": "#81C784",
		"patience_mult": 1.05,
		"restock_discount": 0.03,
		"auto_speed_mult": 1.05,
	},
}

var products: Dictionary = {}
var upgrades: Dictionary = {}

func _ready() -> void:
	_init_defaults()
	load_game()
	SoundManager.set_enabled(sfx_enabled)

func _init_defaults() -> void:
	warung_name = "Waroeng Berkah"
	penjaga_id = "ibu_sari"
	auto_serve_enabled = false
	auto_serve_fast = false
	sfx_enabled = true
	day = 1
	current_hour = 7.0
	weather = "Cerah"
	energy = 100.0
	max_energy = 100.0
	rating = 4.7
	cash = 250000
	daily_rent = 25000
	today_revenue = 0
	today_cogs = 0
	today_restock_cost = 0
	today_upgrade_cost = 0
	today_served = 0
	today_missed = 0
	today_restock_count = 0
	total_served_all = 0
	daily_history = []
	recent_transactions = []
	reviews = [
		{"author": "Pak RT", "stars": 5, "text": "Selamat buka warung baru! Semoga laris manis."},
		{"author": "Nini Onah", "stars": 5, "text": "Enak belanja di sini, bayar uang pas cepat banget!"},
	]

	products = {
		"indomie": {"id": "indomie", "cat": "dapur", "name": "Mie Goreng", "icon": "res://assets/icons/indomie.svg", "buy": 2800, "sell": 3500, "min": 3000, "max": 5000, "stock": 14, "color": "#E53935"},
		"beras": {"id": "beras", "cat": "dapur", "name": "Beras 1kg", "icon": "res://assets/icons/beras.svg", "buy": 13000, "sell": 15500, "min": 13500, "max": 19000, "stock": 6, "color": "#ECEFF1"},
		"telur": {"id": "telur", "cat": "dapur", "name": "Telur 1/4kg", "icon": "res://assets/icons/telur.svg", "buy": 7000, "sell": 9000, "min": 7500, "max": 12000, "stock": 8, "color": "#F0C69E"},
		"minyak": {"id": "minyak", "cat": "dapur", "name": "Minyak 1L", "icon": "res://assets/icons/minyak.svg", "buy": 15000, "sell": 18000, "min": 16000, "max": 22000, "stock": 6, "color": "#FFB300"},
		"gula": {"id": "gula", "cat": "dapur", "name": "Gula 1/2kg", "icon": "res://assets/icons/gula.svg", "buy": 8000, "sell": 10000, "min": 8500, "max": 13000, "stock": 8, "color": "#29B6F6"},
		"lpg": {"id": "lpg", "cat": "dapur", "name": "Gas LPG 3kg", "icon": "res://assets/icons/lpg.svg", "buy": 19000, "sell": 23000, "min": 20000, "max": 28000, "stock": 4, "color": "#66BB6A"},

		"kopi": {"id": "kopi", "cat": "minuman", "name": "Kopi Sachet", "icon": "res://assets/icons/kopi.svg", "buy": 1500, "sell": 2500, "min": 1800, "max": 4000, "stock": 16, "color": "#6D4C41"},
		"teh": {"id": "teh", "cat": "minuman", "name": "Teh Botol", "icon": "res://assets/icons/teh.svg", "buy": 3500, "sell": 5000, "min": 4000, "max": 7000, "stock": 12, "color": "#8D4E1D"},
		"ciki": {"id": "ciki", "cat": "minuman", "name": "Ciki Snack", "icon": "res://assets/icons/ciki.svg", "buy": 1800, "sell": 2500, "min": 2000, "max": 4000, "stock": 12, "color": "#1E88E5"},
		"roti": {"id": "roti", "cat": "minuman", "name": "Roti Manis", "icon": "res://assets/icons/roti.svg", "buy": 3000, "sell": 4000, "min": 3500, "max": 6000, "stock": 10, "color": "#D48B45"},
		"kerupuk": {"id": "kerupuk", "cat": "minuman", "name": "Kerupuk", "icon": "res://assets/icons/kerupuk.svg", "buy": 1000, "sell": 2000, "min": 1200, "max": 3500, "stock": 15, "color": "#FFF59D"},
		"galon": {"id": "galon", "cat": "minuman", "name": "Air Galon", "icon": "res://assets/icons/galon.svg", "buy": 5000, "sell": 7500, "min": 5500, "max": 10000, "stock": 5, "color": "#4FC3F7"},
	}

	upgrades = {
		"etalase": {"id": "etalase", "name": "Etalase Kaca", "icon": "🗄", "desc": "Kapasitas stok tiap barang +15", "level": 0, "max_level": 4, "base_cost": 65000},
		"kipas": {"id": "kipas", "name": "Kipas Angin 3D", "icon": "🌀", "desc": "Kesabaran pembeli +25%", "level": 0, "max_level": 3, "base_cost": 55000},
		"qris": {"id": "qris", "name": "Stand QRIS & Kasir", "icon": "📱", "desc": "Auto Melayani +25% cepat & bonus omzet +5%", "level": 0, "max_level": 3, "base_cost": 85000},
		"spanduk": {"id": "spanduk", "name": "Spanduk Neon", "icon": "✨", "desc": "Pembeli makin ramai & slot antrean +1", "level": 0, "max_level": 3, "base_cost": 75000},
		"kanopi": {"id": "kanopi", "name": "Kanopi Anti Hujan", "icon": "☂", "desc": "Hujan tidak mengurangi pengunjung", "level": 0, "max_level": 1, "base_cost": 90000},
	}

	_generate_daily_missions()

func get_warung_level() -> int:
	var lv := 1 + int(total_served_all / 12)
	for u in upgrades.values():
		lv += int(u["level"])
	return lv

func _generate_daily_missions() -> void:
	var target_serve := 6 + (day - 1) * 2
	var target_rev := 80000 + (day - 1) * 35000
	missions = [
		{"id": "serve", "title": "Layani %d pembeli hari ini" % target_serve, "target": target_serve, "reward": 20000, "claimed": false},
		{"id": "revenue", "title": "Capai omzet %s" % UiTheme.format_rp(target_rev), "target": target_rev, "reward": 30000, "claimed": false},
		{"id": "restock", "title": "Belanja kulakan minimal 1 kali", "target": 1, "reward": 15000, "claimed": false},
	]

func get_mission_progress(mission: Dictionary) -> int:
	match str(mission.get("id", "")):
		"serve":
			return today_served
		"revenue":
			return today_revenue
		"restock":
			return today_restock_count
		_:
			return 0

func claim_mission(index: int) -> bool:
	if index < 0 or index >= missions.size():
		return false
	var m: Dictionary = missions[index]
	if m.get("claimed", false):
		return false
	if get_mission_progress(m) < int(m.get("target", 1)):
		return false
	m["claimed"] = true
	var reward := int(m.get("reward", 0))
	cash += reward
	_add_transaction("Hadiah Misi: " + str(m["title"]), reward, "in")
	SoundManager.play_cash()
	notification_pushed.emit("Hadiah misi +%s diterima!" % UiTheme.format_rp(reward), false)
	save_game()
	state_changed.emit()
	return true

func get_penjaga() -> Dictionary:
	return PENJAGA_LIST.get(penjaga_id, PENJAGA_LIST["ibu_sari"])

func get_max_stock_per_item() -> int:
	return 20 + int(upgrades["etalase"]["level"]) * 15

func get_max_queue_size() -> int:
	return mini(5, 3 + int(upgrades["spanduk"]["level"]))

func get_patience_multiplier() -> float:
	var penjaga_mult := float(get_penjaga().get("patience_mult", 1.0))
	return penjaga_mult * (1.0 + int(upgrades["kipas"]["level"]) * 0.25)

func get_auto_serve_duration() -> float:
	var base := 0.8 if auto_serve_fast else 1.35
	var qris_lv := int(upgrades["qris"]["level"])
	var penjaga_mult := float(get_penjaga().get("auto_speed_mult", 1.0))
	var divisor := (1.0 + qris_lv * 0.25) * penjaga_mult
	return maxf(0.35, base / divisor)

func get_spawn_interval() -> float:
	var base := 4.5 - float(upgrades["spanduk"]["level"]) * 0.6
	if weather == "Hujan" and int(upgrades["kanopi"]["level"]) == 0:
		base *= 1.35
	elif weather == "Mendung":
		base *= 1.1
	return clampf(base, 2.2, 6.2)

func get_today_net_profit() -> int:
	return today_revenue - today_cogs - daily_rent

func get_buy_price(product_id: String) -> int:
	var p: Dictionary = products[product_id]
	var disc := float(get_penjaga().get("restock_discount", 0.0))
	return int(round(float(p["buy"]) * (1.0 - disc)))

func get_upgrade_cost(upgrade_id: String) -> int:
	var u: Dictionary = upgrades[upgrade_id]
	var lv := int(u["level"])
	return int(round(float(u["base_cost"]) * pow(1.65, lv)))

func set_auto_serve(enabled: bool) -> void:
	if auto_serve_enabled == enabled:
		return
	auto_serve_enabled = enabled
	save_game()
	auto_serve_changed.emit(enabled)
	state_changed.emit()
	notification_pushed.emit("Auto Melayani Pembeli: %s" % ("AKTIF (ON)" if enabled else "NONAKTIF (OFF)"), false)

func set_auto_serve_fast(fast: bool) -> void:
	auto_serve_fast = fast
	save_game()
	state_changed.emit()

func set_sfx_enabled(enabled: bool) -> void:
	sfx_enabled = enabled
	SoundManager.set_enabled(enabled)
	save_game()
	state_changed.emit()

func has_stock_for_order(items: Array) -> bool:
	for entry in items:
		var pid: String = str(entry["id"])
		var qty: int = int(entry["qty"])
		if not products.has(pid) or int(products[pid]["stock"]) < qty:
			return false
	return true

func get_order_total(items: Array) -> int:
	var total := 0
	for entry in items:
		var pid: String = str(entry["id"])
		var qty: int = int(entry["qty"])
		if products.has(pid):
			total += int(products[pid]["sell"]) * qty
	var qris_lv := int(upgrades["qris"]["level"])
	if qris_lv > 0:
		total = int(round(float(total) * (1.0 + qris_lv * 0.05)))
	return total

func process_sale(customer_name: String, items: Array, is_auto: bool = false) -> bool:
	if not has_stock_for_order(items):
		SoundManager.play_error()
		notification_pushed.emit("Stok barang tidak cukup untuk %s!" % customer_name, true)
		return false

	var cogs := 0
	for entry in items:
		var pid: String = str(entry["id"])
		var qty: int = int(entry["qty"])
		products[pid]["stock"] = int(products[pid]["stock"]) - qty
		cogs += int(products[pid]["buy"]) * qty

	var total := get_order_total(items)
	cash += total
	today_revenue += total
	today_cogs += cogs
	today_served += 1
	total_served_all += 1

	var energy_cost := 1.0 if is_auto else 2.0
	if penjaga_id == "kang_ujang":
		energy_cost *= 0.75
	energy = maxf(0.0, energy - energy_cost)

	var overpriced := false
	for entry in items:
		var p: Dictionary = products[str(entry["id"])]
		var fair_cap := int(round(float(p["buy"]) * 1.45))
		if int(p["sell"]) > fair_cap:
			overpriced = true
			break

	if overpriced:
		rating = clampf(rating - 0.03, 1.0, 5.0)
	else:
		rating = clampf(rating + 0.02, 1.0, 5.0)

	var tag := " [Auto]" if is_auto else ""
	_add_transaction("Jual ke %s%s" % [customer_name, tag], total, "in")
	_maybe_add_review(customer_name, not overpriced, false)

	SoundManager.play_cash()
	sale_completed.emit(customer_name, total, is_auto)
	state_changed.emit()
	return true

func record_missed_customer(customer_name: String, reason: String) -> void:
	today_missed += 1
	rating = clampf(rating - 0.08, 1.0, 5.0)
	_maybe_add_review(customer_name, false, true, reason)
	SoundManager.play_error()
	state_changed.emit()

func buy_stock(product_id: String, qty: int) -> bool:
	if not products.has(product_id) or qty <= 0:
		return false
	var p: Dictionary = products[product_id]
	var max_s := get_max_stock_per_item()
	var can_add := mini(qty, max_s - int(p["stock"]))
	if can_add <= 0:
		notification_pushed.emit("Rak %s sudah penuh!" % str(p["name"]), true)
		SoundManager.play_error()
		return false
	var cost := get_buy_price(product_id) * can_add
	if cash < cost:
		notification_pushed.emit("Saldo tidak cukup! Butuh %s" % UiTheme.format_rp(cost), true)
		SoundManager.play_error()
		return false
	cash -= cost
	today_restock_cost += cost
	today_restock_count += 1
	p["stock"] = int(p["stock"]) + can_add
	_add_transaction("Kulakan %s x%d" % [str(p["name"]), can_add], -cost, "out")
	SoundManager.play_restock()
	notification_pushed.emit("Kulakan %s +%d (%s)" % [str(p["name"]), can_add, UiTheme.format_rp(cost)], false)
	save_game()
	state_changed.emit()
	return true

func set_sell_price(product_id: String, new_price: int) -> void:
	if not products.has(product_id):
		return
	var p: Dictionary = products[product_id]
	p["sell"] = clampi(new_price, int(p["min"]), int(p["max"]))
	save_game()
	state_changed.emit()

func buy_upgrade(upgrade_id: String) -> bool:
	if not upgrades.has(upgrade_id):
		return false
	var u: Dictionary = upgrades[upgrade_id]
	if int(u["level"]) >= int(u["max_level"]):
		notification_pushed.emit("%s sudah level maksimal!" % str(u["name"]), true)
		return false
	var cost := get_upgrade_cost(upgrade_id)
	if cash < cost:
		notification_pushed.emit("Saldo kurang untuk upgrade %s!" % str(u["name"]), true)
		SoundManager.play_error()
		return false
	cash -= cost
	today_upgrade_cost += cost
	u["level"] = int(u["level"]) + 1
	_add_transaction("Upgrade %s Lv.%d" % [str(u["name"]), int(u["level"])], -cost, "out")
	SoundManager.play_day_end()
	notification_pushed.emit("%s naik ke Level %d!" % [str(u["name"]), int(u["level"])], false)
	save_game()
	state_changed.emit()
	return true

func drink_coffee_boost() -> bool:
	var cost := 10000
	if energy >= max_energy - 1.0:
		notification_pushed.emit("Energi masih penuh!", false)
		return false
	if cash < cost:
		notification_pushed.emit("Saldo kurang untuk beli kopi penjaga!", true)
		SoundManager.play_error()
		return false
	cash -= cost
	energy = minf(max_energy, energy + 45.0)
	_add_transaction("Kopi Penjaga (+45 Energi)", -cost, "out")
	SoundManager.play_restock()
	notification_pushed.emit("Segar lagi! Energi +45%", false)
	save_game()
	state_changed.emit()
	return true

func end_current_day() -> Dictionary:
	cash -= daily_rent
	_add_transaction("Sewa & Listrik Hari %d" % day, -daily_rent, "out")
	var net_profit := get_today_net_profit()
	var summary := {
		"day": day,
		"revenue": today_revenue,
		"cogs": today_cogs,
		"restock": today_restock_cost,
		"rent": daily_rent,
		"net_profit": net_profit,
		"served": today_served,
		"missed": today_missed,
		"rating": snappedf(rating, 0.1),
		"cash_after": cash,
	}
	daily_history.append(summary)
	if daily_history.size() > 14:
		daily_history.pop_front()
	SoundManager.play_day_end()
	save_game()
	day_finished.emit(summary)
	return summary

func start_next_day() -> void:
	day += 1
	current_hour = 7.0
	energy = max_energy
	today_revenue = 0
	today_cogs = 0
	today_restock_cost = 0
	today_upgrade_cost = 0
	today_served = 0
	today_missed = 0
	today_restock_count = 0

	var roll := randf()
	if roll < 0.58:
		weather = "Cerah"
	elif roll < 0.82:
		weather = "Mendung"
	else:
		weather = "Hujan"

	_generate_daily_missions()
	save_game()
	state_changed.emit()

func format_clock() -> String:
	var h := int(floor(current_hour))
	var m := int(floor((current_hour - float(h)) * 60.0))
	return "%02d.%02d" % [h, m]

func _add_transaction(label: String, amount: int, tx_type: String) -> void:
	recent_transactions.push_front({
		"time": "H%d %s" % [day, format_clock()],
		"label": label,
		"amount": amount,
		"type": tx_type,
	})
	if recent_transactions.size() > 25:
		recent_transactions.pop_back()

func _maybe_add_review(author: String, happy: bool, missed: bool, reason: String = "") -> void:
	if not missed and randf() > 0.35:
		return
	var text := ""
	var stars := 5
	if missed:
		stars = 2
		text = "Yah, %s. Lain kali semoga cepat dilayani ya." % (reason if reason != "" else "kelamaan antre")
	elif happy:
		var pool := [
			"Pelayanannya sat-set banget, bayar uang pas praktis!",
			"Barang lengkap dan harganya ramah di kantong.",
			"Langganan terus di %s!" % warung_name,
			"Mantap, antrean cepat dan tidak ribet.",
		]
		text = pool[randi() % pool.size()]
		stars = 5
	else:
		stars = 3
		text = "Barangnya ada sih, tapi harganya agak mahal dikit."
	reviews.push_front({"author": author, "stars": stars, "text": text})
	if reviews.size() > 20:
		reviews.pop_back()

func reset_game() -> void:
	_init_defaults()
	has_save = false
	if FileAccess.file_exists(SAVE_PATH):
		DirAccess.remove_absolute(SAVE_PATH)
	state_changed.emit()

func save_game() -> void:
	has_save = true
	var payload := {
		"warung_name": warung_name,
		"penjaga_id": penjaga_id,
		"auto_serve_enabled": auto_serve_enabled,
		"auto_serve_fast": auto_serve_fast,
		"sfx_enabled": sfx_enabled,
		"day": day,
		"current_hour": current_hour,
		"weather": weather,
		"energy": energy,
		"rating": rating,
		"cash": cash,
		"today_revenue": today_revenue,
		"today_cogs": today_cogs,
		"today_restock_cost": today_restock_cost,
		"today_upgrade_cost": today_upgrade_cost,
		"today_served": today_served,
		"today_missed": today_missed,
		"today_restock_count": today_restock_count,
		"total_served_all": total_served_all,
		"daily_history": daily_history,
		"recent_transactions": recent_transactions,
		"reviews": reviews,
		"missions": missions,
		"products": products,
		"upgrades": upgrades,
	}
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(payload, "\t"))
		f.close()

func load_game() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		has_save = false
		return
	var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if f == null:
		return
	var parsed = JSON.parse_string(f.get_as_text())
	f.close()
	if typeof(parsed) != TYPE_DICTIONARY:
		return
	has_save = true
	warung_name = str(parsed.get("warung_name", warung_name))
	penjaga_id = str(parsed.get("penjaga_id", penjaga_id))
	auto_serve_enabled = bool(parsed.get("auto_serve_enabled", false))
	auto_serve_fast = bool(parsed.get("auto_serve_fast", false))
	sfx_enabled = bool(parsed.get("sfx_enabled", true))
	day = int(parsed.get("day", 1))
	current_hour = float(parsed.get("current_hour", 7.0))
	weather = str(parsed.get("weather", "Cerah"))
	energy = float(parsed.get("energy", 100.0))
	rating = float(parsed.get("rating", 4.7))
	cash = int(parsed.get("cash", 250000))
	today_revenue = int(parsed.get("today_revenue", 0))
	today_cogs = int(parsed.get("today_cogs", 0))
	today_restock_cost = int(parsed.get("today_restock_cost", 0))
	today_upgrade_cost = int(parsed.get("today_upgrade_cost", 0))
	today_served = int(parsed.get("today_served", 0))
	today_missed = int(parsed.get("today_missed", 0))
	today_restock_count = int(parsed.get("today_restock_count", 0))
	total_served_all = int(parsed.get("total_served_all", 0))
	if parsed.has("daily_history") and typeof(parsed["daily_history"]) == TYPE_ARRAY:
		daily_history = parsed["daily_history"]
	if parsed.has("recent_transactions") and typeof(parsed["recent_transactions"]) == TYPE_ARRAY:
		recent_transactions = parsed["recent_transactions"]
	if parsed.has("reviews") and typeof(parsed["reviews"]) == TYPE_ARRAY:
		reviews = parsed["reviews"]
	if parsed.has("missions") and typeof(parsed["missions"]) == TYPE_ARRAY:
		missions = parsed["missions"]
	if parsed.has("products") and typeof(parsed["products"]) == TYPE_DICTIONARY:
		for k in products.keys():
			if parsed["products"].has(k):
				products[k]["stock"] = int(parsed["products"][k].get("stock", products[k]["stock"]))
				products[k]["sell"] = int(parsed["products"][k].get("sell", products[k]["sell"]))
	if parsed.has("upgrades") and typeof(parsed["upgrades"]) == TYPE_DICTIONARY:
		for k in upgrades.keys():
			if parsed["upgrades"].has(k):
				upgrades[k]["level"] = int(parsed["upgrades"][k].get("level", upgrades[k]["level"]))
