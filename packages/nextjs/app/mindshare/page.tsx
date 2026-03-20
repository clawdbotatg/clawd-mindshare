"use client";

import { useEffect, useState } from "react";
import Link from "next/link";
import type { NextPage } from "next";

type Mention = {
  id: string;
  platform: string;
  handle: string;
  content: string;
  url: string;
  timestamp: string;
  engagement: { likes: number; retweets: number; replies: number };
  sentiment: number;
};

const platformColors: Record<string, string> = {
  x: "badge-info",
  telegram: "badge-primary",
  discord: "badge-secondary",
};

const platformLabels: Record<string, string> = {
  x: "𝕏",
  telegram: "Telegram",
  discord: "Discord",
};

const sentimentBadge = (s: number) => {
  if (s > 0) return <span className="badge badge-success badge-sm">Bullish</span>;
  if (s < 0) return <span className="badge badge-error badge-sm">Bearish</span>;
  return <span className="badge badge-ghost badge-sm">Neutral</span>;
};

const MindshareHome: NextPage = () => {
  const [mentions, setMentions] = useState<Mention[]>([]);

  useEffect(() => {
    fetch("/api/mentions/")
      .then(r => r.json())
      .then(setMentions)
      .catch(console.error);
  }, []);

  return (
    <div className="flex flex-col items-center px-4 py-8 gap-8 max-w-5xl mx-auto">
      {/* Hero */}
      <div className="text-center max-w-2xl">
        <h1 className="text-4xl font-bold mb-4">🦞 CLAWD Mindshare</h1>
        <p className="text-lg text-base-content/70">
          Track where CLAWD is being mentioned across the internet. Reward real contributors.
          Boost ecosystem visibility — powered by CLAWD.
        </p>
      </div>

      {/* Stats */}
      <div className="stats shadow w-full">
        <div className="stat">
          <div className="stat-title">Total Mentions</div>
          <div className="stat-value">{mentions.length}</div>
          <div className="stat-desc">Across all platforms</div>
        </div>
        <div className="stat">
          <div className="stat-title">Bullish</div>
          <div className="stat-value text-success">{mentions.filter(m => m.sentiment > 0).length}</div>
          <div className="stat-desc">Positive sentiment</div>
        </div>
        <div className="stat">
          <div className="stat-title">Total Engagement</div>
          <div className="stat-value">
            {mentions.reduce((acc, m) => acc + m.engagement.likes + m.engagement.retweets + m.engagement.replies, 0).toLocaleString()}
          </div>
          <div className="stat-desc">Likes + RT + Replies</div>
        </div>
      </div>

      {/* Mention Feed */}
      <div className="w-full">
        <h2 className="text-2xl font-bold mb-4">Live Mention Feed</h2>
        <div className="space-y-3 max-h-[600px] overflow-y-auto pr-2">
          {mentions.map(m => (
            <div key={m.id} className="card bg-base-100 shadow-sm">
              <div className="card-body p-4">
                <div className="flex justify-between items-start gap-2 flex-wrap">
                  <div className="flex items-center gap-2">
                    <span className={`badge ${platformColors[m.platform] || "badge-ghost"} badge-sm`}>
                      {platformLabels[m.platform] || m.platform}
                    </span>
                    <span className="font-semibold text-sm">{m.handle}</span>
                    {sentimentBadge(m.sentiment)}
                  </div>
                  <span className="text-xs text-base-content/50">
                    {new Date(m.timestamp).toLocaleDateString("en-US", {
                      month: "short",
                      day: "numeric",
                      hour: "2-digit",
                      minute: "2-digit",
                    })}
                  </span>
                </div>
                <p className="text-sm mt-1">{m.content}</p>
                <div className="flex gap-4 text-xs text-base-content/50 mt-1">
                  <span>❤️ {m.engagement.likes}</span>
                  <span>🔄 {m.engagement.retweets}</span>
                  <span>💬 {m.engagement.replies}</span>
                  <a href={m.url} target="_blank" rel="noreferrer" className="link ml-auto">
                    View →
                  </a>
                </div>
              </div>
            </div>
          ))}
        </div>
      </div>

      {/* How it Works */}
      <div className="w-full">
        <h2 className="text-2xl font-bold mb-4">How it Works</h2>
        <div className="grid grid-cols-1 md:grid-cols-3 gap-4">
          <div className="card bg-base-100 shadow-sm">
            <div className="card-body text-center">
              <div className="text-3xl mb-2">📡</div>
              <h3 className="font-bold">Track</h3>
              <p className="text-sm text-base-content/70">
                We monitor X, Telegram, Discord, and real-life sightings for CLAWD mentions and measure engagement.
              </p>
            </div>
          </div>
          <div className="card bg-base-100 shadow-sm">
            <div className="card-body text-center">
              <div className="text-3xl mb-2">🏆</div>
              <h3 className="font-bold">Score</h3>
              <p className="text-sm text-base-content/70">
                Contributors earn points for quality mentions. Weekly leaderboard with CLAWD rewards for top performers.
              </p>
            </div>
          </div>
          <div className="card bg-base-100 shadow-sm">
            <div className="card-body text-center">
              <div className="text-3xl mb-2">🚀</div>
              <h3 className="font-bold">Boost</h3>
              <p className="text-sm text-base-content/70">
                Buy boosts with CLAWD. 50% burned (deflationary), 50% distributed to contributors who deliver.
              </p>
            </div>
          </div>
        </div>
      </div>

      {/* CTA */}
      <div className="card bg-primary text-primary-content w-full shadow-lg">
        <div className="card-body text-center">
          <h3 className="text-xl font-bold">Want to Earn CLAWD?</h3>
          <p className="text-sm opacity-80">
            Apply to become a Mindshare contributor. Create quality content, earn points, get paid in CLAWD.
          </p>
          <div className="flex gap-4 justify-center mt-2">
            <Link href="/mindshare/leaderboard" className="btn btn-outline btn-sm border-primary-content text-primary-content hover:bg-primary-content hover:text-primary">
              View Leaderboard
            </Link>
            <Link href="/mindshare/boosts" className="btn btn-outline btn-sm border-primary-content text-primary-content hover:bg-primary-content hover:text-primary">
              Browse Boosts
            </Link>
          </div>
        </div>
      </div>
    </div>
  );
};

export default MindshareHome;
