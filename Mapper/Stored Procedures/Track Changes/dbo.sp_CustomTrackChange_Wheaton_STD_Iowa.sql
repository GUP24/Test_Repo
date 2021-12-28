create procedure stage.sp_CustomTrackChange_Wheaton_STD_Iowa
(
	@intClientID		as int,
	@intJobID			as int,
	@intJobRunLogID		as int,
	@intTestMode		as int,
	@intAuditMode		as int,
	@intTrackChanges	as int
)


AS

/******************************************************************
Purpose : This Proc will run job-specific Track Change Logic for Wheaton STD Iowa File (Job 2801)

Returns : None

Authors :	Gaye Finn			01/1/2013

History	:	G Finn								QC# 176565
			-Modified to Change Column Order
			
			Jeremy Gannaway		08/19/2013		QC# 181326
			-Modified logic
Notes	:

*******************************************************************/

DECLARE @varStoredProc	varchar(200)
DECLARE @varLogMsg		varchar(500)
DECLARE @vcRegValue		varchar(255)
DECLARE @varSPName		varchar(200)
DECLARE @varMessage		varchar(200)
DECLARE @iRowCount		INT

/*
 DECLARE @intClientID  int
 DECLARE @intJobID   int
 DECLARE @intJobRunLogID  int
 DECLARE @intTestMode  int
 DECLARE @intAuditMode  int
 DECLARE @intTrackChanges int

 SET  @intClientID  = 2030
 SET  @intJobID    = 2713
 SET  @intJobRunLogID  = -1
 SET  @intTestMode   = 0
 SET  @intAuditMode  = 0
 SET  @intTrackChanges = 0
*/

BEGIN TRY

Set @varStoredProc = OBJECT_NAME(@@PROCID)

IF (@intTrackChanges=1)
BEGIN
	/***************************************************************************
	 Get Last Pay Rate on File
	****************************************************************************/
	SET @varLogMsg = 'Get Last Pay Rate on File'
	
	SELECT DISTINCT KeyField1 as ClaimID, Field24 INTO #tmpPRs
	FROM ArchiveDataIOGenericBAS
	WHERE mapJobID = @intJobID
		AND mapRecordType = 'PY'

	EXEC sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg
	
	/***************************************************************************
	 Set Pay Rate For Claims On Previous Reports
	 
	 In the job logic, we set the PayRate using the Record 8 data if the Date
	 Of Last Salary Change is less than the Disability Date (otherwise we leave 
	 blank).  This takes care of new claims showing on the file.  For claims that
	 have already been on the file we check below to see if the Date of Last
	 Salary Change is greater than the Disability Date.  If it is we set the PayRate
	 to the previous value in the Archive, otherwise we use the value determined
	 in the job logic (see first sentence above).
	****************************************************************************/
	SET @varLogMsg = 'Set Pay Rate For Claims On Previous Reports'

	UPDATE D
	SET Field24 = CASE 
		WHEN CONVERT(DATETIME, D.Field25) > CONVERT(DATETIME, D.Field10) --Date Of Last Salary Change GT Disability Date
		THEN t.Field24
		ELSE D.Field24
	END
	FROM DataIOGenericBAS D
		INNER JOIN #tmpPRs t
			ON D.KeyField1 = t.ClaimID
	WHERE D.mapJobID = @intJobID
		AND D.mapRecordType = 'PY'

	EXEC sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg
END

END TRY
BEGIN CATCH

	--Get the SP Name
	SELECT @varSPName = OBJECT_NAME(@@PROCID)

	-- Store the Error Message in the var
	SELECT @varMessage = 'Error Number is:' + + Cast(ERROR_NUMBER()  as varchar) + ';Error Message is: ' + ERROR_MESSAGE() + ';Error At Line:' + Cast(ERROR_LINE()  as varchar)

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')

	/*************************************************************************
	Log Error and Conclude Job Logging to mapDataProcessorMonitor
	*************************************************************************/
	EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, 'Error', @varMessage, 0 ,0
	
	RAISERROR(@varMessage, 16, 1)

END CATCH;

go
dba.stagetodbo
go
