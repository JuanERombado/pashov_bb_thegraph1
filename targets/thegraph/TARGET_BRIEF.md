# The Graph Immunefi Target Brief

Source pages:
- https://immunefi.com/bug-bounty/thegraph/information/
- https://immunefi.com/bug-bounty/thegraph/scope/
- https://immunefi.com/bug-bounty/thegraph/resources/

Snapshot date: 2026-05-23
Program last updated: 2026-04-28

## Program Summary

- Project: The Graph
- Category: Smart Contract
- Ecosystems: Ethereum, Arbitrum
- Languages/tags: Solidity, Go, Rust, TypeScript
- Maximum bounty: USD 50,000
- Rewards token/network: GRT on Arbitrum, denominated in USD
- Triaged by: Immunefi
- PoC: Required for all severities
- KYC: Required for payout processing
- Responsible publication: Category 3, approval required
- Vault address: 0x4c0eD9DE84FBA3a005FBCcd1e9E8CE6ABf2B9a04

## Reward Bands

- Critical smart contract: USD 15,000 to USD 50,000
- High smart contract: USD 5,000 to USD 15,000
- Critical calculation: 10% of directly affected funds, capped at USD 50,000

## In-Scope Impacts

- Critical: bug causing significant, greater than USD 1M, user funds to be lost or stolen directly from protocol smart contracts, excluding slashing.
- High: private information stolen.
- High: economic attack other than a basic 51% governance attack causing significant, greater than USD 1M, user funds to be lost or stolen directly from protocol smart contracts.
- High: bug causing network participants to be impersonated and unwanted actions taken, such as user funds stolen directly from protocol smart contracts.

Only listed impacts are accepted. Everything else is out of scope unless The Graph Foundation makes a discretionary exception.

## Prohibited / Important Rules

- Do not test on mainnet or public testnet deployed code. Use local forks only.
- Do not test with pricing oracles or third-party smart contracts.
- Do not attempt phishing or social engineering.
- Do not test third-party systems, browser extensions, SSO providers, advertising networks, or other external applications.
- Do not execute denial-of-service attacks against project assets.
- Do not run automated testing that generates significant service traffic.
- Do not publicly disclose unpatched vulnerabilities in an embargoed bounty.
- Smart contract PoCs must be reproducible scripts and submitted inline. External download links can make a report invalid.
- Public audit findings that remain unfixed are ineligible.

## Resources

- GitHub org: https://github.com/graphprotocol
- Website: https://thegraph.com/
- Docs: https://thegraph.com/docs
- Smart contracts packages: https://github.com/graphprotocol/contracts/tree/main/packages
- Past security audits: https://github.com/graphprotocol/contracts/tree/main/packages/contracts/audits
- Issuance audits: https://github.com/graphprotocol/contracts/tree/main/packages/issuance/audits
- Horizon audits: https://github.com/graphprotocol/contracts/tree/main/packages/horizon/audits
- Token distribution repository: https://github.com/graphprotocol/token-distribution

## Local Code

- Main contracts repo: `targets/thegraph/contracts`
- Token distribution repo: `targets/thegraph/token-distribution`
- Scope CSV: `targets/thegraph/scope-assets.csv`

## Pashov Skills Runbook

After restarting Codex so the installed skills load:

1. Run x-ray on `targets/thegraph/contracts/packages`.
2. Run x-ray on `targets/thegraph/token-distribution/contracts`.
3. Use the x-ray output to pick 2-5 high-value contracts for focused Solidity auditor passes.
4. Start with high-value asset clusters:
   - Staking and HorizonStaking
   - RewardsManager and issuance
   - DisputeManager
   - Curation and L2Curation
   - GraphPayments, Billing, PaymentsEscrow, Collector
   - L1/L2 GraphTokenGateway and BridgeEscrow
   - GraphTokenLockWallet / token distribution
5. For each suspected issue, build a local-fork or unit-test PoC before thinking about submission.

Example prompts to use after restart:

```text
run an x-ray on targets/thegraph/contracts/packages
```

```text
run solidity auditor with all different agents possible on targets/thegraph/contracts/packages/horizon/contracts and targets/thegraph/contracts/packages/subgraph-service/contracts
```

```text
run solidity auditor on targets/thegraph/token-distribution/contracts/GraphTokenLockWallet.sol
```
