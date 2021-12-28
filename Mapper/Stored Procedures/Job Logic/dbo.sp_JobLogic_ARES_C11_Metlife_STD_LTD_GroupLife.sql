CREATE PROCEDURE stage.sp_JobLogic_ARES_C11_Metlife_STD_LTD_GroupLife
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
			feed from Unum to Ares on behalf of Metlife

Inputs  :   EmployersID
			JobID
			LoadLogID
			TestMode
			AuditMode
			TrackChanges
		
Returns :   None

Authors	:	Richard W Collins		01/21/2008	TD #2813 (BAEDI) and ITG #70869

History:	

Notes:		

Sample:

DECLARE	@intEmployersID		int
DECLARE	@intJobsID			int
DECLARE	@intLogLoadID		int
DECLARE	@intTestMode		int
DECLARE	@intAuditMode		int
DECLARE	@intTrackChanges	int

SET 	@intEmployersID		= 72
SET		@intJobsID 			= 1169
SET		@intLogLoadID 		= -1
SET		@intTestMode 		= 1
SET		@intAuditMode		= 0
SET		@intTrackChanges	= 0


EXEC 	[dbo].[sp_JobLogic_ARES_C11_Metlife_STD_LTD_GroupLife]	@intEmployersID, 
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

	SET 	@intEmployersID		= 72
	SET		@intJobsID 			= 1169
	SET		@intLogLoadID 		= -1
	SET		@intTestMode 		= 1
	SET		@intAuditMode		= 0
	SET		@intTrackChanges	= 0
*/


SET NOCOUNT ON

SET @varStoredProc = 'sp_JobLogic_ARES_C11_Metlife_STD_LTD_GroupLife'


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
		Populate Approved Volume, Deduction and effective date
*************************************************************************/
SET @varLogMsg = 'Populate Approved Volume, Deduction and effective date'

UPDATE	DO
SET		[NewVolume]					=	PC.[Volume],
		[NewDeduction]				=	PC.[PayPeriodCostPost],
		[CoverageEffectiveDate]		=	PC.[CoverageBeginDate]
FROM	DataOutARESC11Metlife DO
		INNER JOIN PersonCoverage50 PC
			ON 		PC.[mapJobsID]		=	DO.[mapJobsID]
			AND		PC.[PersonsID]		=	DO.[PersonsID]
			AND		PC.[ProductsID]		=	DO.[CampusProductsID]
WHERE	DO.[mapJobsID] = @intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR				


/*************************************************************************
		Populate Pending Volume (if any)
*************************************************************************/
SET @varLogMsg = 'Populate Pending Volume (if any)'

UPDATE	DO
SET		[PendedVolume] 				= 	PPC.[Volume]
	--	[NewVolume]					=	NULL,
	--	[NewDeduction]				=	NULL,
	--	[CoverageEffectiveDate] 	= 	NULL
FROM	DataOutARESC11Metlife DO
		INNER JOIN PendingPersCoverageCampus PPC
			ON 		PPC.[mapJobsID]		=	DO.[mapJobsID]
			AND		PPC.[PersonsID]		=	DO.[PersonsID]
			AND		PPC.[ProductsID]	=	DO.[CampusProductsID]
WHERE	DO.[mapJobsID] = @intJobsID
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

EXEC sp_br_ReplaceField 		@intEmployersID, @intJobsID, 'DataOutARESC11Metlife', 'SSN', '-', '', 0

EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutARESC11Metlife', 'DateOfBirth',			101, 	0
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutARESC11Metlife', 'HireDate',				101, 	0
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutARESC11Metlife', 'CoverageEffectiveDate',	101, 	0

EXEC sp_br_Roundto2Decimal		@intEmployersID, @intJobsID, 'DataOutARESC11Metlife', 'PendedVolume'
EXEC sp_br_Roundto2Decimal		@intEmployersID, @intJobsID, 'DataOutARESC11Metlife', 'NewVolume'
EXEC sp_br_Roundto2Decimal		@intEmployersID, @intJobsID, 'DataOutARESC11Metlife', 'NewDeduction'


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
											@vcAdditionalClause	= ' AND ISNULL(A.[ProductBAFFCode],'''') = ISNULL(B.[ProductBAFFCode],'''') ',
											@intAddBackTerm		= 1,
											@intAddBackChange	= 0



											
		IF @@ERROR != 0 
			BEGIN
				SET @intError = 10
				GOTO ERRORHANDLER
			END

		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1

		/**********************************************************************************************	
				Set Event for New Hire
		**********************************************************************************************/
		/*
		SET @varLogMsg = 'Update Event for New Hire'

		UPDATE	DO
		SET		Event = 'New employee'
		FROM	DataOutARESC11Metlife DO
				INNER JOIN ConsolidatedPendingPersCoverage50 PC
					ON 		PC.[mapJobsID] 		= 	DO.[mapJobsID]
					AND		PC.[PersonsID]		=	DO.[PersonsID]
				INNER JOIN camProducts AS PROD
					ON  	PROD.[EmployersID] 	= 	PC.[EmployersID]
					AND 	PROD.[ProductsID] 	= 	PC.[ProductsID]
					AND		PROD.[EmployerKey]	=	DO.[ProductBAFFCode]
				INNER JOIN camOptions AS OPT
					ON  	OPT.[EmployersID] 	= 	PC.[EmployersID]
					AND 	OPT.[ProductsID] 	= 	PC.[ProductsID]
					AND 	OPT.[OptionsID] 	= 	PC.[OptionsID]					
					AND		OPT.[EmployerKey]	=	DO.[OptionBAFFCode]
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		DO.[ActionFlag] = 'N'
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR				

		*/
		/**********************************************************************************************	
				Set Event for Change in Employee Record
		**********************************************************************************************/
		/*
		SET @varLogMsg = 'Update Event for Change in Employee Record'

		UPDATE	DO
		SET		Event = 'Change in employee record'
		FROM	DataOutARESC11Metlife DO
				INNER JOIN ConsolidatedPendingPersCoverage50 PC
					ON 		PC.[mapJobsID] 		= 	DO.[mapJobsID]
					AND		PC.[PersonsID]		=	DO.[PersonsID]
				INNER JOIN camProducts AS PROD
					ON  	PROD.[EmployersID] 	= 	PC.[EmployersID]
					AND 	PROD.[ProductsID] 	= 	PC.[ProductsID]
					AND		PROD.[EmployerKey]	=	DO.[ProductBAFFCode]
				INNER JOIN camOptions AS OPT
					ON  	OPT.[EmployersID] 	= 	PC.[EmployersID]
					AND 	OPT.[ProductsID] 	= 	PC.[ProductsID]
					AND 	OPT.[OptionsID] 	= 	PC.[OptionsID]					
					AND		OPT.[EmployerKey]	=	DO.[OptionBAFFCode]
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		DO.[ActionFlag] = 'C'
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR				

		*/
		/**********************************************************************************************	
				Set Old Volume from Archive (if present)
		**********************************************************************************************/
		SET @varLogMsg = 'Update Old Volume from Archive (if present)'

		UPDATE	DO
		SET		OldVolume = ADO.[NewVolume]
		FROM	DataOutARESC11Metlife DO
				INNER JOIN ArchiveDataOutARESC11Metlife ADO 
					ON 		ADO.[mapJobsID] 		= 	DO.[mapJobsID]
					AND		ADO.[PersonsID]			=	DO.[PersonsID]
					AND		ADO.[ProductBAFFCode]	=	DO.[ProductBAFFCode]	
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		DO.[ActionFlag] = 'T'
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR				


		/**********************************************************************************************	
				Set Coverage End Date for Termination or Opt-out
		**********************************************************************************************/
		SET @varLogMsg = 'Update Coverage End date Termination or Opt-Out'

		UPDATE	DO
		SET		CoverageEndDate = ISNULL(PC.[CoverageEndDate],dateadd(d,-1,PC.[CoverageBeginDate]))
		FROM	DataOutARESC11Metlife DO
				INNER JOIN ConsolidatedPendingPersCoverage50 PC
					ON 		PC.[mapJobsID] 		= 	DO.[mapJobsID]
					AND		PC.[PersonsID]		=	DO.[PersonsID]
				INNER JOIN camProducts AS PROD
					ON  	PROD.[EmployersID] 	= 	PC.[EmployersID]
					AND 	PROD.[ProductsID] 	= 	PC.[ProductsID]
					AND		PROD.[EmployerKey]	=	DO.[ProductBAFFCode]
				INNER JOIN camOptions AS OPT
					ON  	OPT.[EmployersID] 	= 	PC.[EmployersID]
					AND 	OPT.[ProductsID] 	= 	PC.[ProductsID]
					AND 	OPT.[OptionsID] 	= 	PC.[OptionsID]					
					AND		OPT.[EmployerKey]	=	DO.[OptionBAFFCode]
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		DO.[ActionFlag] = 'T'
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR				

		/**********************************************************************************************	
				Set Terminiation Date for Termination
		**********************************************************************************************/
		SET @varLogMsg = 'Update Terminiation Date for Termination'

		UPDATE	DO
		SET		TerminationDate = P.[TerminationDate]
		FROM	DataOutARESC11Metlife DO
				INNER JOIN Persons50 P
					ON		P.[mapJobsID] 		=	DO.[mapJobsID]
					AND		P.[PersonsID]		=	DO.[PersonsID]
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		DO.[ActionFlag] = 'T'
		AND		P.[eePersonStatusID] = 1
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR				

		/**********************************************************************************************	
				Set Terminiation Date for Death
		**********************************************************************************************/
		SET @varLogMsg = 'Update Terminiation Date for Death'

		UPDATE	DO
		SET		TerminationDate = P.[DeathDate]
		FROM	DataOutARESC11Metlife DO
				INNER JOIN Persons50 P
					ON		P.[mapJobsID] 		=	DO.[mapJobsID]
					AND		P.[PersonsID]		=	DO.[PersonsID]
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		DO.[ActionFlag] = 'T'
		AND		P.[eePersonStatusID] = 2
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR				
				
				
		/**********************************************************************************************	
				Update Demographic Information from Campus for Records added back
				from the Archive data table.
		**********************************************************************************************/
		SET @varLogMsg = 'Update Demographic Information from Campus for Records added back from archive data table'
		
		UPDATE	DO
		SET		[LastName] 		= 	P.[LastName],
				[FirstName] 	= 	P.[FirstName],
				[DateOfBirth] 	= 	P.[DateOfBirth],
				[HireDate]		=	P.[HireDate]
		FROM	DataOutARESC11Metlife DO
				INNER JOIN Persons50 P
					ON 	P.[mapJobsID] = DO.[mapJobsID]
					AND P.[PersonsID] = DO.[PersonsID]
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		DO.[ActionFlag] = 'T'
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR				

		
		
		/**********************************************************************************************	
				Do not send term
		**********************************************************************************************/
		SET @varLogMsg = 'Update Demographic Information from Campus for Records added back from archive data table'
			
		UPDATE	DO
		SET		ErrorFlag = '1'
		FROM	DataOutARESC11Metlife DO
				INNER JOIN ArchiveDataOutARESC11Metlife ADO 
					ON 		ADO.[mapJobsID] 				= 	DO.[mapJobsID]
					AND		ADO.[PersonsID]					=	DO.[PersonsID]
					AND		ADO.[ProductBAFFCode]			=	DO.[ProductBAFFCode]	
					AND		ISNULL(ADO.[ActionFlag],'')		=	ISNULL(DO.[ActionFlag],'')
					AND		ISNULL(ADO.[TerminationDate],'') =	ISNULL(DO.[TerminationDate],'')
					AND		ISNULL(ADO.[CoverageEndDate],'') =	ISNULL(DO.[CoverageEndDate],'')
		WHERE	DO.[ActionFlag] = 'T'
		AND		(DO.[TerminationDate] IS NOT NULL OR DO.[CoverageEndDate] IS NOT NULL)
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
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutARESC11Metlife', 'CoverageEndDate',	101, 	0
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutARESC11Metlife', 'TerminationDate',	101, 	0
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutARESC11Metlife', 'DateOfBirth',		101, 	0
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutARESC11Metlife', 'HireDate',			101, 	0


SET @varLogMsg = 'Term add-back Formatting'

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
