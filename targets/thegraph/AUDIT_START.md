# The Graph Audit Start Points

Use this file as the first target list for Pashov skills after restarting Codex.

## Broad Recon

```text
run an x-ray on targets/thegraph/contracts/packages
```

```text
run an x-ray on targets/thegraph/token-distribution/contracts
```

## Focused Solidity Auditor Passes

### Horizon staking and payments

```text
run solidity auditor with all different agents possible on targets/thegraph/contracts/packages/horizon/contracts/staking targets/thegraph/contracts/packages/horizon/contracts/payments
```

Relevant in-scope assets:
- HorizonStaking
- PaymentsEscrow
- GraphPayments
- GraphTallyCollector

### Legacy protocol contracts

```text
run solidity auditor with all different agents possible on targets/thegraph/contracts/packages/contracts/contracts/staking targets/thegraph/contracts/packages/contracts/contracts/rewards targets/thegraph/contracts/packages/contracts/contracts/disputes targets/thegraph/contracts/packages/contracts/contracts/curation
```

Relevant in-scope assets:
- L1Staking
- RewardsManager
- DisputeManager
- Curation
- StakingExtension

### Bridges and Arbitrum gateway

```text
run solidity auditor with all different agents possible on targets/thegraph/contracts/packages/contracts/contracts/gateway targets/thegraph/contracts/packages/contracts/contracts/l2
```

Relevant in-scope assets:
- BridgeEscrow
- L1GraphTokenGateway
- L2GraphTokenGateway
- L2GraphToken
- L2Curation
- L2GNS

### Subgraph service and dispute path

```text
run solidity auditor with all different agents possible on targets/thegraph/contracts/packages/subgraph-service/contracts
```

Relevant in-scope assets:
- SubgraphService
- AllocationExchange
- Dispute paths used by Horizon services

### Token distribution

```text
run solidity auditor on targets/thegraph/token-distribution/contracts/GraphTokenLockWallet.sol targets/thegraph/token-distribution/contracts/GraphTokenLock.sol targets/thegraph/token-distribution/contracts/GraphTokenLockManager.sol
```

Relevant in-scope asset:
- GraphTokenLockWallet

## Bounty Reality Check

Before investing in a finding, check:
- Is the affected contract/address in `scope-assets.csv`?
- Does the issue lead to an accepted Critical or High impact?
- Is it absent from the public audits?
- Can we demonstrate it with a reproducible local PoC?
- Does the PoC avoid mainnet/testnet side effects and external downloads?
