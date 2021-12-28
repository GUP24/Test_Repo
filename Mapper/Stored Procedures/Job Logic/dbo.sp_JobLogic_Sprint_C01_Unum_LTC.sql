CREATE PROCEDURE stage.sp_JobLogic_Sprint_C01_Unum_LTC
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
			data feed from Sprint to Unum LTC

Inputs  :   EmployersID
			JobID
			LoadLogID
			TestMode
			AuditMode
			TrackChanges
		
Returns :   None

Authors	:	Christopher Richards	07/21/2003

History:	Christopher Richards	07/21/2003	Created
		
			Richard W Collins		06/08/2006	TD#1364 (BAEDI) and ITG #38250
			Updated to include changes for Nextel
			Converted to DP.NET

Notes:		

Sample:

DECLARE	@intEmployersID		int
DECLARE	@intJobsID			int
DECLARE	@intLogLoadID		int
DECLARE	@intTestMode		int
DECLARE	@intAuditMode		int
DECLARE	@intTrackChanges	int

SET 	@intEmployersID		= 42
SET		@intJobsID 			= 396
SET		@intLogLoadID 		= -1
SET		@intTestMode 		= 1
SET		@intAuditMode		= 0
SET		@intTrackChanges	= 0


EXEC 	[dbo].[sp_JobLogic_Sprint_C01_Unum_LTC]		@intEmployersID, 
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

DECLARE	@varValue	varchar(255)
/*
	DECLARE	@intEmployersID		int
	DECLARE	@intJobsID			int
	DECLARE	@intLogLoadID		int
	DECLARE	@intTestMode		int
	DECLARE	@intAuditMode		int
	DECLARE	@intTrackChanges	int

	SET 	@intEmployersID		= 42
	SET		@intJobsID 			= 396
	SET		@intLogLoadID 		= -1
	SET		@intTestMode 		= 1
	SET		@intAuditMode		= 0
	SET		@intTrackChanges	= 0
*/


SET NOCOUNT ON

SET @varStoredProc = 'sp_JobLogic_Sprint_C01_Unum_LTC'


/*************************************************************************
CLIENT SPECIFIC TABLES
Move the information to the CLIENT SPECIFIC TABLES
*************************************************************************/
EXEC sp_br_DynamicMapping	@intEmployersID, 
							@intJobsID, 
							@intLogLoadID, 
							1
							
SET @varLogMsg = 'Dynamic Mapping'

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
		EE ID Mapping for Nextel Employees Only (BAFF Class = '03')
*************************************************************************/
UPDATE	DO
SET		[C_USER_EMAIL] = PIV.[InfoField8]
FROM	DataOutSprintC01eEnroll2LTC DO
		INNER JOIN	Persons50 P
			ON	P.[mapJobsID] = DO.[mapJobsID]
			AND	P.[PersonsID] = DO.[PersonsID]
		INNER JOIN	PersonInfoValue50 PIV
			ON 	PIV.[mapJobsID] = P.[mapJobsID]
			AND	PIV.[PersonsID] = P.[PersonsID]
		INNER JOIN camClasses CL
			ON	CL.[EmployersID] = P.[EmployersID]
			AND	CL.[eeClassID]	 = P.[eeClassID]
			AND	CL.[EmployerKey] = '03'
WHERE	DO.[mapJobsID] = @intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'EE ID Mapping for Nextel Employees Only (BAFF Class = 03)', 1, -1, @@ERROR



/*************************************************************************
	All Gender for Sprint is M, all Gender for Nextel is M or F
*************************************************************************/

UPDATE	DO
SET		[AM_GENDER] = 	CASE WHEN CL.[EmployerKey] in ('01','02')	-- SPRINT
							THEN 'M'
						ELSE
							CASE WHEN P.[eeGenderID] = 2 THEN 'F'   -- Nextel, map eeGenderID 2 to F, else M
							ELSE 'M'
							END
						END
FROM	DataOutSprintC01eEnroll2LTC DO
		INNER JOIN	Persons50 P
			ON	P.[mapJobsID] = DO.[mapJobsID]
			AND	P.[PersonsID] = DO.[PersonsID]
		INNER JOIN camClasses CL
			ON	CL.[EmployersID] 	= P.[EmployersID]
			AND	CL.[eeClassID] 		= P.[eeClassID]
WHERE	DO.[mapJobsID] = @intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Gender Custom Conversion', 1, -1, @@ERROR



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

--Don't send the Decimal places for this field
UPDATE	DataOutSprintC01eEnroll2LTC
SET		CE_BENEFIT_SELECTION_AMOUNT = LEFT(CE_BENEFIT_SELECTION_AMOUNT, LEN(CE_BENEFIT_SELECTION_AMOUNT) - 3)
WHERE	mapJobsID = @intJobsID
AND 	LEN(CE_BENEFIT_SELECTION_AMOUNT) > 3
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Dont send the Decimal places for CE_BENEFIT_SELECTION_AMOUNT', 1, -1, @@ERROR

	
EXEC sp_br_ReplaceField 	@intEmployersID, @intJobsID, 'DataOutSprintC01eEnroll2LTC', 'CE_BENEFIT_SELECTION_AMOUNT', '.', ''

exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutSprintC01eEnroll2LTC', 'Z_DOH',110
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutSprintC01eEnroll2LTC', 'AN_DOB',	110
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutSprintC01eEnroll2LTC', 'CC_BENEFIT_TERM_DATE',	110
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutSprintC01eEnroll2LTC', 'BZ_BENEFIT_EFFECTIVE_DATE',	110
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutSprintC01eEnroll2LTC', 'BN_SIGNATURE_DATE',	110
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutSprintC01eEnroll2LTC', 'AD_TERM_DATE',	110


EXEC sp_br_Chop_Field 	@intEmployersID, @intJobsID, 'DataOutSprintC01eEnroll2LTC', 'AI_FIRST_NAME', 15
EXEC sp_br_Chop_Field 	@intEmployersID, @intJobsID, 'DataOutSprintC01eEnroll2LTC', 'AJ_MIDDLE_NAME', 15
EXEC sp_br_Chop_Field 	@intEmployersID, @intJobsID, 'DataOutSprintC01eEnroll2LTC', 'AK_LAST_NAME', 25
EXEC sp_br_Chop_Field 	@intEmployersID, @intJobsID, 'DataOutSprintC01eEnroll2LTC', 'AL_SUFFIX', 5


-- ISD 2006.05
EXEC sp_br_SSN_To_AllNumeric @intEmployersID, @intJobsID, 'DataOutSprintC01eEnroll2LTC', 'F_MEMBER_ID'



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
		--Flag the New Records with a N
		*********************************************/
		EXEC sp_Change_Mark_New_Records		@intEmployersID, 
											@intJobsID, 
											@vcAdditionalClause	= '',
											@intAddBackTerm		= 1,
											@intAddBackChange	= 0
		
		
		--Error out all the people who have been termd > 2 mo ago
		UPDATE	DO
		SET		ErrorFlag = '-1'
		FROM	DataOutSprintC01eEnroll2LTC DO
				INNER JOIN ArchiveDataOutSprintC01eEnroll2LTC ADO 
					ON DO.MapperID = ADO.MapperID
					AND DO.mapJobsID = ADO.mapJobsID
		WHERE	DO.mapJobsID = @intJobsID
		AND		DO.CC_BENEFIT_TERM_DATE IS NOT NULL
		AND		DATEDIFF(d,CAST(DO.CC_BENEFIT_TERM_DATE as datetime),GETDATE()) > 65
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Error all the people who have been termd > 2 mo ago', 1, -1, @@ERROR
		
		IF @@ERROR != 0 
			BEGIN
				SET @intError = 1
				GOTO ERRORHANDLER
			END
			
		
		/**********************************************************************************************	
		--		Set Coverage End Date for termed records
		**********************************************************************************************/
		SET		@varValue = CAST(GETDATE() as varchar)
		
		exec 	sp_TC_StampTermDate	@intEmployersID 		= @intEmployersID, 
									@intJobsID 				= @intJobsID,
									@varTableName			= 'DataOutSprintC01eEnroll2LTC',
									@varActionFlag			= 'T',
									@varDOFieldName			= 'CC_BENEFIT_TERM_DATE',
									@intCoverageDate		= 1,
									@varCampusVersionTable	= '50',
									@varDateMinus1Day		= 'CoverageBeginDate',
									@varProductEmployerKey	= '43',
									@varDateForNulls		= @varValue,
									@intConvertDateFormat	= 110
									
		
		--Make sure that people don't have the same begin/ end date
		UPDATE	DO
		SET		CC_BENEFIT_TERM_DATE = 	DO.BZ_BENEFIT_EFFECTIVE_DATE
		FROM	DataOutSprintC01eEnroll2LTC DO
				INNER JOIN ArchiveDataOutSprintC01eEnroll2LTC ADO
					ON	ADO.[mapJobsID]		=	DO.[mapJobsID]
					AND	ADO.[PersonsID]		=	DO.[PersonsID]
		WHERE	DO.mapJobsID = @intJobsID
		AND		DO.ActionFlag = 'T'
		AND		CAST(DO.CC_BENEFIT_TERM_DATE as datetime) < CAST(DO.BZ_BENEFIT_EFFECTIVE_DATE as datetime)
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Set CC_BENEFIT_TERM_DATE =  BZ_BENEFIT_EFFECTIVE_DATE if termed', 1, -1, @@ERROR
		
		
		-- Populate CC Benefit Term date if moving to the opt out
		UPDATE	DO
		SET		CC_BENEFIT_TERM_DATE = DateAdd(d,-1,PC.[CoverageBeginDate])
		FROM	DataOutSprintC01eEnroll2LTC DO
				INNER JOIN ArchiveDataOutSprintC01eEnroll2LTC ADO
					ON	ADO.[mapJobsID]		=	DO.[mapJobsID]
					AND	ADO.[PersonsID]		=	DO.[PersonsID]
				INNER JOIN Persons50 P
					ON 	P.[mapJobsID]		=	DO.[mapJobsID]
					AND P.[PersonsID]		=	DO.[PersonsID]
				INNER JOIN PersonCoverage PC
					ON 	PC.[mapJobsID] = DO.[mapJobsID]
					AND	PC.[PersonsID] = DO.[PersonsID]
					
		WHERE	DO.mapJobsID = @intJobsID
		AND		DO.ActionFlag = 'T'
		AND		ADO.[OptionBAFFCode] IN ('01','02','03','04','05','06','009','010','011','012')
		AND		DO.[OptionBAFFCode] = '99'
		AND		P.[eePersonStatusID] != 1
				
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Populate CC Benefit Term date if moving to the opt out', 1, -1, @@ERROR
		
		-- Update Term Reason
		UPDATE	DO
		SET		CD_BENEFIT_TERM_REASON = 'TC'
		FROM	DataOutSprintC01eEnroll2LTC DO
		WHERE	mapJobsID = @intJobsID
		AND		CC_BENEFIT_TERM_DATE IS NOT NULL
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Update Term Reason', 1, -1, @@ERROR
		
		
		--Update AD,AE Term reason
		UPDATE	DO
		SET		AD_TERM_DATE = P.[TerminationDate],
				AE_TERM_REASON = 'TE',
				CC_BENEFIT_TERM_DATE = NULL,
				CD_BENEFIT_TERM_REASON = NULL
		FROM	DataOutSprintC01eEnroll2LTC DO
				INNER JOIN Persons50 P
					ON	P.[mapJobsID] = DO.[mapJobsID]
					AND	P.[PersonsID] = DO.[PersonsID]
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		DO.[ActionFlag] = 'T'
		AND		P.[eePersonStatusID] = 1
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Update AD,AE Term reason', 1, -1, @@ERROR

	
		-- NULL AV_LANGUAGE, and eEnroll2
		UPDATE	DO
		SET		AV_LANGUAGE = NULL,
				A_eEnroll2 = NULL
		FROM	DataOutSprintC01eEnroll2LTC DO
		WHERE	DO.[mapJobsID] = @intJobsID
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'NULL AV_LANGUAGE, and eEnroll2', 1, -1, @@ERROR

		IF @@ERROR != 0 
		BEGIN
			SET		@intError = 10
			GOTO 	ERRORHANDLER
		END
		
		SET @varLogMsg = 'Track Changes Logic'
		
		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1

	END
	
/*************************************************************************
	Set date in CC to 1st of month following
*************************************************************************/

UPDATE	DO
SET		CC_BENEFIT_TERM_DATE = Cast(Month(DateAdd(m,1,DateAdd(d,-1,CC_BENEFIT_TERM_DATE))) as varchar) + '/01/' + Cast(Year(DateAdd(m,1,DateAdd(d,-1,CC_BENEFIT_TERM_DATE))) as varchar)
FROM	DataOutSprintC01eEnroll2LTC DO
WHERE	DO.[mapJobsID] = @intJobsID

/*************************************************************************
	Date Formatting for Terms added back (if needed)
*************************************************************************/
SET @varLogMsg = 'Term add-back Formatting'

EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutSprintC01eEnroll2LTC', 'CC_BENEFIT_TERM_DATE',	110
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutSprintC01eEnroll2LTC', 'AD_TERM_DATE',	110


IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Term add-back Formatting'


/*************************************************************************
HEADER / TRAILER
*************************************************************************/
DECLARE @intCount 		int
DECLARE @intPersonsID 	int

SELECT	@intCount = Count(*)
FROM	DataOutSprintC01eEnroll2LTC
WHERE	mapJobsID = @intJobsID
AND		ErrorFlag IS NULL
AND		ActionFlag IS NOT NULL
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Get Record Count for Header', 1, -1, @@ERROR
	
SELECT	@intPersonsID = MIN(PersonsID)
FROM	DataOutSprintC01eEnroll2LTC
WHERE	mapJobsID = @intJobsID
AND		ErrorFlag IS NULL
AND		ActionFlag IS NOT NULL
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Get PersonsID for 1st record', 1, -1, @@ERROR
	
UPDATE	DO
SET		A_eEnroll2 = @intCount
FROM	DataOutSprintC01eEnroll2LTC DO
WHERE	mapJobsID = @intJobsID
AND		PersonsID = @intPersonsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Update A_eEnroll2', 1, -1, @@ERROR
	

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
