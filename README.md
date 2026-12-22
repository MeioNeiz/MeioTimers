# Meio Timers

See how long your DoTs and crowd control have left, as bars you can put anywhere on screen.

For WoW Forever. Does one job: countdowns for your spells and debuffs.

![A warlock's target. Before: the target frame with four small debuff icons and no times. With
Meio Timers: a gold bar for Fear with 10 seconds left, then violet bars for Bane of Agony,
Corruption and Immolate, soonest to end first](docs/before-after.png)

**This is the first version.** The target and focus bars are on; the rest starts off, each with
its own switch in `/timers`. The Test button there shows samples without a fight.

## What it does

- Target bars: your crowd control in gold on top, your DoTs in violet below, soonest to end
  first. Other players' spells stay out
- Focus bars: the same for your focus, for the mob you keep feared or banished
- Big debuffs on you (starts off): up to six icons with the time left and a border in the
  dispel colour

![Three big debuff icons on you, a frost effect, a curse and a stacking poison, each with its
seconds left and a coloured border](docs/debuffs.png)

- "Fear ends in 3" in the middle of the screen (starts off: `/timers alerts on`), with a
  sound if you like
- Cooldown numbers (starts off): Blizzard's own numbers on your action buttons, outlined and
  bigger

## Good to know

- WoW Forever hides mobs' auras from addons in combat, so the game itself draws the bars.
  "Ends in 3" is timed from your cast: in a fight it can't see a resist or a Fear that broke
  early, the bar can
- The sound also plays when another player's Fear (or the same spell as yours) ends on your
  target or focus: the game can't tell them apart

## Which Meio addon do you want?

- **Meio Timers**: how many seconds are left, on bars you place yourself
- **[Meio Nameplates](https://addons.wago.io/addons/meioplates)**: how much damage is still
  coming and how many hits to kill, on the mob's nameplate, plus a small crowd control timer
  there for warlocks and mages
- Proc alerts (Nightfall and the like): neither. Meio Timers never reacts to a proc

## Settings and commands

Settings: Esc > Options > AddOns > MeioTimers, or `/timers`. New extras start off.

- `/timers test`: sample timers and an alert for 10 seconds
- `/timers unlock`, `/timers lock`: drag the bars and icons, then fix them in place
- `/timers bars|focus|debuffs|alerts|soon|sound|numbers on|off`: one part
- `/timers width <n>`, `/timers height <n>`, `/timers grow up|down`: how the bars look
- `/timers reset`: put the frames back
- `/timers probe`: what the game lets it read, for bug reports
- `/timers help`: every command (`/meiotimers` works too)

## Install

Use your addon manager (CurseForge, Wago), or unzip a GitHub release into
`World of Warcraft\_forever_\Interface\AddOns` and restart WoW fully.

## Feedback

Bugs, ideas or just a thumbs up: leave a comment on the CurseForge or Wago page you got it from. [GitHub issues](https://github.com/MeioNeiz/MeioTimers/issues) are welcome too.

## More Meio addons

[Meio Trainer Compare](https://www.curseforge.com/wow/addons/trainercompare) | [Meio Next Stop](https://www.curseforge.com/wow/addons/leavebutton) | [Meio Auto Rank](https://www.curseforge.com/wow/addons/meio-autorank) | [Meio Meter Hover](https://www.curseforge.com/wow/addons/meterhover) | [Meio Map](https://addons.wago.io/addons/meiomap) | [Meio Alts](https://addons.wago.io/addons/meioalts) | [Meio DPS](https://addons.wago.io/addons/meiodps) | [Meio Nameplates](https://addons.wago.io/addons/meioplates) | [Meio Hub](https://addons.wago.io/addons/meiohub) | [Meio Pets](https://addons.wago.io/addons/meiopets) | [Meio Stats](https://addons.wago.io/addons/meiostats) | [Meio Bags](https://addons.wago.io/addons/meiobags) | [Meio Fixes](https://addons.wago.io/addons/meiofixes) | [Meio Flight Times](https://addons.wago.io/addons/meioflighttimes) | [Meio Tooltips](https://addons.wago.io/addons/meiotooltipfold) | [Meio Autorun](https://addons.wago.io/addons/meioautorunturn) | [Meio Mail](https://addons.wago.io/addons/meiomail) | [Meio TSM Browse](https://addons.wago.io/addons/tsmbrowse) | [Meio Shards](https://addons.wago.io/addons/meioshards) | [Meionomics](https://www.curseforge.com/wow/addons/meionomics) | [Meio Spike Check](https://addons.wago.io/addons/meiospikecheck) | [Meio BiS Extras](https://addons.wago.io/addons/meiobisextras) | [Meio Buff Thanks](https://addons.wago.io/addons/meiobuffthanks) | [Meio Flare Fixes](https://addons.wago.io/addons/meioflarefixes) | [Meio Flare Questie](https://addons.wago.io/addons/meioflarequestie) | [Meio QoL](https://addons.wago.io/addons/meioqol) | [Meio Deaths](https://addons.wago.io/addons/meiodeaths) | [Meio Ding](https://addons.wago.io/addons/meioding) | [Meio Dungeons](https://addons.wago.io/addons/meiodungeons) | [Meio Errors](https://addons.wago.io/addons/meioerrors) | [Meio Escort](https://addons.wago.io/addons/meioescort) | [Meio Notes](https://addons.wago.io/addons/meionotes) | [Meio Quests](https://addons.wago.io/addons/meioquests) | [Meio Rares](https://addons.wago.io/addons/meiorares) | [Meio Rolls](https://addons.wago.io/addons/meiorolls) | [Meio Guild Race](https://addons.wago.io/addons/meioguildrace)

## Licence

[MIT](LICENSE)
