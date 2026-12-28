# Heart-failure cohort and LVEF phenotyping (MIMIC-III)

Heart failure is classified by left ventricular ejection fraction (LVEF), but in MIMIC-III that number is mostly written in
free-text clinical notes. This project builds a heart-failure cohort with SQL, pulls the LVEF out of the notes with regex
and assigns each patient a subtype.

It began as a three-person assignment for the **Electronic Health Records** course (MSc in Health Data Science, URV).

## Methods

1. **Structured cohort** (SQL): ICD-9 428.x admissions through multi-table joins, with age at
   first and last admission, mortality, length of stay and comorbidity flags.
2. **LVEF extraction** (SQL, regex): ejection fraction from clinical notes with very different
   wordings, averaged per patient (`R/lvef.R`).
3. **Phenotyping**: heart-failure subtype based on European Society of Cardiology thresholds
   (HFrEF up to 40%, HFmrEF 41–49%, HFpEF from 50%).
4. **Medication extraction** (R, `stringr`): medication names, doses, units and frequencies from the
   admission list of one discharge summary.

## Status

The LVEF extraction, the comorbidity codes and the subtype thresholds were corrected after the course, from
[this original version](https://github.com/daavidhf/mimic-heart-failure-lvef/blob/fb9191a66dbe38d78ed790d6b7cdd47024326511/notebooks/lvef_phenotyping.ipynb).
The corrected code has been tested on invented data but not re-run on MIMIC-III, so no results are reported.

## Limitations

The LVEF extraction passes the tests on invented sentences, but nobody has compared it with manual annotation yet. It reads
the first plausible value of each note and does not recognise "EF" on its own. Averaging the values of each patient also
hides changes over time.

The medication patterns were written for a single note and may not fit other formats.

## Data access

There is **no patient data** here: no extracts, no note text and no patient or admission identifiers.

PhysioNet distributes MIMIC-III under a credentialed licence. To run the code:

1. Become a credentialed user on [PhysioNet](https://physionet.org/).
2. Complete the CITI "Data or Specimens Only Research" training and submit it.
3. Sign the data use agreement for [MIMIC-III v1.4](https://physionet.org/content/mimiciii/1.4/).
4. Load the database on your own machine and keep all extracts and credentials out of Git.

The [open 100-patient demo](https://www.physionet.org/content/mimiciii-demo/1.4/) lets you try the
structured queries, but it has no clinical notes. For the text-mining step, use the invented
sentences in `tests/synthetic_notes.R`.

## Database connection

The R code reads the MySQL connection settings from environment variables (port 3306). Copy
`.Renviron.example` to `.Renviron` and fill in the values. The notebook loads it from the repository root:

| Variable | Value |
|---|---|
| `MIMIC_USER` | Database user |
| `MIMIC_PASSWORD` | Database password |
| `MIMIC_HOST` | Server address |
| `MIMIC_DB` | Name of the MIMIC-III database |

`.Renviron` is listed in `.gitignore`, so credentials stay on your machine.

## Running the code

```bash
# install.packages(c("dplyr", "tidyr", "tibble", "stringr", "ggplot2", "RMariaDB"))
jupyter notebook notebooks/lvef_phenotyping.ipynb   # needs the R kernel (IRkernel)
```

The notebook is published without outputs, because they can contain patient data. Clear them again before every commit:

```bash
jupyter nbconvert --clear-output --inplace notebooks/lvef_phenotyping.ipynb
```

The extraction can be tested without MIMIC-III access:

```bash
Rscript tests/test_lvef.R
```

The last section, on medications, is optional. It needs `note_subject_id` and `note_chartdate` set to a
discharge summary from your own copy of the database.

## References

- Johnson, A., Pollard, T., & Mark, R. (2016). *MIMIC-III Clinical Database* (version 1.4). PhysioNet. https://doi.org/10.13026/C2XW26
- Johnson, A. E. W., et al. (2016). MIMIC-III, a freely accessible critical care database. *Scientific Data*, 3, 160035.
