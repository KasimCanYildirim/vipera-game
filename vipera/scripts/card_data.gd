class_name CardData
extends RefCounted

enum Rarity { COMMON, RARE, EPIC, LEGENDARY, EVOLUTION }

static func get_rarity_info(rarity: int) -> Dictionary:
	match rarity:
		Rarity.COMMON:
			return {"label": "SIRADAN", "color": Color(0.28, 0.92, 0.48), "bg": Color(0.08, 0.16, 0.11)}
		Rarity.RARE:
			return {"label": "NADİR", "color": Color(0.25, 0.72, 1.25), "bg": Color(0.08, 0.13, 0.20)}
		Rarity.EPIC:
			return {"label": "DESTANSI", "color": Color(0.88, 0.38, 1.25), "bg": Color(0.16, 0.09, 0.20)}
		Rarity.LEGENDARY:
			return {"label": "EFSANEVİ", "color": Color(1.25, 0.92, 0.22), "bg": Color(0.19, 0.15, 0.07)}
		Rarity.EVOLUTION:
			return {"label": "SİLAH EVRİMİ", "color": Color(1.35, 0.24, 0.32), "bg": Color(0.24, 0.06, 0.09)}
	return {"label": "SIRADAN", "color": Color.WHITE, "bg": Color.BLACK}

static func get_meta_upgrades() -> Array[Dictionary]:
	return [
		{
			"id": "meta_hp",
			"title": "KADİM KAN",
			"desc": "Başlangıç maksimum canını kalıcı olarak +20 HP artırır.",
			"base_cost": 100,
			"cost_step": 80,
			"max_lvl": 5
		},
		{
			"id": "meta_dmg",
			"title": "KESKİN DİŞLER",
			"desc": "Tüm silahların ve girdabın hasarını kalıcı +%8 artırır.",
			"base_cost": 120,
			"cost_step": 100,
			"max_lvl": 5
		},
		{
			"id": "meta_spd",
			"title": "AVCI İÇGÜDÜSÜ",
			"desc": "Tüm silahların ateş hızını kalıcı olarak +%6 artırır.",
			"base_cost": 130,
			"cost_step": 110,
			"max_lvl": 5
		},
		{
			"id": "meta_greed",
			"title": "RUH MIKNATISI",
			"desc": "XP çekim menzilini +25 px ve Altın kazancını +%15 artırır.",
			"base_cost": 90,
			"cost_step": 75,
			"max_lvl": 5
		}
	]

static func get_snake_classes() -> Array[Dictionary]:
	return [
		{
			"id": "emerald",
			"name": "ZÜMRÜT ENGEREK",
			"role": "DENGELİ AVCI",
			"unlock_cost": 0,
			"main_col": Color(0.18, 0.80, 0.40),
			"dark_col": Color(0.07, 0.36, 0.16),
			"hp": 100.0,
			"speed": 280.0,
			"turn": 6.4,
			"dmg_mult": 1.0,
			"atk_spd_mult": 1.0,
			"coil_mult": 1.0,
			"pickup": 110.0,
			"shields": 1,
			"crit_chance": 0.10,
			"start_weapon": "venom_node",
			"stats_txt": "Can: 100  •  Kritik: %10  •  Silah: Zehir Bezi",
			"perk_txt": "Her oyun tarzına uyumlu dengeli başlangıç."
		},
		{
			"id": "lightning_cobra",
			"name": "ŞİMŞEK KOBRA",
			"role": "SALDIRI HIZI & KRİTİK",
			"unlock_cost": 0,
			"main_col": Color(0.22, 0.78, 1.25),
			"dark_col": Color(0.08, 0.28, 0.52),
			"hp": 80.0,
			"speed": 330.0,
			"turn": 7.6,
			"dmg_mult": 0.9,
			"atk_spd_mult": 1.35,
			"coil_mult": 1.0,
			"pickup": 120.0,
			"shields": 1,
			"crit_chance": 0.22,
			"start_weapon": "lightning_node",
			"stats_txt": "Saldırı Hızı: +%35  •  Kritik: %22  •  Can: 80",
			"perk_txt": "Çok hızlı ateş eder ve sık kritik vurur. Başlangıç: Fırtına Omuru."
		},
		{
			"id": "crimson_python",
			"name": "KIZIL PİTON",
			"role": "AĞIR HASAR & ZIRH",
			"unlock_cost": 250,
			"main_col": Color(1.15, 0.28, 0.28),
			"dark_col": Color(0.45, 0.10, 0.12),
			"hp": 140.0,
			"speed": 245.0,
			"turn": 5.4,
			"dmg_mult": 1.45,
			"atk_spd_mult": 0.9,
			"coil_mult": 1.1,
			"pickup": 100.0,
			"shields": 2,
			"crit_chance": 0.14,
			"start_weapon": "thorn_ring",
			"stats_txt": "Hasar: +%45  •  Can: 140  •  Kabuk: +2",
			"perk_txt": "Her mermi yıkıcı vurur. Başlangıç: Diken Saçılımı."
		},
		{
			"id": "void_boa",
			"name": "GÖLGE BOA",
			"role": "GİRDAP & MIKNATIS",
			"unlock_cost": 500,
			"main_col": Color(0.85, 0.35, 1.25),
			"dark_col": Color(0.32, 0.12, 0.48),
			"hp": 110.0,
			"speed": 295.0,
			"turn": 6.8,
			"dmg_mult": 1.05,
			"atk_spd_mult": 1.05,
			"coil_mult": 1.65,
			"pickup": 185.0,
			"shields": 1,
			"crit_chance": 0.15,
			"start_weapon": "venom_aura",
			"stats_txt": "Girdap Hasarı: +%65  •  Çekim: Geniş",
			"perk_txt": "Düşmanları sarıp patlatma ustası. Başlangıç: Çürüme Halesi."
		}
	]

static func get_all_cards() -> Array[Dictionary]:
	return [
		{
			"id": "venom_node",
			"short": "Zehir",
			"icon": "venom",
			"rarity": Rarity.COMMON,
			"title": "ZEHİR BEZİ",
			"desc": "En yakındaki düşmana asit tükürür.\nSeviye arttıkça hasar ve delme gücü artar.",
			"tip": "Sv.3 + Rüzgar Pulu Sv.3 ile Veba Taşkınları'na evrimleşir!",
			"max_lvl": 6
		},
		{
			"id": "thorn_ring",
			"short": "Diken",
			"icon": "thorn",
			"rarity": Rarity.COMMON,
			"title": "DİKEN SAÇILIMI",
			"desc": "Vücut boğumlarından etrafa keskin\norman dikenleri fırlatır. (+Diken Sayısı)",
			"tip": "Sv.3 + Yaşam Özü Sv.3 ile Kan Dikeni Fırtınası'na evrimleşir!",
			"max_lvl": 6
		},
		{
			"id": "swift_slither",
			"short": "Rüzgar",
			"icon": "speed",
			"rarity": Rarity.COMMON,
			"title": "RÜZGAR PULU",
			"desc": "Hareket ve dönüş hızını %15,\nXP çekim menzilini +35 px artırır.",
			"tip": "Hızlı çember çizip Girdap patlatmanı kolaylaştırır.",
			"max_lvl": 5
		},
		{
			"id": "vital_scales",
			"short": "Yaşam",
			"icon": "heal",
			"rarity": Rarity.COMMON,
			"title": "YAŞAM ÖZÜ",
			"desc": "Maksimum canı +25 artırır, 45 HP\niyileştirir ve +2 vücut boğumu ekler.",
			"tip": "Uzun gövde daha büyük Zehir Girdabı çemberi demektir.",
			"max_lvl": 6
		},
		{
			"id": "lightning_node",
			"short": "Yıldırım",
			"icon": "lightning",
			"rarity": Rarity.RARE,
			"title": "FIRTINA OMURU",
			"desc": "Düşmanlar arasında seken zincirleme\nyıldırım çakar. (+Sekme Sayısı & Hasar)",
			"tip": "Sv.3 + Kuyruk Girdabı Sv.3 ile Kıyamet Paratoneri'ne evrimleşir!",
			"max_lvl": 5
		},
		{
			"id": "coil_nova",
			"short": "Girdap",
			"icon": "coil",
			"rarity": Rarity.RARE,
			"title": "KUYRUK GİRDABI",
			"desc": "Kuyruğunla çember çizdiğinde patlayan\nzehir alanının hasarını %45 artırır.",
			"tip": "Kafanı kuyruğuna değdirdiğinde içerdeki her şeyi yok eder.",
			"max_lvl": 5
		},
		{
			"id": "amber_shield",
			"short": "Kabuk",
			"icon": "shield",
			"rarity": Rarity.RARE,
			"title": "KEHRİBAR ZIRH",
			"desc": "Çarpışma hasarını tamamen engelleyen\n+2 koruyucu kehribar kabuğu ekler.",
			"tip": "Boss ve hızlı kurt sürülerinin arasından güvenle geçmeni sağlar.",
			"max_lvl": 4
		},
		{
			"id": "soul_magnet",
			"short": "Çekim",
			"icon": "magnet",
			"rarity": Rarity.EPIC,
			"title": "KADİM ÇEKİM",
			"desc": "Haritadaki ruh kristallerini çok\nuzaktan kendine çeker ve +1 boğum verir.",
			"tip": "XP toplamak için tehlikeli bölgelere girme ihtiyacını azaltır.",
			"max_lvl": 4
		},
		{
			"id": "venom_aura",
			"short": "Hale",
			"icon": "aura",
			"rarity": Rarity.EPIC,
			"title": "ÇÜRÜME HALESİ",
			"desc": "Tüm vücut boğumlarının etrafında\ndüşmanları eriten zehirli sis yayar.",
			"tip": "Gövden uzadıkça zehirli sisin kapladığı alan devasa büyür.",
			"max_lvl": 5
		},
		{
			"id": "apex_serpent",
			"short": "Engelenk",
			"icon": "apex",
			"rarity": Rarity.LEGENDARY,
			"title": "KADİM ENGELENK",
			"desc": "Tüm silahların ateş hızını %30 artırır,\n+3 boğum ekler ve canı tamamen doldurur.",
			"tip": "Kritik vuruş şansını da kalıcı olarak +%12 artırır.",
			"max_lvl": 3
		}
	]

static func get_evolution_cards() -> Array[Dictionary]:
	return [
		{
			"id": "evo_plague",
			"short": "EVRİM:VEBA",
			"icon": "venom",
			"rarity": Rarity.EVOLUTION,
			"title": "VEBA TAŞKINLARI",
			"desc": "EVRİM: Asit tükürükleri çarptığı yerde 3 sn\nboyunca düşmanları eriten zehir gölleri açar!",
			"tip": "Gereksinim: Zehir Bezi Sv.3 + Rüzgar Pulu Sv.3",
			"req1": "venom_node",
			"req2": "swift_slither",
			"max_lvl": 1
		},
		{
			"id": "evo_storm",
			"short": "EVRİM:KIYAMET",
			"icon": "lightning",
			"rarity": Rarity.EVOLUTION,
			"title": "KIYAMET PARATONERİ",
			"desc": "EVRİM: Yıldırımlar her sekmede elektrik şok\ndalgası patlatır ve 2 kat fazla hedefe sıçrar!",
			"tip": "Gereksinim: Fırtına Omuru Sv.3 + Kuyruk Girdabı Sv.3",
			"req1": "lightning_node",
			"req2": "coil_nova",
			"max_lvl": 1
		},
		{
			"id": "evo_bloodthorn",
			"short": "EVRİM:KAN DİKENİ",
			"icon": "thorn",
			"rarity": Rarity.EVOLUTION,
			"title": "KAN DİKENİ FIRTINASI",
			"desc": "EVRİM: Dikenler düşmanları delip geçer ve\nher isabette +1.5 HP can çalar!",
			"tip": "Gereksinim: Diken Saçılımı Sv.3 + Yaşam Özü Sv.3",
			"req1": "thorn_ring",
			"req2": "vital_scales",
			"max_lvl": 1
		}
	]
