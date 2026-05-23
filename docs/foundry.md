# Foundry Setup

Foundry was already installed on this PC at:

```text
C:\Users\jromb\VibeCoded Projects\bugbounty\bug-bounty-workbench\.tools\foundry\bin
```

The binaries were copied into this workspace at:

```text
.tools\foundry\bin
```

The `.tools/` folder is ignored by Git to avoid committing large binaries. The activation script remains tracked:

```powershell
.\activate-foundry.ps1
```

Verified versions:

```text
forge 1.7.1
cast 1.7.1
anvil 1.7.1
```

## The Graph Dependencies

From `targets/thegraph/contracts`, dependency installation was completed with:

```powershell
pnpm install --ignore-scripts
```

The normal `pnpm install` populated dependencies but failed on a Windows postinstall command in `packages/contracts-test` because `scripts/setup-symlinks` was invoked in a non-Windows-compatible way. Ignoring scripts was enough for Forge import resolution and compilation.

## Verified Compile

From `targets/thegraph/contracts/packages/horizon`:

```powershell
forge build
```

Result:

```text
Compiler run successful
```

## Coverage Status

`forge coverage` is not yet complete. It started after dependencies were installed, but the full Horizon coverage run exceeded the local timeout. Use a longer-running terminal session for coverage, or start with targeted tests while investigating specific contracts.
