-- Synthetic aggregate only. Replace path with local CSV file.
SELECT site, eligible, completed, not_done, unobserved,
       completed / NULLIF(eligible, 0) AS toy_ratio
FROM read_csv_auto('aggregate.csv')
ORDER BY site;
-- Expected demo-a: 10,6,2,2,0.60; demo-b: 12,9,1,2,0.75
