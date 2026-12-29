# CCUA Credit Risk Pipeline: Governance Audit

A data governance audit of my capstone project, a predictive credit risk framework built for the Canadian Credit Union Association (CCUA) by Humber BIA Group 4. The [original capstone](https://github.com/faisalkhan-7/Capstone---Predictive-Credit-Risk-Analytics) covered 2.26M Lending Club loan records, a scikit-learn default model, a SQLite database and a 10-sprint Power BI suite.

After the capstone was delivered, I went back through its code and documentation as a governance reviewer: tracing lineage, checking that metrics are defined consistently, classifying sensitive fields and proposing controls.

> **Scope note:** this audit is based on the code and documentation in the capstone repo. The underlying data files and database were not available, so the quality checks are written and tested on a mock schema but not run on the real data. The glossary and lineage files are validated against the DataHub library and load into DataHub with the included recipes.

## Key findings

| ID | Finding | Severity |
| --- | --- | --- |
| F1 | "Default" is defined three different ways across sprints. One "default rate" is actually a model-score proxy. | High |
| F2 | The headline 40.68% default rate doesn't match the deck's own 4:1 paid-to-default ratio (about 20%). | High |
| F3 | Risk-tier cutoffs in the final deck differ from the decision code, so some applicants get a different decision than documented. | High |
| F8 | Underwriting decisions are overwritten on every run, so no decision history exists. | High |
| F7 | Dim_Branch has no documented source, and its region and province fields are fair-lending proxies. | Medium |

All nine findings, with evidence and recommendations: [findings/audit_findings.md](findings/audit_findings.md)

## Lineage

Traced from the pipeline code. Dashed lines are inferred from the final deck because the code that produced them is not in the repo.

```mermaid
flowchart LR
    RAW[raw_loan_data.csv] --> DIM[Dim_Loan_Account]
    RAW -.-> CLEAN[cleaned_loan_data.csv]
    CLEAN -.-> RISK[Fact_Risk_Score]
    BR[Dim_Branch<br/>source unknown] --> S8
    CLEAN --> S45[Sprint 4 and 5<br/>summary CSVs]
    DIM --> S6[Sprint 6<br/>Underwriting decisions]
    RISK --> S6
    DIM --> S7[Sprint 7<br/>Portfolio KPIs and exposure]
    RISK --> S7
    DIM --> S8[Sprint 8<br/>Regional risk]
    RISK --> S8
    DIM --> S9[Sprint 9<br/>Borrower demographics]
    RISK --> S9
    S45 --> PBI[Power BI<br/>10-sprint suite]
    S6 --> PBI
    S7 --> PBI
    S8 --> PBI
    S9 --> PBI
```

Table-level and column-level lineage in DataHub format: [lineage/lineage.dhub.yaml](lineage/lineage.dhub.yaml)

## What's in this repo

| Folder | Contents |
| --- | --- |
| `findings/` | Nine audit findings with evidence, impact and recommendations |
| `glossary/` | Business glossary (16 terms) in DataHub format, with certified definitions that resolve the conflicts |
| `lineage/` | Table and column lineage in DataHub format (18 datasets) |
| `classification/` | Every column in the pipeline tagged Internal, Confidential, Confidential decision or Proxy risk, with fair-lending notes |
| `quality/` | 12 SQL quality checks for SQLite: keys, referential integrity, score validity, tier and decision consistency, reconciliation |
| `policy/` | One-page governance policy: definitions, access by role, proxy fields, quality gates, decision history, model monitoring |

## Loading into DataHub

With a local DataHub running (`datahub docker quickstart`):

```bash
datahub ingest -c glossary/recipe.dhub.yaml
datahub ingest -c lineage/recipe.dhub.yaml
```

## Running the quality checks

When the database is available:

```bash
sqlite3 CCUA_Analytics.db < quality/quality_checks.sql
```

Each check returns its ID, name and number of failing rows. Q7 will likely fail on the real data: any score from 0.35 to under 0.40, or exactly 0.70, gets a different decision in the Sprint 6 code than the deck documents (finding F3).

## Credits

The capstone was built by Humber BIA Group 4: Aakarshan Gupta, Darren Fernandes, Mohammed Faisal Khan, Alin Inayat Maknojia, Omar Mansour and Tousif Ibrahim Patel. This governance audit is my own follow-up work on that project.
