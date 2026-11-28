// =====================================================================
// 06 - Communities with Louvain (needs the Graph Data Science plugin)
// =====================================================================

// Remove an old in-memory graph if it exists
CALL gds.graph.drop('btpFraudCommunities', false) YIELD graphName
RETURN graphName;

// Prepare the graph for Louvain (transfers treated as two-way links)
CALL gds.graph.project('btpFraudCommunities', 'Account',
  {TRANSFER: {orientation: 'UNDIRECTED'}})
YIELD graphName, nodeCount, relationshipCount
RETURN graphName, nodeCount, relationshipCount;
// Expected: 10 nodes | 50 relationships

// Which accounts are in each community
CALL gds.louvain.stream('btpFraudCommunities')
YIELD nodeId, communityId
RETURN communityId AS Community,
       collect(gds.util.asNode(nodeId).accountId) AS Accounts
ORDER BY Community;
// Expected 3 groups: [A101, A104, A107] | [A102, A103, A105, A106, A108] | [A109, A110]
// (community numbers can change between runs; the groups should not)

// Community suspicion score = average of 4 parts (all calculated, nothing typed in):
//   Internal %   : share of the community's transfers that stay inside it
//   Density      : share of possible account-to-account links that exist
//   Activity     : community transfers compared with the busiest community
//   Involvement  : share of the community's accounts that are in a loop
CALL gds.louvain.stream('btpFraudCommunities')
YIELD nodeId, communityId
WITH communityId, collect(gds.util.asNode(nodeId)) AS members
WITH communityId, members, size(members) AS n
OPTIONAL MATCH (x:Account)-[t:TRANSFER]->(y:Account)
WHERE x IN members OR y IN members
WITH communityId, members, n,
     count(t) AS touching,
     sum(CASE WHEN x IN members AND y IN members THEN 1 ELSE 0 END) AS internal,
     size(collect(DISTINCT CASE WHEN x IN members AND y IN members
                  THEN [x.accountId, y.accountId] END)) AS internalPairs
CALL {
  WITH members
  UNWIND members AS m
  WITH m, EXISTS { (m)-[:PARTICIPATES_IN]->(:FraudPattern) } AS inPattern
  RETURN 100.0 * sum(CASE WHEN inPattern THEN 1 ELSE 0 END) / count(m) AS involvement
}
WITH collect({c: communityId, n: n, touching: touching, internal: internal,
              pairs: internalPairs, inv: involvement}) AS rows
WITH rows, reduce(mx = 0, r IN rows |
     CASE WHEN r.touching > mx THEN r.touching ELSE mx END) AS maxT
UNWIND rows AS r
WITH r,
  CASE WHEN r.touching > 0 THEN round(100.0 * r.internal / r.touching, 2) ELSE 0 END AS internalPct,
  CASE WHEN r.n > 1 THEN round(100.0 * r.pairs / (r.n * (r.n - 1)), 2) ELSE 0 END AS density,
  CASE WHEN maxT > 0 THEN round(100.0 * r.touching / maxT, 2) ELSE 0 END AS activity,
  round(r.inv, 2) AS involvement
RETURN r.c AS Community, r.n AS Accounts, r.touching AS Transfers,
       r.internal AS Internal_Transfers, internalPct AS Internal_Percent,
       density AS Density, activity AS Activity, involvement AS Involvement,
       round((internalPct + density + activity + involvement) / 4, 2) AS Suspiciousness_Score
ORDER BY Suspiciousness_Score DESC;
// Expected: 72.47 (A101, A104, A107) | 66.88 | 55.58
