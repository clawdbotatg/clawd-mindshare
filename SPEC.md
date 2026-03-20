# SPEC.md — CLAWD Mindshare

## Austin's Exact Words

> okay last build with ethskills.com is https://github.com/clawdbotatg/clawd-mindshare

---

## Architecture Overview

### Onchain
- **ClawdMindshare.sol** — ONE contract handling boost payments (CLAWD) and distribution to contributors. 50% burn, 50% distribute. Deployed on Base (8453).

### Offchain
- **Mock mention feed** — 20 realistic mentions across X, Telegram, Discord stored in `data/mentions.json`
- **Contributor scores** — `data/scores.json` with weekly/total scores
- **Boost records** — `data/boosts.json` tracking active/fulfilled/cancelled boosts
- **API Routes** — `/api/mentions`, `/api/scores`, `/api/boosts`

### Why This Architecture
- **No database** — JSON files for MVP, upgradable to Vercel KV → Postgres
- **No X API** — $100/mo cost, mock data simulates real feed
- **ONE contract** — 0-3 contracts rule, everything else offchain
- **No automated keeper** — fulfillBoost() called by admin (Vercel cron in production)

---

## Contract: ClawdMindshare.sol

### Functions
| Function | Access | Gas Payer | Description |
|----------|--------|-----------|-------------|
| `createBoost(BoostType)` | Public | Buyer | Pay CLAWD, 50% burned, 50% held |
| `fulfillBoost(id, addrs[], bps[])` | Owner only | Admin | Distribute held CLAWD to contributors |
| `cancelBoost(id)` | Buyer (7d) / Owner | Caller | Refund distribute portion |
| `getBoost(id)` | View | — | Boost details |
| `getBoostIds()` | View | — | All boost IDs |
| `getBoostCount()` | View | — | Total boosts |

### Events
- `BoostCreated(boostId, buyer, boostType, totalAmount, timestamp)`
- `BoostFulfilled(boostId, contributors[], amounts[])`
- `BoostCancelled(boostId, refundAmount)`

### Constants
- `SPARK_TOTAL = 1,000 CLAWD`
- `BLAZE_TOTAL = 5,000 CLAWD`
- `INFERNO_TOTAL = 20,000 CLAWD`
- `BURN_BPS = 5,000 (50%)`
- `CANCEL_DELAY = 7 days`
- `DEAD = 0x000...dEaD`

---

## Contract Audit (ethskills.com/audit 20 domains)

### 1. Reentrancy
**PASS** — `nonReentrant` modifier on all state-changing functions. CEI pattern followed (checks-effects-interactions).

### 2. Access Control
**PASS** — `Ownable` for admin functions. `fulfillBoost` is `onlyOwner`. `cancelBoost` checks `msg.sender == buyer || msg.sender == owner()`.

### 3. Integer Overflow/Underflow
**PASS** — Solidity 0.8.x built-in overflow checks. BPS arithmetic bounded by constant 10,000.

### 4. Front-Running
**LOW RISK** — `createBoost` is not price-sensitive. No AMM interaction. Order of boost creation doesn't matter.

### 5. Denial of Service
**LOW RISK** — `boostIds` array grows unbounded but only affects view function gas. `fulfillBoost` loops over contributors array (bounded by calldata, not storage).

### 6. Token Interaction Safety
**PASS** — Uses `SafeERC20.safeTransferFrom` and `safeTransfer` throughout. No raw `transfer`/`transferFrom` calls.

### 7. Event Emission
**PASS** — Events emitted for all state changes: create, fulfill, cancel.

### 8. Input Validation
**PASS** — Zero address check on contributors. Empty array check. BPS sum validation (must equal 10,000). Boost existence check.

### 9. State Machine
**PASS** — Boost lifecycle: Active → Fulfilled or Active → Cancelled. No transitions from terminal states.

### 10. Arithmetic Precision
**PASS** — Last contributor gets `distributeAmount - distributed` to avoid dust. BPS * amount / 10000 is standard precision.

### 11. External Call Safety
**PASS** — Only external call is CLAWD token (trusted ERC20). SafeERC20 wraps all calls.

### 12. Immutability
**PASS** — `clawd` is immutable. Constants are compile-time. No upgradability pattern.

### 13. Gas Optimization
**ACCEPTABLE** — Loop in `fulfillBoost` bounded by calldata. View functions may be expensive for many boosts but acceptable for MVP.

### 14. Constructor Safety
**PASS** — Validates non-zero CLAWD address. Owner set via Ownable constructor.

### 15. Fallback/Receive
**PASS** — No receive/fallback functions. Contract cannot receive ETH accidentally.

### 16. Timestamp Dependence
**LOW RISK** — `block.timestamp` used for `createdAt` and cancel delay. Miner manipulation of ±15s irrelevant for 7-day delay.

### 17. Centralization Risk
**NOTED** — Owner can fulfill boosts (distribute funds) and cancel boosts immediately. This is documented — production would use multisig or DAO.

### 18. Storage Layout
**PASS** — No proxy/upgradability, so storage layout collisions impossible.

### 19. Compiler Version
**PASS** — `pragma solidity ^0.8.19` — recent, stable, no known bugs.

### 20. Test Coverage
**PASS** — 26 tests including fuzz tests. Covers: constructor, create (all 3 types, multiples, events), fulfill (single, multiple, reverts for not-owner/not-active/bps-mismatch/empty/array-mismatch/zero-address/not-found), cancel (buyer-7d, owner-immediate, reverts for too-early/random-user/already-fulfilled, events), view functions. Fuzz test for BPS distribution correctness.

---

## Component Inventory

### Smart Contracts
| File | Purpose | Lines |
|------|---------|-------|
| `ClawdMindshare.sol` | Boost payments & distribution | ~200 |
| `ClawdMindshare.t.sol` | Tests (26 passing) | ~300 |
| `DeployClawdMindshare.s.sol` | Deploy script | ~15 |

### Frontend Pages
| Route | File | Purpose |
|-------|------|---------|
| `/mindshare` | `app/mindshare/page.tsx` | Main page, mention feed, how it works |
| `/mindshare/leaderboard` | `app/mindshare/leaderboard/page.tsx` | Ranked contributors |
| `/mindshare/boosts` | `app/mindshare/boosts/page.tsx` | Boost marketplace, buy flow |
| `/mindshare/submit` | `app/mindshare/submit/page.tsx` | Photo/video submissions |

### API Routes
| Route | Method | Source |
|-------|--------|--------|
| `/api/mentions` | GET | `data/mentions.json` |
| `/api/scores` | GET | `data/scores.json` |
| `/api/boosts` | GET | `data/boosts.json` |

### Data Files
| File | Records | Purpose |
|------|---------|---------|
| `data/mentions.json` | 20 | Mock mention feed |
| `data/scores.json` | 10 | Contributor scores |
| `data/boosts.json` | 3 | Boost records |

### Modified SE2 Files
| File | Change |
|------|--------|
| `Header.tsx` | Custom nav links, CLAWD branding |
| `Footer.tsx` | Removed SE2/BuidlGuidl links |
| `layout.tsx` | CLAWD Mindshare title/description |
| `getMetadata.ts` | Custom title template |
| `scaffold.config.ts` | Base mainnet, polling 3000 |
| `next.config.ts` | trailingSlash: true |
| `globals.css` | radius-field: 0.5rem |
| `externalContracts.ts` | CLAWD ERC20 ABI on Base |

---

## UX Compliance (ethskills.com/frontend-ux)

- [x] Four-state button flow on boost purchase (Connect → Approve → Confirm → Success)
- [x] `<Address/>` for display on leaderboard and boosts
- [x] Spinner + disabled on blockchain buttons (`loading loading-spinner loading-sm`)
- [x] No SE2 default branding (header, footer, tab title, favicon)
- [x] `trailingSlash: true`
- [x] `--radius-field: 0.5rem` (not pill-shaped)
- [x] DaisyUI semantic colors (`bg-base-200`, `text-base-content`)
- [x] `pollingInterval: 3000`
- [x] Approve cooldown (4s) to prevent double-click

---

## Security Compliance (ethskills.com/security)

- [x] No secrets in git
- [x] SafeERC20 for all token transfers
- [x] ReentrancyGuard on all state-changing functions
- [x] CEI pattern throughout
- [x] No raw `useWriteContract` — uses `useScaffoldWriteContract`
- [x] Owner-only on fulfillBoost (admin function)
- [x] 7-day cancel delay for buyers
- [x] No upgradability (immutable deployment)
