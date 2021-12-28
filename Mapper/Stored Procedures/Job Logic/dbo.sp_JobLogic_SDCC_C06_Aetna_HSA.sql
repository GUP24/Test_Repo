CREATE PROCEDURE [STAGE].[sp_JobLogic_SDCC_C06_Aetna_HSA]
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
Purpose :	This Proc will run Job specific logic for the Proprietary 
			HSA data feed from Campus to SDCC Aetna

Inputs  :   EmployersID
			JobID
			LoadLogID
			TestMode
			AuditMode
			TrackChanges
		
Returns :   None

Authors	:	Gopala							08/14/2008	TD #3067 (BAEDI) and ITG #86536

History:	BViall							08/05/2009	TD #3545 (BAEDI)
														Updated	HDHPMedicalEffDate & StatusEffectiveDate criteria
														Added Family Status logic

Notes:		

Sample:

DECLARE	@intEmployersID		int
DECLARE	@intJobsID			int
DECLARE	@intLogLoadID		int
DECLARE	@intTestMode		int
DECLARE	@intAuditMode		int
DECLARE	@intTrackChanges	int

SET 	@intEmployersID		= 92
SET		@intJobsID 			= 1232
SET		@intLogLoadID 		= -1
SET		@intTestMode 		= 1
SET		@intAuditMode		= 0
SET		@intTrackChanges	= 0


EXEC 	[dbo].[sp_JobLogic_SDCC_C06_Aetna_HSA]	@intEmployersID, 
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

DECLARE @varEnrollmentDate		varchar(20)
DECLARE @varSuppLifeDate		varchar(20)
DECLARE @dteSuppLifeDate		datetime
/*
	DECLARE	@intEmployersID		int
	DECLARE	@intJobsID			int
	DECLARE	@intLogLoadID		int
	DECLARE	@intTestMode		int
	DECLARE	@intAuditMode		int
	DECLARE	@intTrackChanges	int

	SET 	@intEmployersID		= 92
	SET		@intJobsID 			= 1232
	SET		@intLogLoadID 		= -1
	SET		@intTestMode 		= 1
	SET		@intAuditMode		= 0
	SET		@intTrackChanges	= 0
*/


SET NOCOUNT ON


SET @varStoredProc = 'sp_JobLogic_SDCC_C06_Aetna_HSA'

SET @varEnrollmentDate = '10/1/2006'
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
		Set Address from Additional Info table 
*************************************************************************/
SET @varLogMsg = 'Set Address from Additional Info table'

--TaxFlag
UPDATE	DO
SET		[EmployeeAddress1] = 	PA.[MailingAddress],
		[EmployeeAddress2] = 	PA.[MailingAddress1],
		[EmployeeCity] = 		PA.[MailingCity],
		[EmployeeState] = 		PA.[MailingState],
		[EmployeeZip] = 		PA.[MailingZip]
FROM	DataOutSDCCC06HSAEmployeeData DO
		INNER JOIN	PersonAdditionalInfo50 AS PA
			ON		PA.[mapJobsID]				=	DO.[mapJobsID]
			AND		PA.[PersonsID]				=	DO.[PersonsID]
			AND		PA.[MailingAddress]			IS NOT NULL
			AND		PA.[MailingCity]			IS NOT NULL
WHERE	DO.[mapJobsID] = @intJobsID

	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
	
/*************************************************************************
		Set Family Status 
*************************************************************************/
SET @varLogMsg = 'Set Family Status for all Employees'

--TaxFlag
UPDATE	DO
SET		[FamilyStatus]	= CASE	PC.eeCoverageLevelsID
							WHEN 1 THEN 'I'
							ELSE		'F'
						  END
FROM	DataOutSDCCC06HSAEmployeeData DO
		INNER JOIN	Persons50 AS P
			ON		P.[mapJobsID]				=	DO.[mapJobsID]
			AND		P.[PersonsID]				=	DO.[PersonsID]
		INNER JOIN PersonCoverage50 AS PC
			ON 		PC.[mapJobsID] 				= 	P.[mapJobsID] 
			AND 	PC.[PersonsID] 				= 	P.[PersonsID]
		INNER JOIN camProducts AS PROD
			ON 	PROD.[ProductsID] 			= 	PC.[ProductsID]
		INNER JOIN camOptions AS OPT
			ON 	OPT.[ProductsID] 			= 	PC.[ProductsID]
			AND OPT.[OptionsID] 			= 	PC.[OptionsID]			
			AND OPT.[OptOutFlag]			=	0
WHERE	DO.[mapJobsID] = @intJobsID
AND		PROD.[EmployerKey]	IN ('1')
AND		OPT.[EmployerKey]	IN ('8','9')

	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
	
/*************************************************************************
		Set HDHP Medical Eff Date 
*************************************************************************/
SET @varLogMsg = 'Set HDHP Medical Eff Date for all Employees'

--TaxFlag
UPDATE	DO
SET		[HDHPMedicalEffDate] = CONVERT(VARCHAR, dbo.mapMaxDate(PC.[CoverageBeginDate], PC.[CoverageChangeDate]),  101)
FROM	DataOutSDCCC06HSAEmployeeData DO
		INNER JOIN	Persons50 AS P
			ON		P.[mapJobsID]				=	DO.[mapJobsID]
			AND		P.[PersonsID]				=	DO.[PersonsID]
		INNER JOIN PersonCoverage50 AS PC
			ON 		PC.[mapJobsID] 				= 	P.[mapJobsID] 
			AND 	PC.[PersonsID] 				= 	P.[PersonsID]
		INNER JOIN camProducts AS PROD
			ON 	PROD.[ProductsID] 			= 	PC.[ProductsID]
		INNER JOIN camOptions AS OPT
			ON 	OPT.[ProductsID] 			= 	PC.[ProductsID]
			AND OPT.[OptionsID] 			= 	PC.[OptionsID]			
			AND OPT.[OptOutFlag]			=	0
WHERE	DO.[mapJobsID] = @intJobsID
AND		PROD.[EmployerKey]	IN ('1')
AND		OPT.[EmployerKey]	IN ('8','9')

	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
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

EXEC sp_br_ReplaceField 		@intEmployersID, @intJobsID, 'DataOutSDCCC06HSAEmployeeData', 'SSN', '-', '', 0
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutSDCCC06HSAEmployeeData', 'DateofBirth',	999, 	0
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutSDCCC06HSAEmployeeData', 'OriginalParticipationDate',	999, 	0
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutSDCCC06HSAEmployeeData', 'StatusEffectiveDate',	999, 	0
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutSDCCC06HSAEmployeeData', 'HDHPMedicalEffDate',	999, 	0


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
											@vcAdditionalClause	= 	'',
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
		
		UPDATE	DO
		SET		[StatusEffectiveDate] = CONVERT(VARCHAR, PC.[CoverageEndDate], 101)
		FROM	DataOutSDCCC06HSAEmployeeData DO
				INNER JOIN	Persons50 AS P
					ON		P.[mapJobsID]			=	DO.[mapJobsID]
					AND		P.[PersonsID]			=	DO.[PersonsID]
				INNER JOIN PersonCoverage50 AS PC
					ON 		PC.[mapJobsID] 			= 	P.[mapJobsID] 
					AND 	PC.[PersonsID] 			= 	P.[PersonsID]
				INNER JOIN camProducts AS PROD
					ON 	PROD.[ProductsID] 			= 	PC.[ProductsID]
					AND	PROD.[EmployerKey]			IN ('24')
				INNER JOIN camOptions AS OPT
					ON 	OPT.[ProductsID] 			= 	PC.[ProductsID]
					AND OPT.[OptionsID] 			= 	PC.[OptionsID]			
					AND OPT.[OptOutFlag]			=	1
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		DO.[ActionFlag] = 'T'

		/*************************************************************************
			Update Status for New and Term'd records
		*************************************************************************/
		SET @varLogMsg = 'Update Status '

		UPDATE	DO
		SET		[Status] = 
				CASE DO.ActionFlag
					WHEN 'N' THEN 'A'
					WHEN 'T' THEN 'T'
					ELSE 'E'
				END
		FROM	DataOutSDCCC06HSAEmployeeData	DO
		WHERE	DO.[mapJobsID] = @intJobsID
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		

		IF @@ERROR != 0 
		BEGIN
			SET		@intError = 10
			GOTO 	ERRORHANDLER
		END

		SET @varLogMsg = 'Track Changes Logic'
		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1


	END
	

/*************************************************************************
	Date Formatting for Terms added back (if needed)
*************************************************************************/

SET @varLogMsg = 'Term add-back Formatting'

EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutSDCCC06HSAEmployeeData', 'StatusEffectiveDate',	999, 	0

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Term add-back Formatting'


/*************************************************************************
	Send Terms Once
*************************************************************************/

SET @varLogMsg = 'Send Terms Once'

		UPDATE	DO
		SET		[ErrorFlag] = '1'
		FROM	DataOutSDCCC06HSAEmployeeData DO
				INNER JOIN ArchiveDataOutSDCCC06HSAEmployeeData ADO
					ON		ADO.[mapJobsID]		=		DO.[mapJobsID]
					AND		ADO.[PersonsID]		=		DO.[PersonsID]
		WHERE	DO.[mapJobsID]		= @intJobsID
		AND		DO.[ActionFlag] 	= 'T'
		AND		ADO.[ActionFlag] 	= 'T'

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Term add-back Formatting'


/*************************************************************************
	Date Formatting for Header Record
*************************************************************************/

SET @varLogMsg = 'Header record Formatting'

EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutSDCCC06HSAHeader', 'AccruedDate',	999, 	0

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Term add-back Formatting'

/*************************************************************************
		UPDATE COUNT ON Total Record 
*************************************************************************/

SET @varLogMsg = 'Get Total count'

DECLARE	@varTotals		int
SET @varTotals = (SELECT	COUNT(PersonsID) + 2 -- Header and total records
FROM	DataOutSDCCC06HSAEmployeeData
WHERE	mapJobsID = @intJobsID
AND	ErrorFlag IS NULL
AND ActionFlag IS NOT NULL)

	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR

SET @varLogMsg = 'Update Total count'

UPDATE	DO
SET		[TotalNumberofRecords] = CAST(@varTotals as varchar)
FROM	DataOutSDCCC06HSATotals DO
WHERE	DO.[mapJobsID] = @intJobsID

	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR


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