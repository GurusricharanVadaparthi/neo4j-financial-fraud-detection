// =====================================================================
// 01 - Create the graph (constraints + the original 20 transfers)
// Run each statement one at a time in Neo4j Desktop.
// =====================================================================

// Uniqueness rules (no duplicate accounts, patterns or transaction IDs)
CREATE CONSTRAINT account_id_unique IF NOT EXISTS
FOR (a:Account) REQUIRE a.accountId IS UNIQUE;

CREATE CONSTRAINT fraud_pattern_id_unique IF NOT EXISTS
FOR (p:FraudPattern) REQUIRE p.patternId IS UNIQUE;

CREATE CONSTRAINT transfer_txid_unique IF NOT EXISTS
FOR ()-[t:TRANSFER]-() REQUIRE t.txId IS UNIQUE;

// The original 20 transfers (T001 - T020)
UNWIND [
  {tx: 'T001', from: 'A101', to: 'A102', amount: 10000, ts: '2026-11-01T09:00:00Z'},
  {tx: 'T002', from: 'A102', to: 'A103', amount: 9800, ts: '2026-11-01T09:05:00Z'},
  {tx: 'T003', from: 'A103', to: 'A101', amount: 9500, ts: '2026-11-01T09:10:00Z'},
  {tx: 'T004', from: 'A104', to: 'A105', amount: 500, ts: '2026-11-01T10:00:00Z'},
  {tx: 'T005', from: 'A105', to: 'A106', amount: 300, ts: '2026-11-01T10:05:00Z'},
  {tx: 'T006', from: 'A101', to: 'A102', amount: 8500, ts: '2026-11-01T10:15:00Z'},
  {tx: 'T007', from: 'A107', to: 'A108', amount: 1200, ts: '2026-11-01T11:00:00Z'},
  {tx: 'T008', from: 'A108', to: 'A109', amount: 1100, ts: '2026-11-01T11:10:00Z'},
  {tx: 'T009', from: 'A109', to: 'A110', amount: 1000, ts: '2026-11-01T11:20:00Z'},
  {tx: 'T010', from: 'A110', to: 'A107', amount: 900, ts: '2026-11-01T11:30:00Z'},
  {tx: 'T011', from: 'A104', to: 'A101', amount: 200, ts: '2026-11-01T12:00:00Z'},
  {tx: 'T012', from: 'A102', to: 'A105', amount: 7500, ts: '2026-11-01T12:10:00Z'},
  {tx: 'T013', from: 'A103', to: 'A106', amount: 600, ts: '2026-11-01T13:00:00Z'},
  {tx: 'T014', from: 'A106', to: 'A108', amount: 450, ts: '2026-11-01T13:20:00Z'},
  {tx: 'T015', from: 'A105', to: 'A109', amount: 400, ts: '2026-11-01T14:00:00Z'},
  {tx: 'T016', from: 'A107', to: 'A102', amount: 1500, ts: '2026-11-01T14:10:00Z'},
  {tx: 'T017', from: 'A108', to: 'A104', amount: 800, ts: '2026-11-01T14:30:00Z'},
  {tx: 'T018', from: 'A109', to: 'A101', amount: 250, ts: '2026-11-01T15:00:00Z'},
  {tx: 'T019', from: 'A110', to: 'A103', amount: 700, ts: '2026-11-01T15:20:00Z'},
  {tx: 'T020', from: 'A101', to: 'A104', amount: 300, ts: '2026-11-01T16:00:00Z'}
] AS row
MERGE (a:Account {accountId: row.from})
MERGE (b:Account {accountId: row.to})
MERGE (a)-[t:TRANSFER {txId: row.tx}]->(b)
SET t.amount = row.amount, t.timestamp = datetime(row.ts);

// Expected: 10 accounts, 20 transfers, total amount 55,500
