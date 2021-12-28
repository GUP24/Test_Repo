CREATE PROCEDURE stage.sp_JobLogic_Orion_C05_BenefitAdvantage_FSA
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
Purpose :	This Proc will run Job specific logic for the Proprietary data feed from **Orion Campus** to **Humana**

Inputs  :   EmployersID
			JobID
			LoadLogID
			TestMode
			AuditMode
			TrackChanges
		
Returns :   None

Authors	:	Bobby Viall			11/08/2007

			Eric T. Vaughn		05/29/2008		TD #3014 - Updated date format from 112 to 101 in arguments for 
												sp_TC_StampTermDate call.

History:	

Notes:		

Sample:

DECLARE	@intEmployersID		int
DECLARE	@intJobsID			int
DECLARE	@intLogLoadID		int
DECLARE	@intTestMode		int
DECLARE	@intAuditMode		int
DECLARE	@intTrackChanges	int

SET 	@intEmployersID		= 95
SET		@intJobsID 			= 977
SET		@intLogLoadID 		= -1
SET		@intTestMode 		= 1
SET		@intAuditMode		= 0
SET		@intTrackChanges	= 0


EXEC 	[dbo].[sp_JobLogic_Orion_C05_BenefitAdvantage_FSA]	@intEmployersID, 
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

	SET 	@intEmployersID		= 95
	SET		@intJobsID 			= 1124
	SET		@intLogLoadID 		= -1
	SET		@intTestMode 		= 1
	SET		@intAuditMode		= 0
	SET		@intTrackChanges	= 0
*/


SET NOCOUNT ON

SET @varStoredProc = 'sp_JobLogic_Orion_C05_BenefitAdvantage_FSA'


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


/*************************************************************************
CONVERSION
*************************************************************************/
SET @varLogMsg = 'Conversions'

EXEC sp_Conversion_ForJobTables	@intEmployersID, 
								@intJobsID
								
	

							
IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg


/*************************************************************************
BUSINESS RULE
*************************************************************************/

SET @varLogMsg = 'Business Rules'

EXEC sp_br_RemovePunctuation 	@intEmployersID, @intJobsID, 'DataOutOrionC05BenefitAdvantageFSA', 'FName'	, 0
EXEC sp_br_RemovePunctuation 	@intEmployersID, @intJobsID, 'DataOutOrionC05BenefitAdvantageFSA', 'LName'	, 0
EXEC sp_br_RemovePunctuation 	@intEmployersID, @intJobsID, 'DataOutOrionC05BenefitAdvantageFSA', 'MI'		, 0
EXEC sp_br_RemovePunctuation 	@intEmployersID, @intJobsID, 'DataOutOrionC05BenefitAdvantageFSA', 'Address', 0
EXEC sp_br_RemovePunctuation 	@intEmployersID, @intJobsID, 'DataOutOrionC05BenefitAdvantageFSA', 'City'	, 0
EXEC sp_br_RemovePunctuation 	@intEmployersID, @intJobsID, 'DataOutOrionC05BenefitAdvantageFSA', 'State'	, 0

EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutOrionC05BenefitAdvantageFSA', 'EffectiveDate'	, 101, 0
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutOrionC05BenefitAdvantageFSA', 'BirthDate'		, 101, 0
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutOrionC05BenefitAdvantageFSA', 'HireDate'		, 101, 0
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutOrionC05BenefitAdvantageFSA', 'TermDate'		, 101, 0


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
											@vcAdditionalClause	= ' AND A.[ProductBAFFCode] = B.[ProductBAFFCode] ',
											@intAddBackTerm		= 1,
											@intAddBackChange	= 0



											
		IF @@ERROR != 0 
			BEGIN
				SET @intError = 10
				GOTO ERRORHANDLER
			END

		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1

		/**********************************************************************************************	
				Set Coverage End Date for termed records
		**********************************************************************************************/
		
		DECLARE	@varValue	varchar(255)
		SET		@varValue = CAST(GETDATE() as varchar)
		
		EXEC sp_TC_StampTermDate	@intEmployersID 		= @intEmployersID, 
									@intJobsID 				= @intJobsID,
									@varTableName			= 'DataOutOrionC05BenefitAdvantageFSA',
									@varActionFlag			= 'T',
									@varDOFieldName			= 'TermDate',
									@intCoverageDate		= 1,
									@varCampusVersionTable	= '50',
									@varDateMinus1Day		= 'CoverageBeginDate',
									@varProductEmployerKey	= '19',
									@varDateForNulls		= @varValue,
									@intConvertDateFormat	= 101

		EXEC sp_TC_StampTermDate	@intEmployersID 		= @intEmployersID, 
									@intJobsID 				= @intJobsID,
									@varTableName			= 'DataOutOrionC05BenefitAdvantageFSA',
									@varActionFlag			= 'T',
									@varDOFieldName			= 'TermDate',
									@intCoverageDate		= 1,
									@varCampusVersionTable	= '50',
									@varDateMinus1Day		= 'CoverageBeginDate',
									@varProductEmployerKey	= '20',
									@varDateForNulls		= @varValue,
									@intConvertDateFormat	= 101


		/**********************************************************************************************	
				Update Demographic Information from Campus for Records added back
				from the Archive data table.
		**********************************************************************************************/
		
		UPDATE	DO
		SET		[LName] 	= UPPER(P.[LastName]),
				[FName] 	= UPPER(P.[FirstName]),
				[MI]		= UPPER(LEFT(P.[MiddleName], 1)),
				[Address]	= UPPER(P.[Address]),
				[City] 		= UPPER(P.[City]),
				[State] 	= UPPER(P.[State]),
				[ZipCode] 	= UPPER(P.[Zip])
		FROM	DataOutOrionC05BenefitAdvantageFSA DO
		INNER JOIN Persons P
			ON  P.[mapJobsID] 	= DO.[mapJobsID]
			AND P.[PersonsID] 	= DO.[PersonsID]
		WHERE	DO.[mapJobsID] 	= @intJobsID
			AND DO.[ErrorFlag] 	IS NULL
			AND DO.[ActionFlag]	= 'T'


		/**********************************************************************************************	
				Update EEAmount to $0.00 for Records added back
				from the Archive data table.
		**********************************************************************************************/
		
		UPDATE	DO
		SET		[EEAmount] 	= '0'
		FROM 	DataOutOrionC05BenefitAdvantageFSA DO
		WHERE	DO.[mapJobsID] = @intJobsID 
			AND DO.[ErrorFlag] 	IS NULL
			AND DO.[ActionFlag]	= 'T'
		
		
		/**********************************************************************************************	
						Do not send terms for more than 30 days
		**********************************************************************************************/

		EXEC sp_br_DoNotSendTerm	@intJobsID,
									@vcTableName	= 'DataOutOrionC05BenefitAdvantageFSA',
									@vcColumnName	= 'TermDate',
									@intTimeOrDays	= 30


		IF @@ERROR != 0 
		BEGIN
			SET		@intError = 10
			GOTO 	ERRORHANDLER
		END

		SET @varLogMsg = 'Track Changes Logic'
		
		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1
		
		

	END
	

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Term add-back Formatting'

/*************************************************************************
	Date Formatting for Terms added back (if needed)
*************************************************************************/

SET @varLogMsg = 'Term add-back Formatting'

EXEC sp_br_RemovePunctuation 	@intEmployersID, @intJobsID, 'DataOutOrionC05BenefitAdvantageFSA', 'FName'	, 0
EXEC sp_br_RemovePunctuation 	@intEmployersID, @intJobsID, 'DataOutOrionC05BenefitAdvantageFSA', 'LName'	, 0
EXEC sp_br_RemovePunctuation 	@intEmployersID, @intJobsID, 'DataOutOrionC05BenefitAdvantageFSA', 'MI'		, 0
EXEC sp_br_RemovePunctuation 	@intEmployersID, @intJobsID, 'DataOutOrionC05BenefitAdvantageFSA', 'Address', 0
EXEC sp_br_RemovePunctuation 	@intEmployersID, @intJobsID, 'DataOutOrionC05BenefitAdvantageFSA', 'City'	, 0
EXEC sp_br_RemovePunctuation 	@intEmployersID, @intJobsID, 'DataOutOrionC05BenefitAdvantageFSA', 'State'	, 0

EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutOrionC05BenefitAdvantageFSA', 'EffectiveDate'	, 101, 0
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutOrionC05BenefitAdvantageFSA', 'BirthDate'		, 101, 0
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutOrionC05BenefitAdvantageFSA', 'HireDate'		, 101, 0
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutOrionC05BenefitAdvantageFSA', 'TermDate'		, 101, 0

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Term add-back Formatting'


/*************************************************************************
	 HEADER / TRAILER
*************************************************************************/
/*
SET @varLogMsg = 'HEADER / TRAILER'	



IF @@ERROR != 0 
			BEGIN
				SET		@intError = 10
				GOTO 	ERRORHANDLER
		END
	

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg

*/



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
