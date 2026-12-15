# Validation record

## Python detection fix — 2026-12-15

- Replaced discovery-only Python selection and the local duplicate-`python` workaround with the same resolver used by Design Team. It executes a Python 3.7+ probe through `python`, `python3`, then `py -3`, skipping unusable commands and preserving executable paths and launcher arguments. Python 3.7 is the minimum needed by the installers' standard-library calls; no Store alias setting changes are needed when a compatible interpreter is available.
- `scripts/Test-Package.ps1` now includes `scripts/Test-PythonDetection.ps1`. The regression suite requires Python 3.7+, PowerShell and Git, with no additional dependencies or network access. It exercises the real probe and temporary command fixtures for broken Store aliases, failed launches, invalid output, nonzero exits, Python 3.6 rejection, fallback order, spaced paths, launcher arguments and missing interpreters. It also checks both installer branches, preview behavior, existing coordinator preservation, overwrite refusal and coordinator-only installation.
- On Windows with PowerShell 7.5.4 and Python 3.15.2, package validation and all 16 Python detection checks passed. The existing offline Python unittest passed, and the actual `-InstallAllSkills -WhatIf` preview listed all 11 pinned repositories without downloading them. Tests install only into a unique temporary workspace and simulate upstream copying; global installed skills are not modified.
- The resolver is identical to Design Team's implementation and uses portable PowerShell command discovery and argument splatting. Linux and macOS runtime execution remains unverified in this session. Windows PowerShell 5.1 was previously blocked by its execution policy; no policy or system settings were changed. Full upstream downloads and third-party workflows were not run.

## Distinct triage skills — 2026-12-05

- Installed the pinned Anthropic and YesWeHack skills together as `finding-triage` and `report-triage` in a fresh temporary installation. Verified their frontmatter names, licenses, YesWeHack reference and bundled Anthropic checkpoint helper. The helper returned the expected absent-state response in an isolated working directory.
- A focused offline test checks the name adaptation and helper/reference copies. Existing `triage` folders are retained on upgrade. Native Codex discovery and complete triage workflows remain unverified; the Anthropic smoke test needs a full harness checkout.

## Eleven-repository catalog and optional skill installation — 2026-12-05

- The 11 catalog entries matched the GitHub star list at the time of review. AgentGuard was removed from the current catalog and downloader; the historical checks below describe their original revision.
- On Linux with PowerShell 7, Python 3 and Git, installed 169 skill directories from all 11 pinned sources into an isolated folder. The Anthropic and YesWeHack `triage` directories conflict; the latter was reported and skipped. A second run skipped existing directories and preserved a marker file. Both installer preview modes created no files; the default installer refused an overwrite.
- This tests copying and conflict handling only. Codex discovery, native host compatibility, scanner execution and upstream dependencies were not tested. Some skills require resources from a full checkout.

## Twelve-repository catalog — 2026-11-18

- `scripts/Test-Package.ps1` passed on PowerShell 7.5.4. It checked the skill frontmatter and invocation, 28 local Markdown links, 6 HTML links/assets, both SVGs, PowerShell syntax and matching repository identities across the catalog, both READMEs, prerequisites and an offline downloader manifest. In an isolated copy, removing Claude Kit from the downloader or replacing its URL in the Vietnamese table caused the expected failures.
- Both SVGs were rendered and inspected. The source selector and the hero display the current count without clipping.
- In a temporary destination the installer preview wrote nothing. The installed skill matched the source file-for-file by SHA-256, including the Claude Kit reference, and the installer refused an overwrite.
- The downloader preview wrote nothing. An upgrade fixture containing the previous catalog directories fetched only `yeswehack/claude-kit`. Its recorded commit matched the checkout at `3928c3475bae5211835d05190d17fa1c445dd6f7`. Existing marker files survived. A repeat run wrote a separate manifest with 12 `existing_unverified` records and preserved the original manifest. A simulated clone failure produced a failed record, preserved later entries and returned an error.
- Reviewed all 15 [behavioral scenarios](validation-scenarios.md) against the coordinator instructions. In a same-agent walkthrough, a same-tenant trace left a draft’s cross-tenant claim unsupported. The write-up of a confirmed export issue cited the supplied redacted artifact. Missing program rules withheld submission readiness. Routine synthesis skipped Claude Kit. These were review decisions on fixtures, without a live target or independent reviewer.
- A YAML parser validated both the skill frontmatter and invocation metadata. The optional external `quick_validate.py` could not start because the available Python runtime lacks PyYAML. Windows PowerShell 5.1 parsed all three scripts successfully. Its local execution policy blocked running the suite on that host.
- `git diff --check` passed. Live scanner interoperability across the catalog remains untested.

## README and visual assets — 2026-10-28

- Updated the primary README to English, retained the Vietnamese guide, and added original SVG banner/pipeline artwork to both language versions.
- Added the missing upstream prerequisites guide and checked internal README/documentation links.
- Updated the structural checker to cover HTML `img src` and `a href` targets as well as Markdown links, and to parse both SVG assets as XML.
- Executed `scripts/Test-Package.ps1`: **PASS** — 19 Markdown links, 6 HTML assets/links, 2 valid SVG documents, the catalog at that revision, PowerShell syntax and invocation metadata.
- `git diff --check` passed. The first headless Edge rendering attempt failed with access-denied errors in its local process/cache sandbox. A subsequent approved elevated run rendered both SVGs successfully. The generated hero and pipeline preview PNGs were visually inspected for readability and layout; the actual GitHub README rendering has not been checked.
- Live upstream integration was untested at this revision.

## Initial package checks — 2026-10-27

- Passed `scripts/Test-Package.ps1`: required SKILL frontmatter, six local reference links, the initial catalog, PowerShell script syntax, and default prompt referencing `$security-team`.
- Installer tested in a temporary workspace: every copied file matched its source hash, an existing destination was rejected, and `-WhatIf` wrote no files.
- Toolkit downloader tested with `-WhatIf` (no writes/network) and existing fixture directories for the initial catalog. It preserved the directories and recorded each as `existing_unverified`. Actual network cloning and partial network-failure recovery were not exercised.
- Reviewed instructions for survey versus execution, unavailable tools, scoped delegation, duplicate findings, source drift, and upstream auto-commit conflicts. This was author review, not independent agent testing.
- The bundled `skill-creator` Python validator was attempted but could not run: the available Python command resolves to a Windows app alias without a working interpreter. No dependency was installed to bypass this limitation.
- No live audit, scanner execution, real user skill installation, cloud connection, hook activation or end-to-end toolkit integration test was performed. The installer test only copied into an isolated temporary workspace.
- `validation-scenarios.md` contains future behavioral acceptance cases; those cases have not been executed by an independent agent.

The package is a usable instruction-based skill for project-specific planning and permitted audit work. Executable compatibility must be established per selected upstream and host during the first pilot.
