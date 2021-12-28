CREATE PROCEDURE stage.sp_ESO_JobLogic_SDCC_S21_Annual_Booklet_Mailer
        (  
		        @intEmployersID  as int,   
		        @intJobsID    as int,  
		        @intLogLoadID  as int,  
		        @intTestMode  as int,  
		        @intAuditMode  as int,  
		        @intTrackChanges  as int  
        )  


AS


/******************************************************************
Purpose :	This Proc will run Job ESO job logic for the SDCC S21 Annual Booklet Mailer
			

Inputs  :   EmployersID
			JobID
			LoadLogID
			TestMode
			AuditMode
			TrackChanges
		
Returns :   None

Authors	:	Gopala			 		01/18/2010 TD#3683 (BAEDI) 

History:	

Notes:		

Sample:

DECLARE	@intEmployersID		int
DECLARE	@intJobsID			int
DECLARE	@intLogLoadID		int
DECLARE	@intTestMode		int
DECLARE	@intAuditMode		int
DECLARE	@intTrackChanges	int

SET 	@intEmployersID		= 92
SET		@intJobsID 			= 1371
SET		@intLogLoadID 		= -1
SET		@intTestMode 		= 1
SET		@intAuditMode		= 0
SET		@intTrackChanges	= 0


EXEC 	[dbo].[sp_ESO_JobLogic_SDCC_S21_Annual_Booklet_Mailer]	@intEmployersID, 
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

DECLARE @varParamList			varchar (200)
DECLARE @varLog					varchar(255)
DECLARE @varInterfaceSPName		varchar(50)
DECLARE @varLogComment			varchar(255)



/*
	DECLARE	@intEmployersID		int
	DECLARE	@intJobsID			int
	DECLARE	@intLogLoadID		int
	DECLARE	@intTestMode		int
	DECLARE	@intAuditMode		int
	DECLARE	@intTrackChanges	int

	SET 	@intEmployersID		= 92
	SET		@intJobsID 			= 1371
	SET		@intLogLoadID 		= -1
	SET		@intTestMode 		= 1
	SET		@intAuditMode		= 0
	SET		@intTrackChanges	= 0
*/


SET NOCOUNT ON

SET @varStoredProc = 'sp_ESO_JobLogic_SDCC_S21_Annual_Booklet_Mailer'


/*************************************************************************
		Field T, 	Master Field #112 - Misc Field #1
		
		Custom Logic - Map to PayPeriodCostPost
*************************************************************************/

SET @varLogMsg = 'Master Field #112 - Misc Field #1 (PayPeriodCostPost)'

UPDATE	DO
SET		[Event] = 	CASE
						WHEN PROD.EmployerKey = '15' AND OPT.EmployerKey = '1' THEN 'M1'
						WHEN PROD.EmployerKey = '15' AND OPT.EmployerKey = '2' THEN 'M2'
--						WHEN PROD.EmployerKey = '5'  AND OPT.EmployerKey = '1' THEN 'M3'
--						WHEN PROD.EmployerKey = '6'  AND OPT.EmployerKey = '1' THEN 'M3'
--						WHEN PROD.EmployerKey = '70' AND OPT.EmployerKey = '1' THEN 'M5'
					END
FROM 	DataOutESO DO
		INNER JOIN PersonCoverage66 PC 
			ON 	DO.PersonsID 		= 	PC.PersonsID
		INNER JOIN camProducts PROD 
			ON 	PC.ProductsID		=	PROD.ProductsID
			AND PROD.EmployerKey 	IN  ('15')
		INNER JOIN camOptions OPT 
			ON 	OPT.[ProductsID]	= 	PC.[ProductsID]
			AND OPT.[OptionsID]		= 	PC.[OptionsID] 
			AND OPT.[EmployerKey]	in ('1','2')
WHERE DO.[mapJobsID] = @intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		

				
	
SET NOCOUNT OFF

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
