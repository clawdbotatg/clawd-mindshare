"use client";

import { useState } from "react";
import type { NextPage } from "next";

const SubmitPage: NextPage = () => {
  const [url, setUrl] = useState("");
  const [description, setDescription] = useState("");
  const [location, setLocation] = useState("");
  const [submitted, setSubmitted] = useState(false);

  const handleSubmit = (e: React.FormEvent) => {
    e.preventDefault();
    // MVP: just show success — real submission would POST to API
    setSubmitted(true);
    setUrl("");
    setDescription("");
    setLocation("");
    setTimeout(() => setSubmitted(false), 3000);
  };

  return (
    <div className="flex flex-col items-center px-4 py-8 gap-8 max-w-3xl mx-auto">
      <div className="text-center max-w-2xl">
        <h1 className="text-3xl font-bold mb-2">📸 CLAWD in the Wild</h1>
        <p className="text-base-content/70">
          Spotted CLAWD in real life? Submit photos, videos, or links of CLAWD stickers, merch, or meetups.
          Community votes on the best submissions.
        </p>
      </div>

      {/* Submission Form */}
      <div className="card bg-base-100 shadow-lg w-full">
        <div className="card-body">
          <h2 className="card-title">Submit a Sighting</h2>
          <form onSubmit={handleSubmit} className="space-y-4">
            <div className="form-control">
              <label className="label">
                <span className="label-text">Photo/Video URL</span>
              </label>
              <input
                type="url"
                placeholder="https://imgur.com/... or YouTube link"
                className="input input-bordered w-full"
                value={url}
                onChange={e => setUrl(e.target.value)}
                required
              />
              <label className="label">
                <span className="label-text-alt text-base-content/50">Link to an image or video hosted anywhere</span>
              </label>
            </div>

            <div className="form-control">
              <label className="label">
                <span className="label-text">Description</span>
              </label>
              <textarea
                placeholder="Describe what you found — where, when, context..."
                className="textarea textarea-bordered w-full h-24"
                value={description}
                onChange={e => setDescription(e.target.value)}
                required
              />
            </div>

            <div className="form-control">
              <label className="label">
                <span className="label-text">Location Tag</span>
              </label>
              <input
                type="text"
                placeholder="Austin, TX / ETH Denver / Online"
                className="input input-bordered w-full"
                value={location}
                onChange={e => setLocation(e.target.value)}
              />
            </div>

            <button
              type="submit"
              className="btn btn-primary w-full"
              disabled={!url || !description}
            >
              Submit Sighting
            </button>
          </form>

          {submitted && (
            <div className="alert alert-success mt-4">
              <span>✅ Submission received! Community voting coming soon.</span>
            </div>
          )}
        </div>
      </div>

      {/* Info */}
      <div className="card bg-base-100 shadow-sm w-full">
        <div className="card-body">
          <h3 className="font-bold">📋 Submission Guidelines</h3>
          <ul className="text-sm text-base-content/70 space-y-1 list-disc list-inside">
            <li>Photos/videos of CLAWD stickers, merch, or community meetups</li>
            <li>Screenshots of CLAWD being discussed in communities</li>
            <li>Real-world brand sightings (coffee shops, events, etc.)</li>
            <li>Include a location tag for the global CLAWD sighting map</li>
            <li>No duplicates — check existing submissions first</li>
            <li>Community will vote on authenticity and quality</li>
          </ul>
        </div>
      </div>

      {/* Coming Soon */}
      <div className="alert w-full">
        <span className="text-sm">
          🗳️ Community voting and the global CLAWD sighting map are coming in Phase 4.
          Submissions are recorded and will count retroactively.
        </span>
      </div>
    </div>
  );
};

export default SubmitPage;
