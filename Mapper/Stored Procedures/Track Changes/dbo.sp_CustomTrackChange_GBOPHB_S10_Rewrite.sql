create procedure stage.sp_CustomTrackChange_GBOPHB_S10_Rewrite
      (
       @intClientID    as int,
       @intJobID      as int,
       @intJobRunLogID  as int,
       @intTestMode    as int,
       @intAuditMode    as int,
       @intTrackChanges as int
      )


AS

/******************************************************************
Purpose : This Procedure will perform job specific updates as outlined below

Returns : None

Authors : P Killalea 03/Feb/2014

History : P Killalea 16/Apr/2014
    Added Code to update Miscfield2 and Miscfield3 per new ISD. QC#191421

    P Killalea 09/Jun/2014
    Removed Code which errors out Coverages > 72 days
    Added ROUND function to Misc2 and Misc3 update
    Update to MiscField1 to remove commas

    P Killalea 29/Jul/2014
    Added Event logic to this sp

    P Killalea 5/Sep/2014
    Added S Event logic for EmployeeBasicLIFEEffectiveDate
    Set MiscField's to NULL where BenefitID's aren't terming

    P Killalea 28/Oct/2014
    Added code to Error records where every amount is null QC 197568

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

 SET  @intClientID  = 7024
 SET  @intJobID    = 3339
 SET  @intJobRunLogID  = -1
 SET  @intTestMode   = 0
 SET  @intAuditMode  = 0
 SET  @intTrackChanges = 1
*/

BEGIN TRY
SET @varStoredProc = 'sp_CustomTrackChange_GBOPHB_S10_Rewrite'

IF (@intTrackChanges=1)
BEGIN

--------------------------------------------------------------------------------------
SET @varLogMsg = 'Update Location Code  for S, I Events Where the Location has changed'
--------------------------------------------------------------------------------------

UPDATE DataIOESO
SET MiscField1 = REPLACE(ARC.Field20,',','')
FROM DataIOESO ESO
INNER JOIN ArchiveDataIOGenericBSwift  ARC ON ARC.MapJobId=ESO.mapJobID AND ARC.KeyField2=ESO.MemberID
INNER JOIN DataIOGenericBSwift  GEN ON ARC.MapJobId=GEN.mapJobID AND ARC.KeyField1=GEN.KeyField1 AND ARC.KeyField2=GEN.KeyField2
WHERE
ESO.mapJobID=@intJobID  AND ESO.[Event] IN ('S','I')
AND ESO.mapActionCode IS NOT NULL  AND GEN.mapActionCode='C'

--------------------------------------------------------------------------------------
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg
--------------------------------------------------------------------------------------

--------------------------------------------------------------------------------------
SET @varLogMsg = 'Update Misc2'
--------------------------------------------------------------------------------------
--QC#191421
UPDATE ESO
SET MiscField2 = ROUND(REPLACE(CAST(ARC.MiscField11 AS DECIMAL(10,2)) - CAST(MC119.ChoiceAmt1 AS DECIMAL(10,2)),'-',''),0)
FROM DataIOESO ESO
INNER JOIN ArchiveDataIOESO ARC ON ARC.MapJobId=ESO.mapJobID AND ARC.MemberID=ESO.MemberID
INNER JOIN DataIOMemberCoverage MC119 ON MC119.MapJobId=ESO.mapJobID AND MC119.MemberID=ESO.MemberID AND MC119.BenefitID='119'
WHERE
ESO.mapJobID=@intJobID AND ESO.Event = 'S' AND ESO.mapActionCode IS NOT NULL
AND CAST(MC119.ChoiceAmt1 AS DECIMAL(16,2)) < CAST(ARC.MiscField11 AS DECIMAL(16,2))

UPDATE ESO
SET MiscField2 = NULL
FROM DataIOESO ESO
INNER JOIN ArchiveDataIOESO ARC ON ARC.MapJobId=ESO.mapJobID AND ARC.MemberID=ESO.MemberID
INNER JOIN DataIOMemberCoverage MC119 ON MC119.MapJobId=ESO.mapJobID AND MC119.MemberID=ESO.MemberID AND MC119.BenefitID='119'
WHERE
ESO.mapJobID=@intJobID AND ESO.Event = 'S' AND ESO.mapActionCode IS NOT NULL
AND CAST(MC119.ChoiceAmt1 AS DECIMAL(16,2)) >= CAST(ARC.MiscField11 AS DECIMAL(16,2))

--------------------------------------------------------------------------------------
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg
--------------------------------------------------------------------------------------

--------------------------------------------------------------------------------------
SET @varLogMsg = 'Update Misc3'
--------------------------------------------------------------------------------------
--QC#191421
UPDATE ESO
SET MiscField3 = ROUND(REPLACE(CAST(ARC.MiscField12 AS DECIMAL(10,2)) - CAST(MC9.ChoiceAmt1 AS DECIMAL(10,2)),'-',''),0)
FROM DataIOESO ESO
INNER JOIN ArchiveDataIOESO ARC ON ARC.MapJobId=ESO.mapJobID AND ARC.MemberID=ESO.MemberID
INNER JOIN DataIOMemberCoverage MC9 ON MC9.MapJobId=ESO.mapJobID AND MC9.MemberID=ESO.MemberID AND MC9.BenefitID='9'
WHERE
ESO.mapJobID=@intJobID AND ESO.Event = 'S' AND ESO.mapActionCode IS NOT NULL
AND CAST(MC9.ChoiceAmt1 AS DECIMAL(16,2)) < CAST(ARC.MiscField12 AS DECIMAL(16,2))

UPDATE ESO
SET MiscField3 = NULL
FROM DataIOESO ESO
INNER JOIN ArchiveDataIOESO ARC ON ARC.MapJobId=ESO.mapJobID AND ARC.MemberID=ESO.MemberID
INNER JOIN DataIOMemberCoverage MC9 ON MC9.MapJobId=ESO.mapJobID AND MC9.MemberID=ESO.MemberID AND MC9.BenefitID='9'
WHERE
ESO.mapJobID=@intJobID AND ESO.Event = 'S' AND ESO.mapActionCode IS NOT NULL
AND CAST(MC9.ChoiceAmt1 AS DECIMAL(16,2)) >= CAST(ARC.MiscField12 AS DECIMAL(16,2))

--------------------------------------------------------------------------------------
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg
--------------------------------------------------------------------------------------

--------------------------------------------------------------------------------------
SET @varLogMsg = 'Error Out new members or members with no event'
--------------------------------------------------------------------------------------

UPDATE DataIOESO
SET mapErrorCode= '99'
WHERE
mapJobID=@intJobID  AND
([Event] IS NULL  OR mapActionCode='A')

--------------------------------------------------------------------------------------
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg
--------------------------------------------------------------------------------------

--------------------------------------------------------------------------------------
SET @varLogMsg = 'Set EmployeeVolLIFECurrentElection to NULL where BenefitID 110 isnt terming'
--------------------------------------------------------------------------------------

UPDATE DI
SET EmployeeVolLIFECurrentElection = NULL
FROM DataIOESO DI
INNER JOIN DataIOMemberCoverage MC ON MC.MemberID = DI.MemberID AND MC.mapJobID = DI.mapJobID
WHERE
DI.Event IS NOT NULL AND DI.mapJobID = @intJobID AND MC.BenefitID = '110' AND ISNULL(MC.CoverageEndDate,'1/1/9999') >= GETDATE()

--------------------------------------------------------------------------------------
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg
--------------------------------------------------------------------------------------

--------------------------------------------------------------------------------------
SET @varLogMsg = 'Set SpouseVolLIFECurrentElection to NULL where BenefitID 111 isnt terming'
--------------------------------------------------------------------------------------

UPDATE DI
SET SpouseVolLIFECurrentElection = NULL
FROM DataIOESO DI
INNER JOIN DataIOMemberCoverage MC ON MC.MemberID = DI.MemberID AND MC.mapJobID = DI.mapJobID
WHERE
DI.Event IS NOT NULL AND DI.mapJobID = @intJobID AND MC.BenefitID = '111' AND ISNULL(MC.CoverageEndDate,'1/1/9999') >= GETDATE()

--------------------------------------------------------------------------------------
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg
--------------------------------------------------------------------------------------

--------------------------------------------------------------------------------------
SET @varLogMsg = 'Set ChildVolLIFECurrentElection to NULL where BenefitID 151 isnt terming'
--------------------------------------------------------------------------------------

UPDATE DI
SET ChildVolLIFECurrentElection = NULL
FROM DataIOESO DI
INNER JOIN DataIOMemberCoverage MC ON MC.MemberID = DI.MemberID AND MC.mapJobID = DI.mapJobID
WHERE
DI.Event IS NOT NULL AND DI.mapJobID = @intJobID AND MC.BenefitID = '151' AND ISNULL(MC.CoverageEndDate,'1/1/9999') >= GETDATE()

--------------------------------------------------------------------------------------
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg
--------------------------------------------------------------------------------------

--------------------------------------------------------------------------------------
SET @varLogMsg = 'Set MiscField2 to NULL where BenefitID 119 isnt terming'
--------------------------------------------------------------------------------------

UPDATE DI
SET MiscField2 = NULL
FROM DataIOESO DI
INNER JOIN DataIOMemberCoverage MC ON MC.MemberID = DI.MemberID AND MC.mapJobID = DI.mapJobID
WHERE
DI.Event IN ('I','T','R','V') AND DI.mapJobID = @intJobID AND MC.BenefitID = '119' AND ISNULL(MC.CoverageEndDate,'1/1/9999') >= GETDATE()

--------------------------------------------------------------------------------------
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg
--------------------------------------------------------------------------------------

--------------------------------------------------------------------------------------
SET @varLogMsg = 'Set MiscField3 to NULL where BenefitID 9 isnt terming'
--------------------------------------------------------------------------------------

UPDATE DI
SET MiscField3 = NULL
FROM DataIOESO DI
INNER JOIN DataIOMemberCoverage MC ON MC.MemberID = DI.MemberID AND MC.mapJobID = DI.mapJobID
WHERE
DI.Event IN ('I','T','R','V') AND DI.mapJobID = @intJobID AND MC.BenefitID = '9' AND ISNULL(MC.CoverageEndDate,'1/1/9999') >= GETDATE()

--------------------------------------------------------------------------------------
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg
--------------------------------------------------------------------------------------

--------------------------------------------------------------------------------------
SET @varLogMsg = 'Set EmployeeBasicADDCoverage to NULL where BenefitID 119 isnt terming'
--------------------------------------------------------------------------------------

UPDATE DI
SET EmployeeBasicADDCoverage = NULL
FROM DataIOESO DI
INNER JOIN DataIOMemberCoverage MC ON MC.MemberID = DI.MemberID AND MC.mapJobID = DI.mapJobID
WHERE
DI.Event IN ('I','T','R','V') AND DI.mapJobID = @intJobID AND MC.BenefitID = '119' AND ISNULL(MC.CoverageEndDate,'1/1/9999') >= GETDATE()

--------------------------------------------------------------------------------------
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg
--------------------------------------------------------------------------------------

--------------------------------------------------------------------------------------
SET @varLogMsg = 'Set EmployeeBasicLIFEEffectiveDate for S events'
--------------------------------------------------------------------------------------

UPDATE DI
SET
EmployeeBasicLIFEEffectiveDate =

CONVERT(VARCHAR(20),dbo.mapMin3Date(
CASE
WHEN ISNULL(DI.EmployeeBasicLifeCoverage,'0') = '0'
THEN NULL
ELSE CAST(ADI.MiscField14 AS DATETIME)
END
,CASE
WHEN ISNULL(DI.MiscField3,'0') = '0'
THEN NULL
ELSE CAST(ADI.MiscField15 AS DATETIME)
END
,CASE
WHEN ISNULL(DI.MiscField2,'0') = '0'
THEN NULL
ELSE CAST(ADI.MiscField16 AS DATETIME)
END
),101)

FROM DataIOESO DI
INNER JOIN ArchiveDataIOESO ADI ON DI.MemberID = ADI.MemberID AND DI.mapJobID = ADI.mapJobID

WHERE DI.Event = 'S' AND DI.mapJobID = @intJobID

--------------------------------------------------------------------------------------
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg
--------------------------------------------------------------------------------------

--QC 197568
--------------------------------------------------------------------------------------
SET @varLogMsg = 'Error records where every amount is null'
--------------------------------------------------------------------------------------

UPDATE DI
SET
mapErrorCode = '32'

FROM DataIOESO DI

WHERE DI.mapJobID = @intJobID
AND (DI.EmployeeBasicLIFECoverage IS NULL AND DI.EmployeeVolLIFECurrentElection IS NULL AND DI.SpouseVolLIFECurrentElection IS NULL
AND DI.ChildVolLIFECurrentElection IS NULL AND DI.EmployeeVolADDCurrentElection IS NULL AND DI.EmployeeBasicADDCoverage IS NULL
AND DI.MiscField2 IS NULL AND DI.MiscField3 IS NULL)

--------------------------------------------------------------------------------------
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg
--------------------------------------------------------------------------------------


END

END TRY

 BEGIN CATCH

     --Get the SP Name
   SELECT @varSPName = OBJECT_NAME(@@PROCID)

   -- Store the Error Message in the var
   SELECT @varMessage = 'Error Number is:' + + Cast(ERROR_NUMBER() as varchar) + ';Error Message is: ' + ERROR_MESSAGE() + ';Error At Line:' + Cast(ERROR_LINE()  as varchar)

   --This will Raise the Error with the SP Name :: Error Message Set Above
   SET @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')

  /*************************************************************************
    Log Error and Conclude Job Logging to mapDataProcessorMonitor
    *************************************************************************/
   EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, 'Error', @varMessage, 0 ,0


   RAISERROR(@varMessage, 16, 1)

 END CATCH

go
dba.stagetodbo
go
