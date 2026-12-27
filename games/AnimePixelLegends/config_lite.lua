-- ====================================================================
-- KOYOX | ANIME PIXEL LEGENDS v10.0 — CLEAN 2-MODE AUTOPILOT
-- * หน้าหลักคลีน 2 โหมด: [ฟาร์มเพชร (5M->100K Limited)] vs [ฟาร์มของบอส]
-- * สุ่มเพชรวนอัตโนมัติ: สะสมถึง 5,000,000 -> สุ่มตู้ Limited ล่าสุดจนเหลือ 100,000 -> ฟาร์มต่อ!
-- * Auto-Scale ตามพลัง: <300K หยิบ Shared Gear กิลด์+อัปของ | >=300K เก็บเพชร 100%!
-- * กิลด์ครบชุด: กด THANK YOU + เคลมเควส/Pass + บูส Luck วันละ 1 (150K) | ห้ามใช้ Guild Tokens!
-- * Pixelmas ออโต้ทุกเควส + เล่นบิงโกอัตโนมัติ | ห้ามใช้ Frost Shards!
-- ====================================================================
getgenv().KOYOX_APL_CONFIG = {
	FORCE_CONFIG = false, -- false = จำค่าจาก UI ตลอด | true = บังคับเขียนทับด้วยค่าด้านล่างทันที
	HUD = true, -- แสดง KoYoX Compact Dashboard (<25KB)
	START_DELAY = 10, -- รอเกมโหลดก่อนรัน (วินาที — กันหลายจอชนกัน)

	-- ===== โหมดหลัก (ปรับสลับได้ 1 คลิกในหน้าหลัก UI) =====
	FARM_MODE = "gems", -- "gems" (ฟาร์มเพชรสูงสุด Gun Devil + สุ่ม 5M->100K) | "drops" (ฟาร์มของบอส Krampus/Raid)
	AUTO_BEST_GEMS = true, -- จับคู่กับ FARM_MODE = "gems"
	WEAK_POWER_THRESHOLD = 300000, -- PWR < 300K = ไอดีปั้น (หยิบ Shared Gear กิลด์ + อัปเกียร์/เลเวล) | >= 300K = เก็บเพชรล้วน!

	-- ===== สุ่มเพชรวน 5M -> 100K (ตู้ Limited ล่าสุด, 0% คัตซีน) =====
	SUMMON_CYCLE_5M = true, -- สะสมถึง 5M -> สุ่มตู้ Limited ล่าสุดจนเหลือ 100K -> วนฟาร์มใหม่!
	SUMMON_START_GEMS = 5000000,
	SUMMON_STOP_GEMS = 100000,
	SUMMON_CYCLE_BANNER = "limited", -- "limited" (ตู้ Limited ล่าสุด) | "standard"
	FREE_PULL = true, -- กดสุ่มฟรี 10x อัตโนมัติทุกวัน
	SUMMON = false, -- สุ่มตู้ธรรมดาทันที (ปิดไว้เพื่อให้ใช้รอบ 5M->100K แทน)
	PITY_STOP_4999 = true,

	-- ===== กิลด์ & อีเวนต์ Pixelmas (ไม่ใช้ Guild Tokens / ไม่ใช้ Frost Shards!) =====
	GUILD_BOARD = true, -- กิลด์บอร์ด + เช็กอิน + หีบกิลด์
	GUILD_BOSS = true, -- ตีบอสกิลด์ออโต้ (จัดทีม AI ดาเมจสูงสุด)
	GUILD_THANK = true, -- กด THANK YOU ใน Guild Log ทุกครั้งที่มีคนบูส!
	GUILD_QUESTS = true, -- เคลมเควสกิลด์ / Pass / Milestones อัตโนมัติ (ห้ามใช้ Guild Tokens!)
	GUILD_BOOST_DAILY = true, -- กด Luck Boost รอบ 00:00 (เที่ยงคืน) & 12:00 (เที่ยงวัน) เวลาไทย (150K/รอบ)
	GUILD_BOOST_MIN_GEMS = 500000, -- กดบูสเฉพาะเมื่อเพชร >= 500K
	GUILD_SHARED_GEAR = true, -- หยิบ Shared Gear กิลด์อัตโนมัติ (เฉพาะไอดีที่ PWR < 300K เท่านั้น!)
	WEAK_EXCHANGE_BUY = false, -- ปิดซื้อตลาด Exchange (เก็บเพชร 100%)
	WEAK_MYTHIC_CRAFT = true, -- คราฟต์ตัว Mythic ฟรีด้วย Mythic Tokens ใน Blacksmith เฉพาะไอดี < 300K!
	PIXELMAS_FREE = true, -- รับเควส + ของขวัญฟรี Pixelmas (0 Frost Shards!)
	PIXELMAS_BINGO = true, -- เล่นบิงโก Pixelmas อัตโนมัติ (0 Frost Shards!)

	-- ===== ทีม AI & เกียร์ & บอส =====
	AUTO_TEAM = true,
	TEAM_COMP = "auto", -- "auto" (AI คำนวณจัดทีมอิสระ!) | "4dps" | "3dps_1sup" | "2dps_2sup" | "2dps_1tank_1sup"
	TEAM_FOCUS = "dps",
	TEAM_COMBOS = true,
	AUTO_GEAR = true, -- Cap-Aware Gear AI
	UPGRADE_GEAR = false, -- ปิดตีบวกเกียร์ (เก็บเพชร 100%)
	LIMIT_BREAK_GEAR = false, -- ปิด Limit Break เกียร์ (เก็บเพชร 100%)
	REFORGE_GEAR = true, -- สุ่มเกรด Mythic/Secret -> เกรด A
	SALVAGE_JUNK = true, -- ย่อยเฉพาะตอนกระเป๋าเต็ม (>=95/100) เก็บ Leg S / Mythic ALL / Secret ALL
	WORLD_BOSS = true,
	SECRET_BOSS = true, -- ตี Secret Boss อัตโนมัติทันทีที่เกิด
	RAID = true,
	RAID_BOSS = "gun", -- ใช้เมื่อสลับไปโหมด "drops" (หรือเลือกหลายบอสได้ในแท็บขั้นสูง)
	PREFER_KRAMPUS = false,
	ELEM_RUSH = false,
	BOSS_RUSH = false,
	STORY = false,

	-- ===== รายวัน / สัตว์เลี้ยง / ประมูล / อัปสกิล =====
	AUTO_SKILL = true, -- อัป Skill Tree อัตโนมัติเมื่อได้แต้ม!
	AUTO_BOND = true,
	AUTO_PET = true,
	SPECIAL_EGGS = false, -- ปิดไว้กันฟักไข่เทรด
	RAMEN = true,
	RAMEN_FOCUS = "gems",
	CLAIMS = true,
	CLAIM_EXTRA = true,
	BAGS = true,
	DUPES = true,
	AWAKEN = true,
	LEVEL_TEAM = false, -- ไอดี <300K จะกินม้วน XP อัตโนมัติอยู่แล้ว
	CRESTS = true,
	AUTO_ARENA = false,
	CODES = true,
	AUCTION_MAIL = true, -- รับจดหมายประมูล (ของที่ชนะ/เพชรคืน) + Exchange Collect อัตโนมัติ
	AUCTION_BID = false,
	AUTO_TRADE = false,
	RAID_STUCK_SEC = 90,

	-- ===== ประหยัดเครื่อง / หลายจอ =====
	PERF = {
		NO_3D = true,
		HIDE_GUI = false, -- true = จอดำซ่อน RollBrawl ลด CPU 40-60%
		LOW_GFX = true,
		FPS_CAP = 15, -- ล็อกถาวร 15 FPS
	},
	ANTI_AFK = true,
	AUTO_REJOIN = false, -- ปิดไว้ไม่ให้ชนกับ Storm Manager Rejoin!
	MANAGER_STATUS = true,
	DISCORD_WEBHOOK = "",
	ALERT_RARE_DROPS = true,
	ALERT_HOURLY_FARM = true,
}

loadfile("KoYoX/AnimePixelLegends/loader.lua")()
