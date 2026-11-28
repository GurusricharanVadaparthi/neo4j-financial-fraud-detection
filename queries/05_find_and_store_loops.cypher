// =====================================================================
// 05 - Find money loops (3 and 4 accounts) and store them as FraudPattern nodes
// =====================================================================

// ---- Step 1: list every loop and whether it is already stored ----
CALL {
  MATCH (a:Account)-[r1:TRANSFER]->(b:Account)-[r2:TRANSFER]->(c:Account)-[r3:TRANSFER]->(a)
  WHERE a.accountId < b.accountId AND a.accountId < c.accountId
  RETURN [a.accountId, b.accountId, c.accountId] AS accounts,
         [r1.txId, r2.txId, r3.txId] AS txs,
         r1.amount + r2.amount + r3.amount AS total
  UNION ALL
  MATCH (a:Account)-[r1:TRANSFER]->(b:Account)-[r2:TRANSFER]->(c:Account)-[r3:TRANSFER]->(d:Account)-[r4:TRANSFER]->(a)
  WHERE a.accountId < b.accountId AND a.accountId < c.accountId AND a.accountId < d.accountId AND b <> d
  RETURN [a.accountId, b.accountId, c.accountId, d.accountId] AS accounts,
         [r1.txId, r2.txId, r3.txId, r4.txId] AS txs,
         r1.amount + r2.amount + r3.amount + r4.amount AS total
}
WITH accounts, txs, total, reduce(s = '', t IN txs | s + t + '|') AS pid
OPTIONAL MATCH (p:FraudPattern {patternId: pid})
RETURN size(accounts) AS Length, pid AS Pattern_ID, accounts AS Accounts, total AS Total,
       CASE WHEN p IS NULL THEN 'MISSING' ELSE 'STORED' END AS Status
ORDER BY Length, Pattern_ID;
// Expected: 17 loops in total (5 three-account, 12 four-account)
// Note: a.accountId < ... makes sure each loop is counted once, not once per starting account.

// ---- Step 2: store every loop as a FraudPattern and link it to its accounts ----
// MERGE only adds what is missing, so this is safe to run again after new transactions.
CALL {
  MATCH (a:Account)-[r1:TRANSFER]->(b:Account)-[r2:TRANSFER]->(c:Account)-[r3:TRANSFER]->(a)
  WHERE a.accountId < b.accountId AND a.accountId < c.accountId
  RETURN [a.accountId, b.accountId, c.accountId] AS accounts,
         [r1.txId, r2.txId, r3.txId] AS txs,
         r1.amount + r2.amount + r3.amount AS total
  UNION ALL
  MATCH (a:Account)-[r1:TRANSFER]->(b:Account)-[r2:TRANSFER]->(c:Account)-[r3:TRANSFER]->(d:Account)-[r4:TRANSFER]->(a)
  WHERE a.accountId < b.accountId AND a.accountId < c.accountId AND a.accountId < d.accountId AND b <> d
  RETURN [a.accountId, b.accountId, c.accountId, d.accountId] AS accounts,
         [r1.txId, r2.txId, r3.txId, r4.txId] AS txs,
         r1.amount + r2.amount + r3.amount + r4.amount AS total
}
WITH accounts, txs, total, reduce(s = '', t IN txs | s + t + '|') AS pid
MERGE (p:FraudPattern {patternId: pid})
ON CREATE SET p.transactionIds = txs,
              p.accountIds = accounts,
              p.totalAmount = total,
              p.patternLength = size(accounts),
              p.patternType = toString(size(accounts)) + '-Account Circular Transaction',
              p.detectionMethod = 'Cypher Cycle Detection',
              p.lastUpdated = datetime()
WITH p, accounts
UNWIND accounts AS accId
MATCH (a:Account {accountId: accId})
MERGE (a)-[:PARTICIPATES_IN]->(p)
RETURN count(DISTINCT p) AS Patterns, count(*) AS Links;
// Expected: 17 | 63

// ---- Step 3: check every stored pattern is a real loop with the right amount and links ----
MATCH (p:FraudPattern)
CALL { WITH p
  UNWIND range(0, size(p.transactionIds) - 1) AS i
  OPTIONAL MATCH (x:Account {accountId: p.accountIds[i]})
        -[t:TRANSFER {txId: p.transactionIds[i]}]->
        (y:Account {accountId: p.accountIds[(i + 1) % size(p.accountIds)]})
  RETURN count(t) AS matched, sum(t.amount) AS total }
OPTIONAL MATCH (a:Account)-[:PARTICIPATES_IN]->(p)
WITH p, matched, total, collect(a.accountId) AS linked
RETURN p.patternId AS Pattern,
       matched = p.patternLength AS Loop_OK,
       total = p.totalAmount AS Amount_OK,
       size(linked) = p.patternLength AND all(x IN p.accountIds WHERE x IN linked) AS Links_OK
ORDER BY p.patternLength, Pattern;
// Expected: 17 rows, all TRUE

// ---- Step 4: fast loops (completed in time order within 30 minutes) ----
CALL {
  MATCH (a:Account)-[r1:TRANSFER]->(b:Account)-[r2:TRANSFER]->(c:Account)-[r3:TRANSFER]->(a)
  WHERE r1.timestamp <= r2.timestamp AND r2.timestamp <= r3.timestamp
  RETURN [r1.txId, r2.txId, r3.txId] AS txs, [a.accountId, b.accountId, c.accountId] AS accounts,
         duration.inSeconds(r1.timestamp, r3.timestamp).minutes AS minutes
  UNION ALL
  MATCH (a:Account)-[r1:TRANSFER]->(b:Account)-[r2:TRANSFER]->(c:Account)-[r3:TRANSFER]->(d:Account)-[r4:TRANSFER]->(a)
  WHERE b <> d AND r1.timestamp <= r2.timestamp AND r2.timestamp <= r3.timestamp AND r3.timestamp <= r4.timestamp
  RETURN [r1.txId, r2.txId, r3.txId, r4.txId] AS txs, [a.accountId, b.accountId, c.accountId, d.accountId] AS accounts,
         duration.inSeconds(r1.timestamp, r4.timestamp).minutes AS minutes
}
WITH txs, accounts, minutes WHERE minutes <= 30
RETURN txs AS Transactions, accounts AS Accounts, minutes AS Minutes
ORDER BY Minutes, Transactions;
// Expected 3 rows: T001-T003 (10 min), T021-T023 (10 min), T007-T010 (30 min)
