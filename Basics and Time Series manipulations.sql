-- create the table
DROP table if exists retail_sales;
CREATE table retail_sales
(
sales_month date
,naics_code varchar
,kind_of_business varchar
,reason_for_null varchar
,sales decimal
)
;

-- populate the table with data from the csv file. Download the file locally before completing this step
COPY retail_sales 
FROM '/Users/namanvasudeva/Data/Documents/TO DO/Practice SQL/1/us_retail_sales.csv' -- change to the location you saved the csv file
DELIMITER ','
CSV HEADER
;

-- Getting the feel of the table
select *  from retail_sales rs ;

-- select the data for retail and food services
SELECT sales_month ,sales
FROM retail_sales rs
WHERE kind_of_business = 'Retail and food services sales, total';

-- Analyzing the sales data further for the same kind of business
SELECT date_part('year', sales_month) as sales_year,
sum(sales) as sales
FROM retail_sales rs
WHERE kind_of_business ='Retail and food services sales, total'
GROUP BY 1
order by sales_year;

-- Analysing the sales actross leasure activities
SELECT date_part('year',sales_month) as sales_year,
kind_of_business,
sum(sales) as sales
FROM retail_sales
WHERE kind_of_business in ('Book stores','Sporting goods stores','Hobby, toy, and game stores')
GROUP BY 1,2
order by 1,2;


-- Analysing time with seasonality


-- Analysing the sales for Men's and Women's Clothing Stores

SELECT sales_month,kind_of_business,sales
FROM retail_sales
WHERE kind_of_business in ('Men''s clothing stores','Women''s clothing stores') order by 1,2;

-- Analysing the sales based on year for the above categories

SELECT date_part('year',sales_month) as sales_year,
kind_of_business,
Sum(sales) as sales
FROM retail_sales
WHERE kind_of_business in ('Men''s clothing stores','Women''s clothing stores')
GROUP BY 1,2
ORDER BY 1,2;

--Pivoting the data for further analysis

SELECT date_part('year',sales_month) as sales_year,
sum(case when kind_of_business= 'Women''s clothing stores'
	then sales
	end) as womens_sales,
sum(case when kind_of_business= 'Men''s clothing stores'
	then sales
	end) as mens_sales
FROM retail_sales rs 
WHERE rs.kind_of_business in ('Men''s clothing stores', 'Women''s clothing stores')
GROUP by 1
order by 1;

--Analysing the differene in sales before dec 2019
SELECT sales_year, womens_sales - mens_sales as womens_minus_mens, mens_sales - womens_sales as mens_minus_womens
FROM
	(SELECT date_part('year',sales_month) as sales_year,
		sum(case when kind_of_business ='Women''s clothing stores'
			then sales
			end) as womens_sales,
		sum (case when kind_of_business ='Men''s clothing stores'
			then sales
			end) as mens_sales
	FROM retail_sales rs
	WHERE kind_of_business in ('Men''s clothing stores','Women''s clothing stores')
	and sales_month <= '2019-12-01'
	GROUP BY 1
	ORDER BY 1
	) a;


--Analysing the difference in sales before Dec 2019 without using SubQuery
SELECT date_part('year',sales_month) as sales_year,
		sum(case when kind_of_business ='Women''s clothing stores'
			then sales
			end) as womens_sales,
		sum (case when kind_of_business ='Men''s clothing stores'
			then sales
			end) as mens_sales
	FROM retail_sales rs
	WHERE kind_of_business in ('Men''s clothing stores','Women''s clothing stores')
	and sales_month <= '2019-12-01'
	GROUP BY 1
	order by 1;


-- Analysing comparison of sales
select sales_year, womens_sales/mens_sales as womens_times_of_mens
from 
	(SELECT date_part('year',sales_month) as sales_year,
	sum(case when kind_of_business='Women''s clothing stores'
	then sales
	end) as womens_sales,
	sum(case when kind_of_business ='Men''s clothing stores'
	then sales
	end) as mens_sales
	FROM retail_sales
	WHERE kind_of_business in ('Men''s clothing stores','Women''s clothing stores')
	and sales_month <='2019-12-01'
	GROUP BY 1
	order by 1
	) a;

-- % Difference in sale in women and men store
SELECT sales_year,(womens_sales / mens_sales-1)*100 as women_pct_of_mens 
FROM
(
	select date_part('year',sales_month) as sales_year,
	sum(case when kind_of_business='Women''s clothing stores'
	then sales
	end) as womens_sales,
	sum(case when kind_of_business ='Men''s clothing stores'
	then sales
	end) as mens_sales
	FROM retail_sales
	WHERE kind_of_business in ('Men''s clothing stores','Women''s clothing stores')
	and sales_month <='2019-12-01'
	GROUP BY 1
	ORDER by 1
) a
;


-- Self Join
SELECT sales_month,kind_of_business,sales * 100 / total_sales as pc_total_sales
FROM
(
SELECT a.sales_month, a.kind_of_business, a.sales,
sum(b.sales) as total_sales
from retail_sales a 
join retail_sales b on a.sales_month=b.sales_month
and b.kind_of_business in ('Men''s clothing stores','Women''s clothing stores')
where a.kind_of_business in ('Men''s clothing stores','Women''s clothing stores')
group by 1,2,3
order by 1,2,3
) aa;

-- Same computation using window functions
SELECT sales_month,kind_of_business,sales, sum(sales) over (partition by sales_month) as total_sales,
sales * 100/ sum(sales) over (partition by sales_month) pct_total
from retail_sales
where kind_of_business in ('Men''s clothing stores','Women''s clothing stores');


-- percent of yearly sales each month using self join
SELECT sales_month,kind_of_business,sales * 100 / yearly_sales as pct_yearly
FROM
(
SELECT a.sales_month, a.kind_of_business, a.sales,
sum(b.sales) as yearly_sales
from retail_sales a 
join retail_sales b on 
	date_part('year',a.sales_month)=date_part('year',b.sales_month)
		and a.kind_of_business =b.kind_of_business 
		and b.kind_of_business in ('Men''s clothing stores','Women''s clothing stores')
where a.kind_of_business in ('Men''s clothing stores','Women''s clothing stores')
group by 1,2,3
order by 1,2,3
) aa;

-- percent of yearly sales each month using window function
SELECT sales_month,kind_of_business,sales, sum(sales) over (partition by date_part('year',sales_month), kind_of_business) as yearly_sales,
sales * 100/ sum(sales) over (partition by date_part('year',sales_month),kind_of_business) as pct_yearly
from retail_sales
where kind_of_business in ('Men''s clothing stores','Women''s clothing stores');


--Indexing to See Percent Change over Time
SELECT sales_year, sales,
first_value(sales) over (order by sales_year) as index_sales
FROM
(SELECT date_part('year',sales_month) as sales_year,
sum(sales) as sales
FROM retail_sales
WHERE kind_of_business ='Women''s clothing stores'
GROUP BY 1
) a
;


-- Finding % change from base year
SELECT sales_year, sales, (sales/first_value(sales) over (order by sales_year)-1)*100 as pct_from_index
FROM
(SELECT date_part('year',sales_month) as sales_year,
sum(sales) as sales
FROM retail_sales
WHERE kind_of_business ='Women''s clothing stores'
GROUP BY 1
) a
;

-- Indexing Men's and women's cloting stores
SELECT sales_year, kind_of_business, sales, (sales/first_value(sales) over (partition by kind_of_business order by sales_year)-1)*100 as pct_from_index
FROM
(SELECT date_part('year',sales_month) as sales_year, kind_of_business , SUM(sales) as sales
FROM retail_sales
WHERE kind_of_business in ('Men''s clothing stores','Women''s clothing stores')
and sales_month<='2019-12-31'
GROUP BY 1,2
order by 1,2
) a
;


-- Conducting time series analysis
SELECT a.sales_month,a.sales,b.sales_month as rolling_sales_month,b.sales as rolling_sales
FROM retail_sales a
JOIN retail_sales b
on a.kind_of_business = b.kind_of_business
and b.sales_month between a.sales_month - interval '11 months' and a.sales_month --Both dates will be inclusive
and b.kind_of_business ='Women''s clothing stores'
WHERE a.kind_of_business ='Women''s clothing stores'
and a.sales_month = '2019-12-01';
 
-- Aggregation in time series analysis
SELECT a.sales_month,a.sales,AVG(b.sales) as moving_avg, count(b.sales) as records_count
FROM retail_sales a
JOIN retail_sales b
on a.kind_of_business = b.kind_of_business
and b.sales_month between a.sales_month - interval '11 months' and a.sales_month --Both dates will be inclusive
and b.kind_of_business ='Women''s clothing stores'
WHERE a.kind_of_business ='Women''s clothing stores'
and a.sales_month >= '1993-01-01'
group by 1,2
order by 1;

-- Using Window Function for time series analysis
SELECT sales_month,avg(sales) over (order by sales_month
									rows between 11 preceding and current row) as moving_avg,
									count(sales)
							  over (order by sales_month
							  		rows between 11 preceding and current row) as records_count
FROM retail_sales rs WHERE rs.kind_of_business= 'Women''s clothing stores';

-- Creating Dim Date
DROP table if exists public.date_dim;

CREATE table public.date_dim
as
SELECT date::date
,to_char(date,'yyyymmdd')::int as date_key
,date_part('day',date)::int as day_of_month
,date_part('doy',date)::int as day_of_year
,date_part('dow',date)::int as day_of_week
,trim(to_char(date, 'Day')) as day_name
,trim(to_char(date, 'Dy')) as day_short_name
,date_part('week',date)::int as week_number
,to_char(date,'W')::int as week_of_month
,date_trunc('week',date)::date as week
,date_part('month',date)::int as month_number
,trim(to_char(date, 'Month')) as month_name
,trim(to_char(date, 'Mon')) as month_short_name
,date_trunc('month',date)::date as first_day_of_month
,(date_trunc('month',date) + interval '1 month' - interval '1 day')::date as last_day_of_month
,date_part('quarter',date)::int as quarter_number
,trim('Q' || date_part('quarter',date)::int) as quarter_name
,date_trunc('quarter',date)::date as first_day_of_quarter
,(date_trunc('quarter',date) + interval '3 months' - interval '1 day')::date as last_day_of_quarter
,date_part('year',date)::int as year 
,date_part('decade',date)::int * 10 as decade
,date_part('century',date)::int as centurys
FROM generate_series('1770-01-01'::date, '2030-12-31'::date, '1 day') as date
;

-- Fitering the data only from Jan to July

SELECT a.date, b.sales_month, b.sales
FROM date_dim a
JOIN
	(SELECT sales_month, sales
	FROM retail_sales
	WHERE kind_of_business ='Women''s clothing stores'
	and date_part('month',sales_month) in (1,7)
) b on b.sales_month between a.date - interval '11 months' and a.date
WHERE a.date = a.first_day_of_month
and a.date between '1993-01-01' and '2020-12-01';


 -- Selecting moving average

SELECT a.date
,avg(b.sales) as moving_avg
,count(b.sales) as records
FROM date_dim a
JOIN
(
	SELECT sales_month, sales
	FROM retail_sales
	WHERE kind_of_business ='Women''s clothing stores'
	and date_part('month',sales_month) in (1,7)
) b on b.sales_month between a.date - interval '11 months' and a.date
WHERE a.date = a.first_day_of_month
and a.date between '1993-01-01' and '2020-12-01'
GROUP BY 1
;

-- Selecting the moving average without using date dimention table
SELECT a.sales_month, avg(b.sales) as moving_avg
from
(
	SELECT distinct sales_month
	FROM retail_sales
	WHERE sales_month between '1993-01-01' and '2020-12-01'
) a
JOIN retail_sales b on b.sales_month between
	a.sales_month - interval '11 months' and a.sales_month
and b.kind_of_business ='Women''s clothing stores'
GROUP BY 1;



-- Calculating YTD Sales
SELECT sales_month, sales,sum(sales) 
	over (partition by date_part('year',sales_month)
	order by sales_month) as sales_ytd
FROM retail_sales
WHERE kind_of_business = 'Women''s clothing stores';


-- Calculating YTD Series using Self Join
SELECT a.sales_month, a.sales,sum(b.sales) as sales_ytd
FROM retail_sales a
JOIN retail_sales b on
	date_part('year',a.sales_month) = date_part('year',b.sales_month)
	and b.sales_month <= a.sales_month
and b.kind_of_business ='Women''s clothing stores'
WHERE a.kind_of_business='Women''s clothing stores'
GROUP BY 1,2;


-- Calculating lag month sales
SELECT kind_of_business, sales_month, sales, 
	lag(sales_month) over (partition by kind_of_business order by sales_month) as prev_month,
	lag(sales) over (partition by kind_of_business order by sales_month) as prev_month_sales
FROM retail_sales
WHERE kind_of_business ='Book stores';


-- Calculating % change in sales
SELECT kind_of_business, sales_month, sales, 
	(sales/ lag(sales) over (partition by kind_of_business order by sales_month)-1)*100 as per_growth_from_prev
FROM retail_sales
WHERE kind_of_business ='Book stores';


-- Calculating change in sales at YOY level
SELECT sales_year, yearly_sales,
	lag(yearly_sales) over (order by sales_year) as prev_year_sales,
	(yearly_sales / lag(yearly_sales) over (order by sales_year)-1) * 100 as pct_growth
FROM
(
	SELECT date_part('year',sales_month) as sales_year,
	sum(sales) as yearly_sales
	FROM retail_sales
	WHERE kind_of_business='Book stores'
	group by 1
) a;


-- Same time last year comparison
-- Using Date_Part with month
SELECT sales_month,date_part('month',sales_month)
FROM retail_sales
WHERE kind_of_business ='Book stores';


-- Using Date_Part and Lag together
SELECT sales_month,sales,
	lag(sales_month)
		over (partition by date_part('month',sales_month)
		order by sales_month) as prev_year_month,
	lag(sales) 
		over (partition by date_part('month',sales_month)
		order by sales_month) as prev_year_sales
FROM retail_sales
WHERE kind_of_business ='Book stores';


-- STLY Comparison
SELECT sales_month, sales,
	sales - lag(sales) over (partition by date_part('month', sales_month) order by sales_month) as absolute_diff,
    (sales / lag(sales) over (partition by date_part('month', sales_month) order by sales_month)-1)*100 as pct_diff
FROM retail_sales
WHERE kind_of_business ='Book stores';


-- Pivot for STLY comparison for 1992, 1993, 1994
SELECT date_part('month',sales_month) as month_number,
to_char(sales_month,'Month') as month_name,
	max(case when date_part('year',sales_month) = 1992 then sales end) as sales_1992,
	max(case when date_part('year',sales_month) = 1993 then sales end) as sales_1993,
	max(case when date_part('year',sales_month) = 1994 then sales end) as sales_1994
FROM retail_sales
WHERE kind_of_business ='Book stores'
and sales_month between '1992-01-01' and '1994-12-01'
GROUP BY 1,2
;


-- Comparing multiple years of data for same month
SELECT sales_month, sales,
	lag(sales,1) over (partition by date_part('month',sales_month) order by sales_month) as prev_sales_1,
	lag(sales,2) over (partition by date_part('month',sales_month) order by sales_month) as prev_sales_2,
	lag(sales,3) over (partition by date_part('month',sales_month) order by sales_month) as prev_sales_3
FROM retail_sales rs 
WHERE rs.kind_of_business = 'Book stores';


-- Comparing % change from last 3 years
SELECT sales_month,sales, sales / ((prev_sales_1 +prev_sales_2+prev_sales_3)/3)*100 as pct_of_3_prev
from
(
	SELECT sales_month, sales,
	lag(sales,1) over (partition by date_part('month', sales_month)
	order by sales_month) as prev_sales_1,
	lag(sales,2) over (partition by date_part('month',sales_month)
	order by sales_month) as prev_sales_2,
	lag(sales,3) over (partition by date_part('month', sales_month)
	order by sales_month) as prev_sales_3
FROM retail_sales rs 
WHERE rs.kind_of_business='Book stores'
) a;


-- Comparing % change from last 3 years using preceeding
SELECT sales_month, sales,(sales / avg(sales) over (partition by date_part('month',sales_month) order by sales_month
													rows between 3 preceding and 1 preceding))*100 as pct_of_prev_3
FROM retail_sales rs 
WHERE rs.kind_of_business ='Book stores';

