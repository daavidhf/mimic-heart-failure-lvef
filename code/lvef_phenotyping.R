# Heart-failure cohort and LVEF phenotyping (MIMIC-III)
# Requires credentialed access to MIMIC-III v1.4. Never commit query results or note text.

# ---- Setup ----
library(dplyr)
library(tidyr)
library(tibble)
library(stringr)
library(ggplot2)
library(RMariaDB)

# ---- Database connection ----
con <- dbConnect(
  drv = RMariaDB::MariaDB(),
  username = Sys.getenv("MIMIC_USER"),
  password = Sys.getenv("MIMIC_PASSWORD"),
  host = Sys.getenv("MIMIC_HOST"),
  dbname = Sys.getenv("MIMIC_DB"),
  port = 3306
)

# ---- Comorbidities in heart-failure admissions (primary diagnosis, ICD-9 428.x) ----
sql <- "
SELECT di.ICD9_CODE,
    did.LONG_TITLE,
    COUNT(DISTINCT di.HADM_ID) AS N,
    100 * COUNT(DISTINCT di.HADM_ID) /
        (
            SELECT COUNT(DISTINCT di2.HADM_ID)
            FROM DIAGNOSES_ICD di2
            WHERE di2.ICD9_CODE LIKE '428%'
              AND di2.SEQ_NUM = 1
        ) AS Prevalence
FROM DIAGNOSES_ICD di
JOIN D_ICD_DIAGNOSES did ON di.ICD9_CODE = did.ICD9_CODE
WHERE di.HADM_ID IN (
        SELECT DISTINCT di3.HADM_ID
        FROM DIAGNOSES_ICD di3
        WHERE di3.ICD9_CODE LIKE '428%'
          AND di3.SEQ_NUM = 1
    )
AND di.ICD9_CODE NOT LIKE '428%'
GROUP BY di.ICD9_CODE
ORDER BY Prevalence DESC;
"

hf_comorbidities <- dbGetQuery(con, sql)
head(hf_comorbidities, 30)

# ---- Heart-failure cohort ----
sql <- "
SELECT p.SUBJECT_ID,
	p.GENDER,
	MIN(TIMESTAMPDIFF(YEAR, p.DOB, a.ADMITTIME)) AS AGE_FIRST,
	MAX(TIMESTAMPDIFF(YEAR, p.DOB, a.ADMITTIME)) AS AGE_LAST,
	MAX(a.ETHNICITY) AS ETHNICITY,
	MAX(p.EXPIRE_FLAG) AS DECEASED,
	ROUND(AVG(DATEDIFF(a.DISCHTIME, a.ADMITTIME)), 2) AS AVG_LOS,
	MAX(CASE WHEN di.ICD9_CODE LIKE '250%0' OR di.ICD9_CODE LIKE '250%2' THEN 1 ELSE 0 END) AS DM2,
	MAX(CASE WHEN di.ICD9_CODE BETWEEN '410' AND '414' THEN 1 ELSE 0 END) AS CAD,
	MAX(CASE WHEN di.ICD9_CODE LIKE '585%' THEN 1 ELSE 0 END) AS CKD,
	MAX(CASE WHEN di.ICD9_CODE BETWEEN '401' AND '405' THEN 1 ELSE 0 END) AS HYPERTENSION
FROM PATIENTS p
JOIN ADMISSIONS a ON p.SUBJECT_ID = a.SUBJECT_ID
JOIN DIAGNOSES_ICD di ON a.HADM_ID = di.HADM_ID
WHERE di.HADM_ID IN (
        SELECT DISTINCT d_filter.HADM_ID
        FROM DIAGNOSES_ICD d_filter
        WHERE d_filter.ICD9_CODE LIKE '428%'
          AND d_filter.SEQ_NUM = 1
    )
GROUP BY p.SUBJECT_ID
ORDER BY AGE_LAST DESC;
"

hf_cohort <- dbGetQuery(con, sql)

# ---- Medications on admission from one discharge summary ----
# Choose one discharge summary from your own copy of the database.
note_subject_id <- "<ID>"
note_chartdate <- "<DATE>"

sql_diagnosis_all <- paste0("
SELECT TEXT
FROM NOTEEVENTS
WHERE SUBJECT_ID = ", note_subject_id, "
    AND CATEGORY = 'Discharge summary'
    AND CHARTDATE = '", note_chartdate, "';
")

diagnosis_all <- dbGetQuery(con, sql_diagnosis_all)
text <- diagnosis_all$TEXT[1]

# 1. Extract the specific text block (preceded by "(?<=MEDICATIONS ON ADMISSION:) and followed by "(?=ALLERGIES:)" )
medications_block <- str_extract(text, "(?<=MEDICATIONS ON ADMISSION:)[\\s\\S]*?(?=ALLERGIES:)")
# 2. Divide by line breaks
meds_list <- str_split(medications_block, "\n")[[1]]
# 3. Remove blank spaces at the beginning and end of each line
meds_list <- str_trim(meds_list)
# 4. Remove blank lines
meds_list <- meds_list[meds_list != ""]
# 5. Remove initial numbering
meds_list <- str_remove(meds_list, "^\\d+\\.\\s*")

medications_admission <- meds_list

dosage <- str_extract_all(medications_admission, "(?<=^|\\s)\\d+") # Digits after initial phrase or after a whitespace.
dosage[lengths(dosage) == 0] <- NA # add NA when no dosage is registered for a specific medication

units <- str_extract_all(medications_admission, "(?<=[0-9]|\\s)(m|g)[:alpha:]{1,2}(?=\\s|[:punct:])") # Expect only weight measures starting with m
units[lengths(units) == 0] <- NA # add NA when no dosage is registered for a specific medication

medication <- str_extract_all(medications_admission, "([:alpha:]{4,}\\s?)+") # Expect that the name of medication has at least 4 letters (may have more than one word)
medication <- str_trim(medication) # delete spaces at the beginning and at the end of all the detections

freq <- str_extract(medications_admission, "(?<=\\s)\\w\\.([:alnum:]\\.)+")


medications <- tibble(                  # construct the dataframe
    medication = unlist(medication),
    dosage = dosage,
    units = units,
    freq = freq
)
medications <- as.data.frame(medications)

print(medications)

medications %>%
    unnest(c(dosage, units))

# ---- LVEF from clinical notes ----
sql <-
"
WITH first_lvef AS (
    SELECT
        n.HADM_ID,
        n.CHARTTIME,
        REGEXP_SUBSTR(
            n.TEXT,
            '(?<=LVEF|L\\.V\\.E\\.F\\.|ejection fraction|LV ejection fraction)[^0-9]{0,5}[0-9]{1,3}(?:\\s*(?:-|to)\\s*[0-9]{1,3})?%?'
        ) AS lvef_str
    FROM NOTEEVENTS n
    WHERE n.TEXT REGEXP '(LVEF|L\\.V\\.E\\.F\\.|ejection fraction|LV ejection fraction)'
)
SELECT DISTINCT
    d.SUBJECT_ID,
    h.HADM_ID,
    ROUND(
        CASE
            WHEN lvef_str REGEXP '[0-9]{1,3}\\s*(?:-|to)\\s*[0-9]{1,3}' THEN
                (CAST(SUBSTRING_INDEX(lvef_str, '-', 1) AS DECIMAL(5,2)) +
                 CAST(SUBSTRING_INDEX(lvef_str, '-', -1) AS DECIMAL(5,2))) / 2
            ELSE
                CAST(REGEXP_REPLACE(lvef_str, '[^0-9]', '') AS DECIMAL(5,2))
        END,
        2
    ) AS LVEF
FROM first_lvef n
JOIN DIAGNOSES_ICD d ON n.HADM_ID = d.HADM_ID
JOIN (
    SELECT HADM_ID
    FROM DIAGNOSES_ICD
    WHERE SEQ_NUM = 1 AND ICD9_CODE LIKE '428%'
) h ON d.HADM_ID = h.HADM_ID
WHERE lvef_str IS NOT NULL
ORDER BY h.HADM_ID, n.CHARTTIME
"

df_LVEF <- dbGetQuery(con, sql)

df_LVEF_avg <- df_LVEF %>%
  group_by(SUBJECT_ID) %>%
  summarise(
    LVEF = mean(LVEF, na.rm = TRUE)
  )

# ---- Heart-failure subtype ----
hf_merged <- hf_cohort %>%
  left_join(df_LVEF_avg, by = "SUBJECT_ID")

hf_df <- hf_merged %>%
  mutate(
    HF_TYPE = case_when(
      is.na(LVEF)        ~ NA_character_,
      LVEF < 41          ~ "HFrEF",
      LVEF >= 41 & LVEF <= 50 ~ "HFmrEF",
      LVEF > 50          ~ "HFpEF"
    )
  )

# ---- LVEF distributions ----
# Remove values outside 0-100%
hf_plot <- hf_df %>%
  filter(LVEF >= 0, LVEF <= 100)

summary(hf_plot$LVEF)

# All patients
ggplot(hf_plot, aes(x = LVEF)) +
  geom_histogram(
    bins = 30,
    fill = "steelblue",
    color = "white"
  ) +
  labs(
    title = "Distribution of Left Ventricular Ejection Fraction (LVEF)",
    x = "LVEF (%)",
    y = "Number of patients"
  ) +
  theme_minimal()

# By gender
ggplot(hf_plot, aes(x = LVEF, fill = GENDER)) +
  geom_histogram(
    bins = 30,
    alpha = 0.6
  ) +
  facet_wrap(~ GENDER) +
  labs(
    title = "Distribution of LVEF by Gender",
    x = "LVEF (%)",
    y = "Number of patients"
  ) +
  theme_minimal()

# By hypertension (1 = yes, 0 = no)
hf_plot_hyper <- hf_plot %>%
  mutate(
    HYPERTENSION = factor(
      HYPERTENSION,
      levels = c(0, 1),
      labels = c("No Hypertension", "Hypertension")
    )
  )

ggplot(hf_plot_hyper, aes(x = LVEF, fill = HYPERTENSION)) +
  geom_histogram(
    bins = 30,
    alpha = 0.6,
    position = "identity"
  ) +
  facet_wrap(~ HYPERTENSION) +
  labs(
    title = "Distribution of LVEF by Hypertension Status",
    x = "LVEF (%)",
    y = "Number of patients"
  ) +
  theme_minimal()

# By gender and hypertension
ggplot(hf_plot_hyper, aes(x = LVEF)) +
  geom_histogram(
    bins = 30,
    fill = "darkorchid",
    color = "white"
  ) +
  facet_grid(GENDER ~ HYPERTENSION) +
  labs(
    title = "Distribution of LVEF by Gender and Hypertension",
    x = "LVEF (%)",
    y = "Number of patients"
  ) +
  theme_minimal()
