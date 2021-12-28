CREATE PROCEDURE [STAGE].[sp_JobLogic_Northside_C26_BankofAmerica_HSA]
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
Purpose :	This Proc will run Job specific logic for the Proprietary 
			data feed from Northside to Bank of America HSA

Inputs  :   EmployersID
			JobID
			LoadLogID
			TestMode
			AuditMode
			TrackChanges
		
Returns :   None

Authors	:	Sean Macklin		05-Nov-2011 QC#105634

History:	

Notes:		

Sample:

DECLARE	@intEmployersID		int
DECLARE	@intJobsID			int
DECLARE	@intLogLoadID		int
DECLARE	@intTestMode		int
DECLARE	@intAuditMode		int
DECLARE	@intTrackChanges	int

SET 	@intEmployersID		= 24
SET		@intJobsID 			= 936
SET		@intLogLoadID 		= -1
SET		@intTestMode 		= 1
SET		@intAuditMode		= 0
SET		@intTrackChanges	= 0

EXEC 	[dbo].[sp_JobLogic_Northside_C26_BankofAmerica_HSA]	@intEmployersID, 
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

	SET 	@intEmployersID		= 24
	SET		@intJobsID 			= 1251
	SET		@intLogLoadID 		= -1
	SET		@intTestMode 		= 1
	SET		@intAuditMode		= 0
	SET		@intTrackChanges	= 1
*/


SET NOCOUNT ON

SET @varStoredProc = 'sp_JobLogic_Northside_C26_BankofAmerica_HSA'


/*************************************************************************
CLIENT SPECIFIC TABLES
Move the information to the CLIENT SPECIFIC TABLES
*************************************************************************/
SET @varLogMsg = 'Dynamic Mapping'

EXEC sp_br_DynamicMapping	@intEmployersID, 
							@intJobsID, 
							@intLogLoadID, 
							1
							


IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg

/*************************************************************************
		Additional Mapping (if any)
*************************************************************************/
/*
BAFF Product	BAFF Option		BAFF Coverage Level	Send on file				

1				32, 33,38,40	1					'Individual'
1				32, 33,38,40	3					'EE + Spouse'
1				32, 33,38,40	35					'EE + Family'
1				32, 33,38,40	44					'EE + Children'
72				30,32,36, 38	1					'Retiree Only'
72				30,32,36, 38	3					'Retiree + Spouse'
72				30,32,36, 38	35					'Retiree + Family'
72				30,32,36, 38	44					'Retiree + Children'
*/

SET @varLogMsg = 'Coverage Family Status Update'

Update DO
Set HSACoverageFamilyStatus =	Case
									When ProductBAFFCode = 1
										and OptionBAFFCode In (32, 33,38,40)
										And CoverageLevelBAFFCode = 1		Then 'Individual'
									When ProductBAFFCode = 1
										and OptionBAFFCode In (32, 33,38,40)
										And CoverageLevelBAFFCode = 3		Then 'EE + Spouse'
									When ProductBAFFCode = 1
										and OptionBAFFCode In (32, 33,38,40)
										And CoverageLevelBAFFCode = 35		Then 'EE + Family'
									When ProductBAFFCode = 1
										and OptionBAFFCode In (32, 33,38,40)
										And CoverageLevelBAFFCode = 44		Then 'EE + Children'
									When ProductBAFFCode = 72
										and OptionBAFFCode In (30,32,36, 38)
										And CoverageLevelBAFFCode = 1		Then 'Retiree Only'
									When ProductBAFFCode = 72
										and OptionBAFFCode In (30,32,36, 38)
										And CoverageLevelBAFFCode = 3		Then 'Retiree + Spouse'
									When ProductBAFFCode = 72
										and OptionBAFFCode In (30,32,36, 38)
										And CoverageLevelBAFFCode = 35		Then 'Retiree + Family'
									When ProductBAFFCode = 72
										and OptionBAFFCode In (30,32,36, 38)
										And CoverageLevelBAFFCode = 44		Then 'Retiree + Children'
								End
FROM	DataOutNISDC26BankofAmericaHSA AS DO
WHERE	DO.[mapJobsID] = @intJobsID

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg


/***********************************************************
UPDATE THE TERMINATION RECORDS
***********************************************************/
IF @intTrackChanges = 1 
	BEGIN
		/*********************************************
				Flag the New Records with a N
		*********************************************/
		SET @varLogMsg = 'sp_Change_Mark_New_Records'
		
		EXEC sp_Change_Mark_New_Records		@intEmployersID, 
											@intJobsID, 
											@vcAdditionalClause	= '',
											@intAddBackTerm		= 0,
											@intAddBackChange	= 0



											
		IF @@ERROR != 0 
			BEGIN
				SET @intError = 10
				GOTO ERRORHANDLER
			END

		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1
	END

RETURN

ERRORHANDLER:
	--Get the SP Name
	Select @varSPName = OBJECT_NAME(@@PROCID)
	
	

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