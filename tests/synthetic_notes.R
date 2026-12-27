# Invented sentences for testing the LVEF and medication regex.
# Written from scratch: none of them comes from MIMIC-III or from any real patient.

# Ranges are expected as their midpoint; NA means there is no value to extract.
synthetic_echo <- data.frame(
  text = c(
    "LVEF 35%.",
    "LVEF 45-50%.",
    "LVEF: 45-50%.",
    "LVEF is 45-50%",
    "LVEF 45 to 50%",
    "Ejection Fraction: 55% to 60%",
    "LVEF is estimated at 60%.",
    "Left ventricular ejection fraction is estimated at 60%.",
    "Overall function is mildly depressed (LVEF= 40 %).",
    "LVEF >55%",
    "Ejection fraction 25",
    "Ejection Fraction: 35% (nl >=55%)",
    "Ejection Fraction: (nl >=55%)",
    "LVEF 0.35",
    "LVEF on 3/14 was not measured.",
    "Left ventricular systolic function is normal.",
    "Aortic valve area reduced by 30%."
  ),
  expected = c(35, 47.5, 47.5, 47.5, 47.5, 57.5, 60, 60, 40, 55, 25, 35, NA, NA, NA, NA, NA)
)

synthetic_discharge <- paste(
  "MEDICATIONS ON ADMISSION:",
  "1. Exampril 10 mg p.o. b.i.d.",
  "2. Placebolol 25 mg p.o. q.d.",
  "",
  "ALLERGIES: none.",
  sep = "\n"
)
