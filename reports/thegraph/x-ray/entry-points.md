# Entry Point Map

> Generated from grep scans in `entry-single.txt` and `entry-multi.txt`, with focus on non-view/non-pure protocol-authored functions.

---

## Protocol Flow Paths

```text
curation mint -> Curation.mint -> _tokensToSignal -> GraphToken.transferFrom -> GCS.mint
curation burn -> Curation.burn -> GCS.burnFrom -> GraphToken.transfer
legacy stake -> Staking.stake/stakeTo -> _stake -> __stakes[indexer].deposit
legacy allocation -> Staking.allocateFrom -> _allocate -> RewardsManager.onSubgraphSignalUpdate
legacy close -> Staking.closeAllocation -> _closeAllocation -> RewardsManager.takeRewards -> Curation.collect
L1 bridge deposit -> L1GraphTokenGateway.outboundTransfer -> GraphToken.transferFrom(user, escrow) -> Inbox retryable
L2 bridge mint -> L2GraphTokenGateway.finalizeInboundTransfer -> L2GraphToken.bridgeMint
Horizon deposit -> PaymentsEscrow.deposit/depositTo -> escrowAccounts[payer][collector][receiver].balance
Horizon collection -> GraphTallyCollector.collect -> PaymentsEscrow.collect -> GraphPayments.collect
Subgraph allocation -> SubgraphService.startService -> AllocationManager._allocate -> AllocationHandler.allocate
Subgraph collection -> SubgraphService.collect -> GraphTallyCollector/RecurringCollector -> stake claim lock
Token lock forwarding -> GraphTokenLockWallet fallback -> manager.getAuthFunctionCallTarget(msg.sig) -> target.call(msg.data)
```

---

## Permissionless

### `Curation.mint(bytes32,uint256,uint256)`

| Aspect | Detail |
|--------|--------|
| Visibility | external, `notPartialPaused` |
| Caller | Curator |
| Parameters | deployment id, token amount, minimum signal (user-controlled) |
| Call chain | `Curation.mint -> _tokensToSignal -> GraphToken.transferFrom -> GraphCurationToken.mint` |
| State modified | curation pool reserve, per-subgraph GCS supply |
| Value flow | GRT: caller -> curation pool; tax burned |
| Reentrancy guard | no explicit guard |

### `Curation.burn(bytes32,uint256,uint256)`

| Aspect | Detail |
|--------|--------|
| Visibility | external, `notPartialPaused` |
| Caller | Curator |
| Parameters | deployment id, signal amount, minimum tokens out (user-controlled) |
| Call chain | `Curation.burn -> signalToTokens -> GraphCurationToken.burnFrom -> GraphToken.transfer` |
| State modified | curation pool reserve, GCS supply |
| Value flow | GRT: curation pool -> caller |
| Reentrancy guard | no explicit guard |

### `Staking.stake(uint256)` / `Staking.stakeTo(address,uint256)`

| Aspect | Detail |
|--------|--------|
| Visibility | external/public |
| Caller | Indexer or token holder |
| Parameters | indexer, tokens (user-controlled) |
| Call chain | `Staking.stakeTo -> GraphToken.transferFrom -> _stake -> Stakes.deposit` |
| State modified | `__stakes[indexer]` |
| Value flow | GRT: caller -> staking |
| Reentrancy guard | no explicit guard |

### `Staking.allocateFrom(address,bytes32,uint256,address,bytes32,bool,bytes)`

| Aspect | Detail |
|--------|--------|
| Visibility | external |
| Caller | Indexer/operator/token lock tool depending path |
| Parameters | indexer, deployment id, tokens, allocation id/proof, metadata (user-controlled/protocol-derived) |
| Call chain | `Staking.allocateFrom -> _allocate -> RewardsManager.onSubgraphSignalUpdate -> Stakes.allocate` |
| State modified | allocations, subgraph allocated tokens, stake allocated tokens |
| Value flow | no token transfer; stake becomes allocated |
| Reentrancy guard | no explicit guard |

### `PaymentsEscrow.deposit(address,address,uint256)` / `depositTo(address,address,address,uint256)`

| Aspect | Detail |
|--------|--------|
| Visibility | external, `notPaused` |
| Caller | Payer or depositor |
| Parameters | payer/collector/receiver/tokens (user-controlled) |
| Call chain | `PaymentsEscrow.deposit -> _deposit -> GraphToken.transferFrom` |
| State modified | `escrowAccounts[payer][collector][receiver].balance` |
| Value flow | GRT: payer/depositor -> escrow |
| Reentrancy guard | no explicit guard |

### `PaymentsEscrow.thaw/adjustThaw/cancelThaw/withdraw`

| Aspect | Detail |
|--------|--------|
| Visibility | external, `notPaused` |
| Caller | Payer |
| Parameters | collector, receiver, token amounts (user-controlled) |
| Call chain | `PaymentsEscrow.thaw -> account.thawEndTimestamp`, `withdraw -> GraphToken.transfer` |
| State modified | escrow thaw fields and balance |
| Value flow | withdraw moves GRT: escrow -> payer |
| Reentrancy guard | no explicit guard |

### `GraphTallyCollector.collect(...)`

| Aspect | Detail |
|--------|--------|
| Visibility | external |
| Caller | Service provider/collector |
| Parameters | payment type, signed RAV data, optional amount (user-signed/user-controlled) |
| Call chain | `GraphTallyCollector.collect -> _requireAuthorizedSigner -> PaymentsEscrow.collect -> GraphPayments.collect` |
| State modified | `tokensCollected[...]` and escrow balances |
| Value flow | GRT: payer escrow -> receiver/data service |
| Reentrancy guard | no explicit guard in collector |

### `SubgraphService.startService/stopService/collect`

| Aspect | Detail |
|--------|--------|
| Visibility | external, service-enforced |
| Caller | Indexer or authorized operator |
| Parameters | indexer, allocation/payment data (user-controlled/user-signed) |
| Call chain | `SubgraphService -> AllocationManager/IndexingAgreement/Collectors/HorizonStaking` |
| State modified | allocations, agreement state, stake claims |
| Value flow | collect moves GRT through Horizon payments |
| Reentrancy guard | inherited pause/service checks, no universal nonReentrant visible |

### `L1GraphTokenGateway.outboundTransfer(...)`

| Aspect | Detail |
|--------|--------|
| Visibility | external payable, `notPaused` |
| Caller | L1 bridge user/router |
| Parameters | token, destination, amount, gas params, data (user-controlled) |
| Call chain | `L1GraphTokenGateway.outboundTransfer -> GraphToken.transferFrom -> Inbox retryable` |
| State modified | bridge event state; escrow token balance |
| Value flow | GRT: user -> BridgeEscrow |
| Reentrancy guard | no explicit guard |

### `L2GraphTokenGateway.outboundTransfer(...)`

| Aspect | Detail |
|--------|--------|
| Visibility | public payable, `nonReentrant notPaused` |
| Caller | L2 bridge user/router |
| Parameters | token, destination, amount, data (user-controlled) |
| Call chain | `L2GraphTokenGateway.outboundTransfer -> L2GraphToken.bridgeBurn -> ArbSys.sendTxToL1` |
| State modified | L2 token supply |
| Value flow | GRT burned on L2; L1 withdrawal message emitted |
| Reentrancy guard | yes |

### `GraphTokenLock.release/withdrawSurplus`

| Aspect | Detail |
|--------|--------|
| Visibility | external, `onlyBeneficiary` |
| Caller | Lock beneficiary |
| Parameters | amount for surplus withdraw (user-controlled) |
| Call chain | `GraphTokenLock.release -> token.safeTransfer`, `withdrawSurplus -> token.safeTransfer` |
| State modified | `releasedAmount` for release |
| Value flow | GRT: lock -> beneficiary |
| Reentrancy guard | no explicit guard |

### `GraphTokenLockWallet.fallback`

| Aspect | Detail |
|--------|--------|
| Visibility | external payable fallback |
| Caller | Lock beneficiary |
| Parameters | raw calldata (user-controlled) |
| Call chain | `fallback -> manager.getAuthFunctionCallTarget(msg.sig) -> target.call(msg.data)` |
| State modified | target-dependent |
| Value flow | target-dependent; often approvals/protocol calls |
| Reentrancy guard | no explicit guard |

---

## Role-Gated

### Governor / Owner

| Contract | Function | Parameters | State Modified |
|----------|----------|------------|----------------|
| `Controller` | `setContractProxy`, `unsetContractProxy`, `updateController`, `setPaused`, `setPartialPaused`, `setPauseGuardian` | registry ids, addresses, pause flags | controller registry and pause state |
| `Curation` / `L2Curation` | parameter setters | reserve ratio, tax, minimum deposit, token master, service address | curation config |
| `RewardsManager` | `setIssuancePerBlock`, `setSubgraphService`, `setProviderEligibilityOracle`, reclaim settings | reward rates, oracles, addresses | reward config |
| `DisputeManager` | arbitrator, deposits, slashing percentages, dispute period | addresses/percentages/durations | dispute config |
| `L1GraphTokenGateway` | bridge address setters, callhook allowlist, L2 mint allowance params | addresses, blocks, rates | bridge config |
| `L2GraphTokenGateway` | router/token/counterpart setters | addresses | L2 bridge config |
| `SubgraphService` | owner setters | pause guardians, provision minimum, ratios, cuts, agreement close guard | service config |
| `GraphTokenLockManager` | auth function call setters, master copy | selector/target pairs | token lock forwarding policy |

### Arbitrator / DisputeManager

| Contract | Function | Parameters | State Modified |
|----------|----------|------------|----------------|
| `DisputeManager` | `acceptDispute`, `rejectDispute`, `drawDispute` | dispute id | dispute state, slashing/rewards |
| `SubgraphService` | `slash` | indexer, encoded data | calls Horizon staking slash |

### Bridge Counterpart

| Contract | Function | Parameters | State Modified |
|----------|----------|------------|----------------|
| `L1GraphTokenGateway` | `finalizeInboundTransfer` | token/from/to/amount/data | escrow transfer, possible GRT mint |
| `L2GraphTokenGateway` | `finalizeInboundTransfer` | token/from/to/amount/data | L2 GRT mint |
| `L2GraphTokenLockManager` | `onTokenTransfer` | from/amount/data | deploys or funds L2 lock wallet |

---

## Admin-Only

Admin functions are concentrated in governor/owner setters for registry wiring, pausing, bridge parameters, curation/reward economics, dispute parameters, subgraph-service cuts, and token-lock authorized-call policy. Treat any targeted audit pass as requiring a separate admin-timelock/governance review.

---

## Initialization

Upgradeable/proxy initialization is present in `Curation`, `GNS`, `ServiceRegistry`, `EpochManager`, `BridgeEscrow`, `L1GraphTokenGateway`, `L2GraphTokenGateway`, `L2GraphToken`, `RewardsManager`, `SubgraphService`, `PaymentsEscrow`, token-lock wallets, and transfer tools. Initialization should be checked against deployment artifacts before relying on any in-code assumption about controller/directory addresses.
