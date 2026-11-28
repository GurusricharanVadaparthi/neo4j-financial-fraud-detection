// =====================================================================
// 02 - Add the new batch of 5 transfers (T021 - T025)
// This is the "dynamic update": new data goes into the same graph.
// =====================================================================

UNWIND [
  {tx: 'T021', from: 'A101', to: 'A104', amount: 1200, ts: '2026-11-25T10:00:00Z'},
  {tx: 'T022', from: 'A104', to: 'A107', amount: 800, ts: '2026-11-25T10:05:00Z'},
  {tx: 'T023', from: 'A107', to: 'A101', amount: 1500, ts: '2026-11-25T10:10:00Z'},
  {tx: 'T024', from: 'A102', to: 'A108', amount: 2500, ts: '2026-11-25T10:15:00Z'},
  {tx: 'T025', from: 'A109', to: 'A110', amount: 700, ts: '2026-11-25T10:20:00Z'}
] AS row
MATCH (a:Account {accountId: row.from})
MATCH (b:Account {accountId: row.to})
MERGE (a)-[t:TRANSFER {txId: row.tx}]->(b)
SET t.amount = row.amount, t.timestamp = datetime(row.ts);

// Expected: 25 transfers in total, total amount 62,200

// Check: original vs new batch
MATCH ()-[t:TRANSFER]->()
RETURN CASE WHEN t.txId <= 'T020' THEN 'Original' ELSE 'Incoming batch' END AS Batch,
       count(t) AS Transfers, sum(t.amount) AS Total
ORDER BY Batch DESC;
// Expected: Original 20 / 55,500   Incoming batch 5 / 6,700
