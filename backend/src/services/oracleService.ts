import { ethers } from "ethers";
import process from "node:process";

import { FootballApiService, type FixtureResponse } from "./footballApiService";

const MARKET_ABI = [
  "function resolveMarket(bytes32 marketId, uint8 winner) external",
  "function markets(bytes32 marketId) view returns (bool exists, bool resolved, uint8 winner, uint256 totalYes, uint256 totalNo)",
];

const FIVE_MINUTES = 5 * 60 * 1000;

interface OracleConfig {
  rpcUrl: string;
  contractAddress: string;
  privateKey: string;
}

export class OracleService {
  private readonly footballApi: FootballApiService;
  private readonly contract: ethers.Contract;

  constructor(config?: Partial<OracleConfig>) {
    const rpcUrl = config?.rpcUrl ?? process.env.RPC_URL;
    const contractAddress = config?.contractAddress ?? process.env.MARKET_CONTRACT_ADDRESS;
    const privateKey = config?.privateKey ?? process.env.ORACLE_PRIVATE_KEY;

    if (!rpcUrl || !contractAddress || !privateKey) {
      throw new Error("Missing RPC_URL, MARKET_CONTRACT_ADDRESS or ORACLE_PRIVATE_KEY");
    }

    const provider = new ethers.JsonRpcProvider(rpcUrl);
    const wallet = new ethers.Wallet(privateKey, provider);

    this.contract = new ethers.Contract(contractAddress, MARKET_ABI, wallet);
    this.footballApi = new FootballApiService();
  }

  async checkAndResolveMarkets(): Promise<void> {
    const fixtures = await this.footballApi.getUCLFixtureData();

    const finishedFixtures = fixtures.filter((fixture) => this.isFinished(fixture));
    if (!finishedFixtures.length) {
      return;
    }

    await Promise.all(
      finishedFixtures.map(async (fixture) => {
        const marketId = fixture.fixtureId;
        const marketKey = this.encodeMarketId(marketId);
        const marketData = await this.contract.markets(marketKey);

        if (marketData.resolved) {
          return;
        }

        const winningOutcome = this.determineWinningOutcome(fixture);
        if (winningOutcome === null) {
          return;
        }

        const tx = await this.contract.resolveMarket(marketKey, winningOutcome);
        await tx.wait(1);
        console.log(`Resolved market ${marketId} with outcome ${winningOutcome} (tx: ${tx.hash})`);
      }),
    );
  }

  private determineWinningOutcome(fixture: FixtureResponse): 1 | 2 | null {
    const { homeGoals, awayGoals } = fixture;
    if (homeGoals === null || awayGoals === null) {
      return null;
    }

    if (homeGoals > awayGoals) {
      return 1; // YES pays out (home side win)
    }

    if (awayGoals > homeGoals) {
      return 2; // NO pays out
    }

    return 2; // draw -> default to NO
  }

  private isFinished(fixture: FixtureResponse): boolean {
    const status = (fixture.status ?? "").toUpperCase();
    if (!status) {
      return false;
    }

    const finishedTokens = ["FT", "MATCH FINISHED", "FINISHED", "AET", "PEN"];
    return finishedTokens.some((token) => status.includes(token));
  }

  private encodeMarketId(marketId: string): string {
    const encoder = new TextEncoder();
    const bytes = encoder.encode(marketId);
    const buffer = new Uint8Array(32);
    buffer.set(bytes.subarray(0, Math.min(bytes.length, 32)));
    return ethers.hexlify(buffer);
  }
}

export const ORACLE_INTERVAL_MS = Number(
  process.env.ORACLE_INTERVAL_MS ?? FIVE_MINUTES * 2,
);
