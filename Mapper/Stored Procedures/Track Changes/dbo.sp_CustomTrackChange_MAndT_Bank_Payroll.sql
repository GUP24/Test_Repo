create procedure stage.sp_CustomTrackChange_MAndT_Bank_Payroll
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

Authors : Larry Huse 10/26/15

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

 SET  @intClientID  = 20023
 SET  @intJobID   = 3703
 SET  @intJobRunLogID = -1
 SET  @intTestMode  = 0
 SET  @intAuditMode  = 0
 SET  @intTrackChanges = 1
*/

SET @varStoredProc = object_name(@@procid)

BEGIN TRY
IF (@intTrackChanges=1)
BEGIN

	/******************************************************************
	  Get Run Date
	*******************************************************************/
	SET @varLogMsg = 'Get Run Date'

	EXEC sp_mapGetDBRegValue	@intClientID,
								@intJobID,
								'JobRunDate',
								@vcRegValue OUTPUT

	IF (@vcRegValue IS NULL OR ISDATE(@vcRegValue) = 0)
	BEGIN
		SET @dtRunDate = GETDATE()
	END
	ELSE
	BEGIN
		SET @dtRunDate = CONVERT(datetime, @vcRegValue)
	END

	SELECT @varLogMsg = @varLogMsg + ' - ' + CONVERT(VARCHAR, @dtRunDate, 120)
	EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

	--/*************************************************************************
	--  Maintain Closed Date
	--  -If status changes from Open -> Closed set Field78 to RunDate
	--  -Else If status changes from Closed -> Open clear out Field78
	--  -Else If status is Closed on a New Record set Field78 to RunDate
	--  -Else set Field78 to whatever is in the archive
	--*************************************************************************/
	--SET @varLogMsg = 'Create Temp Table With Archive Data'
	
	--SELECT KeyField1, KeyField2, Field5, Field14, Field51 INTO #tmpArchive
	--FROM ArchiveDataIOGeneric 
	--WHERE mapJobID = @intJobID
	--	AND mapRecordType IN ('STD','PAR')
	
	--SET @varLogMsg = @varLogMsg + ' (' + CONVERT(VARCHAR, @@ROWCOUNT) + ' rows)'
	--CREATE NONCLUSTERED INDEX IDX_t ON #tmpArchive (KeyField1, KeyField2) INCLUDE (Field5, Field14, Field51)
	--EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg
	
	--SET @varLogMsg = 'Maintain Closed Date'

	--UPDATE D
	--SET Field51 =
	--	CASE 
	--		WHEN D.mapRecordType = 'STD' THEN
	--		CASE
	--			WHEN AD.Field14 = 'Open' AND D.Field14 = 'Closed' THEN CONVERT(VARCHAR, CONVERT(DATE, @dtRunDate))
	--			WHEN AD.Field14 = 'Closed' AND D.Field14 = 'Open' THEN NULL				
	--			WHEN AD.Field14 IS NULL AND D.Field14 = 'Closed' THEN CONVERT(VARCHAR, CONVERT(DATE, @dtRunDate))
	--			ELSE AD.Field51
	--		END
	--		WHEN D.mapRecordType = 'PAR' THEN
	--		CASE
	--			WHEN AD.Field5 = 'Open' AND D.Field5 = 'Closed' THEN CONVERT(VARCHAR, CONVERT(DATE, @dtRunDate))
	--			WHEN AD.Field5 = 'Closed' AND D.Field5 = 'Open' THEN NULL
	--			WHEN AD.Field5 IS NULL AND D.Field5 = 'Closed' THEN CONVERT(VARCHAR, CONVERT(DATE, @dtRunDate))
	--			ELSE AD.Field51
	--		END
	--	END
	--FROM DataIOGeneric D
	--	LEFT JOIN #tmpArchive AD
	--		ON D.KeyField1 = AD.KeyField1
	--			and D.KeyField2 = AD.KeyField2 
	--WHERE D.mapJobID = @intJobID
	--	 AND D.mapRecordType IN ('STD','PAR')

	--SET @varLogMsg = @varLogMsg + ' (' + CONVERT(VARCHAR, @@ROWCOUNT) + ' rows)'
	--EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg
	
	/*************************************************************************
	  Error Out Terms
	*************************************************************************/
	SET @varLogMsg = 'Error Out Terms'

	UPDATE D
	SET mapErrorCode = 98
	FROM DataIOGeneric D
	WHERE D.mapJobId = @intJobID		
		AND D.mapActionCode = 'T'

	SET @varLogMsg = @varLogMsg + ' (' + CONVERT(VARCHAR, @@ROWCOUNT) + ' rows)'
	EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

	/*************************************************************************
	  Error Out Closed Claims
	  -If current status is Closed and Field51 is older than 1 year, error out
	  
	  Added mapping for Field52 to ensure this record gets archived with the
	  mapErrorCode. Standard archive logic won't update an archive record if
	  the mapErrorCode is the only thing that changes.
	*************************************************************************/
	SET @varLogMsg = 'Error Out Closed Claims (STD)'

	UPDATE D
	SET mapErrorCode = 90,
		Field52 = CONVERT(VARCHAR, CONVERT(DATE, @dtRunDate))
	FROM DataIOGeneric D
	WHERE D.mapJobId = @intJobID		
		AND D.mapRecordType IN ('STD')
		AND D.mapErrorCode IS NULL
		--AND D.Field14 = 'Closed' 
		and D.Field51 is not null
		AND DATEDIFF(DAY, CONVERT(DATE, D.Field51), @dtRunDate) >= 365

	SET @varLogMsg = @varLogMsg + ' (' + CONVERT(VARCHAR, @@ROWCOUNT) + ' rows)'
	EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

	SET @varLogMsg = 'Error Out Closed Claims (PAR)'
	
	UPDATE D
	SET mapErrorCode = 90,
		Field52 = CONVERT(VARCHAR, CONVERT(DATE, @dtRunDate))
	FROM DataIOGeneric D
	WHERE D.mapJobId = @intJobID		
		AND D.mapRecordType IN ('PAR')
		AND D.mapErrorCode IS NULL
		--AND D.Field5 = 'Closed' 
		and D.Field51 is not null
		AND DATEDIFF(DAY, CONVERT(DATE, D.Field52), @dtRunDate) >= 365

	SET @varLogMsg = @varLogMsg + ' (' + CONVERT(VARCHAR, @@ROWCOUNT) + ' rows)'
	EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

	SET @varLogMsg = 'Update Has Approved-Thru Date Changed (PAR)'

	update D
	set Field14 = case
					WHEN ISNULL(D.Field13,'') = ISNULL(A.Field13,'')
						then ''
					else
						'Y'
				end
	FROM DataIOGeneric D
	INNER JOIN ArchiveDataIOGeneric A
			ON D.mapJobID = A.mapJobID
			AND D.KeyField1 = A.KeyField1
			AND D.KeyField2 = A.KeyField2
			AND D.KeyField3 = A.KeyField3		
	WHERE D.mapJobID = @intJobID
		AND D.mapErrorCode IS NULL
		AND D.mapActionCode IS NOT NULL
		AND D.mapRecordType = 'PAR'

	SET @varLogMsg = @varLogMsg + ' (' + CONVERT(VARCHAR, @@ROWCOUNT) + ' rows)'
	EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg


	/*************************************************************************
	  STD Record Mapping - Map Change Indicator
	*************************************************************************/
	SET @varLogMsg = 'STD Record Mapping - Map Change Indicator'

	UPDATE D
	SET Field21 = '*'
	FROM DataIOGeneric D
	WHERE D.mapJobId = @intJobID
		AND D.mapRecordType = 'STD'
		AND D.mapActionCode IN ('C','N')

	SET @varLogMsg = @varLogMsg + ' (' + CONVERT(VARCHAR, @@ROWCOUNT) + ' rows)'
	EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg
	
	/*************************************************************************
	  PAR Record Mapping - Map Change Indicator
	*************************************************************************/
	SET @varLogMsg = 'PAR Record Mapping - Map Change Indicator'
	
	UPDATE D
	SET Field17 = '*'
	FROM DataIOGeneric D
	WHERE D.mapJobId = @intJobID
		AND D.mapRecordType = 'PAR'
		AND D.mapActionCode IN ('C','N')

	SET @varLogMsg = @varLogMsg + ' (' + CONVERT(VARCHAR, @@ROWCOUNT) + ' rows)'
	EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

	/*************************************************************************
	  Mark Fields That Changed On STD Records
	*************************************************************************/
	SET @varLogMsg = 'Mark Fields That Changed On STD Records'

	INSERT INTO DataIOGeneric 
	(	
		 [mapJobID]            
		,[mapJobRunLogID]            
		,[mapDirectionFlag]            
		,[mapSystemID]            
		,[mapClientID]            
		,[mapRecordType]            
		,[mapActionCode]            
		,[mapErrorCode]            
	          
		,[KeyField1]            
		,[KeyField2]            
		,[KeyField3]            
		,Field4
		,Field5
		,Field6
		,Field7
		,Field8
		,Field9
		,Field10
		,Field11
		,Field12
		,Field13
		,Field14
		,Field15
		,Field16
		,Field17
		,Field18
		,Field20

	)
	SELECT DISTINCT @intJobID							-- [mapJobID]            
		,@intJobRunLogID								-- [mapJobRunLogID]            
		,0												-- [mapDirectionFlag]            
		,D.mapSystemID									-- [mapSystemID]            
		,@intClientID									-- [mapClientID]            
		,'STDC'											-- [mapRecordType]            
		,NULL											-- [mapActionCode]            
		,NULL											-- [mapErrorCode]
	
		,D.KeyField1
		,D.KeyField2
		,'STDC'			
		,CASE WHEN ISNULL(D.Field4,'') = ISNULL(A.Field4,'')   THEN '' ELSE 'C' END
		,CASE WHEN ISNULL(D.Field5,'') = ISNULL(A.Field5,'')   THEN '' ELSE 'C' END
		,CASE WHEN ISNULL(D.Field6,'') = ISNULL(A.Field6,'')   THEN '' ELSE 'C' END
		,CASE WHEN ISNULL(D.Field7,'') = ISNULL(A.Field7,'')   THEN '' ELSE 'C' END
		,CASE WHEN ISNULL(D.Field8,'') = ISNULL(A.Field8,'')   THEN '' ELSE 'C' END
		,CASE WHEN ISNULL(D.Field9,'') = ISNULL(A.Field9,'')   THEN '' ELSE 'C' END
		,CASE WHEN ISNULL(D.Field10,'') = ISNULL(A.Field10,'')   THEN '' ELSE 'C' END
		,CASE WHEN ISNULL(D.Field11,'') = ISNULL(A.Field11,'')   THEN '' ELSE 'C' END
		,CASE WHEN ISNULL(D.Field12,'') = ISNULL(A.Field12,'')   THEN '' ELSE 'C' END
		,CASE WHEN ISNULL(D.Field13,'') = ISNULL(A.Field13,'')   THEN '' ELSE 'C' END
		,CASE WHEN ISNULL(D.Field14,'') = ISNULL(A.Field14,'')   THEN '' ELSE 'C' END
		,CASE WHEN ISNULL(D.Field15,'') = ISNULL(A.Field15,'')   THEN '' ELSE 'C' END
		,CASE WHEN ISNULL(D.Field16,'') = ISNULL(A.Field16,'')   THEN '' ELSE 'C' END
		,CASE WHEN ISNULL(D.Field17,'') = ISNULL(A.Field17,'')   THEN '' ELSE 'C' END
		,CASE WHEN ISNULL(D.Field18,'') = ISNULL(A.Field18,'')   THEN '' ELSE 'C' END
		,CASE WHEN ISNULL(D.Field20,'') = ISNULL(A.Field20,'')   THEN '' ELSE 'C' END

	FROM DataIOGeneric D
	INNER JOIN ArchiveDataIOGeneric A
			ON D.mapJobID = A.mapJobID
			AND D.KeyField1 = A.KeyField1
			AND D.KeyField2 = A.KeyField2
			AND D.KeyField3 = A.KeyField3		
	WHERE D.mapJobID = @intJobID
		AND D.mapErrorCode IS NULL
		AND D.mapActionCode IS NOT NULL
		AND D.mapRecordType = 'STD'

	SET @varLogMsg = @varLogMsg + ' (' + CONVERT(VARCHAR, @@ROWCOUNT) + ' rows)'
	EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

	/*************************************************************************
	  Mark Fields That Changed On PAR Records
	*************************************************************************/
	SET @varLogMsg = 'Mark Fields That Changed On PAR Records'

	INSERT INTO DataIOGeneric 
	(	
		 [mapJobID]            
		,[mapJobRunLogID]            
		,[mapDirectionFlag]            
		,[mapSystemID]            
		,[mapClientID]            
		,[mapRecordType]            
		,[mapActionCode]            
		,[mapErrorCode]            
	          
		,[KeyField1]            
		,[KeyField2]            
		,[KeyField3]            
		,Field4
		,Field5
		,Field6
		,Field7
		,Field8
		,Field9
		,Field10
		,Field11
		,Field12
		,Field13
		,Field14
		,Field16

	)
	SELECT DISTINCT @intJobID							-- [mapJobID]            
		,@intJobRunLogID								-- [mapJobRunLogID]            
		,0												-- [mapDirectionFlag]            
		,D.mapSystemID									-- [mapSystemID]            
		,@intClientID									-- [mapClientID]            
		,'PARC'											-- [mapRecordType]            
		,NULL											-- [mapActionCode]            
		,NULL											-- [mapErrorCode]
	
		,D.KeyField1
		,D.KeyField2
		,'PARC'		
		,CASE WHEN ISNULL(D.Field4,'') = ISNULL(A.Field4,'')   THEN '' ELSE 'C' END
		,CASE WHEN ISNULL(D.Field5,'') = ISNULL(A.Field5,'')   THEN '' ELSE 'C' END
		,CASE WHEN ISNULL(D.Field6,'') = ISNULL(A.Field6,'')   THEN '' ELSE 'C' END
		,CASE WHEN ISNULL(D.Field7,'') = ISNULL(A.Field7,'')   THEN '' ELSE 'C' END
		,CASE WHEN ISNULL(D.Field8,'') = ISNULL(A.Field8,'')   THEN '' ELSE 'C' END
		,CASE WHEN ISNULL(D.Field9,'') = ISNULL(A.Field9,'')   THEN '' ELSE 'C' END
		,CASE WHEN ISNULL(D.Field10,'') = ISNULL(A.Field10,'')   THEN '' ELSE 'C' END
		,CASE WHEN ISNULL(D.Field11,'') = ISNULL(A.Field11,'')   THEN '' ELSE 'C' END
		,CASE WHEN ISNULL(D.Field12,'') = ISNULL(A.Field12,'')   THEN '' ELSE 'C' END
		,CASE WHEN ISNULL(D.Field13,'') = ISNULL(A.Field13,'')   THEN '' ELSE 'C' END
		,CASE WHEN ISNULL(D.Field14,'') = ISNULL(A.Field14,'')   THEN '' ELSE 'C' END
		,CASE WHEN ISNULL(D.Field16,'') = ISNULL(A.Field16,'')   THEN '' ELSE 'C' END

	FROM DataIOGeneric D
	INNER JOIN ArchiveDataIOGeneric A
			ON D.mapJobID = A.mapJobID
			AND D.KeyField1 = A.KeyField1
			AND D.KeyField2 = A.KeyField2
			AND D.KeyField3 = A.KeyField3		
	WHERE D.mapJobID = @intJobID
		AND D.mapErrorCode IS NULL
		AND D.mapActionCode IS NOT NULL
		AND D.mapRecordType = 'PAR'

	SET @varLogMsg = @varLogMsg + ' (' + CONVERT(VARCHAR, @@ROWCOUNT) + ' rows)'
	EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

	--DROP TABLE #tmpArchive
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
