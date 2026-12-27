# Invented sentences for testing the LVEF and medication regex.
# Written from scratch: none of them comes from MIMIC-III or from any real patient.

# Ranges are given as lower and upper bounds; NA means there is no value to extract.
synthetic_echo <- data.frame(
  text = c(
    "LVEF 35%.",
    "Left ventricular ejection fraction is estimated at 60%.",
    "LVEF 45-50%.",
    "Ejection fraction 25%",
    "LVEF >55%",
    "Left ventricular systolic function is normal.",
    "Aortic valve area reduced by 30%."
  ),
  ef_low  = c(35, 60, 45, 25, 55, NA, NA),
  ef_high = c(35, 60, 50, 25, NA, NA, NA)
)

synthetic_discharge <- paste(
  "MEDICATIONS ON ADMISSION:",
  "1. Exampril 10 mg p.o. b.i.d.",
  "2. Placebolol 25 mg p.o. q.d.",
  "",
  "ALLERGIES: none.",
  sep = "\n"
)
