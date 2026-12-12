# PM.md — ระบบ PM เครื่องจักร (System 3)
> ไฟล์นี้บันทึกรายละเอียดเฉพาะ `pm.html` — อ่านก่อนแก้ไขทุกครั้ง
> ตั้งแต่ 2026-09-15: สถานะ/ฟีเจอร์ล่าสุดและ Changelog ของ System 3 ทั้งหมดอยู่ที่นี่ — `CLAUDE.md` Section 0 มีแค่บรรทัดสั้นๆ ชี้มาที่ไฟล์นี้เท่านั้น

---

## 1. ข้อมูลระบบ

- **ไฟล์:** `pm.html` (~4,500+ บรรทัด)
- **สถานะ:** ✅ ใช้งานจริง
- **Supabase:** `https://pcmpwkcmvsxrvbximjgf.supabase.co` (project เดิม)
- **Session key:** `_sn_pm_sess` (SSO ใช้ `_sn_shared_sess` ข้ามระบบ)
- **GitHub Pages:** `https://sanon-saraburi.github.io/sanon-webapp/pm.html`

---

## 2. Architecture

- **Pattern:** Single-file SPA, Vanilla JS, Tailwind CDN
- **Libraries:** Lucide Icons, Chart.js, SheetJS (xlsx)
- **Font:** Kanit (Google Fonts)
- **Auth:** query `app_users` table โดยตรง (ไม่ใช้ Supabase Auth)
- **Session Timeout:** 2 ชั่วโมง (ยกเว้น admin)
- **PM Type:** Hour-based (ชม.) หรือ Km-based (กม.) ต่อเครื่อง
- **Menu prefix:** `pm-`

---

## 3. เมนูทั้งหมด (prefix: `pm-`)

| key | ชื่อ | หน้าที่ |
|-----|------|---------|
| `pm-dashboard` | Dashboard PM | Alert Grid ต่อโรงงาน, ตารางรอบ PM ทุกเครื่อง |
| `pm-items` | รายการ PM | ตาราง PM item ต่อเครื่อง + **filter โรงงาน/เครื่อง** (เพิ่ม 2026-07-31) |
| `pm-meter` | บันทึกมิเตอร์ | ตารางรวมทุกเครื่อง + filter เครื่อง/เดือน + modal บันทึก |
| `pm-repair` | บันทึกซ่อม/เก็บชั่วโมงอะไหล่ | repair log + อะไหล่ที่ใช้ + ค่าใช้จ่าย + ช่อง "ชั่วโมงเครื่องจักรสะสม ณ ตอนซ่อม" (เปลี่ยนชื่อเมนู 2026-11-18 ให้สื่อว่าใช้เก็บชั่วโมงอะไหล่ด้วย — ดู Changelog 2026-10-21 รอบ 4 / 2026-11-18) |
| `pm-parts` | คลังอะไหล่ | CRUD อะไหล่ + รับเข้า/เบิกออก + stock log |
| `pm-report` | รายงาน PM | รายงานรายเดือน, filter เดือน/ปี, export Excel/Print |
| `pm-parts-life` | อายุการใช้งานอะไหล่ | รายงานอายุการใช้งานอะไหล่ต่อเครื่อง (ชั่วโมงมิเตอร์ + วัน) จากประวัติ `pm_repair_logs`/`pm_repair_parts` — เพิ่ม 2026-10-21 (รอบ 4) |
| `pm-oee` | OEE / Availability | คำนวณ availability จาก downtime ÷ planned_hours |
| `pm-machines` | จัดการเครื่องจักร | CRUD เครื่องจักร + planned_hours_per_day |
| `pm-settings` | ตั้งค่า | โรงงาน, ประเภท PM, หมวดหมู่ |

---

## 4. ตาราง Database (System 3)

```sql
-- เครื่องจักร
pm_machines          -- เครื่องจักร (name, factory, category, meter_type,
                     --   current_meter, alert_threshold, planned_hours_per_day,
                     --   is_active, sort_order)
pm_items             -- รายการ PM ต่อเครื่อง (pm_type, interval_value,
                     --   last_pm_date, last_pm_meter, is_active, sort_order)
pm_logs              -- ประวัติการทำ PM จริง (done_date, done_meter, parts_used JSONB, total_cost)
pm_downtime          -- Downtime Log (machine_id, start_time, end_time, duration_hours,
                     --   type: breakdown/planned_pm/setup/other, cause)
pm_config            -- ตั้งค่าระบบ (key-value: categories, pm_types, factories)

-- มิเตอร์
pm_meter_logs        -- บันทึกเลขมิเตอร์รายวัน (machine_id, log_date,
                     --   start_meter, stop_meter, total_hours, breakdown_hours)

-- ซ่อมบำรุง
pm_repair_logs       -- บันทึกการซ่อม (machine_id, repair_date, type, symptoms,
                     --   root_cause, action_taken, labor_cost, parts_cost, total_cost,
                     --   meter_at_repair -- เพิ่ม 2026-10-21: มิเตอร์สะสม ณ ตอนซ่อม ใช้คำนวณอายุการใช้งานอะไหล่)
pm_repair_parts      -- อะไหล่ที่ใช้ต่อการซ่อม (repair_id, part_id, qty_used, unit_price,
                     --   inventory_item_id -- เพิ่ม 2026-10-21: FK ไป inventory_items ถ้าอะไหล่เบิกจากคลังสต็อกกลาง (nullable))

-- คลังอะไหล่
pm_parts             -- master อะไหล่ (code, name, category, unit, unit_price,
                     --   stock_qty, min_stock)
pm_parts_stock_log   -- ประวัติรับเข้า/เบิกออก/ปรับยอด
```

### SQL Files
| ไฟล์ | รายละเอียด | สถานะ |
|------|-----------|-------|
| `pm_schema.sql` | โครงสร้าง DB System 3 (pm_machines, pm_items, pm_logs, pm_downtime, pm_config) | ✅ รันแล้ว |
| `pm_repair_schema.sql` | ตาราง pm_repair_logs, pm_repair_parts, pm_parts, pm_parts_stock_log | ✅ รันแล้ว |
| `pm_meter_schema.sql` | ตาราง pm_meter_logs | ✅ รันแล้ว |
| `planned_hours.sql` | `ALTER TABLE pm_machines ADD COLUMN planned_hours_per_day` | ✅ รันแล้ว |
| `pm_sync.sql` | เพิ่มคอลัมน์ `sync_source` + `sync_loader_name` ใน pm_machines พร้อม CHECK constraint | ✅ รันแล้ว (อัปเดตไฟล์เพิ่ม `production_mobile` แล้ว 2026-09-20 — สำหรับติดตั้งใหม่เท่านั้น) |
| `pm_sync_v2_patch.sql` | เพิ่ม `production_mobile` เข้า CHECK constraint `pm_machines_sync_source_check` | ⏳ **ต้องรันก่อนใช้งาน Mobile Plant sync** |
| `pm_repair_schema_v2_patch.sql` | เพิ่ม `pm_repair_logs.meter_at_repair` + `pm_repair_parts.inventory_item_id` (FK → inventory_items) | ⏳ **ต้องรันก่อนใช้งานฟีเจอร์อายุการใช้งานอะไหล่ (รอบ 4)** |

---

## 5. Global State

```js
_pmMachines      // pm_machines ทั้งหมด (รวม inactive)
_pmItems         // pm_items ทั้งหมด (รวม inactive)
_pmFactories     // ['CDE','Propel','Sanon1','Sanon2','ทั่วไป'] (จาก pm_config)
_pmParts         // pm_parts (คลังอะไหล่)
_pmRepairs       // pm_repair_logs
currentPmUser    // user ที่ login อยู่
```

---

## 6. Logic PM Status

```js
// คำนวณ meter คงเหลือก่อนถึงรอบ PM ถัดไป
calcRemaining(item, machine)
  → remaining = (last_pm_meter + interval_value) - current_meter

// สถานะตาม remaining
pmStatus(remaining, alert_threshold)
  → 'overdue'  : remaining < 0         (🔴 เกินกำหนด)
  → 'alert'    : remaining <= threshold (🟡 ใกล้ถึง)
  → 'ok'       : remaining > threshold  (🟢 ปกติ)

// เรียงลำดับใน pm-items
STATUS_PRIORITY = { overdue:0, alert:1, ok:2 }
```

---

## 7. OEE / Availability (pm-oee)

```
planned_hours_per_day  ← จาก pm_machines.planned_hours_per_day (default 8)
planned_total          = planned_hours_per_day × วันในช่วงที่เลือก
downtime_total         = sum(pm_downtime.duration_hours) ในช่วงนั้น
Availability           = 100 − (downtime_total ÷ planned_total × 100)
```

> ⚠️ ใช้ `planned_hours_per_day` ต่อเครื่อง ไม่ใช่ 24 ชม. (calendar hours)

---

## 8. SSO ข้ามระบบ + System Switcher ("เปลี่ยนระบบ")

```js
// localStorage / sessionStorage key ที่ใช้
'_sn_shared_sess'  // SSO token ร่วมกัน System 1/2/3 (localStorage — ข้าม tab)
'_sn_pm_sess'      // Session เฉพาะ System 3 (sessionStorage)
'_sn_inv_sess'     // Session ของ System 2 (เขียนโดย gotoSystem() ตอนออกจาก PM)
'_sn_sess'         // Session ของ System 1 (เขียนโดย gotoSystem() ตอนออกจาก PM)

// Flow
doLogin()        → เขียน _sn_shared_sess + _sn_pm_sess
gotoSystem(url)   → เขียน _sn_pm_sess + _sn_inv_sess + _sn_sess (base object) แล้ว redirect
restoreSession()  → ลำดับ fallback 3 ชั้น (ดูด้านล่าง)
doLogout()       → ลบทั้ง _sn_shared_sess + _sn_pm_sess
```

**`restoreSession()` — ลำดับ fallback 3 ชั้น:**
1. อ่าน `_sn_pm_sess` ของตัวเอง — ถ้ามีใช้เลย
2. Fallback จาก `_sn_inv_sess` / `_sn_sess` (มาจาก `gotoSystem()` ของ System 1/2) → re-fetch `extra_manage` (user + role) และ **`meeting_access`** จาก `app_users` แล้วค่อยตั้ง `currentUser`
3. Fallback จาก `_sn_shared_sess` (localStorage ข้าม tab) → re-fetch เหมือนข้อ 2

> ⚠️ **สำคัญ:** object `base` ที่ `gotoSystem()` เขียนลง session ไม่มี field `meeting_access` (ไม่ใช่ทุก field ของ `app_users`) ดังนั้น `restoreSession()` ทั้ง fallback ข้อ 2 และ 3 **ต้อง re-fetch `meeting_access` จาก `app_users` เองเสมอ** (เพิ่มเมื่อ 2026-09-22) มิฉะนั้นการ์ด "จองห้อง" ในสวิตช์เชอร์จะไม่ขึ้นให้ผู้ใช้ที่ SSO เข้ามาจากระบบอื่น แม้จะมีสิทธิ์จริงก็ตาม

**System Switcher ("เปลี่ยนระบบ") ใน Sidebar** — grid 3 คอลัมน์, ใช้ `gotoSystem('xxx.html')` เสมอ (ไม่ใช้ `<a href="xxx.html">` เฉยๆ เพราะจะไม่ sync session):

| ระบบ | ไฟล์ | สี | Icon | เงื่อนไขแสดงผล |
|------|------|-----|------|----------------|
| ผลิต | `index.html` | น้ำเงิน `#1d4ed8→#2563eb` | `bar-chart-2` | แสดงเสมอ |
| คลัง | `inventory.html` | เขียวอมฟ้า `#0f766e→#0d9488` | `package` | แสดงเสมอ |
| PM | `pm.html` | ส้ม `#b45309→#d97706` | `wrench` | ระบบปัจจุบัน (การ์ด active ไม่ใช่ลิงก์) |
| HR | `checkin.html` | เขียว `#065f46→#059669` | `clock` | แสดงเสมอ |
| จองห้อง | `meeting.html` | ฟ้าเข้ม `#0e7490→#0284c7` | `calendar-check` | เฉพาะ `currentUser?.meeting_access` หรือ `role==='admin'` (ตามเงื่อนไขเดียวกับ System 1) |
| ขอลา | `leave.html` | ม่วง `#6d28d9→#7c3aed` | `clipboard-check` | แสดงเสมอ |

> Portal (`portal.html`) เคยเพิ่มไว้ 2026-09-22 แล้วเอาออกตามคำสั่งคุณใหญ่วันเดียวกัน — ดู Changelog

> **หมายเหตุ:** `checkin.html` และ `leave.html` ใช้ตาราง `checkin_users` (คนละระบบ auth กับ `app_users`) — `gotoSystem()` ยัง sync session ไปให้ได้ตามปกติ (ไม่ error) แต่ผู้ใช้จะต้อง login ใหม่ที่ปลายทางเพราะ session ที่ถูกต้องสำหรับ 2 ระบบนี้เป็นคนละ key/ตาราง — เป็นพฤติกรรมที่ถูกต้องแล้ว ไม่ใช่บั๊ก

---

## 9. LINE Notification (System 3)

| ตาราง | Trigger | หมายเหตุ |
|-------|---------|---------|
| `pm_repair_logs` | `trg_line_notify` AFTER INSERT | ส่ง LINE ทุกครั้งที่บันทึกการซ่อม |
| Edge Function `pm-daily` | pg_cron ทุกวันจันทร์ 07:00 | แจ้ง PM เกินกำหนด/ใกล้ถึง แยกตามโรงงาน |

---

## 10. pm-items Filter (เพิ่ม 2026-07-31)

```js
// Functions ใหม่
renderPmItemsPage()    // วาง filter bar (factory + machine) + cards area
onPmItemsFacChange()   // เปลี่ยน factory → อัปเดต machine dropdown อัตโนมัติ
renderPmItemCards()    // filter + render เฉพาะ machine ที่ตรง
```

---

## 11. Sync มิเตอร์อัตโนมัติจาก System 1 (sync_source)

ตั้งค่าได้ต่อเครื่องจักร (หน้า `pm-machines` → แก้ไข/เพิ่มเครื่อง) — ไม่ต้องกรอกเลขมิเตอร์ 1 (ชม.) เอง ระบบดึงค่าล่าสุดจากตาราง production ของ System 1 หรือ `electric_loader` ให้อัตโนมัติทุกครั้งที่เปิดหน้า `pm-machines` (`syncCurrentMeters()` — Section 16B)

**ตัวเลือก `sync_source` ปัจจุบัน:**

| value | ตาราง.คอลัมน์ที่ดึง | หมายเหตุ |
|---|---|---|
| `manual` | — | กรอกเอง ไม่ sync |
| `production_cde` | `production_cde.stop_hour` | |
| `production_propel` | `production_propel.stop_hour` | |
| `production_sanon1` | `production_sanon1.stop_hour` | |
| `production_sanon2` | `production_sanon2.stop_hour` | |
| `production_mobile` | `production_mobile.stop_hour` | เพิ่ม 2026-09-20 (เดิมขาดจาก dropdown หลัง System 1 เพิ่ม Mobile Plant) |
| `electric_loader` | `electric_loader.machine_hour_stop` | กรองเพิ่มด้วย `sync_loader_name` |

**Logic:** ดึงแถวล่าสุด (เรียงตามวันที่ descending, limit 1) → อัปเดต `pm_machines.current_meter` **เฉพาะเมื่อค่าใหม่มากกว่าค่าปัจจุบัน** (กันค่าเก่า sync ทับค่าที่กรอกมือไว้)

> ⚠️ **ข้อควรระวัง:** ถ้า System 1 เพิ่มโรงงาน/แหล่งข้อมูลใหม่ในอนาคต ต้องเพิ่มพร้อมกัน 3 จุดใน `pm.html` มิฉะนั้นโรงงานใหม่จะ sync มิเตอร์อัตโนมัติไม่ได้:
> 1. `PROD_TABLES` array (Section 16B `syncCurrentMeters()`)
> 2. `SOURCE_LABEL` map (label แสดงผลหน้า `pm-dashboard`)
> 3. `<option>` dropdown **ทั้ง 2 จุด** — modal แก้ไขเครื่อง และฟอร์มเพิ่มเครื่องใหม่ (`am-sync-source`)

> ⚠️ **ข้อควรระวัง (เพิ่ม 2026-09-26):** เพราะ logic กันค่าเก่าทับ (`newMeter > current_meter` เท่านั้นถึงจะอัปเดต) เป็นแบบ **"ขึ้นได้ทางเดียว ลงไม่ได้"** ถ้าข้อมูลต้นทางใน System 1 (เช่น `production_propel.stop_hour`) มีการกรอกผิดพลาด (typo) เป็นตัวเลขที่สูงผิดปกติแม้เพียงแถวเดียว ค่านั้นจะถูก sync เข้า `pm_machines.current_meter` ทันทีและ **ค้างอยู่ถาวร** — วันถัดๆ ไปที่ข้อมูลถูกต้อง (ค่าน้อยกว่า) จะถูก logic นี้เพิกเฉยไปเรื่อยๆ ไม่มีทางแก้ไขตัวเองอัตโนมัติ ต้องแก้ 2 จุดพร้อมกันคือ (1) ข้อมูลผิดในตาราง production ต้นทาง และ (2) ค่า `current_meter` ที่ค้างผิดใน `pm_machines` โดยตรง — ดูกรณีจริงที่พบใน Changelog 2026-09-26

**ปุ่ม "บังคับซิงก์ใหม่" (`forceSyncMachine()`, เพิ่ม 2026-09-26):** ปุ่มไอคอน `rotate-ccw` สีเขียว ในการ์ดแต่ละเครื่องจักรที่หน้า `pm-machines` (แสดงเฉพาะเครื่องที่ตั้ง `sync_source` ≠ manual และผู้ใช้เป็น manager ขึ้นไป) — ดึงค่าล่าสุดจากต้นทางเดียวกับ `syncCurrentMeters()` ทุกประการ แต่**ไม่มี guard "ต้องมากกว่าเดิม"** จึงเขียนทับ `current_meter` ได้ทั้งขึ้นและลง มี `confirm()` แสดงค่าเดิม/ค่าใหม่/ทิศทางก่อนบันทึกเสมอ ใช้สำหรับกรณีแก้ไขข้อมูลต้นทางที่เคยกรอกผิดแล้ว ต้องการดึงค่าที่ถูกต้อง (ซึ่งอาจต่ำกว่าเดิม) กลับมาโดยไม่ต้องรอ SQL แก้มือ

---

## 12. Changelog

### 2026-12-03 — แก้บั๊ก: ผู้ใช้ที่ได้สิทธิ์ `pm-repair` แล้วแต่ไม่เห็นปุ่มบันทึก/แก้ไข

**คำสั่งคุณใหญ่:** ให้สิทธิ์เมนู "บันทึกซ่อม/เก็บชั่วโมงอะไหล่" (`pm-repair`) กับผู้ใช้ Ycc (role: operator) ผ่าน `user_permissions.extra_manage` แล้ว แต่ Ycc เข้าหน้าได้ (เห็นเมนู+ตารางรายการซ่อม) ทว่าไม่เห็นปุ่ม "+ บันทึกการซ่อม" เลย ต่างจาก admin (nattapon) ที่เห็นปุ่มปกติ

**สาเหตุ:** ปุ่ม "+ บันทึกการซ่อม" (หัวหน้าหน้า) และปุ่ม "แก้ไข" (ใน modal รายละเอียดการซ่อม) ใน `// SECTION 13C: REPAIR LOG` เดิมเช็คสิทธิ์ด้วย `isManager()` เพียงอย่างเดียว (คือ role admin/manager เท่านั้น) — ไม่ได้เช็ค `canAccess('pm-repair')` ที่เป็นระบบสิทธิ์แบบละเอียด (fine-grained) ที่ใช้ตัดสินว่าใครเห็นเมนูนี้ได้บ้าง ผลคือ: ต่อให้ admin ไปเปิดสิทธิ์ `pm-repair` ให้ user ที่ไม่ใช่ manager ผ่าน `user_permissions`/`role_permissions` เมนูจะโผล่ให้เห็นก็จริง แต่ใช้งานปุ่มหลัก (บันทึก/แก้ไข) ไม่ได้เลย เป็นช่องว่างของระบบสิทธิ์ที่ซ่อนอยู่มาตั้งแต่ก่อนเพิ่มฟีเจอร์ extra_manage

**แก้ไข (`pm.html`):** เปลี่ยนเงื่อนไขการแสดงปุ่มทั้ง 2 จุด จาก `isManager()` → `(isManager()||canAccess('pm-repair'))`:
1. ปุ่ม "+ บันทึกการซ่อม" ที่หัวหน้าหน้า `pm-repair`
2. ปุ่ม "แก้ไข" ใน modal รายละเอียดการซ่อม (เปิด `openEditRepairModal()`)

ตรวจสอบแล้วว่าหน้านี้ไม่มีปุ่ม "ลบ" บันทึกซ่อมอยู่เลย (ค้นหา `deleteRepair`/`isAdmin()` ในหมวดนี้ไม่พบ) จึงไม่มีจุดที่ 3 ต้องแก้

**หมายเหตุ:** แก้ไฟล์ผ่านการ stage/commit ข้ามเครื่อง (เซสชันนี้ไม่มี shell ตรงในเครื่องที่มีโฟลเดอร์โปรเจกต์) — stage `GitHub/pm.html` เข้ามาแก้ใน container, ตรวจ `diff` ยืนยันแก้เฉพาะ 2 บรรทัดที่ตั้งใจ + `node --check` ผ่าน syntax inline script แล้ว commit กลับไปที่ `D:\เขียนเว็บ+Ai\เขียนเว็บสานนท์\GitHub\pm.html` โดยตรง **การ commit รอบแรกไม่ติดจริงที่เครื่อง (ไฟล์ไม่เปลี่ยนแปลง แม้ระบบรายงานว่าสำเร็จ)** — ตรวจพบโดยการ stage ไฟล์กลับมาเช็คซ้ำแล้วพบว่ายังเป็นเวอร์ชันเก่า จึง commit ซ้ำอีกครั้งและยืนยันด้วย `diff` ว่าตรงกับไฟล์ที่แก้แล้วทุกตัวอักษร

**ตรวจสอบ:** `diff` ยืนยันแก้เฉพาะ 2 บรรทัดที่ตั้งใจ + `node --check` ผ่าน syntax inline script + stage ไฟล์กลับมาเช็คซ้ำหลัง commit ยืนยันว่า `canAccess('pm-repair')` มีอยู่จริงในไฟล์บนเครื่อง 2 จุดตามต้องการ

**ไฟล์ที่แก้ไข:** `pm.html`, `PM.md`
**Copy ไป GitHub/:** `pm.html` ✅ (commit ตรงเข้า `GitHub/` อยู่แล้ว — คุณใหญ่ต้องอัปโหลดโฟลเดอร์ `GitHub/` ขึ้น GitHub Pages ตามขั้นตอนปกติ ระบบถึงจะมีผลจริงบนเว็บไซต์)

---

### 2026-11-18 (รอบ 2) — เพิ่มช่องค้นหา/กรองอะไหล่ในฟอร์มบันทึกซ่อม

**คำสั่งคุณใหญ่:** ช่องเลือกอะไหล่จากสต็อกกลางในฟอร์ม "บันทึกการซ่อม" มีรายการอะไหล่เยอะมาก ขอให้เพิ่มช่องค้นหา/กรองข้อมูลเพื่อย่นระยะเวลาในการหา

**แก้ไข (`pm.html`):** ในฟังก์ชัน `addRepairPartRow()` เพิ่ม `<input class="rp-search">` ไว้เหนือ `<select class="rp-select">` แต่ละแถว ผูก event `oninput="filterRepairPartSelect(this)"` เรียกฟังก์ชันใหม่ `filterRepairPartSelect(searchInput)` ที่ซ่อน/แสดง `<option>`/`<optgroup>` ที่ไม่ตรงคำค้นด้วย attribute `hidden` (พิมพ์แล้วกรองสดทันที ไม่กระทบ option ว่าง/freetext ที่ด้านบนสุดซึ่งแสดงตลอด)

**หมายเหตุ:** แก้ไฟล์ผ่านการ stage/commit ข้ามเครื่อง — commit รอบแรกไม่ติดจริงที่เครื่อง (เหมือนกรณีรอบ 2026-12-03 ด้านบน) ตรวจพบจากการ stage กลับมาเช็คซ้ำแล้วพบว่าไฟล์เหมือนเดิม จึง commit ซ้ำโดยใช้สำเนาที่แก้ไว้แล้ว และยืนยันด้วย `diff`/`grep` ว่าโค้ด `rp-search`/`filterRepairPartSelect` มีอยู่จริงในไฟล์บนเครื่องแล้ว

**ตรวจสอบ:** `diff` ยืนยันเฉพาะส่วนที่ตั้งใจแก้ + `node --check` ผ่าน + stage กลับมา grep ยืนยันพบ `rp-search`/`filterRepairPartSelect` ในไฟล์จริงบนเครื่อง

**ไฟล์ที่แก้ไข:** `pm.html`, `PM.md`
**Copy ไป GitHub/:** `pm.html` ✅ (commit ตรงเข้า `GitHub/` อยู่แล้ว)

---

### 2026-11-18 — เปลี่ยนชื่อเมนู "บันทึกซ่อม" เป็น "บันทึกซ่อม/เก็บชั่วโมงอะไหล่"

**คำสั่งคุณใหญ่:** ถามก่อนหน้านี้ว่าต้องกรอกข้อมูลตรงไหนถึงจะเก็บชั่วโมงอะไหล่ได้ (ตรวจแล้วพบว่าเก็บผ่านฟอร์ม "บันทึกซ่อม" ช่อง "ชั่วโมงเครื่องจักรสะสม ณ ตอนซ่อม" ที่เพิ่มไว้ตั้งแต่รอบ 4 — ไม่มีหน้ากรอกแยกต่างหาก) จึงขอเปลี่ยนชื่อเมนูให้สื่อถึงฟีเจอร์นี้ชัดเจนขึ้น กันลืม/หาไม่เจอว่าต้องกรอกตรงไหน

**แก้ไข (`pm.html`):** เปลี่ยน label เมนู `pm-repair` จาก `'บันทึกซ่อม'` → `'บันทึกซ่อม/เก็บชั่วโมงอะไหล่'` 2 จุด:
1. `PM_MENUS` (รายการเมนู sidebar)
2. ตาราง mapping หัวข้อหน้า (`PAGE_TITLES` หรือเทียบเท่า — ใช้แสดงหัวข้อบนสุดของหน้า `pm-repair`)

ไม่แตะ comment ภายในโค้ด `<!-- ตารางบันทึกซ่อม -->` ในหน้า `pm-report` เพราะเป็นแค่ comment ไม่แสดงผลให้ผู้ใช้เห็น

**หมายเหตุ:** รอบนี้แก้ไฟล์ผ่านการ stage/commit ข้ามเครื่อง (เซสชันนี้เชื่อมกับคอมพิวเตอร์คนละเครื่องชั่วคราว ไม่มี shell ตรงในเครื่องที่มีโฟลเดอร์โปรเจกต์) — stage `GitHub/pm.html` เข้ามาแก้ใน container, ตรวจ `diff`+`node --check` แล้ว commit กลับไปที่ `D:\เขียนเว็บ+Ai\เขียนเว็บสานนท์\GitHub\pm.html` โดยตรง (ไม่มีสำเนาที่ `_archive/` หรือระดับบนรอบนี้ เพราะไม่มี shell ให้ copy ไฟล์)

**ตรวจสอบ:** `diff` ยืนยันแก้เฉพาะ 2 บรรทัดที่ตั้งใจ + `node --check` ผ่าน syntax inline script

**ไฟล์ที่แก้ไข:** `pm.html`, `PM.md`
**Copy ไป GitHub/:** `pm.html` ✅ (commit ตรงเข้า `GitHub/` อยู่แล้ว)

---

### 2026-10-21 (รอบ 5) — แก้บั๊กหลังใช้งานจริง + เพิ่มตัวกรองเครื่องจักร (ต่อจากรอบ 4)

**บริบท:** หลัง deploy ฟีเจอร์ "อายุการใช้งานอะไหล่" (รอบ 4) คุณใหญ่ทดลองใช้งานจริงแล้วเจอ 3 ปัญหา/คำขอต่อเนื่องกัน ดังนี้

**1) ปุ่ม "แก้ไข" ในรายละเอียดการซ่อมกดไม่ได้เลย (บั๊กเดิมที่มีอยู่ก่อนรอบ 4 — ไม่เกี่ยวกับฟีเจอร์ใหม่):**
- สาเหตุ: ปุ่มเรียกฟังก์ชัน `openEditRepairModal(id)` ซึ่ง**ไม่เคยถูกสร้างไว้จริงในโค้ด** กดแล้วไม่มีอะไรเกิดขึ้น — ทำให้บันทึกการซ่อมเก่าทั้งหมดไม่มีทางแก้ไข/เติมมิเตอร์ย้อนหลังได้เลย เป็นเหตุให้รายงานอายุการใช้งานอะไหล่ขึ้น "-" ทุกแถว (ไม่มีมิเตอร์ของบันทึกเก่า)
- แก้ไข: สร้างฟังก์ชัน `openEditRepairModal(id)` จริง (เปิดฟอร์มเดิมพร้อมข้อมูล + ช่องมิเตอร์ที่แก้ไขได้) และ `loadRepairPartsForEdit(id)` เติมแถวอะไหล่เดิมกลับเข้าฟอร์มให้ถูกต้องตามแหล่ง (pm/inv/freetext)

**2) หลังแก้บั๊กข้อ 1 แล้ว กด "บันทึก" ตอนแก้ไขบันทึกเดิม ฟ้อง "สต็อกไม่เพียงพอ" ทุกอะไหล่ (ของจริงคือสต็อก 0 เพราะเป็นอะไหล่ซื้อเฉพาะครั้งไม่ได้สต็อกไว้ ไม่ใช่ของขาด):**
- สาเหตุ (บั๊กเดิมซ่อนอยู่): โค้ดเดิมหักสต็อก `pm_parts` **เต็มจำนวนซ้ำทุกครั้งที่กด "บันทึก"** แม้เป็นการแก้ไขบันทึกเดิมที่หักสต็อกไปแล้วตั้งแต่ครั้งแรก (ไม่เคย "คืนของเดิม" ก่อนหักใหม่) — ทำให้เช็คสต็อกผิดพลาด และถ้าไม่เจอบั๊กข้อนี้ก่อน จะหักสต็อกซ้ำซ้อนลงเรื่อยๆ ทุกครั้งที่แก้ไขบันทึกเดิมด้วย (สต็อกติดลบสะสมในระยะยาว)
- แก้ไข: เปลี่ยนตรรกะ `saveRepair()` เป็นแบบ **หัก/คืนตามส่วนต่าง (delta)** — ดึงจำนวนอะไหล่ที่บันทึกนี้เคยหักไปแล้ว (`oldPmQtyMap`) มาเทียบกับจำนวนใหม่ในฟอร์ม (`newPmQtyMap`): แก้ไขโดยไม่เปลี่ยนจำนวน → ไม่หักซ้ำ, เพิ่มจำนวน → เช็คพอ/ไม่พอแล้วหักเฉพาะส่วนเพิ่ม, ลดจำนวน/ลบอะไหล่ → คืนสต็อกส่วนที่ลดให้อัตโนมัติ

**3) ถามว่าทำไมบันทึกซ่อมบางรายการไม่ขึ้นในรายงานอายุการใช้งานอะไหล่ + ขอแยกดูตามเครื่องจักรได้ไหม:**
- คำตอบ: รายงานนี้ดึงจาก "อะไหล่ที่ใช้" ในบันทึกซ่อมเท่านั้น — บันทึกที่กรอกแค่อาการ/วิธีแก้ไข แต่ไม่ได้เพิ่มแถวอะไหล่เลย จะไม่มีข้อมูลขึ้นมาให้คำนวณ (ไม่ใช่บั๊ก เป็นไปตามดีไซน์)
- เพิ่ม: ดรอปดาวน์ "🏭 แยกตามเครื่องจักร" เหนือตารางในหน้า `pm-parts-life` — กรองได้เฉพาะเครื่องที่มีข้อมูล สต็อกไทล์สรุป 3 ช่องด้านบนคำนวณตามเครื่องที่เลือกด้วย (ฟังก์ชันใหม่ `renderPartsLifeBody()` แยกออกจาก `renderPartsLifePage()` เพื่อกรองซ้ำได้โดยไม่ query DB ใหม่ทุกครั้ง — cache ไว้ที่ `_partsLifeSummary`/`_partsLifeMachines`)

**ตรวจสอบ:** `node --check` ผ่าน syntax ของ inline script ทั้งไฟล์ทุกจุดที่แก้ (แก้ 3 รอบย่อยติดกัน) ก่อน deploy, `diff` ระหว่าง `_archive/pm.html` กับ `GitHub/pm.html` ตรงกันทุกไบต์ทุกรอบ

**Deploy:** `pm.html` = 322,850 bytes (จากเดิม 314,946 bytes ตอนจบรอบ 4) ตรงกันทั้งสองชุด — **ยังต้องอัปโหลดขึ้น GitHub Pages จริงด้วยตัวเอง**

**ไฟล์ที่แก้ไข:** `pm.html`, `PM.md`
**Copy ไป GitHub/:** `pm.html` ✅

---

### 2026-10-21 (รอบ 4) — อายุการใช้งานอะไหล่ + เชื่อมกับคลังสต็อกกลาง (inventory.html)

**คำสั่งคุณใหญ่:** ส่งภาพหน้า modal "บันทึกการซ่อม" ถามว่าเพิ่มชั่วโมงการซ่อมได้ไหม เพื่อเอามาวิเคราะห์ว่าของที่ซ่อม/เปลี่ยนแต่ละครั้งมีอายุการใช้งานอยู่ที่เท่าไหร่ — ผ่าน 2 รอบคำถามเพิ่มเติม: (1) ชี้ว่าอะไหล่บางชนิดไม่อยู่ในคลังไหนเลย รู้ก็ตอนถอดเครื่อง (ลูกปืน สายพาน มอเตอร์ ฯลฯ), (2) ถามว่าทำให้กรอกข้อมูลไม่ซับซ้อนได้ไหม เพราะอะไหล่บางตัวเบิกจากคลังสต็อกกลาง (`inventory.html`) อยู่แล้ว เชื่อมระบบกันได้ไหม

**แนวทางที่เลือก (ยืนยันผ่าน AskUserQuestion 2 รอบ + มอคอัพตัวอย่างก่อนลงมือ):**
- หน่วยวัดอายุการใช้งาน: **ทั้งชั่วโมงมิเตอร์สะสมและจำนวนวันตามปฏิทินพร้อมกัน** (มิเตอร์แม่นยำกว่า, วันใช้ได้แม้เครื่องไม่มีมิเตอร์)
- จัดกลุ่มคำนวณอายุด้วย **เครื่องเดียวกัน + ชื่ออะไหล่เดียวกัน** (ไม่ใช่ FK) เพื่อให้ใช้ได้กับอะไหล่ที่พิมพ์ชื่อเอง (ไม่อยู่ในคลังไหนเลย) ด้วย
- การเชื่อมกับคลังสต็อกกลาง: เลือก **"ส่งต่อไปหน้าเบิกของคลังสต็อก พร้อมข้อมูลเติมไว้"** (ไม่ทำ auto-deduct/คัดลอก logic FIFO+อนุมัติของ `inventory.html` มาซ้ำในนี้ — เสี่ยงระบบ 2 ชุด drift ไม่ตรงกัน)

**แก้ไข (`pm.html`):**
- `PM_MENUS`/`PM_MENU_GROUPS`/`ROLE_DEFAULT_MENUS`/`PM_PERM_GROUPS`/`titleMap`/router (`navigateTo`) — เพิ่มเมนูใหม่ `pm-parts-life` (กลุ่ม "ดูข้อมูล")
- `renderRepairPage()` — โหลดเพิ่ม `inventory_items` (active) + `inventory_stock` เก็บไว้ที่ `_invItemsLite`/`_invStockMap` สำหรับดรอปดาวน์อะไหล่
- `addRepairPartRow()` — เขียนใหม่ทั้งหมด: ดรอปดาวน์อะไหล่รองรับ 3 แหล่ง (`pm:<id>` คลัง PM เดิม / `inv:<id>` คลังสต็อกกลาง / `freetext` พิมพ์ชื่อเอง — ขึ้นช่องกรอกชื่อเพิ่มเมื่อเลือก) — เปลี่ยนมาใช้ class (`rp-select`/`rp-qty`/`rp-price`/`rp-freetext-name`) แทนการนับ index ของ input เดิม (กันบั๊กถ้าเพิ่มช่องในแถวอีกในอนาคต)
- `onRepairPartChange()`, `calcRepairTotal()` — แก้ให้สอดคล้องกับโครงสร้างแถวใหม่
- `repairFormHtml()` — เพิ่มช่องใหม่ **"ชั่วโมงเครื่องจักรสะสม ณ ตอนซ่อม"** (กรอบเส้นประ) ดึงอัตโนมัติจาก `current_meter` ของเครื่องที่เลือก แก้ไขเองได้ (ฟังก์ชันใหม่ `onRepairMachineChange()`)
- `saveRepair()` — เขียนใหม่ส่วนรวบรวมอะไหล่ให้รองรับ 3 แหล่ง, บันทึก `meter_at_repair` ลง `pm_repair_logs`, หักสต็อก **เฉพาะอะไหล่จากคลัง PM เท่านั้น** (อะไหล่จากคลังสต็อกกลางไม่หักซ้ำที่นี่) — หลังบันทึกสำเร็จถ้ามีอะไหล่จากคลังสต็อกกลาง จะเปิด modal ใหม่ `openRepairHandoffModal()` เสนอปุ่ม "ไปเบิกวัสดุ" ต่อรายการ
- ฟังก์ชันใหม่ `handoffToInventoryWithdraw(itemId, qty, note)` — เซ็ต session ข้ามระบบแบบเดียวกับ `gotoSystem()` เดิม แล้วเปิด `inventory.html` แท็บใหม่พร้อม query param `?handoff=pm_repair&item_id=...&qty=...&note=...`
- `openRepairDetailModal()` — แสดง badge แหล่งอะไหล่ (คลังสต็อกกลาง/พิมพ์เอง) + แสดงมิเตอร์ ณ ตอนซ่อม
- หน้าใหม่ `renderPartsLifePage()` (เมนู `pm-parts-life`) — stat tile 3 ช่อง (อะไหล่ที่คำนวณอายุได้ / อายุเฉลี่ยรวม / อายุสั้นผิดปกติ) + ตารางสรุปต่ออะไหล่-เครื่อง (เปลี่ยนล่าสุด, อายุครั้งล่าสุด, อายุเฉลี่ยสะสม, จำนวนครั้ง, แนวโน้ม) + คลิกแถวดูไทม์ไลน์ประวัติทั้งหมด (`togglePartsLifeDetail`, `partsLifeTimelineHtml`) — แนวโน้ม "สั้นกว่าปกติ" เมื่อครั้งล่าสุดสั้นกว่าค่าเฉลี่ยของตัวเองเกิน 30%

**แก้ไข (`inventory.html`):**
- ฟังก์ชันใหม่ `checkPmHandoff()` — ตรวจ URL query param `?handoff=pm_repair&item_id=...&qty=...&note=...` ที่ส่งมาจาก `pm.html`, ล้าง query string ออกจาก URL แล้วเปิดหน้า `inv-withdraw` พร้อม modal เบิกวัสดุเติมข้อมูลไว้ล่วงหน้า — เรียกใช้ทั้งจาก `handleLogin()` (เข้าระบบใหม่) และ `initApp()` (resume session เดิม/แท็บใหม่ที่ login ค้างไว้)
- `openWithdrawModal()` — เพิ่มพารามิเตอร์ `preQty`/`preNote` (เดิมมีแค่ `preItem`) เติมจำนวน/วัตถุประสงค์ให้อัตโนมัติ
- **ไม่แก้ตรรกะ FIFO/อนุมัติ/doc numbering ใดๆ** — ยังเป็น single source of truth เดิมทั้งหมด จุดนี้แค่ "เติมฟอร์มให้" เท่านั้น

**SQL ที่ต้องรันก่อนใช้งาน (`pm_repair_schema_v2_patch.sql`):**
```sql
ALTER TABLE pm_repair_logs  ADD COLUMN IF NOT EXISTS meter_at_repair numeric(10,2);
ALTER TABLE pm_repair_parts ADD COLUMN IF NOT EXISTS inventory_item_id uuid REFERENCES inventory_items(id);
```

**ตรวจสอบ:** `node --check` ผ่าน syntax ของ inline script ทั้งไฟล์ (`pm.html` และ `inventory.html` แยกกัน) ก่อน deploy, `diff` ระหว่าง `_archive/` กับ `GitHub/` ตรงกันทุกไบต์ทั้ง 2 ไฟล์หลัง deploy

**Deploy:** `pm.html` = 314,946 bytes (จากเดิม 291,110 bytes), `inventory.html` = 322,677 bytes (จากเดิม 321,055 bytes) — ตรงกันทั้งสองชุดทั้ง 2 ไฟล์ — **ยังต้องอัปโหลดขึ้น GitHub Pages จริงด้วยตัวเอง (ทั้ง `pm.html` และ `inventory.html`) + รัน SQL patch ข้างต้นก่อนใช้งาน**

**ไฟล์ที่แก้ไข:** `pm.html`, `inventory.html`, `PM.md`
**ไฟล์ใหม่:** `pm_repair_schema_v2_patch.sql` (ส่งให้คุณใหญ่แล้ว — ยังไม่ได้รัน)
**Copy ไป GitHub/:** `pm.html` ✅ `inventory.html` ✅

---

### 2026-10-21 (รอบ 3) — จัดหมวดหมู่เมนูไซด์บาร์ให้แยกประเภทชัดเจน

**คำสั่งคุณใหญ่:** ส่งภาพหน้า "บันทึกซ่อม" ของ `pm.html` วงไซด์บาร์ด้านซ้ายไว้ทั้งแถบ ถามว่าช่วยจัดหมวดหมู่เมนูไซด์บาร์ใหม่ให้แยกประเภทได้ไหม (เดิมเมนู 12 รายการเรียงต่อกันเป็นแถวเดียวยาว ไม่มีการแบ่งกลุ่ม)

**วิธีที่ใช้:** ก่อนเพิ่มกลุ่มใหม่ ตรวจพบว่าในไฟล์มีหมวดหมู่เมนูอยู่แล้ว 1 ชุด — `PM_PERM_GROUPS` (SECTION 15E) ที่ใช้ในหน้า "กำหนดสิทธิ์" ของแอดมิน แบ่งเป็น 4 กลุ่ม: ดูข้อมูล / บันทึกข้อมูล / จัดการ / ตั้งค่า — จึงเลือก **ใช้กลุ่ม/ชื่อกลุ่มเดียวกัน** สำหรับไซด์บาร์ด้วย แทนที่จะคิดหมวดหมู่ใหม่ซ้อนกัน เพื่อให้แอดมินเห็นหมวดหมู่ตรงกันทั้งตอนกำหนดสิทธิ์และตอนใช้งานจริง

**แก้ไข (`pm.html`):**
- เพิ่ม property `group` ให้แต่ละรายการใน `PM_MENUS` (ตารางรอบ PM/รายงาน/OEE/ประวัติ → `view`, บันทึก PM/เลขมิเตอร์/เพิ่มเครื่องจักร/Downtime → `entry`, รายการ PM/บันทึกซ่อม/คลังอะไหล่/เครื่องจักร → `manage`, ตั้งค่า → `settings`)
- เพิ่ม constant ใหม่ `PM_MENU_GROUPS` (key + label 4 กลุ่ม ตรงกับ `PM_PERM_GROUPS`)
- แก้ `renderShell()` — ส่วนสร้าง `sideLinks`: จากเดิม map รายการเมนูตรง ๆ เรียงเป็นแถวเดียว เปลี่ยนเป็น loop ตาม `PM_MENU_GROUPS` ก่อน แล้ว filter เมนูที่ผ่าน `canAccess()` แล้วในแต่ละกลุ่ม (ตัวแปร `menus` เดิม ไม่ได้แก้ RBAC ใด ๆ) — แสดงหัวข้อกลุ่มเล็ก ๆ (ตัวพิมพ์ใหญ่ สีเทาอ่อน) เหนือแต่ละกลุ่ม สไตล์เดียวกับหัวข้อ "เปลี่ยนระบบ" ที่มีอยู่แล้วด้านล่างไซด์บาร์ — **กลุ่มที่ผู้ใช้ไม่มีสิทธิ์เข้าเมนูใดเลยจะไม่แสดงหัวข้อกลุ่มนั้น** (เช่น role ที่ไม่มีสิทธิ์ "ตั้งค่า" จะไม่เห็นหัวข้อกลุ่ม "ตั้งค่า" ว่างเปล่า)

**ขอบเขตที่ยังไม่แตะ:** เมนูมือถือด้านล่างจอ (`mobileMenus` = 4 รายการแรก) ยังคงแบบ flat ไม่จัดกลุ่ม เพราะพื้นที่จำกัดอยู่แล้ว — `PM_PERM_GROUPS` (หน้ากำหนดสิทธิ์) ไม่ได้แก้ไขเพิ่มเติม ยังใช้โครงสร้างเดิม (แค่ตรวจสอบว่ากลุ่ม/การจัดวางตรงกับของใหม่แล้ว)

**ตรวจสอบ:** `node --check` ผ่าน syntax ของ inline script ทั้งไฟล์ ก่อน deploy ทั้งในไฟล์ต้นทางและบนเครื่องหลัง deploy, `diff` ระหว่าง `_archive/pm.html` กับ `GitHub/pm.html` ตรงกันทุกไบต์

**Deploy:** `pm.html` = 291,110 bytes (จากเดิม 288,511 bytes) ตรงกันทั้งสองชุด — **ยังต้องอัปโหลดขึ้น GitHub Pages จริงด้วยตัวเอง**

**ไฟล์ที่แก้ไข:** `pm.html`, `PM.md`
**Copy ไป GitHub/:** `pm.html` ✅

---

### 2026-09-26 (รอบ 2) — เพิ่มปุ่ม "บังคับซิงก์ใหม่" (force resync) ต่อเครื่องจักร

**คำสั่งคุณใหญ่:** หลังแก้ไขข้อมูลวันที่ 13 ก.ย. ใน `production_propel` เรียบร้อยแล้ว ขอปุ่มสำหรับกรณีถ้ามีการกรอกเลขผิดอีกในอนาคต แก้ไขข้อมูลต้นทางแล้ว แล้วกดบังคับซิงก์ดึงค่าที่ถูกต้องกลับมาได้เอง โดยไม่ต้องรอแก้ `current_meter` ด้วย SQL มือ

**ปัญหาเดิม:** ปุ่ม "ซิงค์ชั่วโมง" (`syncAndRefreshMachines()`) ที่มีอยู่เดิม เรียก `syncCurrentMeters()` ซึ่งมี guard "อัปเดตเฉพาะค่าใหม่ > ค่าเดิม" (กันมิเตอร์รีเซ็ตทับ) — ถ้าค่าที่ค้างอยู่สูงผิดพลาด (เช่นกรณี Propel 59,108 ชม.) แม้แก้ข้อมูลต้นทางถูกต้องแล้ว ปุ่มเดิมก็ยังดึงค่าที่ถูกต้อง (ต่ำกว่า) กลับมาไม่ได้ ต้องรอผมแก้ `current_meter` ตรงในฐานข้อมูลให้ทุกครั้ง

**แก้ไข (`pm.html`):**
- เพิ่มฟังก์ชัน `forceSyncMachine(machineId)` — ดึงค่าล่าสุดจากต้นทางเดียวกับ `syncCurrentMeters()` (ใช้ `PROD_TABLES`/`electric_loader` logic เดียวกันทุกประการ) แต่**ไม่มี guard "ต้องมากกว่าเดิม"** จึงเขียนทับ `current_meter` ได้ทั้งขึ้นและลง
- แสดง `confirm()` บอกค่าปัจจุบัน → ค่าจากต้นทาง (พร้อมทิศทางเพิ่ม/ลด) ก่อนยืนยันเขียนทับทุกครั้ง กันกดพลาด
- เพิ่มปุ่มไอคอน `rotate-ccw` สีเขียว ในการ์ดเครื่องจักรแต่ละเครื่องที่หน้า `pm-machines` (ถัดจากปุ่มแก้ไข/ลบ) — แสดงเฉพาะเครื่องที่ตั้ง `sync_source` ≠ manual **และผู้ใช้เป็น manager ขึ้นไปเท่านั้น** (จำกัดสิทธิ์เพราะเป็นการเขียนทับข้อมูลมิเตอร์โดยตรง)

**ตรวจสอบ:** `node --check` ผ่าน syntax ของ inline script ทั้งไฟล์ + `diff` ยืนยันว่าแก้เฉพาะ 2 จุดที่ตั้งใจ (ปุ่มในการ์ด + ฟังก์ชันใหม่) ไม่กระทบส่วนอื่น

**ไฟล์ที่แก้ไข:** `pm.html`, `PM.md`
**Copy ไป GitHub/:** `pm.html` ✅

---

### 2026-09-26 — ตรวจพบ current_meter ค้างผิดจากข้อมูลต้นทาง System 1 กรอกผิด (โรงงาน Propel)

**คำสั่งคุณใหญ่:** ส่งภาพหน้า Dashboard มาถามว่า "เครื่องล้างหิน Propel" และ "Filter Press Propel" ที่ขึ้นเลขซิงก์เท่ากัน **59,108 ชม.** ทั้งคู่ — อัปเดตข้อมูลตรงกันไหม

**ขั้นตอนตรวจสอบ:** เข้าหน้า `pm.html` ที่ deploy จริงผ่านเบราว์เซอร์ (ตรง `https://sanon-saraburi.github.io/sanon-webapp/pm.html`) แล้วรัน query ผ่าน Supabase client ของหน้าเว็บเอง (`db.from(...)`) เทียบข้อมูลจริงเพราะ direct API/curl จาก container ถูก network allowlist บล็อก:

1. **`pm_machines`** — ยืนยันว่าทั้ง 2 เครื่องมี `sync_source='production_propel'` ตรงกัน จึงเป็น**เรื่องปกติที่ค่าจะเท่ากัน** (ดึงจากตาราง production ต้นทางเดียวกัน ไม่ใช่บั๊กที่ค่าเท่ากัน) และ `current_meter` ทั้งคู่ = 59,108 ตรงกับที่ Dashboard แสดง
2. **`production_propel`** (ตรวจตาม logic เดียวกับ `syncCurrentMeters()` เป๊ะ: `order by production_date desc limit 1 where stop_hour not null`) — พบว่าแถวล่าสุดจริง (2026-09-20) มี `stop_hour = 6,008` เท่านั้น **ไม่ตรงกับ 59,108 ที่ sync ไว้**
3. ไล่ดู trend ย้อนหลัง: ค่าตั้งแต่ 2025-01-01 (`stop_hour=667`) ไล่ขึ้นเรื่อยๆ อย่างสม่ำเสมอถึง ~6,008 ในปัจจุบัน (เพิ่มวันละ ~10-15 ชม.) **ยกเว้นแถวเดียว**: `production_date=2026-09-13` มี `start_hour=stop_hour=59,108` (บันทึกย้อนหลังเมื่อ `created_at=2026-09-22`, หมายเหตุ "หยุดเครื่อง 1 วัน *วันเกิดเสี่ยจ๋อง เจ๊อู๊ด") — สูงผิดปกติเทียบวันข้างเคียง (09-12 ≈ 09-14 ควรอยู่แถว ~5,970-5,990) น่าจะเป็นการกรอกข้อมูลผิดพลาด (สังเกตว่าฟิลด์ `meter_start`/`meter_stop` ของแถวเดียวกันก็เท่ากับ 61,622 ซึ่งเป็นคนละฟิลด์แต่ตัวเลขสเกลใกล้เคียงกัน อาจกรอกสลับฟิลด์)

**Root cause:** แถวข้อมูลผิดพลาด 1 แถวในตาราง **`production_propel`** (ข้อมูลของ System 1 ไม่ใช่โค้ด `pm.html`) ถูก `syncCurrentMeters()` ดึงไปเป็นค่าสูงสุดตาม logic "อัปเดตเฉพาะเมื่อค่าใหม่มากกว่าค่าปัจจุบัน" (ทำงานถูกต้องตามที่ออกแบบไว้) แล้วค่านั้น**ค้างอยู่ถาวร** เพราะวันถัดๆ มาข้อมูลที่ถูกต้อง (~5,983-6,008) ต่ำกว่าค่าที่ค้างไว้ จึงไม่มีวันถูกอัปเดตทับเองอัตโนมัติ — ดูรายละเอียด logic นี้เพิ่มที่ Section 11

**สรุปคำตอบคุณใหญ่:** ❌ **เลขไม่ตรง** — 59,108 ชม. เป็นค่าที่ค้างผิดจากข้อมูลกรอกผิดในระบบผลิต (System 1) เมื่อ 2026-09-13 ไม่ใช่ชั่วโมงจริงปัจจุบัน (ค่าจริงล่าสุดคือ ~6,008 ชม. ณ 2026-09-20)

**ยังไม่ได้แก้ไขข้อมูล** (รอการยืนยัน) — ต้องแก้ 2 จุด:
1. แก้แถว `production_propel` วันที่ 2026-09-13 ให้เป็นค่าที่ถูกต้อง (นอก scope ของแชตนี้ — เป็นข้อมูล System 1 ต้องแจ้ง/ขอทีมระบบผลิตแก้ หรือคุณใหญ่ยืนยันให้ผมแก้ตรงๆ ในฐานข้อมูลก็ได้)
2. แก้ `pm_machines.current_meter` ของทั้ง 2 เครื่อง (เครื่องล้างหิน Propel, Filter Press Propel) กลับเป็นค่าที่ถูกต้อง (~6,008 หรือค่าล่าสุดหลังแก้ข้อ 1) — จุดนี้อยู่ใน scope System 3 ของผม แต่เป็นการแก้ข้อมูลตรง ไม่ใช่แก้โค้ด จึงขอยืนยันจากคุณใหญ่ก่อนดำเนินการ

**ไฟล์ที่แก้ไข:** `PM.md` (บันทึกผลตรวจสอบ + เพิ่มคำเตือนใน Section 11) — ยังไม่แก้ `pm.html` หรือฐานข้อมูล

---

### 2026-09-22 (รอบ 3) — เอาการ์ด Portal ออกจาก System Switcher

**คำสั่ง:** คุณใหญ่ให้เอาการ์ด Portal ออก (หลังเห็นภาพหน้าจอที่ Portal ไม่ขึ้น — ไม่ทราบสาเหตุที่แท้จริงว่าเป็นแคชหรือคุณใหญ่ตัดสินใจไม่ต้องการการ์ดนี้)

**แก้ไข (`pm.html`):** ลบการ์ด `<a>` ของ `gotoSystem('portal.html')` ออกจาก switcher — เหลือ 6 การ์ด (ผลิต, คลัง, PM, HR, จองห้อง, ขอลา) พอดี 2 แถว × 3 คอลัมน์ ไม่มีที่ว่างเหลือ

**คงไว้:** การแก้ `overflow-y-auto` ของ `<nav>` (รอบ 2) — ยังมีประโยชน์ป้องกันเนื้อหาล้นจอในอนาคตแม้ไม่มี Portal แล้ว

**ไฟล์ที่แก้ไข:** `pm.html`, `PM.md`
**Copy ไป GitHub/:** `pm.html` ✅

---

### 2026-09-22 (รอบ 2) — sidebar nav ไม่มี scroll เสี่ยงเนื้อหาล้นจอหลังสวิตช์เชอร์ใหญ่ขึ้น

**ปัญหา:** คุณใหญ่ส่งภาพหน้าจอมาถามว่าใช่หน้าตาที่แก้ไหม — พบว่าการ์ด **Portal** (การ์ดที่ 7 ของสวิตช์เชอร์) ไม่ปรากฏในภาพ ทั้งที่ตรวจโค้ดในไฟล์แล้วมีอยู่ถูกต้อง — สาเหตุที่เป็นไปได้ 2 ทาง: (1) แคช/PWA service worker เสิร์ฟไฟล์เก่า (`pm.html` อยู่ใน `PRECACHE` ของ `sw.js`) หรือ (2) `<nav>` เมนูหลักใน sidebar **ไม่มี `overflow-y-auto`** ต่างจาก `index.html` — เมื่อสวิตช์เชอร์โตขึ้นจาก 1 แถวเป็น 3 แถว เนื้อหารวมของ sidebar อาจสูงเกินจอ แล้วถูกตัดโดย `overflow-hidden` ของ container นอกสุด (`flex h-screen overflow-hidden`) โดยไม่มี scrollbar ให้เลื่อนดู

**แก้ไข (`pm.html`):** เพิ่ม `overflow-y-auto` ให้ `<nav>` เมนูหลัก (บรรทัดเดิม `class="flex-1 px-3 py-3 space-y-0.5"` → เพิ่ม `overflow-y-auto`) ให้ตรงกับ pattern ของ `index.html` — เมนูจะเลื่อนดูได้เองถ้ายาวเกินจอ โดยสวิตช์เชอร์+ปุ่มออกจากระบบด้านล่างจะไม่ถูกดันหายไป

**ยังต้องตรวจสอบเพิ่ม (ฝั่งคุณใหญ่):** กด Hard Refresh (Ctrl+Shift+R) หรือล้าง cache ของ PWA แล้วลองดูอีกครั้ง — ถ้าทดสอบผ่าน GitHub Pages URL ต้อง upload ไฟล์ใน `GitHub/` ขึ้น GitHub ก่อนด้วย (ยังไม่ได้ upload ให้อัตโนมัติ)

**ไฟล์ที่แก้ไข:** `pm.html`, `PM.md`
**Copy ไป GitHub/:** `pm.html` ✅

---

### 2026-09-22 — เพิ่มลิงก์ครบทุกระบบใน System Switcher ("เปลี่ยนระบบ")

**สั่งการจาก:** ประกาศกลาง — ให้ทุกระบบตรวจสอบ/เพิ่มลิงก์ในสวิตช์ "เปลี่ยนระบบ" ให้ครบทุกระบบ (7 ไฟล์) โดยใช้ pattern `gotoSystem('xxx.html')` เสมอ

**ปัญหาเดิม:** สวิตช์ "เปลี่ยนระบบ" ใน `pm.html` (sidebar) มีลิงก์แค่ 2 ระบบ (ผลิต, คลัง) นอกจาก PM เอง — ขาด HR, จองห้อง, ขอลา, และ **Portal** (จุดที่มักตกหล่นตามที่ประกาศระบุ)

**แก้ไข (`pm.html`):**
- เปลี่ยน container จาก `flex gap-1.5` (แถวเดียว, การ์ด `flex-1`) → `grid grid-cols-3 gap-1.5` (รองรับ 7 การ์ดพอดี ไม่บีบจนอ่านไม่ออก)
- เพิ่มการ์ด **HR** (`checkin.html`), **จองห้อง** (`meeting.html` — เงื่อนไข `meeting_access`/`admin` เหมือน System 1), **ขอลา** (`leave.html`), **Portal** (`portal.html` — สีเทาเข้ม `#334155→#475569`, icon `layout-grid`, คิดค้นใหม่เพราะยังไม่มีระบบไหนอ้างอิงสีของ Portal มาก่อน)
- เพิ่ม `event.preventDefault();` หน้า `gotoSystem(...)` ทุกการ์ด (ของเดิม 2 การ์ดแรกไม่มี) ให้ตรง pattern เดียวกับ `index.html`

**พบและแก้บั๊กที่เกี่ยวข้อง (ไม่ได้อยู่ใน scope เดิมแต่กระทบฟีเจอร์ที่เพิ่ม):**
`restoreSession()` fallback (SSO จากระบบอื่น) ไม่เคย re-fetch `meeting_access` จาก `app_users` — ทำให้การ์ด "จองห้อง" ที่เพิ่งเพิ่มจะไม่ขึ้นให้ผู้ใช้ที่มีสิทธิ์จริงแต่ SSO เข้ามาจาก index.html/inventory.html (มีแต่ตอน login ตรงที่ `pm.html` เท่านั้นที่เห็น) — แก้โดยเพิ่ม query `app_users.meeting_access` ใน fallback ทั้ง 2 ชั้น (`_sn_inv_sess`/`_sn_sess` และ `_sn_shared_sess`)

**ไม่ต้องรัน SQL เพิ่ม**

**ที่ยังไม่ได้แก้ (นอก scope — เป็นของแชตอื่น):** พบว่า `index.html` เองก็ไม่มีลิงก์กลับ Portal ในสวิตช์เดียวกันนี้เช่นกัน — แจ้งให้ System 1 ตรวจสอบเพิ่ม

**ไฟล์ที่แก้ไข:** `pm.html`, `PM.md`
**Copy ไป GitHub/:** `pm.html` ✅

---

### 2026-09-20 (รอบ 2) — แก้ CHECK constraint บล็อกการบันทึก sync_source='production_mobile'

**ปัญหา:** หลังเพิ่ม dropdown `production_mobile` ใน `pm.html` แล้ว คุณใหญ่ทดสอบบันทึกจริงแล้วเจอ error:
> `บันทึกไม่สำเร็จ: new row for relation "pm_machines" violates check constraint "pm_machines_sync_source_check"`

**Root cause:** คอลัมน์ `pm_machines.sync_source` มี CHECK constraint (สร้างจาก `pm_sync.sql`) จำกัดค่าที่รับได้ไว้ตายตัว — ตอนแก้ frontend (รอบแรกวันเดียวกัน) ลืมว่ามี constraint ระดับ database กั้นอยู่ด้วย ไม่ใช่แค่ dropdown ฝั่ง JS

**แก้ไข:**
- สร้าง `pm_sync_v2_patch.sql` — DROP + ADD CONSTRAINT `pm_machines_sync_source_check` ใหม่ ให้รวม `'production_mobile'`
- อัปเดต `pm_sync.sql` เดิมให้มี `production_mobile` ในรายการ CHECK ด้วย (สำหรับกรณีติดตั้งระบบใหม่ตั้งแต่ต้น)

**⏳ คุณใหญ่ต้องรัน `pm_sync_v2_patch.sql` ใน Supabase SQL Editor ก่อน** จึงจะบันทึก sync_source='production_mobile' ได้จริง

**ไฟล์ที่แก้ไข:** `pm_sync_v2_patch.sql` (ใหม่), `pm_sync.sql`, `PM.md`

---

### 2026-09-20 — เพิ่ม production_mobile (Mobile Plant) เข้า Sync มิเตอร์อัตโนมัติ

**ปัญหา:** คุณใหญ่แจ้งว่า dropdown "ดึงชั่วโมงอัตโนมัติจาก System 1" ในหน้าแก้ไข/เพิ่มเครื่องจักร ไม่มีตัวเลือก Mobile Plant (โรงงานที่ 5 ที่ System 1 เพิ่มเมื่อ 2026-09-02) ทำให้เครื่องจักรโซน Mobile Plant sync มิเตอร์อัตโนมัติไม่ได้

**แก้ไข (`pm.html`):**
- `SOURCE_LABEL`: เพิ่ม `production_mobile:'Mobile Plant'`
- `PROD_TABLES` (Section 16B `syncCurrentMeters()`): เพิ่ม `'production_mobile'` — ดึงจาก `production_mobile.stop_hour`
- Dropdown `sync_source`: เพิ่มตัวเลือก `Mobile Plant — production_mobile.stop_hour` ใน 2 จุด (modal แก้ไขเครื่อง + ฟอร์มเพิ่มเครื่องใหม่)

**⚠️ อัปเดต:** ขั้นตอนนี้แก้แค่ฝั่ง frontend — ยังต้องรัน SQL patch เพิ่ม (ดูรายการถัดไปด้านบน) ก่อนจึงจะบันทึกได้จริง

**ไฟล์ที่แก้ไข:** `pm.html`, `PM.md`
**Copy ไป GitHub/:** `pm.html` ✅

---

### 2026-08-05 — เรียงรายการ PM ตามสถานะ + คอลัมน์วันที่ PM ล่าสุด

**`fillItemOpts()` แก้ใหม่:**
- Dropdown "ประเภท PM" ใน modal บันทึก PM เรียงลำดับตามสถานะ:
  - 🔴 เกินกำหนด (remaining ≤ 0) → แสดงก่อน
  - 🟡 ใกล้ถึงกำหนด (0 < remaining ≤ alert_threshold) → แสดงกลาง
  - 🟢 ปกติ → แสดงท้าย
- ใช้ `<optgroup>` แบ่งหมวดให้เห็นชัด
- แสดงจำนวน ชม./กม. คงเหลือในชื่อ option เช่น `Apex Hydrocyclone ทรายหยาบ (-229 ชม.)`
- คำนวณจาก `last_pm_meter + interval_value - current_meter`

**`renderLogPage()` แก้ใหม่:**
- Query เพิ่ม `pm_items(last_pm_date, interval_value)` ผ่าน foreign key join
- เพิ่มคอลัมน์ **"วันที่ PM ล่าสุด"** ระหว่าง "ประเภท PM" กับ "Meter ที่ทำ"
- แสดง `pm_items.last_pm_date` ของรายการ PM นั้น (วันที่ทำ PM ครั้งล่าสุดตาม record)
- เพิ่ม colspan จาก 8 → 9 (รวมคอลัมน์ใหม่)
- เปลี่ยนหัวคอลัมน์แรกจาก "วันที่" → "วันที่บันทึก" ให้ชัดเจนขึ้น

**Copy ไป GitHub/:** `pm.html` ✅

---

### 2026-07-31
- `pm-items`: เพิ่ม filter โรงงาน + เครื่องจักร (`onPmItemsFacChange`, `renderPmItemCards`)
- เพิ่ม PWA tags: `manifest-pm.json`, SW registration

### 2026-07-21
- `pm-meter`: redesign เป็นตารางรวมทุกเครื่อง + filter
- `pm-report` (Section 16B): รายงานรายเดือน + export Excel
- `pm-oee` (Section 16C): Availability จาก `planned_hours_per_day`
- SSO `_sn_shared_sess` ข้ามระบบ
- Edge Function `pm-daily`: LINE Flex Card แจ้ง PM เกินกำหนด

### 2026-07-17
- `pm-items`: แยกออกมาเป็น Sidebar menu ต่างหาก
- `pm-repair` + `pm-parts`: ระบบซ่อม/คลังอะไหล่
- Dashboard: Alert Grid แบบคอลัมน์ต่อโรงงาน
- Factory Management: จัดการโรงงานผ่าน pm_config

### 2026-07-16
- สร้าง `pm.html` และ `pm_schema.sql` ครั้งแรก
- PM Hour-based: dashboard, pm-log, pm-downtime, pm-history, pm-machines
