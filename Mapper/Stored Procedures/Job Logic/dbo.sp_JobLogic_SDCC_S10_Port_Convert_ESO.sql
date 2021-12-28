CREATE PROCEDURE stage.sp_JobLogic_SDCC_S10_Port_Convert_ESO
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
			data feed from SDCC to ESO from Campus

Inputs  :   EmployersID
			JobID
			LoadLogID
			TestMode
			AuditMode
			TrackChanges
		
Returns :   None

Authors	:	Bobby Viall			08/27/2007

History:	

Notes:		

Sample:

DECLARE	@intEmployersID		int
DECLARE	@intJobsID			int
DECLARE	@intLogLoadID		int
DECLARE	@intTestMode		int
DECLARE	@intAuditMode		int
DECLARE	@intTrackChanges	int

SET 	@intEmployersID		= xx
SET		@intJobsID 			= xxx
SET		@intLogLoadID 		= -1
SET		@intTestMode 		= 1
SET		@intAuditMode		= 0
SET		@intTrackChanges	= 0


EXEC 	[dbo].[sp_JobLogic_SDCC_S10_Port_Convert_ESO]	@intEmployersID, 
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

	SET 	@intEmployersID		= 92
	SET		@intJobsID 			= 1083
	SET		@intLogLoadID 		= -1
	SET		@intTestMode 		= 1
	SET		@intAuditMode		= 1
	SET		@intTrackChanges	= 1
*/


SET NOCOUNT ON

SET @varStoredProc = 'sp_JobLogic_SDCC_S10_Port_Convert_ESO'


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
				Field #12-#16 - Address
					Use Mailing Address from PAI else use Address from Persons50			
		*************************************************************************/
		SET @varLogMsg = 'Update Field #12-#16, PAI Address'
				
		UPDATE	DO
		SET		[eeStreetAddress1]	=	PAI.[MailingAddress],
				[eeStreetAddress2]	=	PAI.[MailingAddress1],
				[eeCity]			=	PAI.[MailingCity],
				[eeState]			=	PAI.[MailingState],
				[eeZipCode]			=	PAI.[MailingZip]
		FROM	DataOutSDCCS10UnumESO AS DO
		INNER JOIN PersonAdditionalInfo50 AS PAI			
			ON	DO.[mapJobsID]		=	PAI.[mapJobsID]
			AND	DO.[PersonsID]		=	PAI.[PersonsID]
		WHERE	DO.[mapJobsID] 			= @intJobsID
			AND PAI.[MailingAddress] 	IS NOT NULL
			AND PAI.[MailingCity] 		IS NOT NULL
			AND PAI.[MailingState] 		IS NOT NULL
			AND PAI.[MailingZip] 		IS NOT NULL		
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
		
		
		/*************************************************************************
				Field #22 - Salary
					eeSalary = Salary1			
		*************************************************************************/
		SET @varLogMsg = 'Update Field #22, Salary'
				
		UPDATE	DO
		SET		[eeSalary] = PSV.[Salary1Value]
		FROM	DataOutSDCCS10UnumESO AS DO
		INNER JOIN PersonSalaryValue50 AS PSV			
			ON	DO.[mapJobsID]	=	PSV.[mapJobsID]
			AND	DO.[PersonsID]	=	PSV.[PersonsID]
		WHERE	DO.[mapJobsID] = @intJobsID		
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
		
		
		/*************************************************************************
				Field #25 - Basic Life Volume
				Field #27 - Basic AD&D Volume
		*************************************************************************/
		SET @varLogMsg = 'Update Field #25 & #26, Basic Life Volume; Basic ADD Volume'
				
		UPDATE	DO
		SET		[eeBasicLifeVolume] = 	PC.[Volume],
				[eeBasicADDVolume] 	= 	PC.[Volume]
		FROM	DataOutSDCCS10UnumESO AS DO
		INNER JOIN PersonCoverage50 AS PC	
			ON	PC.[mapJobsID]		=	DO.[mapJobsID]
			AND	PC.[PersonsID]		=	DO.[PersonsID]
		INNER JOIN camProducts AS CamP	
			ON	CamP.[EmployersID]	=	PC.[EmployersID]
			AND	CamP.[ProductsID]	=	PC.[ProductsID]
			AND	CamP.[EmployerKey]	=	'15'
		WHERE	DO.[mapJobsID] = @intJobsID		
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
		
		
		/*************************************************************************
				Field #26 - Voluntary Life Current Volume
				Field #28 - Voluntary AD&D Current Volume
		*************************************************************************/
		SET @varLogMsg = 'Update Field #26 & #28, Voluntary Life Current Volume; Voluntary ADD Current Volume'
				
		UPDATE	DO
		SET		[eeVoluntaryLifeCurrentVolume]	=	PC.[Volume],
				[eeVoluntaryADDCurrentVolume]	= 	PC.[Volume]
		FROM	DataOutSDCCS10UnumESO AS DO
		INNER JOIN PersonCoverage50 AS PC	
			ON	PC.[mapJobsID]		=	DO.[mapJobsID]
			AND	PC.[PersonsID]		=	DO.[PersonsID]
		INNER JOIN camProducts AS CamP	
			ON	CamP.[EmployersID]	=	PC.[EmployersID]
			AND	CamP.[ProductsID]	=	PC.[ProductsID]
		INNER JOIN camOptions AS CamO	
			ON	CamO.[EmployersID]	=	PC.[EmployersID]
			AND	CamO.[ProductsID]	=	PC.[ProductsID]
			AND	CamO.[OptionsID]		=	PC.[OptionsID]
		WHERE	DO.[mapJobsID] 		= 	@intJobsID
			AND	CamP.[EmployerKey] 	IN ('8','14')
			AND	CamO.[EmployerKey] 	=	'2'		
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
		
		
		/*************************************************************************
				Field #29 - Basic Life and AD&D Effective Date
		*************************************************************************/
		SET @varLogMsg = 'Update Field #29, Basic Life and AD&D Effective Date'
				
		UPDATE	DO
		SET		[BasicLifeAndADDEffectiveDate] 	= 	PC.[CoverageBeginDate]
		FROM	DataOutSDCCS10UnumESO AS DO
		INNER JOIN PersonCoverage50 AS PC	
			ON	PC.[mapJobsID]		=	DO.[mapJobsID]
			AND	PC.[PersonsID]		=	DO.[PersonsID]
		INNER JOIN camProducts  AS CamP	
			ON	CamP.[EmployersID]	=	PC.[EmployersID]
			AND	CamP.[ProductsID]	=	PC.[ProductsID]
			AND	CamP.[EmployerKey]	=	'15'
		WHERE	DO.[mapJobsID] = @intJobsID		
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
		
		
		/*************************************************************************
				Field #30 - LTD Effective Date
		*************************************************************************/
		SET @varLogMsg = 'Update Field #30, LTD Effective Date'
				
		UPDATE	DO
		SET		[LTDEffectiveDate] 	= 	PC.[CoverageBeginDate]
		FROM	DataOutSDCCS10UnumESO AS DO
		INNER JOIN PersonCoverage50 AS PC	
			ON	PC.[mapJobsID]		=	DO.[mapJobsID]
			AND	PC.[PersonsID]		=	DO.[PersonsID]
		INNER JOIN camProducts AS CamP	
			ON	CamP.[EmployersID]	=	PC.[EmployersID]
			AND	CamP.[ProductsID]	=	PC.[ProductsID]
			AND	CamP.[EmployerKey]	=	'6'
		WHERE	DO.[mapJobsID] = @intJobsID		
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR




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
/*
UPDATE	DO
SET		[EE_Country] = 
			CASE
				WHEN [EE_State] IN ('AB', 'BC', 'MB', 'NL', 'NT', 'NS', 'NU', 'ON', 'PE', 'QC', 'SK', 'YT') THEN 'CANADA'
				WHEN [EE_State] = 'FC' THEN [EE_Country]
				ELSE 'USA'
			END
FROM	DataOutSDCCS10UnumESO AS DO
WHERE	DO.[mapJobsID] 	= 	@intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'EE_Country Mapping', 1
*/

/*************************************************************************
BUSINESS RULE
*************************************************************************/
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutSDCCS10UnumESO', 'eeBirthDate',					101
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutSDCCS10UnumESO', 'eeHireDate',						101
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutSDCCS10UnumESO', 'eeTerminationDate',				101
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutSDCCS10UnumESO', 'BasicLifeAndADDEffectiveDate',	101
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutSDCCS10UnumESO', 'LTDEffectiveDate',				101
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutSDCCS10UnumESO', 'LossOfCoverageDate',				101

EXEC sp_br_RoundToWholeNumber 	@intEmployersID, @intJobsID, 'DataOutSDCCS10UnumESO', 'eeSalary'
EXEC sp_br_RoundToWholeNumber 	@intEmployersID, @intJobsID, 'DataOutSDCCS10UnumESO', 'eeBonus'
EXEC sp_br_RoundToWholeNumber 	@intEmployersID, @intJobsID, 'DataOutSDCCS10UnumESO', 'eeBasicLifeVolume'
EXEC sp_br_RoundToWholeNumber 	@intEmployersID, @intJobsID, 'DataOutSDCCS10UnumESO', 'eeVoluntaryLifeCurrentVolume'
EXEC sp_br_RoundToWholeNumber 	@intEmployersID, @intJobsID, 'DataOutSDCCS10UnumESO', 'eeBasicADDVolume'
EXEC sp_br_RoundToWholeNumber 	@intEmployersID, @intJobsID, 'DataOutSDCCS10UnumESO', 'eeVoluntaryADDCurrentVolume'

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
		
		/*************************************************************************
				Field #4 - Event Indicator
					If EventID = 36 then 'T'
					If EventID = 41 then 'R'
					If EventID = 22 AND (ClassID = 61 OR ClassID = 58) then 'I'			
		*************************************************************************/		
		SET @varLogMsg = 'Update Field #4, Event Indicator T'
		
		UPDATE	DO
		SET		[EventIndicator] 	= 	'T'
		FROM	DataOutSDCCS10UnumESO AS DO
				INNER JOIN Persons50 AS P			
					ON	DO.[mapJobsID]		=	P.[mapJobsID]
					AND	DO.[PersonsID]		=	P.[PersonsID]
					AND P.[TerminationDate] IS NOT NULL
				INNER JOIN PersonCoverage50 AS PC
					ON	DO.[mapJobsID] 		= PC.[mapJobsID]
					AND	DO.[PersonsID]		= PC.[PersonsID]
				INNER JOIN camProducts 		AS PROD	
					ON	PROD.[EmployersID]	=	PC.[EmployersID]
					AND	PROD.[ProductsID]	=	PC.[ProductsID]
					AND	PROD.[EmployerKey]	IN ('6','8','14','15')
				INNER JOIN camOptions		AS OPT	
					ON	OPT.[EmployersID]	=	PC.[EmployersID]
					AND	OPT.[ProductsID]	=	PC.[ProductsID]
					AND	OPT.[OptionsID]		=	PC.[OptionsID]
		WHERE	DO.[mapJobsID] = @intJobsID
		AND 	PC.[eeEventID] = 36
		AND		DO.[ActionFlag] = 'T'		
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
			
			
		SET @varLogMsg = 'Update Field #4, Event Indicator R'
				
		UPDATE	DO
		SET		[EventIndicator] 	= 	'R'
		FROM	DataOutSDCCS10UnumESO AS DO
				INNER JOIN Persons50 AS P			
					ON	DO.[mapJobsID]		=	P.[mapJobsID]
					AND	DO.[PersonsID]		=	P.[PersonsID]
				INNER JOIN PersonCoverage50 AS PC
					ON	DO.[mapJobsID] 		= PC.[mapJobsID]
					AND	DO.[PersonsID]		= PC.[PersonsID]
				INNER JOIN camProducts 		AS PROD	
					ON	PROD.[EmployersID]	=	PC.[EmployersID]
					AND	PROD.[ProductsID]	=	PC.[ProductsID]
					AND	PROD.[EmployerKey]	IN ('6','8','14','15')
				INNER JOIN camOptions		AS OPT	
					ON	OPT.[EmployersID]	=	PC.[EmployersID]
					AND	OPT.[ProductsID]	=	PC.[ProductsID]
					AND	OPT.[OptionsID]		=	PC.[OptionsID]
		WHERE	DO.[mapJobsID] = @intJobsID
		AND 	PC.[eeEventID] = 41
		AND		DO.[ActionFlag] = 'T'		
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
			
			
		SET @varLogMsg = 'Update Field #4, Event Indicator I'
				
		UPDATE	DO
		SET		[EventIndicator] 	= 	'I'
		FROM	DataOutSDCCS10UnumESO AS DO
				INNER JOIN Persons50 AS P			
					ON	DO.[mapJobsID]		=	P.[mapJobsID]
					AND	DO.[PersonsID]		=	P.[PersonsID]
				INNER JOIN PersonCoverage50 AS PC
					ON	DO.[mapJobsID] 		= PC.[mapJobsID]
					AND	DO.[PersonsID]		= PC.[PersonsID]
				INNER JOIN camProducts 		AS PROD	
					ON	PROD.[EmployersID]	=	PC.[EmployersID]
					AND	PROD.[ProductsID]	=	PC.[ProductsID]
					AND	PROD.[EmployerKey]	IN ('6','8','14','15')
				INNER JOIN camOptions		AS OPT	
					ON	OPT.[EmployersID]	=	PC.[EmployersID]
					AND	OPT.[ProductsID]	=	PC.[ProductsID]
					AND	OPT.[OptionsID]		=	PC.[OptionsID]
		WHERE	DO.[mapJobsID] 	= @intJobsID
		AND 	PC.[eeEventID] 	= 22
		AND (	P.[eeClassID] 	= 58
			OR 	P.[eeClassID] 	= 61)
		AND		DO.[ActionFlag] = 'T'		
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
		
		
		/*************************************************************************
				Field #21 - Termination Date
					If eePersonStatusID = 3 then RetirementDate
					If (ClassID = 61 OR ClassID = 58) AND TerminationDate IsNull then ClassDate else TerminationDate			
		*************************************************************************/		
		SET @varLogMsg = 'Update Field #21, Termination Date = TerminationDate'
				
		UPDATE	DO
		SET		[eeTerminationDate] = 	P.TerminationDate
		FROM	DataOutSDCCS10UnumESO AS DO
		INNER JOIN Persons50 AS P			
			ON	DO.[mapJobsID]	=	P.[mapJobsID]
			AND	DO.[PersonsID]	=	P.[PersonsID]
		WHERE	DO.[mapJobsID] 		= @intJobsID
			AND P.[TerminationDate] IS NOT NULL		
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
			
			
		SET @varLogMsg = 'Update Field #21, Termination Date = RetirementDate'
				
		UPDATE	DO
		SET		[eeTerminationDate] = 	P.RetirementDate
		FROM	DataOutSDCCS10UnumESO AS DO
		INNER JOIN Persons50 AS P			
			ON	DO.[mapJobsID]	=	P.[mapJobsID]
			AND	DO.[PersonsID]	=	P.[PersonsID]
		WHERE	DO.[mapJobsID] 			= @intJobsID
			AND P.[eePersonStatusID] 	= 3		
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
		
		
		SET @varLogMsg = 'Update Field #21, Termination Date = ClassDate'
				
		UPDATE	DO
		SET		[eeTerminationDate] = 	P.ClassDate
		FROM	DataOutSDCCS10UnumESO AS DO
		INNER JOIN Persons50 AS P			
			ON	DO.[mapJobsID]	=	P.[mapJobsID]
			AND	DO.[PersonsID]	=	P.[PersonsID]
		WHERE	DO.[mapJobsID] 		= @intJobsID
			AND (	P.[eeClassID] 	= 58
				OR 	P.[eeClassID] 	= 61)
			AND P.[TerminationDate] IS NULL		
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
		
		
		/*************************************************************************
				Field #31 - Loss of Coverage Date
		*************************************************************************/
		SET @varLogMsg = 'Update Field #31, Loss of Coverage Date'
				
		UPDATE	DO
		SET		[LossOfCoverageDate] = PC.[CoverageEndDate]
		FROM	DataOutSDCCS10UnumESO AS DO
		INNER JOIN PersonCoverage50 AS PC	
			ON	PC.[mapJobsID]		=	DO.[mapJobsID]
			AND	PC.[PersonsID]		=	DO.[PersonsID]
		INNER JOIN camProducts AS CamP	
			ON	CamP.[EmployersID]	=	PC.[EmployersID]
			AND	CamP.[ProductsID]	=	PC.[ProductsID]
			AND	CamP.[EmployerKey]	=	'15'
		WHERE	DO.[mapJobsID] = @intJobsID		
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
		

-- Error records that are already termed in previous run
		SET @varLogMsg = 'Error #1 - Records already termed in previous run'
		
		UPDATE	DO
		SET		[ErrorFlag] = '1'
		FROM	DataOutSDCCS10UnumESO DO
		INNER JOIN	ArchiveDataOutSDCCS10UnumESO ADO 	
			ON 	ADO.[mapJobsID]	=	DO.[mapJobsID]
			AND	ADO.[PersonsID]	=	DO.[PersonsID]
		INNER JOIN	Persons50 P
			ON	P.[mapJobsID]	=	DO.[mapJobsID]
			AND	P.[PersonsID]	=	DO.[PersonsID]
		WHERE	DO.[mapJobsID] = @intJobsID
			AND ADO.[EventIndicator] = 'T'		
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
			

-- Error records already sent previously
		SET @varLogMsg = 'Error #2 - Records already sent as previously'
		
		UPDATE	DO
		SET		[ErrorFlag] = '2'
		FROM	DataOutSDCCS10UnumESO DO
		INNER JOIN	ArchiveDataOutSDCCS10UnumESO ADO 	
			ON	ADO.[mapJobsID]	=	DO.[mapJobsID]
			AND	ADO.[PersonsID]	=	DO.[PersonsID]
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		DO.[ErrorFlag] IS NULL
		AND		(ADO.[ErrorFlag] IS NULL OR ADO.[ErrorFlag] = '2')
		AND		DO.[ActionFlag] = 'T'
		AND		ADO.[ActionFlag] = 'T'		
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
			
			
-- Error records that contained deceased EEs
		SET @varLogMsg = 'Error #3 - Records contained deceased EEs'
						
		UPDATE	DO
		SET		[ErrorFlag] = '3'
		FROM	DataOutSDCCS10UnumESO AS DO
		INNER JOIN Persons50 AS P			
			ON	DO.[mapJobsID]	=	P.[mapJobsID]
			AND	DO.[PersonsID]	=	P.[PersonsID]
		WHERE	DO.[mapJobsID] 			= @intJobsID
			AND P.[eePersonStatusID] 	= 2		
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
			
			
-- Error records that contained deceased EEs
		SET @varLogMsg = 'Error #4 - Records contained non-termed, non-retired, and non-ineligible EEs'
						
		UPDATE	DO
		SET		[ErrorFlag] = '4'
		FROM	DataOutSDCCS10UnumESO AS DO
		INNER JOIN Persons50 AS P			
			ON	DO.[mapJobsID]	=	P.[mapJobsID]
			AND	DO.[PersonsID]	=	P.[PersonsID]
		WHERE	DO.[mapJobsID] 			= @intJobsID
			AND P.[eePersonStatusID] 	NOT IN ('1','3','12')		
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
		

	END
	

/*************************************************************************
	Date Formatting for Terms added back (if needed)
*************************************************************************/
SET @varLogMsg = 'Term add-back Formatting'	

EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutSDCCS10UnumESO', 'eeBirthDate',					101
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutSDCCS10UnumESO', 'eeHireDate',						101
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutSDCCS10UnumESO', 'eeTerminationDate',				101
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutSDCCS10UnumESO', 'BasicLifeAndADDEffectiveDate',	101
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutSDCCS10UnumESO', 'LTDEffectiveDate',				101
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutSDCCS10UnumESO', 'LossOfCoverageDate',				101

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END		
			
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR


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
