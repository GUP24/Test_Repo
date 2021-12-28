CREATE PROCEDURE stage.sp_JobLogic_Pitney_Bowes_S10_Port_Convert_ESO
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
Purpose :	This Proc will run Job specific logic for the Port/Convert file for Pitney Bowes to ESO

Inputs  :   EmployersID
			JobID
			LoadLogID
			TestMode
			AuditMode
			TrackChanges
		
Returns :   None

Authors	:	Gopala				05/04/2007	

			Richard Collins		05/14/2007	TD #2298 (BAEDI) and ITG #53925
			Continued coding from Gopala's work
			
			Richard Collins		06/27/2007	TD #2390 (BAEDI) and ITG #55775
			Updated per ISD version 2007.07
			
			Gopala				07/09/2007	TD #2390 (BAEDI)
			Corrected LOA logic and 'error out sent records' logic
			
			Gopala				07/11/2007	TD #2413 (BAEDI)
			Added logic to error out eventIDs not 36,37,42
			Added logic to error out persons who have opt out for all 3 products.
					
			Gopala				11/19/2007	TD #2660 (BAEDI)
			Modified logic to use Product 15 instead of Product 14.
			
			Richard 			07/21/2008	
			Removed Extra joins for SQL 2005 Performance

History:

Notes:		

Sample:

DECLARE	@intEmployersID		int
DECLARE	@intJobsID			int
DECLARE	@intLogLoadID		int
DECLARE	@intTestMode		int
DECLARE	@intAuditMode		int
DECLARE	@intTrackChanges	int

SET 	@intEmployersID		= 101
SET		@intJobsID 			= 1047
SET		@intLogLoadID 		= -1
SET		@intTestMode 		= 1
SET		@intAuditMode		= 0
SET		@intTrackChanges	= 0


EXEC 	[dbo].[sp_JobLogic_Pitney_Bowes_S10_Port_Convert_ESO]	@intEmployersID, 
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

	SET 	@intEmployersID		= 101
	SET		@intJobsID 			= 1047
	SET		@intLogLoadID 		= -1
	SET		@intTestMode 		= 1
	SET		@intAuditMode		= 0
	SET		@intTrackChanges	= 0
*/


SET NOCOUNT ON

SET @varStoredProc = 'sp_JobLogic_Pitney_Bowes_S10_Port_Convert_ESO'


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
		Product 14, Employee Life
		
		--TD #2390
		Added logic per 2007.07
		
		-- TD #2660
		Change from Product 14 to 15
*************************************************************************/
UPDATE	DO
SET		[EE_VoluntaryLifeVolume] 			= 	PC.[Volume],
		[EffectiveDate] 			= 	PC.[CoverageChangeDate],
		[LossofCoverageDate] 		= 	PC.[CoverageEndDate],
		[OptionBAFFCode14]			=	OPT.[EmployerKey],
		[EventIndicator]						=	CASE 
														WHEN PC.[eeEventID] = 36
																	THEN 'T'
														WHEN PC.[eeEventID] = 37 AND P.[eePersonStatusID] = 2
																	THEN 'D'
														WHEN PC.[eeEventID] = 42 AND P.[eePersonStatusID] = 2
																	THEN 'I'			
														ELSE NULL
													END
FROM	DataOutPitneyBowesS10ESO AS DO
		INNER JOIN Persons50		AS P
											ON	P.[PersonsID]		=	DO.[PersonsID]
		INNER JOIN PersonCoverage50 AS PC	ON	PC.[PersonsID]		=	DO.[PersonsID]
		INNER JOIN camProducts 		AS PROD	ON	PROD.[ProductsID]	=	PC.[ProductsID]
--TD #2660											
--											AND	PROD.[EmployerKey]	=	'14'
											AND	PROD.[EmployerKey]	=	'15'
		INNER JOIN camOptions		AS OPT	ON	OPT.[OptionsID]		=	PC.[OptionsID]
WHERE	DO.[mapJobsID] 			= 	@intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Product 15, Optional Life', 1

/*************************************************************************
		Product 16, Spouse Life
*************************************************************************/
UPDATE	DO
SET		[SP_LifeCurrentVolume] 		= 	PC.[Volume],
		[OptionBAFFCode16]			=	OPT.[EmployerKey]

FROM	DataOutPitneyBowesS10ESO AS DO
		INNER JOIN PersonCoverage50 AS PC	ON	PC.[PersonsID]		=	DO.[PersonsID]
		INNER JOIN camProducts 		AS PROD	ON	PROD.[ProductsID]	=	PC.[ProductsID]
											AND	PROD.[EmployerKey]	=	'16'
		INNER JOIN camOptions		AS OPT	ON	OPT.[OptionsID]		=	PC.[OptionsID]
WHERE	DO.[mapJobsID] 			= 	@intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Product 16, Spouse Life', 1


/*************************************************************************
		Product 18, Child Life
*************************************************************************/
UPDATE	DO
SET		[CH_LifeCurrentVolume] 		= 	PC.[Volume],
		[OptionBAFFCode18]			=	OPT.[EmployerKey]

FROM	DataOutPitneyBowesS10ESO AS DO
		INNER JOIN PersonCoverage50 AS PC	ON	PC.[PersonsID]		=	DO.[PersonsID]
		INNER JOIN camProducts 		AS PROD	ON	PROD.[ProductsID]	=	PC.[ProductsID]
											AND	PROD.[EmployerKey]	=	'18'
		INNER JOIN camOptions		AS OPT	ON	OPT.[OptionsID]		=	PC.[OptionsID]
WHERE	DO.[mapJobsID] 			= 	@intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Product 18, Child Life', 1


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
FROM	DataOutPitneyBowesS10ESO AS DO
WHERE	DO.[mapJobsID] 	= 	@intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'EE_Country Mapping', 1

/*************************************************************************
BUSINESS RULE
*************************************************************************/
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutPitneyBowesS10ESO', 'EE_BirthDate',							101
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutPitneyBowesS10ESO', 'EE_HireDate',							101
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutPitneyBowesS10ESO', 'EE_TerminationDate',						101
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutPitneyBowesS10ESO', 'EffectiveDate',			101
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutPitneyBowesS10ESO', 'LossofCoverageDate',		101


EXEC sp_br_RoundToWholeNumber 	@intEmployersID, @intJobsID, 'DataOutPitneyBowesS10ESO', 'EE_VoluntaryLifeVolume'
EXEC sp_br_RoundToWholeNumber 	@intEmployersID, @intJobsID, 'DataOutPitneyBowesS10ESO', 'SP_LifeCurrentVolume'
EXEC sp_br_RoundToWholeNumber 	@intEmployersID, @intJobsID, 'DataOutPitneyBowesS10ESO', 'CH_LifeCurrentVolume'
EXEC sp_br_RoundToWholeNumber 	@intEmployersID, @intJobsID, 'DataOutPitneyBowesS10ESO', 'EE_Salary'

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
		*********************************************/

-- Error records of persons who are active
		UPDATE	DO
		SET		[ErrorFlag] = '1'
		FROM	DataOutPitneyBowesS10ESO DO
				INNER JOIN	Persons50 P		
					ON		P.[PersonsID] 		=	DO.[PersonsID]
		WHERE	DO.[mapJobsID] = @intJobsID
				AND
				DO.[eePersonStatusID] = 14  -- Active

-- Error records that are already termed in previous run
		UPDATE	DO
		SET		[ErrorFlag] = '2'
		FROM	DataOutPitneyBowesS10ESO DO
				INNER JOIN	ArchiveDataOutPitneyBowesS10ESO ADO 	ON		ADO.[mapJobsID]		=	DO.[mapJobsID]
									AND		ADO.[PersonsID]		=	DO.[PersonsID]
				INNER JOIN	Persons50 P								ON		P.[mapJobsID]		=	DO.[mapJobsID]
									AND		P.[PersonsID] 		=	DO.[PersonsID]
		WHERE	DO.[mapJobsID] = @intJobsID
				AND
				(
					ADO.[eePersonStatusID] = 1  -- Terminated
					OR
				(
				ADO.[OptionBAFFCode14] = '99'
				AND	ADO.[OptionBAFFCode16] = '99'
				AND	ADO.[OptionBAFFCode18] = '99'
				)
				)	

-- Error records of persons who have been converted to status = Death and no spouse
		UPDATE	DO
		SET		[ErrorFlag] = '3'
		FROM	DataOutPitneyBowesS10ESO DO
				INNER JOIN	ArchiveDataOutPitneyBowesS10ESO ADO 	ON		ADO.[mapJobsID]		=	DO.[mapJobsID]
																	AND		ADO.[PersonsID]		=	DO.[PersonsID]
--																	AND		ADO.[ClassBAFFCode]	=	DO.[ClassBAFFCode]
																	AND		ADO.[eePersonStatusID] = '14'
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		DO.[eePersonStatusID] = '2'
		AND		DO.[OptionBAFFCode16] = '99'

-- Error records already sent previously
		UPDATE	DO
		SET		[ErrorFlag] = '4'
		FROM	DataOutPitneyBowesS10ESO DO
				INNER JOIN	ArchiveDataOutPitneyBowesS10ESO ADO 	ON		ADO.[mapJobsID]		=	DO.[mapJobsID]
																	AND		ADO.[PersonsID]		=	DO.[PersonsID]
--																	AND		ADO.[ClassBAFFCode]	=	DO.[ClassBAFFCode]
																	AND		ADO.[eePersonStatusID] = DO.[eePersonStatusID]
-- TD #2390, TD #2413 
-- corrected previously sent logic - error out only if archived row errorflag is null or 4 (already sent)
																	AND		(ADO.[ErrorFlag]	IS NULL OR ADO.[ErrorFlag] = '4') --sent previously
		WHERE	DO.[mapJobsID] = @intJobsID
		AND  	DO.[ErrorFlag] IS NULL


-- Error records where OrgField1 is set to '1' (Yes)
		UPDATE	DO
		SET		[ErrorFlag] = '5'
		FROM	DataOutPitneyBowesS10ESO DO
				INNER JOIN PersonOrgValue50 POV
					ON 	POV.[mapJobsID]		=	DO.[mapJobsID]
					AND	POV.[PersonsID]		=	DO.[PersonsID]
				INNER JOIN camOrgFieldsValues31 OFV
					ON	OFV.[OrgFieldID]	=	POV.[OrgField1ID]
					AND OFV.[EmployerKey]	=	'1'
		WHERE	DO.[mapJobsID] = @intJobsID

-- TD #2390
-- Error records where LOA status and LOADate > 6 months in past is set to '1' (Yes)
		UPDATE	DO
		SET		[ErrorFlag] = '6'
		FROM	DataOutPitneyBowesS10ESO DO
				INNER JOIN Persons50 P
					ON	P.[mapJobsID]		=	DO.[mapJobsID]
					AND	P.[PersonsID]		=	DO.[PersonsID]
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		DO.[eePersonStatusID] = 4
-- TD #2390
-- corrected data range logic
		AND		DateAdd(m,6,P.[LeaveOfAbsenceDate]) > DateAdd(d,-1,getdate()) --equal to or greater than current date

-- TD #2413
-- Error records where EventIndicator is not T, D or I.
		UPDATE	DO
		SET		[ErrorFlag] = '7'
		FROM	DataOutPitneyBowesS10ESO DO
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		ISNULL(DO.[EventIndicator],'') NOT IN ('T', 'D', 'I')
		AND		DO.[ErrorFlag] IS NULL

-- Error records where all 3 products are opt outs
		UPDATE	DO
		SET		[ErrorFlag] = '8'
		FROM	DataOutPitneyBowesS10ESO DO
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		DO.[OptionBAFFCode14] = '99'
		AND		DO.[OptionBAFFCode16] = '99'
		AND		DO.[OptionBAFFCode18] = '99'
		AND		DO.[ErrorFlag] IS NULL
-- TD #2413

-- Mark CH columns null if no SP columns
		UPDATE	DO
		SET		[CH_LifeCurrentVolume] = NULL
		FROM	DataOutPitneyBowesS10ESO DO
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		DO.[OptionBAFFCode16] = '99'
		AND 	DO.[OptionBAFFCode18] = '99'
		AND		DO.[ErrorFlag] IS NULL


			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'TC - Error Out records not meeting requirement for inclusion ErrorFlag = 2', 1
			
		/*********************************************
			Space fill all volume and Coverage Dates for each product which was previously opt-out
		*********************************************/		
		
		/*************************************************************************
				Product 14, Optional Life
		*************************************************************************/
		UPDATE	DO
		SET		[EE_VoluntaryLifeVolume] 			= 	NULL
		FROM	DataOutPitneyBowesS10ESO AS DO
				INNER JOIN	ArchiveDataOutPitneyBowesS10ESO ADO 	ON		ADO.[mapJobsID]			=	DO.[mapJobsID]
																	AND		ADO.[PersonsID]			=	DO.[PersonsID]
																	AND		ADO.[OptionBAFFCode14]	=	'99'
		WHERE	DO.[mapJobsID] 			= 	@intJobsID
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'TC - Product 15, Optional Life - Space fill all volume and Coverage Dates for each product which was previously opt-out ', 1
		
		
		/*************************************************************************
				Product 16, Spouse Life
		*************************************************************************/
		UPDATE	DO
		SET		[SP_LifeCurrentVolume] 			= 	NULL
		FROM	DataOutPitneyBowesS10ESO AS DO
				INNER JOIN	ArchiveDataOutPitneyBowesS10ESO ADO 	ON		ADO.[mapJobsID]			=	DO.[mapJobsID]
																	AND		ADO.[PersonsID]			=	DO.[PersonsID]
																	AND		ADO.[OptionBAFFCode16]	=	'99'
		WHERE	DO.[mapJobsID] 			= 	@intJobsID
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'TC - Product 16, Spouse Life - Space fill all volume and Coverage Dates for each product which was previously opt-out ', 1
		

		/*************************************************************************
			Product 18, Child Life
		*************************************************************************/
		UPDATE	DO
		SET		[CH_LifeCurrentVolume] 			= 	NULL
		FROM	DataOutPitneyBowesS10ESO AS DO
				INNER JOIN	ArchiveDataOutPitneyBowesS10ESO ADO 	ON		ADO.[mapJobsID]			=	DO.[mapJobsID]
																	AND		ADO.[PersonsID]			=	DO.[PersonsID]
																	AND		ADO.[OptionBAFFCode18]	=	'99'
		WHERE	DO.[mapJobsID] 			= 	@intJobsID
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'TC - Product 18, Child Life - Space fill all volume and Coverage Dates for each product which was previously opt-out ', 1

		SET @varLogMsg = 'Track Changes Logic'
		
		
		/*************************************************************************
			Do not send EE Volume for Death
			-- TD 2390
				Modified Termination Date logic per ISD 2007.07
		*************************************************************************/		
		UPDATE	DO
		SET		[EE_VoluntaryLifeVolume] = NULL,
				[EE_TerminationDate]	 = 	CASE 
												WHEN DO.[EventIndicator] = 'I' THEN NULL
												WHEN DO.[EventIndicator] = 'D' THEN P.[DeathDate]
											END
		FROM	DataOutPitneyBowesS10ESO AS DO
				INNER JOIN Persons50 AS P	ON	P.[mapJobsID]	=	DO.[mapJobsID]
											AND	P.[PersonsID]	=	DO.[PersonsID]
											AND	P.[eePersonStatusID]	=	2
		WHERE	DO.[mapJobsID] = @intJobsID
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'TC - Do not send EE Volume for Death ', 1

		

		EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutPitneyBowesS10ESO', 'EE_TerminationDate',						101		
											
		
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
