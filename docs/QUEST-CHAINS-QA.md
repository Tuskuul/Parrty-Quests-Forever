# Hover-focus correction (1.2.3-beta1)

User reported Shift used for bag actions opening quest data away from quests. The regression reproduces a missing OnLeave after an unmodified hover, followed by Shift over a bag item; it fails before the fix and passes after it. Further cases cover covered-row rebinding, release/repress away from the source, hidden-panel geometry, stationary modifier activation, scroll-frame/scrollbar descendants, Ctrl/Alt/Always modes, missing/error/forbidden focus reads and older focus APIs. Panel-transfer grace is limited to a panel already visible for the same hover context.

Only PQF-owned hover state and read-only focus queries change. Both companion views and shared-log rows use the host helper. Full offline regression and package checks pass; in-game bag/tooltip overlap validation remains pending.

# Stable 1.2.2 promotion

The user reported the current beta working well and requested full-release promotion on December 19, 2026. The release retains beta6 behavior, updating release metadata and consolidating the notes below. The beta records are historical and describe their respective implementation stages.

Release validation: 39 Lua regression suites, 15 Python tests, source syntax and package manifest checks. The offline PTR audit also exercised these suites with restricted API traps, simulated secret-name guards, and Blizzard build 71567's actual MawBuff helper with mocked engine returns. No full PTR client, controller input or engine taint test was available; 1.60.2 support is not asserted by this promotion.

# Beta5 relative position badges and corrected progression data

The user requested clear numerical ahead/behind indicators and highlighted that QuestieDB already contains the chain data. The previous extractor read base acceptance records, marked any eligibility correction uncertain, and discarded those entire records during chain building. That removed valid progression when only an unrelated restriction changed, and missed actual chain corrections and added records. Acceptance safety remains untouched; chain metadata is now generated independently.

QuestChainData.lua and regenerated names apply base data followed by generated-base, trace and authored Forever static corrections from the pinned QuestieDB revision. Chain fields are parsed explicitly; unsupported expressions fail the build rather than silently disappearing. No character-specific dynamic chain assignments exist in the selected snapshot. No upstream runtime addon code is shipped. Existing standalone builds do not require Questie installed. The corrected graph has 3613 connected records, 3542 edges, and zero connected records without bundled names. The title table contains 5227 names. Arugal progression is 421 -> 422 -> 423 -> 424 -> 99 -> 98298; both the required-level-only correction on 421 and explicit next-step correction on 99 are now handled correctly for chain display.

Relative badges compare the furthest known active progression stage with the observer's. Linear chains use their actual order; acyclic branch/part graphs use prerequisite depth rather than numerical quest IDs. Parallel parts at the same progression depth show Same point; counts represent stage distance, not completed quest totals or objective counts. Cyclic/truncated graphs do not invent distances. Missing active state and offline cached positions do not claim a direction. Exact matching IDs can still establish Same point. Existing quest titles and full active lists remain visible below the badges.

Regression cases cover +2/-1 comparisons, Same point, multiple active entries, parallel parts, no inferred direction for missing/offline state, visible badges, and the real Forever-added Arugal step. Python tests cover correction extraction, override/clear/add/remove behavior, unrelated eligibility changes, dynamic section exclusion and fail-fast parsing. Acceptance-rule data is unchanged. Live WoW QA remains necessary for visual badge layout and current group logs.

# Beta4 scroll panel and readability

The user's screenshot showed repetitive Active quest labels and hidden longer-chain entries. Beta4 groups full active-quest lists under separate colored player headings and gives the chain its own section. Titles/body use 13px text, header 14px and objectives 12px; text wraps fully rather than being clipped to one/two lines. Dependencies appear before children for acyclic branch/part graphs. Cycles keep the existing non-linear guard.

A native-template scroll frame clips a full content child inside the same 300px maximum width and a screen-bounded height. Mouse wheel and scrollbar can expose every retained entry, including all active quests in the player summary. The existing 80-ID graph safety limit is retained and explicitly reported when reached; the former display-only window/condensation is removed.

The panel accepts mouse input. Holding the configured modifier while crossing into the panel preserves it; a one-second grace period covers the gap, while continuing hover preserves it indefinitely. Releasing the modifier dismisses it after leaving the source. Leaving both areas expires the grace period; Always mode uses the same pointer dismissal. Closing/rebinding the source dismisses stale content. No source-row wheel handler is installed, preserving normal tracker scrolling.

A content signature skips unchanged font/layout work. Scroll offsets, including native scrollbar values, survive tick/data refreshes and same-row redraws; switching to another quest resets to the top. Pane and native default-tooltip anchoring remain unchanged. All frames/scripts modified are PQF-owned.

Offline cases cover complete retained long-chain rendering, wheel upper/lower clamps, fractional scrollbar offsets, live data refresh and same-row identity preservation, pointer transfer, modifier dismissal, pointer timeout, source closure and reset on a new quest. Existing chain, party comparison and both companion suites pass. Live WoW testing should verify actual font rendering, native scrollbar dragging, hover transfer across the gap, both placement modes, combat, UI scale and five-member parties.

# Beta3 readability and quest-family fixes

The user screenshot showed bare player ID lists and unrelated Tiger/Raptor chains in the Green Hills tooltip. Player rows now state the exact active quest title with the step/name together; repeated names include an ID and a short objective when space permits. Multiple active quests remain in the model, with a visible more-active count when condensed. The summary is no longer a bare-ID list. A nearly opaque dark fill improves contrast over inventory windows.

For prerequisite-only graphs, ancestry and descendants are traversed independently. The search does not turn around at a shared ancestor and collect unrelated sibling quests. Explicit chains still take priority. Parent/part metadata is included as a quest family, without pretending its chapters form a mandatory linear sequence. Hovering a chapter includes the parent and sibling parts, but not unrelated quest-hub chains. All traversal remains bounded.

Regression checks cover the user's Green Hills case, chapter hover, absence of Tiger/Raptor sibling contamination, named active-quest descriptions, repeated-title objectives, all five player summaries at 768 UI-space height, 300-pixel width and text/border bounds, plus the previous Bloodsail and Militia ordering cases. These are offline checks; live visual validation remains required.

# Beta2 comparison and ordering fixes

The user reported that player positions were not clear, especially in the shared Bloodsail tooltip. Beta2 adds a prominent You/member comparison for all chain tooltips, even when hovering an individual member's row. In-row holder labels use the same player colors. Multiple active IDs are preserved; absence is not interpreted as completed history.

Chain extraction now prefers explicit nextQuestInChain links whenever available; prerequisite-only sibling unlocks no longer dilute that chain. General prerequisite graphs remain available when no explicit chain exists. Uncertain links, cycles, branches and bounded traversal retain their guards. Branch rows include IDs matching the player summary. Without chain metadata the summary says Active rather than inventing Step 1/1.

Regression fixtures cover the real five-stage Bloodsail chain, the separate People's Militia chain, all-player comparison from member hover, multiple active steps, absence without completion assumptions, and missing metadata. Defaults remain Shift-hover/docked; both companion providers inherit the host behavior. User live validation is still needed for this beta.

# Quest chain tooltip beta QA

1.2.2-beta1 builds on released 1.2.1. No stable runtime or companion repository is changed.

Defaults: Shift-hover, docked to pane. Settings offer Ctrl, Alt, Always, Off, and an alternative Tooltip area position that calls the native GameTooltip_SetDefaultAnchor helper on a PQF-owned frame. The helper reads GameTooltipDefaultContainer / SharedTooltipDefaultContainer, preserving Edit Mode placement without moving the native tooltip or installing hooks on it. If the helper fails, a safe screen-corner fallback is used. Pane docking chooses a side with space and clamps the tooltip on screen.

Data: static quest titles from the same pinned QuestieDB snapshot as bundled acceptance metadata. Existing next/all/any metadata supplies links; records marked uncertain are excluded. Linear sequences are numbered only when the connected graph is a simple directed path. Cycles/branches use a related-prerequisite/follow-up view. Known in-log labels use PQF's existing observed/synced quest state; they do not infer completion or claim unobserved history. Missing metadata is reported as unavailable, not proof that a quest has no chain.

Graph traversal is bounded to 80 IDs and cached per hover; visible windows are bounded by screen height, with duplicate titles identified by ID and objective text. Modifier changes are checked only while a quest is hovered. Font size is 12, width at most 300 UI pixels, with two lines per text region. The tracker layout itself is unchanged.

Offline verification: chain identity/order, branches, cycles, uncertain links, unknown quests, bounded traversal, repeated titles, owner isolation, all modifier modes, stationary modifier changes, pooled row cleanup, pane placement and moved default-container anchoring. Existing Questie/Questline companion suites load the new module. Bundled graph: 3090 nodes, 2521 edges. Example 12 is a three-step chain; 1274 is a 17-step chain. These are offline data checks, not client gameplay tests.

Live QA: test default pane placement at 1080p, UI scale changes, long/same-name and branching chains, stationary Shift press/release, both companion tabs and separate window, combat, closing/scrolling/reusing rows, and moving the tooltip anchor in Edit Mode while Tooltip area is selected. Check custom quests against server behavior where metadata is incomplete. No new protected actions, native tracker writes, quest history probes, addon messages or aura queries are introduced.

## Shared-log / shareable integration (beta6)

Offline checks cover recipient-relative row badges, external owners, snapshot-only holders, changing viewers, absent/unreadable own progress, preservation of own/member/snapshot data, modifier hover on pooled rows, and replacing a snapshot without retaining the old owner. Existing transfer and offer-security suites pass.

Live QA: send a full log, a selected log and an offer link to viewers at different chain steps, including a viewer outside the party. Check the inline You badge and configured modifier hover, both placement settings and long-chain scrolling. Reopen/recolor lists and check hover remains active. Confirm normal offer requirements, click-to-request and selection controls still work. Verify with default tracker, Questie and Questline; no in-game or gamepad validation was performed for this change.
