// =====================================================================
// 07 - Suspicion score:  S(a) = 3*C + R + B + H
//   C = in a 3- or 4-account loop      R = repeated transfer
//   B = two-way transfer               H = transfer of 5,000 or more
//   Bands: 0-1 Low, 2-3 Medium, 4-6 High
// =====================================================================

// Ranking with reasons
MATCH (a:Account)
CALL { WITH a
  RETURN EXISTS { (a)-[:PARTICIPATES_IN]->(p:FraudPattern) WHERE p.patternLength IN [3, 4] } AS C }
CALL { WITH a
  OPTIONAL MATCH (x:Account)-[t:TRANSFER]->(y:Account)
  WHERE x = a OR y = a
  WITH x, y, count(t) AS n
  RETURN sum(CASE WHEN n >= 2 THEN 1 ELSE 0 END) > 0 AS R }
CALL { WITH a
  RETURN EXISTS { (a)-[:TRANSFER]->(:Account)-[:TRANSFER]->(a) } AS B }
CALL { WITH a
  RETURN EXISTS { (a)-[t:TRANSFER]-(:Account) WHERE t.amount >= 5000 } AS H }
WITH a, C, R, B, H,
     3 * (CASE WHEN C THEN 1 ELSE 0 END) + (CASE WHEN R THEN 1 ELSE 0 END)
       + (CASE WHEN B THEN 1 ELSE 0 END) + (CASE WHEN H THEN 1 ELSE 0 END) AS score
RETURN a.accountId AS Account_ID, score AS Score,
       CASE WHEN score >= 4 THEN 'High' WHEN score >= 2 THEN 'Medium' ELSE 'Low' END AS Risk_Level,
       CASE WHEN C THEN 'Circular participation (+3)' END AS Circular_Reason,
       CASE WHEN R THEN 'Repeated transfers (+1)' END AS Repeated_Reason,
       CASE WHEN B THEN 'Bidirectional transfers (+1)' END AS Bidirectional_Reason,
       CASE WHEN H THEN 'High-value activity >= 5000 (+1)' END AS High_Value_Reason
ORDER BY Score DESC, Account_ID;
// Expected: A101 6 | A102, A104 5 | A103, A105, A109, A110 4 | A106, A107, A108 3

// Save warning flags on each account (kept in sync with the graph)
MATCH (a:Account)
WITH a,
     EXISTS { (a)-[:PARTICIPATES_IN]->(:FraudPattern {patternLength: 3}) } AS in3,
     EXISTS { (a)-[:PARTICIPATES_IN]->(:FraudPattern {patternLength: 4}) } AS in4
CALL { WITH a
  OPTIONAL MATCH (x:Account)-[t:TRANSFER]->(y:Account)
  WHERE x = a OR y = a
  WITH x, y, count(t) AS n
  RETURN sum(CASE WHEN n >= 2 THEN 1 ELSE 0 END) > 0 AS repeated }
SET a.suspiciousCycle = in3 OR in4,
    a.cycleType = CASE WHEN in3 AND in4 THEN '3-account and 4-account circular transfer'
                       WHEN in3 THEN '3-account circular transfer'
                       WHEN in4 THEN '4-account circular transfer' END,
    a.repeatedTransactionFlag = repeated
RETURN a.accountId AS Account, a.suspiciousCycle AS Suspicious_Cycle,
       a.cycleType AS Cycle_Type, a.repeatedTransactionFlag AS Repeated_Flag
ORDER BY Account;

// How many loops each account is in
MATCH (a:Account)
RETURN a.accountId AS Account, COUNT { (a)-[:PARTICIPATES_IN]->(:FraudPattern) } AS Patterns
ORDER BY Patterns DESC, Account;
// Expected: A101 12, A102 9, A104 9, A108 9, A109 8, A107 6, A105 5, A103 2, A110 2, A106 1
