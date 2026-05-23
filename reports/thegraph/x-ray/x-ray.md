# X-Ray Report

> The Graph contracts packages | 16,060 Solidity nSLOC | 41404393 (`main`) | Foundry/Hardhat monorepo | 23/05/26

---

## 1. Protocol Overview

**What it does:** The Graph coordinates GRT staking, curation, indexing allocations, dispute/slashing, L1/L2 bridging, and Horizon payment flows for decentralized data services.

- **Users**: Indexers/service providers stake and allocate, delegators delegate, curators signal, payers fund escrow, consumers pay through vouchers or agreements.
- **Core flow**: GRT moves from users into staking/escrow/curation pools, then is allocated, collected, slashed, withdrawn, bridged, or paid out through protocol-controlled accounting.
- **Key mechanism**: Hybrid staking, bonding-curve curation, signature-authorized payment collection, Arbitrum gateway bridge, and upgradeable protocol registry.
- **Token model**: GRT is the value token; curation pools mint per-subgraph GCS shares; L2GraphToken is bridge-minted/burned on Arbitrum.
- **Admin model**: Governor/owner roles configure parameters, proxies, gateways, pausing, mint allowance, oracle/eligibility hooks, and service parameters.

For a visual overview of the protocol's architecture, see the [architecture diagram](architecture.svg).

### Contracts in Scope

| Subsystem | Key Contracts | nSLOC | Role |
|-----------|--------------|------:|------|
| Legacy staking | `Staking`, `L1Staking`, `StakingExtension`, `Stakes` | 1,049 | Stake/delegate/allocate/close allocations and distribute rewards/fees. |
| Rewards | `RewardsManager`, `SubgraphAvailabilityManager` | 538 | Accrue, mint, take, reclaim, and eligibility-gate indexing rewards. |
| Disputes | `DisputeManager` legacy + Horizon `DisputeManager` | 799 | Accept/reject/draw disputes and route slashing/rewards. |
| Curation/GNS | `Curation`, `L2Curation`, `GNS`, `L1GNS`, `L2GNS` | 1,028 | Bonding-curve signal, subgraph ownership, and L1/L2 subgraph flows. |
| Bridge | `L1GraphTokenGateway`, `L2GraphTokenGateway`, `BridgeEscrow`, `L2GraphToken` | 443 | Lock/mint/burn GRT between Ethereum and Arbitrum. |
| Horizon staking | `HorizonStaking`, `HorizonStakingBase`, `ProvisionManager`, `StakeClaims` | 1,176 | Service-provider staking, provisioning, delegation, thawing, slashing. |
| Horizon payments | `PaymentsEscrow`, `GraphPayments`, `GraphTallyCollector`, `RecurringCollector` | 1,235 | Escrow deposits, voucher/agreement collection, receiver routing. |
| Subgraph service | `SubgraphService`, `AllocationManager`, `AllocationHandler`, `IndexingAgreement` | 1,482 | Register indexers, start/stop allocations, collect query/indexing fees. |
| Issuance | `IssuanceAllocator`, `RecurringAgreementManager`, `RewardsEligibilityOracle` | 1,326 | Direct allocation/eligibility/agreement accounting for rewards. |
| Token distribution | `GraphTokenLock*`, transfer tools, managers | 888 | Vesting locks, allowlisted forwarded calls, L1/L2 locked-token migration. |

### Backwards-Compatibility Code

- `token-distribution/*` appears both as its own repo and inside `packages/token-distribution`; it supports legacy GraphTokenLockWallet scope.
- `HorizonStaking._withdrawDelegatedLegacy` keeps pre-Horizon delegation withdrawal compatibility.
- `SubgraphService` preserves legacy allocation view/read paths while moving allocations into Horizon service flows.

### How It Fits Together

The core trick: GRT is locked into specialized accounting domains, and each domain delegates value movement to a small set of registry-controlled counterpart contracts.

### Legacy staking and rewards

```text
Indexer/User
├─> Staking.stake()/stakeTo()
│   └─> GraphToken.transferFrom() -> __stakes[indexer].deposit()
├─> Staking.allocateFrom()
│   └─> __stakes[indexer].allocate() -> RewardsManager.onSubgraphSignalUpdate()
└─> Staking.closeAllocation()
    ├─> RewardsManager.takeRewards()
    ├─> Curation.collect()
    └─> __stakes[indexer].unallocate()
```

### Horizon payment collection

```text
Payer
└─> PaymentsEscrow.deposit()
    └─> escrowAccounts[payer][collector][receiver].balance += tokens

Collector/Data service
└─> GraphTallyCollector.collect() / RecurringCollector.collect()
    └─> PaymentsEscrow.collect()
        └─> GraphPayments.collect() -> receiver / data service fee split
```

### Subgraph service allocation lifecycle

```text
Indexer/operator
├─> SubgraphService.startService()
│   └─> AllocationManager._allocate() -> AllocationHandler.allocate()
├─> SubgraphService.collect()
│   ├─> GraphTallyCollector / RecurringCollector
│   └─> HorizonStaking.lockTokens() via stake claim
└─> SubgraphService.stopService()
    └─> AllocationHandler.closeAllocation()
```

### Arbitrum GRT bridge

```text
L1 user
└─> L1GraphTokenGateway.outboundTransfer()
    ├─> GraphToken.transferFrom(user, BridgeEscrow)
    └─> Inbox.createRetryableTicket()

L2 counterpart
└─> L2GraphTokenGateway.finalizeInboundTransfer()
    └─> L2GraphToken.bridgeMint()
```

---

## 2. Threat & Trust Model

### Protocol Threat Profile

> Protocol classified as: **Staking/Payments Infrastructure** with **Bridge**, **Governance**, and **Token Vesting** characteristics

The dense code signals are stake/delegate/allocate/collect/withdraw/slash flows, plus Arbitrum gateway mint/burn and signature-based payments. This is not a single DeFi primitive; the main risk is cross-subsystem accounting divergence.

### Actors & Adversary Model

| Actor | Trust Level | Capabilities |
|-------|-------------|-------------|
| Governor / owner | Trusted | Instant setters for controller registry, curation/reward/staking params, bridge counterpart addresses, minter/gateway roles, pause guardians. |
| Pause guardian | Bounded | Can pause selected gateway/controller/service surfaces; does not replace all operational guards. |
| Indexer / service provider | Untrusted economic actor | Stakes, provisions, allocates, collects query/indexing fees, controls payments destination, can use operators. |
| Delegator | Untrusted economic actor | Delegates/undelegates/withdraws through share accounting and thaw queues. |
| Payer | Untrusted economic actor | Deposits escrow, authorizes payment signers, signs recurring agreements/vouchers. |
| Collector / receiver | Bounded by signatures and provisions | Calls collection paths against escrow and payment collectors. |
| Arbitrator / DisputeManager | Trusted/bounded | Resolves disputes, triggers slashing, fisherman rewards, and reclaim paths. |
| Arbitrum inbox/outbox/counterpart gateway | Trusted external bridge | Authenticates cross-chain messages and controls bridge mint/withdraw paths. |
| GraphTokenLock beneficiary | Bounded by lock manager | Can release vested tokens, approve protocol destinations, and forward allowlisted calls. |

**Adversary Ranking**

1. **Economic service provider** — The highest-value actor can shape allocations, payments, stake claims, and dispute exposure.
2. **Malicious payer or signer** — Payment collectors depend on signed RAV/RCA data and authorization state.
3. **Bridge/counterpart compromise or misconfiguration** — Gateway mint allowance and counterpart authentication guard L1/L2 GRT supply.
4. **Compromised governor/owner** — Most parameters and registry pointers can be changed instantly.
5. **Token-lock beneficiary with allowed forwarded calls** — GraphTokenLockWallet allows arbitrary calldata forwarding to manager-approved targets.

See [entry-points.md](entry-points.md) for the full permissionless entry point map.

### Trust Boundaries

- **Controller registry boundary** — `Controller.setContractProxy` and `Managed.syncAllContracts` define concrete counterpart addresses for legacy contracts; a bad registry entry changes downstream trust for all managed modules.

- **Horizon directory boundary** — `SubgraphService`, `PaymentsEscrow`, and collectors resolve staking/payments/curation/dispute contracts through directory helpers; every resolved address is a trust edge.

- **Bridge counterpart boundary** — `L1GraphTokenGateway.onlyL2Counterpart` and `L2GraphTokenGateway.onlyL1Counterpart` are the supply boundary for cross-chain mint/burn.

- **Payment signature boundary** — `GraphTallyCollector._recoverRAVSigner`, `RecurringCollector` agreement state, and `IndexingAgreement` RCA wrappers decide whether escrow can be moved.

- **Lock-manager boundary** — `GraphTokenLockWallet.fallback` forwards arbitrary user calldata to a manager-selected target keyed only by selector.

### Key Attack Surfaces

- **Horizon staking thaw queues** &nbsp;[[I-3](invariants.md#i-3), [I-4](invariants.md#i-4)] — `HorizonStaking._createThawRequest`, `_traverseThawRequests`, and `_fulfillThawRequest` mix linked-list order, nonce validity, and time gates; worth checking all shortened-period and slashed-pool paths.

- **Recurring payment collection math** &nbsp;[[X-1](invariants.md#x-1), [E-2](invariants.md#e-2)] — `RecurringCollector` is a large hotspot and `IndexingAgreement._tokensToCollect` multiplies time by terms before collector-side caps; worth tracing overflow/rounding and stale agreement updates.

- **Escrow collection postcondition** &nbsp;[[I-2](invariants.md#i-2), [X-2](invariants.md#x-2)] — `PaymentsEscrow.collect` approves `GraphPayments` then checks final balance consistency after external collection; worth confirming every receiver/data-service path preserves escrow accounting.

- **Bridge mint allowance and escrow shortfall** &nbsp;[[X-3](invariants.md#x-3)] — `L1GraphTokenGateway.finalizeInboundTransfer` can mint shortfall into escrow when escrow balance is insufficient; worth tracing allowance snapshots and manual parameter paths.

- **Legacy reward snapshots** &nbsp;[[E-1](invariants.md#e-1)] — `RewardsManager.updateAccRewardsPerSignal`, `takeRewards`, and `reclaimRewards` share subgraph-signal/reward accrual state; recent git fix history flags this area.

- **Curation bonding-curve empty pool behavior** &nbsp;[[I-1](invariants.md#i-1)] — `Curation.mint` initializes a per-subgraph GCS clone and reserves with a minimum deposit; worth checking first-deposit and all-signal-burn reset semantics.

- **GraphTokenLockWallet selector forwarding** &nbsp;[[X-4](invariants.md#x-4)] — fallback forwarding authorizes by 4-byte selector to a manager-set target; worth checking selector collisions, approval destinations, and revocable lock exclusions.

- **SubgraphService allocation close/active-agreement gate** &nbsp;[[X-5](invariants.md#x-5)] — `_onCloseAllocation` can cancel or block active agreements depending on `blockClosingAllocationWithActiveAgreement`; worth checking transitions across all stop/force-close paths.

### Upgrade Architecture Concerns

- **Proxy initialization surface** — Many legacy contracts use `onlyImpl initializer`; implementation/proxy deployment ordering should be treated as a deployment-phase risk.
- **Registry-driven upgrades** — `GraphProxyAdmin`, `Controller`, and `Managed` centralize implementation and counterpart discovery, expanding the blast radius of owner/governor changes.
- **Storage layout coupling** — Storage contracts such as `*Storage.sol` and inherited upgradeable bases make layout review mandatory before any targeted audit on newer Horizon packages.

### Protocol-Type Concerns

**As staking/payments infrastructure:**
- `HorizonStaking._delegate` calculates shares as `tokens * pool.shares / (pool.tokens - pool.tokensThawing)`; first/invalidated-pool paths deserve a focused rounding review.
- `SubgraphService._collectQueryFees` locks stake claims proportional to collected fees and dispute period; check claim release across repeated collections and stale allocations.
- `PaymentsEscrow.adjustThaw` allows thaw amount changes with optional timer reset behavior; map whether callers can create confusing thaw states.

**As a bridge:**
- `L1GraphTokenGateway._mintFromL2` depends on block-number-based allowance snapshots and manual governor overrides.
- `L2GraphTokenGateway.outboundTransfer` burns before cross-chain message construction and forbids callhook data, making counterpart/message auth the primary dependency.

**As token vesting:**
- `GraphTokenLock.release`, `withdrawSurplus`, and `revoke` split vested, surplus, and revoked accounting; test with L2 migrated wallets and changed beneficiaries.

### Temporal Risk Profile

**Deployment & Initialization:**
- Initializers across gateway, GNS, curation, rewards, token locks, and service packages rely on complete controller/directory wiring before unpause.
- Per-subgraph curation pools and token-lock proxies have first-use initialization branches that should be simulated with adversarial first callers.

**Market Stress:**
- Thaw/withdraw queues and dispute periods are time-dependent; large simultaneous undelegations, slashing, or payment collection should be modeled under queue pressure.

**Deprecation:**
- Legacy staking, legacy dispute manager, legacy service registry, and token-distribution contracts remain in scope; residual funds and approvals matter even when Horizon is the main active path.

### Composability & Dependency Risks

**Dependency Risk Map:**

> **GraphToken / L2GraphToken** — via staking, curation, escrow, bridge, token locks
> - Assumes: ERC20 transfers/mints/burns behave as expected.
> - Validates: Some paths use SafeERC20, some legacy paths use direct token calls.
> - Mutability: Protocol token is governed/minter controlled.
> - On failure: Mostly revert, but approval-heavy flows need exact destination review.

> **Arbitrum bridge inbox/outbox/router** — via `L1GraphTokenGateway` and `L2GraphTokenGateway`
> - Assumes: counterpart sender and retryable ticket semantics are correct.
> - Validates: counterpart checks, token address checks, zero amount/destination checks.
> - Mutability: External bridge system.
> - On failure: Cross-chain transfer can be delayed/reverted/stuck depending on retryable execution.

> **GraphTally / Recurring signed data** — via collectors and `SubgraphService.collect`
> - Assumes: recovered signer and agreement state represent payer intent.
> - Validates: EIP712-like hashes, authorization checks, provision/receiver checks, collection caps.
> - Mutability: Signer authorization and agreement terms change over time.
> - On failure: Collection reverts or remains uncollected.

> **Controller / Directory resolved contracts** — via `Managed`, `GraphDirectory`, and service directory helpers
> - Assumes: registry points to intended in-scope contracts.
> - Validates: mostly role/owner controlled setters rather than runtime codehash checks.
> - Mutability: Governor/owner controlled.
> - On failure: Calls route to wrong modules or stale modules.

**Token Assumptions**:
- GRT is assumed non-fee-on-transfer and non-rebasing across staking, curation, and escrow accounting.
- Unlimited approvals appear in bridge escrow, token lock wallet, and payment escrow flows; destination correctness is critical.

---

## 3. Invariants

> ### Full invariant map: **[invariants.md](invariants.md)**
>
> - **12 Enforced Guards** (`G-1` to `G-12`)
> - **4 Single-Contract Invariants** (`I-1` to `I-4`)
> - **5 Cross-Contract Invariants** (`X-1` to `X-5`)
> - **2 Economic Invariants** (`E-1` to `E-2`)

The high-signal blocks are Horizon staking thaw/share accounting, payment escrow consistency, bridge mint allowance, and token-lock forwarded-call authorization.

---

## 4. Documentation Quality

| Aspect | Status | Notes |
|--------|--------|-------|
| README | Present | Package READMEs exist for contracts, horizon, issuance, subgraph-service, token-distribution. |
| NatSpec | Heavy | Enumeration found 503 NatSpec hits; core contracts are generally documented. |
| Spec/Whitepaper | Present | `deployment/docs/Architecture.md`, `deployment/docs/Design.md`, and package READMEs. |
| Inline Comments | Adequate | Security-relevant comments appear in bridge, staking, token locks, and SubgraphService paths. |

---

## 5. Test Analysis

| Metric | Value | Source |
|--------|-------|--------|
| Test files | 377 | File scan |
| Test functions | 2,710 | File scan |
| Line coverage | Pending — Foundry now available; full Horizon coverage exceeded 5-minute timeout | Coverage command |
| Branch coverage | Pending — Foundry now available; full Horizon coverage exceeded 5-minute timeout | Coverage command |

### Test Depth

| Category | Count | Contracts Covered |
|----------|------:|-------------------|
| Unit | broad | Horizon, subgraph-service, issuance, token-distribution, legacy contracts. |
| Integration | present | `packages/testing/test/integration` and harness suites. |
| Stateless Fuzz | 11 | File scan found fuzz-style tests. |
| Stateful Fuzz (Foundry) | 0 | No Foundry invariant tests found by enumeration. |
| Formal Verification | 0 | No Certora/Halmos/HEVM signals found by enumeration. |

### Gaps

- Coverage is not yet measured; Foundry was added after the initial x-ray, Horizon compiles successfully, but full coverage is a longer run.
- No stateful invariant-test signal was found despite complex queue/share/reward accounting.
- No formal-verification signal was found for bonding-curve, bridge mint allowance, or thaw/share math.

---

## 6. Developer & Git History

> Repo shape: `squashed_import` signal from the analyzer because the package subdir has limited direct source-touching history visibility from this root.

- Head: `41404393` on `main`.
- Total repo commits: 2,708.
- Repo age: 2018-12-10 to 2026-05-17.
- Unique authors: 41.
- Hotspots: `HorizonStaking.sol`, `SubgraphService.sol`, `AllocationManager.sol`, `DisputeManager.sol`, `RewardsManager.sol`, `RecurringCollector.sol`, `PaymentsEscrow.sol`, `GraphPayments.sol`.
- Fix-history signals include recent audit/fix commits around issuance, collector overflow-prone terms, rewards subtraction ordering, and revocable vesting linting.
- Tech debt scan found 82 capped TODO-style comments, mostly repeated package-header reminders plus some toolchain/publishing notes.

### First Focus List

1. `horizon/contracts/staking/HorizonStaking.sol`
2. `horizon/contracts/payments/collectors/RecurringCollector.sol`
3. `subgraph-service/contracts/SubgraphService.sol`
4. `contracts/contracts/rewards/RewardsManager.sol`
5. `contracts/contracts/gateway/L1GraphTokenGateway.sol`
6. `token-distribution/contracts/GraphTokenLockWallet.sol`
