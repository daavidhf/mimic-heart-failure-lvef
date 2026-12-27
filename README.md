# Heart-Failure Cohort and LVEF Phenotyping (MIMIC-III)

A SQL and regex pipeline that builds a heart-failure cohort from MIMIC-III and classifies patients
by left ventricular ejection fraction (LVEF), a value that is mostly written in free-text
echocardiogram reports.

Three-person team project for the **Electronic Health Records** course, MSc in Health Data Science (URV).

## Methods

1. **Structured cohort** (SQL): ICD-9 428.x admissions through multi-table joins, with age at
   diagnosis, mortality, length of stay and comorbidity flags.
2. **LVEF extraction** (SQL, regex): ejection fraction from echocardiogram reports with very
   different wordings.
3. **Phenotyping**: heart-failure subtype by European Society of Cardiology thresholds.
4. **Medication extraction** (R, `stringr`): medication list from a discharge note, compared with
   the structured prescription tables to document where the method fails.

## Data access

**This repository contains no patient data**: no extracts, no note text and no patient or
admission identifiers. Only code and aggregate results are shared.

MIMIC-III is distributed by PhysioNet under a credentialed licence. To run the code:

1. Become a credentialed user on [PhysioNet](https://physionet.org/).
2. Complete the CITI "Data or Specimens Only Research" training and submit it.
3. Sign the data use agreement for [MIMIC-III v1.4](https://physionet.org/content/mimiciii/1.4/).
4. Load the database on your own machine and keep all extracts and credentials out of Git.

The [open 100-patient demo](https://www.physionet.org/content/mimiciii-demo/1.4/) lets you try the
structured queries, but it has no clinical notes. For the text-mining step, use the invented
sentences in `tests/synthetic_notes.R`.

## Database connection

The R code reads the MySQL connection settings from environment variables (port 3306). Copy
`.Renviron.example` to `.Renviron`, fill in the values and restart R from the folder that contains it:

| Variable | Value |
|---|---|
| `MIMIC_USER` | Database user |
| `MIMIC_PASSWORD` | Database password |
| `MIMIC_HOST` | Server address |
| `MIMIC_DB` | Name of the MIMIC-III database |

`.Renviron` is listed in `.gitignore`, so credentials stay on your machine.

## References

- Johnson, A., Pollard, T., & Mark, R. (2016). *MIMIC-III Clinical Database* (version 1.4). PhysioNet. https://doi.org/10.13026/C2XW26
- Johnson, A. E. W., et al. (2016). MIMIC-III, a freely accessible critical care database. *Scientific Data*, 3, 160035.
