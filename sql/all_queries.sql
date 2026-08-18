SELECT COUNT(*) AS row_count 
FROM MY_FIRST_DB.MY_SCHEMA.RAW_DIABETIC_DATA;

SELECT readmitted, COUNT(*) AS cnt
FROM MY_FIRST_DB.MY_SCHEMA.RAW_DIABETIC_DATA
GROUP BY readmitted;

CREATE OR REPLACE VIEW MY_FIRST_DB.MY_SCHEMA.VW_DIABETIC_CLEAN AS
SELECT
    encounter_id,
    patient_nbr,
    NULLIF(race, '?')               AS race,
    gender,
    age,
    NULLIF(weight, '?')             AS weight,
    admission_type_id,
    discharge_disposition_id,
    admission_source_id,
    time_in_hospital,
    NULLIF(payer_code, '?')         AS payer_code,
    NULLIF(medical_specialty, '?')  AS medical_specialty,
    num_lab_procedures,
    num_procedures,
    num_medications,
    number_outpatient,
    number_emergency,
    number_inpatient,
    NULLIF(diag_1, '?')             AS diag_1,
    NULLIF(diag_2, '?')             AS diag_2,
    NULLIF(diag_3, '?')             AS diag_3,
    number_diagnoses,
    max_glu_serum,
    A1Cresult,
    insulin,
    change,
    diabetesMed,
    readmitted
FROM MY_FIRST_DB.MY_SCHEMA.RAW_DIABETIC_DATA;

SELECT COUNT(*) FROM MY_FIRST_DB.MY_SCHEMA.VW_DIABETIC_CLEAN WHERE weight IS NULL;


select 
    count(*) as total_rows,
    sum(case when race='?' then 1 else 0 end) as race_missing,
    sum(case when payer_code='?' then 1 else 0 end) as payer_code_missing,
    sum(case when medical_specialty='?' then 1 else 0 end) as medical_specialty_missing,
    sum(case when diag_1='?' then 1 else 0 end) as diag_1_missing,
    sum(case when diag_2='?' then 1 else 0 end) as diag_2_missing,
    sum(case when diag_3='?' then 1 else 0 end) as diag_3_missing
from MY_FIRST_DB.MY_SCHEMA.RAW_DIABETIC_DATA;

select payer_code FROM MY_FIRST_DB.MY_SCHEMA.RAW_DIABETIC_DATA;
select medical_specialty from MY_FIRST_DB.MY_SCHEMA.RAW_DIABETIC_DATA;

CREATE OR REPLACE VIEW MY_FIRST_DB.MY_SCHEMA.VW_DIABETIC_CLEAN AS
SELECT
    encounter_id,
    patient_nbr,
    NULLIF(race, '?')                                              AS race,
    gender,
    age,
    admission_type_id,
    discharge_disposition_id,
    admission_source_id,
    time_in_hospital,
    CASE WHEN payer_code = '?' THEN 'Not Specified' 
         ELSE payer_code END                                        AS payer_code,
    CASE WHEN medical_specialty = '?' THEN 'Not Specified' 
         ELSE medical_specialty END                                 AS medical_specialty,
    num_lab_procedures,
    num_procedures,
    num_medications,
    number_outpatient,
    number_emergency,
    number_inpatient,
    NULLIF(diag_1, '?')                                            AS diag_1,
    NULLIF(diag_2, '?')                                            AS diag_2,
    NULLIF(diag_3, '?')                                            AS diag_3,
    number_diagnoses,
    max_glu_serum,
    A1Cresult,
    insulin,
    change,
    diabetesMed,
    readmitted
FROM MY_FIRST_DB.MY_SCHEMA.RAW_DIABETIC_DATA;

SELECT payer_code,count(*) as cnt
from MY_FIRST_DB.MY_SCHEMA.VW_DIABETIC_CLEAN
group by payer_code
order by cnt desc
limit 10;


select race,count(*) as cnt
from MY_FIRST_DB.MY_SCHEMA.VW_DIABETIC_CLEAN
group by race
order by cnt desc;

SELECT COUNT(*) AS diag1_still_missing
FROM MY_FIRST_DB.MY_SCHEMA.VW_DIABETIC_CLEAN
WHERE diag_1 IS NULL;

select age,count(*) as total_patients
from MY_FIRST_DB.MY_SCHEMA.VW_DIABETIC_CLEAN
group by age
order by age;

select age,count(*) as total_patients,
sum(case when readmitted='<30' then 1 else 0 end) as readmitted_under_30,
round(sum(case when readmitted='<30' then 1 else 0 end)*100.0/count(*),2) as readmit_rate_pct
from MY_FIRST_DB.MY_SCHEMA.VW_DIABETIC_CLEAN
group by age
order by age;

SELECT 
    number_inpatient,
    COUNT(*) AS total_patients,
    SUM(CASE WHEN readmitted = '<30' THEN 1 ELSE 0 END) AS readmitted_under_30,
    ROUND(
        SUM(CASE WHEN readmitted = '<30' THEN 1 ELSE 0 END) * 100.0 / COUNT(*), 
        2
    ) AS readmit_rate_pct
FROM MY_FIRST_DB.MY_SCHEMA.VW_DIABETIC_CLEAN
GROUP BY number_inpatient
ORDER BY number_inpatient;

SELECT 
    time_in_hospital,
    COUNT(*) AS total_patients,
    SUM(CASE WHEN readmitted = '<30' THEN 1 ELSE 0 END) AS readmitted_under_30,
    ROUND(
        SUM(CASE WHEN readmitted = '<30' THEN 1 ELSE 0 END) * 100.0 / COUNT(*), 
        2
    ) AS readmit_rate_pct
FROM MY_FIRST_DB.MY_SCHEMA.VW_DIABETIC_CLEAN
GROUP BY time_in_hospital
ORDER BY time_in_hospital;


CREATE OR REPLACE TABLE MY_FIRST_DB.MY_SCHEMA.ML_FEATURES AS
SELECT
    encounter_id,
    time_in_hospital,
    num_lab_procedures,
    num_procedures,
    num_medications,
    number_outpatient,
    number_emergency,
    number_inpatient,
    number_diagnoses,
    CASE WHEN readmitted = '<30' THEN 1 ELSE 0 END AS readmit_flag
FROM MY_FIRST_DB.MY_SCHEMA.VW_DIABETIC_CLEAN;

SELECT * FROM MY_FIRST_DB.MY_SCHEMA.ML_FEATURES LIMIT 10;

CREATE OR REPLACE SNOWFLAKE.ML.CLASSIFICATION readmit_predictor(
    INPUT_DATA => SYSTEM$REFERENCE('TABLE', 'MY_FIRST_DB.MY_SCHEMA.ML_FEATURES'),
    TARGET_COLNAME => 'readmit_flag'
);


CALL readmit_predictor!SHOW_EVALUATION_METRICS();

CALL readmit_predictor!SHOW_CONFUSION_MATRIX();

CALL readmit_predictor!SHOW_FEATURE_IMPORTANCE();

CALL readmit_predictor!SHOW_THRESHOLD_METRICS();

CREATE OR REPLACE TABLE MY_FIRST_DB.MY_SCHEMA.ML_FEATURES_V2 AS
SELECT
    encounter_id,
    CASE 
        WHEN age = '[0-10)'   THEN 5
        WHEN age = '[10-20)'  THEN 15
        WHEN age = '[20-30)'  THEN 25
        WHEN age = '[30-40)'  THEN 35
        WHEN age = '[40-50)'  THEN 45
        WHEN age = '[50-60)'  THEN 55
        WHEN age = '[60-70)'  THEN 65
        WHEN age = '[70-80)'  THEN 75
        WHEN age = '[80-90)'  THEN 85
        WHEN age = '[90-100)' THEN 95
    END AS age_numeric,
    time_in_hospital,
    num_lab_procedures,
    num_procedures,
    num_medications,
    number_outpatient,
    number_emergency,
    number_inpatient,
    number_diagnoses,
    insulin,
    change,
    diabetesMed,
    CASE WHEN readmitted = '<30' THEN 1 ELSE 0 END AS readmit_flag
FROM MY_FIRST_DB.MY_SCHEMA.VW_DIABETIC_CLEAN;

SELECT * FROM MY_FIRST_DB.MY_SCHEMA.ML_FEATURES_V2 LIMIT 10;


CREATE OR REPLACE SNOWFLAKE.ML.CLASSIFICATION readmit_predictor_v2(
    INPUT_DATA => SYSTEM$REFERENCE('TABLE', 'MY_FIRST_DB.MY_SCHEMA.ML_FEATURES_V2'),
    TARGET_COLNAME => 'readmit_flag'
);

CALL readmit_predictor_v2!SHOW_CONFUSION_MATRIX();

CALL readmit_predictor_v2!SHOW_THRESHOLD_METRICS();

SELECT * FROM MY_FIRST_DB.MY_SCHEMA.RAW_DIABETIC_DATA LIMIT 10;

DESCRIBE TABLE MY_FIRST_DB.MY_SCHEMA.RAW_DIABETIC_DATA;

CREATE OR REPLACE TABLE MY_FIRST_DB.MY_SCHEMA.ADMISSIONS_BY_PERIOD AS
SELECT
    pseudo_period,
    COUNT(*) AS admission_count
FROM (
    SELECT NTILE(20) OVER (ORDER BY encounter_id) AS pseudo_period
    FROM MY_FIRST_DB.MY_SCHEMA.RAW_DIABETIC_DATA
)
GROUP BY pseudo_period
ORDER BY pseudo_period;

SELECT * FROM MY_FIRST_DB.MY_SCHEMA.ADMISSIONS_BY_PERIOD ORDER BY pseudo_period;

CREATE OR REPLACE TABLE MY_FIRST_DB.MY_SCHEMA.ADMISSIONS_BY_PERIOD AS
SELECT
    WIDTH_BUCKET(encounter_id, 
                 (SELECT MIN(encounter_id) FROM MY_FIRST_DB.MY_SCHEMA.RAW_DIABETIC_DATA),
                 (SELECT MAX(encounter_id) FROM MY_FIRST_DB.MY_SCHEMA.RAW_DIABETIC_DATA),
                 20) AS pseudo_period,
    COUNT(*) AS admission_count
FROM MY_FIRST_DB.MY_SCHEMA.RAW_DIABETIC_DATA
GROUP BY pseudo_period
ORDER BY pseudo_period;
