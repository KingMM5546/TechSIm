# Second bay • world contract

Local art and route prototype for the approved V01, V02, V03 and V05 references. Godot 4.7.2 Compatibility. Keep the original garage, HDR, street, character and equipment resources unchanged. The new screens, furniture and service cell use shop fabrication primitives and the same locally available material scans. +Y is up, +Z is the front of a cabinet, origin at the old floor center in metres. World geometry uses world coordinates. Movable geometry uses its lower center as origin.

## Plan and targets

```
                   X -5.50                  +5.50                 +13.70
Z -4.50     ┌──────────────────────────────────┬────────────────────────┐
            │    Shelf → Workbench → Phone     │    Drafting bench      │
            │          keep aisle free    ───→    ←──   service rail    │
  -2.30     │               brass threshold ─→    ←──       ░            │
            │Drop       ↑                      ├──          ░            │
      0     │         spawn                    │           ░  arm cell  │
            │Pickup     ↓             sofa     │           ░            │
            │                                  │           ░            │
            │          movable spots   arcade  │  product rack   cases  │
  +4.50     └──────────────────────────────────┴────────────────────────┘
```

* Same 3.5 m/s walk, 0.28 m radius and 1.8 m tall capsule. No camera turns, teleporting interactions or door loading. The cell and powered equipment are physical obstacles. Earned fittings appear from shop state. Without expansion the east wall remains solid. With expansion the only opening is the threshold near (5.50, -2.30).
* Keep the pickup, drop-off, shelf, workbench, supply and sofa routes connected. Reach each new station on foot within 2 m. Aim toward it within the existing 50 degree tolerance. Reach the next station using a walk under 12 m between phone, design, service, shipping or back through the opening. Block walks through all other walls. Test both sides of the gate, nearest service approaches, a full loop, the return path, and collision at fixed and movable objects. Furniture layouts must keep at least 0.90 m of clear threshold access. Only furniture pads are valid.
* Keep one device per job throughout shelf, handoff and cell movement. No workstation hand meshes in bench mode. Keep held objects in the movement capsule within the unoccupied HUD area. Trigger robot motion only from current shop state, with written states and a reduced-motion configuration. No gameplay point multiplier for room layout.
* Playtest the sofa view, arcade and dog from the ordinary walk camera. Record paired views of the workshop before and after expansion, movement traces, configuration and known limitations. Captures are author tests, not creator comfort or independent sign-off.

