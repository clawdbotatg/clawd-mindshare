import { NextResponse } from "next/server";
import mentionsData from "~~/data/mentions.json";

export async function GET() {
  return NextResponse.json(mentionsData);
}
