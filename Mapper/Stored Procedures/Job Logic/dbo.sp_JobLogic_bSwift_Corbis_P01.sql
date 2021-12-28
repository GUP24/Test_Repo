CREATE PROCEDURE [stage].[sp_JobLogic_bSwift_Corbis_P01]
(
	@intClientID		as int,
	@intJobID			as int,
	@intSystemID		as int,
	@intJobRunLogID		as int,
	@intTestMode		as int,
	@intAuditMode		as int,
	@intTrackChanges	as int
)

AS

/******************************************************************
Purpose :	This proc will perform custom logic for the Corbis P01

Returns :   None

Authors :	Jeremy Gannaway		10/23/2013

History: Tanner Kibler 11/16/2015
Added PlanID 174014 to Provider Cost and Dependent sections. No other changes.	

Notes:

*******************************************************************/

DECLARE @intError				int
DECLARE @varMessage				varchar(255)
DECLARE @varSPName				varchar(50)
DECLARE @varStoredProc			varchar(200)
DECLARE @varLogMsg				varchar(500)
DECLARE @vcRegValue				varchar(255)
DECLARE @intArchiveLoadLogID	int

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
 SET  @intTestMode   = 1
 SET  @intAuditMode  = 0
 SET  @intTrackChanges = 0
*/

BEGIN TRY

Set @varSPName = 'sp_JobLogic_bSwift_Corbis_P01'

/*************************************************************************
 Map Provider Cost and Benefit Dependent waives for Medical Plans
*************************************************************************/
SET @varLogMsg = 'Map Provider Cost and Benefit Dependent waives for Medical Plans'

UPDATE D
SET Field19 = CASE
		WHEN Field16 IS NOT NULL AND Field18 IS NOT NULL 
		THEN CONVERT(DECIMAL(38,2), Field16) + CONVERT(DECIMAL(38,2), Field18)
		ELSE COALESCE(Field16, Field18) END,
	Field15 = CASE
		WHEN KeyField2 IN ('94536','106558','106559','174014') AND Field10 <> '12/31/9999' THEN 'WAIV'
		ELSE Field15 END
FROM DataIOGenericbSwift D
WHERE D.mapJobID = @intJobID
	AND mapRecordType = 'EE'
	
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

/*************************************************************************
 Populate Dependent Info
*************************************************************************/
SET @varLogMsg = 'Populate Dependent Info'

SELECT
	 D.KeyField1
	,D.KeyField2
	,D.KeyField3 
	,CASE DE.RelationCode 
		WHEN '7' THEN 'S'
		WHEN '8' THEN 'P'
		WHEN '18' THEN 'C'
	 END as RelationCode
	,DE.NameFirst
	,DE.NameLast
	,CONVERT(VARCHAR, DE.BirthDate, 101) as BirthDate
	,ROW_NUMBER() OVER (PARTITION BY DE.SubscriberID, D.KeyField2, D.KeyField3 ORDER BY DE.BirthDate, DE.NameFirst) as rn
INTO #tmp
FROM DataIOGenericBSWIFT D
	INNER JOIN DataIOMember DE
		ON D.mapJobID = DE.mapJobID
		AND D.KeyField1 = DE.SubscriberID
	INNER JOIN DataIOMemberCoverage COV
		ON DE.mapJobID = COV.mapJobID
		AND DE.MemberID = COV.MemberID
		AND COV.SubscriberID = D.KeyField1
		AND COV.PlanID = D.KeyField2
		AND COV.BenefitID = D.KeyField3
WHERE D.mapJobID = @intJobID
	AND D.mapRecordType = 'EE'
	AND D.KeyField2 IN ('94536','106558','106559','174014')
	AND D.Field15 <> 'EE'
	AND DE.RelationCode <> '1'
	AND ISNULL(COV.CoverageEndDate, '12/31/9999') > GETDATE()

UPDATE D
SET Field25 = DEPs.RelationCode,
	Field26 = DEPs.NameFirst,
	Field27 = DEPs.NameLast,
	Field28 = DEPs.BirthDate
FROM DataIOGenericbSwift D
	INNER JOIN #tmp DEPs
		ON D.KeyField1 = DEPs.KeyField1
		AND D.KeyField2 = DEPs.KeyField2
		AND D.KeyField3 = DEPs.KeyField3
WHERE D.mapJobID = @intJobID
	AND D.mapRecordType = 'EE'
	AND DEPs.rn = 1

UPDATE D
SET Field29 = DEPs.RelationCode,
	Field30 = DEPs.NameFirst,
	Field31 = DEPs.NameLast,
	Field32 = DEPs.BirthDate
FROM DataIOGenericbSwift D
	INNER JOIN #tmp DEPs
		ON D.KeyField1 = DEPs.KeyField1
		AND D.KeyField2 = DEPs.KeyField2
		AND D.KeyField3 = DEPs.KeyField3
WHERE D.mapJobID = @intJobID
	AND D.mapRecordType = 'EE'
	AND DEPs.rn = 2

UPDATE D
SET Field33 = DEPs.RelationCode,
	Field34 = DEPs.NameFirst,
	Field35 = DEPs.NameLast,
	Field36 = DEPs.BirthDate
FROM DataIOGenericbSwift D
	INNER JOIN #tmp DEPs
		ON D.KeyField1 = DEPs.KeyField1
		AND D.KeyField2 = DEPs.KeyField2
		AND D.KeyField3 = DEPs.KeyField3
WHERE D.mapJobID = @intJobID
	AND D.mapRecordType = 'EE'
	AND DEPs.rn = 3

UPDATE D
SET Field37 = DEPs.RelationCode,
	Field38 = DEPs.NameFirst,
	Field39 = DEPs.NameLast,
	Field40 = DEPs.BirthDate
FROM DataIOGenericbSwift D
	INNER JOIN #tmp DEPs
		ON D.KeyField1 = DEPs.KeyField1
		AND D.KeyField2 = DEPs.KeyField2
		AND D.KeyField3 = DEPs.KeyField3
WHERE D.mapJobID = @intJobID
	AND D.mapRecordType = 'EE'
	AND DEPs.rn = 4

UPDATE D
SET Field41 = DEPs.RelationCode,
	Field42 = DEPs.NameFirst,
	Field43 = DEPs.NameLast,
	Field44 = DEPs.BirthDate
FROM DataIOGenericbSwift D
	INNER JOIN #tmp DEPs
		ON D.KeyField1 = DEPs.KeyField1
		AND D.KeyField2 = DEPs.KeyField2
		AND D.KeyField3 = DEPs.KeyField3
WHERE D.mapJobID = @intJobID
	AND D.mapRecordType = 'EE'
	AND DEPs.rn = 5

UPDATE D
SET Field45 = DEPs.RelationCode,
	Field46 = DEPs.NameFirst,
	Field47 = DEPs.NameLast,
	Field48 = DEPs.BirthDate
FROM DataIOGenericbSwift D
	INNER JOIN #tmp DEPs
		ON D.KeyField1 = DEPs.KeyField1
		AND D.KeyField2 = DEPs.KeyField2
		AND D.KeyField3 = DEPs.KeyField3
WHERE D.mapJobID = @intJobID
	AND D.mapRecordType = 'EE'
	AND DEPs.rn = 6

UPDATE D
SET Field49 = DEPs.RelationCode,
	Field50 = DEPs.NameFirst,
	Field51 = DEPs.NameLast,
	Field52 = DEPs.BirthDate
FROM DataIOGenericbSwift D
	INNER JOIN #tmp DEPs
		ON D.KeyField1 = DEPs.KeyField1
		AND D.KeyField2 = DEPs.KeyField2
		AND D.KeyField3 = DEPs.KeyField3
WHERE D.mapJobID = @intJobID
	AND D.mapRecordType = 'EE'
	AND DEPs.rn = 7

UPDATE D
SET Field53 = DEPs.RelationCode,
	Field54 = DEPs.NameFirst,
	Field55 = DEPs.NameLast,
	Field56 = DEPs.BirthDate
FROM DataIOGenericbSwift D
	INNER JOIN #tmp DEPs
		ON D.KeyField1 = DEPs.KeyField1
		AND D.KeyField2 = DEPs.KeyField2
		AND D.KeyField3 = DEPs.KeyField3
WHERE D.mapJobID = @intJobID
	AND D.mapRecordType = 'EE'
	AND DEPs.rn = 8

UPDATE D
SET Field57 = DEPs.RelationCode,
	Field58 = DEPs.NameFirst,
	Field59 = DEPs.NameLast,
	Field60 = DEPs.BirthDate
FROM DataIOGenericbSwift D
	INNER JOIN #tmp DEPs
		ON D.KeyField1 = DEPs.KeyField1
		AND D.KeyField2 = DEPs.KeyField2
		AND D.KeyField3 = DEPs.KeyField3
WHERE D.mapJobID = @intJobID
	AND D.mapRecordType = 'EE'
	AND DEPs.rn = 9

UPDATE D
SET Field61 = DEPs.RelationCode,
	Field62 = DEPs.NameFirst,
	Field63 = DEPs.NameLast,
	Field64 = DEPs.BirthDate
FROM DataIOGenericbSwift D
	INNER JOIN #tmp DEPs
		ON D.KeyField1 = DEPs.KeyField1
		AND D.KeyField2 = DEPs.KeyField2
		AND D.KeyField3 = DEPs.KeyField3
WHERE D.mapJobID = @intJobID
	AND D.mapRecordType = 'EE'
	AND DEPs.rn = 10

UPDATE D
SET Field65 = DEPs.RelationCode,
	Field66 = DEPs.NameFirst,
	Field67 = DEPs.NameLast,
	Field68 = DEPs.BirthDate
FROM DataIOGenericbSwift D
	INNER JOIN #tmp DEPs
		ON D.KeyField1 = DEPs.KeyField1
		AND D.KeyField2 = DEPs.KeyField2
		AND D.KeyField3 = DEPs.KeyField3
WHERE D.mapJobID = @intJobID
	AND D.mapRecordType = 'EE'
	AND DEPs.rn = 11

UPDATE D
SET Field69 = DEPs.RelationCode,
	Field70 = DEPs.NameFirst,
	Field71 = DEPs.NameLast,
	Field72 = DEPs.BirthDate
FROM DataIOGenericbSwift D
	INNER JOIN #tmp DEPs
		ON D.KeyField1 = DEPs.KeyField1
		AND D.KeyField2 = DEPs.KeyField2
		AND D.KeyField3 = DEPs.KeyField3
WHERE D.mapJobID = @intJobID
	AND D.mapRecordType = 'EE'
	AND DEPs.rn = 12

UPDATE D
SET Field73 = DEPs.RelationCode,
	Field74 = DEPs.NameFirst,
	Field75 = DEPs.NameLast,
	Field76 = DEPs.BirthDate
FROM DataIOGenericbSwift D
	INNER JOIN #tmp DEPs
		ON D.KeyField1 = DEPs.KeyField1
		AND D.KeyField2 = DEPs.KeyField2
		AND D.KeyField3 = DEPs.KeyField3
WHERE D.mapJobID = @intJobID
	AND D.mapRecordType = 'EE'
	AND DEPs.rn = 13

UPDATE D
SET Field77 = DEPs.RelationCode,
	Field78 = DEPs.NameFirst,
	Field79 = DEPs.NameLast,
	Field80 = DEPs.BirthDate
FROM DataIOGenericbSwift D
	INNER JOIN #tmp DEPs
		ON D.KeyField1 = DEPs.KeyField1
		AND D.KeyField2 = DEPs.KeyField2
		AND D.KeyField3 = DEPs.KeyField3
WHERE D.mapJobID = @intJobID
	AND D.mapRecordType = 'EE'
	AND DEPs.rn = 14

UPDATE D
SET Field81 = DEPs.RelationCode,
	Field82 = DEPs.NameFirst,
	Field83 = DEPs.NameLast,
	Field84 = DEPs.BirthDate
FROM DataIOGenericbSwift D
	INNER JOIN #tmp DEPs
		ON D.KeyField1 = DEPs.KeyField1
		AND D.KeyField2 = DEPs.KeyField2
		AND D.KeyField3 = DEPs.KeyField3
WHERE D.mapJobID = @intJobID
	AND D.mapRecordType = 'EE'
	AND DEPs.rn = 15

UPDATE D
SET Field85 = DEPs.RelationCode,
	Field86 = DEPs.NameFirst,
	Field87 = DEPs.NameLast,
	Field88 = DEPs.BirthDate
FROM DataIOGenericbSwift D
	INNER JOIN #tmp DEPs
		ON D.KeyField1 = DEPs.KeyField1
		AND D.KeyField2 = DEPs.KeyField2
		AND D.KeyField3 = DEPs.KeyField3
WHERE D.mapJobID = @intJobID
	AND D.mapRecordType = 'EE'
	AND DEPs.rn = 16

UPDATE D
SET Field89 = DEPs.RelationCode,
	Field90 = DEPs.NameFirst,
	Field91 = DEPs.NameLast,
	Field92 = DEPs.BirthDate
FROM DataIOGenericbSwift D
	INNER JOIN #tmp DEPs
		ON D.KeyField1 = DEPs.KeyField1
		AND D.KeyField2 = DEPs.KeyField2
		AND D.KeyField3 = DEPs.KeyField3
WHERE D.mapJobID = @intJobID
	AND D.mapRecordType = 'EE'
	AND DEPs.rn = 17

UPDATE D
SET Field93 = DEPs.RelationCode,
	Field94 = DEPs.NameFirst,
	Field95 = DEPs.NameLast,
	Field96 = DEPs.BirthDate
FROM DataIOGenericbSwift D
	INNER JOIN #tmp DEPs
		ON D.KeyField1 = DEPs.KeyField1
		AND D.KeyField2 = DEPs.KeyField2
		AND D.KeyField3 = DEPs.KeyField3
WHERE D.mapJobID = @intJobID
	AND D.mapRecordType = 'EE'
	AND DEPs.rn = 18

UPDATE D
SET Field97 = DEPs.RelationCode,
	Field98 = DEPs.NameFirst,
	Field99 = DEPs.NameLast,
	Field100 = DEPs.BirthDate
FROM DataIOGenericbSwift D
	INNER JOIN #tmp DEPs
		ON D.KeyField1 = DEPs.KeyField1
		AND D.KeyField2 = DEPs.KeyField2
		AND D.KeyField3 = DEPs.KeyField3
WHERE D.mapJobID = @intJobID
	AND D.mapRecordType = 'EE'
	AND DEPs.rn = 19

UPDATE D
SET Field101 = DEPs.RelationCode,
	Field102 = DEPs.NameFirst,
	Field103 = DEPs.NameLast,
	Field104 = DEPs.BirthDate
FROM DataIOGenericbSwift D
	INNER JOIN #tmp DEPs
		ON D.KeyField1 = DEPs.KeyField1
		AND D.KeyField2 = DEPs.KeyField2
		AND D.KeyField3 = DEPs.KeyField3
WHERE D.mapJobID = @intJobID
	AND D.mapRecordType = 'EE'
	AND DEPs.rn = 20
	
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

/*************************************************************************
 Map EPC Benefit Dependent Values
*************************************************************************/
SET @varLogMsg = 'Map EPC Benefit Dependent Values'

UPDATE D
SET Field15 = 'EPC'
FROM DataIOGenericbSwift D
	INNER JOIN #tmp DEPs
		ON D.KeyField1 = DEPs.KeyField1
		AND D.KeyField2 = DEPs.KeyField2
		AND D.KeyField3 = DEPs.KeyField3
WHERE D.mapJobID = @intJobID
	AND DEPs.RelationCode = 'P'
	AND Field15 = 'EEF'	

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

DROP TABLE #tmp

END TRY

BEGIN CATCH
	--Get the SP Name
	Select @varSPName = OBJECT_NAME(@@PROCID)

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