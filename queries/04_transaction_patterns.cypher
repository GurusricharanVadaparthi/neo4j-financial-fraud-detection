// =====================================================================
// 04 - Simple warning signs in the transactions
// =====================================================================

// High-value transfers (5,000 or more)
MATCH (a:Account)-[t:TRANSFER]->(b:Account)
WHERE t.amount >= 5000
RETURN t.txId AS TxID, a.accountId AS Sender, b.accountId AS Receiver, t.amount AS Amount
ORDER BY TxID;
// Expected 5 rows: T001, T002, T003, T006, T012

// Money in, money out and net flow per account
MATCH (a:Account)
OPTIONAL MATCH (a)-[o:TRANSFER]->()
WITH a, count(o) AS sent, sum(o.amount) AS amtSent
OPTIONAL MATCH ()-[i:TRANSFER]->(a)
WITH a, sent, amtSent, count(i) AS received, sum(i.amount) AS amtReceived
RETURN a.accountId AS Account, sent AS Sent, received AS Received,
       amtSent AS Amount_Sent, amtReceived AS Amount_Received,
       amtReceived - amtSent AS Net_Flow
ORDER BY Account;
// Expected: A101 sends 8,550 more than it receives (largest outflow)

// Repeated transfers (same sender -> same receiver, 2 or more times)
MATCH (a:Account)-[t:TRANSFER]->(b:Account)
WITH a, b, collect(t.txId) AS txs
WHERE size(txs) >= 2
RETURN a.accountId AS Sender, b.accountId AS Receiver, txs AS Transactions
ORDER BY Sender, Receiver;
// Expected: A101->A102 (T001, T006), A101->A104 (T020, T021), A109->A110 (T009, T025)

// Two-way transfers (money goes both ways)
MATCH (a:Account)-[:TRANSFER]->(b:Account)-[:TRANSFER]->(a)
WHERE a.accountId < b.accountId
RETURN DISTINCT a.accountId AS Account_1, b.accountId AS Account_2;
// Expected: A101 <-> A104
