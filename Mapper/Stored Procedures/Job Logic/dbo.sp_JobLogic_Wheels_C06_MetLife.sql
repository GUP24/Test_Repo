CREATE PROCEDURE stage.sp_JobLogic_Wheels_C06_MetLife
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
Purpose :	This Proc will run Job specific logic for the Proprietary data 
			feed from Wheels to Metlife

Inputs  :   EmployersID
			JobID
			LoadLogID
			TestMode
			AuditMode
			TrackChanges
		
Returns :   None

Authors	:	Chris Richards		11/11/2002

History:	Chris Richards		11/11/2002	Created

			Jason Carden		4/1/2005	Modified
			:Added code to send terms once
			
			Richard W Collins	08/22/2006	Modified
			Converted to DP.NET

Notes:		

Sample:

DECLARE	@intEmployersID		int
DECLARE	@intJobsID			int
DECLARE	@intLogLoadID		int
DECLARE	@intTestMode		int
DECLARE	@intAuditMode		int
DECLARE	@intTrackChanges	int

SET 	@intEmployersID		= 22
SET		@intJobsID 			= 306
SET		@intLogLoadID 		= -1
SET		@intTestMode 		= 1
SET		@intAuditMode		= 0
SET		@intTrackChanges	= 0


EXEC 	[dbo].[sp_JobLogic_Wheels_C06_MetLife]		@intEmployersID, 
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

DECLARE	@varTableName			varchar(100)
/*
	DECLARE	@intEmployersID		int
	DECLARE	@intJobsID			int
	DECLARE	@intLogLoadID		int
	DECLARE	@intTestMode		int
	DECLARE	@intAuditMode		int
	DECLARE	@intTrackChanges	int

	SET 	@intEmployersID		= 22
	SET		@intJobsID 			= 306
	SET		@intLogLoadID 		= -1
	SET		@intTestMode 		= 1
	SET		@intAuditMode		= 0
	SET		@intTrackChanges	= 0
*/


SET NOCOUNT ON

SET	@varTableName = 'DataOutWheelsC06MetLife'

SET @varStoredProc = 'sp_JobLogic_Wheels_C06_MetLife'


/*************************************************************************
CLIENT SPECIFIC TABLES
Move the information to the CLIENT SPECIFIC TABLES
*************************************************************************/
SET @varLogMsg = 'sp_DATAOUT_Wheels_C06_MetLife'

exec sp_DATAOUT_Wheels_C06_MetLife		@intEmployersID, 
										@intJobsID
							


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
								
	
--Update the Records that are not Retire or LTD
UPDATE	DataOutWheelsC06MetLife
SET		StatusCode1 = 'A'
WHERE	mapJobsID = @intJobsID
AND		ISNUMERIC(StatusCode1) = 1

UPDATE	DataOutWheelsC06MetLife
SET		Branch2 = Branch1,
		StatusCode2 = StatusCode1
WHERE	mapJobsID = @intJobsID
							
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

EXEC sp_br_SSN_To_AllNumeric	@intEmployersID, @intJobsID, @varTableName, 'EmployeeSocialSecurityNumber'
EXEC sp_br_SSN_To_AllNumeric	@intEmployersID, @intJobsID, @varTableName, 'MemberSocialSecurityNumber'

EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @varTableName,	'MemberBirthDate',999
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @varTableName,	'EmployeesEmploymentDate',999
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @varTableName,	'CoverageStartDate1',999
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @varTableName,	'CoverageStopDate1',999
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @varTableName,	'CoverageStartDate2',999
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @varTableName,	'CoverageStopDate2',999

EXEC sp_br_ReplaceField			@intEmployersID, @intJobsID, @varTableName, 'StreetAddress', ',', NULL
EXEC sp_br_ReplaceField			@intEmployersID, @intJobsID, @varTableName, 'StreetAddress', '.', NULL
EXEC sp_br_ReplaceField			@intEmployersID, @intJobsID, @varTableName, 'AddressLine2', ',', NULL
EXEC sp_br_ReplaceField			@intEmployersID, @intJobsID, @varTableName, 'AddressLine2', '.', NULL
EXEC sp_br_ReplaceField			@intEmployersID, @intJobsID, @varTableName, 'ZipCode', '-', ''

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg

/**********************************************************************************************	
		--				Do not send term more than once
**********************************************************************************************/
UPDATE	DO
SET		[ErrorFlag] = 98
FROM	DataOutWheelsC06MetLife AS DO
		INNER JOIN ArchiveDataOutWheelsC06MetLife AS ADO
			ON 	ADO.[mapJobsID] 					= 	DO.[mapJobsID]
			AND	ADO.[MapperID] 						= 	DO.[MapperID]
			AND	ADO.[ProductsEmployerKey] 						= 	DO.[ProductsEmployerKey]
			AND ISNULL(ADO.[CoverageStopDate1], '')				=	DO.[CoverageStopDate1]
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[ErrorFlag] IS NULL
AND		DO.[CoverageStopDate1] IS NOT NULL


IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

/***********************************************************
UPDATE THE TERMINATION RECORDS
***********************************************************/
IF @intTrackChanges = 1 
	BEGIN
		/*********************************************
				Flag the New Records with a N
		*********************************************/
		SET @varLogMsg = 'sp_Change_Mark_New_Records'
		/*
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
*/
		/**********************************************************************************************	
				Set Coverage End Date for termed records
		**********************************************************************************************/
		/*
		DECLARE	@varValue	varchar(255)
		SET		@varValue = CAST(GETDATE() as varchar)
		
		EXEC sp_TC_StampTermDate	@intEmployersID 		= @intEmployersID, 
									@intJobsID 				= @intJobsID,
									@varTableName			= 'DataOutActivisionC09ADPFSAED',
									@varActionFlag			= 'T',
									@varDOFieldName			= 'HealthCareIneligibleDate',
									@intCoverageDate		= 1,
									@varCampusVersionTable	= '50',
									@varDateMinus1Day		= 'CoverageBeginDate',
									@varProductEmployerKey	= '19',
									@varDateForNulls		= @varValue,
									@intConvertDateFormat	= 999

*/
		/**********************************************************************************************	
				Update Demographic Information from Campus for Records added back
				from the Archive data table.
		**********************************************************************************************/
		
		/*
		
		
		UPDATE	DO
		SET		[LastName] = P.[LastName],
				[FirstName] = P.[FirstName]
				.
				.
				.
		FROM	DataOutXXX DO
				INNER JOIN Persons P
					ON P.[mapJobsID] = DO.[mapJobsID]
					ON P.[PersonsID] = DO.[PersonsID]
		WHERE	DO.[mapJobsID] = @intJobsID
		
		
		
		*/
		
		
		/**********************************************************************************************	
				Do not send term
		**********************************************************************************************/
			
		/*
		EXEC sp_br_DoNotSendTerm	@intJobsID,
									@vcTableName	= 'DataOUTxxx',
									@vcColumnName	= 'Fieldxxx',
									@intTimeOrDays	= 0
		*/
		/*
		IF @@ERROR != 0 
		BEGIN
			SET		@intError = 10
			GOTO 	ERRORHANDLER
		END
		
		SET @varLogMsg = 'Track Changes Logic'

		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1
*/
	END
	

/*************************************************************************
	Date Formatting for Terms added back (if needed)
*************************************************************************/
--EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutActivisionC09ADPFSAED', 'DependentCareEligDate',				999, 	0

/*
SET @varLogMsg = 'Term add-back Formatting'

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Term add-back Formatting'
*/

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
