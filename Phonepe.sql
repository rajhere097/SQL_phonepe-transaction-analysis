use raj;

select * from phonepe;

-- 1. Write a query to calculate the success rate of UPI transactions per state per day.

select state, (cast(txn_datetime as date)) as per_day, count(*) as count_all,
sum(case when status='SUCCESS' then 1 else 0 end) as sum_count,
round(sum(case when status='SUCCESS' then 1 else 0 end) * 100/ count(*), 2) as success_rate
from phonepe
group by state, per_day;

--  2. Identify users who made transactions in three or more different cities within a month.

select user_id, month(cast(txn_datetime as date)) as months,
count(distinct(city)) as city_count
from phonepe
group by user_id, months
having count(distinct(city)) >=3;

--  3. From a transaction table, calculate the average transaction amount during peak hours (6 PM to 10 PM).

select * from phonepe;

select date_format(time(txn_datetime), '%r') as format_12_hrs,
avg(amount) as average
from phonepe
where time(txn_datetime) between '18:00:00' and '21:59:59'
group by format_12_hrs;


-- 4. Create a query to find merchants who had more than 5 failed transactions in a row.
select merchant_id, count(status) as c
from phonepe
where status = 'FAILED'
group by merchant_id
having count(status) > 5;


-- 5 Find users whose transaction count increased by more than 200% compared to the previous day.
select * from phonepe;

with txn as 
(select user_id, date(txn_datetime) as day_txn, count(transaction_id) as current_count
from phonepe
group by user_id, day_txn),
previous_day as
(select user_id, day_txn, current_count, lag(current_count, 1) over(partition by user_id order by day_txn) as previous_day_count
from txn),
 percentage as 
(select user_id, day_txn, current_count, previous_day_count, 
round((current_count - previous_day_count) * 100/ previous_day_count, 2) as growth_percentage
from previous_day)
select * from percentage
where growth_percentage > 200;

-- 6  Find the top 5 cities by total UPI transaction volume (amount) per month
with citywise as 
(select city, monthname(cast(txn_datetime as date)) as months, count(*) as transaction_count
from phonepe
group by city, months),
monthwise as
(select city, months, transaction_count,
rank() over(partition by months order by transaction_count desc) as rn
from citywise)
select * from 
monthwise
where rn in (1,2,3,4,5);


-- 7 Calculate average transaction amount for every 2-hour time window how to do it

select floor(hour(txn_datetime)/2) as 'two hours window', avg(amount) as average_amount
from phonepe
group by floor(hour(txn_datetime)/2);

-- Identify “loyal” users who transacted in the same city on at least 10 different days
select * from phonepe;

select user_id, city, count(distinct(date(txn_datetime))) as count_dates
from phonepe
group by user_id, city
having count_dates > 10;

-- Find merchants whose average successful transaction amount is at least 3× higher than their average failed transaction amount

select merchant_id, 
avg(case when status='SUCCESS' then amount else 0 end),
avg(case when status='FAILED' then amount else 0 end)
from phonepe
group by merchant_id
having avg(case when status='SUCCESS' then amount else 0 end) > 3 * avg(case when status='FAILED' then amount else 0 end);

select * from phonepe;

-- Find users who made transactions with more than 5 different merchants in a single day

select user_id, date(txn_datetime) as day, count(distinct(merchant_id)) as count_merchant
from phonepe
group by user_id, day
having count(distinct(merchant_id)) > 5;


-- Calculate the daily or weekly UPI transaction success rate per state.

select date(txn_datetime) as day, week(txn_datetime) as weekly, state,
sum(case when status = 'SUCCESS' then 1 else 0 end) as total_sucess, count(status) as count_all,
(sum(case when status = 'SUCCESS' then 1 else 0 end) * 100/ count(status)) as sucess_rate
from phonepe
group by state, date(txn_datetime), week(txn_datetime);


-- Identify users who have transacted in multiple different cities within a month.

select user_id, monthname(txn_datetime) as month_name, count(distinct(city)) as city_count
from phonepe
group by user_id, monthname(txn_datetime)
having count(distinct(city)) > 1;

/* Determine users who have consistently made payments over a specific period 
(e.g., at least one payment every week for the last 6 weeks). */

select user_id, count(distinct(week(txn_datetime))) from phonepe
where date(txn_datetime) > current_date() - interval 42 day
group by user_id
having count(distinct(week(txn_datetime))) = 6;

-- Identify merchants who have received payments from a large number of unique customers.

select merchant_id, count(distinct(user_id)) as unique_customer_count
from phonepe
group by merchant_id
order by count(distinct(user_id)) desc
limit 5;

-- Identify merchants whose total transaction amount is above the average merchant transaction amount in their respective city

select t.merchant_id, t.amount from phonepe t where t.amount > 
(select avg(p.amount)
from phonepe p
where p.city = t.city);

-- Find users who have made payments on a certain number of distinct days within a month.
select user_id, monthname(txn_datetime) as month_name, count(distinct(date(txn_datetime))) as unique_days
from phonepe
group by user_id, monthname(txn_datetime);

-- Identify users who made at least one transaction every day for the last 10 days.

select user_id, count(distinct(date(txn_datetime))) as count_transaction from phonepe
where date(txn_datetime) > date_sub(current_date(), interval 10 day)
group by user_id
having count(distinct(date(txn_datetime))) = 10;

-- Retrieve the first and latest payment date for each merchant. 

select merchant_id, min(date(txn_datetime)) as firstdate,
max(date(txn_datetime)) as lastdate
from phonepe
group by merchant_id;

-- Extract the Nth transaction of every user.

with n_trans as
(select user_id, amount, date(txn_datetime) as txn_date,
row_number() over(partition by user_id order by date(txn_datetime)) as rn
from phonepe)
select * from n_trans
where rn = 3;


-- Find the top N users or merchants based on total transaction value or number of transactions within a given period.

with n_merchant as
(select merchant_id, sum(amount) as sumtotal, monthname(txn_datetime) as month_name,
dense_rank() over(partition by monthname(txn_datetime) order by sum(amount) desc) as rn
from phonepe
group by merchant_id, monthname(txn_datetime))
select * from n_merchant
where rn = 5;