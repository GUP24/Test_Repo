CREATE PROCEDURE stage.sp_get_TCS_Load_Parameters
(	
	@intJobID int
)

AS

/******************************************************************
Purpose :	This Proc will get parameters for the TCS Load

Inputs  :   			

Returns :   None

Authors :	Jeremy Gannaway		10/11/2012

History	:	Jeremy Gannaway		01/28/2013
			-Added code to prevent returning NULL values

			Scott Powell		04/05/2017
			-Added code for new Registry entry of LogServer

Notes	:

DECLARE @intJobID int = 2360
EXEC sp_get_TCS_Load_Parameters @intJobID, 

*******************************************************************/

DECLARE @intError			int
DECLARE @varMessage			varchar(2000)
DECLARE @varSPName			varchar(100)
DECLARE @varLogMsg			varchar(255)

DECLARE	@intJobRunLogID		int

BEGIN TRY
/******************************************************************
  Get Parameters
*******************************************************************/
SET @varLogMsg = 'Get Parameters'

SELECT 
	ISNULL(PathIn.Value, '') as MVSPathIn, 
	ISNULL(PathOut.Value, '') as MVSPathOut, 
	ISNULL(StagePath.Value, '') as StagePath,
	ISNULL(SendEmail.Value, '0') as SendEmail, 
	ISNULL(SendIdvEmail.Value, '0') as SendIdvEmail, 
	ISNULL(TCSMailBox.Value, '') as TCSMailBox,
	ISNULL(LogServer.Value, '') as LogServer
FROM mapJobsRegistry PathIn
	INNER JOIN mapJobsRegistry PathOut
		ON PathIn.mapJobsID = PathOut.mapJobsID
	INNER JOIN mapJobsRegistry StagePath
		ON PathIn.mapJobsID = StagePath.mapJobsID
	INNER JOIN mapJobsRegistry SendEmail
		ON PathIn.mapJobsID = SendEmail.mapJobsID		
	INNER JOIN mapJobsRegistry SendIdvEmail
		ON PathIn.mapJobsID = SendIdvEmail.mapJobsID		
	INNER JOIN mapJobsRegistry TCSMailBox
		ON PathIn.mapJobsID = TCSMailBox.mapJobsID		
	INNER JOIN mapJobsRegistry LogServer
		ON PathIn.mapJobsID = LogServer.mapJobsID		
WHERE PathIn.mapJobsID = @intJobID
	AND PathIn.KeyValue = 'MVSPathIn'
	AND PathOut.KeyValue = 'MVSPathOut'
	AND StagePath.KeyValue = 'MVSPathIn_Stage'
	AND SendEmail.KeyValue = 'SendEmail'
	AND SendIdvEmail.KeyValue = 'SendIdvEmail'
	AND TCSMailBox.KeyValue = 'TCSMailBox'
	AND LogServer.KeyValue = 'LogServer'	

END TRY
BEGIN CATCH

   --Get the SP Name
   SELECT @varSPName = OBJECT_NAME(@@PROCID)

   -- Store the Error Message in the var
   SELECT @varMessage = 'Step:' + @varLogMsg + ';Error Number is:' + + Cast(ERROR_NUMBER()  as varchar) + ';Error Message is: ' + ERROR_MESSAGE() + ';Error At Line:' + Cast(ERROR_LINE()  as varchar)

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
