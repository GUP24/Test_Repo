CREATE PROCEDURE [stage].[sp_JobLogic_bSwift_Corbis_P02]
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
Purpose :

Returns :   None

Authors :	P Killalea			10/17/2013

History:	Jeremy Gannaway		10/18/2013
			-Modified to map DependentID

Notes:

*******************************************************************/

DECLARE @intError    int
DECLARE @varMessage    varchar(255)
DECLARE @varSPName varchar(50)
DECLARE @varStoredProc   varchar(200)
DECLARE @varLogMsg    varchar(500)
DECLARE @vcRegValue VARCHAR(255)

/*
 DECLARE @intClientID  int
 DECLARE @intJobID   int
 DECLARE @intJobRunLogID  int
 DECLARE @intTestMode  int
 DECLARE @intAuditMode  int
 DECLARE @intTrackChanges int

 SET  @intClientID  = 7049
 SET  @intJobID    = 3148
 SET  @intJobRunLogID  = -1
 SET  @intTestMode   = 1
 SET  @intAuditMode  = 0
 SET  @intTrackChanges = 0
*/

BEGIN TRY

Set @varSPName = 'sp_JobLogic_bSwift_Corbis_P02'

--Map Dependent ID (Field2)
SET @varLogMsg = 'Map Dependent ID (Field2)'

UPDATE D
SET Field2 = D.Field1 + RIGHT(REPLICATE('0', 3) + CONVERT(VARCHAR, DepID.rn), 3)
FROM DataIOGenericBSWIFT D
	INNER JOIN
	(
		SELECT KeyField1, KeyField2, KeyField3, ROW_NUMBER() OVER (PARTITION BY KeyField1 ORDER BY CONVERT(DATETIME, Field9), Field6) as rn
		FROM DataIOGenericBSWIFT
		WHERE mapJobID = @intJobID
			AND mapRecordType = 'D'
	) DepID
		ON D.KeyField1 = DepID.KeyField1
		AND D.KeyField2 = DepID.KeyField2
		AND D.KeyField3 = DepID.KeyField3
WHERE D.mapJobID = @intJobID
	AND D.mapRecordType = 'D'

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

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