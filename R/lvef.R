# Extract the first left ventricular ejection fraction (LVEF) from each clinical note.
#
# Ranges ("45-50%", "55% to 60%") become their midpoint. Notes without a plausible value give NA.
library(stringr)

lvef_term <- "(?:LVEF|L\\.V\\.E\\.F\\.|ejection fraction)"
number <- "(\\d{1,3})(?![\\d/]|\\.\\d)\\s*(%?)"
lvef_pattern <- regex(
  paste0(lvef_term, "([^0-9.;]{0,40}?)", number, "(?:\\s*(?:-|\u2013|to)\\s*", number, ")?"),
  ignore_case = TRUE
)

extract_lvef <- function(notes) {
  vapply(notes, function(note) {
    if (is.na(note)) return(NA_real_)
    found <- str_match_all(note, lvef_pattern)[[1]]
    for (i in seq_len(nrow(found))) {
      gap <- found[i, 2]
      low <- as.numeric(found[i, 3])
      high <- as.numeric(found[i, 5])
      has_percent <- any(found[i, c(4, 6)] == "%", na.rm = TRUE)
      # "nl" introduces the normal reference value, not the measurement of the patient
      if (str_detect(gap, regex("\\b(?:nl|normal)\\b", ignore_case = TRUE))) next
      # Without a percent sign, accept only numbers right after the term
      if (!has_percent && nchar(gap) > 10) next
      value <- if (!is.na(high) && high > low) (low + high) / 2 else low
      if (value >= 5 && value <= 100) return(value)
    }
    NA_real_
  }, numeric(1), USE.NAMES = FALSE)
}
