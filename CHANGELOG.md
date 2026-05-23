# Changelog

## 2026-05-23

### Added Pashov skills

- Cloned `pashov/skills`.
- Installed Codex skills:
  - `solidity-auditor`
  - `x-ray`
- Verified installed skill folders under the local Codex skills directory.

### Prepared The Graph Immunefi target

- Captured the live Immunefi program details, rules, rewards, scope, and resources.
- Wrote `targets/thegraph/TARGET_BRIEF.md`.
- Wrote `targets/thegraph/scope-assets.csv` with 35 smart-contract assets.
- Wrote `targets/thegraph/AUDIT_START.md` with focused Pashov run commands.
- Cloned target repositories:
  - `graphprotocol/contracts`
  - `graphprotocol/token-distribution`

### Ran Pashov x-ray

- Ran x-ray enumeration against `targets/thegraph/contracts/packages`.
- Generated tracked report copy under `reports/thegraph/x-ray/`.
- Generated:
  - `x-ray.md`
  - `entry-points.md`
  - `invariants.md`
  - `architecture.json`
  - `architecture.svg`
  - entry point grep outputs
  - git security analysis JSON

### Integrated Foundry

- Found existing Foundry install on this PC.
- Copied Foundry binaries into local `.tools/foundry/bin` for workspace use.
- Added `activate-foundry.ps1`.
- Verified:
  - `forge 1.7.1`
  - `cast 1.7.1`
  - `anvil 1.7.1`
- Installed Graph monorepo dependencies with `pnpm install --ignore-scripts`.
- Verified Horizon package compiles with `forge build`.
- Attempted `forge coverage`; full Horizon coverage exceeded the local timeout and remains pending.
