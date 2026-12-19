# Operations research in BuildWise

All algorithms live in one file with no extra dependencies: `buildwise_agents_split/agents_split/_shared/bw_or.py`.
Each agent calls it and adds new keys to its result. **No existing key changed**, and if an OR step fails the agent still
returns its normal answer (the error is reported inside the new key).

> **ملخص بالعربي:** أضفنا بحوث العمليات في كل agent. الـ Planning بيحسب المسار الحرج وبيعمل محاكاة مخاطر الجدول وبيلاقي أرخص طريقة لتقصير المدة. الـ Workforce بيوزّع العمال ويقلل الذروة. الـ Material بيختار أرخص موردين بشرط وقت التوريد. الـ Investment بيحاكي العائد وبيختار أفضل عقارات في ميزانية معينة. الـ Budget بيحسب ثقة الميزانية والـ contingency المناسب. كل الأرقام assumptions واضحة في الـ output.

| Agent | New key | Method | Optional inputs (payload) |
|---|---|---|---|
| Planning | `operations_research` | CPM (critical path, slack), Monte Carlo schedule risk (P50/P80/P90, criticality index), time-cost trade-off (crashing) | `target_months` |
| Workforce | `crew_plan` | Crew size per activity from the CPM network + resource levelling inside free slack | none (uses the Planning result) |
| Material | `procurement_optimization` | Cost vs delivery-time Pareto frontier, deadline / rating constraints, supplier consolidation | `max_delivery_days`, `min_reliability`, `max_suppliers` |
| Investment | `roi_simulation`, `portfolio_optimization` | Monte Carlo ROI (P10/P50/P90, chance of loss, break-even price); exact 0/1 knapsack for choosing properties | `portfolio_budget_egp`, `portfolio_governorate` |
| Budget | `cost_risk` | Monte Carlo on labour and materials: confidence of the current budget, contingency for 80% / 90% confidence | none |
| Risk | `quantified_risk` | Passes the schedule and cost simulations on as evidence | none |

The dashboard shows them in the **Operations research** section of the project report; the optional constraints are in
the "Optimization" box of the project form.

## How each method works

**CPM.** Forward and backward pass over the activity network. Planning splits the 3 phases into 7 activities (structure in two
halves, finishing in four trades) so masonry and MEP can start after the lower floors. This overlap is an assumption listed in the
output (`assumptions`); `sequential_days` keeps the old sum of phases.

**Schedule risk.** Every duration is triangular (0.95x, 1x, pessimistic x). The pessimistic ratio comes from the historical delay factor
(`max(1.15, 1 + 3 x (factor - 1))`). `probability_meet_target` is the chance of finishing within the planned (overlapped) duration.
It is usually low, because a plan built on most-likely durations is met rarely: read P80 as the realistic date.

**Time-cost trade-off.** Greedy crashing: one day at a time from the cheapest critical activity (or the cheapest pair when two
critical paths run in parallel). Cost per crashed day = built m2 x 15 EGP (placeholder), up to 20% of an activity. Change both in
`A` of the planning agent.

**Resource levelling.** Non-critical activities are delayed only inside their *free* slack, so no successor moves and the end
date never changes.

**Procurement.** Materials are independent, so for every delivery cap the cheapest offer per material is exact. Raw quote prices of one
material differ ~4x (different specs), so offers are compared on the price index (quote / list price), like the existing
"cheapest supplier" rule, then converted to EGP with the material's market price. Quantity limits of single quotes are not checked.
With `max_suppliers`, small cases (<= 14 suppliers) are solved exactly, larger ones greedily.

**Portfolio.** Exact 0/1 knapsack (dynamic programming) over the 600 highest-yield properties that have both a price and a cash-flow
scenario. Value = 3-year net operating income. Costs are rounded up to a grid, so the budget is never exceeded. The result is compared
with the usual "best yield first" greedy choice (`gain_vs_greedy_egp`). The cash flows in the data are synthetic scenarios.

## Honest limits

* The uncertainty ranges (`OR_A`, `COST_RISK`, `schedule risk`) are assumptions, not fitted to your data. They are printed in every result.
* Simulations treat activities and cost blocks as independent. Real delays are correlated, so real spreads are wider.
* Nothing here changes the report's decision: OR results are extra evidence only.

Tests: `tests/test_operations_research.py` (algorithms, worked by hand) and `tests/test_or_agents.py` (agents).
