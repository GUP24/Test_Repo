


CREATE procedure [dbo].[MEM_JobMapExceptionsToGroups]


as

BEGIN


create table #ExceptionIDList (ExceptionID int)

declare @recordCount int,@recordPosition int, @groupID int, @systemID int, @sqlString nvarchar(max)

--Grab our list to process
select cast(GroupID as int) GroupID, SystemID,ExceptionQuery
into #Mem_Group
from MEM_Group
where ExceptionQuery is not null

--Add Identity
alter table #Mem_Group Add recordPosition int identity(1,1)

select @recordPosition = 1, @recordCount = COUNT(*) from #Mem_Group

--Begin Loop
while (@recordPosition <= @recordCount)
begin

	--Grab our variables out of the temp table
	select	@groupID = groupID, @systemID = SystemID, @sqlString = ExceptionQuery
	from	#Mem_Group
	where	recordPosition = @recordPosition

	--Hydrate #ExceptionIDList
	EXECUTE sp_executesql @SQLString

	--Remove exceptions that are already mapped
	delete
	from #ExceptionIDList
	where ExceptionID in (select ExceptionID from MEM_ExceptionGroupMapping where GroupID = @groupID)
	
	--Remove exceptions that do not belong to the assigned system (should be filtered in query)
	delete el
	from #ExceptionIDList el
	join MEM_Exception e on el.ExceptionID = e.ExceptionID and e.SystemID <> @systemID
	
	--Insert the records into the ExceptionGroupMapping table
	insert into MEM_ExceptionGroupMapping (ExceptionID, GroupID)
	select ExceptionID, @groupID
	from #ExceptionIDList

	--Truncate table for next run
	Truncate Table #ExceptionIDList
	
	--Increment for loop
	set	@recordPosition = @recordPosition + 1
end
--End Loop

drop table #Mem_Group

drop table #ExceptionIDList 

END









go
dba.stagetodbo
go
