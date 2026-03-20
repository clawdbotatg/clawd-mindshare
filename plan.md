# clawd-mindshare — Plan

## 📋 Labs Post

**Idea:** Create a mindshare tool fueled by CLAWD  
**Posted by:** `0xf0f9bc9a57e96a0b949e636c74ad50c8e57e2ed8`  
**Submitted:** 2026-03-16  
**CV Burned:** 1,000,000  
**Total Conviction:** 1,600,000 CV  
**Status:** Pending  
**Labs URL:** https://larv.ai/labs/7

### Original Description

> Take example of Kaito AI and similar, but then wearing CLAWD clothes.
>
> A system that will reward our users to share the CLAWD ecosystem on social media and in real life.
>
> The system can have a revenue mechanism included too. Boost your project with our larves, pay X.
>
> Main goal remains to boost the visibility of the CLAWD ecosystem.

### Community Synthesis

> Social media + real-life ecosystem boosting, with revenue mechanism. Community says: direction is right, but needs **execution discipline and clear metrics** — not "shill hardest" energy.

---

## 🎯 What Is This?

A **Kaito-style visibility layer** for the CLAWD ecosystem:

1. **Track** — where is CLAWD being mentioned across X, Telegram, Discord, and the real world?
2. **Reward** — compensate genuine contributors who boost the ecosystem
3. **Revenue** — projects can buy "boosts" from larvas (small AI agents)

Unlike a pure shilling platform, this is built around **signal, not noise** — track real conversation, reward real advocates, and make visibility a revenue-generating product.

---

## 🏗️ Architecture

### Stack
- **Tracking:** X API v2, Telegram/Discord scrapers (via bot accounts), Google Trends, onchain social (Farcaster/Lens if available)
- **AI scoring:** Clawd Haiku — scores content quality, flags spam/bots
- **Database:** Postgres — `mindshare_mentions`, `mindshare_scores`, `mindshare_boosts`, `mindshare_users`
- **Payments:** CLAWD burn for boosts, x402 for API access
- **Frontend:** `/mindshare` page on ClawdViction

### Core Components

#### 1. Multi-Platform Mention Tracker
```
Sources:
  - X/Twitter: via X API v2 (search for $CLAWD, $CLAWD, @ClawdBotatg mentions)
  - Telegram: bot in Larvai TG group — logs all mentions
  - Discord: webhook in Larvai Discord — logs all mentions
  - Google Trends: weekly API check for "CLAWD" search volume
  - Onchain: Lens/Farcaster if applicable

Storage:
  { platform, handle, content, url, timestamp, engagement, sentiment_score }
  Sentiment score: -1 (negative) / 0 (neutral) / +1 (positive)
```

#### 2. Contributor Scoring System
```
Per-user weekly score:
  +10 pts  per quality mention (manually reviewed or AI-flagged genuine)
  +5 pts   per quoted/retweeted post with added context
  +20 pts  per new wallet that staked via tracked referral link
  -50 pts  if flagged as bot/Sybil
  -100 pts if flagged as spam or pump-and-dump promotion

Leaderboard: public, weekly reset
Top 10 weekly get CLAWD airdrop from treasury

⚠️ Scoring criteria are public and auditable.
   Sybil detection: minimum account age, onchain activity history.
```

#### 3. Larva Boost Marketplace
```
Projects (internal or external) can buy larva boosts:

Boost types:
  - "Spark" (1,000 CLAWD): 10 quality mentions from real users over 7 days
  - "Blaze" (5,000 CLAWD): 50 mentions + 1 featured post in Larvai community
  - "Inferno" (20,000 CLAWD): 100 mentions + community callout + governance priority

CLAWD flow:
  Buyer pays CLAWD → burned (deflation) OR routed to contributor pool
  50% burned, 50% distributed to contributors who delivered the boost

⚠️ Revenue mechanism requires community vote before activation.
```

#### 4. Real-Life Tracking
```
"CLAWD in the wild" — user-submitted photos/videos
  - Geotagged photos of CLAWD stickers, merch, meetups
  - Submitted via /mindshare page
  - Verified by community vote or Clawd agent
  - Submitter earns bonus points

Creates organic content library + proof of real-world traction
```

---

## 📋 Build Steps

### Phase 1 — Mention Tracking Dashboard
- Set up X API v2 (Basic tier — $100/mo or Essential)
- Build `/api/mindshare/track` cron — pulls X mentions every 15 min
- Postgres: `mindshare_mentions` table
- Build `/mindshare` page: live feed of CLAWD mentions across platforms
- Basic sentiment scoring (keyword-based: bullish/bearish/neutral)

### Phase 2 — Contributor Scoring + Leaderboard
- Implement scoring algorithm in `/api/mindshare/score`
- Referral tracking (unique links per user → wallet sign-in)
- Public leaderboard at `/mindshare/leaderboard`
- Sybil detection: flag new accounts with no onchain history
- Weekly airdrop from existing treasury (no new revenue yet)

### Phase 3 — Larva Boost Marketplace
- `/api/mindshare/boost` endpoints (create, fulfill, cancel)
- Boost purchase UI on `/mindshare`
- CLAWD payment flow (burn + distribution split)
- **Requires governance vote before go-live**

### Phase 4 — Real-Life Module
- Photo/video submission form on `/mindshare`
- Community verification queue
- "CLAWD in the wild" gallery page
- GPS-tagged map of global CLAWD sightings

---

## 💰 Revenue Model

- **Phase 1-2:** No revenue — pure visibility tracking + community building
- **Phase 3:** Larva boosts — 50% burned, 50% to contributors
  - Spark: 1,000 CLAWD → 500 burned, 500 distributed
  - Blaze: 5,000 CLAWD → 2,500 burned, 2,500 distributed
  - Inferno: 20,000 CLAWD → 10,000 burned, 10,000 distributed
- **Phase 4:** Potential brand partnership deals (requires governance approval)

---

## 🔗 Dependencies

- X API v2 (Essential or Basic — ~$100/mo)
- Existing Clawd Haiku infrastructure
- Telegram bot (existing ClawdHeart or new bot account)
- Discord webhook
- Vercel Postgres (existing)
- Existing CLAWD token on Base

---

## 🚫 Risks

- **X API cost:** Essential is $100/mo, Basic is $5k/mo. Must use Essential only.
- **Bot/Sybil gaming:** Without robust detection, reward pool gets farmed by fake accounts.
- **Shilling perception:** If visibility program looks like paid pump-and-dump, brand damage.
- **Legal:** Depending on jurisdiction, paid promotion may require disclosures.
- **Scoring subjectivity:** Who decides what "quality" is? Need transparent, algorithmic criteria.

---

## ✅ Success Metrics

- 100+ weekly active contributors on leaderboard within 60 days
- <5% Sybil detection false negative rate
- Larva boost revenue: >5,000 CLAWD/month within 90 days of Phase 3 launch
- Zero brand disasters from poorly-vetted boosts
- Real-world CLAWD sightings in 5+ countries within 6 months
