# New England Banking Market Opportunity Analyzer

## Project Overview

Developed as an independent API data lab for BAIM 640 — Business Analytics with R at Western New England University. This project integrates demographic and banking data to evaluate banking accessibility and identify potential market opportunities across 68 geographic areas in the six New England states.

## Business Objectives

- Evaluate banking office availability relative to population.
- Examine relationships between household income, home values and banking office counts.
- Compare predictive models and identify geographic areas for further market research.
- Enable natural-language questions through AI-generated SQL queries.

## Technologies and Data Sources

- R (developed using R 4.1.3), SQL, `httr`, `jsonlite`, `sqldf`
- [U.S. Census Bureau — 2024 ACS 5-Year API](https://www.census.gov/data/developers/data-sets/acs-5year.html)
- [FDIC — 2026 Summary of Deposits API](https://banks.data.fdic.gov/docs/)
- [OpenAI API](https://platform.openai.com/docs/api-reference)
- CSV exports for Tableau analysis

## Analytical Methodology

1. Retrieve, clean and validate Census and FDIC data.
2. Reconcile Connecticut planning region identifiers and join datasets using FIPS codes.
3. Calculate banking offices per 10,000 residents.
4. Perform simple and multiple linear regression.
5. Compare population-only and three-variable models using an 80/20 train-test split, five-fold cross-validation, MAE and RMSE.
6. Rank geographic areas by the difference between population-based expected and observed branch counts.
7. Visualize branch density and market gaps, and support natural-language SQL queries with basic query screening.

## Getting Started

Install the required R packages:

```r
install.packages(c("httr", "jsonlite", "sqldf"))
```

Create a private `.env` file in the project directory using your own authorized credentials:

```dotenv
CENSUS_API_KEY=YOUR_CENSUS_API_KEY
OPENAI_API_KEY=YOUR_OPENAI_API_KEY
OPENAI_MODEL=gpt-5.4-mini
```

Use a model available to your API account. Never commit the `.env` file or actual credentials. Internet access is required and OpenAI API usage may incur charges.

Open the R script in RGUI or RStudio, set the working directory to the project folder, and run the script from the beginning in an interactive R session. Enter questions when prompted and type `quit` to exit.

## Example Questions

- Which five geographic areas have the highest median household income?
- Which ten areas have the fewest banking offices per 10,000 residents?
- Which areas have the largest positive population-based branch gaps?

## Generated Outputs

- `census_new_england.csv`
- `fdic_new_england.csv`
- `Banking_Market_Opportunities.csv`
- Regression summaries, model evaluation metrics and R visualizations

## Limitations

The analysis combines 2024 ACS estimates with 2026 FDIC data. Branch gaps are exploratory statistical indicators, not proof of unmet demand or profitable expansion opportunities. Additional research into competition, customer behavior, digital banking and operating costs would be necessary before making expansion decisions. Live API responses and model availability may change. The SQL screening is a basic safeguard, not a comprehensive security boundary.

## Academic Context

Western New England University | BAIM 640 — Business Analytics with R | Fall 2026
