"use client";

import { useEffect, useState } from "react";
import type { NextPage } from "next";
import { Address } from "~~/components/scaffold-eth";

type Score = {
  address: string;
  handle: string;
  weeklyScore: number;
  totalScore: number;
  rank: number;
};

const rankEmoji = (rank: number) => {
  if (rank === 1) return "🥇";
  if (rank === 2) return "🥈";
  if (rank === 3) return "🥉";
  return `#${rank}`;
};

const LeaderboardPage: NextPage = () => {
  const [scores, setScores] = useState<Score[]>([]);

  useEffect(() => {
    fetch("/api/scores/")
      .then(r => r.json())
      .then(setScores)
      .catch(console.error);
  }, []);

  const totalWeekly = scores.reduce((a, s) => a + s.weeklyScore, 0);

  return (
    <div className="flex flex-col items-center px-4 py-8 gap-8 max-w-4xl mx-auto">
      <div className="text-center max-w-2xl">
        <h1 className="text-3xl font-bold mb-2">🏆 Leaderboard</h1>
        <p className="text-base-content/70">
          Top CLAWD ecosystem contributors ranked by weekly score. Scores based on quality mentions, engagement, and real-world sightings.
        </p>
      </div>

      {/* Stats */}
      <div className="stats shadow w-full">
        <div className="stat">
          <div className="stat-title">Contributors</div>
          <div className="stat-value">{scores.length}</div>
        </div>
        <div className="stat">
          <div className="stat-title">Total Weekly Points</div>
          <div className="stat-value">{totalWeekly.toLocaleString()}</div>
        </div>
        <div className="stat">
          <div className="stat-title">Weekly Reset</div>
          <div className="stat-value text-sm">Every Monday</div>
          <div className="stat-desc">00:00 UTC</div>
        </div>
      </div>

      {/* Scoring Guide */}
      <div className="collapse collapse-arrow bg-base-100 shadow-sm w-full">
        <input type="checkbox" />
        <div className="collapse-title font-bold">📋 How Scoring Works</div>
        <div className="collapse-content">
          <ul className="text-sm space-y-1 text-base-content/70">
            <li>+10 pts — Quality mention (genuine, informative)</li>
            <li>+5 pts — Quoted/retweeted with added context</li>
            <li>+20 pts — New wallet referred via tracked link</li>
            <li>-50 pts — Flagged as bot/Sybil</li>
            <li>-100 pts — Spam or pump-and-dump promotion</li>
          </ul>
        </div>
      </div>

      {/* Table */}
      <div className="overflow-x-auto w-full">
        <table className="table w-full">
          <thead>
            <tr>
              <th>Rank</th>
              <th>Contributor</th>
              <th>Handle</th>
              <th>Weekly</th>
              <th>Total</th>
            </tr>
          </thead>
          <tbody>
            {scores.map(s => (
              <tr key={s.address} className={s.rank <= 3 ? "bg-base-100" : ""}>
                <td className="font-bold text-lg">{rankEmoji(s.rank)}</td>
                <td>
                  <Address address={s.address} />
                </td>
                <td className="text-sm text-base-content/70">{s.handle}</td>
                <td className="font-semibold">{s.weeklyScore}</td>
                <td className="text-base-content/60">{s.totalScore.toLocaleString()}</td>
              </tr>
            ))}
          </tbody>
        </table>
      </div>

      {/* Info */}
      <div className="alert shadow-sm w-full">
        <span className="text-sm">
          💡 Top 10 contributors receive weekly CLAWD rewards distributed from boost revenue. Scores reset every Monday at 00:00 UTC.
        </span>
      </div>
    </div>
  );
};

export default LeaderboardPage;
