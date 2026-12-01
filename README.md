# Graph Database for Financial Fraud Detection Using Neo4j

**Bachelor's Thesis Project:** Graph Database for Financial Fraud Detection Using Neo4j

**Student:** V. Guru Sri Charan (23CS02012)

**Department:** Computer Science and Engineering, SECS, IIT Bhubaneswar

**Supervisor:** Dr. Padmalochan Bera

[![Poster preview](poster/poster_preview.png)](poster/Guru%20Sri%20Charan%20BTP%20Poster.pdf)

**Full poster (PDF):** [Guru Sri Charan BTP Poster.pdf](poster/Guru%20Sri%20Charan%20BTP%20Poster.pdf)

---

## What this project does

Fraudsters often hide money by passing it through several accounts in a **loop** (A → B → C → A).
Each transfer looks normal on its own, so checking transactions one by one misses the pattern.

In this project we store accounts and transfers as a **graph in Neo4j** and use **Cypher queries** to:

1. Find four warning signs: high-value transfers, repeated transfers, two-way transfers and money loops.
2. Save every money loop as a `FraudPattern` node linked to its accounts.
3. Add new transactions to the same graph and find new loops without rebuilding anything.
4. Give each account a simple **suspicion score** with clear reasons.

> This is a rule-based ranking to help an investigator decide which accounts to check first. It is **not proof of fraud**.

## Dataset

A small **synthetic** dataset made for testing (not real bank data): [`data/transactions_25.csv`](data/transactions_25.csv)

| | |
|---|---|
| Accounts | 10 (A101 to A110) |
| Original transfers | 20 (T001 to T020) |
| New batch added later | 5 (T021 to T025) |
| Total amount | 62,200 (dataset units) |

## Graph model

```
(:Account {accountId})  -[:TRANSFER {txId, amount, timestamp}]->  (:Account)
(:Account)  -[:PARTICIPATES_IN]->  (:FraudPattern {patternId, patternType, patternLength,
                                                    accountIds, transactionIds, totalAmount})
```

## Suspicion score

```
S(a) = 3·C + R + B + H
```

| Sign | Meaning |
|---|---|
| C | account is in a 3- or 4-account money loop (weight 3, our choice; not yet tested on labeled data) |
| R | same sender pays the same receiver 2 or more times |
| B | money goes both ways between two accounts |
| H | account sends or receives a transfer of 5,000 or more |

Bands: **0–1 Low · 2–3 Medium · 4–6 High**

**Fast loop:** a loop whose transfers happen in time order and finish within 30 minutes.

```
t1 < t2 < ... < tk   and   tk - t1 <= 30 min
```

**Community score (Louvain check):**

```
Score = (Internal% + Density + Activity + Involvement) / 4
```

## Key results

- **17 money loops** found and stored (5 three-account, 12 four-account).
- Three new transfers (T021–T023) closed a loop **A101 → A104 → A107 → A101** in **10 minutes**, moving 3,500 around the loop.
- Besides this loop, a full re-scan found **9 more loops**, each mixing old and new transfers (7 loops before the new batch, 17 after).
- Only **3 of 17 loops** happen in time order within 30 minutes: T001–T003, T021–T023 and T007–T010.
- **A101** is ranked first (score 6). It shows all four warning signs and is in 12 of the 17 loops.
- **Louvain** community detection found the group **A101, A104 and A107**, which got the highest community score (72.47) and contains A101.
- **Limitation:** all 10 accounts are in at least one loop, so the loop sign alone cannot separate them.

| Account | C | R | B | H | Score | Level |
|---|---|---|---|---|---|---|
| A101 | 1 | 1 | 1 | 1 | 6 | High |
| A102 | 1 | 1 | 0 | 1 | 5 | High |
| A104 | 1 | 1 | 1 | 0 | 5 | High |
| A103, A105 | 1 | 0 | 0 | 1 | 4 | High |
| A109, A110 | 1 | 1 | 0 | 0 | 4 | High |
| A106, A107, A108 | 1 | 0 | 0 | 0 | 3 | Medium |

## How to run

**Needs:** Neo4j Desktop (we used version 2.3.1) with the **Graph Data Science (GDS)** plugin installed (only needed for step 06).

Open a new database and run the files in [`queries/`](queries/) in order. Run one statement at a time.
Each file has the expected result written in a comment, so you can check your output.

| File | What it does |
|---|---|
| `01_create_graph.cypher` | Uniqueness rules + the original 20 transfers |
| `02_add_new_batch.cypher` | Adds the new batch T021–T025 |
| `03_data_checks.cypher` | Counts, missing values, constraints, data types |
| `04_transaction_patterns.cypher` | High-value, money in/out, repeated and two-way transfers |
| `05_find_and_store_loops.cypher` | Finds all loops, stores them as FraudPattern nodes, checks them, finds fast loops |
| `06_communities_louvain.cypher` | Louvain communities and community suspicion scores |
| `07_suspicion_score.cypher` | Account ranking with reasons, warning flags, loops per account |
| `08_evaluation.cypher` | How many accounts each sign covers, and a weight test |

## Screenshots (real Neo4j output)

| | |
|---|---|
| Full graph, all 25 transfers | [`screenshots/01_full_graph_25_transfers.png`](screenshots/01_full_graph_25_transfers.png) |
| New batch in the graph | [`screenshots/02_new_batch_graph_view.png`](screenshots/02_new_batch_graph_view.png) |
| All 17 loops stored | [`screenshots/03_all_17_loops_stored.png`](screenshots/03_all_17_loops_stored.png) |
| Fast loops (within 30 minutes) | [`screenshots/04_fast_loops_within_30_minutes.png`](screenshots/04_fast_loops_within_30_minutes.png) |
| Louvain communities | [`screenshots/05_louvain_communities.png`](screenshots/05_louvain_communities.png) |
| Community scores | [`screenshots/06_community_scores.png`](screenshots/06_community_scores.png) |
| Suspicion ranking with reasons | [`screenshots/07_suspicion_ranking_with_reasons.png`](screenshots/07_suspicion_ranking_with_reasons.png) |
| Evaluation | [`screenshots/08_evaluation_coverage_and_weights.png`](screenshots/08_evaluation_coverage_and_weights.png) |

## Next phase

- Test on a bigger dataset with known fraud labels (PaySim or IBM AML).
- Measure precision, recall, F1-score and AUC.
- Use the number of loops per account (1 to 12) and time limits instead of yes/no signs.
- Compare the results with a machine learning method.

## References

1. Khodabandehlou, S. & Hashemi Golpayegani, A. (2024). FiFrauD: Unsupervised Financial Fraud Detection in Dynamic Graph Streams. *ACM TKDD*, 18(5), 111. doi:10.1145/3641857
2. Li, R., Liu, Z., Ma, Y., Yang, D. & Sun, S. (2023). Internet Financial Fraud Detection Based on Graph Learning. *IEEE Transactions on Computational Social Systems*, 10(3), 1394–1401. doi:10.1109/TCSS.2022.3189368
3. Neo4j, Inc. Cypher Manual and Graph Data Science Library documentation.
