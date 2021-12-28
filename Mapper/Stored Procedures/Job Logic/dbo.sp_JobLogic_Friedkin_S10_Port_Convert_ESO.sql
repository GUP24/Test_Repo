CREATE PROCEDURE stage.sp_JobLogic_Friedkin_S10_Port_Convert_ESO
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
Purpose :	This Proc will run Job specific logic for the Port/Convert file for Friedkin to ESO

Inputs  :   EmployersID
			JobID
			LoadLogID
			TestMode
			AuditMode
			TrackChanges
		
Returns :   None

Authors	:	Richard W Collins		01/24/2006		

History:	Richard W Collins		01/24/2006		Created (TD #443)

			Richard W Collins		05/03/2006		Modified
			Updated to DP.NET
			
			Gopala					09/29/2006		Modified (TD #1686)
			Modified Event Indicator to include class ID change and terminations.
			
			Gopala					11/16/2006		Modified (TD #1853)
			Removed term date < 2-1-2006 logic (error out logic)

Notes:		

Sample:

DECLARE	@intEmployersID		int
DECLARE	@intJobsID			int
DECLARE	@intLogLoadID		int
DECLARE	@intTestMode		int
DECLARE	@intAuditMode		int
DECLARE	@intTrackChanges	int

SET 	@intEmployersID		= 80
SET		@intJobsID 			= 837
SET		@intLogLoadID 		= -1
SET		@intTestMode 		= 1
SET		@intAuditMode		= 0
SET		@intTrackChanges	= 0


EXEC 	[dbo].[sp_JobLogic_Friedkin_S10_Port_Convert_ESO]	@intEmployersID, 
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

	SET 	@intEmployersID		= 80
	SET		@intJobsID 			= 837
	SET		@intLogLoadID 		= -1
	SET		@intTestMode 		= 1
	SET		@intAuditMode		= 0
	SET		@intTrackChanges	= 0
*/


SET NOCOUNT ON

SET @varStoredProc = 'sp_JobLogic_Friedkin_S10_Port_Convert_ESO'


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
		Product 13, Basic Life
*************************************************************************/
UPDATE	DO
SET		[EE_Basic_Life_Volume] 					= 	PC.[Volume],
		[EE_Basic_Life_Effective_Date] 			= 	PC.[CoverageChangeDate],
		[EE_Basic_Life_Loss_of_Coverage_Date] 	= 	PC.[CoverageEndDate],
		[ProductBAFFCode13]						=	PROD.[EmployerKey],
		[OptionBAFFCode13]						=	OPT.[EmployerKey]

FROM	DataOutMaryKayC02UnumESO AS DO
		INNER JOIN PersonCoverage50 AS PC	ON	PC.[mapJobsID]		=	DO.[mapJobsID]
											AND	PC.[PersonsID]		=	DO.[PersonsID]
		INNER JOIN camProducts 		AS PROD	ON	PROD.[EmployersID]	=	PC.[EmployersID]
											AND	PROD.[ProductsID]	=	PC.[ProductsID]
											AND	PROD.[EmployerKey]	=	'13'
		INNER JOIN camOptions		AS OPT	ON	OPT.[EmployersID]	=	PC.[EmployersID]
											AND	OPT.[ProductsID]	=	PC.[ProductsID]
											AND	OPT.[OptionsID]		=	PC.[OptionsID]

WHERE	DO.[mapJobsID] 			= 	@intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Product 13, Basic Life', 1

/*************************************************************************
		Product 13, Basic AD&D - Use Product Code 7 to hold these values
		since Product 13 is two products and we only have a single ProductBAFFCodexx 
		and OptionBAFFCodexx to hold the results per Product.	
*************************************************************************/
UPDATE	DO
SET		[EE_Basic_ADD_Volume] 					= 	PC.[Volume],
		[EE_Basic_ADD_Effective_Date] 			= 	PC.[CoverageChangeDate],
		[EE_Basic_ADD_Loss_of_Coverage_Date] 	= 	PC.[CoverageEndDate],
		[ProductBAFFCode7]						=	PROD.[EmployerKey],
		[OptionBAFFCode7]						=	OPT.[EmployerKey]
FROM	DataOutMaryKayC02UnumESO AS DO
		INNER JOIN PersonCoverage50 AS PC	ON	PC.[mapJobsID]		=	DO.[mapJobsID]
											AND	PC.[PersonsID]		=	DO.[PersonsID]
		INNER JOIN camProducts 		AS PROD	ON	PROD.[EmployersID]	=	PC.[EmployersID]
											AND	PROD.[ProductsID]	=	PC.[ProductsID]
											AND	PROD.[EmployerKey]	=	'13'
		INNER JOIN camOptions		AS OPT	ON	OPT.[EmployersID]	=	PC.[EmployersID]
											AND	OPT.[ProductsID]	=	PC.[ProductsID]
											AND	OPT.[OptionsID]		=	PC.[OptionsID]
WHERE	DO.[mapJobsID] 			= 	@intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Product 13, Basic AD&D', 1
	
/*************************************************************************
		Product 8, Additional AD&D
*************************************************************************/
UPDATE	DO
SET		[EE_Voluntary_ADD_Current_Volume] 			= 	PC.[Volume],
		[EE_Voluntary_ADD_Effective_Date] 			= 	PC.[CoverageChangeDate],
		[EE_Voluntary_ADD_Loss_of_Coverage_Date] 	= 	PC.[CoverageEndDate],
		[ProductBAFFCode8]							=	PROD.[EmployerKey],
		[OptionBAFFCode8]							=	OPT.[EmployerKey],
		[MiscField1]								=	CASE WHEN PC.[eeCoverageLevelsID] = '1' THEN '1'
														     WHEN PC.[eeCoverageLevelsID] = '8' THEN '2'
														END
FROM	DataOutMaryKayC02UnumESO AS DO
		INNER JOIN PersonCoverage50 AS PC		ON	PC.[mapJobsID]		=	DO.[mapJobsID]
												AND	PC.[PersonsID]		=	DO.[PersonsID]
		INNER JOIN camProducts 		AS PROD		ON	PROD.[EmployersID]	=	PC.[EmployersID]
												AND	PROD.[ProductsID]	=	PC.[ProductsID]
												AND	PROD.[EmployerKey]	=	'8'
		INNER JOIN camOptions		AS OPT		ON	OPT.[EmployersID]	=	PC.[EmployersID]
												AND	OPT.[ProductsID]	=	PC.[ProductsID]
												AND	OPT.[OptionsID]		=	PC.[OptionsID]
WHERE	DO.[mapJobsID] 			= 	@intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Product 8, Additional AD&D', 1

/*************************************************************************
		Product 14, Optional Life
*************************************************************************/
UPDATE	DO
SET		[EE_Voluntary_Life_Current_Volume] 			= 	PC.[Volume],
		[EE_Voluntary_Life_Effective_Date] 			= 	PC.[CoverageChangeDate],
		[EE_Voluntary_Life_Loss_of_Coverage_Date] 	= 	PC.[CoverageEndDate],
		[ProductBAFFCode14]							=	PROD.[EmployerKey],
		[OptionBAFFCode14]							=	OPT.[EmployerKey]

FROM	DataOutMaryKayC02UnumESO AS DO
		INNER JOIN PersonCoverage50 AS PC	ON	PC.[mapJobsID]		=	DO.[mapJobsID]
											AND	PC.[PersonsID]		=	DO.[PersonsID]
		INNER JOIN camProducts 		AS PROD	ON	PROD.[EmployersID]	=	PC.[EmployersID]
											AND	PROD.[ProductsID]	=	PC.[ProductsID]
											AND	PROD.[EmployerKey]	=	'14'
		INNER JOIN camOptions		AS OPT	ON	OPT.[EmployersID]	=	PC.[EmployersID]
											AND	OPT.[ProductsID]	=	PC.[ProductsID]
											AND	OPT.[OptionsID]		=	PC.[OptionsID]
WHERE	DO.[mapJobsID] 			= 	@intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Product 14, Optional Life', 1

/*************************************************************************
		Product 16, Spouse Life
*************************************************************************/
UPDATE	DO
SET		[SP_Life_Current_Volume] 			= 	PC.[Volume],
		[SP_Life_Effective_Date] 			= 	PC.[CoverageChangeDate],
		[SP_Life_Loss_of_Coverage_Date] 	= 	PC.[CoverageEndDate],
		[ProductBAFFCode16]					=	PROD.[EmployerKey],
		[OptionBAFFCode16]					=	OPT.[EmployerKey]

FROM	DataOutMaryKayC02UnumESO AS DO
		INNER JOIN PersonCoverage50 AS PC	ON	PC.[mapJobsID]		=	DO.[mapJobsID]
											AND	PC.[PersonsID]		=	DO.[PersonsID]
		INNER JOIN camProducts 		AS PROD	ON	PROD.[EmployersID]	=	PC.[EmployersID]
											AND	PROD.[ProductsID]	=	PC.[ProductsID]
											AND	PROD.[EmployerKey]	=	'16'
		INNER JOIN camOptions		AS OPT	ON	OPT.[EmployersID]	=	PC.[EmployersID]
											AND	OPT.[ProductsID]	=	PC.[ProductsID]
											AND	OPT.[OptionsID]		=	PC.[OptionsID]
WHERE	DO.[mapJobsID] 			= 	@intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Product 16, Spouse Life', 1


/*************************************************************************
		Product 18, Child Life
*************************************************************************/
UPDATE	DO
SET		[CH_Life_Current_Volume] 			= 	PC.[Volume],
		[CH_Life_Effective_Date] 			= 	PC.[CoverageChangeDate],
		[CH_Life_Loss_of_Coverage_Date] 	= 	PC.[CoverageEndDate],
		[ProductBAFFCode18]					=	PROD.[EmployerKey],
		[OptionBAFFCode18]					=	OPT.[EmployerKey]

FROM	DataOutMaryKayC02UnumESO AS DO
		INNER JOIN PersonCoverage50 AS PC	ON	PC.[mapJobsID]		=	DO.[mapJobsID]
											AND	PC.[PersonsID]		=	DO.[PersonsID]
		INNER JOIN camProducts 		AS PROD	ON	PROD.[EmployersID]	=	PC.[EmployersID]
											AND	PROD.[ProductsID]	=	PC.[ProductsID]
											AND	PROD.[EmployerKey]	=	'18'
		INNER JOIN camOptions		AS OPT	ON	OPT.[EmployersID]	=	PC.[EmployersID]
											AND	OPT.[ProductsID]	=	PC.[ProductsID]
											AND	OPT.[OptionsID]		=	PC.[OptionsID]
WHERE	DO.[mapJobsID] 			= 	@intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Product 18, Child Life', 1


/*************************************************************************
		Event Indicator - 	The file will include associates who were in active status 
		and not in the Part Time Class (ClassID = 50) and have changed to a status of termination. 
		The file should not include other changes other than the status of termination.
		Also, the file will include associates who had active coverage and have a class change 
		to the Part Time Class (ClassID = 50).
		TD #1686
*************************************************************************/
-- active coverage with class change to 50
UPDATE	DO
SET		[Event_Indicator] 					= 	'I'
FROM	DataOutMaryKayC02UnumESO AS DO
		INNER JOIN Persons50 AS P			ON	P.[mapJobsID]		=	DO.[mapJobsID]
											AND	P.[PersonsID]		=	DO.[PersonsID]
											AND P.[TerminationDate] IS NULL
		INNER JOIN camClasses CL
			ON	CL.[EmployersID] = P.[EmployersID]
			AND	CL.[eeClassID]	 = P.[eeClassID]
			AND	CL.[EmployerKey] = '50'
		INNER JOIN camClasses CL1
			ON	CL1.[EmployersID] = P.[EmployersID]
			AND	CL1.[eeClassID]	 = P.[previouseeClassID]
			AND	CL1.[EmployerKey] NOT IN ('50') --in ('01','02')
WHERE	DO.[mapJobsID] 			= 	@intJobsID

	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Event Indicator Class', 1


-- Active persons (not part time) with termination
UPDATE	DO
SET		[Event_Indicator] 					= 	'T'
FROM	DataOutMaryKayC02UnumESO AS DO
		INNER JOIN Persons50 AS P			ON	P.[mapJobsID]		=	DO.[mapJobsID]
											AND	P.[PersonsID]		=	DO.[PersonsID]
											AND P.[TerminationDate] IS NOT NULL

		INNER JOIN camClasses CL
											ON	CL.[EmployersID] = P.[EmployersID]
											AND	CL.[eeClassID]	 = P.[eeClassID]
											AND	CL.[EmployerKey] NOT IN ('50')
WHERE	DO.[mapJobsID] 			= 	@intJobsID

	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Event Indicator Term', 1

-- #1686 end

/*************************************************************************
CONVERSION
*************************************************************************/
EXEC sp_Conversion_ForJobTables	@intEmployersID, 
								@intJobsID
								
	
SET @varLogMsg = 'Conversions'
							
IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg

/*************************************************************************
		EE_Country
*************************************************************************/
UPDATE	DO
SET		[EE_Country] = 
			CASE
				WHEN [EE_State] IN ('AB', 'BC', 'MB', 'NL', 'NT', 'NS', 'NU', 'ON', 'PE', 'QC', 'SK', 'YT') THEN 'CANADA'
				WHEN [EE_State] = 'FC' THEN [EE_Country]
				ELSE 'USA'
			END
FROM	DataOutMaryKayC02UnumESO AS DO
WHERE	DO.[mapJobsID] 	= 	@intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'EE_Country Mapping', 1

/*************************************************************************
BUSINESS RULE
*************************************************************************/
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutMaryKayC02UnumESO', 'EE_Birth_Date',							101
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutMaryKayC02UnumESO', 'EE_Hire_Date',							101
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutMaryKayC02UnumESO', 'EE_Termination_Date',						101
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutMaryKayC02UnumESO', 'EE_Basic_Life_Effective_Date',			101
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutMaryKayC02UnumESO', 'EE_Basic_Life_Loss_of_Coverage_Date',		101
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutMaryKayC02UnumESO', 'EE_Voluntary_Life_Effective_Date',		101
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutMaryKayC02UnumESO', 'EE_Voluntary_Life_Loss_of_Coverage_Date',	101
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutMaryKayC02UnumESO', 'EE_Basic_ADD_Effective_Date',				101
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutMaryKayC02UnumESO', 'EE_Basic_ADD_Loss_of_Coverage_Date',		101
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutMaryKayC02UnumESO', 'EE_Voluntary_ADD_Effective_Date',			101
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutMaryKayC02UnumESO', 'EE_Voluntary_ADD_Loss_of_Coverage_Date',	101
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutMaryKayC02UnumESO', 'SP_Life_Effective_Date',					101
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutMaryKayC02UnumESO', 'SP_Life_Loss_of_Coverage_Date',			101
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutMaryKayC02UnumESO', 'SP_ADD_Effective_Date',					101
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutMaryKayC02UnumESO', 'SP_ADD_Loss_of_Coverage_Date',			101
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutMaryKayC02UnumESO', 'CH_Life_Effective_Date',					101
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutMaryKayC02UnumESO', 'CH_Life_Loss_of_Coverage_Date',			101
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutMaryKayC02UnumESO', 'CH_ADD_Effective_Date',					101
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutMaryKayC02UnumESO', 'CH_ADD_Loss_of_Coverage_Date',			101


EXEC sp_br_RoundToWholeNumber 	@intEmployersID, @intJobsID, 'DataOutMaryKayC02UnumESO', 'EE_Basic_Life_Volume'
EXEC sp_br_RoundToWholeNumber 	@intEmployersID, @intJobsID, 'DataOutMaryKayC02UnumESO', 'EE_Voluntary_Life_Current_Volume'
EXEC sp_br_RoundToWholeNumber 	@intEmployersID, @intJobsID, 'DataOutMaryKayC02UnumESO', 'EE_Basic_ADD_Volume'
EXEC sp_br_RoundToWholeNumber 	@intEmployersID, @intJobsID, 'DataOutMaryKayC02UnumESO', 'EE_Voluntary_ADD_Current_Volume'
EXEC sp_br_RoundToWholeNumber 	@intEmployersID, @intJobsID, 'DataOutMaryKayC02UnumESO', 'SP_Life_Current_Volume'
EXEC sp_br_RoundToWholeNumber 	@intEmployersID, @intJobsID, 'DataOutMaryKayC02UnumESO', 'CH_Life_Current_Volume'
EXEC sp_br_RoundToWholeNumber 	@intEmployersID, @intJobsID, 'DataOutMaryKayC02UnumESO', 'EE_Salary'

SET @varLogMsg = 'Business Rules'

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
		/*
		EXEC sp_Change_Mark_New_Records		@intEmployersID, 
											@intJobsID, 
											@vcAdditionalClause	= '',
											@intAddBackTerm		= 1,
											@intAddBackChange	= 0


		SET @varLogMsg = 'sp_Change_Mark_New_Records'
											
		IF @@ERROR != 0 
			BEGIN
				SET @intError = 10
				GOTO ERRORHANDLER
			END

		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1
		*/
		/*********************************************
		Error Out records not meeting requirement for inclusion
		1. Current Employee status is not Terminated or Previous Employee Status is terminated
		2. Previous: Employee had no active Elections 
		3. Person Termination date is prior to 2/1/2006 
		4. Changes made per TD #1686
		*********************************************/

-- Error records that are already termed in previous run
		UPDATE	DO
		SET		[ErrorFlag] = '1'
		FROM	DataOutMaryKayC02UnumESO DO
				INNER JOIN	ArchiveDataOutMaryKayC02UnumESO ADO 	ON		ADO.[mapJobsID]		=	DO.[mapJobsID]
									AND		ADO.[PersonsID]		=	DO.[PersonsID]
				INNER JOIN	Persons50 P								ON		P.[mapJobsID]		=	DO.[mapJobsID]
									AND		P.[PersonsID] 		=	DO.[PersonsID]
		WHERE	DO.[mapJobsID] = @intJobsID
				AND
				(
--	TD #1686				DO.[eePersonStatusID] != 1 -- not Terminated
--	TD #1686				OR	ISNULL(P.[TerminationDate],cast('1-1-2000' as datetime)) < Cast('2-1-2006' as datetime)
					ADO.[eePersonStatusID] = 1  -- Terminated
					OR
				(
				ADO.[OptionBAFFCode13] = '99'
				AND	ADO.[OptionBAFFCode7] = '99'
				AND	ADO.[OptionBAFFCode8] = '99'
				AND	ADO.[OptionBAFFCode14] = '99'
				AND	ADO.[OptionBAFFCode16] = '99'
				AND	ADO.[OptionBAFFCode18] = '99'
				)
				)	

-- Error records already sent previously
		UPDATE	DO
		SET		[ErrorFlag] = '4'
		FROM	DataOutMaryKayC02UnumESO DO
				INNER JOIN	ArchiveDataOutMaryKayC02UnumESO ADO 	ON		ADO.[mapJobsID]		=	DO.[mapJobsID]
																	AND		ADO.[PersonsID]		=	DO.[PersonsID]
																	AND		ADO.[ClassBAFFCode]	=	DO.[ClassBAFFCode]
																	AND		ADO.[eePersonStatusID] = DO.[eePersonStatusID]
--																	AND		ADO.[ErrorFlag] IS NULL
		WHERE	DO.[mapJobsID] = @intJobsID

-- Error records that are not "I" and have no term dates (Class change to part time but not terminated)
		UPDATE	DO
		SET		[ErrorFlag] = '2'
		FROM	DataOutMaryKayC02UnumESO DO
				INNER JOIN	Persons50 P								ON		P.[mapJobsID]		=	DO.[mapJobsID]
																	AND		P.[PersonsID] 		=	DO.[PersonsID]	
-- TD #1853
																	AND		P.[TerminationDate] is null
		WHERE	DO.[mapJobsID] = @intJobsID
--		AND		ISNULL(P.[TerminationDate],cast('1-1-2000' as datetime)) < Cast('2-1-2006' as datetime)	
-- TD #1686 - Include part time employees with prior full time coverage
		AND		DO.[Event_Indicator] != 'I'
		
-- Error records that where class change not from 01, 02 to 50 
		UPDATE	DO
		SET		[ErrorFlag] = '3'
		FROM	DataOutMaryKayC02UnumESO AS DO
				INNER JOIN Persons50 AS P	ON	P.[mapJobsID]		=	DO.[mapJobsID]
											AND	P.[PersonsID]		=	DO.[PersonsID]
											AND P.[TerminationDate] IS NOT NULL
				INNER JOIN camClasses CL
					ON	CL.[EmployersID] = DO.[mapEmployersID]
					AND	CL.[eeClassID]	 = DO.[ClassBAFFCode]
					AND	CL.[EmployerKey] = '50'
				INNER JOIN ArchiveDataOutMaryKayC02UnumESO AS ADO	ON	ADO.[mapJobsID]		=	DO.[mapJobsID]
											AND	ADO.[PersonsID]		=	DO.[PersonsID]
				INNER JOIN camClasses CL1
					ON	CL1.[EmployersID] = ADO.[mapEmployersID]
					AND	CL1.[eeClassID]	  = ADO.[ClassBAFFCode]
					AND	CL1.[EmployerKey] = '50' --not in ('01','02')
		WHERE	DO.[mapJobsID] 			= 	@intJobsID

-- Error records that are class 50 and terminated before.
		UPDATE	DO
		SET		[ErrorFlag] = '5'
		FROM	DataOutMaryKayC02UnumESO AS DO
				INNER JOIN Persons50 AS P	ON	P.[mapJobsID]		=	DO.[mapJobsID]
											AND	P.[PersonsID]		=	DO.[PersonsID]
											AND ((P.[TerminationDate] IS NOT NULL)
												OR (P.[LastTerminationDate] IS NOT NULL))
				INNER JOIN camClasses CL
					ON	CL.[EmployersID] = DO.[mapEmployersID]
					AND	CL.[eeClassID]	 = DO.[ClassBAFFCode]
					AND	CL.[EmployerKey] = '50'
		WHERE	DO.[mapJobsID] 			= 	@intJobsID
--

			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'TC - Error Out records not meeting requirement for inclusion ErrorFlag = 2', 1
			
		/*********************************************
			Space fill all volume and Coverage Dates for each product which was previously opt-out
		*********************************************/		
		
		/*************************************************************************
			Product 13, Basic Life
		*************************************************************************/
		UPDATE	DO
		SET		[EE_Basic_Life_Volume] 					= 	NULL,
				[EE_Basic_Life_Effective_Date] 			= 	NULL,
				[EE_Basic_Life_Loss_of_Coverage_Date] 	= 	NULL
		FROM	DataOutMaryKayC02UnumESO AS DO
				INNER JOIN	ArchiveDataOutMaryKayC02UnumESO ADO 	ON		ADO.[mapJobsID]			=	DO.[mapJobsID]
																	AND		ADO.[PersonsID]			=	DO.[PersonsID]
																	AND		ADO.[OptionBAFFCode13]	=	'99'
		WHERE	DO.[mapJobsID] 			= 	@intJobsID
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'TC - Product 13, Basic Life - Space fill all volume and Coverage Dates for each product which was previously opt-out ', 1

		/*************************************************************************
		Product 13, Basic AD&D - Use Product Code 7 to hold these values
		*************************************************************************/
		UPDATE	DO
		SET		[EE_Basic_ADD_Volume] 					= 	NULL,
				[EE_Basic_ADD_Effective_Date] 			= 	NULL,
				[EE_Basic_ADD_Loss_of_Coverage_Date] 	= 	NULL
		FROM	DataOutMaryKayC02UnumESO AS DO
				INNER JOIN	ArchiveDataOutMaryKayC02UnumESO ADO 	ON		ADO.[mapJobsID]			=	DO.[mapJobsID]
																	AND		ADO.[PersonsID]			=	DO.[PersonsID]
																	AND		ADO.[OptionBAFFCode7]	=	'99'
		WHERE	DO.[mapJobsID] 			= 	@intJobsID
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'TC - Product 13, Basic AD&D - Space fill all volume and Coverage Dates for each product which was previously opt-out ', 1

		/*************************************************************************
				Product 8, Additional AD&D
		*************************************************************************/
		UPDATE	DO
		SET		[EE_Voluntary_ADD_Current_Volume] 			= 	NULL,
				[EE_Voluntary_ADD_Effective_Date] 			= 	NULL,
				[EE_Voluntary_ADD_Loss_of_Coverage_Date] 	= 	NULL
		FROM	DataOutMaryKayC02UnumESO AS DO
				INNER JOIN	ArchiveDataOutMaryKayC02UnumESO ADO 	ON		ADO.[mapJobsID]			=	DO.[mapJobsID]
																	AND		ADO.[PersonsID]			=	DO.[PersonsID]
																	AND		ADO.[OptionBAFFCode8]	=	'99'
		WHERE	DO.[mapJobsID] 			= 	@intJobsID
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'TC - Product 8, Additional AD&D - Space fill all volume and Coverage Dates for each product which was previously opt-out ', 1
		
		
		/*************************************************************************
				Product 14, Optional Life
		*************************************************************************/
		UPDATE	DO
		SET		[EE_Voluntary_Life_Current_Volume] 			= 	NULL,
				[EE_Voluntary_Life_Effective_Date] 			= 	NULL,
				[EE_Voluntary_Life_Loss_of_Coverage_Date] 	= 	NULL
		FROM	DataOutMaryKayC02UnumESO AS DO
				INNER JOIN	ArchiveDataOutMaryKayC02UnumESO ADO 	ON		ADO.[mapJobsID]			=	DO.[mapJobsID]
																	AND		ADO.[PersonsID]			=	DO.[PersonsID]
																	AND		ADO.[OptionBAFFCode14]	=	'99'
		WHERE	DO.[mapJobsID] 			= 	@intJobsID
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'TC - Product 14, Optional Life - Space fill all volume and Coverage Dates for each product which was previously opt-out ', 1
		
		
		/*************************************************************************
				Product 16, Spouse Life
		*************************************************************************/
		UPDATE	DO
		SET		[SP_Life_Current_Volume] 			= 	NULL,
				[SP_Life_Effective_Date] 			= 	NULL,
				[SP_Life_Loss_of_Coverage_Date] 	= 	NULL
		FROM	DataOutMaryKayC02UnumESO AS DO
				INNER JOIN	ArchiveDataOutMaryKayC02UnumESO ADO 	ON		ADO.[mapJobsID]			=	DO.[mapJobsID]
																	AND		ADO.[PersonsID]			=	DO.[PersonsID]
																	AND		ADO.[OptionBAFFCode16]	=	'99'
		WHERE	DO.[mapJobsID] 			= 	@intJobsID
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'TC - Product 16, Spouse Life - Space fill all volume and Coverage Dates for each product which was previously opt-out ', 1
		

		/*************************************************************************
			Product 18, Child Life
		*************************************************************************/
		UPDATE	DO
		SET		[CH_Life_Current_Volume] 			= 	NULL,
				[CH_Life_Effective_Date] 			= 	NULL,
				[CH_Life_Loss_of_Coverage_Date] 	= 	NULL
		FROM	DataOutMaryKayC02UnumESO AS DO
				INNER JOIN	ArchiveDataOutMaryKayC02UnumESO ADO 	ON		ADO.[mapJobsID]			=	DO.[mapJobsID]
																	AND		ADO.[PersonsID]			=	DO.[PersonsID]
																	AND		ADO.[OptionBAFFCode18]	=	'99'
		WHERE	DO.[mapJobsID] 			= 	@intJobsID
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'TC - Product 18, Child Life - Space fill all volume and Coverage Dates for each product which was previously opt-out ', 1

		SET @varLogMsg = 'Track Changes Logic'
											
		IF @@ERROR != 0 
			BEGIN
				SET @intError = 10
				GOTO ERRORHANDLER
			END				
			
		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1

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
