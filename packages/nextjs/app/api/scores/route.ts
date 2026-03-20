import { NextResponse } from "next/server";
import scoresData from "~~/data/scores.json";

export async function GET() {
  return NextResponse.json(scoresData);
}
