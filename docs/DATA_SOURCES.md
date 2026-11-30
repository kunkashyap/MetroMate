# MetroMate — Data Sources & Integrity Policy

## 1. Operating Policy

MetroMate adheres to strict data transparency guidelines:
- **No invented operational information**: Live train arrivals, disruptions, and fares are never fabricated.
- **Clear data labeling**: Every piece of information rendered in the UI carries an explicit status indicator.

---

## 2. Status Label Reference

| Label | Meaning | Visual Chip |
|---|---|---|
| `verified` | Confirmed from official DMRC records or on-site survey. | Green chip |
| `estimated` | Calculated via routing engine / schedule averages. | Amber chip |
| `community` | User-submitted, unverified crowd or incident report. | Teal chip |
| `demo` | Synthetic pilot fixture used for initial MVP demonstration. | Gray chip |
| `static` | Published static timetable/schedule. | Blue chip |

---

## 3. Pilot Station Coverage

Initial pilot dataset covers 5 key Delhi Metro stations:
1. **Rajiv Chowk** (Yellow & Blue Line interchange)
2. **Kashmere Gate** (Red, Yellow & Violet Line interchange)
3. **Hauz Khas** (Yellow & Magenta Line interchange)
4. **Central Secretariat** (Yellow & Violet Line interchange)
5. **Millennium City Centre Gurugram** (Yellow Line southern terminal)

All coordinates, facilities, and exit notes in the pilot dataset are tagged with `verification_status = 'demo'` until surveyed and verified against official DMRC publications.

---

## 4. Map & Tile Attribution

Map layers utilize OpenStreetMap data under the Open Database License (ODbL).
- Map data: © OpenStreetMap contributors
- Tile hosting: Standard OSM tiles respecting open tile access policies
