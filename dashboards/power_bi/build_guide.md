# Power BI build guide

A build kit for Power BI Desktop (Windows). A finished `.pbix` file is not included. The working dashboard in this repository is [`student_retention_dashboard.html`](../student_retention_dashboard.html).

## 1. Load

Get data > Blank query > Advanced editor, and change the folder path:

```powerquery
let
    Source = Csv.Document(Binary.Decompress(File.Contents("C:\student-retention-renewal-analysis\data\processed\students.csv.gz"), Compression.GZip), [Delimiter = ",", Encoding = 65001, QuoteStyle = QuoteStyle.Csv]),
    Headers = Table.PromoteHeaders(Source, [PromoteAllScalars = true]),
    Typed = Table.TransformColumnTypes(Headers, {{"joined_date", type date}, {"renewal_known", Int64.Type}, {"renewed", Int64.Type}, {"stopped", Int64.Type}, {"completed_21d", Int64.Type}, {"risk_score", Int64.Type}, {"lessons_left", Int64.Type}, {"lessons_completed", Int64.Type}, {"days_to_first_lesson", type number}, {"revenue_usd", type number}, {"lessons_bought", Int64.Type}}, "en-US")
in
    Typed
```

## 2. Model

Create the `Date` table from [`measures.dax`](measures.dax), mark it as a date table and relate `Date[Date]` to `students[joined_date]`.

## 3. Pages

| Page | Visuals |
|---|---|
| Overview | Cards for each measure, First Renewal Rate by `cohort_quarter` |
| Early start | First Renewal Rate by `completed_21d`, and by `delay_band` with `start_delay_reason` as legend |
| Risk score | Did Not Renew % by `risk_score` with `cohort_year` as legend |
| Call list | Table filtered to `risk_score` of 3 or more and one purchase |

## 4. Check your build

| Measure, all students | Expected |
|---|---:|
| Students | 7,183 |
| First Renewal Rate | 57.6% |
| Quick Start % | 67.7% |
| Stopped with Lessons Left % | 33.0% |
