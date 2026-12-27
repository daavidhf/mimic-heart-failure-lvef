# Run from the repository root: Rscript tests/test_lvef.R
source("R/lvef.R")
source("tests/synthetic_notes.R")

result <- extract_lvef(synthetic_echo$text)
failed <- !mapply(identical, result, synthetic_echo$expected)
if (any(failed)) {
  stop("Wrong LVEF for:\n", paste("-", synthetic_echo$text[failed], "->", result[failed], collapse = "\n"))
}
cat("All", nrow(synthetic_echo), "invented notes gave the expected LVEF\n")
