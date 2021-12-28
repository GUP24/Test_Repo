create procedure stage.sp_CustomTrackChange_Plansource_V01_Trusts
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
Purpose :

Returns : None

Authors : Jeremy Gannaway		06/12/2015		QC# 203178

History :

Notes :

*******************************************************************/

DECLARE @varStoredProc	varchar(200)
DECLARE @varLogMsg		varchar(500)
DECLARE @vcRegValue		varchar(255)
DECLARE @varSPName		varchar(200)
DECLARE @varMessage		varchar(200)
DECLARE @dtRunDate		datetime

/*
 DECLARE @intClientID  int
 DECLARE @intJobID   int
 DECLARE @intJobRunLogID int
 DECLARE @intTestMode  int
 DECLARE @intAuditMode  int
 DECLARE @intTrackChanges int

 SET  @intClientID  = 99999
 SET  @intJobID   = 3995
 SET  @intJobRunLogID = -1
 SET  @intTestMode  = 0
 SET  @intAuditMode  = 0
 SET  @intTrackChanges = 1
*/

SET @varStoredProc = 'sp_CustomTrackChange_Plansource_V01_Trusts'

BEGIN TRY
IF (@intTrackChanges=1)
BEGIN

	SELECT 1 
	FROM DataIOGenericPlanSource 
	WHERE mapJobID = @intJobID 
		AND mapRecordType = 'D' 
		AND ISNULL(Field4, '') = ''

	/*************************************************************************
	  Use previous ClientID mapping if current is blank
	  -This may happen if someone moves to direct bill, which will move them to
	   a JBCN which will not be in the mapJobDataConfig table because JBCNs are
	   system-generated identifiers that we cannot keep up with
	*************************************************************************/
	SET @varLogMsg = 'Create Temp Table With Archive Data'
	
	SELECT KeyField1, KeyField2, KeyField3, Field4 INTO #tmpArchive
	FROM ArchiveDataIOGenericPlanSource
	WHERE mapJobID = @intJobID
		AND mapRecordType = 'D'
	
	SET @varLogMsg = @varLogMsg + ' (' + CONVERT(VARCHAR, @@ROWCOUNT) + ' rows)'
	CREATE NONCLUSTERED INDEX IDX_t ON #tmpArchive (KeyField1, KeyField2, KeyField3) INCLUDE (Field4)
	EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg
	
	SET @varLogMsg = 'Use previous ClientID mapping if current is blank'

	UPDATE D
	SET Field4 = AD.Field4
	FROM DataIOGenericPlanSource D
		LEFT JOIN #tmpArchive AD
			ON D.KeyField1 = AD.KeyField1
			AND D.KeyField2 = AD.KeyField2
			AND D.KeyField3 = AD.KeyField3
	WHERE D.mapJobID = @intJobID
		 AND D.mapRecordType = 'D'
		 AND ISNULL(D.Field4, '') = ''

	SET @varLogMsg = @varLogMsg + ' (' + CONVERT(VARCHAR, @@ROWCOUNT) + ' rows)'
	EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg	

	/*************************************************************************
	  Error Out Terms
	*************************************************************************/
	SET @varLogMsg = 'Error Out Terms'

	UPDATE D
	SET mapErrorCode = 98
	FROM DataIOGenericPlanSource D
	WHERE D.mapJobId = @intJobID		
		AND D.mapActionCode = 'T'

	SET @varLogMsg = @varLogMsg + ' (' + CONVERT(VARCHAR, @@ROWCOUNT) + ' rows)'
	EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

	DROP TABLE #tmpArchive
END

END TRY
BEGIN CATCH
   --Get the SP Name
   SELECT @varSPName = OBJECT_NAME(@@PROCID)

   -- Store the Error Message in the var
   SELECT @varMessage = ERROR_MESSAGE()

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
