# DungeonChromie

## 1.11.4

- Players who join after a recorded boss kill can follow the group's timer. When DungeonChromie confirms they missed the kill, it excludes them from individual scoring and shares that information with other addon users.
- Entering during an active boss encounter or detecting more defeated bosses than the run recorded marks the partial clear as practice. Players who arrive before the first boss kill can still earn credit.

## 1.11.3

- When a player's specialization is unknown, DungeonChromie estimates it from the talent branch with the most points. The ≈ symbol marks an estimate. Confirmed specializations take priority, and a tie leaves the specialization unknown.
- Estimates also appear in older runs with saved talent trees and can be made from an inspected teammate's talents even if they do not use DungeonChromie.

## 1.11.2

- Saved runs and boss details now show class-colored damage and healing bars with exact totals. Players are sorted by damage, and each column scales to its highest value.
- Hover over a player's row to see their race, specialization and level. Right-click the row to view their saved talents.

## 1.11.1

- Fixed missing damage and healing in saved runs when Details! displayed a fight in WoW Forever but its classic combat history had no entry. DungeonChromie now reads Forever's combat sessions and retries when the final numbers arrive after a kill.
- Run totals include earlier attempts. Selecting a defeated boss shows damage and healing for the successful attempt when DungeonChromie can match it to the recorded kill.

## 1.11.0-beta1

- Right-click a player in a saved run and choose **View talents** to see all three class trees, points spent in each branch, talent ranks and prerequisites. Older records with only learned talents still open as a list.
- DungeonChromie captures your own build at the start and automatically inspects nearby group members outside combat. A player's own shared build takes priority over an inspection.
- When a group member has Details! Damage Meter and DungeonChromie, recorded damage and healing are automatically shared with the run. Open the run for player totals including wipes, or select a boss for the recorded killing attempt.

## 1.10.0-beta1

- Upper Blackrock Spire now supports raid groups of up to ten players. A pull from either subgroup starts the shared timer.
- Defeating General Drakkisath records the full roster and awards individual credit to all members of an eligible run. Shared UBRS records include all ten players.

## 1.9.3-beta1

- The death counter now counts a party member's death only when the addon can confirm they died inside the dungeon. Entering as a ghost after dying outside does not add a death.

## 1.9.2-beta1

- Fixed a bug that could delay the timer until the first boss when WoW restricted access to the combat log. Entering combat inside the dungeon or detecting a fight involving a visible party member or pet now starts the shared timer on regular enemies.

## 1.9.1-beta1

- Removed the manual Start button. The first detected attack involving the party and a dungeon enemy, or the start of a boss encounter, now starts every run automatically.
- The timer panel shows the fastest known clear when available and tells the party it is waiting for the first combat.

## 1.9.0-beta1

- Expanded the entrance radius to 100 yards. After a witnessed entry into a fresh dungeon, the party can start farther inside with everyone within 50 yards of the player clicking Start.
- In every supported dungeon, the first observed pull after a witnessed fresh entry can start the ranked timer anywhere inside, even while the party is spread out. Regrouping keeps the original start time.

## 1.8.0-beta1

- The timer starts automatically on the first attack between a dungeon enemy and a party member or pet, or when a boss encounter begins.
- Missing party members no longer force an automatic start into practice mode. Manual starts still require everyone to gather.
- Late arrivals can sync to the original start time. The full party earns credit for eligible runs, including the time spent waiting for teammates.
- Fixed a temporary combat flag that could leave a dungeon stuck in practice mode after the group left combat.

## 1.7.0-beta1

- Dungeon cards are sorted by fastest known ranked time. Dungeons without a ranked time follow in ascending order by minimum level.
- Added a dark background and larger gold text to make dungeon records easier to read.
- A skull icon shows party deaths on the timer, in the group leaderboard and in run details. New runs share this count with other players. Older runs leave it blank.

## 1.6.1-beta1

- Fixed an issue where taking a few steps inside a dungeon could force a fresh run into practice mode.
- After detecting a portal crossing, DungeonChromie retries delayed position checks and uses saved entrance locations when available. If coordinates are hidden, it estimates up to 50 yards of travel from movement speed.
- If speed is also unavailable, stop within five seconds of cumulative movement to start a ranked run. You can wait as long as needed while standing still.

## 1.6.0-beta1

- Each of the 35 dungeons and wings now shows its recommended level range. If any party member starts above the maximum, the run is practice. Leveling up after the timer starts keeps the run eligible.
- Previously saved runs with over-level or unknown-level members remain available in history. Only eligible runs count toward records, route targets and individual scores.
- When a normal dungeon reports no boss count, a group can start a ranked run near the portal if DungeonChromie observed the entry. Known boss kills and combat before the start still block ranking.
- The timer shows the reason for practice before and during the run. Loading inside a dungeon can now use a saved entrance position on the same floor to verify the start.

## 1.5.2-beta1

- You can now start a ranked run within 50 yards of the dungeon entrance while your party gathers.
- The timer rechecks boss progress while you wait and when you start, so a delayed update after the loading screen can make a fresh run eligible.
- Entrance checks can use positions on the same dungeon floor when world coordinates are unavailable. If coordinates are missing on entry, the addon checks again after half a second while you remain still.

## 1.5.1-beta1

- Loading the addon inside a dungeon can now qualify for the rankings. Gather at a previously observed entrance and press **Start** when the game reports all bosses alive. The timer starts on the click.
- On a first visit or when position data is unavailable, a nearby party member who can verify the entrance can start the shared ranked timer. Each newly loaded client still checks boss progress and combat.

## 1.5.0-beta1

- Start the timer on shared maps without choosing a wing. The final boss identifies the wing. If you selected another wing, you can confirm the correction and keep the time of the kill.
- See the final boss before starting and when hovering over the wing selection button.
- A roster change now shows an unranked notice during the run. Boss splits match equivalent encounter and creature IDs across client languages.
- Reduced the minimap button from 31 to 24 UI units to fit the minimap.

## 1.4.0-beta1

- Party chat announces the start of a dungeon run, the name of each defeated boss, and the final clear time.
- In **Settings**, choose which of the three announcements your addon sends. All are enabled by default and your choices are saved across characters.

## 1.3.1-beta1

- Any party member can start the shared timer. Simultaneous clicks use one start time, and every member of a ranked party earns individual credit.

## 1.3.0-beta1

- Individual scores now update as local and shared records arrive. Once five distinct parties have cleared the same recorded encounters, the median of their best times replaces the preset scoring target for that route.
- Earlier clears can gain or lose points as the route target changes. Each character keeps their highest current score per dungeon or wing.

## 1.2.1-beta1

- The timer shows how many party members are together inside the entrance. You can buff, leave to summon, and regroup before the clock starts.
- Once everyone is present, the leader clicks **Start** to give the party a shared start time. Starting combat before the signal makes the attempt practice only.
- Times measured from the party start use separate standings from the previous entry-timed beta.

## 1.2.0-beta1

- Ranked time starts on dungeon entry. Clicking **Start** confirms participation and includes earlier time and boss splits. Reloading retains the original start.
- Gather together outside the portal before entering. A late join or an entry without fresh-instance evidence is practice only. The addon checks boss progress or a recent named instance reset when progress is unavailable.
- Entry-timed leaderboards and individual points use a separate record pool. Pre-1.2 times stay archived on your account.

- Open a group run and select **Same bosses** to compare times across groups that defeated the same recorded encounters in any order. Select **Race this route** inside the dungeon to chase the fastest matching group.

## 1.1.0-beta1

- Click **Start** inside a dungeon when your party is ready. The timer and boss splits begin at that moment. You can dismiss the prompt for a casual visit and bring it back from the minimap.
- Blackrock Depths now has **Emperor Run** and **Full Clear** leaderboards. The 200-point targets are 60 minutes to defeat the Emperor and 120 minutes to finish all 19 required encounters.
- A qualifying full clear appears on both boards. Only your highest BRD score contributes to your individual total. Existing runs qualify when their recorded boss splits confirm the required encounters.

## 1.0.0-beta2

- Individual points now compare each clear with a fixed target for its dungeon or wing. Existing records use the new scoring automatically. Open a dungeon card to see the target for 200 points.

## 1.0.0-beta1

- First public beta for World of Warcraft: Forever. Click the minimap hourglass or type `/dchromie` to browse group records for 35 dungeons and wings.
- Race the fastest group in your known records with any party composition. The timer starts on entry and shows the last defeated boss’s name and portrait. When the record includes that boss, the timer shows how far ahead or behind you are.
- Open a group’s time to see each player’s class, race, specialization and level. Boss splits show when each boss fell and how long the fight lasted when its start was recorded.
- The individual leaderboard adds up each character’s best score per dungeon. Beating your previous time improves that dungeon’s contribution.
- Runs are saved locally and exchanged with other DungeonChromie users in your party, guild and nearby. Records you receive can become the target for your next run.
