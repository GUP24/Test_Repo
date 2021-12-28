Create Procedure stage.sp_CustomTrackChange_bSwift_RockyMountainCollege_eEnroll2_E02 (
	@intClientID		as int,
	@intJobID			as int,
	@intJobRunLogID		as int,
	@intTestMode		as int,
	@intAuditMode		as int,
	@intTrackChanges	as int)

As Begin

/******************************************************************
Purpose :

Returns : None

Authors : Larry Huse 2/21/18 - TASK0197488

History	:

Notes	:

*******************************************************************/

	Declare @varStoredProc	varchar(200)
	Declare @varLogMsg		varchar(500)
	Declare @vcRegValue		varchar(255)
	Declare @varSPName		varchar(200)
	Declare @varMessage		varchar(200)
	Declare @varCount		Int
	Declare @RunDate		DateTime
	Declare	@sRunDate		VarChar(8)
	declare @ClaimReceivedStartDateString varchar(255)
	declare @ClaimReceivedStartDate datetime
	declare @SelfInsuredClaimReceivedStartDateString varchar(255)
	declare @SelfInsuredClaimReceivedStartDate datetime
	declare @FirstFileTransferDate datetime   
	declare @SelfInsuredPolicyID varchar(255)
	declare @FullyInsuredPolicyID varchar(255)

	/*
	 DECLARE @intClientID		int
	 DECLARE @intJobID			int
	 DECLARE @intJobRunLogID	int
	 DECLARE @intTestMode		int
	 DECLARE @intAuditMode		int
	 DECLARE @intTrackChanges	int

	 SET  @intClientID		= 22054
	 SET  @intJobID			= 3060
	 SET  @intJobRunLogID	= -1
	 SET  @intTestMode		= 0
	 SET  @intAuditMode		= 0
	 SET  @intTrackChanges	= 1
	*/

	SELECT @varStoredProc = OBJECT_NAME(@@PROCID)

	Begin Try


	SET @varLogMsg = 'Update Map Error Codes for terminated records added back'


declare @MemberID varchar(50),
		@PolicyNumber varchar(20),
		@Division varchar(10),
		@Class varchar(20),
		@MapErrorCode int,
		@MapRecordID int

create table #ArchiveData
(
	MemberID		varchar(50),
	PolicyNumber	varchar(20),
	Division		varchar(10),
	Class			varchar(20),
	MapErrorCode	int
)

insert into #ArchiveData
select distinct MemberID,
	PolicyNumber,
	Division,
	Class,
	MapErrorCode
from archiveDataIOeEnrollV3 a
where mapjobid = @intJobID
and MapErrorCode is not null
and exists (select *
			from DataIOeEnrollV3 v3
			where v3.mapJobID = a.mapJobID
			and v3.memberid = a.memberid
			and v3.policynumber = a.policynumber
			and v3.division = a.division
			and v3.class = a.class
			and v3.mapActionCode = 't')


DECLARE enrollCursor CURSOR
READ_ONLY
FOR 
select MemberID,
	PolicyNumber,
	Division,
	Class,
	mapErrorCode
from #ArchiveData


OPEN enrollCursor

FETCH NEXT FROM enrollCursor INTO @MemberID, @PolicyNumber, @Division, @Class, @MapErrorCode
WHILE (@@fetch_status <> -1)
BEGIN
	IF (@@fetch_status <> -2)
	BEGIN
		select top 1 @MapRecordID = mapRecordID
		from DataIOeEnrollV3
		where mapJobID = @intJobID
		and MemberID = @MemberID
		and policyNumber = @PolicyNumber
		and Division = @Division
		and Class = @Class
		and mapActionCode = 'T'
		and mapErrorCode is null

		update DataIOeEnrollV3
		set mapErrorCode = @MapErrorCode
		where mapRecordID = @MapRecordID
		and mapJobID = @intJobID



	END
	FETCH NEXT FROM enrollCursor INTO @MemberID, @PolicyNumber, @Division, @Class, @MapErrorCode
END

CLOSE enrollCursor
DEALLOCATE enrollCursor

drop table #ArchiveData


	EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg
	


	End Try

	Begin Catch
	   --Get the SP Name
	   SELECT @varSPName = OBJECT_NAME(@@PROCID)

	   -- Store the Error Message in the var
	   Select @varMessage = ERROR_MESSAGE()

	   --This will Raise the Error with the SP Name :: Error Message Set Above
	   Set @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')

	   /*************************************************************************
		Log Error and Conclude Job Logging to mapDataProcessorMonitor
		*************************************************************************/
	   EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, 'Error', @varMessage, 0 ,0

	   RAISERROR(@varMessage, 16, 1)
	End Catch
End

go
dba.stagetodbo
go
