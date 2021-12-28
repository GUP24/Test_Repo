CREATE PROCEDURE [STAGE].[sp_JobLogic_GBOPHB_S31_Optional_Life_Billing_ESO]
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
Purpose :	This Proc will run Job specific logic for the 
			eEnroll2 formatted Optional Life Billing for GBOPHB to ESO

Inputs  :   EmployersID
			JobID
			LoadLogID
			TestMode
			AuditMode
			TrackChanges
		
Returns :   None

Authors	:	Richard W Collins		03/23/2009	TD#3429 (BAEDI) and ITG #101103

History:	Gopala					02/16/2010	TD#3764 (BAEDI)
									Added logic for NY flag - bypass salary and persons datachange dates per ISD
			
			Jeremy					06/30/2010	QC#91551
									Removed some effective date logic to allow correct effective date to be selected.															
Notes:		

Sample:

DECLARE	@intEmployersID		int
DECLARE	@intJobsID			int
DECLARE	@intLogLoadID		int
DECLARE	@intTestMode		int
DECLARE	@intAuditMode		int
DECLARE	@intTrackChanges	int

SET 	@intEmployersID		= 119
SET		@intJobsID 			= 1301
SET		@intLogLoadID 		= -1
SET		@intTestMode 		= 1
SET		@intAuditMode		= 0
SET		@intTrackChanges	= 1


EXEC 	[dbo].[sp_JobLogic_GBOPHB_S31_Optional_Life_Billing_ESO]	@intEmployersID, 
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
DECLARE	@vcRegValue				varchar(255)


/*
	DECLARE	@intEmployersID		int
	DECLARE	@intJobsID			int
	DECLARE	@intLogLoadID		int
	DECLARE	@intTestMode		int
	DECLARE	@intAuditMode		int
	DECLARE	@intTrackChanges	int

	SET 	@intEmployersID		= 119
	SET		@intJobsID 			= 1301
	SET		@intLogLoadID 		= -1
	SET		@intTestMode 		= 1
	SET		@intAuditMode		= 0
	SET		@intTrackChanges	= 1
*/


/*************************************************************************
	Determine Job mode (CY/NY)
*************************************************************************/

DECLARE @intNextYear as int

SELECT	@intNextYear = [NextYearMode]
FROM	mapJobsPrefs
WHERE	mapJobsID = @intJobsID


SET NOCOUNT ON

SET @varStoredProc = 'sp_JobLogic_GBOPHB_S31_Optional_Life_Billing_ESO'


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
		Additional Mapping (if any)
*************************************************************************/

/*************************************************************************
		Mapping for Eligible Dep 1 and 2
*************************************************************************/

SET @varLogMsg = 'Eligible Dep 1 and 2 Mapping'

UPDATE	DO
SET		EligibleDep1 = 'Y'
FROM	DataOutGBOPHBS31eEnroll2ESO DO
	 	INNER JOIN PersonCoverage50 AS PC		
			ON 	PC.[mapJobsID]		=	DO.[mapJobsID]
			AND	PC.[PersonsID]		= 	DO.[PersonsID]
		INNER JOIN camProducts AS PROD		
			ON  PROD.[ProductsID] 	= 	PC.[ProductsID]
			AND	PROD.[EmployerKey]	=	'16'
		INNER JOIN camOptions AS OPT			
			ON  OPT.[ProductsID] 	= 	PC.[ProductsID]
			AND OPT.[OptionsID] 	= 	PC.[OptionsID]
			AND	OPT.[EmployerKey]	IN ('1','2')
WHERE	DO.[mapJobsID] = @intJobsID

UPDATE	DO
SET		EligibleDep2 = 'Y'
FROM	DataOutGBOPHBS31eEnroll2ESO DO
	 	INNER JOIN PersonCoverage50 AS PC		
			ON 	PC.[mapJobsID]		=	DO.[mapJobsID]
			AND	PC.[PersonsID]		= 	DO.[PersonsID]
		INNER JOIN camProducts AS PROD		
			ON  PROD.[ProductsID] 	= 	PC.[ProductsID]
			AND	PROD.[EmployerKey]	=	'18'
		INNER JOIN camOptions AS OPT			
			ON  OPT.[ProductsID] 	= 	PC.[ProductsID]
			AND OPT.[OptionsID] 	= 	PC.[OptionsID]
			AND	OPT.[EmployerKey]	IN ('1','2')
WHERE	DO.[mapJobsID] = @intJobsID

	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR				

/*************************************************************************
		Mapping for Family Indicator
*************************************************************************/
SET @varLogMsg = 'Mapping for Family Indicator'

UPDATE	DO
SET		FamilyIndicator = 
			CASE 
				WHEN EligibleDep1 = 'Y' 	AND EligibleDep2 = 'Y' 		THEN 'A'
				WHEN EligibleDep1 = 'Y' 	AND EligibleDep2 = 'N'	 	THEN 'B'
				WHEN EligibleDep1 = 'N' 	AND EligibleDep2 = 'N'	 	THEN 'C'
				WHEN EligibleDep1 = 'N'		AND EligibleDep2 = 'Y' 		THEN 'D'
			END				
FROM	DataOutGBOPHBS31eEnroll2ESO DO
WHERE	DO.[mapJobsID] = @intJobsID

	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		

/*************************************************************************
		Spouse Mapping
*************************************************************************/
SET @varLogMsg = 'Spouse Info Mapping'


UPDATE	DO
SET		[SpouseName] = D.[FirstName],
		[Rel] = 
			CASE 
				WHEN eeGenderID = 1 THEN 'H'
				WHEN eeGenderID = 2 THEN 'W'
			END,				
		[Sex] = 
			CASE 
				WHEN eeGenderID = 1 THEN 'M'
				WHEN eeGenderID = 2 THEN 'F'
			END,				
		[SpouseDOB] = D.[DateofBirth],
		[SpouseStatus]	=	'A'
FROM	DataOutGBOPHBS31eEnroll2ESO DO
	 	INNER JOIN PersonCoverage50 AS PC		
			ON 	PC.[mapJobsID]		=	DO.[mapJobsID]
			AND	PC.[PersonsID]		= 	DO.[PersonsID]
		INNER JOIN camProducts AS PROD		
			ON  PROD.[ProductsID] 	= 	PC.[ProductsID]
			AND	PROD.[EmployerKey]	=	'16'
		INNER JOIN camOptions AS OPT			
			ON  OPT.[ProductsID] 	= 	PC.[ProductsID]
			AND OPT.[OptionsID] 	= 	PC.[OptionsID]
			AND	OPT.[EmployerKey]	IN ('1','2')
		INNER JOIN Dependents50 D
			ON	D.[PersonsID] 		=	DO.[PersonsID]
			AND D.[eeDependentRelationID] = 2 --Spouse only
WHERE	DO.[mapJobsID] = @intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	

SET @varLogMsg = 'Spouse Info Formatting'
UPDATE	DO
SET		[SpouseName] = 
		CASE
		WHEN LEN(ISNULL([SpouseName],'')) < 6
			THEN ISNULL([SpouseName],'') + REPLICATE(' ',6-LEN(ISNULL([SpouseName],'')))
		ELSE DO.[SpouseName]
		end
FROM	DataOutGBOPHBS31eEnroll2ESO DO
WHERE	mapJobsID = @intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	
	
/*************************************************************************
		Child Mapping
*************************************************************************/
SET @varLogMsg = 'Child Product Mapping'

UPDATE	DO
SET		[Child] = '1'
FROM	DataOutGBOPHBS31eEnroll2ESO DO
	 	INNER JOIN PersonCoverage50 AS PC		
			ON 	PC.[mapJobsID]		=	DO.[mapJobsID]
			AND	PC.[PersonsID]		= 	DO.[PersonsID]
		INNER JOIN camProducts AS PROD		
			ON  PROD.[ProductsID] 	= 	PC.[ProductsID]
			AND	PROD.[EmployerKey]	=	'18'
		INNER JOIN camOptions AS OPT			
			ON  OPT.[ProductsID] 	= 	PC.[ProductsID]
			AND OPT.[OptionsID] 	= 	PC.[OptionsID]
			AND	OPT.[EmployerKey]	IN ('1','2')
WHERE	DO.[mapJobsID] = @intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	
	
/*************************************************************************
		LS Coverage
*************************************************************************/
SET @varLogMsg = 'LS Coverage Mapping'

UPDATE	DO
SET		[LSCoverage] = PC.[Volume]
FROM	DataOutGBOPHBS31eEnroll2ESO DO
	 	INNER JOIN PersonCoverage50 AS PC		
			ON 	PC.[mapJobsID]		=	DO.[mapJobsID]
			AND	PC.[PersonsID]		= 	DO.[PersonsID]
		INNER JOIN camProducts AS PROD		
			ON  PROD.[ProductsID] 	= 	PC.[ProductsID]
			AND	PROD.[EmployerKey]	=	'16'
		INNER JOIN camOptions AS OPT			
			ON  OPT.[ProductsID] 	= 	PC.[ProductsID]
			AND OPT.[OptionsID] 	= 	PC.[OptionsID]
			AND	OPT.[EmployerKey]	IN ('1','2')
WHERE	DO.[mapJobsID] = @intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	
	
/*************************************************************************
		LM Coverage
*************************************************************************/
SET @varLogMsg = 'LM Coverage Mapping'

UPDATE	DO
SET		[LMCoverage] = PC.[Volume]
FROM	DataOutGBOPHBS31eEnroll2ESO DO
	 	INNER JOIN PersonCoverage50 AS PC		
			ON 	PC.[mapJobsID]		=	DO.[mapJobsID]
			AND	PC.[PersonsID]		= 	DO.[PersonsID]
		INNER JOIN camProducts AS PROD		
			ON  PROD.[ProductsID] 	= 	PC.[ProductsID]
			AND	PROD.[EmployerKey]	=	'14'
		INNER JOIN camOptions AS OPT			
			ON  OPT.[ProductsID] 	= 	PC.[ProductsID]
			AND OPT.[OptionsID] 	= 	PC.[OptionsID]
			AND	OPT.[EmployerKey]	IN ('1','2')
WHERE	DO.[mapJobsID] = @intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	
	
/*************************************************************************
		AM Coverage
*************************************************************************/
SET @varLogMsg = 'AM Coverage Mapping'

UPDATE	DO
SET		[AMCoverage] = PC.[Volume]
FROM	DataOutGBOPHBS31eEnroll2ESO DO
	 	INNER JOIN PersonCoverage50 AS PC		
			ON 	PC.[mapJobsID]		=	DO.[mapJobsID]
			AND	PC.[PersonsID]		= 	DO.[PersonsID]
		INNER JOIN camProducts AS PROD		
			ON  PROD.[ProductsID] 	= 	PC.[ProductsID]
			AND	PROD.[EmployerKey]	=	'8'
		INNER JOIN camOptions AS OPT			
			ON  OPT.[ProductsID] 	= 	PC.[ProductsID]
			AND OPT.[OptionsID] 	= 	PC.[OptionsID]
			AND	OPT.[EmployerKey]	IN ('1','2')
WHERE	DO.[mapJobsID] = @intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	
	
/*************************************************************************
		LC Coverage
*************************************************************************/
SET @varLogMsg = 'LC Coverage Mapping'

UPDATE	DO
SET		[LCCoverage] = PC.[Volume]
FROM	DataOutGBOPHBS31eEnroll2ESO DO
	 	INNER JOIN PersonCoverage50 AS PC		
			ON 	PC.[mapJobsID]		=	DO.[mapJobsID]
			AND	PC.[PersonsID]		= 	DO.[PersonsID]
		INNER JOIN camProducts AS PROD		
			ON  PROD.[ProductsID] 	= 	PC.[ProductsID]
			AND	PROD.[EmployerKey]	=	'18'
		INNER JOIN camOptions AS OPT			
			ON  OPT.[ProductsID] 	= 	PC.[ProductsID]
			AND OPT.[OptionsID] 	= 	PC.[OptionsID]
			AND	OPT.[EmployerKey]	IN ('1','2')
WHERE	DO.[mapJobsID] = @intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	


/*************************************************************************
		Effective Date Logic
*************************************************************************/
SET @varLogMsg = 'Effective Date Mapping'

--TD#3764
IF(@intNextYear = 1) 
	BEGIN

			UPDATE	DO
			SET		[EffectiveDate] = NULL
			FROM	DataOutGBOPHBS31eEnroll2ESO DO
			WHERE	DO.[mapJobsID] = @intJobsID
	END
ELSE
	BEGIN
			UPDATE	DO
			SET		[EffectiveDate] = dbo.mapMaxDate
							(
							CAST(P.[DataChangeDate] AS DATETIME), 
							CAST(PSV.[DataChangeDate] AS DATETIME) 
							)
			FROM	DataOutGBOPHBS31eEnroll2ESO DO
					INNER JOIN Persons50 AS P
						ON 	P.[mapJobsID]		=	DO.[mapJobsID]
						AND	P.[PersonsID]		= 	DO.[PersonsID]
					INNER JOIN PersonSalaryValue50 AS PSV		
						ON 	PSV.[mapJobsID]		=	DO.[mapJobsID]
						AND	PSV.[PersonsID]		= 	DO.[PersonsID]
			WHERE	DO.[mapJobsID] = @intJobsID
	END

UPDATE	DO
SET		[EffectiveDate] = dbo.mapMaxDate
				(
				CAST(DO.[EffectiveDate] AS DATETIME), 
				CAST(ISNULL(PC.[CoverageBeginDate],'01/01/1900') AS DATETIME)
				)
FROM	DataOutGBOPHBS31eEnroll2ESO DO
	 	INNER JOIN PersonCoverage50 AS PC		
			ON 	PC.[mapJobsID]		=	DO.[mapJobsID]
			AND	PC.[PersonsID]		= 	DO.[PersonsID]
		INNER JOIN camProducts AS PROD		
			ON  PROD.[ProductsID] 	= 	PC.[ProductsID]
			AND	PROD.[EmployerKey]	=	'8'
		INNER JOIN camOptions AS OPT			
			ON  OPT.[ProductsID] 	= 	PC.[ProductsID]
			AND OPT.[OptionsID] 	= 	PC.[OptionsID]
--QC91551	AND	OPT.[EmployerKey]	IN ('1','2')
WHERE	DO.[mapJobsID] = @intJobsID

UPDATE	DO
SET		[EffectiveDate] = dbo.mapMaxDate
				(
				CAST(DO.[EffectiveDate] AS DATETIME), 
				CAST(ISNULL(PC.[CoverageBeginDate],'01/01/1900') AS DATETIME)
				)
FROM	DataOutGBOPHBS31eEnroll2ESO DO
	 	INNER JOIN PersonCoverage50 AS PC		
			ON 	PC.[mapJobsID]		=	DO.[mapJobsID]
			AND	PC.[PersonsID]		= 	DO.[PersonsID]
		INNER JOIN camProducts AS PROD		
			ON  PROD.[ProductsID] 	= 	PC.[ProductsID]
			AND	PROD.[EmployerKey]	=	'14'
		INNER JOIN camOptions AS OPT			
			ON  OPT.[ProductsID] 	= 	PC.[ProductsID]
			AND OPT.[OptionsID] 	= 	PC.[OptionsID]
			AND	OPT.[EmployerKey]	IN ('1','2')
WHERE	DO.[mapJobsID] = @intJobsID

UPDATE	DO
SET		[EffectiveDate] = dbo.mapMaxDate
				(
				CAST(DO.[EffectiveDate] AS DATETIME), 
				CAST(ISNULL(PC.[CoverageBeginDate],'01/01/1900') AS DATETIME)
				)
FROM	DataOutGBOPHBS31eEnroll2ESO DO
	 	INNER JOIN PersonCoverage50 AS PC		
			ON 	PC.[mapJobsID]		=	DO.[mapJobsID]
			AND	PC.[PersonsID]		= 	DO.[PersonsID]
		INNER JOIN camProducts AS PROD		
			ON  PROD.[ProductsID] 	= 	PC.[ProductsID]
			AND	PROD.[EmployerKey]	=	'16'
		INNER JOIN camOptions AS OPT			
			ON  OPT.[ProductsID] 	= 	PC.[ProductsID]
			AND OPT.[OptionsID] 	= 	PC.[OptionsID]
--QC91551	AND	OPT.[EmployerKey]	IN ('1','2')
WHERE	DO.[mapJobsID] = @intJobsID

UPDATE	DO
SET		[EffectiveDate] = dbo.mapMaxDate
				(
				CAST(DO.[EffectiveDate] AS DATETIME), 
				CAST(ISNULL(PC.[CoverageBeginDate],'01/01/1900') AS DATETIME)
				)
FROM	DataOutGBOPHBS31eEnroll2ESO DO
	 	INNER JOIN PersonCoverage50 AS PC		
			ON 	PC.[mapJobsID]		=	DO.[mapJobsID]
			AND	PC.[PersonsID]		= 	DO.[PersonsID]
		INNER JOIN camProducts AS PROD		
			ON  PROD.[ProductsID] 	= 	PC.[ProductsID]
			AND	PROD.[EmployerKey]	=	'18'
		INNER JOIN camOptions AS OPT			
			ON  OPT.[ProductsID] 	= 	PC.[ProductsID]
			AND OPT.[OptionsID] 	= 	PC.[OptionsID]
--QC91551	AND	OPT.[EmployerKey]	IN ('1','2')
WHERE	DO.[mapJobsID] = @intJobsID

	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	


/*************************************************************************
BUSINESS RULE
*************************************************************************/

SET @varLogMsg = 'Business Rules'

EXEC sp_br_ReplaceField 		@intEmployersID, @intJobsID, 'DataOutGBOPHBS31eEnroll2ESO', 'SSN', '-', '', 0

EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutGBOPHBS31eEnroll2ESO', 'DOH',	101, 	0
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutGBOPHBS31eEnroll2ESO', 'EffectiveDate',	101, 	0
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutGBOPHBS31eEnroll2ESO', 'DOB',	101, 	0
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutGBOPHBS31eEnroll2ESO', 'SpouseDOB',	101, 	0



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

		/*************************************************************************
				Termination Date and Term Reason Logic 
		*************************************************************************/	
		
		/*************************************************************************
				Send Term Date when eePersonStatusID = 1
		*************************************************************************/	
		SET @varLogMsg = 'Send TerminationDate Date when eePersonStatusID = 1'

		UPDATE	DO
		SET		[TermDate]		=	 P.[TerminationDate],
				[TermReason]	=	'TE'
		FROM	DataOutGBOPHBS31eEnroll2ESO DO
				INNER JOIN Persons50 AS P		
					ON 	P.[mapJobsID]		=	DO.[mapJobsID]
					AND	P.[PersonsID]		= 	DO.[PersonsID]
					AND P.[eePersonStatusID]=	'1'
					AND ISNULL(DO.[ActionFlag],'') = 'T'
		WHERE	DO.[mapJobsID] = @intJobsID
	
		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1
		
		/*************************************************************************
				Send Term Date when eePersonStatusID = 2
		*************************************************************************/	
		SET @varLogMsg = 'Send Death Date when eePersonStatusID = 2'

		UPDATE	DO
		SET		[TermDate] 		= P.[DeathDate],
				[TermReason]	=	'DT'
		FROM	DataOutGBOPHBS31eEnroll2ESO DO
				INNER JOIN Persons50 AS P		
					ON 	P.[mapJobsID]		=	DO.[mapJobsID]
					AND	P.[PersonsID]		= 	DO.[PersonsID]
					AND P.[eePersonStatusID]=	'2'
					AND ISNULL(DO.[ActionFlag],'') = 'T'
		WHERE	DO.[mapJobsID] = @intJobsID
	
		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1
		
		/*************************************************************************
				Send Term Date when eePersonStatusID = 14 and eeClassID = 12
		*************************************************************************/	
		SET @varLogMsg = 'Send Term Date when eePersonStatusID = 14 and eeClassID = 12'

		UPDATE	DO
		SET		[TermDate] 		= 	PC.[CoverageEndDate],
				[TermReason]	=	'IN'
		FROM	DataOutGBOPHBS31eEnroll2ESO DO
				INNER JOIN Persons50 AS P		
					ON 	P.[mapJobsID]		=	DO.[mapJobsID]
					AND	P.[PersonsID]		= 	DO.[PersonsID]
					AND P.[eePersonStatusID]=	'14'
					AND P.[eeClassID]		=	'12'
				INNER JOIN PersonCoverage50 AS PC		
					ON 	PC.[mapJobsID]		=	DO.[mapJobsID]
					AND	PC.[PersonsID]		= 	DO.[PersonsID]
					AND PC.[CoverageEndDate] IS NOT NULL
				INNER JOIN camProducts AS PROD		
					ON  PROD.[ProductsID] 	= 	PC.[ProductsID]
					AND	PROD.[EmployerKey]	=	'14'
		WHERE	DO.[mapJobsID] = @intJobsID
				AND ISNULL(DO.[ActionFlag],'') IN ('N','T')
				AND DO.[TermDate] IS NULL
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1
			
		/*************************************************************************
				Send Term Date when eePersonStatusID = 14 and eeClassID != 12
				and option changes from 1,2 to 98,99
		*************************************************************************/	
		SET @varLogMsg = 'Send Term Date when eePersonStatusID = 14 and eeClassID = !12'

		UPDATE	DO
		SET		[TermDate] 		= 	PC.[CoverageBeginDate],
				[TermReason]	=	'DC'
		FROM	DataOutGBOPHBS31eEnroll2ESO DO
				INNER JOIN Persons50 AS P		
					ON 	P.[mapJobsID]		=	DO.[mapJobsID]
					AND	P.[PersonsID]		= 	DO.[PersonsID]
					AND P.[eePersonStatusID]=	'14'
				INNER JOIN PersonCoverage50 AS PC		
					ON 	PC.[mapJobsID]		=	DO.[mapJobsID]
					AND	PC.[PersonsID]		= 	DO.[PersonsID]
				INNER JOIN camProducts AS PROD		
					ON  PROD.[ProductsID] 	= 	PC.[ProductsID]
					AND	PROD.[EmployerKey]	=	'14'
				INNER JOIN camOptions AS OPT			
					ON  OPT.[ProductsID] 	= 	PC.[ProductsID]
					AND OPT.[OptionsID] 	= 	PC.[OptionsID]
					AND	OPT.[EmployerKey]	IN ('98','99')
		WHERE	DO.[mapJobsID] = @intJobsID
				AND ISNULL(DO.[ActionFlag],'') = 'T'
				AND	DO.[LMCoverage] IS NOT NULL
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1
			
	/*************************************************************************
				Status  - for New, Rehire or reporting for the first time
		*************************************************************************/	
		SET @varLogMsg = 'Send TerminationDate Date when eePersonStatusID = 1'

		UPDATE	DO
		SET		[Status]		=	 'A'
		FROM	DataOutGBOPHBS31eEnroll2ESO DO
				INNER JOIN Persons50 AS P		
					ON 	P.[mapJobsID]		=	DO.[mapJobsID]
					AND	P.[PersonsID]		= 	DO.[PersonsID]
		WHERE	DO.[mapJobsID] = @intJobsID
		AND ISNULL(DO.[ActionFlag],'') = 'N'
	
		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1
			
			
		/***************************
		
		
		
		
		
			TODO: Code remaining cases for Term Date / Reason for IN
			
			
			
			
			
			
		***************************/
		
		
		
		
		
		
		/*************************************************************************
				Send Retirement Date when eePersonStatusID = 3
		*************************************************************************/	
		SET @varLogMsg = 'Send Retirement Date when eePersonStatusID = 3 RT'

		UPDATE	DO
		SET		[TermDate] 		= P.[RetirementDate],
				[TermReason]	=	'RT',
				[EffectiveDate]	=	Null,
				[Status]		=	Null
		FROM	DataOutGBOPHBS31eEnroll2ESO DO
				INNER JOIN Persons50 AS P		
					ON 	P.[mapJobsID]		=	DO.[mapJobsID]
					AND	P.[PersonsID]		= 	DO.[PersonsID]
					AND P.[eePersonStatusID]=	'3'
					AND ISNULL(DO.[ActionFlag],'') = 'T'
		WHERE	DO.[mapJobsID] = @intJobsID
	
		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1
		
		
		
		/*************************************************************************
				If personStatusID = 1,2 or 3, do not send Effective Date or status
		*************************************************************************/	
		SET @varLogMsg = 'personStatusID = 1,2 or 3, do not send Effective Date or status'

		UPDATE	DO
		SET		[EffectiveDate]	=	Null,
				[Status]		=	Null
		FROM	DataOutGBOPHBS31eEnroll2ESO DO
				INNER JOIN Persons50 AS P		
					ON 	P.[mapJobsID]		=	DO.[mapJobsID]
					AND	P.[PersonsID]		= 	DO.[PersonsID]
					AND P.[eePersonStatusID] IN	(1,2,3)
				INNER JOIN PersonCoverage50 AS PC		
					ON 	PC.[mapJobsID]		=	DO.[mapJobsID]
					AND	PC.[PersonsID]		= 	DO.[PersonsID]
				INNER JOIN camProducts AS PROD		
					ON  PROD.[ProductsID] 	= 	PC.[ProductsID]
					AND	PROD.[EmployerKey]	=	'14'
				INNER JOIN camOptions AS OPT			
					ON  OPT.[ProductsID] 	= 	PC.[ProductsID]
					AND OPT.[OptionsID] 	= 	PC.[OptionsID]
					AND	OPT.[EmployerKey]	IN ('1','2')
		WHERE	DO.[mapJobsID] = @intJobsID
					AND ISNULL(DO.[ActionFlag],'') = 'T'
	
		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1
		
		/*************************************************************************
		If personStatusID = 14 and class id 12, do not send Effective Date or status
		*************************************************************************/	
		SET @varLogMsg = 'personStatusID = 14 and class id 12, do not send Effective Date or status'

		UPDATE	DO
		SET		[EffectiveDate]	=	Null,
				[Status]		=	Null
		FROM	DataOutGBOPHBS31eEnroll2ESO DO
				INNER JOIN Persons50 AS P		
					ON 	P.[mapJobsID]		=	DO.[mapJobsID]
					AND	P.[PersonsID]		= 	DO.[PersonsID]
					AND P.[eePersonStatusID] = 14
					AND P.[eeClassID]		=	'12'
				INNER JOIN PersonCoverage50 AS PC		
					ON 	PC.[mapJobsID]		=	DO.[mapJobsID]
					AND	PC.[PersonsID]		= 	DO.[PersonsID]
				INNER JOIN camProducts AS PROD		
					ON  PROD.[ProductsID] 	= 	PC.[ProductsID]
					AND	PROD.[EmployerKey]	=	'14'
				INNER JOIN camOptions AS OPT			
					ON  OPT.[ProductsID] 	= 	PC.[ProductsID]
					AND OPT.[OptionsID] 	= 	PC.[OptionsID]
					AND	OPT.[EmployerKey]	IN ('1','2')
		WHERE	DO.[mapJobsID] = @intJobsID
					AND ISNULL(DO.[ActionFlag],'') = 'T'
	
		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1

		/*************************************************************************
		If personStatusID = 14 and class id !12 and opt out, do not send Effective Date or status
		*************************************************************************/	
		SET @varLogMsg = 'personStatusID = 14 and class id !12 and opt out, do not send Effective Date or status'

		UPDATE	DO
		SET		[EffectiveDate]	=	Null,
				[Status]		=	Null
		FROM	DataOutGBOPHBS31eEnroll2ESO DO
				INNER JOIN Persons50 AS P		
					ON 	P.[mapJobsID]		=	DO.[mapJobsID]
					AND	P.[PersonsID]		= 	DO.[PersonsID]
					AND P.[eePersonStatusID] = 14
					AND P.[eeClassID]		!=	'12'
				INNER JOIN PersonCoverage50 AS PC		
					ON 	PC.[mapJobsID]		=	DO.[mapJobsID]
					AND	PC.[PersonsID]		= 	DO.[PersonsID]
				INNER JOIN camProducts AS PROD		
					ON  PROD.[ProductsID] 	= 	PC.[ProductsID]
					AND	PROD.[EmployerKey]	=	'14'
				INNER JOIN camOptions AS OPT			
					ON  OPT.[ProductsID] 	= 	PC.[ProductsID]
					AND OPT.[OptionsID] 	= 	PC.[OptionsID]
					AND	OPT.[EmployerKey]	IN ('98','99')
		WHERE	DO.[mapJobsID] = @intJobsID
					AND ISNULL(DO.[ActionFlag],'') = 'T'
	
		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1

		/*************************************************************************
									Format Term Date 
		*************************************************************************/				
		
		EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutGBOPHBS31eEnroll2ESO', 'TermDate',	101, 	0
		

		/*************************************************************************
			All Remaining demographic changes - use file run date for effective date
		*************************************************************************/
		SET @varLogMsg = 'All Remaining demographic changes - use file run date for effective date'

		UPDATE	DO
		SET		[EffectiveDate] = getdate()
		FROM	DataOutGBOPHBS31eEnroll2ESO DO
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		DO.[EffectiveDate] IS NULL
		AND		DO.[ActionFlag] = 'C'
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	
			
		/*************************************************************************
				SSN Change 
		*************************************************************************/

		SET @varLogMsg = 'SSN Change Logic'

		UPDATE	DO
		SET		[NewMemberID] = DO.[SSN]
		FROM	DataOutGBOPHBS31eEnroll2ESO DO
				INNER JOIN ArchiveDataOutGBOPHBS31eEnroll2ESO AS ADO		
					ON 	ADO.[mapJobsID]		=	DO.[mapJobsID]
					AND	ADO.[PersonsID]		= 	DO.[PersonsID]
					AND	ADO.[SSN]			<>	DO.[SSN]
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		DO.[ActionFlag] = 'C'

		UPDATE	DO
		SET		[SSN] = ADO.[SSN]
		FROM	DataOutGBOPHBS31eEnroll2ESO DO
				INNER JOIN ArchiveDataOutGBOPHBS31eEnroll2ESO AS ADO		
					ON 	ADO.[mapJobsID]		=	DO.[mapJobsID]
					AND	ADO.[PersonsID]		= 	DO.[PersonsID]
					AND	ADO.[SSN]			<>	DO.[SSN]
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		DO.[ActionFlag] = 'C'

			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		
		/*************************************************************************
			Get Job Registry Key Value for SendTermsOnce	
		*************************************************************************/
	
		EXEC	sp_mapGetDBRegValue @intEmployersID, 
									@intJobsID, 
									'SendTermsOnce',
									@vcRegValue OUTPUT
		
		IF(@vcRegValue = '1')
		BEGIN
			SET @varLogMsg = 'Error #99 - Error records sent previously'

			UPDATE	DO
			SET		DO.[ErrorFlag] = '99'
			FROM	DataOutGBOPHBS31eEnroll2ESO DO
					INNER JOIN ArchiveDataOutGBOPHBS31eEnroll2ESO ADO
						ON 	DO.[mapJobsID] 	= ADO.[mapJobsID]
						AND DO.[PersonsID] 	= ADO.[PersonsID]
			WHERE	DO.[mapJobsID] = @intJobsID
			AND		DO.[ErrorFlag] IS NULL
			AND ISNULL(DO.[ActionFlag],'') = 'T'
			AND ISNULL(ADO.[ActionFlag],'') = 'T'
				EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		

		END	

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
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutGBOPHBS31eEnroll2ESO', 'EffectiveDate',	101, 	0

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