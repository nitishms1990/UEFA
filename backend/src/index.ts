import "dotenv/config";
import cors from "cors";
import express, { Request, Response } from "express";
import { PrivyClient } from "@privy-io/server-auth";

import type { PredictionMarket } from "./models/predictionMarket";
import { FootballApiService } from "./services/footballApiService";
import { generateMarketsForFixture } from "./services/marketGenerator";
import { OracleService, ORACLE_INTERVAL_MS } from "./services/oracleService";
import { createBet, findOrCreateUser, getBetsByWalletAddress } from "./services/db_service";

const app = express();
const port = process.env.PORT ? Number(process.env.PORT) : 3000;
const privyAppId = process.env.PRIVY_APP_ID;
const privyAppSecret = process.env.PRIVY_APP_SECRET;
const privyClient =
  privyAppId && privyAppSecret
    ? new PrivyClient(privyAppId, privyAppSecret)
    : null;
const footballApi = new FootballApiService();
const oracleService = new OracleService();

let marketCache: PredictionMarket[] = [];
let lastFetched = 0;
const CACHE_TTL_MS = 5 * 60 * 1000; // 5 minutes

app.use(cors());
app.use(express.json());

app.get("/health", (_req: Request, res: Response) => {
  res.json({ status: "ok", timestamp: Date.now() });
});

app.post("/api/bets", async (req: Request, res: Response) => {
  try {
    const { privy_did, match_id, prediction, amount_pol, tx_hash } = req.body ?? {};

    if (!privy_did || !match_id || !prediction || amount_pol == null) {
      return res.status(400).json({
        message: "privy_did, match_id, prediction, and amount_pol are required",
      });
    }

    if (prediction !== "Yes" && prediction !== "No") {
      return res.status(400).json({ message: "prediction must be Yes/No" });
    }

    const amount = Number(amount_pol);
    if (!Number.isFinite(amount) || amount <= 0) {
      return res.status(400).json({ message: "amount_pol must be > 0" });
    }

    const bet = await createBet(
      String(privy_did),
      String(match_id),
      prediction,
      amount,
      tx_hash ? String(tx_hash) : undefined,
    );

    res.json({ bet });
  } catch (error) {
    console.error("Failed to create bet", error);
    res.status(500).json({ message: "Failed to create bet" });
  }
});

app.get("/api/bets/user/:walletAddress", async (req: Request, res: Response) => {
  try {
    const { walletAddress } = req.params;

    if (!walletAddress) {
      return res.status(400).json({ message: "walletAddress is required" });
    }

    const bets = await getBetsByWalletAddress(String(walletAddress));
    res.json({ bets });
  } catch (error) {
    console.error("Failed to fetch user bets", error);
    res.status(500).json({ message: "Failed to fetch user bets" });
  }
});

app.post("/api/auth/login", async (req: Request, res: Response) => {
  try {
    const { privy_did, wallet_address, wallet_type, display_name, id_token } =
      req.body ?? {};

    if (!privy_did || !wallet_address || !wallet_type || !id_token) {
      return res.status(400).json({
        message:
          "privy_did, wallet_address, wallet_type, and id_token are required",
      });
    }

    if (wallet_type !== "embedded" && wallet_type !== "external") {
      return res.status(400).json({ message: "wallet_type must be embedded/external" });
    }

    if (!privyClient) {
      return res
        .status(500)
        .json({ message: "Privy server auth is not configured" });
    }

    try {
      await privyClient.verifyAuthToken(String(id_token));
    } catch (error) {
      console.error("Privy token verification failed", error);
      return res.status(401).json({ message: "Invalid Privy token" });
    }

    const user = await findOrCreateUser(
      String(privy_did),
      String(wallet_address),
      wallet_type,
      display_name ? String(display_name) : undefined,
    );

    res.json({ user });
  } catch (error) {
    console.error("Failed to login user", error);
    if (error instanceof Error && error.message === "Users DB is locked or unavailable") {
      return res.status(423).json({ message: error.message });
    }
    res.status(500).json({ message: "Failed to login user" });
  }
});

app.get("/api/markets", async (_req: Request, res: Response) => {
  try {
    const now = Date.now();
    const isCacheValid = now - lastFetched < CACHE_TTL_MS && marketCache.length > 0;

    if (isCacheValid) {
      return res.json({ markets: marketCache, cached: true });
    }

    const fixtures = await footballApi.getUCLFixtureData();
    const markets = fixtures.flatMap(generateMarketsForFixture);

    marketCache = markets;
    lastFetched = now;

    res.json({ markets, cached: false });
  } catch (error) {
    console.error("Failed to fetch markets", error);
    res.status(500).json({ message: "Failed to fetch markets" });
  }
});

app.listen(port, () => {
  console.log(`Prediction Market API listening on port ${port}`);
});

const startOracleLoop = () => {
  const runOracle = async () => {
    try {
      await oracleService.checkAndResolveMarkets();
    } catch (error) {
      console.error("Oracle check failed", error);
    }
  };

  void runOracle();
  setInterval(runOracle, ORACLE_INTERVAL_MS);
};

startOracleLoop();
