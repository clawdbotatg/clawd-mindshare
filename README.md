# CLAWD Mindshare

A **Kaito-style visibility layer** for the CLAWD ecosystem. Track mentions across platforms, reward genuine contributors, and boost ecosystem visibility — powered by CLAWD on Base.

## Architecture

### Why JSON Files (No Database)
MVP uses JSON files (`data/mentions.json`, `data/scores.json`, `data/boosts.json`) instead of Postgres. This keeps deployment simple and cost-free. Upgrade path:
1. **JSON files** (current) → `data/*.json` in the repo
2. **Vercel KV** → swap JSON reads for KV get/set, zero schema
3. **Postgres** → full relational schema when data complexity demands it

### Why Mock X Data
The X API costs $100/month (Essential tier). MVP ships with a realistic **mock mention feed** (20 mentions) that simulates real data. To swap in real X API:

1. Sign up for X API v2 Essential ($100/mo)
2. Set `X_API_BEARER_TOKEN` in your environment
3. Replace `GET /api/mentions` with:
   ```ts
   const response = await fetch(
     "https://api.twitter.com/2/tweets/search/recent?query=$CLAWD OR @ClawdBotatg&tweet.fields=public_metrics,created_at",
     { headers: { Authorization: `Bearer ${process.env.X_API_BEARER_TOKEN}` } }
   );
   ```
4. Map Twitter API response to the Mention schema

### Contract Architecture
ONE contract: `ClawdMindshare.sol` on Base. Handles boost payments and CLAWD distribution only. Everything else is offchain.

## How Boosts Work

```
1. Buyer approves CLAWD transfer → calls createBoost(boostType)
2. 50% of CLAWD is burned immediately (sent to dead address)
3. 50% is held in contract for contributor distribution
4. Contributors deliver quality mentions
5. Admin calls fulfillBoost(boostId, contributors[], bps[])
6. CLAWD distributed pro-rata to contributors
7. If unfulfilled after 7 days, buyer can cancel for partial refund
```

### Boost Tiers
| Tier | Total CLAWD | Burned | Distributed | Target Mentions |
|------|-------------|--------|-------------|-----------------|
| ⚡ Spark | 1,000 | 500 | 500 | 10 |
| 🔥 Blaze | 5,000 | 2,500 | 2,500 | 50 |
| 🌋 Inferno | 20,000 | 10,000 | 10,000 | 100 |

### Who Calls fulfillBoost?
The contract owner (admin). In production, this would be:
- A **Vercel cron job** with a backend wallet
- Or a **multisig** operated by the DAO
The caller pays gas (~$0.001 on Base).

## Setup

### Prerequisites
- Node.js ≥ 18
- Yarn
- Foundry (forge, cast)

### Install
```bash
git clone https://github.com/clawdbotatg/clawd-mindshare.git
cd clawd-mindshare
yarn install
```

### Local Development
```bash
# Terminal 1 — start local chain
yarn chain

# Terminal 2 — deploy contracts
yarn deploy

# Terminal 3 — start frontend
yarn start
```

### Deploy to Base Mainnet
```bash
# Set deployer keystore
export ETH_KEYSTORE_ACCOUNT=clawd-deployer-local

# Deploy
yarn deploy --network base

# Verify on Basescan
yarn verify --network base
```

### Environment Variables
```bash
# packages/nextjs/.env.local
NEXT_PUBLIC_ALCHEMY_API_KEY=your_alchemy_key
NEXT_PUBLIC_BASE_RPC=https://base-mainnet.g.alchemy.com/v2/your_key
NEXT_PUBLIC_WALLET_CONNECT_PROJECT_ID=your_wc_project_id

# For real X API (Phase 3+)
X_API_BEARER_TOKEN=your_x_api_bearer_token
```

### Vercel Deployment
```bash
vercel --prod
```
Set environment variables in Vercel dashboard:
- `NEXT_PUBLIC_ALCHEMY_API_KEY`
- `NEXT_PUBLIC_BASE_RPC`
- `NEXT_PUBLIC_WALLET_CONNECT_PROJECT_ID`

## Contract Addresses

| Network | Contract | Address |
|---------|----------|---------|
| Base | CLAWD Token | `0x9f86dB9fc6f7c9408e8Fda3Ff8ce4e78ac7a6b07` |
| Base | ClawdMindshare | *Deploy pending* |

## Frontend Pages

- `/mindshare` — Main page with live mention feed, stats, how it works
- `/mindshare/leaderboard` — Top contributors ranked by weekly score
- `/mindshare/boosts` — Boost marketplace with 3 tiers + buy flow
- `/mindshare/submit` — CLAWD in the Wild photo/video submissions

## Tech Stack

- **Smart Contracts:** Solidity (Foundry), OpenZeppelin
- **Frontend:** Next.js 15, Tailwind CSS, DaisyUI, Scaffold-ETH 2
- **Chain:** Base (8453)
- **Token:** CLAWD (`0x9f86dB9fc6f7c9408e8Fda3Ff8ce4e78ac7a6b07`)

## Phase Roadmap

- [x] **Phase 1** — Mention tracking dashboard (mock data)
- [x] **Phase 2** — Contributor scoring + leaderboard
- [x] **Phase 3** — Boost marketplace (onchain)
- [ ] **Phase 4** — Real X API integration ($100/mo)
- [ ] **Phase 5** — Telegram/Discord scrapers
- [ ] **Phase 6** — Real-life photo verification + global map

## License

MIT
