// =====================================================================
// 08 - Evaluation: how many accounts each sign covers, and a weight test
// =====================================================================

MATCH (a:Account)
WITH a,
     CASE WHEN EXISTS { (a)-[:PARTICIPATES_IN]->(p:FraudPattern) WHERE p.patternLength IN [3, 4] } THEN 1 ELSE 0 END AS c,
     CASE WHEN EXISTS { (a)-[:TRANSFER]->(:Account)-[:TRANSFER]->(a) } THEN 1 ELSE 0 END AS b,
     CASE WHEN EXISTS { (a)-[t:TRANSFER]-(:Account) WHERE t.amount >= 5000 } THEN 1 ELSE 0 END AS h
CALL { WITH a
  OPTIONAL MATCH (x:Account)-[t:TRANSFER]->(y:Account)
  WHERE x = a OR y = a
  WITH x, y, count(t) AS n
  RETURN CASE WHEN sum(CASE WHEN n >= 2 THEN 1 ELSE 0 END) > 0 THEN 1 ELSE 0 END AS r }
WITH c, r, b, h, 3 * c + r + b + h AS s3, 2 * c + r + b + h AS s2
RETURN count(*) AS Accounts, sum(c) AS C, sum(r) AS R, sum(b) AS B, sum(h) AS H,
       sum(CASE WHEN s3 >= 4 THEN 1 ELSE 0 END) AS High_Weight3,
       sum(CASE WHEN s3 IN [2, 3] THEN 1 ELSE 0 END) AS Medium_Weight3,
       sum(CASE WHEN s2 >= 4 THEN 1 ELSE 0 END) AS High_Weight2,
       sum(CASE WHEN s2 IN [2, 3] THEN 1 ELSE 0 END) AS Medium_Weight2;
// Expected: 10 | 10 | 5 | 2 | 4 | 7 | 3 | 3 | 7
// Meaning: every account is in a loop, so C alone cannot separate accounts.
// Changing C's weight from 3 to 2 changes the High count (7 -> 3) but not the order.
