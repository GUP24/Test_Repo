Create Procedure stage.sp_TCS_JobLogic_NortonHealthCare_CLI_Historical
						(
							@intClientID		as int,
							@intJobID		as int,
							@intSystemID		as int,
							@intJobRunLogID		as int,
							@intTestMode		as int,
							@intAuditMode		as int,
							@intTrackChanges	as int
						)


As
Begin

/******************************************************************
Purpose	:	This Proc will run job-specific logic for Norton Healthcare CLI
		Registrion feed to Unum

Inputs	:	ClientID
		JobID
		TestMode
		AuditMode
		TrackChanges
		
Returns	:	None

Authors	:	Larry Huse 5/4/17 - QC #207378

History	:	

Notes	:	

*******************************************************************/

Declare	@intError				int
Declare	@varMessage				varchar(255)
Declare	@varSPName				varchar(50)

Declare @varStoredProc				varchar(200)
Declare @varLogMsg				varchar(500)
Declare @vcRegValue				varchar(255)
Declare @dteRunDate				DateTime
Declare @dteReportingPeriodStart		DateTime
Declare @dteReportingPeriodEnd			DateTime
Declare @key					varchar(30)

DECLARE @intCountOfDetailRecords 		int

/*
	DECLARE	@intClientID		int
	DECLARE	@intJobID		int
	DECLARE	@intJobRunLogID		int
	DECLARE	@intTestMode		int
	DECLARE	@intAuditMode		int
	DECLARE	@intTrackChanges	int

	SET 	@intClientID		= 22056
	SET	@intJobID 		= 3336
	SET	@intJobRunLogID		= -1
	SET	@intTestMode 		= 1
	SET	@intAuditMode		= 0
	SET	@intTrackChanges	= 0
*/


Set @varStoredProc	= OBJECT_NAME(@@PROCID)	

create table #RunLogIDs
(
	mapJobRunLogID int
)

insert into #RunLogIDs
select distinct mapJobRunLogID
from archiveDataIOGenericCLIhistory
where mapjobid = @intJobID

create table #RunLogIDsWithRunDate
(
	mapfileloadlogid int,
	RunDate datetime,
	FinishDate datetime
)

insert into #RunLogIDsWithRunDate
select dbo.mapjobslog.mapfileloadlogid,
	min(dbo.mapjobslog.DataChangeDate),
	max(dbo.mapjobslog.DataChangeDate)
from dbo.mapjobslog
	inner join #RunLogIDs
		on dbo.mapjobslog.mapfileloadlogid = #RunLogIDs.mapJobRunLogID
where dbo.mapJobsLog.mapJobsID = @intJobID
group by dbo.mapjobslog.mapfileloadlogid

Set @varLogMsg = 'Inserting historical records'	


insert into dbo.DataIOGenericCLI
	 ([mapDataChangeDate],
	[mapJobID],
	[mapJobRunLogID],
	[mapDirectionFlag],
	[mapSystemID],
	[mapClientID],
	[mapRecordType],
	[mapActionCode],
	[KeyField1],
	[KeyField2],
	[KeyField3],
	[Field1],
	[Field2],
	[Field3],
	[Field4],
	[Field5],
	[Field6],
	[Field7],
	[Field8],
	[Field9]
)
SELECT DISTINCT
	Getdate(),
	@intJobID,
	@intJobRunLogID,
	0,
	@intSystemID,
	@intClientID,
	mapRecordType,
	mapActionCode,
	KeyField1,
	KeyField2,
	KeyField3,
	Field1,
	Field2,
	Field3,
	Field4,
	Field5,
	Field6,
	Field7,
	Field8,
	#RunLogIDS.RunDate
FROM
	archiveDataIOGenericCLIhistory
		inner join #RunLogIDs
			on archiveDataIOGenericCLIhistory.mapJobRunLogID = #RunLogIDS.mapFileLoadLogID
WHERE
	mapJobID = @intJobID
AND	mapErrorCode IS NULL
AND	mapActionCode IS NOT NULL

and mapJobRunLogID = @intJobRunLogID

union

SELECT DISTINCT
	Getdate(),
	@intJobID,
	@intJobRunLogID,
	0,
	@intSystemID,
	@intClientID,
	mapRecordType,
	mapActionCode,
	KeyField1,
	KeyField2,
	KeyField3,
	Field1,
	Field2,
	Field3,
	Field4,
	Field5,
	Field6,
	Field7,
	Field8,
	#RunLogIDS.RunDate
FROM
	archiveDataIOGenericCLIhistory
		inner join #RunLogIDsWithRunDate
			on mapfileloadlogid = @intJobRunLogID
			
WHERE
	mapJobID = @intJobID
AND	mapErrorCode IS NULL
AND	mapActionCode IS NOT NULL

and mapArchiveEndDate > FinishDate
and mapArchiveBeginDate <= RunDate

If @@ERROR != 0
BEGIN
	Set @intError = 1
	Goto ERRORHANDLER
END


EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

drop table #RunLogIDs
drop table #RunLogIDsWithRunDate



RETURN

ErrorHandler:
	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



	-- Store the Error Message in the var
	Select @varMessage =
		Case @intError
			When 1 Then 'Error: There was a problem with ' + @varLogMsg + '.'
			Else 'General Error at ' + Cast(@intError as varchar)
		End

	--This will Raise the Error with the SP Name :: Error Message Set Above
	Set	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	
	/*************************************************************************
		Log Error and Conclude Job Logging to mapDataProcessorMonitor
	*************************************************************************/
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, 'Error', @varMessage, 0, 0
	
	
	RaisError(@varMessage, 16, 1)

	Return

End

go
dba.stagetodbo
go
