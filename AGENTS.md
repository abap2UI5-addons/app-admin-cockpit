# AGENTS.md — AI Assistant Guide for the abap2UI5 Admin Cockpit

> This file follows the cross-tool AGENTS.md convention and is the single
> agent instruction file of this repository. `CLAUDE.md` next to it is a
> pointer at this file, nothing more.

## What this repository is

An abap2UI5 addon: the **Admin Cockpit**, itself an abap2UI5 app
(`z2ui5_cl_cockpit_app`), installed with abapGit next to abap2UI5. It answers
"is it used, is it fast, is it safely configured" - usage and errors from the
core's roundtrip monitor hook (`z2ui5_if_ui5_monitor`), the draft table, and a
security traffic light read from the configuration the framework computes.
README.md is the user documentation; keep it in step with every change.

**Language:** English for all code, comments, docs, commit messages, PRs.

## Layout

| Path | |
|---|---|
| `src/01/` | Everything that activates on released abap2UI5: the app, the tables `Z2UI5_T_20` - `Z2UI5_T_28` and `Z2UI5_T_34` - `Z2UI5_T_38`, settings (`_setup`), authorization, claim and change log (`z2ui5_if_cockpit_auth`, `_auth`), installation & security (`_inst`), draft table (`_draft`), sessions - the draft chains step by step (`_session`), the request/response recorder and the screen playback (`_wire`, table `Z2UI5_T_28`, fed by the monitor class with the bodies the core hands to `on_roundtrip`), statistics (`_stats`), the recorder (`_rec`), housekeeping (`_job`), the agent addon's figures (`_agent`), reproduce via the headless frontend (`_repro`), alerts and their notification (`_alert`, `z2ui5_if_cockpit_notify`, table `Z2UI5_T_23`), locations and the cleanup of the steps of a session (`_track`, `z2ui5_if_cockpit_location`, tables `Z2UI5_T_37`, `Z2UI5_T_38`), the user exit settings (`_exit`), users and locations (`_usage`), SVG charts (`_chart`), the error popup (`_error`), reported problems, roles and tickets (`_problem`, `_support`, `_desk`, `_jira`, `z2ui5_if_cockpit_ticket`, tables `Z2UI5_T_34` - `Z2UI5_T_36`), the outbound HTTP request the Jira class sends (`_http` - the cockpit's own, Standard ABAP and ABAP Cloud, every platform class by name; abap2UI5's HTTP client is not used); ABAP Unit tests in `*.clas.testclasses.abap` |
| `src/02/` | `z2ui5_cl_cockpit_monitor` only - the one object that names `z2ui5_if_ui5_monitor` |
| `.github/abaplint/` | `abap_cloud.jsonc`, `abap_702.jsonc` |
| `.github/workflows/` | `ci`, `ci-702`, `build-rename`, `bump-deps` (callers of the shared CI template - section CI below) |
| `.github/scripts/unit.mjs` | `npm run unit` - the ABAP Unit tests on abap2UI5's transpiled runtime, in `.unit/` (git-ignored); the `unit` job of `ci` runs it |
| `.github/scripts/check-702.sh` | `npm run check:702` - a scratch copy of `src/` in `build/702` downported and linted with `abap_702.jsonc`; `src/` is never rewritten |
| `abaplint.jsonc` | Standard ABAP 7.50, the strict rule set |
| `abap2ui5lint.jsonc` | the abap2UI5 linter (UI5 1.71 floor, `chain-house-layout`) |

## The package split is a dependency boundary

- **Nothing in `src/01` may name `z2ui5_if_ui5_monitor` or
  `z2ui5_cl_cockpit_monitor`.** The app finds both by name at run time
  (`z2ui5_cl_cockpit_stats=>get_monitor`). No gate checks this - it is a
  convention.
- `src/02` stays a thin adapter: `MOVE-CORRESPONDING` into
  `z2ui5_cl_cockpit_rec=>ty_s_roundtrip` and `record( )` for the figures, the
  bodies by name into `z2ui5_cl_cockpit_wire=>record_bodies( )`. Logic goes
  into `src/01`, so a customer monitor can call both too.
- **The monitor is the only hook into abap2UI5.** There is no line for the
  customer's HTTP handler any more (`z2ui5_cl_cockpit_wire=>run` is gone): the
  handler abap2UI5 ships with its node is overwritten by every pull, so a hook
  there never reached a default installation. Do not bring it back - what the
  cockpit needs from a roundtrip goes into `z2ui5_if_ui5_monitor`.

## The monitor contract

`z2ui5_if_ui5_monitor` (abap2UI5 `src/02`) calls `on_roundtrip` once per POST
roundtrip - only once the installation's user exit sets
`check_monitor_active` (the core's opt-in, README installation step 4). A
syntax error anywhere the monitor reaches is a short dump no `CATCH` stops,
and before the opt-in a half-activated pull of this repository took every
abap2UI5 app down with it. So every pull must leave all objects active and
syntax-clean (the abap-check catalogue lists what abaplint misses). Rules the
recorder keeps - do not loosen them:

- **Never raise** out of `record( )` - catch `cx_root`.
- **Commit only when `check_sticky = abap_false`** - with `COMMIT WORK`, the
  core has no commit helper (and its utility class is not released API). A
  sticky app owns the LUW (uncommitted work, update tasks, locks): its entries
  are buffered in the roll area (`gt_buffer`, capped) and written with the next
  non-sticky roundtrip. Never write into a sticky app's LUW. `ROLLBACK WORK`
  only on the recorder's own failure in a non-sticky roundtrip, where the LUW
  holds nothing else.
- **Privacy by default** (`user_tracking = HASH`): no user names unless the
  setting is `NAME`. Pseudonyms are salted per UTC day and the old salt is
  deleted. Any new place that stores or shows a user must respect
  `z2ui5_cl_cockpit_setup=>check_privacy( )`.
- Keep it cheap: single-row statements, settings buffered per roll area.
- **Lock-free aggregation**: `UPDATE ... SET col = col + n` on the hour row,
  `INSERT` when there is none, the `UPDATE` once more when the `INSERT` lost
  the race; maxima as `UPDATE ... SET m = n WHERE ... AND m < n`. Never
  `SELECT ... FOR UPDATE` (row locks held until the commit, and its spelling is
  the shakiest one across 7.02, 7.50 strict and ABAP Cloud).
- **Overflow-safe**: sum columns are `DEC 15` (`INT8` does not exist below
  7.50), increments are saturated before they are written (`sum_inc`), the
  read side adds up in `p LENGTH 16` and saturates to `INT4` for display.

## The request recorder (`_wire`)

`z2ui5_cl_cockpit_monitor` hands `z2ui5_cl_cockpit_wire=>record_bodies( )` the
two bodies of the roundtrip (`body_request`, `body_response` of
`z2ui5_if_ui5_monitor=>ty_s_roundtrip`, read by name - on a core without them
the class still activates and nothing is recorded). A failed roundtrip has no
response body, so the monitor passes its `error_text` with status 500 - the
text the 500 body renders, which `roundtrip_of` takes apart the same way. It
keeps the monitor's rules (never raise, commit only outside a sticky LUW,
buffer otherwise, pseudonym unless `NAME`) and adds its own:

- **Store the bodies untouched, take them apart when read.** The wire format
  (`S_FRONT`, `S_ACTION`, `T_SYSTEM`/`T_CUSTOM`, `VIEW_SLOTS`, `.eB([...])`)
  is the framework's, not API: read it by name, tolerate what is missing,
  never let a body that does not parse break a screen.
- **The playback fires nothing**: every `=".e..."` handler in a recorded view
  is emptied, every bound value goes in escaped (`xml_escape`, braces
  included), and nothing runs by itself (`content_defused`): a
  `sap.ui.core.HTML` gets `sanitizeContent="true"`, and only the elements of
  an **allowlist** of UI5 libraries are kept - `sap.m`, `sap.f`,
  `sap.ui.core`, `sap.ui.core.mvc`, `sap.ui.layout`, `sap.ui.layout.form`,
  `sap.ui.table`, `sap.ui.unified`, `sap.uxap`, `sap.tnt`,
  `sap.suite.ui.microchart`. Of `sap.ui.core` and `sap.ui.core.mvc`, which
  also hold what loads code, only the controls of a second allowlist stay
  (`Icon`, `Item`, `ListItem`, `SeparatorItem`, `HTML`, `CustomData`,
  `Title`, `InvisibleText`, `VariantLayoutData`; aggregations always - no
  `Fragment`, `ComponentContainer`, `ExtensionPoint` or nested view), and
  every `core:require` attribute goes. Every other element is left out with
  all it contains: XHTML, SVG, `z2ui5.cc`, the addons' custom controls
  (`z2ui5_cci.cc`, ...), any third-party library, an undeclared prefix, a
  default namespace outside the list, and a prefix declared anywhere with a
  URI outside it. A popup on top keeps its own namespace declarations, on
  the element it is shown in - never merged into the main view's. Never turn
  the lists into denylists, and add a library or control only when it loads
  no script and renders no HTML of its own. Keep all of this when touching
  `screen_of`.
- Recordings are read by administrators only, inside a logged session.

## Framework internals only by name

Only the released abap2UI5 objects (`z2ui5_if_app`, `z2ui5_if_client`,
`z2ui5_if_ui5_exit`, `z2ui5_cl_ui5_view_builder`, and `z2ui5_if_ui5_monitor` in
`src/02`) are named statically. Internals - `Z2UI5_T_01`,
`z2ui5_cl_ui5_user_exit`, `z2ui5_cl_ui5_srv_draft`,
`z2ui5_cl_ui5_util_context` - appear only in string literals: dynamic SQL
(`FROM (lv_tab)`) and `CALL METHOD (class)=>(method)`, inside `TRY`, with a
fallback. The abap2UI5 linter's `non-released-api` rule enforces the static
part. Reading the exit config is read-only (`set_config_http_*` on a local
copy, exactly like the core).

## Access - secure by default

No customer class (`z2ui5_if_cockpit_auth`) and no administrator means
nobody gets in: `main( )` shows only the claim screen, and
`z2ui5_cl_cockpit_auth=>claim( )` makes the first user who presses its button
the administrator (an `INSERT` of a fixed-key row in `Z2UI5_T_26`, so a
race has exactly one winner). `reset_admins( )` starts over. The decision
itself is `z2ui5_cl_cockpit_auth=>decide( )`, pure and unit-tested - change
it there. Every change made through the cockpit (claim, administrators,
settings, deletions, purges, reproductions) is written with
`z2ui5_cl_cockpit_auth=>log( )` to `Z2UI5_T_24` before or with the commit
of the change.

## Alerts

`z2ui5_cl_cockpit_alert`: `evaluate( )` (the rules) and `diff( )` (what a run
raises and clears) are pure and unit-tested - change the rules there. `run( )`
is called by `z2ui5_cl_cockpit_job=>run( )` only, never from the monitor: the
customer's notification class may be slow or send mail, which has no place in
a user's roundtrip. `run( )` does not commit - the job commits after it, so a
mail the notification queued is sent with that commit. A notification that
raises is caught and noted in the alert history, never re-raised. Thresholds
use `0` for off - `z2ui5_cl_cockpit_setup=>check_alerts( )` keeps it, unlike
the other settings where a non-positive value falls back to the default.

## Optional addons only by name

The agent addon (`Z2UI5_T_14`, `Z2UI5_T_17`,
`z2ui5_cl_agent_settings`, `z2ui5_if_agent_app`) and the headless frontend
(`z2ui5_cl_frontend_sim`) are optional - named in literals only, read
with dynamic SQL / called with `CALL METHOD (class)=>(method)` inside `TRY`,
their types created by name and their components read by name. The
simulator's public API used is `resume`, `click`, `get_messages`,
`get_layers`, `get_app`, `get_id` - nothing else (it is developed in
parallel). Reproduce runs app logic for real: admins only, confirmation
popup, change log first.

## Tests

ABAP Unit, `FOR TESTING` local classes per global class. The pure logic is
reached through `LOCAL FRIENDS` (declare `CLASS ltcl_x DEFINITION DEFERRED.`
and `CLASS <global> DEFINITION LOCAL FRIENDS ltcl_x.` first). Settings go into
the roll-area buffer with `z2ui5_cl_cockpit_setup=>set_buffer( )`, never into
the table. Classes that touch the database are `RISK LEVEL DANGEROUS`, use the
app `ZZ_COCKPIT_UNIT_TEST` and days in 2099, never commit (`write( )`, not
`record( )`), and `teardown` deletes their rows and rolls back. They run on
abap2UI5's transpiled runtime (`npm run unit`, CI: the `unit` job of `ci`; README,
"Development") - keep them runnable there: no `sy-sysid` skips, implement
every interface method a double needs.

## Code rules

- abaplint (`abaplint.jsonc`) is the style: upper-case keywords,
  `definitions_top`, no default keys, `omit_parameter_name`, types `ty_*`.
- Object names: classes `z2ui5_cl_cockpit_*`, interfaces `z2ui5_if_cockpit_*`,
  tables `z2ui5_t_<nn>` - the next free number of the numbering all addons
  share (`z2ui5_t_20` - `_28` here); every object name ≤ 25 characters
  (namespace rename budget).
- ABAP Cloud and 7.50: released APIs only (`npm run lint:cloud`); the 7.02
  downport must lint (`npm run check:702`). After the downport the `@` escapes are
  gone - **never name a host variable like a column** (`WHERE day = @day`
  becomes `day = day`). Write a `SELECT` with `INTO` as its last clause and
  `UP TO n ROWS` right after it (`... WHERE ... ORDER BY ... INTO TABLE @x UP
  TO n ROWS.`) - the documented 7.50 strict form, accepted on ABAP Cloud; the
  downport turns it into the classic order. Open SQL comparisons with a
  constant go through a host variable, not a backtick literal.
- abapGit file format (see abap2UI5's `abap-check` skill): `.xml` with BOM,
  LF, one final newline, no trailing blanks, lines ≤ 255, no `'` in
  `<DESCRIPT>`. Table sidecars use only the field shapes of the exported
  core/addon tables (CHAR, INT4, STRG, data elements MANDT/TIMESTAMPL) plus
  `DEC 15` for sums (the shape of the exported DEC fields: `INTTYPE P`,
  `INTLEN 000008`, `LENG 000015`, no `DECIMALS` for zero).
- **No SQL reserved word as a field name.** The dictionary refuses to
  activate a table with a field called `DAY` or `HOUR` (*"DAY is a reserved
  word (choose another field name)"*, table `TRESE`) - abaplint stayed green
  on it. The UTC day and hour columns are `UTC_DAY` and `UTC_HOUR` for that
  reason. Confirmed on a system so far: `DAY`, `HOUR`, `ZONE`, `HANDLER`,
  `SECTION`, `PARAMETER` - but `TRESE` holds many more SQL keywords, so a
  bare date part or SQL keyword is suspect even when not listed. Prefix it
  (`UTC_`, `CNT_`, `MS_`, ...).
- **Things a system refuses or warns about.** The full list is in abap2UI5's
  `abap-check` skill. These four reached a system from here; `npm run lint`
  reports the first three since (`check_syntax`, `sort_empty_key`,
  `inline_packed_computation`):
  - A parameter named `default` does not activate. The class pool reads it
    as the `DEFAULT` addition of the parameter before it (*"Unable to
    interpret RETURNING"*). `to_int` takes `fallback` for that reason.
  - `SORT itab.` and `DELETE ADJACENT DUPLICATES FROM itab.` on a table
    `WITH EMPTY KEY` give the warning *"… is a table with an empty primary
    key"*. Write `BY table_line` / `COMPARING table_line`, or the
    components you mean.
  - `DATA(x) = <packed> * n / m.` gives the warning *"type P(8,0) is used
    here implicitly"*. Declare `x` with its type.
  - A `CONV` to the type the operand already has is *"Redundant
    conversion"*. abaplint's `redundant_conversion` is on for it.
- Views: `z2ui5_cl_ui5_view_builder`, one statement per subtree, the house
  chain layout (`npm run fmt:chains`), UI5 1.71 floor, data through `t =`,
  `#EC CI_SORTSEQ` on sequential internal-table reads, `##NO_HANDLER` on empty
  CATCH blocks.

## Gates

```
npm ci
npm run lint && npm run lint:cloud && npm run check:abap2ui5
npm run check:702                        # downports a scratch copy in build/702 and lints it
npm run unit                             # ABAP Unit on the transpiled runtime - README, "Development"
```

All must be green before a push.
Local runs can pre-fill `.abaplint-deps/` (git-ignored) - abaplint uses a
dependency folder that exists instead of cloning.

## CI

CI comes from the shared CI template of abap2UI5-addons (reusable workflows in
[rap-runtime](https://github.com/abap2UI5-addons/rap-runtime/blob/main/.github/ci/README.md),
pinned by commit in the `uses:` lines and moved by `bump-deps`):

* `ci` - push to `main`, every pull request, weekly and by hand; one job per
  check: abaplint with `abaplint.jsonc` (Standard, both packages) and
  `.github/abaplint/abap_cloud.jsonc` (ABAP Cloud); `npm run check:shorttext` and `npm run check:702` (the 7.02 gate
  of a pull request, on a scratch copy); `unit` (`npm run unit`); `rename`
  (`npm run rename`); `abap2ui5lint` (render off - `abap2ui5lint.jsonc` has
  `"render": false`)
* `ci-702` - on every push to `main` `npm run auto_downport`, a force-push of
  the result to the branch `702`, then abaplint on that branch
  (`.github/abaplint/abap_702.jsonc`). Never commit to `702` by hand.
* `build-rename` (manual), `bump-deps` (monthly; the template
  pin moves only with the `DEPS_TOKEN` secret)

This addon builds on no sibling addon, so there is no `.github/deps.json`.
The required status checks of the branch protection are the job names of
`ci`: `check / abaplint (./abaplint.jsonc)`, `check / abaplint
(.github/abaplint/abap_cloud.jsonc)`, `check / npm run check:shorttext`,
`check / npm run check:702`, `check / unit`, `check / rename`,
`check / abap2ui5lint`.

## Namespace rename

`npm run rename` (CI: the `rename` job of `ci`) and the manual `build-rename` workflow
are abap2UI5's namespace rename for this addon - `.github/scripts/rename.mjs`,
the same file in every addon that has one. Every `z2ui5_` object becomes
`<name>_...`, for a customer name such as `ZMYUI5` or a registered namespace
such as `/CA2UI5/` (at most 10 characters), and so does every reference to
abap2UI5 and to the addons this one builds on: the branch `rename_<name>` runs
on an abap2UI5 renamed with the same name by its own `build-rename`. What
follows from it:

- Every object name has at most 25 characters (a transparent table
  11, an ICF node 10) - 30 minus what the longest new name adds.
- No literal names a `z2ui5_` object: the rename rewrites references, never a
  literal. Derive the name - from a typed reference, or behind the prefix of
  the class's own name.
- A change that spans several repositories: `RENAME_DEPS_FROM=<dir> npm run
  rename` takes the dependencies from the clones in `<dir>`.
