# Invariant Map

> The Graph contracts packages | 12 guards | 11 inferred/cross/economic | 3 not fully enforced on-chain

---

## 1. Enforced Guards (Reference)

#### G-1
`require(_tokensIn != 0, "Cannot deposit zero tokens")` · `contracts/contracts/curation/Curation.sol:178` · prevents empty curation mints from entering bonding-curve accounting.

#### G-2
`require(signalOut >= _signalOutMin, "Slippage protection")` · `contracts/contracts/curation/Curation.sol:184` · enforces caller-provided minimum signal on curation mint.

#### G-3
`require(_signalIn != 0, "Cannot burn zero signal")` · `contracts/contracts/curation/Curation.sol:237` · prevents empty burn paths from changing curation pool state.

#### G-4
`require(_amount != 0, "INVALID_ZERO_AMOUNT")` · `contracts/contracts/gateway/L1GraphTokenGateway.sol:319` · prevents zero-value bridge deposits.

#### G-5
`require(extraData.length == 0 || callhookAllowlist[msg.sender] == true, "CALL_HOOK_DATA_NOT_ALLOWED")` · `contracts/contracts/gateway/L1GraphTokenGateway.sol:332` · gates L1 bridge callhook payloads to allowlisted senders.

#### G-6
`require(_l2MintAmountAllowed(_amount), "INVALID_L2_MINT_AMOUNT")` · `contracts/contracts/gateway/L1GraphTokenGateway.sol:483` · bounds L1 minting caused by L2 withdrawals.

#### G-7
`require(account.balance >= tokens, PaymentsEscrowInsufficientBalance(account.balance, tokens))` · `horizon/contracts/payments/PaymentsEscrow.sol:174` · prevents escrow collection beyond recorded balance.

#### G-8
`require(account.thawEndTimestamp < block.timestamp, PaymentsEscrowStillThawing(...))` · `horizon/contracts/payments/PaymentsEscrow.sol:147` · enforces escrow withdrawal delay.

#### G-9
`require(thawRequestList.count < MAX_THAW_REQUESTS, HorizonStakingTooManyThawRequests())` · `horizon/contracts/staking/HorizonStaking.sol:934` · bounds per-owner thaw queue growth.

#### G-10
`require(shares != 0 && shares >= _minSharesOut, HorizonStakingSlippageProtection(...))` · `horizon/contracts/staking/HorizonStaking.sol:769` · protects delegation share minting from rounding/slippage.

#### G-11
`require(msg.sender == beneficiary, "Unauthorized caller")` · `token-distribution/contracts/GraphTokenLockWallet.sol:136` · restricts fallback forwarding to the lock beneficiary.

#### G-12
`require(_target != address(0), "Unauthorized function")` · `token-distribution/contracts/GraphTokenLockWallet.sol:143` · restricts fallback forwarding to manager-authorized selectors.

---

## 2. Inferred Invariants (Single-Contract)

#### I-1

`Conservation` · On-chain: **Yes**

> A curation pool's token reserve and GCS supply move through mint/burn/collect paths using bonding-curve derived amounts.

**Derivation** — delta-pair: `Curation.mint` updates pool tokens and mints GCS at `Curation.sol:172-215`; `Curation.burn` burns GCS and reduces reserve at `Curation.sol:229-252`.

**If violated** — curation shares stop matching reserve ownership.

---

#### I-2

`Conservation` · On-chain: **Yes**

> Escrow collection cannot leave recorded escrow balance inconsistent with actual payment collection.

**Derivation** — delta-pair plus postcondition: `PaymentsEscrow.collect` reduces `account.balance`, calls `GraphPayments.collect`, then checks balance consistency at `PaymentsEscrow.sol:163-194`.

**If violated** — escrow records and token balances diverge across collectors/receivers.

---

#### I-3

`Temporal` · On-chain: **Yes**

> Escrow and staking thaw withdrawals require a prior thaw request and elapsed thawing period.

**Derivation** — temporal: `PaymentsEscrow.withdraw` checks `thawEndTimestamp < block.timestamp`; `HorizonStaking._fulfillThawRequest` checks `thawRequest.thawingUntil > block.timestamp`.

**If violated** — locked or thawing stake/escrow exits early.

---

#### I-4

`Bound` · On-chain: **No**

> Horizon delegation share accounting assumes delegation pools remain valid when converting between tokens, pool shares, and thawing shares.

**Derivation** — guard-lift: `_delegate` guards pool initialization/available tokens and `_undelegate` guards nonzero pool tokens, but comments at `HorizonStaking.sol:786-790` describe invalidated pools after full slashing.

**If violated** — delegation/thawing share conversions can hit edge states after slash or invalidation.

---

## 3. Inferred Invariants (Cross-Contract)

#### X-1

On-chain: **Yes**

> Payment collectors assume SubgraphService provisions are active before collecting for a service provider.

**Caller side** — `GraphTallyCollector.sol:130-138` checks token availability/provision state before collection.

**Callee side** — `HorizonStaking` provisions are created/changed/removed by provision/deprovision flows.

**If violated** — a collector could move payer escrow without a live service relationship.

---

#### X-2

On-chain: **Yes**

> PaymentsEscrow assumes GraphPayments will consume exactly the approved collection amount and route it according to receiver/data-service cuts.

**Caller side** — `PaymentsEscrow.sol:189-194` approves `GraphPayments` and validates post-collection balance.

**Callee side** — `GraphPayments.collect` performs receiver and data-service payment routing.

**If violated** — escrow can approve more than the downstream payment path actually accounts for.

---

#### X-3

On-chain: **Yes**

> L1 bridge shortfall minting is bounded by accumulated L2 mint allowance.

**Caller side** — `L1GraphTokenGateway.finalizeInboundTransfer` mints only when escrow balance is short at `L1GraphTokenGateway.sol:354-369`.

**Callee side** — `_mintFromL2` checks `_l2MintAmountAllowed` before minting at `L1GraphTokenGateway.sol:480-485`.

**If violated** — L2 withdrawal finalization can inflate L1 GRT supply beyond intended issuance allowance.

---

#### X-4

On-chain: **No**

> GraphTokenLockWallet assumes manager selector authorization uniquely identifies the intended target function.

**Caller side** — fallback uses `msg.sig` to fetch a target and forwards raw calldata at `GraphTokenLockWallet.sol:131-145`.

**Callee side** — `GraphTokenLockManager.setAuthFunctionCall` stores target by 4-byte signature at `GraphTokenLockManager.sol:228-275`.

**If violated** — an allowed selector can authorize an unintended same-selector function on the configured target.

---

#### X-5

On-chain: **Yes**

> SubgraphService allocation close must synchronize active indexing agreement state.

**Caller side** — `_onCloseAllocation` cancels or blocks active agreements based on configuration at `SubgraphService.sol:543-548`.

**Callee side** — `IndexingAgreement.onCloseAllocation` checks active agreement state at `IndexingAgreement.sol:451-471`.

**If violated** — allocation closure and active payment agreements diverge.

---

## 4. Economic Invariants

#### E-1

On-chain: **No**

> Indexing rewards should accrue against stable subgraph signal snapshots and allocation lifecycle state.

**Follows from** — `I-1` + `X-5`

**If violated** — reward distribution can diverge from intended signal/allocation weights.

---

#### E-2

On-chain: **No**

> A payer's cumulative collected payments should never exceed the signed/agreed cumulative amount minus already-collected state.

**Follows from** — `I-2` + `X-1` + `X-2`

**If violated** — repeated or partial collections can overdraw payer escrow relative to authorization.
