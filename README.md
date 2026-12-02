# lookml-conformance

[![CI](https://github.com/looker-open-source/lookml-conformance/actions/workflows/ci.yml/badge.svg)](https://github.com/looker-open-source/lookml-conformance/actions/workflows/ci.yml)
[![Citations](https://github.com/looker-open-source/lookml-conformance/actions/workflows/citations.yml/badge.svg)](https://github.com/looker-open-source/lookml-conformance/actions/workflows/citations.yml)
[![Python 3.10+](https://img.shields.io/badge/python-3.10%2B-blue)](pyproject.toml)

A conformance suite for tools that resolve LookML projects: metadata catalogs, orchestrators,
parsers and linters that read LookML from git instead of asking a Looker instance.

Parsing a `.lkml` file is the easy part; [`lkml`](https://github.com/joshtemple/lkml) does it well.
The hard part is resolving a project the way Looker does: following `include:` statements per
model, applying refinements in include order, merging `extends`, and substituting manifest
constants. Every tool that builds lineage from LookML implements this resolution itself, and then
traces each view to the tables it reads. This suite checks both against the Looker documentation.

Created and maintained by [Joseph Axisa](https://github.com/josephaxisa). To cite the suite, see [CITATION.cff](CITATION.cff).

Results and case explorer: https://looker-open-source.github.io/lookml-conformance/

## Results

Released versions, scored on 2026-11-29 on Linux (ext4) ([full scorecard](results/latest.md)). The 160 verdicts on the original 40 cases are identical to the 2026-10-20 run on macOS (APFS):

| Tool | Version | Confirmed | All |
| --- | --- | ---: | ---: |
| [node-lookml-parser](https://github.com/fabio-looker/node-lookml-parser) | `lookml-parser` 9.1.0 | 28 / 36 | **28 / 36** |
| [Dagster](https://github.com/dagster-io/dagster) | `dagster-looker` 0.29.25 | 21 / 41 | **21 / 41** |
| [DataHub](https://github.com/datahub-project/datahub) | `acryl-datahub[lookml]` 1.7.0.14 | 15 / 36 | **15 / 36** |
| [OpenMetadata](https://github.com/open-metadata/OpenMetadata) | `openmetadata-ingestion[looker]` 2.0.5.0 | 7 / 36 | **7 / 36** |

A case applies to a tool only when the tool emits what the case checks:

- node-lookml-parser builds no lineage, so the five lineage cases do not apply to it.
- OpenMetadata reads explores from the Looker API, and the view model of the released version has
  no field `filters`, no `timeframes` and no derived table parameters other than `sql`. The explore
  cases, r09, r11 and r13 do not apply to it. The adapter reads this from the installed version, so
  r09 applies to versions that keep measure filters.
- DataHub's LookML source emits views but not explores (those come from its Looker API source), and
  its view fields carry no `filters` or `timeframes`. The explore cases, r09, r11 and r13 do not
  apply to it.
- Dagster hands the resolved LookML of each view and explore to its public translator class, which
  users override to build assets, so every case applies to it.

Each adapter runs its tool the way a user runs it and reports what that run produces:

- DataHub: the adapter runs `LookMLSource` over the whole project, as `datahub ingest` does. The
  source emits one entity per view, not one per model: it reads the model files in path order, and
  the first model that includes a view decides what the entity holds. The adapter reports that
  entity under every model that includes the view, so r03, m01 and m02 fail for any tool version that
  emits one entity for a view two models resolve differently. Two options differ from the
  source's defaults: `process_refinements` is on (the default is off), so that the refinement
  resolver runs, and `emit_reachable_views_only` is off (the default is on), so that views no
  explore reaches, such as those of the lineage cases, are emitted.
- OpenMetadata reads view files in the order `os.walk` lists them and Dagster in the order
  `Path.rglob` lists them; the adapters keep the tools' own listing. That order depends on the file
  system: APFS (macOS) lists a directory in an order fixed by the file names, and ext4 (Linux) in
  an order that also depends on a hash seed chosen when the file system was created. The 12 cases
  whose answer depends on the order of two files also run with the contents of those files
  exchanged, and pass only if they pass in both layouts ([file order](docs/case-format.md#file-order)).
  A tool that reads files in listing order instead of include order fails them on any file
  system. Dagster passes r10 as written only because APFS lists `r_final.view.lkml` after
  `r_later.view.lkml` (it has no notion of `final: yes`), and fails it with the two files
  exchanged. Two cases cannot be made independent of the listing, because their expectation
  follows the paths themselves: i01 (Dagster) and i07 (Dagster and OpenMetadata) can still resolve
  differently on another machine.
- node-lookml-parser finds the files with its own glob (`**/*.lkml`, without LookML dashboards) and
  sorts their paths, so its results do not depend on the file system.

## Prior work

[`lkml`](https://github.com/joshtemple/lkml) parses individual `.lkml` files. Before this suite, there was no shared reference for the next step, resolving a whole project. Each tool listed below implements include order, refinements, `extends` and constants on its own, and tests that logic only against its own fixtures. Looker's documentation describes the behavior in prose but ships no executable cases. This suite turns those rules into cases a tool can run.

## Fixes made upstream

Defects found with the suite and fixed in the tools themselves:

| Project | Change | Cases | Status |
| --- | --- | --- | --- |
| node-lookml-parser | [#43](https://github.com/fabio-looker/node-lookml-parser/pull/43): a single `;` inside a `;;` block | p01 | Merged 2026-10-12, released in 9.1.1 |
| node-lookml-parser | [#46](https://github.com/fabio-looker/node-lookml-parser/pull/46): field `filters` stay additive under refinement | r09 | Merged, released in 9.3.1 |
| node-lookml-parser | [#47](https://github.com/fabio-looker/node-lookml-parser/pull/47): project wildcards do not reach imported projects | i05 | Merged, released in 9.3.1 |
| node-lookml-parser | [#49](https://github.com/fabio-looker/node-lookml-parser/pull/49): `extends` stays additive, root `$name` kept across refinements | extends | Merged 2026-10-27, released in 9.3.1 |
| node-lookml-parser | [#48](https://github.com/fabio-looker/node-lookml-parser/pull/48): preserve declarations named `errors` or `info` | p03 | Open (deferred for v10) |
| OpenMetadata | [#35773](https://github.com/open-metadata/OpenMetadata/pull/35773) (fixes [#35684](https://github.com/open-metadata/OpenMetadata/issues/35684)): refinements no longer create phantom `+view` models | refinements | Merged 2026-10-26 |
| DataHub | [#20583](https://github.com/datahub-project/datahub/pull/20583) (for [#20582](https://github.com/datahub-project/datahub/issues/20582)): refinement and include resolution | refinements, includes | In review |
| Dagster | [#34354](https://github.com/dagster-io/dagster/pull/34354): derived tables keep the tables their SQL reads | l03 | In review |

## Used by

Projects that run these cases in their own tests (see [Using the cases in your own tests](#using-the-cases-in-your-own-tests)). To be listed, open an issue with a link to where your tests use them.

_None listed yet._

## Cases

41 cases in eight categories. [CASES.md](CASES.md) lists each one with its rule and quotes.

| Category | Cases | What it covers |
| --- | ---: | --- |
| Refinements | 14 | Overrides, field-level merges, include order, order within a file, additive `filters`, `final: yes`, `derived_table` merges |
| Includes | 9 | Wildcards, nested includes, relative paths, imported projects, cycles, dashboard files |
| Extends | 4 | Several parents, `extends` added by a refinement, child overrides |
| Model scope | 2 | A refinement does not leak into a model that does not include it; two models can each include their own view of the same name |
| Explores | 2 | `view_name`, `from`, join `from`, explore refinements |
| Constants | 2 | `@{NAME}` in `sql_table_name` and derived table SQL |
| Lineage | 5 | `${view.SQL_TABLE_NAME}` in derived tables, chains of derived tables, references to refined views, native derived tables |
| Syntax | 3 | `;` and `#` inside SQL blocks, fields named `errors` and `info` |

A case is a directory with a minimal LookML project and a `case.json` that states the rule, quotes
the Looker documentation it comes from, and lists the expected resolution per model:

```json
{
  "id": "r04_later_include_wins",
  "title": "Refinements apply in include order: the file included last wins",
  "rule": "When two included files refine the same view, the file included last wins.",
  "status": "confirmed",
  "citations": [
    {
      "url": "https://docs.cloud.google.com/looker/docs/lookml-refinements#order",
      "quote": "Refinements from files included last will override refinements from files included earlier."
    }
  ],
  "expect": {"models": {"m": {"views": {"orders": {"sql_table_name": "from_a"}}}}}
}
```

All 41 cases are **confirmed**: 30 follow directly from the quoted Looker documentation (`basis: ["documentation"]`), and the remaining 11 cover behavior the documentation leaves open and were verified against Looker `26.24.0` (`basis: ["observation"]`, [notes](results/looker/2026-11-24/NOTES.md)) through the [Looker adapter](docs/looker-adapter.md) ([procedure](docs/confirming-provisional-cases.md)).
`lookml-conformance check-citations` fetches every cited page and fails if a
quote is no longer on it.

A case whose answer depends on the order of two files lists them in `order_variants`. The runner
resolves the project as written and with the contents of the two files exchanged, include
statements rewritten to match, so a pass means the tool follows include order rather than the order
in which the file system happened to list the files ([file order](docs/case-format.md#file-order)).

## Usage

Requires Python 3.10 or later. The runner has no dependencies.

```bash
git clone https://github.com/looker-open-source/lookml-conformance
cd lookml-conformance
pip install -e .
```

Reproduce the published scorecard. `setup` installs each tool version pinned in
[`adapters.json`](adapters.json) into `.envs/<tool>/` (uses `uv` if installed, otherwise `venv`;
node-lookml-parser needs `npm`):

```bash
lookml-conformance setup --python python3.11
lookml-conformance run                                 # all tools, about 10 seconds
lookml-conformance run --adapter datahub --only r0     # one tool, cases whose id contains "r0"
```

Each adapter process resolves a batch of cases, so a tool's start-up cost is paid once per batch.
`--no-batch` starts one process per project instead.

Score a branch or a local build. Install the branch and this package into one environment, then
pass the adapter command:

```bash
pip install -e ../datahub/metadata-ingestion -e .
lookml-conformance run --command "python -m lookml_conformance.adapters.datahub" --name datahub-branch
```

`run` exits with status 1 when any applicable case fails, so the same command works as a CI step.
`--json` and `--markdown` write the scorecard.

Other commands:

| Command | Does |
| --- | --- |
| `list` | List the cases |
| `validate` | Check every `case.json` against the case format |
| `report results/latest.json` | Render a JSON scorecard as Markdown |
| `catalog` | Regenerate `CASES.md` |
| `check-citations` | Check that every quote is still on its page (needs network) |
| `site` | Regenerate `site/data.json` for the website |
| `adapters` | List the adapters in `adapters.json` and those installed as entry points |
| `new-adapter NAME` | Write a starting point for a new Python adapter |
| `check-adapter` | Check that an adapter's output follows the protocol on every case |

## Using the cases in your own tests

A tool can also run the cases in its own test suite, without installing this package. Copy a
case's `case.json` and `project/` from a tagged release, keep the release's license notice, and
put a short note at the top of the copy:

```text
From lookml-conformance <release>, case <id>
https://github.com/looker-open-source/lookml-conformance/tree/<release>/cases/<category>/<id>
```

Then write one test that resolves each copied `project/` with your tool and checks the result
against `expect` ([how values are compared](docs/case-format.md#expectations)). Mark the cases your
tool fails today as strict expected failures:

```python
KNOWN_FAILURES = {"r09_field_filters_are_additive": "filters are replaced, not appended"}


@pytest.mark.parametrize("case_file", CASES, ids=lambda p: p.parent.name)
def test_lookml_conformance(case_file, request):
    case = json.loads(case_file.read_text())
    if case["id"] in KNOWN_FAILURES:
        request.applymarker(pytest.mark.xfail(reason=KNOWN_FAILURES[case["id"]], strict=True))
    ...
```

A change that breaks a passing case fails the run. A fix that makes a known failure pass also fails
it, until the case is removed from the list. To update, copy the cases again from a newer release.

Two keys of `case.json` change how a case is checked. `unordered` lists parameters to compare in any
order. `order_variants` lists pairs of files: the case passes only if it also passes with the
contents of each pair exchanged and the include statements that name them rewritten
([file order](docs/case-format.md#file-order)). To check those layouts too, write them with
`lookml_conformance.file_order.layout`, or exchange the files by hand.

## Adapters

An adapter runs one tool on LookML projects and prints one JSON line per project. It reports what
the tool produces and nothing more: it must not merge refinements, substitute constants, or fill any
other gap the tool leaves.

| Tool | Adapter command |
| --- | --- |
| OpenMetadata | `python -m lookml_conformance.adapters.openmetadata` |
| DataHub | `python -m lookml_conformance.adapters.datahub` |
| Dagster | `python -m lookml_conformance.adapters.dagster` |
| node-lookml-parser | `node src/lookml_conformance/adapters/node_lookml_parser.js` (set `LOOKML_PARSER_PATH` to test a checkout) |
| Looker itself | `python -m lookml_conformance.adapters.looker` (needs a Looker instance; see [docs/looker-adapter.md](docs/looker-adapter.md)) |

Adding a tool takes one class with one method:

```bash
lookml-conformance new-adapter my-tool      # writes the class, with the steps to fill in
lookml-conformance check-adapter --command "python src/lookml_conformance/adapters/my_tool.py"
```

A tool can also ship its adapter in its own package, registered under the
`lookml_conformance.adapters` entry point group; `lookml-conformance run --adapter my-tool` then
finds it without changes to this repository. See [docs/writing-an-adapter.md](docs/writing-an-adapter.md)
for the walkthrough and [docs/adapter-protocol.md](docs/adapter-protocol.md) for the output format,
also available as a [JSON Schema](docs/adapter-output.schema.json).

## Repository layout

```text
cases/<category>/<id>/       case.json and project/ (a minimal LookML project)
src/lookml_conformance/      loader, judge, runner, file order layouts, scorecards, CLI, Adapter base class
src/lookml_conformance/adapters/   one adapter per tool, plus kit.py with helpers for writing them
adapters.json                tools in the published scorecard: command and pinned version
results/latest.{json,md}     published scorecard
study/                       corpus study (1,996 -> 1,782 -> 156 -> 18 repos), funnel scripts, and differential harness
site/                        website (GitHub Pages)
docs/                        case format, adapter protocol and schema, adapter walkthrough
tests/                       unit tests; tests/adapters/ also re-runs installed tools (pytest -m integration)
```

## Development

```bash
uv sync --group dev
uv run pytest                    # unit tests
uv run pytest -m integration     # re-run installed tools against results/latest.json
uv run ruff check . && uv run ruff format --check . && uv run mypy
```

## License and disclaimer

Licensed under the [Apache 2.0 License](LICENSE).

This is not an officially supported Google product. This project is not eligible for the
[Google Open Source Software Vulnerability Rewards Program](https://bughunters.google.com/open-source-security).
