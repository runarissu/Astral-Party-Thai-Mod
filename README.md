<p align="center">
  <img src="assets/hero.jpg" alt="Astral Party" width="640">
</p>

<h1 align="center">Astral Party Thai Mod</h1>

<p align="center">
  <strong>ม็อดแปลภาษาไทยสำหรับ Astral Party (星穹派对)</strong>
</p>

<p align="center">
  รองรับเวอร์ชั่น <strong>V3.3.0</strong> (INT, catalog refresh 12 พ.ย. 2026) · Mod package v1.4.2
</p>

<p align="center">
  <a href="../../releases/tag/v1.4.2">ดาวน์โหลด v1.4.2 (.exe)</a> ·
  <a href="../../releases">Tagged releases</a>
</p>

<p align="center">
  <a href="https://github.com/runarissu/Astral-Party-Thai-Mod/graphs/traffic"><img alt="Repository views" src="https://raw.githubusercontent.com/runarissu/Astral-Party-Thai-Mod/traffic-data/views.svg"></a>
  <img alt="Downloads" src="https://img.shields.io/github/downloads/runarissu/Astral-Party-Thai-Mod/total?color=blue&label=downloads">
  <img alt="Latest Release Downloads" src="https://img.shields.io/github/downloads/runarissu/Astral-Party-Thai-Mod/latest/total?color=success&label=latest%20release">
</p>

---

## ตัวอย่างภาพในเกม

<table>
  <tr>
    <td><img src="assets/2026-09-05_00-45-42.jpg" width="480"></td>
    <td><img src="assets/2026-09-05_00-46-07.png" width="480"></td>
  </tr>
  <tr>
    <td><img src="assets/2026-09-05_00-46-53.png" width="480"></td>
    <td><img src="assets/2026-09-05_00-47-35.png" width="480"></td>
  </tr>
  <tr>
    <td><img src="assets/2026-09-05_00-48-32.png" width="480"></td>
    <td><img src="assets/2026-09-05_00-48-44.png" width="480"></td>
  </tr>
  <tr>
    <td><img src="assets/2026-09-05_00-49-57.jpg" width="480"></td>
    <td><img src="assets/2026-09-05_00-50-49.jpg" width="480"></td>
  </tr>
</table>

---

## วิธีใช้งาน (v1.4.2)

1. ดาวน์โหลด `Astral-Party-Thai-v1.4.2.exe` จาก [Releases](../../releases)
2. ดับเบิลคลิกไฟล์ แล้วกด **เล่นเกม** (ครั้งแรกจะมีหน้าต่างขอสิทธิ์ผู้ดูแลระบบ)
3. เกมจะเปิดเป็นภาษาไทย

- เปิดเกมจาก Steam โดยตรงจะเป็นภาษาเดิม เพื่อให้เล่นแบบต้นฉบับได้เสมอ
- ปุ่มใน launcher: **อัปเดต** (เช็กเวอร์ชันใหม่), **ตรวจไฟล์เกม**, **ตั้งค่า**, **บันทึก**, **โฟลเดอร์เกม**, **ถอนม็อด** (กลับเป็นภาษาเดิม)

## วิธีติดตั้งแบบ ZIP (ขั้นสูง)

### ข้อกำหนด

- ติดตั้ง **Astral Party V3.3.0** บน Steam (เวอร์ชั่น INT; รวม catalog refresh วันที่ 12 พ.ย. 2026)
- เคยเปิดเกมอย่างน้อย 1 ครั้ง
- Windows 10/11

### ขั้นตอนการติดตั้ง

1. ดาวน์โหลด [ZIP v1.4.1](Astral-Party-Thai-Mod-v1.4.1.zip) จาก repository (tagged releases รุ่นก่อนอยู่ที่ [Releases](../../releases))
2. แตกไฟล์ ZIP ไปยังโฟลเดอร์ใดก็ได้
3. คลิกขวา `install.bat` → เลือก **"Run as administrator"**
4. กด **Yes** เมื่อ Windows ถาม UAC (User Account Control)
5. รอจนกว่าจะเห็นข้อความ **"Installation Complete!"** บนหน้าจอ
6. ปิดหน้าต่าง installer แล้วเปิดเกมได้เลย

> **หมายเหตุ**: หากติดตั้งม็อดเวอร์ชั่นเก่าแล้ว สามารถติดตั้งทับได้เลย installer จะสำรองไฟล์เดิมเป็น `.original_font` และ `.original.bak` อัตโนมัติ

### ขั้นตอนที่ installer ทำอัตโนมัติ

| Step | งาน | รายละเอียด |
|------|-----|-----------|
| 1/6 | ตรวจสอบเกม | เช็คว่าเกมติดตั้งแล้วและค้นหา cache (เกม 3.3.0 ย้าย cache เข้าโฟลเดอร์เกม) |
| 2/6 | ติดตั้งฟอนต์ | ติดตั้ง `Prompt-Regular.ttf` ลง Windows Fonts |
| 3/6 | ติดตั้งคำแปล | คัดลอก `clean_thai.tsv` + `localization_Thai.xml` ไปยัง LocalLow |
| 4/6 | ติดตั้ง DLL + Localization | แพตช์ DLL bundle (font redirect + cache + FairyGUI hook) และ Thai XML |
| 5/6 | Inject Thai fonts ใน cache | แทนที่ remote-catalog font bundles ด้วย Thai clones |
| 6/6 | ติดตั้ง TMP font bundles | วาง Thai TMP fonts ใน StreamingAssets |

## มีอะไรใหม่ใน v1.4.2

- Launcher เดียวจบ (`Astral-Party-Thai-v1.4.2.exe`) แทนการติดตั้งด้วยมือ
- แปลไทยทำงานเฉพาะเมื่อเปิดผ่าน launcher ไฟล์แปลไม่ค้างในเครื่องตอนเล่นจาก Steam
- ฟอนต์ IBM Plex Sans Thai ใน launcher และตรวจอัปเดตม็อดจาก GitHub
- DLL patcher มี scope gate และ pin hash ของต้นฉบับ (กันการแก้ที่ไม่ได้ตั้งใจ)

## มีอะไรใหม่ใน v1.4.1

- **รองรับ content refresh วันที่ 12 พ.ย. 2026** — catalog ยังคงเป็น V3.3.0; เพิ่ม Souri, อัปเดต Autumnwood Mirage และกิจกรรม/Pass รอบใหม่
- **แปลเพิ่ม 232 STR rows และ 20 UI strings** — รวม 8,221 STR rows และ 1,522 active UI IDs
- **ปรับคำแปลตาม source ที่เปลี่ยน** — Gacha currency เป็น Magic Book และแก้เงื่อนไข counterattack ของ PVENurturance
- **อัปเดต remote Thai font cache hashes 3 ชุด** — รองรับ asset paths ปัจจุบันของ catalog refresh
- `GetLocal` ยังคง 64 methods; `clean_thai.tsv` มี 8,220 exported rows

## มีอะไรใหม่ใน v1.4.0

- **รองรับเกม V3.3.0** — อัปเดตเกม 15 ตุลาคม 2026 (GetLocal methods 63 → 64, เพิ่ม `STRBuildLocalConfigure`)
- **แปลข้อความใหม่ครบ** — STR เพิ่ม 611 ชุด (690 rows) รวม 7,997 entries + batch ใหม่ str_batch_39
- **UI XML เพิ่ม 195 strings** — รวม 1,502 entries ครอบคลุมข้อความระบบและ UI ใหม่
- **แปล FairyGUI ครบแล้ว** — hook `UIPackage.SetStringsSource` ให้อ่าน `localization_Thai.xml` ทำให้เมนู/Guild/Settings เป็นภาษาไทย (แก้ปัญหา UI ยังเป็นอังกฤษของเวอร์ชันก่อน)
- **ปรับคำแปลเดิมตาม source ใหม่** — 22 STR + 6 UI ที่เกมเปลี่ยน เช่น Yume→Zhao, markup ของ Guild, placeholders ราคา
- **รองรับ font delivery แบบใหม่** — เกม 3.3.0 ย้ายฟอนต์เป็น hash-named bundles (5 ไฟล์ local + 3 ไฟล์ remote cache)
- **Installer ค้นหา cache อัตโนมัติ** — เกม 3.3.0 ย้าย Addressables cache เข้าโฟลเดอร์ติดตั้งเกม installer หาตำแหน่งใหม่ให้เอง

## มีอะไรใหม่ใน v1.3.2

- **แก้คำแปล UI ใน XML** — แก้คำแปล FairyGUI 14 จุด เช่น PVP→แมตช์, PVE→รีเพลย์, แพ็คกิ้ฟต์พิเศษ→แพ็กของขวัญบูสต์
- **แก้วรรคตา fullwidth→halfwidth** — แทนที่วงเล็บและโคลอนแบบ fullwidth (（）：) ด้วย halfwidth (():) ในหลายจุด
- **แก้คำแปล STR** — แก้ "เมาส์เต้นตึ๊ด" → "หนูเต้นตึ๊ด" ใน str_batch_03

## มีอะไรใหม่ใน v1.3.1

- **ปรับปรุงคำแปลทั้งหมด** — รีวิวและแก้คำแปลใน STR batch ทั้ง 39 ไฟล์ (7,723 entries) เน้นความเป็นธรรมชาติ ความหมายตรงกับต้นฉบับ และบริบทเกม
- **ซ่อมคำแปลที่ผิดบริบท** — แก้คำแปลที่ผิดความหมายหรือไม่เป็นธรรมชาติในหลายจุด เช่น บทช่วยสอน คำอธิบายมอนสเตอร์ และคำอธิบายเอฟเฟกต์
- **ซ่อมความสม่ำเสมอของคำศัพท์** — ปรับคำศัพท์ให้ตรงกับ glossary เช่น แพ็ก, เช็กอิน, ความผูกพัน, Star Coin/Star Disc, เอฟเฟกต์
- **คงจำนวน entries เท่าเดิม** — 7,723 entries เท่ากับ v1.3.0 ไม่มีคอนเทนต์ใหม่จากเกม

## มีอะไรใหม่ใน v1.3.0

- **รองรับเกมอัปเดต 2026-09-07** — เกมปรับ balance มอนสเตอร์ (Jelly Wizard 1 → 2 ตัวใน STRMapEvent)
- **อัปเดต DLL cache path ใหม่** — เกมเปลี่ยน hotupdate DLL cache path จาก 2 paths เป็น 1 path ใหม่
- **Installer ใช้ dynamic cache paths** — อ่านจาก manifest แทน hardcoded paths รองรับ game update ในอนาคต
- **คำแปลเดิมครบทั้งหมด** — 7,724 entries เท่าเดิม แก้เฉพาะ 2 entries ที่เกมเปลี่ยน

## มีอะไรใหม่ใน v1.2.0

- **รองรับเกม V3.2.0 hot patch** — อัปเดตตามเกมที่เปลี่ยน DLL (GetLocal count 61 → 63) และฟอนต์ผ่าน CDN
- **แปลเพิ่ม 60+ entry ใหม่** — ระบบ Guild, แผนที่ใหม่ (Heatwave Shores), Relic ใหม่
- **แปล XML strings เพิ่ม 57 รายการ** — ครอบคลุม UI และข้อความระบบใหม่
- **Glossary อัปเดต 110 คำ** — เพิ่มคำศัพท์ใหม่และปรับความสม่ำเสมอ
- **CDN font injection** — รองรับการโหลดฟอนต์ผ่าน CDN ของเกมใหม่ (TMP font cache replacement)
- **ปรับปรุงความสม่ำเสมอ** — ทบทวนคำแปลทั้ง 7,724 รายการ ปรับ trait descriptions 70 รายการ และ voice lines 33 ตัวละคร

## วิธีการทำงาน

ม็อดนี้แก้ไข 4 ระบบหลัก:

**Font Redirection** — font names ที่ลงท้ายด้วย `_TMP` คงไว้โหลด Thai TMP bundle ผ่าน Addressables ส่วน font names อื่น redirect ไป `"Prompt"` (OS font) เพื่อสร้าง DynamicFont ผ่าน `Font.CreateDynamicFontFromOSFont`

**TMP Font Bundles** — clone Unity-built Static TMP_FontAsset (family Prompt) ออกเป็น 8 bundles สำหรับ fonts ของเกม (5 local StreamingAssets + 3 remote cache) แต่ละ bundle มี pre-baked SDF atlas + glyph-pair adjustments

**Pair Adjustments** — embed pair adjustment records เป็น static arrays ในทั้ง TMPFont และ DynamicFont ใช้ char-based linear search ปรับตำแหน่งวรรณยุกต์/สระลอยให้ถูกต้อง

**Translation Cache** — แพตช์เมธอด `GetLocal()` ทั้ง 64 ตัว ให้อ่านคำแปลจาก `clean_thai.tsv` ผ่าน cache แบบ pre-parsed

**FairyGUI Localization** — hook `UIPackage.SetStringsSource` ให้ใช้ `localization_Thai.xml` จาก persistentDataPath ครอบคลุมข้อความ UI ที่ไม่ผ่านระบบ GetLocal/TSV

## วิธีถอนการติดตั้ง

1. **ลบ font**: Control Panel → Fonts → `Prompt Regular` → Delete
2. **กู้คืนไฟล์เกม**: Steam → คลิกขวาเกม → Properties → Local Files → Verify integrity of game files
3. **ลบ cache ม็อด** (ถ้ามี): ลบโฟลเดอร์ `<โฟลเดอร์เกม>\8vJXnINT\AstralParty_INT_Data\com.unity.addressables\AssetBundles` (เกม 3.3.0+) หรือ `AppData\LocalLow\feimo\AstralParty_INT\com.unity.addressables\AssetBundles` (เวอร์ชันเก่า) แล้วเปิดเกมใหม่เพื่อดาวน์โหลด cache ใหม่จากเซิร์ฟเวอร์

## โครงสร้างไฟล์ใน Release

```
├── install.bat              # One-click installer (Run as admin)
├── install.ps1              # Installer script (v1.4.1)
├── fonts/
│   └── Prompt-Regular.ttf   # Thai font (OS font for DynamicFont)
├── data/
│   ├── clean_thai.tsv        # Translation table (8,220 entries)
│   └── localization_Thai.xml # FairyGUI UI translations (1,546 total; 1,522 active)
└── bundles/
    ├── hotupdate_dll/       # Patched DLL (font redirect + cache + pair adjustments + FairyGUI hook)
    ├── localization/        # Thai localization bundle (XML)
    ├── font_cache/          # Thai font cache replacements (remote catalog, 3 fonts)
    └── tmp_fonts/           # Thai TMP font bundles (5 hash-named local bundles)
```

## Known Issues

- **ภาษาไทยบางจุดยังมีสระและวรรณยุกต์ซ้อน**
- **แปลทั้งหมดด้วย AI ถึงจะเกลามาหลายรอบแล้ว แต่ก็ยังพบจุดที่แปลกๆ อยู่**
- **ฟอนต์ไทยบางจุดแสดงผลไม่ชัดและตัวเล็ก**

พบปัญหา? รายงานได้ที่ [Issues](../../issues) พร้อมแนบภาพหน้าจอ

## Disclaimer

ม็อดนี้ไม่ได้เกี่ยวข้องกับผู้พัฒนาเกม ไม่ได้แจกจ่ายไฟล์เกมที่มีลิขสิทธิ์ ใช้ความเสี่ยงของผู้ใช้เอง หากเกมอัปเดต ม็อดอาจต้องได้รับการอัปเดตตาม

## License

[MIT](LICENSE)
