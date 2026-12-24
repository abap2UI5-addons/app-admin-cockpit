# admin-cockpit

**[Open the browser demo](https://abap2ui5-addons.github.io/app-admin-cockpit/)** · No SAP login required.

Open **Apps** to compare the activity of two sample apps. Select **ZDEMO_DELIVERIES** to inspect its events. The demo records 24 synthetic roundtrips, including one error. The administrator role applies only to the temporary database.

Use sample data only. Reload the page to reset the demo. [How the demo works](web/README.md)

[![abap2UI5-addons](https://img.shields.io/badge/abap2UI5--addons-app-1873b4)](https://github.com/abap2UI5-addons)
[![ABAP](https://img.shields.io/badge/ABAP-Cloud%20%7C%20Standard%20%E2%89%A5%207.50%20%7C%207.02-blue)](#installation)
[![abap2UI5](https://img.shields.io/badge/requires-abap2UI5-blue)](https://github.com/abap2UI5/abap2UI5)
[![License](https://img.shields.io/github/license/abap2UI5-addons/app-admin-cockpit)](LICENSE)
<br>
[![CI](https://img.shields.io/github/actions/workflow/status/abap2UI5-addons/app-admin-cockpit/ci.yaml?branch=main&label=CI)](https://github.com/abap2UI5-addons/app-admin-cockpit/actions/workflows/ci.yaml)
[![ABAP 7.02](https://img.shields.io/github/actions/workflow/status/abap2UI5-addons/app-admin-cockpit/ci-702.yaml?branch=main&label=ABAP%207.02)](https://github.com/abap2UI5-addons/app-admin-cockpit/actions/workflows/ci-702.yaml)

**See whether abap2UI5 is used, fast and safely configured - in one abap2UI5
app.** The Admin Cockpit shows usage and errors per app, response times with
their phases, the draft table and a security traffic light of the
installation. It is itself an abap2UI5 app, installed with abapGit next to
abap2UI5, for the administrators and IT leads who run it.

[![The Overview tab: active users, roundtrips, p95 response time, error rate, draft table rows and failed steps of today](docs/readme/overview.webp)](#screenshots)

> Part of [abap2UI5-addons](https://github.com/abap2UI5-addons) - addons and apps for [abap2UI5](https://github.com/abap2UI5/abap2UI5), installed with [abapGit](https://abapgit.org).

## Why

**Is abap2UI5 used? Is it fast? Is it safely configured?** The three questions
an IT lead asks before abap2UI5 goes to production. The cockpit answers them
from the roundtrips it records, the abap2UI5 draft table and the configuration
the framework computes - and the security and draft tabs need no logging at
all: install, open, read the traffic light.

Good for:

- **IT leads and administrators** deciding whether abap2UI5 is ready for
  production, and keeping an eye on it afterwards.
- **Finding errors** - grouped by app and exception, with the user's steps up
  to the error and a replay of the failed event.
- **Performance** - the slowest roundtrips, their phases and runtime hints.
- **Privacy by default** - no user names unless you switch them on (see
  [Privacy and the works council](#privacy-and-the-works-council)).

## Addon inventory

Installation & Security checks marker classes at runtime. It includes the
UI Toolkit, Basis Tools and Interface Monitor. A Basis Tools installation
also appears in the developer-tools review. Detection confirms that a class
can load. Check the installed revision in abapGit before upgrading.

## Installation

**Requirements**

- ABAP Cloud or Standard ABAP 7.50 or higher, released APIs only; on
  NetWeaver 7.02 - 7.40 the branch `702`, downported automatically from `main`
  on every push (`ci-702`) - pull abap2UI5 from its `702` branch as
  well. The UI runs on UI5 1.71 and later (OpenUI5 and SAPUI5): IconTabBar, GenericTile, sap.m tables - no
  SAPUI5-only micro charts.
- [abap2UI5](https://github.com/abap2UI5/abap2UI5) 1.147.0 or later, the
  first release with the monitor hook `z2ui5_if_ui5_monitor`.
- Optional: [abap2UI5-addons/mcp-app-endpoint](https://github.com/abap2UI5-addons/mcp-app-endpoint)
  for the [Agents](#agents) tab, the [headless frontend](https://github.com/abap2UI5/headless-frontend)
  for [Reproduce](#reproduce-an-error), [abap2UI5-addons/lock-manager](https://github.com/abap2UI5-addons/lock-manager)
  for its monitor on the Live tab. All are found at run time - the cockpit
  activates without them.

**Renumbered tables (2026-11).** The tables follow the numbering all addons share now: `Z2UI5_T_CK_ACT` is `Z2UI5_T_20`, `Z2UI5_T_CK_ADM` is `Z2UI5_T_21`, `Z2UI5_T_CK_AGG` is `Z2UI5_T_22`, `Z2UI5_T_CK_ALR` is `Z2UI5_T_23`, `Z2UI5_T_CK_AUD` is `Z2UI5_T_24`, `Z2UI5_T_CK_LOG` is `Z2UI5_T_25`, `Z2UI5_T_CK_SET` is `Z2UI5_T_26`, `Z2UI5_T_CK_USR` is `Z2UI5_T_27`, `Z2UI5_T_CK_WIR` is `Z2UI5_T_28`. The pull creates the new tables empty, and the data stays in the old ones. Copy it once per client before you delete an old table - for each pair, in a scratch report:

```abap
DATA lr_rows TYPE REF TO data.
FIELD-SYMBOLS <rows> TYPE STANDARD TABLE.
CREATE DATA lr_rows TYPE STANDARD TABLE OF ('Z2UI5_T_20').
ASSIGN lr_rows->* TO <rows>.
SELECT * FROM ('Z2UI5_T_CK_ACT') INTO TABLE <rows>.
MODIFY ('Z2UI5_T_20') FROM TABLE <rows>.
COMMIT WORK.
```

**Steps** - with [abapGit](https://abapgit.org):

1. **abap2UI5** first - <https://github.com/abap2UI5/abap2UI5>.
2. **This repository** with abapGit, into a package of its own (for example
   `Z2UI5_COCKPIT`; the folder logic is PREFIX, so `src/01` and `src/02` become
   `Z2UI5_COCKPIT_01` and `Z2UI5_COCKPIT_02`). It needs abap2UI5 1.147.0
   or later - the first release with `z2ui5_if_ui5_monitor`.

3. Start `z2ui5_cl_cockpit_app` right away: a cockpit without an
   administrator shows nothing but a **Claim the administrator role** screen -
   the first user who presses its button becomes the administrator (see
   [Security](#security)).

4. **Switch the monitor on** in your user exit, once the pull is complete
   and every object is active. It is the one place the cockpit hooks into
   abap2UI5 - nothing in your HTTP handler changes, so it works on the node
   abap2UI5 ships (`/sap/bc/z2ui5`) as well as on a node of your own:

   ```abap
   METHOD z2ui5_if_ui5_exit~set_config_http_post.
     cs_config-check_monitor_active = abap_true.
   ENDMETHOD.
   ```

   Or let the cockpit's settings decide - the monitor (off with mode
   `OFF`), how many steps of a session abap2UI5 keeps and who sees error
   details (see [Sessions, locations and errors](#sessions-locations-and-errors)):

   ```abap
   METHOD z2ui5_if_ui5_exit~set_config_http_post.
     z2ui5_cl_cockpit_exit=>apply( CHANGING cs_config = cs_config ).
   ENDMETHOD.
   ```

   abap2UI5 then hands every roundtrip to the cockpit's monitor class -
   figures, phases and both bodies: the usage, error and performance tabs
   and the [recorder](#recorder---replay-what-the-user-saw) with one flag.
   abap2UI5 calls no monitor until the exit says so, so a cockpit that does
   not activate cannot break your apps.

   Until then the usage, error and performance tabs stay empty. Setting it
   back to `abap_false` stops the recording on the next roundtrip. The
   recorder needs an abap2UI5 whose monitor hands over the bodies
   (`body_request`, `body_response` - the release after 1.152.0); on an
   older one the cockpit still activates and counts, and the recorder stays
   empty.

**Start** - `?app_start=z2ui5_cl_cockpit_app`. Claim the administrator role
(step 3); Installation & Security and Drafts & Housekeeping work right away,
the usage, error and performance tabs fill once step 4 is in place. What each
tab shows: [Usage](#usage).

### Two packages

| Package | Content | Activates on |
|---|---|---|
| `src/01` | The app, every tab, the tables, settings, authorization, housekeeping, the recorder `z2ui5_cl_cockpit_rec`, the request recorder `z2ui5_cl_cockpit_wire` | every abap2UI5 release with `z2ui5_cl_ui5_view_builder` |
| `src/02` | `z2ui5_cl_cockpit_monitor` - the one class that implements the core's `z2ui5_if_ui5_monitor` and forwards to the recorder | abap2UI5 with the monitor hook |

The split sits exactly at the dependency: nothing in `src/01` names the
monitor interface or the monitor class (the app checks for both by name, at
run time, and shows a "requires abap2UI5 with z2ui5_if_ui5_monitor" message
where they are missing). Even the screens of Overview, Apps, Errors and
Performance live in `src/01` - they only read the cockpit's own tables.

### Parallel installation (namespace rename)

To run a second copy next to the original in the same system, rename it the
way abap2UI5 itself is renamed: run the workflow **build-rename** (Actions →
build-rename → Run workflow) with the name your abap2UI5 installation was
renamed to - e.g. `ZMYUI5` or `/CA2UI5/`. It pushes the branch `rename_<name>`, in
which every object and every reference to abap2UI5 and to the addons this one
needs carries that name; pull it with abapGit. Rename abap2UI5 and every addon
of the installation with the same name.

## Usage

```
?app_start=z2ui5_cl_cockpit_app
```

| Tab | What it shows | Needs |
|---|---|---|
| **Overview** | Tiles: active users today, roundtrips today, p95 response time, error rate, draft table size, failed steps of sessions still in the draft table (select it to step through them), **reported problems** (select it to open the [problem desk](#support-and-the-problem-desk)) - every tile opens the tab behind its figure - the last 30 days, one row per day - and the **alerts**: thresholds exceeded right now and the alert history (see [Alerts](#alerts)) | monitor |
| **Apps** | Per app class: users, sessions, roundtrips, avg/p95 ms, response and model size, errors, last used - select one for its events, its sessions in the draft table and the **business objects it works with** (from its drafts, types only). Plus the **unused apps**: implementers of `z2ui5_if_app` without a roundtrip in N days | monitor |
| **Errors** | Grouped by app, event, exception class and first line (counted by the database, so a flood of one error hides no other - at most 5,000 groups), with count and first/last seen; the detail shows every occurrence, the full exception chain, the draft id and the user (pseudonymized by default), and **what the user did afterwards** - continued from the same screen, stopped there, still open (from the drafts) - **Analyze failures**: the values the failing cases share and other states of the app rarely have, and the business objects they concern - **Open session**: the user's steps up to the error (see [Sessions](#sessions---step-through-what-a-user-did)) - and **Reproduce**: re-run the failed event on its draft (see [Reproduce an error](#reproduce-an-error)) | monitor (Reproduce: headless-frontend) |
| **Performance** | The slowest roundtrips with their phase breakdown (load / main / render, plus the browser's own measure; *unknown* for a roundtrip that came with no phases, and runtime hints: model larger than 1 MB, large responses, slow p95, growing app state, dominant phases, expired drafts nobody deletes | monitor |
| **Drafts & Housekeeping** | Rows, age, owners and expiry of the abap2UI5 draft table, size per app on demand; the **sessions** in it - step through what a user did, roundtrip by roundtrip (see [Sessions](#sessions---step-through-what-a-user-did)); **find a value** (an order number, a customer) in all drafts; the **navigation** between apps, as a graph and a table; delete expired drafts (with confirmation), purge the cockpit's own log by retention - the same as a class for a background job | - |
| **Installation & Security** | abap2UI5 version, platform, user exit, UI5 bootstrap and theme, the installed addons - and a **security traffic light**: CSRF origin check, hidden error details, CSP without `'unsafe-eval'`/`'unsafe-inline'`, security headers, reachable developer addons, the cockpit's own access, how many drafts of a session the framework keeps. Every check with status, why it matters and how to fix it | - |
| **Users** | Per user: days, roundtrips, errors and error rate, avg ms, apps and the most used one, location, last seen - by name only in privacy mode `NAME`, else as the pseudonym of the day. Per **location**: roundtrips, errors, slow roundtrips, avg ms - as a table and a chart; select a location to filter the users and the charts of roundtrips and errors per day | monitor (locations: [location attribute](#locations)) |
| **Live** | Who is active now: drafts written in the last 5 minutes, apps in use from the monitor, the **sessions active right now** - open one to see what the user is doing - and a pointer to the lock-manager addon's monitor when it is installed | (monitor) |
| **Agents** | What AI agents did through the [agent addon](https://github.com/abap2UI5-addons/mcp-app-endpoint)'s MCP endpoint: calls per day, per app and per MCP client, refusals by policy and by validation, the last calls, endpoint enabled yes/no (see [Agents](#agents)) | agent addon |
| **Settings** | Monitor mode, slow threshold, retention, privacy mode, alert thresholds with a test notification, the steps of a session, the location attribute, who sees error details, support and Jira, administrators, shift leads and error detail users, and the change log (claims, administrators, settings, deletions, reproductions, opened and exported sessions, draft searches, failure analyses, test notifications) | - |

The tabs marked *-* work **without any logging** - install, open, read the
traffic light. That is the quick win.

## Screenshots

The Overview is the picture at the top of this page. The **Errors** tab groups
the failed roundtrips by app, event, exception class and first line:

![The Errors tab: four errors of one app, grouped by event and exception class, with first and last seen](docs/readme/errors.webp)

**Installation & Security** needs no logging - the installation and the
security traffic light, read from the configuration abap2UI5 computes:

![The Installation & Security tab: version, platform, UI5 bootstrap, theme, draft expiry, and the security checks with their value, why they matter and how to fix them](docs/readme/security.webp)

Taken on the transpiled runtime of abap2UI5 (no SAP system) with made-up
roundtrips of six demo apps.

## How the monitor works

Once the user exit switches it on (`check_monitor_active`, installation step
4), abap2UI5 finds `z2ui5_cl_cockpit_monitor` on its own - the first class
implementing `z2ui5_if_ui5_monitor` by name, looked up once per roll area,
the way it finds the user exit - and calls `on_roundtrip` once per POST
roundtrip, after the response is built, on success and on failure. The class
maps the structure by name (`MOVE-CORRESPONDING`, so a field the core adds or
renames never breaks the activation) and hands it to `z2ui5_cl_cockpit_rec`,
which decides by the settings what is persisted:

| Table | Written | Content |
|---|---|---|
| `Z2UI5_T_22` | every recorded roundtrip, updated in place, lock-free | per UTC day, hour, app and event: count, app starts, errors, slow ones, sum and max of the total and of each phase, request/response KB, largest response and model, browser time, and a latency histogram of nine buckets (the p95 is interpolated from it) |
| `Z2UI5_T_27` | once per user, day and app | the user key (see privacy) - distinct users per day |
| `Z2UI5_T_20` | every recorded roundtrip | user key and app with the last-seen time and the last event - the Live tab (column `CNT` is unused and stays empty) |
| `Z2UI5_T_25` | errors and slow roundtrips only | one raw row: timings per phase, sizes, draft ids, exception class, first line and full chain |
| `Z2UI5_T_26` | settings | name/value |
| `Z2UI5_T_21` | administrators | user names |
| `Z2UI5_T_24` | every change made in the cockpit | change log: time, user, action, details - kept as long as the aggregates |
| `Z2UI5_T_23` | by the housekeeping job, per raised or cleared alert | alert history: rule, app, value, threshold, raised and cleared, what the notification answered - a cleared alert kept as long as the aggregates, an open one until it is cleared |

**Lock-free and overflow-safe.** A roundtrip is added to the row of its hour
with one `UPDATE ... SET cnt = cnt + 1, ms_sum = ms_sum + n, ...` - atomic on
every database, so two work processes never lose each other's counts and
nobody waits for a row lock (no `SELECT ... FOR UPDATE`, the same statement on
ABAP Cloud). No row yet: `INSERT`; lost the race for it: the `UPDATE` once
more. The maxima are conditional `UPDATE`s (`... WHERE ms_max < n`). The sum
columns (milliseconds, KB) are `DEC 15` - an `INT4` overflows at 2.1 billion,
which a busy hour of one app can reach in milliseconds; `INT8` does not exist
below 7.50, `DEC 15` exists on every release and on ABAP Cloud. The increments
are saturated at the largest `DEC 15` before they are written, the counts stay
`INT4` per hour row, the read side adds days up in packed numbers and shows
them saturated at the largest `INT4` - and whatever a database still refuses,
`record( )` catches: the monitor never dumps.

**It never breaks an app.** Everything is caught; the core swallows anything a
monitor raises anyway. A syntax error is the one thing no `CATCH` stops - a
class that does not activate dumps whoever calls it - which is why the core
calls no monitor until the exit switches it on. **Commit semantics** follow
the interface: for an app that is not sticky the LUW is empty when the monitor runs (the framework
committed its draft save, or rolled back a failed roundtrip right before the
call), so the recorder writes its rows and issues `COMMIT WORK` itself - the
core offers no commit helper. For a sticky (stateful) app the LUW belongs to
the app (uncommitted work, update tasks, locks), so the recorder writes
**nothing** then: the entry waits in the roll area, which a sticky session
keeps, and is written with the first roundtrip of that roll area that is not
sticky (at most 500 entries are buffered). A session that ends while still
sticky loses its buffered entries - the price of never touching the app's
LUW; a secondary database connection would avoid it, but exists on Standard
ABAP only.

**What it costs:** a handful of single-row statements per roundtrip
(settings and the daily salt are read once per roll area). Mode `SAMPLE`
records errors fully and only a share of the rest - decided on the
milliseconds of the start time - weighted so counts stay estimates of the
totals - but the users per day and per app count only the users of the
recorded roundtrips, and an app with few roundtrips can show up as unused;
`ERRORS` records failed roundtrips only (no error rate, no user count, no
unused apps then - the Overview shows none, the p95 is that of the failures,
and the error-rate and p95 alerts and the hint are not evaluated); `OFF` stops
recording without uninstalling. The line above the figures says what the
mode leaves out. The own tables purge themselves once per day
on the first recorded roundtrip that is not sticky: that roundtrip claims the
UTC day (`LAST_PURGE` moves forward in one conditional `UPDATE`, committed on
its own), so exactly one work process purges and no other waits for it.

**Only one monitor is called.** If your installation has a monitor of its own
that sorts before `Z2UI5_CL_COCKPIT_MONITOR`, the cockpit says so; call
`z2ui5_cl_cockpit_rec=>record( )` from your monitor to feed both.

## Settings

| Setting | Default | |
|---|---|---|
| Mode | `ALL` | `ALL`, `SAMPLE`, `ERRORS`, `OFF` |
| Sample share | 10 % | `SAMPLE` only; 1, 2, 4, 5, 10, 20, 25, 50 or 100 - another value is rounded down to one of them, so each sample counts a whole number of times |
| Slow roundtrip from | 2000 ms | lands in the raw log with its phases |
| Retention log, users | 30 days | the live activity (`Z2UI5_T_20`) is kept for a day |
| Retention aggregates | 400 days | |
| User tracking | `HASH` | `HASH`, `NONE`, `NAME` - see below |
| App unused after | 90 days | Apps tab |
| Hint thresholds | 500 KB response, 1024 KB model | Performance tab |
| Alert: error rate from | 5 % | `0` switches the rule off - see [Alerts](#alerts) |
| Alert: p95 from | 2000 ms | `0` switches the rule off |
| Alert: only with at least | 20 roundtrips | per app, and over all apps |
| Alert: window | running UTC hour plus 1 | `0` to `23` hours before the running one |
| Recorder retention | 2 days | `0` stops the [recorder](#recorder---replay-what-the-user-saw) |
| Delete the steps of a session | `FRAMEWORK` | `FRAMEWORK`, `APP_SWITCH`, `APPS`, `NEVER` - see [Steps of a session](#steps-of-a-session) |
| Steps kept per session | 2 | handed to abap2UI5 by `z2ui5_cl_cockpit_exit=>apply( )` |
| Apps that delete the steps | - | `APPS` only, comma separated |
| Location attribute | - | e.g. `MV_LGNUM` - see [Locations](#locations) |
| Error details for | `ALL` | `ALL`, `LISTED` - see [Error popup](#error-popup) |
| Last actions sent with a report | 20 | |
| Delete problems done after | 30 days | |
| Jira destination, project, issue type, link | -, -, `Task`, - | see [Jira](#jira) |

A day setting takes at most 36,500 days and a size threshold at most
2,097,151 KB; a larger value is cut to that, a value of `0` or below falls back
to the default (except where `0` switches something off).

## Sessions, locations and errors

All of this is switched in the Settings tab and off by default. What abap2UI5
itself has to do (keep fewer or more steps, hide error details) reaches it
through one line in the user exit, `z2ui5_cl_cockpit_exit=>apply( )`
([Installation](#installation), step 4).

### Steps of a session

abap2UI5 keeps every roundtrip of a session as a row of its draft table
`Z2UI5_T_01` until the row expires. *Delete the steps of a session*:

| Mode | What happens |
|---|---|
| `FRAMEWORK` | abap2UI5 keeps the last *Steps kept per session* (2 by default) of each chain, as without the cockpit |
| `APP_SWITCH` | the cockpit deletes the steps behind the current one when the user changes the app |
| `APPS` | ... when the user enters one of *Apps that delete the steps* - a menu, a start app |
| `NEVER` | every step stays until it expires (abap2UI5 prunes nothing) - for analysing sessions, at the price of a larger table |

The cockpit never deletes the current step, the one it continued (a lost
response is retried from it), the steps of the app stack (Back, popups) or a
draft of another user, and finds what to delete by key along the chain - no
scan of the draft table. It runs in the monitor's roundtrip, never in a
sticky one.

### Locations

Name the attribute your apps keep the site in (*Location attribute*, for
example `MV_LGNUM` for a warehouse number) and the monitor reads it from the
app's draft on the first step of an app and hands it on from step to step
(`Z2UI5_T_37`). The location is recorded with every roundtrip, error and
user, and the Users tab shows the figures per location (`Z2UI5_T_38`). To show
names next to the keys, implement `z2ui5_if_cockpit_location` in a class of
your own - found by itself:

```abap
CLASS zcl_my_location DEFINITION PUBLIC FINAL CREATE PUBLIC.
  PUBLIC SECTION.
    INTERFACES z2ui5_if_cockpit_location.
ENDCLASS.

CLASS zcl_my_location IMPLEMENTATION.
  METHOD z2ui5_if_cockpit_location~get_location.
    result = val.
  ENDMETHOD.
  METHOD z2ui5_if_cockpit_location~get_text.
    SELECT SINGLE lnumt FROM /scwm/t300t
      WHERE spras = @sy-langu AND lgnum = @location
      INTO @result.
  ENDMETHOD.
ENDCLASS.
```

### Error popup

An error an app catches never reaches the monitor - the roundtrip succeeded.
Show it with the cockpit's popup instead of your own and it does:

```abap
CATCH cx_root INTO DATA(x).
  client->nav_app_call( z2ui5_cl_cockpit_error=>factory( x ) ).
```

Users see the text of the error, short. The details - the exception chain
with classes and source positions - only users who may: everybody with
*Error details for* `ALL`, else the administrators and the users of role
*Sees error details* (Settings tab). With `LISTED`, `apply( )` also hides the
framework's own error details from everybody else. The error is counted on
the Errors and Users tabs, and the user can report it as a problem.

## Support and the problem desk

**Support button** - one line in an app, best in the base class of your apps:

```abap
WHEN `SUPPORT`.
  client->nav_app_call( z2ui5_cl_cockpit_support=>factory( ) ).
```

The popup takes a few words; the report (`Z2UI5_T_35`) carries who, when, the
app, the location, the session and the **last actions of the user** (the
monitor's log of the day, so it follows the privacy mode - none with `NONE`).
Below, the user's own reports with their state and the shift lead's messages,
to answer them (`Z2UI5_T_36`).

**Problem desk** - `?app_start=z2ui5_cl_cockpit_desk`, or the *Reported
problems* tile of the Overview. Two views:

- **Shift lead** - the users of role *Shift lead* (Settings tab, with a
  location or `*` for all, `Z2UI5_T_34`) see the problems of their locations:
  answer the user, set *In progress* / *Done*, **take the session over** and
  create a ticket.
- **Admin** - the cockpit's administrators see all problems, those done too,
  the error details and **Debug**, and can switch to the shift lead's view.

*Take over session* copies the user's step into a draft of your own and opens
it in a new tab: the app as the user left it, run with **your** user and your
authorizations; the user's session stays as it was. *Debug* does the same and
tells you where to set the external breakpoint. Both are in the change log. A
problem marked done is deleted with its messages after *Delete problems done
after* days.

### Jira

*Create ticket* creates a Jira issue by the REST API v2 (`POST
/rest/api/2/issue`) - the same for Jira Cloud and Jira Data Center - with
the cockpit's own HTTP sender (`z2ui5_cl_cockpit_http`): no logon popup, a
timeout of 30 seconds, the connection closed on every path, and whatever
went wrong shown to the user who pressed the button. Set up the connection
outside the cockpit, with the credentials there and nowhere else:

- **Standard ABAP** - an SM59 destination of type G to your Jira host, with
  basic authentication: user and API token (Cloud) or a user with a personal
  access token as password (Data Center). The destination is its name; the
  path `/rest/api/2/issue` is appended to the path prefix it holds.
- **ABAP Cloud** - a communication arrangement with the outbound service;
  the destination is `SCENARIO/SERVICE_ID` of the arrangement, or
  `SCENARIO/SERVICE_ID/COMM_SYSTEM` when the scenario has more than one. A
  name without a slash is a destination of the BTP destination service.

Then name the destination, the project key, the issue type and, for the link
in the desk, the browse URL (`https://your-company.atlassian.net/browse/`) in
the Settings tab. Another ticket system: implement `z2ui5_if_cockpit_ticket`
in a class of your own - found by itself, it replaces the Jira class.

## Privacy and the works council

**Privacy mode is on by default: no user names are stored.**

- `HASH` (default) - users are counted under a SHA-256 pseudonym of a random
  salt and the user name. The salt is created per UTC day and deleted once
  the day is over - by the next day's first recorded roundtrip, by the daily
  purge and by the housekeeping job, whichever comes first (with recording
  `OFF` and no job scheduled, it stays until one of them runs). From then
  on a pseudonym can neither be traced back to a name nor linked to the
  same user on another day - not even by an administrator with database
  access. Hence "users per day", never "users per month". **While the day
  runs**, whoever can read table `Z2UI5_T_26` can recompute that day's
  pseudonyms from a list of user names.
- **Draft ids link back to users** while the draft exists: the raw log
  (`Z2UI5_T_25`, errors and slow roundtrips) and the recorder
  (`Z2UI5_T_28`) keep the draft ids of a roundtrip, and abap2UI5's draft
  table carries the user name of every draft until the draft expires and is
  deleted (4 hours by default). For that long an administrator with
  database access can link those rows - and the pseudonym in them - to a
  user.
- `NONE` - users are not counted at all; Live shows apps, not users.
- `NAME` - user names are stored (raw log, user and activity tables) and shown
  in the error details.

The draft table of abap2UI5 itself carries the user name (the framework binds
a draft to its owner). The cockpit shows its per-user statistics as "User 1,
User 2, ..." unless user tracking is `NAME`, and the session list under
today's pseudonym. The *content* of a session - the app's data after every
step - is business data of that user: administrators only, every opened
session in the change log (see [Sessions](#sessions---step-through-what-a-user-did)).
The [recorder](#recorder---replay-what-the-user-saw), which runs with the monitor,
stores even more: what users typed and saw, for 2 days by default.

**Germany (and similar elsewhere):** recording which employee used which
application, when and how fast, is a technical device suitable for monitoring
behaviour or performance - introducing it is subject to works council
co-determination (§ 87 (1) no. 6 BetrVG), regardless of whether anybody
intends to evaluate individuals. `HASH` and `NONE` are designed to keep the
cockpit on the side of aggregate system monitoring; agree `NAME` with your
works council and your data protection officer before switching it on, and
document the retention. This is not legal advice.

## Security

The cockpit shows usage and configuration of the whole system and can delete
drafts - it must be restricted. Like every abap2UI5 app it can be started by
anybody who reaches the abap2UI5 ICF node, so it checks access itself, at the
top of `main( )`:

1. **A class of your own implementing `z2ui5_if_cockpit_auth`** decides, if
   there is one (found like the user exit, first implementer by name):

   ```abap
   CLASS zcl_my_cockpit_auth DEFINITION PUBLIC FINAL CREATE PUBLIC.
     PUBLIC SECTION.
       INTERFACES z2ui5_if_cockpit_auth.
   ENDCLASS.

   CLASS zcl_my_cockpit_auth IMPLEMENTATION.
     METHOD z2ui5_if_cockpit_auth~check.
       " standard ABAP, for example: basis administrators only
       AUTHORITY-CHECK OBJECT 'S_ADMI_FCD' ID 'S_ADMI_FCD' FIELD 'ST0R'.
       result = xsdbool( sy-subrc = 0 ).
     ENDMETHOD.
   ENDCLASS.
   ```

   `action` is `DISPLAY` (open the cockpit) or `CHANGE` (delete drafts, purge
   logs, change settings and administrators, reproduce errors). A class that
   cannot be created denies, and so does a cockpit that cannot look up the
   implementers of the interface (the framework's class lookup failed): it
   lets nobody in and offers no claim until the lookup works again.
2. **Otherwise the administrator list** on the Settings tab (`Z2UI5_T_21`).
   Only the users on it get in; everybody else sees "No authorization".
3. **As long as that list is empty, the cockpit shows only the claim
   screen** - one button, *Claim the administrator role for &lt;you&gt;*, and nothing
   of the system. The first user who presses it becomes the administrator; the
   claim is a row with a fixed key, so of two users claiming at the same moment
   exactly one wins. The claim is written to the change log (Settings tab).
   Claim it right after the installation; the traffic light shows the
   unclaimed cockpit in red. The last administrator cannot be removed on the
   Settings tab.

**The administrator has left?** Reset the list with one class method - in a
two-line report, an ABAP Cloud console class (`if_oo_adt_classrun`) or the
test environment of SE24/ADT:

```abap
" hand the cockpit to a named user ...
z2ui5_cl_cockpit_auth=>reset_admins( 'NEW_ADMIN' ).
" ... or empty the list, so the next user who opens the cockpit can claim it
z2ui5_cl_cockpit_auth=>reset_admins( ).
```

Both commit and both are written to the change log.

The cockpit reads framework internals - the draft table `Z2UI5_T_01`, the user
exit instance, the draft store, the class lookup - only by name, with dynamic
SQL and dynamic calls, and read-only except for the draft cleanup. A later
abap2UI5 release that renames one of them costs the cockpit that number, never
its activation.

## Reproduce an error

The detail of an error group offers **Reproduce...** for the selected
occurrence when the [headless frontend](https://github.com/abap2UI5/headless-frontend)
(`z2ui5_cl_frontend_sim`) is installed. It resumes the draft the failed
request came with (`draft_id_prev` of the log entry) and fires the same event
again, through the simulator - the app runs exactly as it ran for the user,
and the cockpit shows the exception chain, the messages the app showed and the
view XML the roundtrip displayed.

**It re-runs the app logic for real.** Whatever the event writes, posts or
sends happens again - as the administrator, with the administrator's
authorizations, and committed if the app commits (when the event raises
again, what it wrote and did not commit is rolled back). The cockpit therefore asks
first, offers it to administrators only (`CHANGE`) and writes every replay to
the change log before it starts. Limits, all shown in the dialog:

- **draft-based apps only** - a sticky (stateful) app keeps no draft;
- **only drafts that still exist** - drafts expire (4 hours by default);
- **only your own drafts** - abap2UI5 binds a draft to its owner. The cockpit
  knows the owner from the user name (user tracking `NAME`) or from today's
  pseudonym (`HASH`, same UTC day only); otherwise it tries, and the simulator
  says "no draft" when the draft is somebody else's;
- **the event, not the values** - what the user typed in that roundtrip and
  the event's arguments are not recorded, so they are not replayed.

The simulator is called dynamically and named only in literals: the cockpit
activates without it and simply does not offer the button.

## Sessions - step through what a user did

Every POST roundtrip of abap2UI5 saves the app as it is afterwards into a new
draft and names the draft it started from (`ID_PREV`), across app navigations
too. Followed backwards, the drafts of one browser session form a chain - the
**session**. abap2UI5 prunes these chains by default: it keeps only the
newest drafts of a session (`draft_keep_per_chain`, 2 out of the box), so the
viewer, the steps before an error and *what the user did afterwards* see only
those - an outcome of an older step is *unknown*. For the whole history set `cs_config-draft_keep_per_chain = 0` in
`set_config_http_post` of your user exit (the draft table then grows until the
drafts expire); the traffic light shows the setting. The Drafts & Housekeeping
tab lists the sessions in the draft table (**Show sessions**, newest activity first, searchable by app or user):
user, app, number of steps, **failed roundtrips** the monitor logged in the
session (*With errors only* keeps just those), first and last step, duration.
The same list, limited to the last 5 minutes, is on the **Live** tab - who is
working right now, and on what - and the app detail of the **Apps** tab opens
it filtered to that app.

Open one and the viewer shows it **step by step**:

- **First / Back / Next / Last**, or select any step in the list - time,
  seconds since the step before, app, size, and notes such as *navigated to
  ZCL_...*, *continues step 3* (browser back or a second window) or *the steps
  before it expired* (*are gone (pruned or expired)* while the framework prunes);
- how many **fields changed** in the step - a step that changed nothing is
  marked *no field changed*, and when that happens twice or more in a row the
  viewer warns: the user pressed something again and again without effect (a
  button that does nothing, a check that refuses without a message);
- the **messages the app holds** in its state when they appear - a BAPI return
  or a message table: a structure or row with a type `E`/`A`/`X`/`W` (`TYPE`,
  `MSGTY`, `SEVERITY`) and a text (`MESSAGE`, `MSG`, `TEXT` for errors). These
  are the business errors the user saw, which are no exception and never reach
  the Errors tab;
- the **business objects** of the session - an order, a customer, a material -
  recognized by the field name (`VBELN`, `KUNNR`, `MATNR`, `EBELN`, `BELNR`,
  `AUFNR`, the flight and RAP demo keys, `ORDER_ID`, `CUSTOMER`, ..., also as
  the end of a name like `MV_VBELN`), each with the step it first appears in;
- what the **roundtrip monitor** logged about a step, when it is active: the
  roundtrip that started from this step and **failed** (exception class,
  first line, event - the row is red), and the slow roundtrip that wrote it
  (event, milliseconds). The monitor logs only failed and slow roundtrips, so
  the event of an ordinary step stays empty;
- the **fields of the app** after that step - every attribute of the app
  object and the objects it references, nested structures and table rows as
  paths (`ZCL_ORDER-MT_ITEMS[2]-MATNR`), references as an arrow to the class;
- **what changed** since the step it continues - new, changed (with the value
  before) and removed, highlighted; *Only changes* (default) hides the rest,
  *Framework objects* adds abap2UI5's own container, the search narrows by
  field or value;
- **Compare with this step** pins a step: every other step is then compared
  with it instead of with the step before - what differs between the screen
  that worked and the one that failed;
- select a field for its **history** - its value in every step of the
  session, the steps where it changed highlighted, each one a jump target:
  *when did the quantity become 0?*
- a warning when the **app state grows**: when the last step is twice the size
  of the first and above 20 KB, the viewer names the tables that grew most
  (`ZCL_APP-MT_LOG 3 -> 1200 rows`) - state that is serialized and read back
  on every roundtrip, and makes each one slower.

**Analyze failures** in the error detail looks for the cause in the data: it
takes the states the failed roundtrips started from (as long as their drafts
exist) and compares them with up to 300 other states of the same app. A value
in at least 80 % of the failing states and at most 30 % of the others is
listed - *`ZCL_ORDER-MS_HEAD-QTY = 0`: in 5 of 5 failing, in 3 % of 120
other states* - a correlation to check first, not a proof. Next to it the
business objects of the failing states, counted: *Customer 1000 in 4 of 5* -
a data problem, not a code problem. Needs two failing states with drafts;
written to the change log (`ERROR_ANALYSIS`).

The app detail of the **Apps** tab shows the **business objects an app works
with** - per object type the number of its drafts it appears in. Types only,
no values: an app understood in business terms without reading its code.

**Find a value in all drafts** answers the question a support call starts
with - *"I had a problem with order 4711"*: it searches every field of every
draft (case-insensitive, at least 3 characters) and lists user, time, app,
field and value; a hit opens its session at that step, the fields filtered to
the value. Every search is written to the change log (`DRAFTS_SEARCH`), with
the term.

**Analyze navigation** counts how users move between apps - the business
process as users walk it: per pair of apps the navigations in the draft
table, per app the sessions that start in it (`(start)`), and where sessions
end - `(end)` after 30 minutes without a step, `(end after an error)` when a
failed roundtrip started from the last step: where users give up. Only class
names are read, no content.

**Export** writes the whole session into a text file - every field of the
first step, then per step what changed, with events and monitor notes - to
attach to a ticket for the app's developer. Every export is written to the
change log.

From an error, **Open session** in the error detail jumps straight to the step
the failing roundtrip started from - the screen the user was on, with the
values the user had typed. That complements [Reproduce](#reproduce-an-error),
which replays the event but not the values.

What it is and is not:

- **The state after each roundtrip, not the event.** A step is the app's
  attributes once the roundtrip finished; the event the user pressed is not in
  the draft (the Errors tab has it for failed roundtrips; the
  [recorder](#recorder---replay-what-the-user-saw) adds it to every step).
- **As long as the drafts live** - 4 hours by default, see the expiry on the
  tab. Sticky (stateful) apps write no drafts while sticky.
- **Read as text.** The serialized state (asXML) is taken apart without
  loading a class from it - an app class that no longer activates cannot break
  the cockpit. Generic data references of an app are kept in the framework's
  own objects; *Framework objects* shows them.
- **Limits:** the newest 50,000 drafts, 100 sessions per list, the newest 500
  steps of a session, 1,000 fields per step (narrow them with the search). A
  search of the list reads the app of each session from its newest draft, so
  it looks at the newest 300 sessions only - the list says how many it
  searched and when older ones were left out.

**Drafts hold business data of other users.** The sessions are offered to
administrators only (`CHANGE`), and every opened or exported session is
written to the change log (`SESSION_VIEW`, `SESSION_EXPORT`), with the
session's first draft, its app and the user as the list shows it; so is every
search in the drafts (`DRAFTS_SEARCH`) and every failure analysis
(`ERROR_ANALYSIS`). Agree it with your works council like the rest of the
monitoring (see [Privacy](#privacy-and-the-works-council)).

Passwords stay hidden here too: a field named like a password (`PASSW...`,
`KENNWORT`, `PWD`, `SECRET`, case ignored), and a field the recorder saw bound
to an `Input` of type `Password` in the session, shows `***` in the step
viewer, the field history, the export and the search - which does not find
its value either. The cockpit's own sessions are not listed nor searched:
its drafts hold copies of what it showed. Closing a session forgets it - its
steps and recordings are not kept in the cockpit's state.

## Recorder - replay what the user saw

The drafts show what an app *held* after each step. What the user *saw* and
*did* - the screen, the button, the error box - never reaches a draft. The
recorder takes it from the roundtrip monitor: abap2UI5 hands the request
and the response of every roundtrip to `on_roundtrip`, and the cockpit's
monitor class stores both, untouched. There is nothing to add to an HTTP
handler - the recorder runs as soon as the monitor is switched on
(installation step 4) and its retention is not `0`.

A failed roundtrip has no response body at that point - abap2UI5 builds the
500 above its engine - so the recorder stores the error text in its place:
the exception chain with the error id the user saw.

A monitor class of your own that stands in front of the cockpit's (abap2UI5
calls the first implementer by name) forwards to both:
`z2ui5_cl_cockpit_rec=>record( )` for the figures and
`z2ui5_cl_cockpit_wire=>record_bodies( )` for the recorder.

To check it: click through any app, then open the **Installation** tab - the
row *Recorder of requests and responses* counts today's recordings.

It needs no abap2UI5 API beyond the monitor (the bodies are stored as they
went over the wire, and taken apart only when someone looks), never raises,
records only POST roundtrips, and never commits inside a sticky app's LUW -
those wait in the roll area like the monitor's entries.

What it gives you, in the session viewer:

- **"User did" per step** - the control pressed, by its label (`pressed
  Button "Save" (SAVE)`), and the fields typed before it (`typed Input
  "Customer" = 4712`).
- **"Shown" per step** - the message boxes, toasts and popups the response
  opened, error boxes highlighted.
- **Screen** - the screen of the step rebuilt from the recorded view XML and
  the model as the responses and inputs left it: the values in the fields,
  the rows of the tables (50 each), the popup on top with its buttons. Every
  event handler is emptied, a press in the copy fires nothing - and nothing
  runs by itself: an HTML control shows its content sanitized, and only the
  controls of the standard UI5 libraries (`sap.m`, `sap.f`, `sap.ui.core`,
  `sap.ui.layout` and its forms, `sap.ui.table`, `sap.ui.unified`,
  `sap.uxap`, `sap.tnt`, `sap.suite.ui.microchart`) are shown - of
  `sap.ui.core` only the controls that show what they are told (`Icon`,
  `Item`, `HTML`, `CustomData`, ...; no fragment, component or nested view),
  no `core:require` - XHTML/SVG
  elements, abap2UI5's helper controls (`z2ui5.cc`: storage, history,
  timer, websocket, ...), custom controls of addons or third parties are
  left out. The control
  the user pressed next is **outlined in orange** - on the popup when one
  was open. *Previous screen* / *Next screen* step through the session like
  a film, each screen with what the user did on it next - or that the next
  click failed.
- **Request / Response** - the raw bodies, the inputs, the view XML, and for
  a step whose next click ended in an HTTP 500 the failed request itself.
- **Story** - the session told line by line, ready for a ticket, with a
  copy button:

  ```
  10:02:11  [ZORDER] started
  10:02:40  pressed Button "Save" (SAVE) -> error box: Date invalid (1.2 s server, 6.2 s waited)
  10:03:20  [ZDELIVERY] event GO - next click failed: event SHIP
  ```

- **Signs of trouble** - in the session viewer, and as a column of the
  session lists (Drafts & Housekeeping, Live) to find the sessions worth a
  look: the same button three times within seconds, the same error box
  again, a failed click, the same button again after a wait of 5 s or more,
  a session that ended on an error. The lists read only ids and events of
  the recordings, the viewer also the error boxes.
- **Time per step** (with `run( )`) - the server's time for the roundtrip
  and how long the user waited for it in the browser (the frontend sends it
  with the next request), orange from the *slow roundtrip* setting: "1.4 s
  server, 6.2 s waited" right before the same button is pressed again
  explains the double click.

The Errors tab adds **"Messages users saw"**: the error and warning boxes and
toasts of the last days, per app and text, how often and for how many users.
Search it for the text from a ticket ("Material not found") - selecting a
message opens the session where it was shown last, at that step.

**Inputs right before an error** (Errors tab) - the fields users typed in a
roundtrip that answered with an error box or failed, how often that
happened when they typed them, the last message and the values typed when
it failed. Rows of a table count as one field:

```
ZORDER  MS_HEAD/DATE     2 errors of 3 typed  66 %  Date invalid   "31.02.2026", "30.02."
ZORDER  MT_ITEM/*/QTY    3 errors of 3 typed 100 %  Date invalid
```

A field with a high rate is where a process stumbles - a format users do not
expect, a check that tells them too late.

**Process variants** (Drafts & Housekeeping, and per app in the Apps tab
detail) - process mining on the recordings: every run from the start of a
session to where nothing continued it, written as its events in order and
counted. Runs of the same way are one variant:

```
ZORDER: (start) -> CREATE -> SAVE (failed) -> SAVE => ZDELIVERY: SHIP   12 runs  40 %
ZORDER: (start) -> CREATE -> SAVE (failed)                               5 runs  red
ZORDER: (start) -> SEARCH -> NEXT (repeated) -> DISPLAY                  9 runs
```

- an event is counted on the app whose screen it was pressed on, `=>` is an
  app change;
- a click that failed and was tried again stands in place (orange row), a
  run that ended in a failed click is red - the ways into an error, with
  how often each happens;
- `(repeated)` is the same event several times in a row, so paging through
  ten pages and through two is one way;
- reads no body, only ids and event names - up to 20,000 recordings;
- selecting a variant opens its newest run in the session viewer
  (administrators).

**Retention:** 2 days by default (Settings, *Recorder retention*; `0` stops
recording, the monitor keeps counting). The Installation tab shows
whether it records and warns above 7 days. Housekeeping purges it.

**Privacy:** the bodies are the business data the user typed and saw -
everything a screen shows. Recordings are read by administrators only and only
inside a session that is already written to the change log; the user is
stored under the pseudonym unless user tracking is `NAME`. Keep the retention
short and agree it with your works council like the rest of the monitoring.
What is typed into a password field is not stored: the value of every member
bound to an `Input` of type `Password` in the view of a response, and of every
member named like a password (`PASSW...`, `KENNWORT`, `PWD`, `SECRET`, case
ignored), is replaced by `***` in both bodies before they are written. The
password input is in the view of an earlier response - the one of the screen
the user typed on - so a request is masked with the names of that one too, and
of the responses after it that rendered no view. A field of another kind is
masked only when its name says so - name secret fields accordingly. The cockpit's own roundtrips are not recorded: its screens show the
recordings, sessions and figures of other users.

## Agents

When the [agent addon](https://github.com/abap2UI5-addons/mcp-app-endpoint) is installed
(detected by its class `z2ui5_cl_agent_settings` or its audit table
`Z2UI5_T_14`), the Agents tab reads its audit log and settings - with
dynamic SQL inside `TRY`, so there is no dependency either way:

- endpoint enabled yes/no, with the opted-in apps (implementers of
  `z2ui5_if_agent_app`), the APP rules and the agent administrators;
- calls per day, per app and per MCP client (name and version from
  `initialize`), each split into refused by **policy** (endpoint disabled, app
  not enabled or denied for agents, event forbidden or reserved for a human) and refused
  or failed otherwise (**validation** - wrong field or value, unknown or
  expired session, the app raised);
- the last calls with operation, event, outcome and text; the user only with
  user tracking `NAME`.

The traffic light gets an agent line: disabled is green; enabled without an
agent administrator is red; enabled with an `APP *` allow rule (every app
class, not only the opted-in ones) or with no reachable app at all is yellow.

## Alerts

Two rules, both on the Settings tab: an **error rate** and a **p95 response
time**, each "from" a threshold. They are evaluated on the aggregates of the
monitor, in a window of the UTC hour running now plus a number of full hours
before it (default: 1, so 60 to 120 minutes), per app and over all apps:

- an app with fewer roundtrips in the window than the minimum (default 20)
  raises nothing - three failures out of four are no alert;
- the line over all apps raises a rule only when no single app raises it
  already - it is there for the many small apps that stay below the minimum
  one by one, and one broken app is not reported twice;
- in mode `ERRORS` neither rule is evaluated - only failed roundtrips are
  recorded, so every rate would be 100 % and the p95 would be that of the
  failures.

The Overview tab evaluates the rules live: what is exceeded right now, and the
history. The **housekeeping job** `z2ui5_cl_cockpit_job=>run( )` keeps that
history in `Z2UI5_T_23`: an alert is *raised* by the first run that finds
the threshold exceeded and *cleared* by the first run that no longer finds it -
so a broken app costs one notification when it breaks and one when it is fine
again, not one per run. An app with fewer roundtrips in the window than the
minimum cannot be judged: its alert stays open until there are enough again
(a quiet night is no recovery), and a run whose evaluation fails changes
nothing. Two cases close an alert *without a verdict*, with a notification
that says so (never "below the threshold again"): its rule is switched off
(or not evaluated in the recording mode), or its app has had no roundtrip
at all for 7 days (removed, renamed, no longer used). An open alert is never
purged; a cleared one is kept as long as the aggregates. Schedule the job every 15 minutes (see
[Housekeeping and background jobs](#housekeeping-and-background-jobs)); without
it the Overview still shows what is exceeded, but nothing is kept or sent.

**Notifications** go to a class of your own implementing
`z2ui5_if_cockpit_notify` (found like the user exit, first implementer by
name). It gets one structure per raised or cleared alert - rule, app, value,
threshold, roundtrips, time, `<SID>/<client>` and a ready sentence - and is
called inside the job's LUW: the job commits after it, so a mail queued with
the released mail API is sent with that commit.

```abap
CLASS zcl_my_cockpit_notify DEFINITION PUBLIC FINAL CREATE PUBLIC.
  PUBLIC SECTION.
    INTERFACES z2ui5_if_cockpit_notify.
ENDCLASS.

CLASS zcl_my_cockpit_notify IMPLEMENTATION.
  METHOD z2ui5_if_cockpit_notify~notify.
    " ABAP Cloud - on Standard ABAP cl_bcs, or your chat webhook, or a ticket.
    " notify( ) may raise any cx_static_check: the cockpit notes it in the
    " alert history and goes on.
    DATA(lo_mail) = cl_bcs_mail_message=>create_instance( ).
    lo_mail->set_sender( 'abap2ui5@example.com' ).
    lo_mail->add_recipient( 'basis-team@example.com' ).
    lo_mail->set_subject( CONV #( |[{ alert-system }] { alert-event }: { alert-text }| ) ).
    lo_mail->set_main( cl_bcs_mail_textpart=>create_instance(
      iv_content      = alert-text
      iv_content_type = 'text/plain' ) ).
    lo_mail->send( ).
  ENDMETHOD.
ENDCLASS.
```

Whatever the class raises is caught and noted in the alert history
("Notification" column) - a failing notification never stops the job. The
button **Send a test notification** on the Settings tab calls the class with
event `TEST` (administrators only, written to the change log). Without a
class, alerts are still evaluated, kept and shown - only nobody is told, and
the Overview says so.

## Housekeeping and background jobs

The Drafts & Housekeeping tab deletes expired drafts (older than the expiry the
framework computes - 4 hours by default, or what your user exit sets) through
the framework's own draft store, and purges the cockpit's rows past their
retention. For a job, call `z2ui5_cl_cockpit_job=>run( )` - it also evaluates
the [alerts](#alerts), so schedule it every 15 minutes when you want to be
notified. Its three parts - the own tables, the drafts, the alerts - fail
on their own: a purge that fails (a lock timeout, a half-imported table) is
rolled back and named in the job's message, and the drafts and the alerts
still run:

The own tables include the locations (`Z2UI5_T_38`, by the retention of the
aggregates), the live activity (`Z2UI5_T_20`, a day), the session track
(`Z2UI5_T_37`, a day) and the problems marked done (`Z2UI5_T_35`,
`Z2UI5_T_36`, after *Delete problems done after*).

- **Standard ABAP** - a two-line report, scheduled in SM36:

  ```abap
  REPORT z2ui5_cockpit_job.
  z2ui5_cl_cockpit_job=>run( ).
  ```

- **ABAP Cloud** - an application job: a class of your own implementing
  `if_apj_dt_exec_object` / `if_apj_rt_exec_object` whose `execute` calls
  `z2ui5_cl_cockpit_job=>run( )`, plus the job catalog entry and template.

## Roadmap

- **Export** of the aggregates to OpenTelemetry / SAP Cloud ALM, so abap2UI5
  shows up next to the rest of the landscape.
- **Reproduce with the user's input** - record the model delta and the event
  arguments of a failed roundtrip (opt-in, privacy!) so the replay sends them
  too.
- Per-app authorization overview: which roles may start which app classes.

## Development

```
npm ci
npm run lint            # abaplint, Standard ABAP 7.50, both packages
npm run lint:cloud      # ABAP Cloud
npm run check:702       # a scratch copy downported and linted (src/ untouched)
npm run check:abap2ui5  # the abap2UI5 linter: views, bindings, chain layout
npm run unit            # the ABAP Unit tests on abap2UI5's transpiled runtime
npm run check           # most of what the ci workflow runs: the short-text
                        # check, the three lints, the abap2UI5 linter, the rename
```

**Unit tests.** The pure logic has ABAP Unit tests (`*.clas.testclasses.abap`):
p95 from the histogram, the runtime hint rules, error grouping, unused apps,
the privacy modes and the daily salt rotation, the recorder's aggregation,
the security traffic light and the agent check from given structures, the
access decision, the Agents figures, when an error can be reproduced, the
alert rules with what a run raises and clears, and the Jira request with what
the HTTP sender refuses before anything is sent. The
classes that touch the database (`ltcl_salt`, `ltcl_rec`, `ltcl_stats_db`,
`ltcl_session_db`, `ltcl_wire_db`) are `RISK LEVEL
DANGEROUS`: they write rows of the test app `ZZ_COCKPIT_UNIT_TEST` on days in
2099, never commit, and delete and roll back in `teardown`. Without a system
they run on abap2UI5's transpiled runtime (SQLite behind the database
statements, so the `DANGEROUS` classes run too): `npm run unit` runs every
`Z2UI5_CL_COCKPIT*` test, `UNIT_FILTER=ltcl_rec npm run unit` only those whose
`OBJECT: class->method` contains the text. `.github/scripts/unit.mjs` is the
whole recipe, and the `unit` job of the `ci` workflow runs the same script on
every push to main and every pull request: a checkout of abap2UI5 (the branch with
`z2ui5_if_ui5_monitor`) in `.unit/abap2UI5` (git-ignored; cloned on the first
run, refreshed on every later one), `npm ci` there, `src/01` and `src/02`
copied in as one more package, `npm run downport && npm run auto_transpile`,
then the generated tests - each one printed, exit code 1 on any failure or
when none ran. The first run takes a few minutes.

## Contributing

Issues and pull requests are welcome - see [CONTRIBUTING.md](CONTRIBUTING.md)
and, for the rules of the code, [AGENTS.md](AGENTS.md). Security issues:
the [security policy](https://github.com/abap2UI5-addons/app-admin-cockpit/security/policy).

## License

MIT - see [LICENSE](LICENSE).
