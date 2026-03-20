"use client";

import { useCallback, useEffect, useState } from "react";
import type { NextPage } from "next";
import { useAccount } from "wagmi";
import { parseEther } from "viem";
import { Address } from "~~/components/scaffold-eth";
import { RainbowKitCustomConnectButton } from "~~/components/scaffold-eth";
import { useScaffoldWriteContract } from "~~/hooks/scaffold-eth";
import { useScaffoldReadContract } from "~~/hooks/scaffold-eth";

type BoostData = {
  id: number;
  type: string;
  buyer: string;
  status: string;
  totalAmount: string;
  createdAt: string;
  fulfilledAt: string | null;
  contributors: { address: string; bps: number }[];
};

const BOOST_TIERS = [
  {
    name: "Spark",
    type: 0,
    total: 1000,
    burn: 500,
    distribute: 500,
    mentions: 10,
    duration: "7 days",
    color: "from-yellow-400 to-orange-500",
    emoji: "⚡",
  },
  {
    name: "Blaze",
    type: 1,
    total: 5000,
    burn: 2500,
    distribute: 2500,
    mentions: 50,
    duration: "14 days",
    color: "from-orange-500 to-red-500",
    emoji: "🔥",
  },
  {
    name: "Inferno",
    type: 2,
    total: 20000,
    burn: 10000,
    distribute: 10000,
    mentions: 100,
    duration: "30 days",
    color: "from-red-500 to-purple-600",
    emoji: "🌋",
  },
];

// CLAWD token address on Base
const CLAWD_TOKEN = "0x9f86dB9fc6f7c9408e8Fda3Ff8ce4e78ac7a6b07";

const BoostsPage: NextPage = () => {
  const { address: connectedAddress, isConnected } = useAccount();
  const [boosts, setBoosts] = useState<BoostData[]>([]);
  const [selectedTier, setSelectedTier] = useState<number | null>(null);
  const [approveCooldown, setApproveCooldown] = useState(false);

  // Read allowance for ClawdMindshare contract
  const { data: allowance, refetch: refetchAllowance } = useScaffoldReadContract({
    contractName: "CLAWD",
    functionName: "allowance",
    args: [
      connectedAddress,
      // ClawdMindshare contract address — will be populated after deploy
      "0x0000000000000000000000000000000000000000" as `0x${string}`,
    ],
  });

  // Approve CLAWD spending
  const { writeContractAsync: approveWrite, isPending: isApproving } = useScaffoldWriteContract({
    contractName: "CLAWD",
  });

  // Create boost
  const { writeContractAsync: createBoostWrite, isPending: isCreating } = useScaffoldWriteContract({
    contractName: "ClawdMindshare",
  });

  useEffect(() => {
    fetch("/api/boosts/")
      .then(r => r.json())
      .then(setBoosts)
      .catch(console.error);
  }, []);

  const openWallet = useCallback(() => {
    if (typeof window === "undefined") return;
    const isMobile = /iPhone|iPad|iPod|Android/i.test(navigator.userAgent);
    if (!isMobile || window.ethereum) return;
    // Try common wallet deep links
    window.location.href = "rainbow://";
  }, []);

  const writeAndOpen = useCallback(
    <T,>(writeFn: () => Promise<T>): Promise<T> => {
      const promise = writeFn();
      setTimeout(openWallet, 2000);
      return promise;
    },
    [openWallet],
  );

  const handleApprove = async (amount: bigint) => {
    try {
      await writeAndOpen(() =>
        approveWrite({
          functionName: "approve",
          // ClawdMindshare address — will be set after deploy
          args: ["0x0000000000000000000000000000000000000000" as `0x${string}`, amount],
        }),
      );
      setApproveCooldown(true);
      setTimeout(() => {
        setApproveCooldown(false);
        refetchAllowance();
      }, 4000);
    } catch (e) {
      console.error("Approve failed:", e);
    }
  };

  const handleCreateBoost = async (boostType: number) => {
    try {
      await writeAndOpen(() =>
        createBoostWrite({
          functionName: "createBoost",
          args: [boostType],
        }),
      );
      // Refresh boosts
      const res = await fetch("/api/boosts/");
      setBoosts(await res.json());
    } catch (e) {
      console.error("Create boost failed:", e);
    }
  };

  const getBoostAmount = (type: number): bigint => {
    const tier = BOOST_TIERS.find(t => t.type === type);
    return parseEther(String(tier?.total || 0));
  };

  const needsApproval = (type: number): boolean => {
    if (!allowance) return true;
    return (allowance as bigint) < getBoostAmount(type);
  };

  const activeBoosts = boosts.filter(b => b.status === "Active");
  const fulfilledBoosts = boosts.filter(b => b.status === "Fulfilled");

  return (
    <div className="flex flex-col items-center px-4 py-8 gap-8 max-w-5xl mx-auto">
      <div className="text-center max-w-2xl">
        <h1 className="text-3xl font-bold mb-2">🚀 Boost Marketplace</h1>
        <p className="text-base-content/70">
          Buy boosts with CLAWD to amplify ecosystem visibility. 50% of payment is burned (deflationary), 50% goes to contributors.
        </p>
      </div>

      {/* Boost Tiers */}
      <div className="grid grid-cols-1 md:grid-cols-3 gap-6 w-full">
        {BOOST_TIERS.map(tier => (
          <div key={tier.name} className="card bg-base-100 shadow-lg border border-base-300">
            <div className={`h-2 rounded-t-lg bg-gradient-to-r ${tier.color}`} />
            <div className="card-body">
              <h2 className="card-title text-xl">
                {tier.emoji} {tier.name}
              </h2>
              <div className="text-3xl font-bold">{tier.total.toLocaleString()} CLAWD</div>
              <div className="space-y-1 text-sm text-base-content/70 my-2">
                <p>🔥 {tier.burn.toLocaleString()} CLAWD burned</p>
                <p>💰 {tier.distribute.toLocaleString()} CLAWD to contributors</p>
                <p>📢 {tier.mentions} quality mentions</p>
                <p>⏱️ {tier.duration} delivery</p>
              </div>

              {/* Four-state button flow */}
              <div className="card-actions justify-center mt-2">
                {!isConnected ? (
                  <RainbowKitCustomConnectButton />
                ) : needsApproval(tier.type) && !approveCooldown ? (
                  <button
                    className="btn btn-primary w-full"
                    disabled={isApproving || approveCooldown}
                    onClick={() => handleApprove(getBoostAmount(tier.type))}
                  >
                    {(isApproving || approveCooldown) && (
                      <span className="loading loading-spinner loading-sm mr-2" />
                    )}
                    {isApproving || approveCooldown ? "Approving..." : `Approve ${tier.total.toLocaleString()} CLAWD`}
                  </button>
                ) : (
                  <button
                    className="btn btn-primary w-full"
                    disabled={isCreating}
                    onClick={() => handleCreateBoost(tier.type)}
                  >
                    {isCreating && <span className="loading loading-spinner loading-sm mr-2" />}
                    {isCreating ? "Creating Boost..." : `Buy ${tier.name} Boost`}
                  </button>
                )}
              </div>
            </div>
          </div>
        ))}
      </div>

      {/* Active Boosts */}
      {activeBoosts.length > 0 && (
        <div className="w-full">
          <h2 className="text-2xl font-bold mb-4">🟢 Active Boosts</h2>
          <div className="space-y-3">
            {activeBoosts.map(b => (
              <div key={b.id} className="card bg-base-100 shadow-sm">
                <div className="card-body p-4 flex-row justify-between items-center">
                  <div>
                    <span className="font-bold">{b.type}</span>
                    <span className="badge badge-success badge-sm ml-2">Active</span>
                    <div className="text-sm text-base-content/60 mt-1">
                      {b.totalAmount} CLAWD · Created {new Date(b.createdAt).toLocaleDateString()}
                    </div>
                  </div>
                  <div className="text-right text-sm">
                    <div className="text-base-content/50">Buyer</div>
                    <Address address={b.buyer} />
                  </div>
                </div>
              </div>
            ))}
          </div>
        </div>
      )}

      {/* Fulfilled Boosts */}
      {fulfilledBoosts.length > 0 && (
        <div className="w-full">
          <h2 className="text-2xl font-bold mb-4">✅ Fulfilled Boosts</h2>
          <div className="space-y-3">
            {fulfilledBoosts.map(b => (
              <div key={b.id} className="card bg-base-100 shadow-sm opacity-80">
                <div className="card-body p-4">
                  <div className="flex justify-between items-center">
                    <div>
                      <span className="font-bold">{b.type}</span>
                      <span className="badge badge-ghost badge-sm ml-2">Fulfilled</span>
                      <div className="text-sm text-base-content/60 mt-1">
                        {b.totalAmount} CLAWD · Fulfilled{" "}
                        {b.fulfilledAt ? new Date(b.fulfilledAt).toLocaleDateString() : "N/A"}
                      </div>
                    </div>
                    <div className="text-right text-sm">
                      <div className="text-base-content/50">Buyer</div>
                      <Address address={b.buyer} />
                    </div>
                  </div>
                  {b.contributors.length > 0 && (
                    <div className="mt-2 text-sm">
                      <span className="text-base-content/50">Contributors: </span>
                      {b.contributors.map((c, i) => (
                        <span key={c.address}>
                          {i > 0 && ", "}
                          <Address address={c.address} />
                          <span className="text-xs text-base-content/40"> ({(c.bps / 100).toFixed(0)}%)</span>
                        </span>
                      ))}
                    </div>
                  )}
                </div>
              </div>
            ))}
          </div>
        </div>
      )}

      {/* How Boosts Work */}
      <div className="card bg-base-100 shadow-sm w-full">
        <div className="card-body">
          <h3 className="font-bold">How Boosts Work</h3>
          <ol className="text-sm text-base-content/70 space-y-1 list-decimal list-inside">
            <li>Buyer approves CLAWD spending, then calls createBoost()</li>
            <li>50% of CLAWD is burned immediately (sent to dead address) — deflationary</li>
            <li>50% is held in the contract for distribution</li>
            <li>Contributors deliver quality mentions matching the boost target</li>
            <li>Admin calls fulfillBoost() to distribute CLAWD pro-rata to contributors</li>
            <li>If unfulfilled after 7 days, buyer can cancel for a partial refund (distribute portion only)</li>
          </ol>
        </div>
      </div>
    </div>
  );
};

export default BoostsPage;
