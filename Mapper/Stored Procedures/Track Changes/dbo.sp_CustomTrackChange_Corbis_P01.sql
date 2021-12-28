create procedure stage.sp_CustomTrackChange_Corbis_P01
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

Returns : 

Authors : Jeremy Gannaway		10/23/2013

History:

Notes:

*******************************************************************/

DECLARE @varStoredProc   varchar(200)
DECLARE @varLogMsg    varchar(500)
DECLARE @vcRegValue    varchar(255)
DECLARE @varSPName  varchar(200)
DECLARE @varMessage  varchar(200)
DECLARE @iRowCount INT
/*
 DECLARE @intClientID  int
 DECLARE @intJobID   int
 DECLARE @intJobRunLogID  int
 DECLARE @intTestMode  int
 DECLARE @intAuditMode  int
 DECLARE @intTrackChanges int

 SET  @intClientID  = 7049
 SET  @intJobID    = 3161
 SET  @intJobRunLogID  = -1
 SET  @intTestMode   = 0
 SET  @intAuditMode  = 0
 SET  @intTrackChanges = 1
*/

BEGIN TRY
SET @varStoredProc = 'sp_CustomTrackChange_Corbis_P01'

IF (@intTrackChanges=1)
BEGIN
	/*************************************************************************
	 Update Old Medical PlanID Record
	*************************************************************************/
	SET @varLogMsg = 'Update Old Medical PlanID Record'
	
	UPDATE OldMed
	SET mapActionCode = 'C',
		mapErrorCode = NULL,
		Field10 = CONVERT(VARCHAR, DATEADD(DAY, -1, CONVERT(DATETIME, NewMed.Field9)), 101)
	FROM DataIOGenericBSWIFT NewMed
		INNER JOIN DataIOGenericBSWIFT OldMed
			ON NewMed.mapJobID = OldMed.mapJobID
			AND NewMed.KeyField1 = OldMed.KeyField1
			AND NewMed.KeyField3 = OldMed.KeyField3
	WHERE NewMed.mapJobID = @intJobID
		AND NewMed.KeyField3 = '99'		
		AND NewMed.mapActionCode = 'A'
		AND OldMed.mapActionCode = 'T'
	
	EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg
	
	/*************************************************************************
	 Map Transaction Type
	*************************************************************************/
	SET @varLogMsg = 'Map Transaction Type'
	
	UPDATE D
	SET Field2= CASE
					WHEN mapActionCode IN ('A','C') AND KeyField2 IN ('94537','94539','107767','107768') THEN
					CASE
						WHEN CONVERT(DATETIME, Field10) <= DATEADD(dd, 31, CONVERT(DATE, GETDATE())) THEN 'D'
						ELSE mapActionCode
					END
					WHEN mapActionCode IN ('A','C') AND Field10 <> '12/31/9999' THEN 'D'
					ELSE mapActionCode 
				END
	FROM DataIOGenericBSWIFT D
	WHERE D.mapJobID = @intJobID
		AND D.mapRecordType = 'EE'
		AND D.mapErrorCode IS NULL
	
	EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg
	
	/*************************************************************************
	 Error Out Terms For Full Files
	*************************************************************************/
	SET @varLogMsg = 'Error Out Terms For Full Files'
	
	IF((SELECT COUNT(*) FROM ArchiveDataIOGenericBSWIFTHistory WHERE mapJobID = @intJobID) > 0)
	BEGIN	
		UPDATE D
		SET mapErrorCode = 95
		FROM DataIOGenericBSWIFT D
		WHERE mapJobID = @intJobID
			AND mapRecordType = 'EE'
			AND Field2 = 'D'
	END
	
	EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg
	
	/*************************************************************************
	 Map 378 Fields
	*************************************************************************/
	SET @varLogMsg = 'Map 378 Fields'

	UPDATE D
	SET Field8 = CASE 
					WHEN ElectionTypeCodeCount > 1 THEN '4COR' 
					ELSE ISNULL(C.BenefitPlanType, '4COR')
				 END,
		Field9 = CONVERT(VARCHAR, CoverageCostChangeDate, 101),
		Field10 = CONVERT(VARCHAR, DATEADD(DD, 30, CoverageCostChangeDate), 101),
		Field13 = CASE 
					WHEN ElectionTypeCodeCount > 1 THEN 'Correction' 
					ELSE ISNULL(C.BenefitPlanText, 'Correction')
				 END,
		mapActionCode = 'C'
	FROM DataIOGenericBSWIFT D
		INNER JOIN
		(
			SELECT 
				 KeyField1
				,MAX(ElectionTypeCode) as ElectionTypeCode
				,COUNT(DISTINCT(ElectionTypeCode)) as ElectionTypeCodeCount
				,MAX(CONVERT(DATETIME, Field9)) as CoverageCostChangeDate
				,MAX(CONVERT(DATETIME, Field10)) as CoverageEndDate				
			FROM DataIOGenericBSWIFT D
				INNER JOIN DataIOMemberCoverage MC
					ON D.mapJobID = MC.mapJobID
					AND D.KeyField1 = MC.MemberID
					AND D.KeyField2 = MC.PlanID
					AND D.KeyField3 = MC.BenefitID
			WHERE D.mapJobID = @intJobID
				AND D.mapRecordType = 'EE'
				AND D.mapActionCode IN ('A','C')
				AND D.mapErrorCode IS NULL
			GROUP BY KeyField1
		) x
			ON D.KeyField1 = x.KeyField1
		LEFT JOIN CarCorbis378AdjustmentReasons C
			ON x.ElectionTypeCode = C.ElectionTypeCode
	WHERE D.mapJobID = @intJobID
		AND D.mapRecordType = '378'
		AND D.mapErrorCode IS NULL

	EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg
	
	/*************************************************************************
	 Update Trailer Count
	*************************************************************************/
	SET @varLogMsg = 'Update Trailer Count'
	
	UPDATE D
	SET Field2 = (	SELECT COUNT(*)
					FROM DataIOGenericBSWIFT
					WHERE mapJobID = @intJobID
						AND mapActionCode IN ('A','C')
						AND mapRecordType IN ('EE','378')
						AND mapErrorCode IS NULL)
	FROM DataIOGenericBSWIFT D
	WHERE mapJobID = @intJobID
		AND mapRecordType = 'T'
	
	EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg	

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
