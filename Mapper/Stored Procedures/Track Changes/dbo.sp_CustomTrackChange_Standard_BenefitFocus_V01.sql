create procedure stage.sp_CustomTrackChange_Standard_BenefitFocus_V01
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
Purpose : This proc will perform standard track changes logic for
		  for standard BenefitFocus V01s
Returns : 

Authors : Jeremy Gannaway		02/27/2013

History:

Notes:

*******************************************************************/

DECLARE @varLogMsg			varchar(500)
DECLARE @vcRegValue			varchar(255)
DECLARE @varSPName			varchar(200)
DECLARE @varMessage			varchar(200)

DECLARE @intDirectionFlag	int = 0

/*
 DECLARE @intClientID		int
 DECLARE @intJobID			int
 DECLARE @intJobRunLogID	int
 DECLARE @intTestMode		int
 DECLARE @intAuditMode		int
 DECLARE @intTrackChanges	int

 SET  @intClientID		= 30000
 SET  @intJobID			= 2310
 SET  @intJobRunLogID	= -1
 SET  @intTestMode		= 0
 SET  @intAuditMode		= 0
 SET  @intTrackChanges	= 1
*/

BEGIN TRY
SET @varSPName = 'sp_CustomTrackChange_Standard_BenefitFocus_V01'

/******************************************************************  
   Error Out Terms That Have Been Reported
*******************************************************************/  
SET @varLogMsg = 'Error Out Terms That Have Been Reported'

UPDATE D
SET mapErrorCode = 98
FROM DataIOGenericBenefitFocus D
	INNER JOIN ArchiveDataIOGenericBenefitFocus AD
		ON D.mapJobID = AD.mapJobID
		AND D.KeyField1 = AD.KeyField1
WHERE D.mapJobID = @intJobID
	AND D.Field17 IS NOT NULL
	AND AD.Field17 IS NOT NULL

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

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
