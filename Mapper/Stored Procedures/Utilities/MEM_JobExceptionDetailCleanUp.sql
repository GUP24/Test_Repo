

CREATE procedure [dbo].[MEM_JobExceptionDetailCleanUp]

as


--Find all DetailTypeID records that have been identified as bad data.
select DetailTypeID 
into #DetailTypeIDPurgeList
from MEM_luDetailType where 
DetailName in ('The remote name could not be resolved' 
	, 'Failed to change AllowLogons field for employer'
	, 'Failed to find the employer having employerid'
	, 'The underlying connection was closed'
	)
or DetailName like '%[0-9][0-9][0-9][0-9]%'
or DetailName like 'Error %' 
or DetailName like 'A network-related%' 
or DetailName like 'A transport-level error%' 
or DetailName like 'Violation of PRIMARY KEY constraint%' 
or DetailName like 'Could not%' 
or DetailName like '<%'
or DetailName like '--- Context%'

--Remove bad Detail Records from the ExceptionDetail table
delete from MEM_ExceptionDetail where DetailTypeID in (select detailtypeid from #DetailTypeIDPurgeList)

--Remove bad Detail Records from the lookup table
delete from MEM_luDetailType where DetailTypeID in (select detailtypeid from #DetailTypeIDPurgeList)

--Delete any duplicate detail records containing matching Data and DataType for the same Exception
delete ed
from MEM_ExceptionDetail ed
inner join (
	select ExceptionID,DetailID 
	from (
		select
		RANK() over (Partition by ed1.Exceptionid, ed1.DetailTypeID, ed1.DetailData Order By ed1.DetailID) rankvalue
		,* 
		from MEM_ExceptionDetail ed1
		where ed1.DetailTypeID not in (select DetailTypeID from MEM_luDetailType where DetailName = 'StackTrace')
		) as DataTable
	where RankValue > 1) dup
on ed.ExceptionID = dup.ExceptionID and ed.DetailID = dup.DetailID

--Remove all ExceptionDetail Messages that contain data 'ServerVariables:'
delete
from MEM_ExceptionDetail
where DetailTypeID in (select DetailTypeID from MEM_luDetailType where DetailName = 'Message')
and DetailData = 'ServerVariables:'

drop table #DetailTypeIDPurgeList


go
dba.stagetodbo
go
