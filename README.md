# Pashov Audit BB - The Graph

Bug bounty workspace for The Graph Immunefi target using Pashov skills, Foundry, and locally cloned target code.

## Contents

- `targets/thegraph/TARGET_BRIEF.md` - Immunefi target summary, rules, rewards, scope, and resources.
- `targets/thegraph/scope-assets.csv` - Full smart-contract scope captured from Immunefi.
- `targets/thegraph/AUDIT_START.md` - Practical first-pass audit workflow and Pashov prompts.
- `reports/thegraph/x-ray/` - X-ray output copied out of the target repo for tracking in this workspace.
- `docs/foundry.md` - Foundry integration notes.
- `CHANGELOG.md` - Completed request log with verification notes.

## Target Code

The target repositories are tracked as Git references:

- `targets/thegraph/contracts` -> `graphprotocol/contracts`
- `targets/thegraph/token-distribution` -> `graphprotocol/token-distribution`
- `skills` -> `pashov/skills`

If submodules are initialized from a fresh checkout:

```powershell
git submodule update --init --recursive
```

## Local Tooling

Foundry was found locally and copied into `.tools/foundry/bin`, but `.tools/` is intentionally ignored so large binaries are not committed. To activate it in this workspace:

```powershell
.\activate-foundry.ps1
```

The Graph monorepo dependencies can be installed from `targets/thegraph/contracts`:

```powershell
pnpm install --ignore-scripts
```

## Current Audit Status

- Pashov skills installed locally in Codex: `solidity-auditor` and `x-ray`.
- Immunefi scope captured: 35 smart-contract assets.
- X-ray report generated for `targets/thegraph/contracts/packages`.
- Foundry available and verified: `forge`, `cast`, and `anvil` version `1.7.1`.
- Horizon package compile verified with `forge build`.
- Full coverage is pending because `forge coverage` for Horizon exceeded the local 5-minute run window.

## Next Best Actions

1. Run focused Pashov Solidity auditor passes from `targets/thegraph/AUDIT_START.md`.
2. Start with Horizon staking, RecurringCollector, SubgraphService, RewardsManager, bridge gateway, and GraphTokenLockWallet.
3. For any candidate issue, write a local Foundry PoC before drafting an Immunefi submission.
