/*
select * from employers where employerkey = '15'
select distinct ProductPlanStartDate from nextyearproducts where employersid = 15
select count(*) from nextyearpersoncoverage where employersid = 15
*/

declare @emp int, @ppsd varchar(50)
set @emp = 15
set @ppsd = '1/1/2007'

exec Rollover_Main @emp, @ppsd
--exec RollOver_CleanNextYearTables @emp, @ppsd



--PPP management

select *
from personprofileprocessing
where processflag = 0
and employersid = 1

select *
from costprocessing
where statusflag = 0
and employersid = 1

/*
begin transaction

update	ppp
set	ProcessFlag = 5
from 	personprofileprocessing ppp
where 	processflag = 0
and 	employersid = @emp

update 	cp
set 	statusflag = 5
from 	costprocessing cp
where 	statusflag = 0
and 	employersid = @emp

--commit
--rollback

*/

/*
select *
from campustask
where taskid = 26

-- PPP on
exec stp_M_CampusTaskPPP  1, -12

-- PPP off
exec stp_M_CampusTaskPPP  0, -12

*/