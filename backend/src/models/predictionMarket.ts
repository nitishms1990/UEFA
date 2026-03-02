export type MarketStatus = "Open" | "Closed" | "Resolved";

export interface MarketVisualMetadata {
  homeTeamId?: string | null;
  homeTeamName?: string | null;
  homeTeamShort?: string | null;
  homeTeamBadgeUrl?: string | null;
  awayTeamId?: string | null;
  awayTeamName?: string | null;
  awayTeamShort?: string | null;
  awayTeamBadgeUrl?: string | null;
  stadiumThumbUrl?: string | null;
  matchBannerUrl?: string | null;
  leagueBadgeUrl?: string | null;
  scheduledDate?: string | null;
  scheduledTime?: string | null;
  statusLabel?: string | null;
}

export interface PredictionMarket {
  marketId: string;
  question: string;
  outcomeA: "Yes";
  outcomeB: "No";
  volume: number;
  status: MarketStatus;
  metadata?: MarketVisualMetadata;
}
