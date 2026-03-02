import ExcelJS from "exceljs";
import fs from "fs";
import path from "path";

export interface UserRecord {
  privy_did: string;
  wallet_address: string;
  display_name: string;
  wallet_type: "embedded" | "external";
  created_at: string;
}

export interface BetRecord {
  bet_id: string;
  privy_did: string;
  match_id: string;
  prediction: "Yes" | "No";
  amount_pol: number;
  tx_hash: string;
  status: string;
}

const DATA_DIR = path.resolve(process.cwd(), "data");
const USERS_DB_PATH = path.join(DATA_DIR, "users_db.xlsx");
const USERS_SHEET = "Users";
const USERS_HEADERS = [
  "privy_did",
  "wallet_address",
  "display_name",
  "wallet_type",
  "created_at",
];
const BETS_DB_PATH = path.join(DATA_DIR, "bets_db.xlsx");
const BETS_SHEET = "Bets";
const BETS_HEADERS = [
  "bet_id",
  "privy_did",
  "match_id",
  "prediction",
  "amount_pol",
  "tx_hash",
  "status",
];

let memoryUsers: UserRecord[] = [];
let memoryBets: BetRecord[] = [];

async function ensureUsersWorkbook(): Promise<{
  workbook: ExcelJS.Workbook;
  sheet: ExcelJS.Worksheet;
  loaded: boolean;
}> {
  const workbook = new ExcelJS.Workbook();
  let loaded = false;

  if (fs.existsSync(USERS_DB_PATH)) {
    try {
      await workbook.xlsx.readFile(USERS_DB_PATH);
      loaded = true;
    } catch (error) {
      console.warn("Failed to read users DB, falling back to memory", error);
    }
  }

  let sheet = workbook.getWorksheet(USERS_SHEET);
  if (!sheet) {
    sheet = workbook.addWorksheet(USERS_SHEET);
    sheet.addRow(USERS_HEADERS);
  }

  return { workbook, sheet, loaded };
}

async function ensureBetsWorkbook(): Promise<{
  workbook: ExcelJS.Workbook;
  sheet: ExcelJS.Worksheet;
  loaded: boolean;
}> {
  const workbook = new ExcelJS.Workbook();
  let loaded = false;

  if (fs.existsSync(BETS_DB_PATH)) {
    try {
      await workbook.xlsx.readFile(BETS_DB_PATH);
      loaded = true;
    } catch (error) {
      console.warn("Failed to read bets DB, falling back to memory", error);
    }
  }

  let sheet = workbook.getWorksheet(BETS_SHEET);
  if (!sheet) {
    sheet = workbook.addWorksheet(BETS_SHEET);
    sheet.addRow(BETS_HEADERS);
  }

  return { workbook, sheet, loaded };
}

function rowToUser(row: ExcelJS.Row): UserRecord | null {
  const privyDid = row.getCell(1).text?.trim();
  if (!privyDid) {
    return null;
  }
  return {
    privy_did: privyDid,
    wallet_address: row.getCell(2).text?.trim() ?? "",
    display_name: row.getCell(3).text?.trim() ?? "",
    wallet_type: (row.getCell(4).text?.trim() ?? "embedded") as
      | "embedded"
      | "external",
    created_at: row.getCell(5).text?.trim() ?? "",
  };
}

function refreshMemoryFromSheet(sheet: ExcelJS.Worksheet): void {
  const users: UserRecord[] = [];
  sheet.eachRow((row: ExcelJS.Row, rowNumber: number) => {
    if (rowNumber === 1) return;
    const user = rowToUser(row);
    if (user) {
      users.push(user);
    }
  });
  memoryUsers = users;
}

function rowToBet(row: ExcelJS.Row): BetRecord | null {
  const betId = row.getCell(1).text?.trim();
  if (!betId) {
    return null;
  }
  const amountRaw = row.getCell(5).text?.trim();
  const amount = amountRaw ? Number(amountRaw) : 0;
  return {
    bet_id: betId,
    privy_did: row.getCell(2).text?.trim() ?? "",
    match_id: row.getCell(3).text?.trim() ?? "",
    prediction: (row.getCell(4).text?.trim() ?? "Yes") as "Yes" | "No",
    amount_pol: Number.isFinite(amount) ? amount : 0,
    tx_hash: row.getCell(6).text?.trim() ?? "",
    status: row.getCell(7).text?.trim() ?? "pending",
  };
}

function refreshBetsFromSheet(sheet: ExcelJS.Worksheet): void {
  const bets: BetRecord[] = [];
  sheet.eachRow((row: ExcelJS.Row, rowNumber: number) => {
    if (rowNumber === 1) return;
    const bet = rowToBet(row);
    if (bet) {
      bets.push(bet);
    }
  });
  memoryBets = bets;
}

export async function findOrCreateUser(
  privyDid: string,
  walletAddress: string,
  walletType: "embedded" | "external",
  displayName?: string,
): Promise<UserRecord> {
  if (!privyDid || !walletAddress) {
    throw new Error("privy_did and wallet_address are required");
  }

  fs.mkdirSync(DATA_DIR, { recursive: true });
  const { workbook, sheet, loaded } = await ensureUsersWorkbook();
  if (loaded) {
    refreshMemoryFromSheet(sheet);
  }

  const existing = memoryUsers.find((user) => user.privy_did === privyDid);
  if (existing) {
    return existing;
  }

  const resolvedDisplayName =
    displayName?.trim() || `User ${walletAddress.slice(2, 6)}`;
  const createdAt = new Date().toISOString();
  const user: UserRecord = {
    privy_did: privyDid,
    wallet_address: walletAddress,
    display_name: resolvedDisplayName,
    wallet_type: walletType,
    created_at: createdAt,
  };

  const nextUsers = [...memoryUsers, user];
  sheet.addRow([
    user.privy_did,
    user.wallet_address,
    user.display_name,
    user.wallet_type,
    user.created_at,
  ]);

  try {
    await workbook.xlsx.writeFile(USERS_DB_PATH);
  } catch (error) {
    console.warn("Failed to write users DB", error);
    throw new Error("Users DB is locked or unavailable");
  }

  memoryUsers = nextUsers;

  return user;
}

export async function createBet(
  privyDid: string,
  matchId: string,
  prediction: "Yes" | "No",
  amountPol: number,
  txHash?: string,
): Promise<BetRecord> {
  if (!privyDid || !matchId || !prediction) {
    throw new Error("privy_did, match_id, and prediction are required");
  }

  fs.mkdirSync(DATA_DIR, { recursive: true });
  const usersData = await ensureUsersWorkbook();
  if (usersData.loaded) {
    refreshMemoryFromSheet(usersData.sheet);
  }

  const user = memoryUsers.find((entry) => entry.privy_did === privyDid);
  if (!user || !user.wallet_address) {
    throw new Error("User not found or missing wallet address");
  }

  const { workbook, sheet, loaded } = await ensureBetsWorkbook();
  if (loaded) {
    refreshBetsFromSheet(sheet);
  }

  const bet: BetRecord = {
    bet_id: `bet_${Date.now()}_${Math.floor(Math.random() * 1000)}`,
    privy_did: privyDid,
    match_id: matchId,
    prediction,
    amount_pol: amountPol,
    tx_hash: txHash ?? "",
    status: "pending",
  };

  memoryBets = [...memoryBets, bet];
  sheet.addRow([
    bet.bet_id,
    bet.privy_did,
    bet.match_id,
    bet.prediction,
    bet.amount_pol,
    bet.tx_hash,
    bet.status,
  ]);

  try {
    await workbook.xlsx.writeFile(BETS_DB_PATH);
  } catch (error) {
    console.warn("Failed to write bets DB, keeping in-memory state", error);
  }

  return bet;
}

export async function getBetsByWalletAddress(
  walletAddress: string,
): Promise<BetRecord[]> {
  if (!walletAddress) {
    throw new Error("wallet_address is required");
  }

  fs.mkdirSync(DATA_DIR, { recursive: true });
  
  // Load users to find privy_did for this wallet
  const usersData = await ensureUsersWorkbook();
  if (usersData.loaded) {
    refreshMemoryFromSheet(usersData.sheet);
  }

  const user = memoryUsers.find(
    (entry) => entry.wallet_address.toLowerCase() === walletAddress.toLowerCase()
  );
  
  if (!user) {
    return [];
  }

  // Load bets and filter by privy_did
  const { sheet, loaded } = await ensureBetsWorkbook();
  if (loaded) {
    refreshBetsFromSheet(sheet);
  }

  return memoryBets.filter((bet) => bet.privy_did === user.privy_did);
}
