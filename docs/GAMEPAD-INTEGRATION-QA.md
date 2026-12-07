# Stable promotion — 1.2.1

December 7, 2026 (America/Chicago): the user reported no issues with beta4 and
approved promotion to main. This release carries beta4 functionality unchanged;
only release metadata, documentation and the stale aura diagnostic label change.
It includes all beta1–beta4 changes. Companion snapshots remain repository-only
and excluded from the host package. No separate companion release is published.

Historical QA findings below remain useful regression scenarios; they do not
mean the released build has been observed failing those checks. Native secret-aura
and broader controller paths cannot be proved exhaustively by offline fixtures.

# Beta promotion — 1.2.1-beta3

The user approved beta publication after reporting that the alpha has been working
reliably for their friend on the gamepad setup that originally produced blocked actions.
This is additional user-reported live evidence, not a captured exhaustive test matrix.
Mew's Questline combat pass and the user's baseline passes remain recorded below.
Questie combat and native secret-aura edge cases remain open for broader QA.

This beta combines alpha1 with **all** changes from previous beta1/beta2: bare quest-ID
party-progress queries in Core, LiveProgress and Polling, the observer/confirmed-zero
regression checks, the combat handle fix, and the previous beta release notes.
The common combat handle change is included once. No progress changes are discarded.
The host and companion runtime behavior otherwise stays as tested in alpha1.
Companion snapshots remain separate addons and excluded from the host package.

Publication: the `beta` branch workflow checks the combined source and creates the
`1.2.1-beta3` tag for the configured CurseForge webhook. Stable `main` stays unchanged.
The following alpha review is preserved as historical context; its promotion restrictions
are superseded only to the extent of this explicitly approved beta publication.

# Gamepad and tracker integration QA — 1.2.1-alpha1

Checkpoint: December 3, 2026 (America/Chicago). Branch: `alpha-gamepad-integrations`.
Base: stable 1.2.0, commit `939dd87d598e0a7ce04a59a068e7b7104ed68c4b`.
Runtime behavior is private gamepad test4; version/report labels are corrected for this alpha.
This checkpoint does not merge the separate 1.2.1-beta2 quest-progress changes.
The user subsequently requested CurseForge alpha publication. The reviewed checkpoint is
also promoted to the existing `alpha` branch so its regression/auto-tag workflow can
create `1.2.1-alpha1` for the configured CurseForge webhook. Stable remains unchanged.

## Installation and ownership

The repository root is the `SimplyPartyQuests` addon. Companion snapshots live under
`qa/companions/` and are excluded from host packaging by `.pkgmeta`.
Copy a companion folder directly into AddOns when testing it; do not nest it inside the host.
The snapshots preserve companion runtime behavior from test4, with alpha version labels.
They are not changes to either companion's stable release repository.

| Configuration | Required addons | Integration behavior |
| --- | --- | --- |
| Blizzard | SimplyPartyQuests | Host tabs and secure visibility control; native parent changes are prepared outside combat. |
| Questie | SimplyPartyQuests, Questie, PartyQuestieForever | Companion parents Questie's tracker under a normal visibility container; host remains the sole quest engine. Tabbed/sidebar settings belong to the companion. |
| Questline | SimplyPartyQuests, Questline, PartyQuestlineForever | PQF's pane is parented into Questline; Questline retains its root. Companion suppresses host Blizzard writes/combat control and adds its own tab bar. |

Plugin API contract 1 permits only one registered companion. Both companions may be
installed, but only one should be enabled. A rejected second plugin reports a conflict;
automatic selection or arbitration between both companions is not implemented.

## Changes from stable 1.2.0

* Disable the global `ShouldShowMawBuffs` replacement. The alpha neither installs that
  wrapper nor queries aura secrecy. The original native function stays intact.
* Call approved native methods through ordinary `pcall`, rather than treating
  `securecallfunction` as a taint-clearing boundary. Failures are observable in diagnostics;
  this does not make addon-originated native calls trusted.
* Remove native-frame lookup/reparenting from the combat state-driver callback. It now
  changes only its visibility controller and exits when automatic hiding is disabled.
  This is the same TrackerTabs fix already validated in beta2, without its other changes.
* Include regression tests for restricted combat handles and both companion integrations.

## Live evidence

| Area | Reported result | Limits |
| --- | --- | --- |
| Default UI, current test4 | User reported no errors; subsequent baseline reported working. | Full wheel/action/combat matrix was not reported. |
| Questie, current test4 | Tracker renders again after installation repair; user reports no baseline issues. | Questie combat remains unverified in this session. |
| Questline, current test4 | User reports baseline/gamepad working. | User explicitly distinguished baseline from combat testing. |
| Questline combat | Mew reports no issues. | A clean detailed taint capture for that exact successful session is not available. |
| Earlier isolation test2 | Controller test passed with native functionality excluded. | Cannot substitute for restored test4 functionality. |

Questie 12.18.0 and Questline 1.1.17 were the inspected source versions.
Client reported 1.60.1 build 71139, interface 16001.

The empty Questie pane coincided with Questie failing at
`TrackerLinePool.lua:72`, calling an unavailable `TrackerQuestLogButton.Initialize`.
A separate QuestieDB file-loading failure and other addon failures followed the user's
folder copy. Questie rendered again after installation repair. Do not attribute those
failures to the companion or change companion code to conceal failed Questie startup.

The two December 3 taint captures around 22:05–22:06 contain no blocked actions,
PQF references, aura failures, or invalid handles. They cover only about 3–4 seconds
of startup each, not a complete combat/controller reproduction. Absence of those
entries is not proof that every taint path is resolved. Taint logs also do not replace
ordinary Lua error captures.

## Open QA and source-review risks

| Priority | Finding | Next useful check |
| --- | --- | --- |
| High | Disabling the aura wrapper removes a demonstrated taint entry, but the underlying native secret-aura call still exists. | Level up, leave Edit Mode, update scenarios, and cross combat boundaries with default tracker. Capture any native aura failure. |
| High | Native `pcall` preserves caller taint. Accurate failure reporting is not a complete taint fix. | Exercise gamepad wheel, map, menus, quest selection and target/cast actions; capture first blocked action and preceding taint. |
| High | Combat handle fix passed a restricted-handle simulation and default live reports. Native secure execution is not reproduced by mocks. | Repeat pet attack, combat start/end, auto-hide on/off, both tabs and solo/group states. |
| Medium | Questie companion can attach before successful Questie initialization; a failed/hidden root produces empty Objectives beneath visible tabs. | Delayed startup and explicit tracker hide/show; decide later whether readiness diagnostics/fallback are needed. Do not force-show intentionally hidden roots. |
| Medium | Questie integration depends on internal root/profile/frame details. Future Questie updates may change them. | Tracker enable/disable, maps-only, tab/sidebar switches, scale, opacity, minimization, border and drag checks. |
| Medium | Questline uses internal UI fields/methods, including UI.Kit, list, head, Render and PlaceFlyout. Its initial guard checks only part of that surface. | Test missing/changed fields and supported Questline versions; clean rejection before installing overrides may need hardening. |
| Medium | Both companions register before completing all subsequent setup. Contract 1 has no unregister/rollback operation. | Simulate a later initialization failure; verify diagnostic/fallback behavior. A rejected/failed provider may require reload. |
| Medium | Questline reserves 32px above its header by post-hooking PlaceFlyout. Inspected Questline resets topRowH before that hook, but future behavior may differ. | Repeated flyouts, item placement, top/bottom buttons, scale, narrow widths and all themes; look for accumulating gaps or overlap. |
| Medium | Questline queued tab changes and combat collapse are companion-specific; host native controls are disabled there. | Queue/cancel switches, manual collapse, combat exit, minimization, Total view restoration and settings during combat. |
| Low | Questie drag-follow lag was previously deferred by user. | Keep deferred unless it worsens or other changes justify a build. |
| Separate | Earlier report had party transport send failure/retry. It does not explain the hidden Questie root. | Synced log exchange, joining during combat, reconnect, refresh and full snapshot recovery. |

These are confirmed limitations or review risks, not claims that each scenario currently fails.
Quest progress remains host-owned. A companion does not expand the native API's ability to
report non-addon party members' unobserved objective counts.

## Offline validation and limits

Checkpoint result: 37 Lua regression suites and 12 Python tests passed; 37 host package manifest paths passed.

Run `python3 run_checks.py` and `python3 -m unittest discover -s tests -p 'test_*.py' -v`
from the repository root. Requires liblua5.4 for the Lua harness.
Both companion suites are part of the host regression runner and load the checked-in snapshots.
The test fixtures model frames and combat; they do not emulate WoW's native taint engine.

Prior Elune experiments used its actual Lua taint propagation with modeled native aura
and protected-action checks. They demonstrated the global-wrapper entry and retained
caller taint, not complete native gamepad compatibility.

## Before promotion

Keep this alpha separate from stable. Verify Questie combat and the original controller
wheel reproduction with restored native functionality; cover the high-priority aura/native
paths above and collect a focused log if a fault returns. Reconcile this branch with the
existing beta line intentionally before choosing a release version. No stable promotion
is implied by this checkpoint. CurseForge publication is alpha only.
