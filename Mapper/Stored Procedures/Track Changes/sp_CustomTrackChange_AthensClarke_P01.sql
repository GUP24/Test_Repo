create procedure [dbo].[sp_CustomTrackChange_AthensClarke_P01]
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
Purpose : This Proc will run job-specific Track Change Logic for Athens Clarke P01 Payroll File

Returns :   None

Authors : Gaye Finn 05/17/2013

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

 SET  @intClientID  = 7003
 SET  @intJobID    = 1524
 SET  @intJobRunLogID  = -1
 SET  @intTestMode   = 0
 SET  @intAuditMode  = 0
 SET  @intTrackChanges = 0
*/

BEGIN TRY
SET @varStoredProc = 'sp_CustomTrackChange_AthensClarke_P01'


 SET @varLogMsg = 'Determine AE'

DECLARE @bAE BIT  =0

EXEC sp_mapGetDBRegValue @intClientID,
     @intJobID,
     'AE',
     @vcRegValue OUTPUT
                             IF ISNULL(@vcRegValue,0)=1
  BEGIN
  SET @bAE=1
  END

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg




SET @varLogMsg = 'Update Action Codes where Dependant or Employees Have Changed to ensure both Employees and Dependants get sent'

UPDATE D
SET mapActionCode = D2.mapActionCode
FROM DataIOGenericBSwift D
      INNER JOIN DataIOGenericBSwift D2
            ON D2.mapJobID = D.mapJobID
            AND D.Field2 = D2.Field2
            AND D2.mapActionCode IS NOT NULL
WHERE D.mapJobID = @intJobID
AND D.mapActionCode IS NULL




SET @iRowCount = @@ROWCOUNT
SET @varLogMsg = @varLogMsg + '(Rows Affected:' + CAST(@iRowCount AS VARCHAR) + ')'

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg






SET @varLogMsg = 'Update Coverage End Date/Emp Subject for EE Terms'
 
--Do not send tier, nontob records during AE

UPDATE D
SET
mapErrorCode =  CASE WHEN Field2 IN ('Tier','NonTob') AND @bAE=1 THEN 300 END,
Field4 = 'N',
Field5 = CASE WHEN Field2 IN ('Tier','NonTob') THEN NULL ELSE CONVERT(VARCHAR(10),MC.CoverageEndDate,101) END
FROM DataIOGenericBSwift D
INNER JOIN carAthensClarkeP01 carP01
ON D.mapJobID = carP01.mapJobID
AND D.Field2= carP01.PlanCode
INNER JOIN DataIOMemberCoverage MC
ON MC.mapJobID=d.mapJobID
AND MC.PlanID = CARP01.PlanID
AND MC.mapErrorCode IS NULL
AND MC.MemberID=D.KeyField1
WHERE D.mapJobID = @intJobID
AND D.mapActionCode='T'
AND D.mapRecordType='E'



SET @iRowCount = @@ROWCOUNT
SET @varLogMsg = @varLogMsg + '(Rows Affected:' + CAST(@iRowCount AS VARCHAR) + ')'

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg




SET @varLogMsg = 'Update Emp Subject for DEP Terms'



UPDATE D
SET
Field14 = 'N',
Field15 = 'N',
Field16 = 'N'
FROM DataIOGenericBSwift D
WHERE D.mapJobID = @intJobID
AND D.mapActionCode='T'
AND D.mapRecordType='D'




SET @iRowCount = @@ROWCOUNT
SET @varLogMsg = @varLogMsg + '(Rows Affected:' + CAST(@iRowCount AS VARCHAR) + ')'

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg



SET @varLogMsg = 'Only Include Tier Codes for New Hires'

If (@bAE=0)
BEGIN
UPDATE D
SET mapErrorCode = 99
FROM DataIOGenericBSwift D
      INNER JOIN DataIOGenericBSwift D2
            ON D2.mapJobID = D.mapJobID
            AND D2.KeyField1= D.KeyField2
            AND ISNULL(D2.mapActionCode,'C') <> 'N'
WHERE D.mapJobID = @intJobID
AND D.Field3='tier'
END



SET @iRowCount = @@ROWCOUNT
SET @varLogMsg = @varLogMsg + '(Rows Affected:' + CAST(@iRowCount AS VARCHAR) + ')'

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg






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
