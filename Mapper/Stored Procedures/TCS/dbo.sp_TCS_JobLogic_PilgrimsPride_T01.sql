CREATE PROCEDURE stage.sp_TCS_JobLogic_PilgrimsPride_T01
	(  
		@intEmployersID  	as int,   
		@intJobsID    		as int,  
		@intLogLoadID  		as int,  
		@intTestMode  		as int,  
		@intAuditMode  		as int,  
		@intTrackChanges	as int  
	)  

AS

/******************************************************************
Purpose :	This Proc will run job-specific logic for the TCS file processor

Inputs  :   EmployersID
			JobID
			LoadLogID
			TestMode
			AuditMode
			TrackChanges
		
Returns :   None

Authors	:	Bobby Viall			QC#3794		04/20/2010

History:	

Notes:		

Sample:

DECLARE	@intEmployersID		int
DECLARE	@intJobsID			int
DECLARE	@intLogLoadID		int
DECLARE	@intTestMode		int
DECLARE	@intAuditMode		int
DECLARE	@intTrackChanges	int

SET 	@intEmployersID		= 20001
SET		@intJobsID 			= 1382
SET		@intLogLoadID 		= -1
SET		@intTestMode 		= 1
SET		@intAuditMode		= 0
SET		@intTrackChanges	= 0


EXEC 	[dbo].[sp_TCS_JobLogic_PilgrimsPride_T01]		@intEmployersID, 
														@intJobsID,
														@intLogLoadID,
														@intTestMode,
														@intAuditMode,
														@intTrackChanges
*******************************************************************/

DECLARE	@intError				int
DECLARE	@varMessage				varchar(255)
DECLARE	@varSPName				varchar(50)
DECLARE @varStoredProc			varchar(200)
DECLARE @varLogMsg				varchar(200)

/*
	DECLARE	@intEmployersID		int
	DECLARE	@intJobsID			int
	DECLARE	@intLogLoadID		int
	DECLARE	@intTestMode		int
	DECLARE	@intAuditMode		int
	DECLARE	@intTrackChanges	int

	SET 	@intEmployersID		= 20001
	SET		@intJobsID 			= 1382
	SET		@intLogLoadID 		= -1
	SET		@intTestMode 		= 1
	SET		@intAuditMode		= 0
	SET		@intTrackChanges	= 0
*/



SET NOCOUNT ON

SET @varStoredProc = 'sp_TCS_JobLogic_PilgrimsPride_T01'


	
/*****************************************************************************
	PEG Mapping - Product 0469
******************************************************************************/	
SET @varLogMsg = 'PEG Mapping - Product 0469'

UPDATE	DOCovg
SET 	[PolicyEligibilityGroupClass]	=	CASE
												WHEN DATEDIFF(day, CAST(DODemo.[HireDate] as smalldatetime), DATEADD(yy, -1, GetDate())) < 0 THEN '031'
												ELSE DOCovg.[PolicyEligibilityGroupClass]
											END
FROM	DataOutTCSCoverage DOCovg
INNER JOIN DataOutTCSDemo DODemo
	ON	DOCovg.[mapJobsID]	= DODemo.[mapJobsID]
	AND	DOCovg.EmployeeID	= DODemo.[EmployeeID]
WHERE	DOCovg.[mapJobsID]	= 1382 --@intJobsID
	AND	DOCovg.[Product]	= '0469'
	AND	DOCovg.[Division]	IN (0502,0503,0504,0505,0506,0507,0510,0512,0513,0515,0517,0523,0526,0536,0542,0543,0546,0550,0552,0553,0554,0555,0557)
	
EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR


RETURN


ERRORHANDLER:
	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 10 THEN 'Error at ' + @varLogMsg
			ELSE 'General Error at #' + Cast(@intError as varchar)
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	
	/*************************************************************************
		Log Error and Conclude Job Logging to mapDataProcessorMonitor
	*************************************************************************/
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, 'Error', @varMessage, 0 ,0
	
	
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
