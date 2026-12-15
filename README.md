# DigPay Contracts (DIGP)

Smart contracts for **DigPay**, a consumer onboarding platform from Indonesia
(PT DIGPAY TEKNOLOGI INDONESIA, incorporated 14 December 2026) that turns free
phone mining sessions into an on-ramp for on-chain payments.

- Live app: https://digpay.netlify.app
- Telegram Mini App: https://sapidin1.github.io/digpay-miniapp/
- Android app coming soon

## Status — read this first

- **Pre-launch / pre-TGE.** DIGP is **not sold anywhere**. There is no presale.
- These contracts are published for transparency and audit preparation.
- Deployment so far is **BNB Smart Chain testnet only** (chain ID 97).
  Testnet tokens have no monetary value.
- Mainnet deployment will happen only after an independent audit and a
  public announcement through official DigPay channels. Any "DIGP" token
  trading before that announcement is not ours.

## Contracts

| Contract | Purpose |
|----------|---------|
| `contracts/DIGP.sol` | BEP-20 token, fixed supply 100,000,000 DIGP minted once to six allocation addresses. No mint function, no owner, no pause, no blacklist, no transfer tax. |
| `contracts/LinearVesting.sol` | Linear vesting for Team (5M, 12 months) and Marketing (10M, 12 months). Anyone may call `release()`; funds can only go to the beneficiary. Schedule may only be extended, never shortened. |
| `contracts/LPLock.sol` | 24-month lock for DEX LP tokens after listing. Only the beneficiary can withdraw, only after `unlockTime`; the lock may only be extended. |

Allocation (locked in the DigPay blueprint, sums to total supply):
Mining 50M · LP 15M · Treasury 10M · Marketing 10M (vesting) ·
Team 5M (vesting) · Payment reserve 10M.

## Testnet deployment

BSC testnet (chain 97) deployment addresses are recorded in
`deployments/testnet.json` once deployed. Verify on
https://testnet.bscscan.com — testnet DIGP has no value and is not for sale.

## Build

Solidity `^0.8.26`, optimizer 200 runs, no external dependencies
(no OpenZeppelin imports — the token is a minimal, self-contained BEP-20).

## License

MIT — see `LICENSE`.
