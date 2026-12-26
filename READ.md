# Hospital Operations Analytics

A SQL Server and Power BI project analysing emergency department waiting times, ward occupancy, and 30-day readmissions at **Pivotal General**, a fictional 140-bed hospital with ten wards.

The project covers a two-year period, from **January 2024 to December 2025**.

All datasets are synthetic and contain no real patient information.

## Business Questions

This project aims to answer three key hospital operations questions:

1. **Emergency Department Performance:** When are emergency department waiting times at their worst, and how many patients leave without being seen?
2. **Ward Occupancy:** Are any hospital wards operating close to or above their available bed capacity?
3. **30-Day Readmissions:** Are patients being discharged too early, resulting in emergency readmissions within 30 days?

## Dataset Overview

The project uses four CSV files containing synthetic hospital data.

| File             | Raw Rows | Description                     |
| ---------------- | -------: | ------------------------------- |
| `er_visits.csv`  |   46,228 | Emergency department visits     |
| `patients.csv`   |   25,162 | Patient demographic information |
| `admissions.csv` |   15,396 | Hospital admission records      |
| `wards.csv`      |       10 | Hospital ward information       |

## Tools & Technologies

- **SQL Server:** Database creation, data exploration, cleaning, transformation, business logic and SQL views.
- **SQL Server Management Studio (SSMS):** Executing SQL scripts and managing the database.
- **Power BI Desktop:** Data modelling, DAX measures and interactive dashboards.
- **DAX:** Calculated measures and custom SVG bar visuals.

## Project Workflow

The project follows a structured ETL and reporting workflow:

```text
CSV Files
    |
    v
Raw SQL Tables
    |
    v
Data Cleaning & Transformation
    |
    v
Clean SQL Tables
    |
    v
SQL Views
    |
    v
Power BI Data Model
    |
    v
DAX Measures & Calculations
    |
    v
Interactive Power BI Dashboard
```

### Data Processing

Data cleaning and business rules are implemented in SQL Server to ensure consistency across reports.

SQL Server handles:

- Raw data imports.
- Data exploration and validation.
- Data cleaning and transformation.
- Business logic implementation.
- Creation of reporting views.

Power BI handles:

- Data modelling and relationships.
- DAX measures and calculations.
- Custom SVG bar visuals.
- Interactive report pages and visualisations.

This separation ensures that reports using the SQL views follow the same definitions and business rules.

## Key Business Definitions

| Measure                            | Definition                                                                                                      |
| ---------------------------------- | --------------------------------------------------------------------------------------------------------------- |
| **Waiting Time**                   | Minutes from patient arrival until a doctor sees the patient, or until the patient leaves if they are not seen. |
| **Left Without Being Seen (LWBS)** | A patient who leaves the emergency department before being seen by a doctor.                                    |
| **Occupancy %**                    | Occupied bed days divided by available bed days, multiplied by 100.                                             |
| **30-Day Readmission**             | A subsequent admission that is classified as an emergency and starts within 30 days of discharge.               |

## Power BI Dashboard

The Power BI report contains three main pages:

### 1. Overview

Provides a high-level summary of hospital operational performance, highlighting key metrics and trends.

### 2. Emergency Dept

Analyses emergency department waiting times and patients who leave without being seen.

### 3. Wards & Beds

Examines ward occupancy and bed utilisation to identify wards experiencing high demand or capacity pressure.

## Repository Structure

```text
Hospital-Operations-Analytics/
│
├── data/
│   └── Raw CSV files
│
├── sql/
│   ├── 00_import_without_wizard.sql
│   ├── 01_create_database.sql
│   ├── 02_*.sql
│   ├── 03_*.sql
│   ├── 04_*.sql
│   └── 05_*.sql
│
├── dax/
│   └── Power BI measures, including SVG bar visuals
│
├── theme/
│   └── Power BI report theme
│
├── images/
│   └── Backdrop, logo, illustrations and icons
│
└── General Hospital.pbix
```

## How to Run the Project

### Prerequisites

Install the following applications:

- SQL Server Express
- SQL Server Management Studio (SSMS)
- Power BI Desktop

### Step 1: Prepare the Data

Copy the four CSV files into the following directory:

```text
C:\projects\data
```

### Step 2: Create the Database

Open SQL Server Management Studio and execute:

```text
01_create_database.sql
```

### Step 3: Import the CSV Files

Execute:

```text
00_import_without_wizard.sql
```

This imports the raw CSV files into SQL Server.

### Step 4: Clean and Transform the Data

Run SQL scripts **02 to 05 in numerical order**.

These scripts perform the remaining data exploration, cleaning, business logic implementation and SQL view creation.

### Step 5: Open the Power BI Report

Open:

```text
General Hospital.pbix
```

If necessary, update the SQL Server connection to point to your local SQL Server instance.

### Step 6: Refresh the Report

Click **Refresh** in Power BI Desktop to load the latest data from the SQL views and update the report.

## Project Objectives

This project demonstrates practical skills in:

- SQL Server database development.
- Data cleaning and transformation using SQL.
- Writing SQL queries and creating reporting views.
- Implementing consistent business rules.
- Power BI data modelling.
- Developing DAX measures.
- Building interactive dashboards.
- Translating hospital operational data into actionable insights.

## Data Disclaimer

Pivotal General is a fictional hospital created for this analytics project.

All datasets are entirely synthetic. No real patients, hospital records or personally identifiable information are included.

---

**Project:** Hospital Operations Analytics
**Database:** SQL Server
**Visualisation:** Microsoft Power BI
**Reporting Period:** January 2024 – December 2025
**Hospital Capacity:** 140 beds across 10 wards
