import axios, { AxiosInstance } from "axios";

import type {
  MarketVisualMetadata,
  PredictionMarket,
} from "../models/predictionMarket";

const SPORTSDB_V2_BASE_URL = "https://www.thesportsdb.com/api/v2/json";
const UEFA_LEAGUE_ID = 4480;
const UEFA_SEASON = "2025-2026";
const FINISHED_STATUSES = ["FT", "FINISHED", "MATCH FINISHED", "AET", "PEN"];

interface SportsDbTeamsResponse {
  teams: SportsDbTeam[] | null;
}

interface SportsDbFixturesResponse {
  events?: SportsDbFixture[] | null;
  result?: SportsDbFixture[] | null;
  schedule?: SportsDbFixture[] | null;
}

interface SportsDbTeam {
  idTeam: string;
  strTeam?: string | null;
  strTeamShort?: string | null;
  strBadge?: string | null;
  strLeagueBadge?: string | null;
  strStadiumThumb?: string | null;
  strFanart1?: string | null;
}

interface SportsDbFixture {
  idEvent: string;
  idHomeTeam?: string | null;
  idAwayTeam?: string | null;
  strHomeTeam?: string | null;
  strAwayTeam?: string | null;
  strHomeTeamBadge?: string | null;
  strAwayTeamBadge?: string | null;
  dateEvent?: string | null;
  strTime?: string | null;
  strStatus?: string | null;
  strProgress?: string | null;
  intHomeScore?: string | null;
  intAwayScore?: string | null;
  strThumb?: string | null;
}

interface TeamLookupResponse {
  teams: SportsDbTeam[] | null;
}

interface LeagueLookupResponse {
  leagues: LeagueInfo[] | null;
}

interface LeagueInfo {
  idLeague: string;
  strBadge?: string | null;
  strLogo?: string | null;
  strBanner?: string | null;
}

export interface FixtureResponse {
  fixtureId: string;
  date: string | null | undefined;
  time?: string | null;
  status: string;
  homeTeam: string;
  awayTeam: string;
  homeTeamId?: string | null;
  awayTeamId?: string | null;
  homeTeamShort?: string | null;
  awayTeamShort?: string | null;
  homeTeamBadgeUrl?: string | null;
  awayTeamBadgeUrl?: string | null;
  homeGoals: number | null;
  awayGoals: number | null;
  stadiumThumbUrl?: string | null;
  matchBannerUrl?: string | null;
  leagueBadgeUrl?: string | null;
}

export class FootballApiService {
  private readonly client: AxiosInstance;
  private readonly teamCache = new Map<string, SportsDbTeam>();
  private leagueInfo?: LeagueInfo | null;

  constructor(client?: AxiosInstance) {
    this.client = client ?? createSportsDbClient();
  }

  async getUCLFixtures(): Promise<PredictionMarket[]> {
    const fixtures = await this.getUCLFixtureData();
    return fixtures.map((match) => this.mapToPredictionMarket(match));
  }

  async getUCLFixtureData(): Promise<FixtureResponse[]> {
    const rawFixtures = await this.fetchUpcomingFixtures();
    if (!rawFixtures.length) {
      return [];
    }

    await this.hydrateTeams(rawFixtures);
    await this.fetchLeagueInfo();

    return rawFixtures.map((fixture) => this.transformFixture(fixture));
  }

  private async fetchUpcomingFixtures(): Promise<SportsDbFixture[]> {
    const nextResponse = await this.client.get<SportsDbFixturesResponse>(
      `/schedule/next/league/${UEFA_LEAGUE_ID}`,
    );

    const nextFixtures =
      nextResponse.data.schedule ?? nextResponse.data.events ?? nextResponse.data.result ?? [];
    if (nextFixtures.length > 0) {
      return nextFixtures;
    }

    const previousResponse = await this.client.get<SportsDbFixturesResponse>(
      `/schedule/previous/league/${UEFA_LEAGUE_ID}`,
    );

    return (
      previousResponse.data.schedule ??
      previousResponse.data.events ??
      previousResponse.data.result ??
      []
    );
  }

  private async fetchTeams(): Promise<SportsDbTeam[]> {
    const { data } = await this.client.get<SportsDbTeamsResponse>(
      `/list/teams/${UEFA_LEAGUE_ID}`,
    );

    return data.teams ?? [];
  }

  private async hydrateTeams(fixtures: SportsDbFixture[]): Promise<void> {
    const existingTeams = await this.fetchTeams();
    existingTeams.forEach((team) => this.teamCache.set(team.idTeam, team));

    const uniqueTeamIds = new Set<string>();
    fixtures.forEach((fixture) => {
      if (fixture.idHomeTeam) {
        uniqueTeamIds.add(fixture.idHomeTeam);
      }
      if (fixture.idAwayTeam) {
        uniqueTeamIds.add(fixture.idAwayTeam);
      }
    });

    await Promise.all(
      Array.from(uniqueTeamIds).map(async (teamId) => {
        const cached = this.teamCache.get(teamId);
        if (cached && cached.strStadiumThumb && cached.strBadge) {
          return;
        }

        const detail = await this.lookupTeam(teamId);
        if (detail) {
          this.teamCache.set(teamId, {
            ...cached,
            ...detail,
          });
        }
      }),
    );
  }

  private async lookupTeam(teamId: string): Promise<SportsDbTeam | null> {
    const { data } = await this.client.get<TeamLookupResponse>(
      `/lookup/team/${teamId}`,
    );
    return data.teams?.[0] ?? null;
  }

  private async fetchLeagueInfo(): Promise<LeagueInfo | null> {
    if (this.leagueInfo !== undefined) {
      return this.leagueInfo;
    }

    const { data } = await this.client.get<LeagueLookupResponse>(
      `/lookup/league/${UEFA_LEAGUE_ID}`,
    );

    this.leagueInfo = data.leagues?.[0] ?? null;
    return this.leagueInfo;
  }

  private transformFixture(fixture: SportsDbFixture): FixtureResponse {
    const homeTeam = this.getTeam(fixture.idHomeTeam);
    const awayTeam = this.getTeam(fixture.idAwayTeam);

    return {
      fixtureId: `fixture-${fixture.idEvent}`,
      date: fixture.dateEvent,
      time: fixture.strTime ?? null,
      status: fixture.strStatus ?? fixture.strProgress ?? "NS",
      homeTeam: fixture.strHomeTeam ?? homeTeam?.strTeam ?? "Home",
      awayTeam: fixture.strAwayTeam ?? awayTeam?.strTeam ?? "Away",
      homeTeamId: fixture.idHomeTeam ?? null,
      awayTeamId: fixture.idAwayTeam ?? null,
      homeTeamShort: homeTeam?.strTeamShort ?? null,
      awayTeamShort: awayTeam?.strTeamShort ?? null,
      homeTeamBadgeUrl: fixture.strHomeTeamBadge ?? homeTeam?.strBadge ?? null,
      awayTeamBadgeUrl: fixture.strAwayTeamBadge ?? awayTeam?.strBadge ?? null,
      homeGoals: parseNullableScore(fixture.intHomeScore),
      awayGoals: parseNullableScore(fixture.intAwayScore),
      stadiumThumbUrl: homeTeam?.strStadiumThumb ?? awayTeam?.strStadiumThumb ?? null,
      matchBannerUrl: fixture.strThumb ?? homeTeam?.strFanart1 ?? awayTeam?.strFanart1 ?? null,
      leagueBadgeUrl: homeTeam?.strLeagueBadge ?? awayTeam?.strLeagueBadge ?? this.leagueInfo?.strBadge ?? this.leagueInfo?.strLogo ?? null,
    };
  }

  private mapToPredictionMarket(fixture: FixtureResponse): PredictionMarket {
    return {
      marketId: fixture.fixtureId,
      question: `Match Winner: ${fixture.homeTeam} vs ${fixture.awayTeam}`,
      outcomeA: "Yes",
      outcomeB: "No",
      volume: 0,
      status: this.deriveMarketStatus(fixture.status),
      metadata: this.buildMetadata(fixture),
    };
  }

  private buildMetadata(fixture: FixtureResponse): MarketVisualMetadata {
    const leagueBadge = this.leagueInfo?.strBadge ?? this.leagueInfo?.strLogo ?? null;
    const homeTeam = this.getTeam(fixture.homeTeamId);
    const awayTeam = this.getTeam(fixture.awayTeamId);

    return {
      homeTeamId: fixture.homeTeamId ?? null,
      homeTeamName: fixture.homeTeam ?? homeTeam?.strTeam ?? null,
      homeTeamShort: homeTeam?.strTeamShort ?? null,
      homeTeamBadgeUrl: fixture.homeTeamBadgeUrl ?? homeTeam?.strBadge ?? null,
      awayTeamId: fixture.awayTeamId ?? null,
      awayTeamName: fixture.awayTeam ?? awayTeam?.strTeam ?? null,
      awayTeamShort: awayTeam?.strTeamShort ?? null,
      awayTeamBadgeUrl: fixture.awayTeamBadgeUrl ?? awayTeam?.strBadge ?? null,
      stadiumThumbUrl: fixture.stadiumThumbUrl ?? null,
      matchBannerUrl: fixture.matchBannerUrl ?? null,
      leagueBadgeUrl: fixture.leagueBadgeUrl ?? leagueBadge,
      scheduledDate: fixture.date ?? null,
      scheduledTime: fixture.time ?? null,
      statusLabel: fixture.status ?? null,
    };
  }

  private deriveMarketStatus(status: string): "Open" | "Resolved" | "Closed" {
    if (!status) {
      return "Open";
    }
    const normalized = status.toUpperCase();
    if (FINISHED_STATUSES.some((token) => normalized.includes(token))) {
      return "Resolved";
    }
    return "Open";
  }

  private getTeam(teamId?: string | null): SportsDbTeam | undefined {
    if (!teamId) {
      return undefined;
    }
    return this.teamCache.get(teamId);
  }
}

function parseNullableScore(value?: string | null): number | null {
  if (value == null || value.trim() === "") {
    return null;
  }
  const parsed = Number(value);
  return Number.isFinite(parsed) ? parsed : null;
}

function createSportsDbClient(): AxiosInstance {
  const apiKey = process.env.SPORTSDB_API_KEY;
  if (!apiKey) {
    throw new Error(
      "Missing SPORTSDB_API_KEY environment variable for TheSportsDB requests",
    );
  }

  return axios.create({
    baseURL: SPORTSDB_V2_BASE_URL,
    headers: {
      "X-API-KEY": apiKey,
    },
  });
}
