# Contributing

Usage, errors, performance and a security traffic light of an abap2UI5 installation at a glance.

## Before you open a pull request

Run what CI runs:

```sh
npm ci
npm run check
```

`npm run check` runs most of what the workflows run on a pull request - the
7.02 gate (`npm run check:702`) and the unit tests (`npm run unit`) are not
part of it, run them as well.

## What the gates are

| Gate | What it proves |
| --- | --- |
| `npm run lint`, `npm run lint:cloud` | abaplint for Standard ABAP 7.50 and ABAP Cloud |
| `npm run lint:standalone` | `src/01` against an abap2UI5 release without the monitor hook - the package split holds |
| `npm run check:702` | a scratch copy of `src/` downported to 7.02 and linted (not part of `check`; `src/` stays untouched) |
| `npm run check:shorttext` | every class and interface has the same short text in its `.xml` (`<DESCRIPT>`) and in its `shorttext synchronized` ABAP Doc line |
| `npm run check:abap2ui5` | the [abap2UI5-linter](https://github.com/abap2UI5/linter) over the app classes and their views |
| `npm run rename` | the namespace rename still works |
| `npm run unit` | the ABAP Unit tests on abap2UI5's transpiled runtime (not part of `check`: it builds a checkout of abap2UI5) |

AGENTS.md has the privacy and access rules - read them before touching what the cockpit records.

## Conventions

English for code, comments, commit messages and pull requests. Commit subjects
are written in the imperative and describe the outcome, not the mechanics. One
topic per pull request. The wider rules the whole ecosystem follows live in
[abap2UI5's CONVENTIONS.md](https://github.com/abap2UI5/abap2UI5/blob/main/.github/shared/CONVENTIONS.md).
