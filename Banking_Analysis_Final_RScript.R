# ============================================================
# NEW ENGLAND BANKING MARKET OPPORTUNITY ANALYZER
# BAIM 640 - Independent API Data Lab | R 4.1.3
# ============================================================
# Public data sources:
# 1. U.S. Census Bureau - 2024 ACS 5-Year API
#    Documentation: https://www.census.gov/data/developers/data-sets/acs-5year.html
#    Endpoint: https://api.census.gov/data/2024/acs/acs5
# 2. FDIC - Summary of Deposits API (2026)
#    Documentation: https://banks.data.fdic.gov/docs/
#    Endpoint: https://api.fdic.gov/banks/sod
# 3. OpenAI API
# https://platform.openai.com/docs/api-reference


# PROJECT DESCRIPTION:
# This program combines Census demographic data
# with FDIC banking data for six New England states.
# It analyzes banking offices, population, income,
# and potential banking market opportunities.
# OpenAI converts user questions into SQL queries.

# INSTRUCTIONS:
# 1. Open the script in RGUI.
# 2. Set the correct working directory.
# 3. Install sqldf, httr, and jsonlite if needed.
# 4. Ensure Census and OpenAI API keys are in .env.
# 5. Run the script from the beginning.
# 6. Enter banking questions when prompted.
# 7. View the generated SQL and results.
# 8. Type "quit" to exit.

# NOTE:
# Internet access is required.
# Keep API keys private.

# ============================================
# SECTION 1: PROJECT SETUP
# ============================================


if (!file.exists(".env")) {
  stop("Missing .env file in the project folder.")
}
readRenviron(".env")

census_key = Sys.getenv("CENSUS_API_KEY", unset = "")
openai_key = Sys.getenv("OPENAI_API_KEY", unset = "")
openai_model = Sys.getenv("OPENAI_MODEL", unset = "gpt-5.4-mini")

if (!nzchar(census_key)) stop("Census API key was not found.")
if (!nzchar(openai_key)) stop("OpenAI API key was not found.")

library(httr)
library(jsonlite)
library(sqldf)
cat("Project setup complete.\n")

# ============================================
# SECTION 2: CENSUS API CONNECTION
# ============================================

# Census API URL
url = paste0(
  "https://api.census.gov/data/2024/acs/acs5?",
  "get=NAME,B01003_001E,B19013_001E,B25077_001E",
  "&for=county:*",
  "&in=state:09,23,25,33,44,50",
  "&key=", census_key
)

# Request Census data
census_data = tryCatch(
  readLines(url, warn = FALSE),
  error = function(e) {
    stop("Census API request failed: ", e$message)
  }
)

# Confirm data was returned
if (length(census_data) == 0) {
  stop("Census API returned no data.")
}

cat("Census API data retrieved successfully.\n")


# ============================================
# SECTION 3: FORMAT CENSUS DATA
# ============================================

# Combine JSON response into one string
census_text = paste(census_data, collapse = "")

# Confirm response begins with a JSON array
if (!grepl("^\\s*\\[", census_text)) {
  stop("Unexpected Census API response.")
}

# Convert JSON rows into separate lines
census_text = gsub("\\],\\s*\\[", "\n", census_text)

# Remove JSON brackets
# This also prevents the Windsor, Vermont issue
census_text = gsub("\\[|\\]", "", census_text)

# Create data frame
census_df = read.csv(
  text = census_text,
  header = TRUE,
  stringsAsFactors = FALSE,
  colClasses = "character"
)

# Confirm expected columns
if (ncol(census_df) != 6) {
  stop("Unexpected Census data format.")
}

# Rename columns
colnames(census_df) = c(
  "County",
  "Population",
  "Median_Income",
  "Median_Home_Value",
  "State_Code",
  "County_Code"
)

# Convert demographic values to numeric
census_df$Population = as.numeric(census_df$Population)
census_df$Median_Income = as.numeric(census_df$Median_Income)
census_df$Median_Home_Value = as.numeric(census_df$Median_Home_Value)

# Display first 10 rows
print(head(census_df, 10), row.names = FALSE)

# Validate Census data
cat("\nNumber of Census geographic areas:\n")
print(nrow(census_df))

cat("\nCensus states:\n")
print(unique(census_df$State_Code))

cat("\nMissing Census values:\n")
print(colSums(is.na(census_df)))

# Confirm expected geographic coverage
if (nrow(census_df) != 68) {
  stop("Census geographic area count is not 68.")
}

# Confirm all six state codes are present
if (!setequal(
  unique(census_df$State_Code),
  c("09", "23", "25", "33", "44", "50")
)) {
  stop("Census state coverage is incomplete.")
}

# Check for missing data
if (anyNA(census_df)) {
  stop("Census data contains missing values.")
}

cat("\nCensus data formatted and validated.\n")


# ============================================
# SECTION 4: FDIC API CONNECTION
# ============================================

# FDIC Summary of Deposits API URL
fdic_url = paste0(
  "https://api.fdic.gov/banks/sod?",
  "filters=YEAR:2026%20AND%20",
  "(STALPBR:CT%20OR%20STALPBR:ME%20OR%20",
  "STALPBR:MA%20OR%20STALPBR:NH%20OR%20",
  "STALPBR:RI%20OR%20STALPBR:VT)",
  "&fields=NAMEBR,CNTYNAMB,DEPSUMBR,STALPBR,YEAR,",
  "STNUMBR,CNTYNUMB,CERT,BRNUM,CITYBR",
  "&limit=10000",
  "&format=csv"
)

# Request FDIC data
fdic_df = tryCatch(
  read.csv(fdic_url, stringsAsFactors = FALSE),
  error = function(e) {
    stop("FDIC API request failed: ", e$message)
  }
)

# Confirm data was returned
if (nrow(fdic_df) == 0) {
  stop("FDIC API returned no banking records.")
}

cat("\nFDIC API data retrieved successfully.\n")


# ============================================
# SECTION 5: VALIDATE BANKING DATA
# ============================================

# Number of banking records
cat("\nTotal FDIC banking records:\n")
print(nrow(fdic_df))

# Confirm all six states
cat("\nFDIC states:\n")
print(unique(fdic_df$STALPBR))

# Count banking offices by state
cat("\nBanking offices by state:\n")
print(table(fdic_df$STALPBR))

# Check missing values
cat("\nMissing FDIC values:\n")
print(colSums(is.na(fdic_df)))

# Review data structure
str(fdic_df)

# Confirm expected columns exist
required_columns = c(
  "ID", "NAMEBR", "CNTYNAMB", "CNTYNUMB",
  "STALPBR", "STNUMBR", "DEPSUMBR",
  "YEAR", "BRNUM", "CERT", "CITYBR"
)

if (!all(required_columns %in% names(fdic_df))) {
  stop("FDIC data is missing required columns.")
}

# Confirm all six states
if (!setequal(
  unique(fdic_df$STALPBR),
  c("CT", "ME", "MA", "NH", "RI", "VT")
)) {
  stop("FDIC state coverage is incomplete.")
}

# Confirm no missing values
if (anyNA(fdic_df)) {
  stop("FDIC data contains missing values.")
}

# Check for duplicate banking record IDs
if (anyDuplicated(fdic_df$ID) > 0) {
  stop("Duplicate FDIC banking record IDs found.")
}

cat("\nFDIC banking data validated.\n")


# ============================================
# SECTION 6: CORRECT CONNECTICUT GEOGRAPHY
# ============================================

# Connecticut uses nine planning regions.
# Two FDIC records originally contained
# older county codes and required corrections.

# Confirm the two records exist
if (
  sum(fdic_df$ID == "2026_18198_4") != 1 ||
  sum(fdic_df$ID == "2026_34069_59") != 1
) {
  stop("Connecticut correction records were not found.")
}

# Correct Church Street Branch
fdic_df$CNTYNAMB[
  fdic_df$ID == "2026_18198_4"
] = "Naugatuck Valley"

fdic_df$CNTYNUMB[
  fdic_df$ID == "2026_18198_4"
] = 140

# Correct Cos Cob South Branch
fdic_df$CNTYNAMB[
  fdic_df$ID == "2026_34069_59"
] = "Western Connecticut"

fdic_df$CNTYNUMB[
  fdic_df$ID == "2026_34069_59"
] = 190

# Display Connecticut geographic names and codes
cat("\nConnecticut planning regions:\n")

print(
  unique(
    fdic_df[
      fdic_df$STALPBR == "CT",
      c("CNTYNAMB", "CNTYNUMB")
    ]
  )
)

# Confirm nine planning regions
ct_regions = length(
  unique(
    fdic_df$CNTYNUMB[
      fdic_df$STALPBR == "CT"
    ]
  )
)

if (ct_regions != 9) {
  stop("Connecticut planning region count is incorrect.")
}

cat("\nConnecticut geography corrected.\n")


# ============================================
# SECTION 7: CREATE GEOGRAPHIC FIPS IDENTIFIERS
# ============================================

# FIPS combines state and county codes.
# Example:
# Massachusetts = 25
# Hampden County = 013
# Combined FIPS = 25013

# Create Census geographic identifiers
census_df$FIPS = paste0(
  census_df$State_Code,
  census_df$County_Code
)

# Create FDIC geographic identifiers
fdic_df$FIPS = paste0(
  sprintf("%02d", fdic_df$STNUMBR),
  sprintf("%03d", fdic_df$CNTYNUMB)
)

# Confirm Census identifiers are unique
if (anyDuplicated(census_df$FIPS) > 0) {
  stop("Duplicate Census FIPS identifiers found.")
}

# Confirm five-digit FIPS codes
if (
  any(nchar(census_df$FIPS) != 5) ||
  any(nchar(fdic_df$FIPS) != 5)
) {
  stop("Invalid FIPS identifier length.")
}

cat("\nFIPS geographic identifiers created.\n")


# ============================================
# SECTION 8: VALIDATE CENSUS AND FDIC MATCHING
# ============================================

# FDIC geographic codes missing from Census
missing_fips = setdiff(
  unique(fdic_df$FIPS),
  unique(census_df$FIPS)
)

# Census geographic codes missing from FDIC
missing_census = setdiff(
  unique(census_df$FIPS),
  unique(fdic_df$FIPS)
)

# Display unmatched codes
cat("\nFDIC codes missing from Census:\n")
print(missing_fips)

cat("\nCensus codes missing from FDIC:\n")
print(missing_census)

# Confirm geographic coverage
cat("\nUnique Census geographic areas:\n")
print(length(unique(census_df$FIPS)))

cat("\nUnique FDIC geographic areas:\n")
print(length(unique(fdic_df$FIPS)))

# Stop if geographic codes do not match
if (
  length(missing_fips) > 0 ||
  length(missing_census) > 0
) {
  stop("Census and FDIC geographic codes do not match.")
}

# Confirm expected geographic coverage
if (
  length(unique(census_df$FIPS)) != 68 ||
  length(unique(fdic_df$FIPS)) != 68
) {
  stop("Unexpected number of geographic areas.")
}

cat("\nAll 68 geographic areas match successfully.\n")


# ============================================
# SECTION 9: SAVE VALIDATED DATASETS
# ============================================
write.csv(census_df, "census_new_england.csv", row.names = FALSE)
write.csv(fdic_df, "fdic_new_england.csv", row.names = FALSE)
cat("\nCensus CSV saved:", file.exists("census_new_england.csv"), "\n")
cat("FDIC CSV saved:", file.exists("fdic_new_england.csv"), "\n")

# ============================================
# SECTION 10: COUNT BANKING OFFICES BY COUNTY
# ============================================

# Count banking offices for each geographic area
branch_counts = aggregate(
  ID ~ FIPS,
  data = fdic_df,
  FUN = length
)

# Rename column
names(branch_counts)[2] = "Branch_Count"

# Display results
cat("\nBanking offices by geographic area:\n")
print(head(branch_counts, 10))

# Confirm number of geographic areas
cat("\nNumber of geographic areas:\n")
print(nrow(branch_counts))

# Confirm total banking offices
cat("\nTotal banking offices:\n")
print(sum(branch_counts$Branch_Count))


# ============================================
# SECTION 11: COMBINE CENSUS AND FDIC DATA
# ============================================

# Combine Census demographics with banking counts
banking_df = merge(
  census_df,
  branch_counts,
  by = "FIPS"
)

# Confirm number of geographic areas
cat("\nCombined geographic areas:\n")
print(nrow(banking_df))

# Calculate banking offices per 10,000 residents
banking_df$Branches_Per_10000 =
  banking_df$Branch_Count / banking_df$Population * 10000

# Display results
cat("\nCombined banking market data:\n")
print(head(banking_df, 10))

# Check for missing values
cat("\nMissing values:\n")
print(colSums(is.na(banking_df)))


# ============================================
# SECTION 12: TEST SQL CONNECTION
# ============================================
result = sqldf("
  SELECT County, Population, Median_Income,
         Branch_Count, Branches_Per_10000
  FROM banking_df
  ORDER BY Median_Income DESC
  LIMIT 10
")
cat("\nTop 10 geographic areas by median income:\n")
print(result)

# ============================================
# SECTION 13: BANKING DATA SCHEMA
# ============================================

# Display the available columns
names(banking_df)

# Identify numeric columns
sapply(banking_df, is.numeric)

# Display the structure
str(banking_df)

# ============================================
# SECTION 14: OPENAI SETUP CHECK
# ============================================
cat("OpenAI setup complete.\n")

# ============================================
# SECTION 15: NATURAL LANGUAGE TO SQL
# ============================================

question_to_sql = function(question) {

  # Get the banking data columns
  columns = names(banking_df)

  # Identify numeric columns
  numeric_columns = columns[
    sapply(banking_df, is.numeric)
  ]

  # Create instructions for OpenAI
  instructions = paste0(
    "You are an assistant that writes SQLite SQL queries.\n",
    "The table name is banking_df.\n",
    "Available columns: ",
    paste(columns, collapse = ", "), "\n",
    "Numeric columns: ",
    paste(numeric_columns, collapse = ", "), "\n",
    "Write only one SQLite SELECT query.\n",
    "Use only the banking_df table and its columns.\n",
    "Do not include explanations or markdown.\n",
    "Use LIMIT 10 unless the user requests otherwise."
  )

  # Send the question to OpenAI
  api_response = httr::POST(
    "https://api.openai.com/v1/chat/completions",
    httr::add_headers(
      Authorization = paste("Bearer", openai_key)
    ),
    httr::content_type_json(),
    body = list(
      model = openai_model,
      messages = list(
        list(role = "system", content = instructions),
        list(role = "user", content = question)
      )
    ),
    encode = "json",
    httr::timeout(45)
  )

  # Read the response
  raw_body = httr::content(
    api_response,
    as = "text",
    encoding = "UTF-8"
  )

  parsed = jsonlite::fromJSON(
    raw_body,
    simplifyVector = FALSE
  )

  # Check for API errors
  if (httr::http_error(api_response)) {
    stop("OpenAI API error: ", raw_body)
  }

  # Extract generated SQL
 sql = parsed$choices[[1]]$message$content
  # Remove possible markdown formatting
  sql = gsub("```sql|```", "", sql)
  sql = trimws(sql)

  return(sql)
}

# ============================================
# SECTION 16: SQL SAFETY CHECK
# ============================================

is_safe_select = function(sql) {

  # Remove extra spaces
  sql = trimws(sql)

  # Allow one optional semicolon at the end
  sql = sub(";[[:space:]]*$", "", sql)

  # Must begin with SELECT
  if (!grepl("^SELECT[[:space:]]", sql,
             ignore.case = TRUE)) {
    return(FALSE)
  }

  # Must use banking_df
  if (!grepl("\\bFROM[[:space:]]+banking_df\\b",
             sql, ignore.case = TRUE,
             perl = TRUE)) {
    return(FALSE)
  }

  # Block multiple statements and comments
  if (grepl(";|--|/\\*|\\*/", sql)) {
    return(FALSE)
  }

  # Block dangerous SQL commands
  if (grepl("\\b(INSERT|UPDATE|DELETE|DROP|ALTER|CREATE|REPLACE|ATTACH|DETACH|PRAGMA|VACUUM)\\b",
             sql, ignore.case = TRUE,
             perl = TRUE)) {
    return(FALSE)
  }

  return(TRUE)
}
# ============================================
# SECTION 18: BANKING BRANCH DENSITY
# ============================================

# Calculate banking offices per 10,000 residents
banking_df$Branches_Per_10000 =
  banking_df$Branch_Count / banking_df$Population * 10000

# Find the 10 areas with the lowest branch density
lowest_branches = banking_df[
  order(banking_df$Branches_Per_10000),
]

lowest_branches = head(lowest_branches, 10)

# Shorten geographic names
county_labels = sub(",.*", "", lowest_branches$County)

# Set chart margins
par(mar = c(5, 17, 4, 2))

# Create horizontal bar chart
barplot(
  rev(lowest_branches$Branches_Per_10000),
  names.arg = rev(county_labels),
  horiz = TRUE,
  las = 1,
  col = "steelblue",
  xlab = "Banking Offices per 10,000 Residents",
  main = "Lowest Banking Branch Density",
  cex.names = 0.7
)

# Reset margins
par(mar = c(5, 4, 4, 2))


# ============================================
# SECTION 19: INCOME VS BANKING BRANCH DENSITY
# ============================================

# Create scatterplot
plot(
  banking_df$Median_Income,
  banking_df$Branches_Per_10000,
  main = "Income vs Banking Branch Density",
  xlab = "Median Household Income ($)",
  ylab = "Banking Offices per 10,000 Residents",
  pch = 19,
  col = "steelblue"
)

# Add regression trend line
income_model = lm(
  Branches_Per_10000 ~ Median_Income,
  data = banking_df
)

abline(income_model, col = "red", lwd = 2)

# Display model results
summary(income_model)


# ============================================
# SECTION 20: MULTIPLE REGRESSION ANALYSIS
# ============================================

# Create regression model
bank_model = lm(
  Branch_Count ~ Population + Median_Income +
    Median_Home_Value,
  data = banking_df
)

# Display regression results
summary(bank_model)

# Compare the two regression models
cat("\nIncome Model R-Squared:\n")
print(summary(income_model)$r.squared)

cat("\nMultiple Regression R-Squared:\n")
print(summary(bank_model)$r.squared)

# Display predicted banking office counts
banking_df$Predicted_Branches = predict(bank_model)

# Compare actual and predicted branches
print(head(banking_df[, c(
  "County",
  "Branch_Count",
  "Predicted_Branches"
)], 10))

summary(bank_model)


# ============================================
# SECTION 21: MODEL PREDICTION TEST
# ============================================

# Make results reproducible
set.seed(123)

# Split data into training and testing groups
training_rows = sample(
  1:nrow(banking_df),
  size = round(0.8 * nrow(banking_df))
)

training_data = banking_df[training_rows, ]
testing_data = banking_df[-training_rows, ]

# Train the regression model
test_model = lm(
  Branch_Count ~ Population + Median_Income +
    Median_Home_Value,
  data = training_data
)

# Predict branch counts for testing data
testing_data$Predicted_Branches = predict(
  test_model,
  newdata = testing_data
)

# Calculate prediction errors
MAE = mean(abs(
  testing_data$Branch_Count -
    testing_data$Predicted_Branches
))

RMSE = sqrt(mean(
  (testing_data$Branch_Count -
     testing_data$Predicted_Branches)^2
))

# Display results
cat("\nMODEL PREDICTION RESULTS\n")

cat("Mean Absolute Error:", MAE, "\n")
cat("Root Mean Squared Error:", RMSE, "\n")

# Compare actual and predicted values
print(testing_data[, c(
  "County",
  "Branch_Count",
  "Predicted_Branches"
)])


# ============================================
# SECTION 22: COMPARE PREDICTION MODELS
# ============================================

# Create a population-only model
population_model = lm(
  Branch_Count ~ Population,
  data = training_data
)

# Predict testing data
population_predictions = predict(
  population_model,
  newdata = testing_data
)

# Calculate population-only prediction errors
population_MAE = mean(abs(
  testing_data$Branch_Count -
    population_predictions
))

population_RMSE = sqrt(mean(
  (testing_data$Branch_Count -
     population_predictions)^2
))

# Compare model performance
model_comparison = data.frame(
  Model = c("Population Only", "Three Variables"),
  MAE = c(population_MAE, MAE),
  RMSE = c(population_RMSE, RMSE)
)

print(model_comparison)


# ============================================
# SECTION 23: FIVE-FOLD CROSS-VALIDATION
# ============================================

# Make results reproducible
set.seed(123)

# Assign each geographic area to one of five folds
folds = sample(rep(1:5, length.out = nrow(banking_df)))

# Store prediction errors
population_errors = c()
multiple_errors = c()

# Test each fold
for (i in 1:5) {

  train = banking_df[folds != i, ]
  test = banking_df[folds == i, ]

  # Population-only model
  model1 = lm(
    Branch_Count ~ Population,
    data = train
  )

  # Three-variable model
  model2 = lm(
    Branch_Count ~ Population + Median_Income +
      Median_Home_Value,
    data = train
  )

  # Generate predictions
  prediction1 = predict(model1, newdata = test)
  prediction2 = predict(model2, newdata = test)

  # Store prediction errors
  population_errors = c(
    population_errors,
    test$Branch_Count - prediction1
  )

  multiple_errors = c(
    multiple_errors,
    test$Branch_Count - prediction2
  )
}

# Compare cross-validation performance
cv_results = data.frame(
  Model = c("Population Only", "Three Variables"),
  MAE = c(
    mean(abs(population_errors)),
    mean(abs(multiple_errors))
  ),
  RMSE = c(
    sqrt(mean(population_errors^2)),
    sqrt(mean(multiple_errors^2))
  )
)

print(cv_results)


# ============================================
# SECTION 24: BANKING MARKET OPPORTUNITY ANALYSIS
# ============================================

# Build final population-based model
final_model = lm(
  Branch_Count ~ Population,
  data = banking_df
)

# Predict existing branch counts
banking_df$Expected_Branches = predict(
  final_model,
  newdata = banking_df
)

# Calculate differences
banking_df$Branch_Gap =
  banking_df$Expected_Branches -
  banking_df$Branch_Count

# Calculate branch density
banking_df$Branches_Per_10000 =
  banking_df$Branch_Count /
  banking_df$Population * 10000

# Rank areas by positive branch gap
opportunities = banking_df[
  order(-banking_df$Branch_Gap),
]

# Display the top 10
print(head(opportunities[, c(
  "County",
  "Population",
  "Branch_Count",
  "Expected_Branches",
  "Branch_Gap",
  "Branches_Per_10000"
)], 10))

# Save results for Tableau
write.csv(
  opportunities,
  "Banking_Market_Opportunities.csv",
  row.names = FALSE
)


# ============================================
# SECTION 25: BANKING MARKET GAP VISUALIZATION
# ============================================

# Select the 10 largest positive branch gaps
top_markets = head(opportunities, 10)

# Create shorter geographic labels
market_labels = sub(",.*", "", top_markets$County)

# Adjust margins for county names
par(mar = c(5, 18, 4, 2))

# Create horizontal bar chart
barplot(
  rev(top_markets$Branch_Gap),
  names.arg = rev(market_labels),
  horiz = TRUE,
  las = 1,
  col = "steelblue",
  xlab = "Population-Based Branch Gap",
  main = "Largest Positive Banking Branch Gaps",
  cex.names = 0.7
)

# Restore default margins
par(mar = c(5, 4, 4, 2))


# ============================================
# Final Section: ASK QUESTIONS OR QUIT
# ============================================

repeat {

  question = readline("Your question (or quit): ")

  if (tolower(trimws(question)) == "quit") {
    cat("Goodbye!\n")
    break
  }

  if (trimws(question) == "") {
    next
  }

  tryCatch({

    sql = question_to_sql(question)

    cat("\nGenerated SQL:\n")
    cat(sql, "\n")

    if (is_safe_select(sql)) {
      result = sqldf(sql)

      cat("\nSQL Results:\n")
      print(result)
    } else {
      cat("SQL failed safety check.\n")
    }

  }, error = function(e) {
    cat("Question failed:", conditionMessage(e), "\n")
  })
}


