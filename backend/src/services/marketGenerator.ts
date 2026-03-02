import type {
  MarketVisualMetadata,
  PredictionMarket,
} from "../models/predictionMarket";
import type { FixtureResponse } from "./footballApiService";

export function generateMarketsForFixture(fixture: FixtureResponse): PredictionMarket[] {
  const metadata = buildMetadata(fixture);
  const home = fixture.homeTeam;
  const away = fixture.awayTeam;

  return [
    {
      marketId: `${fixture.fixtureId}_win90`,
      question: `Will ${home} win in 90 mins?`,
      outcomeA: "Yes",
      outcomeB: "No",
      volume: 0,
      status: "Open",
      metadata,
    },
    {
      marketId: `${fixture.fixtureId}_btts`,
      question: `Will both ${home} and ${away} score (BTTS)?`,
      outcomeA: "Yes",
      outcomeB: "No",
      volume: 0,
      status: "Open",
      metadata,
    },
    {
      marketId: `${fixture.fixtureId}_aggregate`,
      question: `Will ${home} advance on aggregate?`,
      outcomeA: "Yes",
      outcomeB: "No",
      volume: 0,
      status: "Open",
      metadata,
    },
  ];
}

function buildMetadata(fixture: FixtureResponse): MarketVisualMetadata {
  return {
    homeTeamId: fixture.homeTeamId ?? null,
    homeTeamName: fixture.homeTeam ?? null,
    homeTeamShort: fixture.homeTeamShort ?? null,
    homeTeamBadgeUrl: fixture.homeTeamBadgeUrl ?? null,
    awayTeamId: fixture.awayTeamId ?? null,
    awayTeamName: fixture.awayTeam ?? null,
    awayTeamShort: fixture.awayTeamShort ?? null,
    awayTeamBadgeUrl: fixture.awayTeamBadgeUrl ?? null,
    stadiumThumbUrl: fixture.stadiumThumbUrl ?? null,
    matchBannerUrl: fixture.matchBannerUrl ?? null,
    leagueBadgeUrl: fixture.leagueBadgeUrl ?? null,
    scheduledDate: fixture.date ?? null,
    scheduledTime: fixture.time ?? null,
    statusLabel: fixture.status ?? null,
  };
}
