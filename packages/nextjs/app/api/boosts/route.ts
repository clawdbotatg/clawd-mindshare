import { NextResponse } from "next/server";
import boostsData from "~~/data/boosts.json";

export async function GET() {
  return NextResponse.json(boostsData);
}
