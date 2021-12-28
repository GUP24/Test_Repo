
CREATE PROCEDURE	stage.sp_JobLogic_CVS_Dental_TEST
						(  
							@intEmployersID	  	as int,   
							@intJobsID    		as int,
							@intLogLoadID		as int,
							@intTestMode		as int, 
							@intAuditMode  		as int,  
							@intTrackChanges	as int
						)  


AS

/******************************************************************
Purpose :	This Proc will run job-specific logic for the 834_BATL data feed from **Employer** to **Carrier**

Inputs  :   ClientID
			JobID
			TestMode
			AuditMode
			TrackChanges
		
Returns :   None

Authors	:	Bobby Viall			01/27/2011

History:	

Notes:		

*******************************************************************/

DECLARE	@intError				int
DECLARE	@varMessage				varchar(255)
DECLARE	@varSPName				varchar(50)

DECLARE @varStoredProc			varchar(200)
DECLARE @varLogMsg				varchar(500)
DECLARE	@vcRegValue				varchar(255)


SET @varStoredProc	= 'sp_JobLogic_CVS_Dental_TEST'

EXEC sp_dp_LogDataProcessorState 		@intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg		


RETURN

GO


EXEC	dba.StageToDBO

GO
