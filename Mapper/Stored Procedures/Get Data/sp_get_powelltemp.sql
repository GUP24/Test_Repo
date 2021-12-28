
create procedure stage.[sp_get_powelltemp]	
(
@mapJobID as varchar(10)
)

as

BEGIN

DECLARE @intmapJobID int

/**set @intmapJobID = Convert(int,@strmapJobID)**/

--create table #Powell_Larry 
--(
--mapJobId int,
--FirstName varchar (100),
--MiddleName varchar (100),
--LastName varchar (100)
--)
--Insert into #Powell_Larry
Select mapjobid,
FirstName,
MiddleName,
LastName
from dbo.Temp_Powell
--where mapjobid = 5431888 
--where mapjobid = cast(@strmapJobID AS int) */
where mapjobid = Convert(int,@mapJobID) 

--Select mapjobid,
--FirstName,
--MiddleName,
--LastName
--from #Powell_Larry


--drop #Powell_Larry

END


go
dba.stagetodbo
go
