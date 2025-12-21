# Hunter Ranged Speed for WoW TBC Classic Anniversary (PTR)

**⚠️ Early Development** - This addon is in active development. Features and name may change.

A minimalist addon for **WoW The Burning Crusade Classic Anniversary (PTR)** that displays your ranged weapon attack speed for Hunters.

## Installation

1. Download the addon
2. Extract the `HunterRangedSpeed` folder to `World of Warcraft\_classic_era_ptr_\Interface\AddOns\`
3. Restart WoW or type `/reload`

## Usage

Type `/hrs` to open the configuration menu.

## Current Features

- Real-time attack speed display
- Customizable text and background colors
- Adjustable number size (16-40)
- Transparent background option
- Lock position to prevent accidental movement
- Saves your settings between sessions
- **Debug mode** - Track haste buffs and speed changes
- **Intelligent buff tracking** - Monitors relevant haste buffs (Bloodlust, Rapid Fire, Drums, trinket procs, etc.)
- **Active cooldown buffs display** - Shows active haste buffs with remaining duration
- **Optimized performance** - Efficient event-based updates

## Configuration

**Text Color** - Change text color and opacity

**Background Color** - Change background color and opacity (hidden when transparent mode is active)

**Show 'Speed:' label** - Toggle the "Speed" label below the number

**Show buff icons** - Toggle the display of active haste buff icons with duration timers

**Lock position** - Lock the frame to prevent moving it

**Transparent background** - Make the background fully transparent

**Number Size** - Adjust number size from 16 to 40

**Debug mode** - Enable debug messages to track buff changes and speed updates

**Reset to Defaults** - Restore original settings

## Requirements

- WoW The Burning Crusade Classic Anniversary PTR
- Hunter class only

## Commands

- `/hrs` - Open configuration
- `/hunterrangedspeed` - Open configuration

## Notes

- Only works on hunters
- Shows "--" when no ranged weapon is equipped
- Drag the frame to move it (unlock first if locked)
- Updates are event-based (equipment changes, buff gains/losses) with a 0.5s fallback timer
- Debug mode shows detailed information about buff changes and speed updates
- Active cooldown buffs are displayed with remaining duration in real-time

## Tracked Haste Buffs

When debug mode is enabled, the addon tracks and reports the following haste buffs:

| Spell ID | Buff Name | Category             |
|----------|-----------|----------------------|
| 3045 | Rapid Fire | Hunter Ability       |
| 6150 | Quick Shots | Hunter Ability       |
| 20554 | Berserking | Racial (Troll)       |
| 2825 | Bloodlust | Raid Buff (Horde)    |
| 32182 | Heroism | Raid Buff (Alliance) |
| 35476 | Drums of Battle | Leatherworking       |
| 351355 | Greater Drums of Battle | Leatherworking       |
| 33807 | Abacus of Violent Odds | Trinket Proc         |
| 34775 | Dragonspine Trophy | Trinket Proc         |
| 28507 | Haste Potion | Consumable           |

## Screenshots

### Speedometer

<p style="text-align:center;">
  <img src="images/speed.png" alt="HUD mostrando velocidad" width="200" />
</p>

### Speedometer color picking

<p style="text-align:center;">
  <img src="images/speedometer-color.png" alt="HUD mostrando velocidad" width="500" />
</p>

### Active Haste Buffs

<p style="text-align:center;">
  <img src="images/active-haste-buff.png" alt="HUD mostrando velocidad" width="400" />
</p>

### Options

<p style="text-align:center;">
  <img src="images/options.png" alt="Menú de configuración" width="500" />
</p>

## WoW Script API References

**Show Interface version:**
```
/run print(select(4, GetBuildInfo()))
```

**Enable LUA errors display (in\-game window):**
```
/console scriptErrors 1
```

**Disable LUA errors display:**
```
/console scriptErrors 0
```

## Contributing

Feedback and contributions are welcome! This is a work in progress.