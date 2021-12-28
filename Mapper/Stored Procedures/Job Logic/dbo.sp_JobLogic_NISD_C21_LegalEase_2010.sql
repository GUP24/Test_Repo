CREATE PROCEDURE [stage].[sp_JobLogic_NISD_C21_LegalEase_2010]
	(  
		@intEmployersID		as int,   
		@intJobsID    		as int,  
		@intLogLoadID  		as int,  
		@intTestMode  		as int,  
		@intAuditMode  		as int,  
		@intTrackChanges  	as int  
	)  

AS

/******************************************************************
Purpose :	This Proc will run Job specific logic for the Proprietary data feed from **Employer** to **Carrier**

Inputs  :   EmployersID
			JobID
			LoadLogID
			TestMode
			AuditMode
			TrackChanges
		
Returns :   None

Authors	:	Bobby Viall			02/11/2010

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
SET		@intJobsID 			= 1374
SET		@intLogLoadID 		= -1
SET		@intTestMode 		= 1
SET		@intAuditMode		= 0
SET		@intTrackChanges	= 0


EXEC 	[dbo].[sp_JobLogic_NISD_C21_LegalEase_2010]	@intEmployersID, 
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
	SET		@intJobsID 			= 1374
	SET		@intLogLoadID 		= -1
	SET		@intTestMode 		= 1
	SET		@intAuditMode		= 0
	SET		@intTrackChanges	= 0
*/

SET NOCOUNT ON

SET @varStoredProc = 'sp_JobLogic_NISD_C21_LegalEase'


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
SET @varLogMsg = 'Update Spouse Information'

UPDATE	DO
SET		[SpouseNameFirst] 			= D.[FirstName],
		[SpouseNameLast] 			= D.[LastName]
FROM	DataOutNISDC21LegalEase2010 AS DO
INNER JOIN PersonsCampus AS P	
	ON 	P.[mapJobsID]				= DO.[mapJobsID]
	AND	P.[PersonsID]				= DO.[PersonsID]
INNER JOIN DependentsCampus AS D	
	ON 	D.[mapJobsID]				= DO.[mapJobsID]
	AND	D.[PersonsID]				= DO.[PersonsID]
	AND	D.[eeDependentRelationID]	= 2
WHERE	DO.[mapJobsID]				= @intJobsID
	AND	DO.[ErrorFlag]				IS NULL
	AND	D.[DeathDate]				IS NULL
	AND	D.[HideUnhideFlag]			<> 1

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1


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

EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutNISDC21LegalEase2010', 'PlanEffectiveDate',	994, 0
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutNISDC21LegalEase2010', 'PlanEnrollmentDate',	994, 0
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutNISDC21LegalEase2010', 'CoverageTerminationDate',	994, 0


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
									@varTableName			= 'DataOutNISDC21LegalEase2010',
									@varActionFlag			= 'T',
									@varDOFieldName			= 'CoverageTerminationDate',
									@intCoverageDate		= 1,
									@varCampusVersionTable	= '50',
									@varDateMinus1Day		= 'CoverageBeginDate',
									@varProductEmployerKey	= '30',
									@varDateForNulls		= @varValue,
									@intConvertDateFormat	= 112


		/**********************************************************************************************	
				Update Demographic Information from Campus for Records added back
				from the Archive data table.
		**********************************************************************************************/
		SET @varLogMsg = 'Update Demographic Information'
		
		UPDATE	DO
		SET		[PersonID] 		= P.[SSN],
				[NameFirst] 	= P.[FirstName],
				[NameLast] 		= P.[LastName],
				[Address1] 		= P.[Address],
				[City] 			= P.[City],
				[State] 		= P.[State],
				[ZipCode]		= P.[Zip],
				[PhoneNumber] 	= P.[HomePhone]
		FROM	DataOutNISDC21LegalEase2010 AS DO
		INNER JOIN PersonsCampus AS P	
			ON 	P.[mapJobsID]	= DO.[mapJobsID]
			AND	P.[PersonsID]	= DO.[PersonsID]
		WHERE	DO.[mapJobsID]	= @intJobsID
			AND	ISNULL(DO.[ActionFlag], '') LIKE 'T%'
		
		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1	

		/**********************************************************************************************	
				Employees should not be sent until the coverage begins
		**********************************************************************************************/
		SET @varLogMsg = 'Do not send record until the coverage begins'
		
		UPDATE	DO
		SET		[ErrorFlag]						= 87
		FROM	DataOutNISDC21LegalEase2010 DO
		WHERE	DO.[mapJobsID]					= @intJobsID
			AND	DO.[ErrorFlag]					IS NULL
			AND	CAST(DO.[PlanEffectiveDate] AS DATETIME) > GETDATE()
		
		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
				

		/**********************************************************************************************	
				Terminations will not be sent prior to the termination date
		**********************************************************************************************/
		SET @varLogMsg = 'Do not send terms if prior to the termination date'
		
		UPDATE	DO
		SET		[ErrorFlag]						= 88
		FROM	DataOutNISDC21LegalEase2010 DO
		WHERE	DO.[mapJobsID]					= @intJobsID
			AND	DO.[ActionFlag]					= 'T'
			AND	DO.[ErrorFlag]					IS NULL
			AND	DO.[CoverageTerminationDate]	IS NOT NULL
			AND	CAST(DO.[CoverageTerminationDate] AS DATETIME) > GETDATE()
		
		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	
		
		
		/**********************************************************************************************	
				Send Terms Once
		**********************************************************************************************/
		SET @varLogMsg = 'Send Terms Once'
		
		EXEC sp_br_DoNotSendTerm	@intJobsID,
									@vcTableName	= 'DataOutNISDC21LegalEase2010',
									@vcColumnName	= 'CoverageTerminationDate',
									@intTimeOrDays	= 1

		
		IF @@ERROR != 0 
		BEGIN
			SET		@intError = 10
			GOTO 	ERRORHANDLER
		END
		

		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1
	END
	

/*************************************************************************
	Date Formatting for Terms added back (if needed)
*************************************************************************/
SET @varLogMsg = 'Term add-back Formatting'

EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutNISDC21LegalEase2010', 'PlanEffectiveDate',	994, 0
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutNISDC21LegalEase2010', 'PlanEnrollmentDate',	994, 0
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutNISDC21LegalEase2010', 'CoverageTerminationDate',	994, 0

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