import { FootballApiService } from "./services/footballApiService";

async function main(): Promise<void> {
  const service = new FootballApiService();
  console.log("Fetching UEFA Champions League fixtures from TheSportsDB V2...");

  const markets = await service.getUCLFixtures();
  if (!markets.length) {
    console.log("No fixtures returned. Verify SPORTSDB_API_KEY and league schedule.");
    return;
  }

  markets.forEach((market, index) => {
    const metadata = market.metadata ?? {};
    console.log(`\n[${index + 1}] ${market.question}`);
    console.log({
      marketId: market.marketId,
      homeTeam: metadata.homeTeamName ?? metadata.homeTeamShort,
      awayTeam: metadata.awayTeamName ?? metadata.awayTeamShort,
      homeBadge: metadata.homeTeamBadgeUrl,
      awayBadge: metadata.awayTeamBadgeUrl,
      stadiumThumb: metadata.stadiumThumbUrl,
      matchBanner: metadata.matchBannerUrl,
      status: metadata.statusLabel,
      scheduledDate: metadata.scheduledDate,
      scheduledTime: metadata.scheduledTime,
    });
  });
}

main().catch((error) => {
  console.error("Failed to fetch fixtures from TheSportsDB:", error);
  process.exitCode = 1;
});
