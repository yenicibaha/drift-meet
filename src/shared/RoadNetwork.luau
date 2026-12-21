--!strict
-- RoadNetwork.luau: Gercek Hazir Roblox 3D Yaris Pistleri (.rbxm) + BLUR Neon Power-Up & Sektor Sistemi!
-- 1) Istanbul Park GP (Blur Night Edition)
-- 2) Autodromo de Interlagos (3D PBR Mesh Circuit)
-- 3) The Thermal Club California (PBR Palm Circuit)
-- 4) Red Bull Ring Austria (Alpine Night Battle)
-- 5) Nurburgring GP (Porsche Arena)
-- 6) Utah Motorsports Campus (Wide Drift Arena)

local RoadNetwork = {}

export type SplineNode = {
	mapId: string,
	index: number,
	pos: Vector3,
	tangent: Vector3,
	right: Vector3,
	up: Vector3,
	halfWidth: number,
	bankRad: number,
	hasLeftKerbs: boolean,
	hasRightKerbs: boolean,
}

export type CheckpointDef = {
	index: number,
	isFinish: boolean,
	nodeIndex: number,
	pos: Vector3,
	tangent: Vector3,
	right: Vector3,
	up: Vector3,
	halfWidth: number,
}

export type JudgingZoneDef = {
	id: number,
	kind: string,
	label: string,
	startNode: number,
	endNode: number,
	side: number,
	centerPos: Vector3,
	reward: number,
}

export type DailyMapDef = {
	id: string,
	index: number,
	isPremade: boolean,
	premadeModelName: string,
	roundLabel: string,
	name: string,
	subtitle: string,
	theme: string,
	width: number,
	bankMultiplier: number,
	checkpointCount: number,
	clockTime: number,
	accentColor: Color3,
	groundColor: Color3,
	spawnPos: Vector3,
	spawnDir: Vector3,
	points: { Vector3 },
	rawZones: { { kind: string, label: string, fracStart: number, fracEnd: number, side: number } },
}

export type MagnetGuidance = {
	onRoad: boolean,
	trackId: string,
	closestPos: Vector3,
	tangent: Vector3,
	up: Vector3,
	inwardDir: Vector3,
	signedLateral: number,
	edgeRatio: number,
	halfWidth: number,
	curveTurnRate: number,
}

-- =========================================================================
-- 6 GERCEK HAZIR ROBLOX 3D PISTI (.RBXM) — BLUR ARCADE RACING EDITION
-- =========================================================================
RoadNetwork.MAPS = {
	{
		id = "IstanbulPark",
		index = 1,
		isPremade = true,
		premadeModelName = "IstanbulPark",
		roundLabel = "1. PIST • ISTANBUL",
		name = "İstanbul Park",
		subtitle = "Gece neon yarisi! Genis virajlar, yumusak aydinlatma ve neon gucler",
		theme = "blur_night",
		width = 68,
		bankMultiplier = 0.12,
		checkpointCount = 10,
		clockTime = 22.0,
		accentColor = Color3.fromRGB(0, 238, 255),
		groundColor = Color3.fromRGB(22, 26, 36),
		spawnPos = Vector3.new(1191.7, 543.5, -1564.7),
		spawnDir = Vector3.new(-1, 0, 0),
		points = {
			Vector3.new(1191.7, 542.4, -1564.7),
			Vector3.new(53.8, 521.6, -1047.3),
			Vector3.new(-897.9, 544.6, -534.8),
			Vector3.new(-1227.2, 556.4, -616.2),
			Vector3.new(-1625.5, 570.6, -695.2),
			Vector3.new(-2329.6, 557.0, -265.9),
			Vector3.new(-2494.7, 555.6, -61.4),
			Vector3.new(-2875.6, 552.5, 996.9),
			Vector3.new(-2882.2, 545.0, 1513.4),
			Vector3.new(-2396.8, 538.0, 1922.8),
			Vector3.new(-1147.5, 548.5, 1283.5),
			Vector3.new(-670.6, 522.0, 1577.0),
			Vector3.new(-550.9, 522.0, 1518.2),
			Vector3.new(1560.1, 573.1, 755.8),
			Vector3.new(1124.2, 513.9, -568.3),
			Vector3.new(1835.6, 628.9, -1347.8),
		},
		rawZones = {
			{ kind = "OZ", label = "BLUR FAN GATE 1", fracStart = 0.14, fracEnd = 0.22, side = 1 },
			{ kind = "IC", label = "TURN 8 APEX", fracStart = 0.44, fracEnd = 0.52, side = -1 },
			{ kind = "OZ", label = "BLUR SURGE ZONE", fracStart = 0.62, fracEnd = 0.72, side = 1 },
			{ kind = "IC", label = "FINAL CHICANE", fracStart = 0.84, fracEnd = 0.91, side = -1 },
			{ kind = "OZ", label = "FINISH SPRINT", fracStart = 0.93, fracEnd = 0.98, side = 1 },
		},
	},
	{
		id = "Interlagos",
		index = 2,
		isPremade = true,
		premadeModelName = "Interlagos",
		roundLabel = "2. PIST • BREZILYA",
		name = "Interlagos",
		subtitle = "Gece neon yarisi! Hizli inisler ve parlak neon kenar isiklari",
		theme = "blur_night",
		width = 66,
		bankMultiplier = 0.15,
		checkpointCount = 10,
		clockTime = 22.4,
		accentColor = Color3.fromRGB(255, 46, 128),
		groundColor = Color3.fromRGB(24, 28, 38),
		spawnPos = Vector3.new(106.0, 1987.5, 1119.6),
		spawnDir = Vector3.new(0.19, 0, 0.98).Unit,
		points = {
			Vector3.new(106.0, 1986.1, 1119.6),
			Vector3.new(188.2, 1977.2, 1556.9),
			Vector3.new(262.3, 1979.8, 1729.3),
			Vector3.new(335.1, 1997.3, 2081.3),
			Vector3.new(153.1, 2002.5, 2776.4),
			Vector3.new(-441.9, 1970.0, 3659.3),
			Vector3.new(-1234.4, 1875.3, 3060.8),
			Vector3.new(-1369.9, 1864.2, 3141.3),
			Vector3.new(-2275.0, 1847.1, 2917.6),
			Vector3.new(-2384.5, 1871.3, 1949.9),
			Vector3.new(-2130.7, 1896.8, 1029.2),
			Vector3.new(-2066.5, 1914.0, 649.7),
			Vector3.new(-1598.4, 1931.2, -231.4),
			Vector3.new(-830.9, 1955.7, -351.1),
			Vector3.new(-521.2, 1974.0, -334.1),
			Vector3.new(82.5, 1993.0, 672.9),
		},
		rawZones = {
			{ kind = "OZ", label = "SENNA S ZONE", fracStart = 0.14, fracEnd = 0.23, side = 1 },
			{ kind = "IC", label = "CURVA DO SOL", fracStart = 0.32, fracEnd = 0.39, side = -1 },
			{ kind = "OZ", label = "RETA OPOSTA SURGE", fracStart = 0.50, fracEnd = 0.60, side = 1 },
			{ kind = "IC", label = "JUNCAO CLIP", fracStart = 0.72, fracEnd = 0.79, side = -1 },
			{ kind = "OZ", label = "SUBIDA DOS BOXES", fracStart = 0.86, fracEnd = 0.95, side = 1 },
		},
	},
	{
		id = "TheThermalClub",
		index = 3,
		isPremade = true,
		premadeModelName = "TheThermalClub",
		roundLabel = "3. PIST • KALIFORNIYA",
		name = "The Thermal Club",
		subtitle = "Palmiyeli gece neon pisti! Drift icin super kolay genis virajlar",
		theme = "blur_night",
		width = 64,
		bankMultiplier = 0.12,
		checkpointCount = 10,
		clockTime = 21.8,
		accentColor = Color3.fromRGB(255, 168, 28),
		groundColor = Color3.fromRGB(30, 34, 42),
		spawnPos = Vector3.new(-1747.2, 3.2, -535.9),
		spawnDir = Vector3.new(-0.36, 0, 0.93).Unit,
		points = {
			Vector3.new(-1747.2, 2.0, -535.9),
			Vector3.new(-1865.8, 2.0, -243.8),
			Vector3.new(-2063.1, 2.0, 645.5),
			Vector3.new(-1966.6, 2.0, 1434.7),
			Vector3.new(-1288.1, 2.0, 1109.2),
			Vector3.new(-763.1, 2.0, 1198.1),
			Vector3.new(-531.4, 2.0, 1142.0),
			Vector3.new(-211.9, 2.0, 1230.6),
			Vector3.new(339.2, 2.0, 1244.2),
			Vector3.new(854.7, 2.0, 938.5),
			Vector3.new(856.1, 2.0, 37.2),
			Vector3.new(606.3, 2.0, -524.5),
			Vector3.new(-2.9, 2.0, -332.9),
			Vector3.new(-739.8, 2.0, -334.2),
			Vector3.new(-794.9, 2.0, -0.3),
			Vector3.new(-1364.9, 2.0, -168.3),
		},
		rawZones = {
			{ kind = "OZ", label = "PALM SWEEP 1", fracStart = 0.14, fracEnd = 0.22, side = 1 },
			{ kind = "IC", label = "DESERT HAIRPIN", fracStart = 0.34, fracEnd = 0.41, side = -1 },
			{ kind = "OZ", label = "THERMAL STRAIGHT", fracStart = 0.54, fracEnd = 0.64, side = 1 },
			{ kind = "IC", label = "CLUBHOUSE CLIP", fracStart = 0.74, fracEnd = 0.80, side = -1 },
			{ kind = "OZ", label = "FINAL DRIFT BANK", fracStart = 0.87, fracEnd = 0.95, side = 1 },
		},
	},
	{
		id = "RedBullRing",
		index = 4,
		isPremade = true,
		premadeModelName = "RedBullRing",
		roundLabel = "4. PIST • AVUSTURYA",
		name = "Red Bull Ring",
		subtitle = "Daglar arasinda gece neon pisti! Hizli ve cok keyifli virajlar",
		theme = "blur_night",
		width = 64,
		bankMultiplier = 0.14,
		checkpointCount = 10,
		clockTime = 22.6,
		accentColor = Color3.fromRGB(56, 255, 168),
		groundColor = Color3.fromRGB(22, 32, 30),
		spawnPos = Vector3.new(-328.8, 74.8, -1198.9),
		spawnDir = Vector3.new(1, 0, 0),
		points = {
			Vector3.new(-328.8, 73.3, -1198.9),
			Vector3.new(287.3, 73.3, -1156.5),
			Vector3.new(867.7, 117.3, -1387.5),
			Vector3.new(1173.3, 122.1, -711.7),
			Vector3.new(1300.4, 122.1, -405.0),
			Vector3.new(1566.2, 228.3, 2656.0),
			Vector3.new(771.3, 251.4, 2413.0),
			Vector3.new(301.0, 228.0, 2064.8),
			Vector3.new(-1305.1, 122.4, 681.0),
			Vector3.new(-1210.0, 70.8, -1014.9),
			Vector3.new(-828.6, 70.3, -1088.6),
		},
		rawZones = {
			{ kind = "OZ", label = "CASTROL EDGE", fracStart = 0.16, fracEnd = 0.25, side = 1 },
			{ kind = "IC", label = "REMUS HAIRPIN", fracStart = 0.38, fracEnd = 0.45, side = -1 },
			{ kind = "OZ", label = "SCHLOSSGOLD DRIFT", fracStart = 0.56, fracEnd = 0.66, side = 1 },
			{ kind = "IC", label = "RINDT CURVE", fracStart = 0.76, fracEnd = 0.83, side = -1 },
			{ kind = "OZ", label = "FINISH WALL", fracStart = 0.88, fracEnd = 0.96, side = 1 },
		},
	},
	{
		id = "NurburgringGP",
		index = 5,
		isPremade = true,
		premadeModelName = "NurburgringGP",
		roundLabel = "5. PIST • ALMANYA",
		name = "Nürburgring GP",
		subtitle = "Efsanevi gece neon yarisi! Genis duzlukler ve bol drift viraji",
		theme = "blur_night",
		width = 66,
		bankMultiplier = 0.14,
		checkpointCount = 10,
		clockTime = 23.0,
		accentColor = Color3.fromRGB(168, 86, 255),
		groundColor = Color3.fromRGB(20, 22, 32),
		spawnPos = Vector3.new(-1918.4, -302.5, 102.8),
		spawnDir = Vector3.new(0.16, 0, 0.99).Unit,
		points = {
			Vector3.new(-1918.4, -304.7, 102.8),
			Vector3.new(-1251.3, -228.7, 133.9),
			Vector3.new(-546.1, -221.2, 68.3),
			Vector3.new(-299.9, -224.8, 48.3),
			Vector3.new(280.3, -236.4, -116.1),
			Vector3.new(1872.7, -260.5, -311.0),
			Vector3.new(1842.3, -281.0, -956.2),
			Vector3.new(175.2, -234.7, -1498.9),
			Vector3.new(-499.8, -236.8, -1253.4),
			Vector3.new(-864.4, -217.1, -532.3),
			Vector3.new(-1695.3, -280.7, -1326.6),
			Vector3.new(-1872.5, -280.3, -1730.3),
			Vector3.new(-3678.9, -175.7, -519.8),
			Vector3.new(-3806.9, -242.2, 837.6),
		},
		rawZones = {
			{ kind = "OZ", label = "MERCEDES ARENA", fracStart = 0.14, fracEnd = 0.24, side = 1 },
			{ kind = "IC", label = "DUNLOP KEHRE", fracStart = 0.36, fracEnd = 0.44, side = -1 },
			{ kind = "OZ", label = "SCHUMACHER S", fracStart = 0.54, fracEnd = 0.64, side = 1 },
			{ kind = "IC", label = "NGK CHICANE", fracStart = 0.75, fracEnd = 0.82, side = -1 },
			{ kind = "OZ", label = "COCA-COLA CURVE", fracStart = 0.88, fracEnd = 0.96, side = 1 },
		},
	},
	{
		id = "UtahMotorsports",
		index = 6,
		isPremade = true,
		premadeModelName = "UtahMotorsports",
		roundLabel = "6. PIST • AMERIKA",
		name = "Utah Motorsports",
		subtitle = "Gece neon acik pisti! Yeni baslayanlar icin en kolay drift alani",
		theme = "blur_night",
		width = 68,
		bankMultiplier = 0.12,
		checkpointCount = 10,
		clockTime = 22.2,
		accentColor = Color3.fromRGB(0, 212, 255),
		groundColor = Color3.fromRGB(34, 30, 32),
		spawnPos = Vector3.new(-2228.1, 3.2, 1081.9),
		spawnDir = Vector3.new(0.03, 0, -1.0).Unit,
		points = {
			Vector3.new(-2228.1, 1.5, 1081.9),
			Vector3.new(-2197.6, 1.5, -164.4),
			Vector3.new(-2088.7, 1.4, -647.1),
			Vector3.new(-1131.1, 1.4, -1197.2),
			Vector3.new(-639.6, 1.5, -358.3),
			Vector3.new(68.0, 1.4, -1181.1),
			Vector3.new(111.5, 1.4, -975.2),
			Vector3.new(1190.7, 1.4, -697.0),
			Vector3.new(2030.4, 1.4, -128.4),
			Vector3.new(1312.5, 1.4, 699.4),
			Vector3.new(1258.8, 1.4, 1124.3),
			Vector3.new(190.4, 1.4, 1180.7),
			Vector3.new(-247.2, 1.5, 1283.3),
			Vector3.new(-683.2, 1.5, 1500.2),
			Vector3.new(-1275.6, 14.4, 1630.8),
			Vector3.new(-1820.3, 1.4, 568.0),
		},
		rawZones = {
			{ kind = "OZ", label = "UTAH FAST SWEEP", fracStart = 0.14, fracEnd = 0.24, side = 1 },
			{ kind = "IC", label = "INFIELD APEX", fracStart = 0.36, fracEnd = 0.43, side = -1 },
			{ kind = "OZ", label = "EAST OUTER ZONE", fracStart = 0.54, fracEnd = 0.64, side = 1 },
			{ kind = "IC", label = "ATTITUDE CREST", fracStart = 0.75, fracEnd = 0.82, side = -1 },
			{ kind = "OZ", label = "MAIN STRAIGHT", fracStart = 0.88, fracEnd = 0.96, side = 1 },
		},
	},
	{
		id = "CircuitoDeJerez",
		index = 7,
		isPremade = true,
		premadeModelName = "CircuitoDeJerez",
		roundLabel = "7. PIST • ISPANYA",
		name = "Circuito de Jerez",
		subtitle = "Internetten eklenen gercek GP drift pisti! Keskin firketeler ve akici neon seritler",
		theme = "blur_night",
		width = 64,
		bankMultiplier = 0.14,
		checkpointCount = 10,
		clockTime = 22.8,
		accentColor = Color3.fromRGB(255, 78, 168),
		groundColor = Color3.fromRGB(26, 22, 34),
		spawnPos = Vector3.new(-1061.8, 934.6, 9614.2),
		spawnDir = Vector3.new(-0.998, 0, -0.058).Unit,
		points = {
			Vector3.new(-1061.8, 933.0, 9614.2),
			Vector3.new(-1694.4, 923.8, 9577.6),
			Vector3.new(-2671.9, 928.5, 9523.3),
			Vector3.new(-3477.0, 920.5, 9608.6),
			Vector3.new(-4202.6, 1070.1, 8433.7),
			Vector3.new(-3842.3, 1073.2, 8390.8),
			Vector3.new(-2610.5, 1206.0, 7361.2),
			Vector3.new(-2055.9, 1268.3, 6918.7),
			Vector3.new(-1562.3, 1200.3, 7417.1),
			Vector3.new(-1199.8, 1086.1, 8258.2),
			Vector3.new(-695.8, 998.3, 8980.1),
			Vector3.new(277.5, 1021.3, 8926.3),
			Vector3.new(84.9, 924.4, 9684.6),
			Vector3.new(-492.0, 912.9, 9695.8),
		},
		rawZones = {
			{ kind = "OZ", label = "EXPO 92 SWEEP", fracStart = 0.14, fracEnd = 0.22, side = 1 },
			{ kind = "IC", label = "DRY SACK HAIRPIN", fracStart = 0.34, fracEnd = 0.42, side = -1 },
			{ kind = "OZ", label = "SITO PONS DRIFT", fracStart = 0.54, fracEnd = 0.64, side = 1 },
			{ kind = "IC", label = "CURVA FERRARI", fracStart = 0.74, fracEnd = 0.82, side = -1 },
			{ kind = "OZ", label = "LORENZO FINAL", fracStart = 0.88, fracEnd = 0.96, side = 1 },
		},
	},
	{
		id = "SuzukaCircuit",
		index = 8,
		isPremade = true,
		premadeModelName = "SuzukaCircuit",
		roundLabel = "8. PIST • JAPONYA",
		name = "Suzuka Circuit",
		subtitle = "Efsanevi Japon gece neon pisti! S virajlari, 130R ve dev koprulu parkur",
		theme = "blur_night",
		width = 66,
		bankMultiplier = 0.15,
		checkpointCount = 10,
		clockTime = 23.0,
		accentColor = Color3.fromRGB(0, 245, 212),
		groundColor = Color3.fromRGB(18, 24, 34),
		spawnPos = Vector3.new(-1835.8, 32.6, 158.9),
		spawnDir = Vector3.new(0.998, 0, -0.052).Unit,
		points = {
			Vector3.new(-1835.8, 31.0, 158.9),
			Vector3.new(-925.4, 7.2, 111.2),
			Vector3.new(-282.8, -68.5, 263.6),
			Vector3.new(-674.6, -66.0, 714.1),
			Vector3.new(-1809.8, -32.6, 830.0),
			Vector3.new(-2741.5, 0.5, 647.5),
			Vector3.new(-3630.4, -23.9, 672.7),
			Vector3.new(-3946.4, -41.5, 1790.4),
			Vector3.new(-4352.5, -8.3, 2149.5),
			Vector3.new(-5513.7, 19.6, 2359.5),
			Vector3.new(-6787.3, -10.1, 3224.8),
			Vector3.new(-7779.0, 22.0, 3177.6),
			Vector3.new(-5609.3, 10.5, 1839.4),
			Vector3.new(-4190.3, 4.0, 630.9),
			Vector3.new(-3413.1, 67.0, 209.6),
			Vector3.new(-2548.1, 48.6, 78.1),
		},
		rawZones = {
			{ kind = "OZ", label = "SUZUKA ESSES", fracStart = 0.14, fracEnd = 0.24, side = 1 },
			{ kind = "IC", label = "DEGNER APEX", fracStart = 0.34, fracEnd = 0.42, side = -1 },
			{ kind = "OZ", label = "HAIRPIN DRIFT", fracStart = 0.48, fracEnd = 0.56, side = 1 },
			{ kind = "IC", label = "SPOON CURVE", fracStart = 0.66, fracEnd = 0.75, side = -1 },
			{ kind = "OZ", label = "130R SURGE", fracStart = 0.84, fracEnd = 0.94, side = 1 },
		},
	},
	{
		id = "EbisuDriftArena",
		index = 9,
		isPremade = true,
		premadeModelName = "EbisuDriftArena",
		roundLabel = "9. PIST • DRIFT PARK",
		name = "Ebisu Drift Park",
		subtitle = "Ozel genis drift pisti! 84m asfalt, keskin virajlar ve guclu neon bariyerler",
		theme = "blur_night",
		width = 84,
		bankMultiplier = 0.16,
		checkpointCount = 10,
		clockTime = 22.8,
		accentColor = Color3.fromRGB(0, 238, 255),
		groundColor = Color3.fromRGB(18, 22, 26),
		spawnPos = Vector3.new(0.0, 3.6, -420.0),
		spawnDir = Vector3.new(1.0, 0, -0.014).Unit,
		points = {
			Vector3.new(0.0, 2.0, -420.0),
			Vector3.new(260.0, 2.0, -420.0),
			Vector3.new(520.0, 2.0, -340.0),
			Vector3.new(600.0, 2.0, -80.0),
			Vector3.new(460.0, 2.0, 140.0),
			Vector3.new(180.0, 2.0, 100.0),
			Vector3.new(-20.0, 2.0, 240.0),
			Vector3.new(160.0, 2.0, 440.0),
			Vector3.new(40.0, 2.0, 620.0),
			Vector3.new(-280.0, 2.0, 560.0),
			Vector3.new(-480.0, 2.0, 320.0),
			Vector3.new(-560.0, 2.0, -40.0),
			Vector3.new(-440.0, 2.0, -320.0),
			Vector3.new(-240.0, 2.0, -420.0),
		},
		rawZones = {
			{ kind = "OZ", label = "MINAMI ENTRY", fracStart = 0.10, fracEnd = 0.20, side = 1 },
			{ kind = "IC", label = "WIDE SWEEPER", fracStart = 0.28, fracEnd = 0.36, side = -1 },
			{ kind = "OZ", label = "SWITCHBACK 1", fracStart = 0.44, fracEnd = 0.54, side = 1 },
			{ kind = "IC", label = "HAIRPIN CLIP", fracStart = 0.64, fracEnd = 0.72, side = -1 },
			{ kind = "OZ", label = "WALL TAP EXIT", fracStart = 0.84, fracEnd = 0.94, side = 1 },
		},
	},
	{
		id = "TougeDriftPass",
		index = 10,
		isPremade = true,
		premadeModelName = "TougeDriftPass",
		roundLabel = "10. PIST • TOUGE DRIFT",
		name = "Midnight Touge Drift",
		subtitle = "Dag gecidi drift parkuru! Arka arkaya S virajlari ve parlak bariyer neonlari",
		theme = "blur_night",
		width = 76,
		bankMultiplier = 0.18,
		checkpointCount = 10,
		clockTime = 23.2,
		accentColor = Color3.fromRGB(255, 168, 28),
		groundColor = Color3.fromRGB(16, 20, 24),
		spawnPos = Vector3.new(0.0, 21.6, -520.0),
		spawnDir = Vector3.new(1.0, 0, 0.001).Unit,
		points = {
			Vector3.new(0.0, 20.0, -520.0),
			Vector3.new(340.0, 20.0, -500.0),
			Vector3.new(580.0, 26.0, -310.0),
			Vector3.new(470.0, 34.0, -80.0),
			Vector3.new(180.0, 38.0, -10.0),
			Vector3.new(320.0, 44.0, 240.0),
			Vector3.new(600.0, 46.0, 380.0),
			Vector3.new(520.0, 38.0, 640.0),
			Vector3.new(160.0, 30.0, 690.0),
			Vector3.new(-160.0, 24.0, 510.0),
			Vector3.new(-460.0, 22.0, 600.0),
			Vector3.new(-640.0, 26.0, 360.0),
			Vector3.new(-480.0, 28.0, 80.0),
			Vector3.new(-220.0, 26.0, -60.0),
			Vector3.new(-420.0, 22.0, -320.0),
			Vector3.new(-280.0, 20.0, -510.0),
		},
		rawZones = {
			{ kind = "OZ", label = "SUMMIT SWEEP", fracStart = 0.10, fracEnd = 0.20, side = 1 },
			{ kind = "IC", label = "TOUGE HAIRPIN", fracStart = 0.28, fracEnd = 0.36, side = -1 },
			{ kind = "OZ", label = "CLIFFSIDE LINK", fracStart = 0.48, fracEnd = 0.58, side = 1 },
			{ kind = "IC", label = "DESCENT APEX", fracStart = 0.68, fracEnd = 0.78, side = -1 },
			{ kind = "OZ", label = "FINAL DRIFT RUN", fracStart = 0.86, fracEnd = 0.95, side = 1 },
		},
	},
} :: { DailyMapDef }

RoadNetwork.MAPS_BY_ID = {} :: { [string]: DailyMapDef }
for _, m in ipairs(RoadNetwork.MAPS) do
	RoadNetwork.MAPS_BY_ID[m.id] = m
end

RoadNetwork.Tracks = {} :: { [string]: { SplineNode } }
RoadNetwork.Checkpoints = {} :: { [string]: { CheckpointDef } }
RoadNetwork.JudgingZones = {} :: { [string]: { JudgingZoneDef } }

local activeMapId = RoadNetwork.MAPS[1].id

local function catmullRom(p0: Vector3, p1: Vector3, p2: Vector3, p3: Vector3, t: number): Vector3
	local t2 = t * t
	local t3 = t2 * t
	return (
		(p1 * 2)
		+ (-p0 + p2) * t
		+ (p0 * 2 - p1 * 5 + p2 * 4 - p3) * t2
		+ (-p0 + p1 * 3 - p2 * 3 + p3) * t3
	) * 0.5
end

local function ensureMapBuilt(mapId: string)
	if RoadNetwork.Tracks[mapId] then
		return
	end
	local spec = RoadNetwork.MAPS_BY_ID[mapId] or RoadNetwork.MAPS[1]
	local pts = spec.points
	local n = #pts
	local subdivs = 14
	local rawPositions: { Vector3 } = {}

	for i = 1, n do
		local p0 = pts[((i - 2) % n) + 1]
		local p1 = pts[i]
		local p2 = pts[(i % n) + 1]
		local p3 = pts[((i + 1) % n) + 1]
		for s = 0, subdivs - 1 do
			local t = s / subdivs
			table.insert(rawPositions, catmullRom(p0, p1, p2, p3, t))
		end
	end

	local total = #rawPositions
	local nodes: { SplineNode } = {}
	local halfW = spec.width * 0.5

	for i = 1, total do
		local prevPos = rawPositions[((i - 2) % total) + 1]
		local curPos = rawPositions[i]
		local nextPos = rawPositions[(i % total) + 1]
		local next2Pos = rawPositions[((i + 1) % total) + 1]

		local chord = nextPos - prevPos
		local tangent = (chord.Magnitude > 1e-4) and chord.Unit or spec.spawnDir

		local t1Flat = Vector3.new((curPos - prevPos).X, 0, (curPos - prevPos).Z)
		local t2Flat = Vector3.new((next2Pos - curPos).X, 0, (next2Pos - curPos).Z)
		local crossY = 0
		local bankRad = 0
		if t1Flat.Magnitude > 0.1 and t2Flat.Magnitude > 0.1 then
			crossY = t1Flat.Unit:Cross(t2Flat.Unit).Y
			bankRad = math.clamp(crossY * spec.bankMultiplier, -0.15, 0.15)
		end

		local worldUp = Vector3.new(0, 1, 0)
		local flatRight = tangent:Cross(worldUp)
		if flatRight.Magnitude < 1e-4 then
			flatRight = Vector3.new(0, 0, -1)
		else
			flatRight = flatRight.Unit
		end
		local baseUp = flatRight:Cross(tangent).Unit

		local cb = math.cos(bankRad)
		local sb = math.sin(bankRad)
		local right = (flatRight * cb + baseUp * sb).Unit
		local up = (right:Cross(tangent)).Unit

		table.insert(nodes, {
			mapId = spec.id,
			index = i,
			pos = curPos,
			tangent = tangent,
			right = right,
			up = up,
			halfWidth = halfW,
			bankRad = bankRad,
			hasLeftKerbs = (crossY > 0.032),
			hasRightKerbs = (crossY < -0.032),
		})
	end

	RoadNetwork.Tracks[spec.id] = nodes

	local cps: { CheckpointDef } = {}
	local cpCount = spec.checkpointCount
	for c = 1, cpCount do
		local nodeIdx = (c == cpCount) and 1 or ((math.floor((c / cpCount) * total) % total) + 1)
		local nd = nodes[nodeIdx]
		table.insert(cps, {
			index = c,
			isFinish = (c == cpCount),
			nodeIndex = nodeIdx,
			pos = (c == cpCount) and spec.spawnPos or nd.pos,
			tangent = (c == cpCount) and spec.spawnDir or nd.tangent,
			right = nd.right,
			up = nd.up,
			halfWidth = nd.halfWidth,
		})
	end
	RoadNetwork.Checkpoints[spec.id] = cps

	local jZones: { JudgingZoneDef } = {}
	for zid, rz in ipairs(spec.rawZones) do
		local sNode = math.clamp(math.floor(rz.fracStart * total), 1, total)
		local eNode = math.clamp(math.floor(rz.fracEnd * total), sNode + 1, total)
		local midIdx = math.clamp(math.floor((sNode + eNode) * 0.5), 1, total)
		local midN = nodes[midIdx]
		local center = midN.pos + midN.right * (rz.side * (midN.halfWidth * 0.5))
		table.insert(jZones, {
			id = zid,
			kind = rz.kind,
			label = rz.label,
			startNode = sNode,
			endNode = eNode,
			side = rz.side,
			centerPos = center,
			reward = (rz.kind == "OZ") and 480 or 360,
		})
	end
	RoadNetwork.JudgingZones[spec.id] = jZones
end

for _, m in ipairs(RoadNetwork.MAPS) do
	ensureMapBuilt(m.id)
end

function RoadNetwork.getDayKey(utcTime: number?): number
	return math.floor((utcTime or os.time()) / 86400)
end

function RoadNetwork.getDailyMapDef(utcTime: number?): DailyMapDef
	return RoadNetwork.MAPS[1]
end

function RoadNetwork.getSecondsUntilNextMap(utcTime: number?): number
	local now = utcTime or os.time()
	return 86400 - (now % 86400)
end

function RoadNetwork.setActiveMapId(mapId: string)
	if RoadNetwork.MAPS_BY_ID[mapId] then
		activeMapId = mapId
	end
end

function RoadNetwork.getActiveMapDef(): DailyMapDef
	local wsAttr = nil
	pcall(function()
		wsAttr = workspace:GetAttribute("ActiveMapId")
	end)
	if type(wsAttr) == "string" and RoadNetwork.MAPS_BY_ID[wsAttr] then
		activeMapId = wsAttr
	end
	return RoadNetwork.MAPS_BY_ID[activeMapId] or RoadNetwork.MAPS[1]
end

function RoadNetwork.getActiveNodes(): { SplineNode }
	local def = RoadNetwork.getActiveMapDef()
	ensureMapBuilt(def.id)
	return RoadNetwork.Tracks[def.id]
end

function RoadNetwork.getActiveCheckpoints(): { CheckpointDef }
	local def = RoadNetwork.getActiveMapDef()
	ensureMapBuilt(def.id)
	return RoadNetwork.Checkpoints[def.id]
end

function RoadNetwork.getActiveJudgingZones(): { JudgingZoneDef }
	local def = RoadNetwork.getActiveMapDef()
	ensureMapBuilt(def.id)
	return RoadNetwork.JudgingZones[def.id]
end

function RoadNetwork.getTrackSpawnCFrame(slotIndex: number?): CFrame
	local def = RoadNetwork.getActiveMapDef()
	local fwd = Vector3.new(def.spawnDir.X, 0, def.spawnDir.Z)
	if fwd.Magnitude < 0.05 then
		fwd = Vector3.new(-1, 0, 0)
	else
		fwd = fwd.Unit
	end
	local right = fwd:Cross(Vector3.new(0, 1, 0)).Unit
	-- Cok oyunculu icin 24 aralikli 2x12 F1/Blur baslangic gridi (araclar ust uste binmez!)
	local slot = ((math.max(1, slotIndex or 1) - 1) % 24) + 1
	local lateralOffset = math.min(9.5, math.max(7.5, (def.width or 64) * 0.15))
	local lateral = ((slot % 2 == 1) and -1 or 1) * lateralOffset
	local backDist = math.floor((slot - 1) / 2) * 19
	local baseCF = CFrame.fromMatrix(def.spawnPos, right, Vector3.new(0, 1, 0), -fwd)
	return baseCF * CFrame.new(lateral, 2.4, backDist)
end

function RoadNetwork.getMinDistanceToRoad(worldPos: Vector3, mapIdOverride: string?): number
	local nodes = mapIdOverride and RoadNetwork.Tracks[mapIdOverride] or RoadNetwork.getActiveNodes()
	local bestDist = 1e9
	for _, node in ipairs(nodes) do
		local dx = worldPos.X - node.pos.X
		local dz = worldPos.Z - node.pos.Z
		local d = math.sqrt(dx * dx + dz * dz) - node.halfWidth
		if d < bestDist then
			bestDist = d
		end
	end
	return bestDist
end

function RoadNetwork.getTrackWaypoints(mapIdOverride: string?, step: number?, heightOffset: number?): { Vector3 }
	local nodes = mapIdOverride and RoadNetwork.Tracks[mapIdOverride] or RoadNetwork.getActiveNodes()
	local st = math.max(1, step or 2)
	local h = heightOffset or 1.4
	local pts = {}
	for i = 1, #nodes, st do
		local nd = nodes[i]
		table.insert(pts, nd.pos + nd.up * h)
	end
	return pts
end

function RoadNetwork.getMagnetGuidance(worldPos: Vector3, velocityDir: Vector3?): MagnetGuidance
	local nodes = RoadNetwork.getActiveNodes()
	local bestNode = nodes[1]
	local bestDistSq = 1e18

	for _, node in ipairs(nodes) do
		local dx = worldPos.X - node.pos.X
		local dz = worldPos.Z - node.pos.Z
		local dy = (worldPos.Y - node.pos.Y) * 1.6
		local dSq = dx * dx + dz * dz + dy * dy
		if dSq < bestDistSq then
			bestDistSq = dSq
			bestNode = node
		end
	end

	local rel = worldPos - bestNode.pos
	local tan = bestNode.tangent
	if velocityDir and velocityDir.Magnitude > 0.1 then
		if velocityDir:Dot(tan) < 0 then
			tan = -tan
		end
	end

	local right = tan:Cross(bestNode.up)
	if right.Magnitude < 1e-4 then
		right = bestNode.right
	else
		right = right.Unit
	end

	local signedLat = rel:Dot(right)
	local absLat = math.abs(signedLat)
	local onRoad = (absLat <= bestNode.halfWidth + 24) and (math.abs(worldPos.Y - bestNode.pos.Y) <= 32)
	local edgeRatio = absLat / math.max(1, bestNode.halfWidth)
	local inwardDir = (signedLat >= 0) and (-right) or right

	local total = #nodes
	local nextNode = nodes[((bestNode.index + 3) % total) + 1]
	local turnCross = bestNode.tangent:Cross(nextNode.tangent)
	local curveTurnRate = turnCross:Dot(bestNode.up)

	return {
		onRoad = onRoad,
		trackId = bestNode.mapId,
		closestPos = bestNode.pos + tan * rel:Dot(tan),
		tangent = tan,
		up = bestNode.up,
		inwardDir = inwardDir,
		signedLateral = signedLat,
		edgeRatio = edgeRatio,
		halfWidth = bestNode.halfWidth,
		curveTurnRate = curveTurnRate,
	}
end

return RoadNetwork
