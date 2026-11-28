// =====================================================================
// 03 - Data checks (is the graph clean and complete?)
// =====================================================================

// Node counts
MATCH (n)
RETURN labels(n) AS Label, count(*) AS Count
ORDER BY Count DESC;
// Expected: Account 10 (and FraudPattern 17 after running 05)

// Relationship counts
MATCH ()-[r]->()
RETURN type(r) AS Type, count(*) AS Count
ORDER BY Type;
// Expected: TRANSFER 25 (and PARTICIPATES_IN 63 after running 05)

// Transfer statistics
MATCH ()-[t:TRANSFER]->()
RETURN count(t) AS Transfers,
       count(DISTINCT t.txId) AS Unique_TxIDs,
       sum(t.amount) AS Total_Amount,
       round(avg(t.amount), 2) AS Average,
       max(t.amount) AS Max,
       min(t.amount) AS Min,
       count(CASE WHEN t.txId IS NULL OR t.amount IS NULL OR t.timestamp IS NULL THEN 1 END) AS Missing_Values;
// Expected: 25 | 25 | 62200 | 2488.0 | 10000 | 200 | 0

// Every account is real and connected
MATCH (a:Account)
RETURN count(a) AS Accounts,
       count(DISTINCT a.accountId) AS Unique_IDs,
       count(CASE WHEN NOT EXISTS { (a)-[:TRANSFER]-() } THEN 1 END) AS Accounts_Without_Transfers;
// Expected: 10 | 10 | 0

// Constraints and indexes
SHOW CONSTRAINTS YIELD name, type, labelsOrTypes, properties
RETURN name, type, labelsOrTypes, properties;
// Expected: account_id_unique, fraud_pattern_id_unique, transfer_txid_unique

SHOW INDEXES YIELD name, type, state
RETURN name, type, state;
// Expected: all ONLINE

// No bad values
MATCH (a:Account)-[t:TRANSFER]->(b:Account)
RETURN count(CASE WHEN a = b THEN 1 END) AS Self_Transfers,
       count(CASE WHEN t.amount <= 0 THEN 1 END) AS Zero_Or_Negative_Amounts,
       collect(DISTINCT valueType(t.amount)) AS Amount_Types,
       collect(DISTINCT valueType(t.timestamp)) AS Timestamp_Types;
// Expected: 0 | 0 | ["INTEGER NOT NULL"] | ["ZONED DATETIME NOT NULL"]
