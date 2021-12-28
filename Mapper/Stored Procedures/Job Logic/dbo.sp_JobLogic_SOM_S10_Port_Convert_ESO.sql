CREATE PROCEDURE stage.sp_JobLogic_SOM_S10_Port_Convert_ESO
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
Purpose :	This Proc will run Job specific logic for the Port/Convert 
			file for SOM to ESO

Inputs  :   EmployersID
			JobID
			LoadLogID
			TestMode
			AuditMode
			TrackChanges
		
Returns :   None

Authors	:	Richard W Collins		04/19/2006		Created TD #1235 (BAEDI) and ITG #37427

History:	Richard W Collins		05/17/2006		TD #922
			Updated to DP.NET prior to Production Deployment.
			
			Richard W Collins		06/28/2006		TD #1235 (BAEDI) and ITG #38250
			Corrected bug with sending Current ClassID = 1 Employees as well as 
			employees send with no previous coverage at all
			
			Richard W Collins		07/24/2006		TD #922 (BAEDI), ITG #39198
			Removed call to ZeroPad
			
			Richard W Collins		11/14/2006		TD #1857 (BAEDI), ITG #44941
			Fixed logic to not error out Eligible class unless the person is also
			not termed.
			
			Richard W Collins		11/29/2006		TD #1936 (BAEDI), ITG #45938
			Clear  Employee Life (BAFF Product 14) coverage record fields
			for those records sent due to Death
			
			Richard W Collins		03/27/2007		TD #1936 (BAEDI), ITG #49850
			Reworked several points of logic to correct Death, Termination and Class change
			issues
			
			Richard W Collins		06/12/2007		TD #2364  (BAEDI), ITG #55775
			Removed condition looking at current volumes to determine if record should be on
			port/convert file.
			
			Richard W Collins		10/22/2007		TD #2582 (BAEDI) and ITG #65435
			Removed OptOut
			

			

Notes:		

Sample:

DECLARE	@intEmployersID		int
DECLARE	@intJobsID			int
DECLARE	@intLogLoadID		int
DECLARE	@intTestMode		int
DECLARE	@intAuditMode		int
DECLARE	@intTrackChanges	int

SET 	@intEmployersID		= 86
SET		@intJobsID 			= 887
SET		@intLogLoadID 		= -1
SET		@intTestMode 		= 1
SET		@intAuditMode		= 0
SET		@intTrackChanges	= 0


EXEC 	[dbo].[sp_JobLogic_SOM_S10_Port_Convert_ESO]	@intEmployersID, 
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

	SET 	@intEmployersID		= 86
	SET		@intJobsID 			= 887
	SET		@intLogLoadID 		= -1
	SET		@intTestMode 		= 1
	SET		@intAuditMode		= 0
	SET		@intTrackChanges	= 0
*/


SET NOCOUNT ON

SET @varStoredProc = 'sp_JobLogic_SOM_S10_Port_Convert_ESO'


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

-- REMOVE CoverageRecords from PersonCoverage50 to improve performance
DELETE PC
FROM PersonCoverage50 PC
		INNER JOIN camProducts 		AS PROD	
			ON	PROD.[EmployersID]	=	PC.[EmployersID]
			AND	PROD.[ProductsID]	=	PC.[ProductsID]
		INNER JOIN camOptions		AS OPT
			ON	OPT.[EmployersID]	=	PC.[EmployersID]
			AND	OPT.[ProductsID]	=	PC.[ProductsID]
			AND	OPT.[OptionsID]		=	PC.[OptionsID]
			AND	OPT.[OptOutFlag]	=	1
WHERE mapJobsID = @intJobsID


/*************************************************************************
		Product 14, Employee Voluntary Life
*************************************************************************/
SET @varLogMsg = 'Mapping for Product 14, Employee Voluntary Life'

UPDATE	DO
SET		[EE_Vol_Life_Volume] 					= 	PC.[Volume],
		[EE_Vol_Life_Effective_Date] 			= 	PC.[CoverageChangeDate],
		[EE_Vol_Life_Loss_of_Coverage_Date] 	= 	PC.[CoverageEndDate],
		[ProductBAFFCode14]						=	PROD.[EmployerKey],
		[OptionBAFFCode14]						=	OPT.[EmployerKey],
		[EE_Termination_Date]					=	CASE WHEN PC.[eeEventID] in (11,22,36,37,41)
														 THEN PC.[eeEventID]
														 ELSE NULL
													END,
		[Event_Indicator]						=	CASE WHEN PC.[eeEventID] != 22
													THEN Cast(PC.[eeEventID] as varchar)
														ELSE
															CASE
																WHEN C.[EmployerKey] = '50'	THEN 'I'
																WHEN C.[EmployerKey] = '55' THEN 'S'
															END
													END
FROM	DataOutSOMS10PortConvertESO AS DO
		INNER JOIN Persons50	 	AS P	ON	P.[mapJobsID]		=	DO.[mapJobsID]
											AND	P.[PersonsID]		=	DO.[PersonsID]
		INNER JOIN PersonCoverage50 AS PC	ON	PC.[mapJobsID]		=	P.[mapJobsID]
											AND	PC.[PersonsID]		=	P.[PersonsID]
		INNER JOIN camProducts 		AS PROD	ON	PROD.[EmployersID]	=	PC.[EmployersID]
											AND	PROD.[ProductsID]	=	PC.[ProductsID]
											AND	PROD.[EmployerKey]	=	'14'
		INNER JOIN camOptions		AS OPT	ON	OPT.[EmployersID]	=	PC.[EmployersID]
											AND	OPT.[ProductsID]	=	PC.[ProductsID]
											AND	OPT.[OptionsID]		=	PC.[OptionsID]
		INNER JOIN camClasses		AS C	ON	C.[EmployersID]		=	P.[EmployersID]
											AND C.[eeClassID]		=	P.[eeClassID]
WHERE	DO.[mapJobsID] 			= 	@intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR

/*************************************************************************
		Product 18, Spouse Voluntary Life
*************************************************************************/
SET @varLogMsg = 'Mapping for Product 18, Spouse Voluntary Life'

UPDATE	DO
SET		[CH_Vol_Life_Volume] 					= 	PC.[Volume],
		[CH_Vol_Life_Effective_Date] 			= 	PC.[CoverageChangeDate],
		[CH_Vol_Life_Loss_of_Coverage_Date] 	= 	PC.[CoverageEndDate],
		[ProductBAFFCode18]						=	PROD.[EmployerKey],
		[OptionBAFFCode18]						=	OPT.[EmployerKey],
		[EE_Termination_Date]					=	CASE WHEN PC.[eeEventID] in (11,22,36,37,41)
																 THEN PC.[eeEventID]
																 ELSE NULL
													END,
		[Event_Indicator]						=	CASE WHEN PC.[eeEventID] != 22
															THEN Cast(PC.[eeEventID] as varchar)
																ELSE
																	CASE
																		WHEN C.[EmployerKey] = '50'	THEN 'I'
																		WHEN C.[EmployerKey] = '55' THEN 'S'
																	END
													END
FROM	DataOutSOMS10PortConvertESO AS DO
		INNER JOIN Persons50	 	AS P	ON	P.[mapJobsID]		=	DO.[mapJobsID]
											AND	P.[PersonsID]		=	DO.[PersonsID]
		INNER JOIN PersonCoverage50 AS PC	ON	PC.[mapJobsID]		=	P.[mapJobsID]
											AND	PC.[PersonsID]		=	P.[PersonsID]
		INNER JOIN camProducts 		AS PROD	ON	PROD.[EmployersID]	=	PC.[EmployersID]
											AND	PROD.[ProductsID]	=	PC.[ProductsID]
											AND	PROD.[EmployerKey]	=	'18'
		INNER JOIN camOptions		AS OPT	ON	OPT.[EmployersID]	=	PC.[EmployersID]
											AND	OPT.[ProductsID]	=	PC.[ProductsID]
											AND	OPT.[OptionsID]		=	PC.[OptionsID]
		INNER JOIN camClasses		AS C	ON	C.[EmployersID]		=	P.[EmployersID]
											AND C.[eeClassID]		=	P.[eeClassID]
WHERE	DO.[mapJobsID] 			= 	@intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
	
/*************************************************************************
		Product 16, Spouse Voluntary Life
*************************************************************************/
SET @varLogMsg = 'Mapping for Product 16, Spouse Voluntary Life'

UPDATE	DO
SET		[SP_Vol_Life_Volume] 					= 	PC.[Volume],
		[SP_Vol_Life_Effective_Date] 			= 	PC.[CoverageChangeDate],
		[SP_Vol_Life_Loss_of_Coverage_Date] 	= 	PC.[CoverageEndDate],
		[ProductBAFFCode16]						=	PROD.[EmployerKey],
		[OptionBAFFCode16]						=	OPT.[EmployerKey],
		[EE_Termination_Date]					=	CASE WHEN PC.[eeEventID] in (11,22,36,37,41)
														 THEN PC.[eeEventID]
														 ELSE NULL
													END,
		[Event_Indicator]						=	CASE WHEN PC.[eeEventID] != 22
													THEN Cast(PC.[eeEventID] as varchar)
																ELSE
																	CASE
																		WHEN C.[EmployerKey] = '50'	THEN 'I'
																		WHEN C.[EmployerKey] = '55' THEN 'S'
																	END
													END,
		-- TD #1857 (Only map when Divorce event occurs)
		[AdditionalInformation]					=	CASE WHEN PC.[eeEventID] = 11 THEN '11' ELSE '' END
FROM	DataOutSOMS10PortConvertESO AS DO
		INNER JOIN Persons50	 	AS P	ON	P.[mapJobsID]		=	DO.[mapJobsID]
											AND	P.[PersonsID]		=	DO.[PersonsID]
		INNER JOIN PersonCoverage50 AS PC	ON	PC.[mapJobsID]		=	P.[mapJobsID]
											AND	PC.[PersonsID]		=	P.[PersonsID]
		INNER JOIN camProducts 		AS PROD	ON	PROD.[EmployersID]	=	PC.[EmployersID]
											AND	PROD.[ProductsID]	=	PC.[ProductsID]
											AND	PROD.[EmployerKey]	=	'16'
		INNER JOIN camOptions		AS OPT	ON	OPT.[EmployersID]	=	PC.[EmployersID]
											AND	OPT.[ProductsID]	=	PC.[ProductsID]
											AND	OPT.[OptionsID]		=	PC.[OptionsID]
		INNER JOIN camClasses		AS C	ON	C.[EmployersID]		=	P.[EmployersID]
											AND C.[eeClassID]		=	P.[eeClassID]											
WHERE	DO.[mapJobsID] 			= 	@intJobsID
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
	Update Termination Date for Terminations
*************************************************************************/	
SET @varLogMsg = 'Update Termination Date for Terminations - Termination'

UPDATE	DO
SET		[EE_Termination_Date] 					= 	P.[TerminationDate]
FROM	DataOutSOMS10PortConvertESO AS DO
		INNER JOIN Persons50	 		AS P
				ON	P.[mapJobsID]		=	DO.[mapJobsID]
				AND	P.[PersonsID]		=	DO.[PersonsID]
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[EE_Termination_Date] = '36'
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
	
/*************************************************************************
	Update Termination Date for Class Change
*************************************************************************/	
SET @varLogMsg = 'Update Termination Date for Terminations - Class Change'

UPDATE	DO
SET		[EE_Termination_Date] 					= 	P.[ClassDate]
FROM	DataOutSOMS10PortConvertESO AS DO
		INNER JOIN Persons50	 		AS P
				ON	P.[mapJobsID]		=	DO.[mapJobsID]
				AND	P.[PersonsID]		=	DO.[PersonsID]
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[EE_Termination_Date] = '22'
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
	
/*************************************************************************
	Update Termination Date for Death Date
*************************************************************************/	
SET @varLogMsg = 'Update Termination Date for Terminations - Death Date'

UPDATE	DO
SET		[EE_Termination_Date] 					= 	P.[DeathDate]
FROM	DataOutSOMS10PortConvertESO AS DO
		INNER JOIN Persons50	 		AS P
				ON	P.[mapJobsID]		=	DO.[mapJobsID]
				AND	P.[PersonsID]		=	DO.[PersonsID]
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[EE_Termination_Date] = '37'
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR

/*************************************************************************
	Update Termination Date for Retirement Date
*************************************************************************/	
SET @varLogMsg = 'Update Termination Date for Terminations - Retirement Date'

UPDATE	DO
SET		[EE_Termination_Date] 					= 	P.[RetirementDate]
FROM	DataOutSOMS10PortConvertESO AS DO
		INNER JOIN Persons50	 		AS P
				ON	P.[mapJobsID]		=	DO.[mapJobsID]
				AND	P.[PersonsID]		=	DO.[PersonsID]
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[EE_Termination_Date] = '41'	
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
	
/*************************************************************************
	Update Termination Date for Divorce Date
*************************************************************************/	
SET @varLogMsg = 'Update Termination Date for Terminations - Divorce Date'

UPDATE	DO
SET		[EE_Termination_Date] 					= 	PC.[EventDate]
FROM	DataOutSOMS10PortConvertESO AS DO
		INNER JOIN Persons50	 		AS P
				ON	P.[mapJobsID]		=	DO.[mapJobsID]
				AND	P.[PersonsID]		=	DO.[PersonsID]
		INNER JOIN PersonCoverage50 AS PC
				ON	PC.[mapJobsID]		=	P.[mapJobsID]
				AND	PC.[PersonsID]		=	P.[PersonsID]
		INNER JOIN camProducts 		AS PROD	
				ON	PROD.[EmployersID]	=	PC.[EmployersID]
				AND	PROD.[ProductsID]	=	PC.[ProductsID]
				AND	PROD.[EmployerKey]	=	'16'
		INNER JOIN camOptions		AS OPT
				ON	OPT.[EmployersID]	=	PC.[EmployersID]
				AND	OPT.[ProductsID]	=	PC.[ProductsID]
				AND	OPT.[OptionsID]		=	PC.[OptionsID]		
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[EE_Termination_Date] = '11'	
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
	
/*************************************************************************
		EE_Country
*************************************************************************/
SET @varLogMsg = 'Update Termination Date for Terminations - Mapping for Country'

UPDATE	DO
SET		[EE_Country] = 
			CASE
				WHEN [EE_State] IN ('AB', 'BC', 'MB', 'NL', 'NT', 'NS', 'NU', 'ON', 'PE', 'QC', 'SK', 'YT') THEN 'CANADA'
				WHEN [EE_State] = 'FC' THEN Upper([EE_Country])
				ELSE 'USA'
			END
FROM	DataOutSOMS10PortConvertESO AS DO
WHERE	DO.[mapJobsID] 	= 	@intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
	
/*************************************************************************
BUSINESS RULE
*************************************************************************/
SET @varLogMsg = 'Business Rules'

EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutSOMS10PortConvertESO', 'EE_Birth_Date',							101
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutSOMS10PortConvertESO', 'EE_Hire_Date',							101
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutSOMS10PortConvertESO', 'EE_Termination_Date',						101
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutSOMS10PortConvertESO', 'EE_Vol_Life_Effective_Date',			101
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutSOMS10PortConvertESO', 'EE_Vol_Life_Loss_of_Coverage_Date',		101
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutSOMS10PortConvertESO', 'SP_Vol_Life_Effective_Date',		101
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutSOMS10PortConvertESO', 'SP_Vol_Life_Loss_of_Coverage_Date',		101
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutSOMS10PortConvertESO', 'CH_Vol_Life_Effective_Date',		101
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutSOMS10PortConvertESO', 'CH_Vol_Life_Loss_of_Coverage_Date',		101

EXEC sp_br_RoundToWholeNumber 	@intEmployersID, @intJobsID, 'DataOutSOMS10PortConvertESO', 'EE_Salary'
EXEC sp_br_RoundToWholeNumber 	@intEmployersID, @intJobsID, 'DataOutSOMS10PortConvertESO', 'EE_Vol_Life_Volume'
EXEC sp_br_RoundToWholeNumber 	@intEmployersID, @intJobsID, 'DataOutSOMS10PortConvertESO', 'SP_Vol_Life_Volume'
EXEC sp_br_RoundToWholeNumber 	@intEmployersID, @intJobsID, 'DataOutSOMS10PortConvertESO', 'CH_Vol_Life_Volume'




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
			TD #1936 (BAEDI)
			Clear  Employee Life (BAFF Product 14) coverage record fields
			for those records sent due to Death
		*************************************************************************/
		SET @varLogMsg = 'Clear Employee Life records for records sent due to death'
		
		UPDATE	DO
		SET		[EE_Vol_Life_Volume] 				= NULL,
				[EE_Vol_Life_Effective_Date] 		= NULL,
				[EE_Vol_Life_Loss_of_Coverage_Date] = NULL
		FROM	DataOutSOMS10PortConvertESO AS DO
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		DO.[Event_Indicator] = 'D'
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
			
		/*********************************************
			Mark records as "T" if the Port/Convert Event 
			occurs and current Volume is zero and archived
			volume > 0
		*********************************************/
		
			
		/*********************************************
			Employee Events - Add but 'T'
			-- TD #2364  Removed condition looking at current volumes
		*********************************************/
		SET @varLogMsg = 'Employee Events, Set Term Flag'
		
		UPDATE	DO
		SET		ActionFlag = 'T'
		FROM	DataOutSOMS10PortConvertESO DO
				INNER JOIN ArchiveDataOutSOMS10PortConvertESO ADO
					ON	ADO.[mapJobsID] = DO.[mapJobsID]
					AND	ADO.[PersonsID] = DO.[PersonsID]
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		DO.[Event_Indicator] IN ('V','D', 'I', 'R', 'S')
		AND	
		(
			(
				Cast(ISNULL(ADO.[EE_Vol_Life_Volume],0) as float) > 0
			--AND
				--Cast(ISNULL(DO.[EE_Vol_Life_Volume], 0) as float) = 0
			)
		OR
			(
				Cast(ISNULL(ADO.[SP_Vol_Life_Volume],0) as float) > 0
			--AND
			--	Cast(ISNULL(DO.[SP_Vol_Life_Volume],0) as float) = 0
			)	
		OR
			(
				Cast(ISNULL(ADO.[CH_Vol_Life_Volume],0) as float) > 0
			--AND
			--	Cast(ISNULL(DO.[CH_Vol_Life_Volume],0) as float) = 0
			)
		OR
			(
				ISNULL(ADO.[Event_Indicator],'') != 'S'
			AND
				ISNULL(DO.[Event_Indicator],'') = 'S'
			)
		)
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
			
			
		/*********************************************
			Employee Events
		*********************************************/
		SET @varLogMsg = 'Employee Events, Set Term Flag'
		
		UPDATE	DO
		SET		ActionFlag = 'T'
		FROM	DataOutSOMS10PortConvertESO DO
				INNER JOIN ArchiveDataOutSOMS10PortConvertESO ADO
					ON	ADO.[mapJobsID] = DO.[mapJobsID]
					AND	ADO.[PersonsID] = DO.[PersonsID]
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		DO.[Event_Indicator] = 'T'
		AND		ISNULL(ADO.[EE_Termination_Date],'') = ''
		AND		ISNULL(DO.[EE_Termination_Date],'') != ''
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
			
					
			
		/*********************************************
		Error Out records with no coverage terminated as a result of employee termination
		*********************************************/
		SET @varLogMsg = 'ErrorFlag = 1 for records with no coverage terminated as a result of employee termination'
		
		UPDATE	DO
		SET		[ErrorFlag] = '1'
		FROM	DataOutSOMS10PortConvertESO DO
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		DO.[OptionBAFFCode14] IS NULL
		AND		DO.[OptionBAFFCode16] IS NULL
		AND		DO.[OptionBAFFCode18] IS NULL
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR			
			
		/*********************************************
			Error out any records on the file 
			which are not due to Divorce
		*********************************************/
		SET @varLogMsg = 'ErrorFlag = 2 for any records on the file which are not due to Divorce'
		
		UPDATE DO
		SET		ErrorFlag = '2'
		FROM	DataOutSOMS10PortConvertESO DO
				INNER JOIN ArchiveDataOutSOMS10PortConvertESO ADO
					ON		ADO.[mapJObsID] = DO.[mapJobsID]
					AND		ADO.[PersonsID] = DO.[PersonsID]
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		DO.[ErrorFlag] IS NULL
		AND	
			(
					ADO.[EE_Termination_Date] IS NOT NULL
				OR
					DO.[EE_Termination_Date] IS NULL
			)
		AND	
			(
					DO.[AdditionalInformation] != '11' 	-- Divorce
				OR
					ADO.[AdditionalInformation] = '11' 	-- Divorce
			)
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR			

		/*********************************************
			Space fill all volume and Coverage Dates for each product which was previously opt-out
		*********************************************/		

		/*************************************************************************
			Product 14, Employee Voluntary Life
		*************************************************************************/
		SET @varLogMsg = 'Product 14 - Space fill all volume and Coverage Dates for each product which was previously opt-out'
		
		UPDATE	DO
		SET		[EE_Vol_Life_Volume] 					= 	NULL,
				[EE_Vol_Life_Effective_Date] 			= 	NULL,
				[EE_Vol_Life_Loss_of_Coverage_Date] 	= 	NULL
		FROM	DataOutSOMS10PortConvertESO AS DO
				INNER JOIN	ArchiveDataOutSOMS10PortConvertESO ADO 	ON		ADO.[mapJobsID]			=	DO.[mapJobsID]
																	AND		ADO.[PersonsID]			=	DO.[PersonsID]
																	AND		ADO.[OptionBAFFCode14]	=	'99'
		WHERE	DO.[mapJobsID] 			= 	@intJobsID
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
			
		/*************************************************************************
			Product 16, Spouse Voluntary Life
		*************************************************************************/
		SET @varLogMsg = 'Product 16 - Space fill all volume and Coverage Dates for each product which was previously opt-out'
		
		UPDATE	DO
		SET		[SP_Vol_Life_Volume] 					= 	NULL,
				[SP_Vol_Life_Effective_Date] 			= 	NULL,
				[SP_Vol_Life_Loss_of_Coverage_Date] 	= 	NULL
		FROM	DataOutSOMS10PortConvertESO AS DO
				INNER JOIN	ArchiveDataOutSOMS10PortConvertESO ADO 	ON		ADO.[mapJobsID]			=	DO.[mapJobsID]
																	AND		ADO.[PersonsID]			=	DO.[PersonsID]
																	AND		ADO.[OptionBAFFCode16]	=	'99'
		WHERE	DO.[mapJobsID] 			= 	@intJobsID
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR

		/*************************************************************************
			Product 18, Child Voluntary Life
		*************************************************************************/
		SET @varLogMsg = 'Product 18 - Space fill all volume and Coverage Dates for each product which was previously opt-out'
		
		UPDATE	DO
		SET		[CH_Vol_Life_Volume] 					= 	NULL,
				[CH_Vol_Life_Effective_Date] 			= 	NULL,
				[CH_Vol_Life_Loss_of_Coverage_Date] 	= 	NULL
		FROM	DataOutSOMS10PortConvertESO AS DO
				INNER JOIN	ArchiveDataOutSOMS10PortConvertESO ADO 	ON		ADO.[mapJobsID]			=	DO.[mapJobsID]
																	AND		ADO.[PersonsID]			=	DO.[PersonsID]
																	AND		ADO.[OptionBAFFCode18]	=	'99'
		WHERE	DO.[mapJobsID] 			= 	@intJobsID	
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	
		
		/*************************************************************************
			Error out if divorce event does not end coverage
		*************************************************************************/
		SET @varLogMsg = 'ErrorFlag = 4 if divorce event does not end coverage'
		
		UPDATE	DO
		SET		[ErrorFlag] = '4'
		FROM	DataOutSOMS10PortConvertESO AS DO
		WHERE	DO.[mapJobsID] 			= 	@intJobsID	
		AND		DO.[Event_Indicator] = 'V'		-- Divorce
		AND		DO.[SP_Vol_Life_Loss_of_Coverage_Date] 	IS NULL
		AND		Cast(DO.[SP_Vol_Life_Volume] as float) > 0
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
		
		/*************************************************************************
			Error out all New records
		*************************************************************************/
		SET @varLogMsg = 'ErrorFlag = 5 for out all New records'
		
		UPDATE	DO
		SET		[ErrorFlag] = '5'
		FROM	DataOutSOMS10PortConvertESO AS DO
		WHERE	DO.[mapJobsID] 			= 	@intJobsID	
		AND		DO.[ActionFlag] = 'N'
		AND		DO.[ErrorFlag] IS NULL
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
			
		/*************************************************************************
					Error out records sent as termed last time if 
					termed this time (send terms once)
		*************************************************************************/
		SET @varLogMsg = 'ErrorFlag = 6 records sent as termed last time if termed this time (send terms once)'
		
		UPDATE	DO
		SET		[ErrorFlag] = '6'
		FROM	DataOutSOMS10PortConvertESO AS DO
				INNER JOIN ArchiveDataOutSOMS10PortConvertESO ADO
					ON	ADO.[mapJobsID] = DO.[mapJobsID]
					AND	ADO.[PersonsID] = DO.[PersonsID]
		WHERE	DO.[mapJobsID] 			= 	@intJobsID	
		AND		DO.[ActionFlag] = 'T'
		AND		ADO.[ActionFlag] = 'T'
		AND		DO.[ErrorFlag] IS NULL
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
		
			
		/*************************************************************************
					Error out records with current class ID = 1
		*************************************************************************/
		SET @varLogMsg = 'ErrorFlag = 7 with ClassID = 1'
		
		UPDATE	DO
		SET		[ErrorFlag] = '7'
		FROM	DataOutSOMS10PortConvertESO AS DO
				INNER JOIN ArchiveDataOutSOMS10PortConvertESO ADO
					ON	ADO.[mapJobsID] = DO.[mapJobsID]
					AND	ADO.[PersonsID] = DO.[PersonsID]
				INNER JOIN	Persons50 AS P
					ON	P.[mapJobsID]  	=	DO.[mapJobsID]
					AND	P.[PersonsID]	=	DO.[PersonsID]
				INNER JOIN	camClasses AS CL
					ON	CL.[EmployersID] = P.[EmployersID]
					AND	CL.[eeClassID]	 = P.[eeClassID]
		WHERE	DO.[mapJobsID] 			= 	@intJobsID	
		AND		CL.[EmployerKey] = '1'
		AND		DO.[ErrorFlag] IS NULL
		-- TD #1857 (Dont error out eligible class only, must also have a term date)
		AND		DO.[EE_Termination_Date] IS NULL
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
			

		/*************************************************************************
					Error out records without previous coverage
		*************************************************************************/
		SET @varLogMsg = 'ErrorFlag = 8 without Previous Coverage'
		
		UPDATE	DO
		SET		[ErrorFlag] = '8'
		FROM	DataOutSOMS10PortConvertESO AS DO
				INNER JOIN ArchiveDataOutSOMS10PortConvertESO ADO
					ON	ADO.[mapJobsID] = DO.[mapJobsID]
					AND	ADO.[PersonsID] = DO.[PersonsID]
		WHERE	DO.[mapJobsID] 			= 	@intJobsID	
		AND		ISNULL(DO.[OptionBAFFCode14],'99') = '99'
		AND		ISNULL(DO.[OptionBAFFCode16],'99') = '99'
		AND		ISNULL(DO.[OptionBAFFCode18],'99') = '99'
		AND		DO.[ErrorFlag] IS NULL
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
			
		/*************************************************************************
					Error out records with CoverageBeginDate = CoverageEndDate
		*************************************************************************/
		SET @varLogMsg = 'ErrorFlag = 9 CoverageBeginDate = CoverageEndDate'
		
		UPDATE	DO
		SET		[ErrorFlag] = '9'
		FROM	DataOutSOMS10PortConvertESO AS DO
				INNER JOIN Persons50	 		AS P
						ON	P.[mapJobsID]		=	DO.[mapJobsID]
						AND	P.[PersonsID]		=	DO.[PersonsID]
				INNER JOIN PersonCoverage50 AS PC
						ON	PC.[mapJobsID]		=	P.[mapJobsID]
						AND	PC.[PersonsID]		=	P.[PersonsID]
						AND PC.[CoverageBeginDate] = PC.[CoverageEndDate]
				INNER JOIN camProducts 		AS PROD	
						ON	PROD.[EmployersID]	=	PC.[EmployersID]
						AND	PROD.[ProductsID]	=	PC.[ProductsID]
						AND	PROD.[EmployerKey]	in	('14','16','18')
				INNER JOIN camOptions		AS OPT
						ON	OPT.[EmployersID]	=	PC.[EmployersID]
						AND	OPT.[ProductsID]	=	PC.[ProductsID]
						AND	OPT.[OptionsID]		=	PC.[OptionsID]		
		WHERE	DO.[mapJobsID] 			= 	@intJobsID	
		AND		DO.[ErrorFlag] IS NULL
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
			
		/*************************************************************************
			Update Volumes from Archive for those records we are sending with
			the volume archived
		*************************************************************************/
		SET @varLogMsg = 'Update Volumes from Archive for those records we are sending with	the volume archived'
		
		UPDATE	DO
		SET		[EE_Vol_Life_Volume] = ADO.[EE_Vol_Life_Volume],
				[SP_Vol_Life_Volume] = ADO.[SP_Vol_Life_Volume],
				[CH_Vol_Life_Volume] = ADO.[CH_Vol_Life_Volume]
		FROM	DataOutSOMS10PortConvertESO AS DO
				INNER JOIN ArchiveDataOutSOMS10PortConvertESO ADO
					ON	DO.[mapJobsID] = ADO.[mapJobsID]
					AND	DO.[PersonsID] = ADO.[PersonsID]
		WHERE	DO.[mapJobsID] 		= 	@intJobsID	
		AND		DO.[ActionFlag] IS NOT NULL
		AND		DO.[ErrorFlag] IS NULL
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
		
		/*************************************************************************
			TD #1936 (BAEDI)
			Clear  Employee Life (BAFF Product 14) coverage record fields
			for those records sent due to Death
		*************************************************************************/
		SET @varLogMsg = 'Clear Employee Life records for records sent due to death'
		
		UPDATE	DO
		SET		[EE_Vol_Life_Volume] 				= NULL,
				[EE_Vol_Life_Effective_Date] 		= NULL,
				[EE_Vol_Life_Loss_of_Coverage_Date] = NULL
		FROM	DataOutSOMS10PortConvertESO AS DO
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		DO.[Event_Indicator] = 'D'
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
				
				
		/*************************************************************************
			Error out if no Values in EE, SP or CH records are present
		*************************************************************************/
		SET @varLogMsg = 'ErrorFlag = 3 if no Values in EE, SP or CH records are present'

		UPDATE	DO
		SET		[ErrorFlag] = '3'
		FROM	DataOutSOMS10PortConvertESO AS DO
		WHERE	DO.[mapJobsID] 			= 	@intJobsID	
		AND		DO.[ActionFlag] IS NOT NULL
		AND		DO.[EE_Vol_Life_Volume] 				IS NULL
		AND		DO.[EE_Vol_Life_Effective_Date] 		IS NULL
		AND		DO.[EE_Vol_Life_Loss_of_Coverage_Date]	IS NULL
		AND		DO.[SP_Vol_Life_Volume] 				IS NULL
		AND		DO.[SP_Vol_Life_Effective_Date] 		IS NULL
		AND		DO.[SP_Vol_Life_Loss_of_Coverage_Date]	IS NULL
		AND		DO.[CH_Vol_Life_Volume] 				IS NULL
		AND		DO.[CH_Vol_Life_Effective_Date] 		IS NULL
		AND		DO.[CH_Vol_Life_Loss_of_Coverage_Date]	IS NULL
		AND		DO.[ErrorFlag] IS NULL
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
			

		SET @varLogMsg = 'Track Changes Logic'
		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1
		
		
		/*************************************************************************
			Error out if no Class change to 50/55 but CoverageEndDate != ClassChangeDate
		*************************************************************************/		
		SET @varLogMsg = 'ErrorFlag = 10 Class Change to 50 or 55 with non matching class change and term date'
		
		UPDATE	DO
		SET		[ErrorFlag] = '10'
		FROM	DataOutSOMS10PortConvertESO AS DO
		WHERE	DO.[mapJobsID] 			= 	@intJobsID	
		AND		DO.[ActionFlag] IS NOT NULL
		AND		DO.[ErrorFlag] IS NULL
		AND		DO.[Event_Indicator] in ('S','I')
		AND		DO.[EE_Termination_Date] != DO.[EE_Vol_Life_Loss_of_Coverage_Date]
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
			
		/*************************************************************************
			Divorce End Date Handling
		*************************************************************************/		
		SET @varLogMsg = 'Divorce End Date Handling'	
		
		UPDATE	DO
		SET		[SP_Vol_Life_Effective_Date] = ADO.[SP_Vol_Life_Effective_Date],
				[SP_Vol_Life_Loss_of_Coverage_Date] = DateAdd(d,-1,Cast(DO.[SP_Vol_Life_Effective_Date] as datetime)),
				[EE_Vol_Life_Volume]	= NULL,
				[EE_Vol_Life_Effective_Date] = NULL,
				[EE_Vol_Life_Loss_of_Coverage_Date] = NULL
		FROM	DataOutSOMS10PortConvertESO AS DO
				INNER JOIN ArchiveDataOutSOMS10PortConvertESO ADO
					ON 	ADO.[mapJobsID] = DO.[mapJobsID]
					AND	ADO.[PersonsID]	= DO.[PersonsID]
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		DO.[Event_Indicator] = 'V'
		AND		DO.[ErrorFlag] IS NULL
		AND		DO.[ActionFlag] IS NOT NULL
		AND		Cast(DO.[SP_Vol_Life_Volume] as float) > 0
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		
		
		
		-- Format Spouse Life Loss of Coverage Date
		EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutSOMS10PortConvertESO', 'SP_Vol_Life_Loss_of_Coverage_Date',		101
	END
	

/*************************************************************************
	Date Formatting for Terms added back (if needed)
*************************************************************************/
SET @varLogMsg = 'Format EE Life Zero Volumes to be NULL'

UPDATE	DO
SET		EE_Vol_Life_Volume = NULL
FROM	DataOutSOMS10PortConvertESO AS DO
WHERE	DO.[mapJobsID] 	= 	@intJobsID	
AND		DO.[ActionFlag] IS NOT NULL
AND		DO.[ErrorFlag] 	IS NULL
AND		CAST(DO.[EE_Vol_Life_Volume] as decimal(18,2)) = 0
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR



SET @varLogMsg = 'Format SP Life Zero Volumes to be NULL'

UPDATE	DO
SET		SP_Vol_Life_Volume = NULL
FROM	DataOutSOMS10PortConvertESO AS DO
WHERE	DO.[mapJobsID] 	= 	@intJobsID	
AND		DO.[ActionFlag] IS NOT NULL
AND		DO.[ErrorFlag] 	IS NULL
AND		CAST(DO.[SP_Vol_Life_Volume] as decimal(18,2)) = 0
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR




SET @varLogMsg = 'Format CH Life Zero Volumes to be NULL'

UPDATE	DO
SET		CH_Vol_Life_Volume = NULL
FROM	DataOutSOMS10PortConvertESO AS DO
WHERE	DO.[mapJobsID] 	= 	@intJobsID	
AND		DO.[ActionFlag] IS NOT NULL
AND		DO.[ErrorFlag] 	IS NULL
AND		CAST(DO.[CH_Vol_Life_Volume] as decimal(18,2)) = 0
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
	
	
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
