# Party Quests Forever

<img src="docs/project-icon.png" alt="Party Quests Forever icon" width="512">

[Full-size artwork](docs/artwork/PartyQuestsForever-adventure.png)

Track party quests and available objective progress in **WoW Forever 1.60.1**.
Choose a Blizzard-styled tracker sidebar or a separate resizable window, combine shared quests, and group quests by player and zone.

## Current build

**Beta 1.2.3-beta1** fixes quest-chain popups appearing while using Shift over bags or other UI. Hovers now follow actual mouse focus; an old quest row or a row behind another window cannot open the panel. The stable release remains 1.2.2.

**Stable 1.2.2** adds compact, scrollable quest-chain panels with clear **You / party member** positions and **2 steps ahead**, **1 step behind**, or **Same point** comparisons. Corrected Forever chain links and titles include Arugal's Folly and its added step; chapter quests and parallel prerequisites remain grouped without inventing a linear order.

Hold **Shift** over a quest, then move into the panel while holding the modifier to scroll. Under **Quest-chain hover**, choose Shift/Ctrl/Alt/Always/Off and **Docked to pane (default)** or **Tooltip area**. Tooltip area follows the normal tooltip anchor, including Edit Mode placement. Player headings and full quest titles wrap within a panel capped at 300 UI pixels wide. The separate window and both tracker companions use the same host feature.

Shared-log and shareable-offer links show **You: 2 steps ahead/behind** beneath each quest, calculated separately for every recipient. Their chain hovers compare your current log with the named sender's snapshot, including senders outside your party. Select quests and Open shareable lists support the same configured chain hover. Missing or unreadable active progress is not guessed as ahead/behind.

[Full 1.2.2 release notes](docs/RELEASE-1.2.2.txt)

**1.2.1** adds missing-party-member names to the quest-sharing list, improves gamepad compatibility, fixes combat tracker handles, and retrieves existing shared objective counts through native progress queries. Status lines update without clearing selections. Questie and Questline companions remain separate addons.

Previous **1.2.0** changes:

**1.2.0** adds a separate **Party members** section and compact controls. **Collapse all** first closes individual logs; a second click hides names into a slim count bar. **Expand** restores names with logs closed. **Expand all** restores names and expands their logs, quest details and own-progress rows. Shared quests retain their own expansion states. Share, Refresh and Settings use matching framed buttons.

A complete bundled-category audit restored 257 skipped class/profession/other sort assignments, including the Paladin quests Making Repairs and Diplomatic Incident. Live category values of zero now fall back to bundled data. This release also provides the small plugin API required by the separately installed Party Questie Forever companion; the companion is not included in the normal addon.

In **Settings → Tracker layout**, choose **Tabbed** (the default) or docked **Side by Side**. Tabs share the default tracker area and follow its size and scale. The tab choice is saved; switching tabs or layouts during combat is queued until combat ends, with an asterisk on the pending tab. Combat auto-hide leaves the tabs accessible and restores the selected view afterward. Both tabs remain available while solo and after leaving a party, without a minimap click. The Party Quests tab shows the empty-party message until grouped. Minimap clicks switch tabs; Hide selects Objectives without removing the tabs. Tabbed mode has no extra Party Quests button in Blizzard’s All Objectives header. Questie keeps its current docking behavior.

**Refresh** reconciles the current roster, rereads your log, requests fresh full PQF logs and starts new game-API discovery. Buttons show Working/Queued, with chat messages reporting start and results. Unknown or unavailable data retains the last known log; zero API matches do not prove an empty remote log.

Choose **Beside the active quest tracker** to dock beside Questie when its tracker is enabled, or beside Blizzard when Questie's tracker is disabled. The party pane follows Questie's position, size and scale using read-only screen geometry. Choose left/right and width under Tracker layout; if your chosen side has too little room, the other side is used without changing your preference. Separate-window mode remains available, and is the fallback when Questie's tracker is hidden, unavailable or neither side has room. Your requested display mode is preserved.

The docked pane has a compact heading and independent collapse/scrolling. Its **... menu** (also available by right-clicking the heading) contains Share, Refresh and Settings. It follows Questie's rendered backdrop color, opacity and border, including hover fades and zero opacity, plus overall tracker transparency. The header font follows Questie; the Blizzard header bars are hidden in Questie mode. The visible background edges join without a padded gap. Automatic display remains party-only; opening it manually while solo starts as a compact heading. Its + button opens the empty-party view, and − closes it again. Solo expansion is kept separate from your saved grouped collapse preference. Combat auto-collapse affects only our pane, and you can reopen it during combat; Questie's tracker keeps its own controls. Native tracker refresh pauses while Questie owns the tracker; native Blizzard combat controls remain paused whenever Questie is loaded.

Sharing is available from the active tracker, the Questie **... menu**, the separate window and Settings. The map has no Party Quests button. The separate window keeps only Share and Refresh in its action row; grouping and docking choices are in Settings.

QuestieDB is optional and supplies fallback quest names and zones; native information takes priority. Private Questie progress and network protocols are unused. Questie settings are never changed.

This release uses the existing `SimplyPartyQuestsDB` settings. Earlier alpha settings stay in their separate `SimplyPartyQuestsAlphaDB` table and are not imported or overwritten. Install one version at a time in the `SimplyPartyQuests` folder.

[Compatibility audit](docs/QUESTIE-COMPATIBILITY.md) · [Live test observations](docs/QUESTIE-LIVE-TESTS.md) · [Release notes](docs/RELEASE-1.2.2.txt)

## Quest offers

Open **Share quests → Open shareable**. This uses the same checkbox list as Select quests, filtered to quests in your own log that the client marks shareable and at least one party member is not currently on. Hover a title to see which known members are missing it. Only recent complete addon logs prove absence; unavailable or stale logs do not. No completion-history or prerequisite lookup is used for this list.

Select the quests to offer, then **Share to chat** or **Copy Share link**. Both players need beta13 or newer and must remain in the same party. The recipient opens the offer list and clicks **[Request share]** on a quest. The owner rechecks the published selection, current party membership, ownership and native shareability, then attempts the normal party quest share. Normal acceptance requirements still apply, and native sharing may offer the quest to other eligible party members as well.

Combat defers sharing to an owner confirmation. If the automatic native call fails or records a blocked action, a **Share quest** confirmation appears on the owner; subsequent requests use confirmation for that session. The original quest-log selection is restored. If that confirmation is also rejected by the client, use the normal quest-log Share Quest button. Native attempts are reported as attempts, not proof of delivery or acceptance. The user's subsequent beta13 reports recorded two native share attempts on the owner and matching acceptance events/current quests on the recipient. This supports that tested automatic path; other restrictions still apply.

Offer links expire after 15 minutes, share the six-published-link limit with snapshots, and contain selected titles without objective/completion details. Old full-log, selected-log, Copy and Import behavior remains available. Offers use character chat; they do not add Battle.net request routing or Questie interoperability.

Beta14 adds requester eligibility feedback. Quests with known failed acceptance checks are grey and marked **Not eligible**; hover for the reason, or click to display it above the list. Clicking rechecks the current character before sending any request, so gaining a level or changing quest state does not leave a cached row permanently blocked. Checks include available level/race/class rules, prerequisite and completion/chain rules, active ownership and the client-reported quest-log capacity. Unknown custom quests, unavailable history, repeatable availability and unverified profession/reputation rules remain **Check requirements**, rather than being treated as proven failures. Normal game acceptance still decides those cases.

These checks run on the requester. They do not change the publisher's Open shareable list or require party-member completion history. Only the requester needs beta14 for the new notices; beta13 owners remain protocol-compatible. An offer is reusable by multiple current party members for up to 15 minutes from creation while the owner remains online. Reloading the owner or exceeding the six-published-link limit can invalidate it earlier; ownership, shareability and party membership are rechecked per request.

## Share-window appearance

Beta15 applies the approved parchment quest-dialog treatment to the sharing chooser, received logs/offers, Copy/Import and owner share confirmation. Dark brown quest text, green completion text, native quest icons and red eligibility reasons are readable against parchment. The selected Full log, Select quests or Open shareable mode is highlighted. Copy and Import retain a distinct bordered input field. Unavailable offer rows show the reason beneath the title as well as on hover/click. All share dialogs remain draggable and are clamped to the screen.

The theme uses client quest artwork and retains the existing native button/close-frame trim. It does not reskin Blizzard's actual NPC quest dialog, objective tracker, Settings or the general diagnostic report. Link lifetime, eligibility rules and sharing protocols are unchanged.

## Chat destinations and copied Battle.net links

Beta16 adds a parchment **Share to chat** destination popup. Choose **Current chat / whisper** to preserve the original conversation, including WIM or Battle.net. Alternatively choose Party, Guild, Say, Yell, or a joined numbered chat channel. The channel list reflects the character's current channels; unavailable group/guild/channel choices are disabled and membership/number/name are rechecked when clicked. The link opens in the chosen Blizzard chat entry; press Enter to send. Cancel returns to the chooser with its selections and draft intact.

Choosing a public destination starts a fresh public draft and never copies a private whisper's text. If the public chat entry already contains text, send or clear that draft first, or choose Current chat / whisper. Nothing is posted automatically.

Copied full/selected log markers in native Battle.net messages now become clickable and use the sender's Battle.net data route when their active WoW character matches the encoded original publisher. Forwarded copies retain the original character rather than requesting the forwarding friend's log. Importing a copy already observed through Battle.net preserves its route. Copied offers can be displayed in Battle.net text but still use same-party character communication and all existing eligibility guards.

## Install

The addon folder must be named **SimplyPartyQuests**. Put this repository's addon files directly inside `Interface/AddOns/SimplyPartyQuests/`, so `SimplyPartyQuests.toc` sits directly inside that folder. A GitHub source ZIP's repository-named wrapper must be renamed appropriately.

Stable and beta keep their existing settings. This alpha starts with independent settings. Replace files and `/reload`; a first installation may need a full client restart.

Open **Esc → Settings → AddOns → Party Quests Forever** for the full settings controls directly in that pane. Right-clicking the minimap button, tracker Settings actions and `/spq` open the same category. There is no extra settings launcher or separate settings window. Open PQF sharing windows retain their selections and drafts.

Native party quests show **Ready** when the member's reported progress completes every known requirement, even without an explicit turn-in flag. Unknown or partial progress remains unmarked.

Progress queries and sidebar text update during combat. You can expand or collapse players, zones and quests, toggle the party pane, and reopen it during combat. These actions rebuild the addon panel from known data. Discovery, membership checks and native tracker repair wait until combat ends. Client restrictions still affect available data.

The party sidebar background follows the Objective Tracker opacity in Blizzard Edit Mode. It also follows the tracker's live fonts, size, outline, shadow, colors and scale. Appearance changes reflow rows outside combat.

When Blizzard's tracker is empty or hidden, the party pane uses a compact **Party Quests** header at the tracker position. Empty quest sections are omitted.

The party pane shrinks to its contents and expands up to the Objective Tracker height set in Blizzard Edit Mode. Longer lists scroll; there is no separate sidebar height setting.

Ready tags and turn-in text are bright green. Guarded Blizzard tracker refresh defaults on for new or unset preferences; explicit off settings are preserved. It requests redraws only for confirmed numeric mismatches outside combat, checks the result, and pauses after blank or unverifiable results. Settings can disable it.

## Quest-log links

Share now offers **Full log** or **Select quests**. Choose one or more quests, then use **Share to chat** or **Copy Share link** to share those entries and their objective progress. Cancel or Escape restores the original chat draft.

Click **Share** in the tracker, **Share quests** in the Questie **... menu**, **Share quest log** in the separate window, or use Settings → Tools. It inserts a snapshot link into your current chat draft for you to send. Compatible recipients click to inspect the active quests and objective completion. This is a timestamped snapshot, not lifetime completion history or a live view.

Character chat, WIM and Battle.net whispers are supported. The owner must remain online with the addon for first fetch. Battle.net requires a compatible WoW session and uses its own data route for cross-faction/realm sharing. Not every UI/client/server combination has been tested.

## Documentation

- [Installation, controls and troubleshooting](README.txt)
- [Changelog](CHANGELOG.txt)
- [CurseForge listing copy](docs/CURSEFORGE.md)
- [Release checklist](docs/RELEASE-CHECKLIST.md)
- [Chat integration notes](docs/chat-compatibility.md)

The `.pkgmeta` file sets `package-as: SimplyPartyQuests` to preserve the install folder when a CurseForge-compatible packager is configured. It does not publish a release by itself.

## License and credits

Created by Wolfie. Project code is GPLv3. Static fallback data derives from QuestieDB and historic Questie contributions. The full [upstream notice](third_party/QuestieDB-NOTICE.txt) and [licensing statement, including its historical contributor caveat](third_party/QuestieDB-LICENSE.md), are retained. This addon is not affiliated with Questie. The project icon is original artwork.

## Audit record

See [the beta5 cleanup record](docs/CODE-CLEANUP-1.1.7-beta5.md) for removed UI/code, retained compatibility paths and package-size measurements. The [earlier beta10 audit](docs/AUDIT-1.1.6-beta10.md) remains available as history.

## Ready quest XP

Ready quest title rows show a right-aligned XP reward without expanding the quest. Rewards use the client value for your character, not a party member’s level. Unknown and zero values are omitted; no quest selection is changed. Titles wrap within the remaining width. Rewards refresh with level/difficulty changes and normal view updates.
