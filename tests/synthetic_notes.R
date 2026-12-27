# Invented sentences for testing the LVEF and medication regex.
# Written from scratch: none of them comes from MIMIC-III or from any real patient.

# Ranges are given as lower and upper bounds; NA means there is no value to extract.
synthetic_echo <- data.frame(
  text = c(
    "LVEF 35%.",
    "Left ventricular ejection fraction is estimated at 60%.",
    "Overall systolic function is mildly depressed (EF 45-50%).",
    "Ejection fraction = 25 %",
    "LVEF >55%",
    "Left ventricular systolic function is normal.",
    "Aortic valve area reduced by 30%."
  ),
  ef_low  = c(35, 60, 45, 25, 55, NA, NA),
  ef_high = c(35, 60, 50, 25, NA, NA, NA)
)

synthetic_discharge <- paste(
  "Discharge Medications:",
  "1. Exampril 10 mg Tablet Sig: One (1) Tablet PO DAILY.",
  "2. Placebolol 25 mg Tablet Sig: One (1) Tablet PO BID.",
  "3. Testosemide 40 mg Tablet Sig: One (1) Tablet PO once a day.",
  "Discharge Disposition:",
  "Home",
  sep = "\n"
)
