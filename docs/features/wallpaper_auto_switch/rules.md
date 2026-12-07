# Automatic group switch — case register

One row per case the feature must get right. The `Coverage` column is resolved by
`scripts/check-wallpaper-auto-switch-rules.ps1`: an `F:` token names a test that
fails when the behaviour breaks, `M` is a step that needs a device (listed in
`testing.md`), and `-:` is a behaviour the host deliberately cannot falsify.

## Conditions

| ID | Case | Behaviour | Why | Coverage |
| --- | --- | --- | --- | --- |
| COND-1 | AND of conditions | WHEN a rule is evaluated, THE SYSTEM SHALL require every enabled condition to hold | a rule is a preset, not a set of alternatives | `F:wallpaper_switch_decision_test#a single enabled formula must be fully true` |
| COND-2 | No required condition | WHEN a rule has no enabled condition, THE SYSTEM SHALL never match it | an always-true row would pin the wallpaper | `F:wallpaper_switch_decision_test#a rule with no enabled condition never matches` |
| COND-3 | Parked condition | WHEN a condition is disabled, THE SYSTEM SHALL keep its values and SHALL NOT require it | a parked row is kept for later | `F:wallpaper_switch_decision_test#a parked condition does not have to hold` |
| NET-1 | Mobile data | WHEN the condition asks for mobile data, THE SYSTEM SHALL match only the mobile transport | data and Wi-Fi must not collapse into "connected" | `F:wallpaper_switch_condition_test#mobile data matches only the mobile transport` |
| NET-2 | Wi-Fi without names | WHEN a Wi-Fi condition has neither names nor identities, THE SYSTEM SHALL match any Wi-Fi | the cheap case needs no permission | `F:wallpaper_switch_condition_test#any Wi-Fi matches the Wi-Fi transport without a readable name` |
| NET-3 | Named Wi-Fi | WHEN a Wi-Fi condition names networks, THE SYSTEM SHALL match only a readable name in the set | a renamed network is another network | `F:wallpaper_switch_condition_test#a named network only matches the same readable name` |
| NET-4 | Malformed network | WHEN a network condition has no transport, THE SYSTEM SHALL never match | fail closed on a corrupt value | `F:wallpaper_switch_condition_test#a condition with no transport never matches` |
| NET-5 | Hidden Wi-Fi identity | WHEN a Wi-Fi condition stores the identity of the connected saved network, THE SYSTEM SHALL match it even though the name is unreadable | a hidden network has no name to compare | `F:wallpaper_switch_condition_test#a hidden network matches a stored identity`; `F:wallpaper_auto_switch_service_test#a hidden network matched by identity switches once per edge` |
| NET-6 | Identity scope | WHEN the stored identity came from another device, THE SYSTEM SHALL never match it | a restored rule must not fire on a stranger's network | `F:wallpaper_switch_condition_test#an identity captured on another device never matches` |
| NET-7 | No identity | WHEN the platform exposes no identity and the name is unreadable, THE SYSTEM SHALL not match | fail closed instead of guessing | `F:wallpaper_switch_condition_test#a hidden network without a stored identity never matches` |
| NET-8 | Identity is not a wildcard | WHEN a condition stores an identity but not the connected one, THE SYSTEM SHALL not match another Wi-Fi | naming one hidden network must not match every hidden one | `F:wallpaper_switch_condition_test#an identity-only condition does not match any other Wi-Fi` |
| NET-9 | Transport round trip | WHEN the editor switches a Wi-Fi condition to mobile and back, THE SYSTEM SHALL keep its saved names and identities | a round trip must not turn a named network into "any Wi-Fi" | `F:wallpaper_switch_condition_test#a transport round trip keeps the saved networks` |
| TIME-1 | Window bounds | WHEN a time window is evaluated, THE SYSTEM SHALL include its start and exclude its end | consecutive windows must not both match | `F:wallpaper_switch_condition_test#includes the start and excludes the end` |
| TIME-2 | Crossing midnight | WHEN a window crosses midnight, THE SYSTEM SHALL match on both sides | a night window is the common case | `F:wallpaper_switch_condition_test#a range crossing midnight matches on both sides` |
| TIME-3 | Empty window | WHEN start equals end, THE SYSTEM SHALL match nothing | an empty window is a mistake, not all day | `F:wallpaper_switch_condition_test#an empty window matches nothing` |
| TIME-4 | Malformed window | WHEN a window has no bounds, THE SYSTEM SHALL never match | fail closed | `F:wallpaper_switch_condition_test#a malformed window matches nothing` |
| DAY-1 | Weekday sets | WHEN a weekday condition is evaluated, THE SYSTEM SHALL use local weekdays, with workdays Monday–Friday | 1 = Monday .. 7 = Sunday | `F:wallpaper_switch_condition_test#workdays match Monday to Friday` |
| DAY-2 | Weekend preset | WHEN the weekend preset is chosen, THE SYSTEM SHALL match Saturday and Sunday | the preset is a shortcut, not a separate rule | `F:wallpaper_switch_condition_test#the weekend preset matches Saturday and Sunday` |
| DAY-3 | Empty day set | WHEN no weekday is selected, THE SYSTEM SHALL match nothing | an empty set is incomplete | `F:wallpaper_switch_condition_test#an empty day set matches nothing` |
| DATE-1 | Inclusive window | WHEN a date window is evaluated, THE SYSTEM SHALL include both endpoints | "the 24th to the 26th" includes both | `F:wallpaper_switch_condition_test#both endpoints are included` |
| DATE-2 | Reversed window | WHEN the end is before the start, THE SYSTEM SHALL match nothing | a typo must not fire | `F:wallpaper_switch_condition_test#a reversed range never matches` |
| DATE-3 | Unparseable date | WHEN a stored date cannot be parsed, THE SYSTEM SHALL match nothing | fail closed | `F:wallpaper_switch_condition_test#an unparseable date never matches`; `F:wallpaper_switch_condition_test#date parsing rejects rolled-over dates` |

## Ordering and the edge trigger

| ID | Case | Behaviour | Why | Coverage |
| --- | --- | --- | --- | --- |
| ORD-1 | List precedence | WHEN several rules match, THE SYSTEM SHALL apply the first in list order | the user owns the order | `F:wallpaper_switch_decision_test#the first matching rule in list order wins` |
| ORD-2 | Disabled rule | WHEN a rule is disabled, THE SYSTEM SHALL never let it win | "saved" is not "active" | `F:wallpaper_switch_decision_test#a disabled rule never wins even when its conditions hold` |
| EDGE-1 | First edge | WHEN a rule starts matching, THE SYSTEM SHALL switch once and record the edge | a trigger fires on the transition | `F:wallpaper_auto_switch_service_test#a matching rule is applied once and remembered` |
| EDGE-2 | Still matching | WHEN the recorded rule still matches, THE SYSTEM SHALL NOT switch again | a manual pick must survive the rule | `F:wallpaper_auto_switch_service_test#a still-matching rule is not applied twice` |
| EDGE-3 | Re-entering | WHEN no rule matches, THE SYSTEM SHALL clear the edge without changing the group | leaving and returning must trigger again | `F:wallpaper_auto_switch_service_test#leaving the match clears the edge so re-entering switches again`; `F:wallpaper_switch_decision_test#no match is reported instead of an error` |
| EDGE-4 | Explicit force | WHEN the user asks for an evaluation, THE SYSTEM SHALL ignore the consumed edge | a saved rule is a request to try it | `F:wallpaper_switch_decision_test#a forced evaluation bypasses the consumed edge` |
| EDGE-5 | Already current | WHEN the matching rule already names the current group, THE SYSTEM SHALL consume the edge without baking | no switch is not a retry loop | `F:wallpaper_switch_decision_test#a rule that already names the current group consumes the edge without a switch`; `F:wallpaper_auto_switch_service_test#a rule that already names the current group bakes nothing` |
| EDGE-6 | Refused bake | WHEN the engine refuses or fails the switch, THE SYSTEM SHALL NOT record the edge | a failed switch must be retried by the next event | `F:wallpaper_auto_switch_service_test#a refused switch does not consume the edge` |

## Saving, master switch and refusals

| ID | Case | Behaviour | Why | Coverage |
| --- | --- | --- | --- | --- |
| SAVE-1 | Parked rule | WHEN a rule is saved disabled, THE SYSTEM SHALL keep it and bake nothing | saving and activating are separate | `F:wallpaper_auto_switch_service_test#saving a disabled rule keeps the wallpaper alone`; `F:wallpaper_auto_switch_service_test#a disabled rule is stored but never applied` |
| SAVE-2 | Master switch | WHEN the master switch is off, THE SYSTEM SHALL not evaluate or switch | one switch stops every rule | `F:wallpaper_auto_switch_service_test#the master switch off stops every evaluation` |
| SAVE-3 | Saved enabled rule | WHEN an enabled matching rule is saved, THE SYSTEM SHALL apply it at once | the user just configured it | `F:wallpaper_auto_switch_service_test#saving an enabled rule applies it at once` |
| TARGET-1 | Missing target | WHEN a target group is missing, THE SYSTEM SHALL refuse the rule and record no edge | a broken row must stay editable | `F:wallpaper_switch_decision_test#a missing or disabled target is refused and records nothing` |
| TARGET-2 | Disabled target | WHEN a target group is disabled, THE SYSTEM SHALL refuse the rule and record no edge | a disabled group cannot play | `F:wallpaper_auto_switch_service_test#a rule whose target is disabled is blocked without consuming the edge` |
| DRAFT-1 | Unsaved page | WHEN the wallpaper page has unsaved edits, THE SYSTEM SHALL postpone the switch | a background write would fight the editor | `F:wallpaper_switch_decision_test#an unsaved wallpaper draft postpones the switch`; `F:wallpaper_auto_switch_service_test#an unsaved draft postpones the switch` |
| DRAFT-2 | Clean page | WHEN the wallpaper page's draft has no unsaved edits, THE SYSTEM SHALL persist and bake the switch | an open draft must not swallow a background switch | `F:wallpaper_group_controller_test#applyCurrent persists through a clean page draft` |
| TARGET-3 | Saved target | WHEN the target is missing from the saved list or disabled there, THE SYSTEM SHALL refuse the switch | a draft may still show it, but it cannot play | `F:wallpaper_group_controller_test#applyCurrent refuses a missing or disabled group` |

## The group lock

| ID | Case | Behaviour | Why | Coverage |
| --- | --- | --- | --- | --- |
| LOCK-1 | Respect | WHEN the lock protects another group and the rule respects it, THE SYSTEM SHALL not switch and SHALL NOT consume the edge | the lock is the user's guard | `F:wallpaper_switch_decision_test#respecting the group lock blocks a switch to another group`; `F:wallpaper_auto_switch_service_test#a rule that respects the lock is blocked and can retry after unlocking` |
| LOCK-2 | Target locked | WHEN the locked group is the target, THE SYSTEM SHALL allow the switch | nothing is being left | `F:wallpaper_switch_decision_test#a locked group is allowed to switch to itself` |
| LOCK-3 | Authorized override | WHEN an override is authorized for the current PIN generation, THE SYSTEM SHALL switch despite the lock | the user proved the PIN when configuring it | `F:wallpaper_switch_decision_test#an authorized override switches while the lock protects another group` |
| LOCK-4 | Stale override | WHEN the PIN generation changed, THE SYSTEM SHALL treat the override as stale | the proved PIN is no longer the one protecting the group | `F:wallpaper_switch_decision_test#an override authorized before a PIN change is stale`; `F:wallpaper_switch_decision_test#an override with no authorization is stale`; `F:wallpaper_lock_service_test#changing a PIN starts a new generation that revokes overrides` |
| LOCK-5 | Lock follows | WHEN an authorized override switches, THE SYSTEM SHALL move the lock to the new group | a lock pointing at a group off screen freezes the bar with nothing to protect | `M` |

## Scheduling and running

| ID | Case | Behaviour | Why | Coverage |
| --- | --- | --- | --- | --- |
| SCHED-1 | Window edges | WHEN a clock rule exists, THE SYSTEM SHALL arm the next window start or end | the match only changes at an edge | `F:wallpaper_switch_schedule_test#the next boundary is the end of the open window`; `F:wallpaper_switch_schedule_test#before the window the boundary is its start`; `F:wallpaper_switch_schedule_test#a boundary exactly now moves to the next day`; `F:wallpaper_switch_schedule_test#a window crossing midnight closes the next morning` |
| SCHED-2 | Network watch | WHEN a rule names a network or a saved-network identity, THE SYSTEM SHALL watch connectivity; WHEN none does, THE SYSTEM SHALL not | joining a Wi-Fi must not wake an install with no network rule | `F:wallpaper_switch_schedule_test#a network-only rule has no clock boundary and watches the network`; `F:wallpaper_switch_schedule_test#a disabled rule contributes neither a boundary nor a network watch`; `F:wallpaper_switch_schedule_test#a parked condition contributes nothing` |
| SCHED-3 | Day and date edges | WHEN a weekday or date condition exists, THE SYSTEM SHALL arm local midnight | the day set changes at midnight | `F:wallpaper_switch_schedule_test#a weekday rule changes at the next local midnight`; `F:wallpaper_switch_schedule_test#a date window opens and closes at local midnight`; `F:wallpaper_switch_schedule_test#the earliest boundary across rules wins` |
| SCHED-4 | Overdue on show | WHEN the wallpaper becomes visible after a boundary passed, THE SYSTEM SHALL evaluate then | a dozing device must not show yesterday's group | `M` |
| SCHED-5 | Schedule push | WHEN rules change, THE SYSTEM SHALL push the next boundary and the network watch to the native scheduler | the worker is the only wake-up when no app runs | `F:wallpaper_auto_switch_service_test#the next clock boundary is pushed to the native scheduler`; `F:wallpaper_auto_switch_service_test#a network rule asks the native side to watch the network` |
| SCHED-6 | Headless arm | WHEN the headless worker evaluates, THE SYSTEM SHALL store the next boundary without arming it, and the worker SHALL arm it after the run | replacing the unique work from inside the run would cancel the run | `F:wallpaper_auto_switch_service_test#a headless evaluation stores the boundary without arming it` |
| RUN-1 | One writer | WHEN the app listens, THE SYSTEM SHALL route a triggered switch to it instead of a second isolate | two isolates would leave the page stale | `-:native routing in LiveWallpaperRefillTargets` |
| RUN-2 | Same decision | WHEN the headless worker evaluates, THE SYSTEM SHALL use the same decision code and stored edge as the app | the two paths cannot disagree | `F:wallpaper_auto_switch_service_test#a matching rule is applied once and remembered` |
| RUN-3 | The app re-reads the worker's edge | The headless worker consumed a rule after the app loaded its state | WHEN the app evaluates, THE SYSTEM SHALL re-read the persisted edge so it does not re-apply a rule another isolate consumed | the app's in-memory state is from startup, not from the worker | `F:wallpaper_auto_switch_service_test#an evaluation reads the edge state the headless worker wrote` |

## Storage and permissions

| ID | Case | Behaviour | Why | Coverage |
| --- | --- | --- | --- | --- |
| STO-1 | Round trip | WHEN rules are stored, THE SYSTEM SHALL restore them in list order with their conditions | the editor reads what it wrote | `F:wallpaper_auto_switch_store_test#rules round-trip with their conditions in list order`; `F:wallpaper_auto_switch_store_test#encoding normalizes positions to the list order` |
| STO-2 | Edge state | WHEN the master switch and the edge are stored, THE SYSTEM SHALL keep them across a restart | the edge must survive a process restart | `F:wallpaper_auto_switch_store_test#the master switch and the edge state persist` |
| STO-3 | Corrupt value | WHEN the stored rules cannot be decoded, THE SYSTEM SHALL read no rules | a partial list must not switch the wallpaper | `F:wallpaper_auto_switch_store_test#a corrupt rule list reads as no rules instead of throwing`; `F:wallpaper_auto_switch_store_test#duplicate ids are dropped`; `F:wallpaper_auto_switch_store_test#an empty or missing value reads as no rules` |
| PERM-1 | Current name | WHEN the user opens a Wi-Fi condition, THE SYSTEM SHALL show the connected name after requesting the platform permission | typing a name invites typos | `M` |
| PERM-2 | Unreadable name | WHEN a rule's Wi-Fi names cannot be read and the condition stores no identity for the connected network, THE SYSTEM SHALL keep the rule and mark it as unjudgeable | a revoked permission must not delete work, and a stored identity still makes the rule judgeable | `-:UI banner (WallpaperAutoSwitchPage)` |
| PERM-3 | Permanent denial | WHEN the platform will not show the permission dialog again, THE SYSTEM SHALL point at the app settings, where the switch lives | `request()` resolves at once after a permanent denial, so a second request is a dead end | `F:wallpaper_wifi_access_test#a second denial maps to the settings path`; `-:UI action (WallpaperSwitchConditionDialog, WallpaperAutoSwitchPage)` |
| PERM-4 | Location services | WHEN the platform hides the name without location services, THE SYSTEM SHALL name that switch instead of the permission | Android redacts the name without location services on every release, not only before 13 | `F:wallpaper_wifi_access_test#a granted permission still needs location services on every release`; `F:wallpaper_wifi_access_test#location services are the reason a granted read fails on every release` |
| PERM-5 | Read failures | WHEN a granted read still fails, THE SYSTEM SHALL tell no Wi-Fi, hidden location services and a hidden name apart | one generic error leaves the user with nothing to change | `F:wallpaper_wifi_access_test#a hidden name is told apart from a missing permission and from no Wi-Fi`; `F:wallpaper_wifi_access_test#every release needs location, and Android 13 and newer also asks for nearby Wi-Fi devices` |
| PERM-6 | Identity unavailable | WHEN the permission is granted but the platform still exposes no identity, THE SYSTEM SHALL say the network cannot be identified instead of offering a dead action | a button that cannot work is worse than a truthful row | `-:UI action (WallpaperSwitchConditionDialog status row)` |
| PERM-7 | Explained request | WHEN the user asks to read the connected Wi-Fi, THE SYSTEM SHALL explain why precise location is used and what stops working without it before the system dialog | a bare prompt cannot say what the app reads or which rules it unlocks | `F:wallpaper_wifi_rationale_dialog_test#the rationale explains the permission and continues on demand`; `F:wallpaper_wifi_rationale_dialog_test#a dismissed rationale does not ask for the permission` |

## Entry points

| ID | Case | Behaviour | Why | Coverage |
| --- | --- | --- | --- | --- |
| ENTRY-1 | Reachability | WHEN the user looks for the feature, THE SYSTEM SHALL offer it from the wallpaper settings category, the grouped wallpaper settings page and the group page menu | rules are global, but the group page is where the user decides what plays | `-:UI navigation (meta_page_registry, grouped wallpaper pages)` |
