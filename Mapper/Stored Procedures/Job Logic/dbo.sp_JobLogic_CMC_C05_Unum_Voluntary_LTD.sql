   
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_JobLogic_CMC_C05_Unum_Voluntary_LTD]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_JobLogic_CMC_C05_Unum_Voluntary_LTD]
GO



CREATE PROCEDURE [dbo].[sp_JobLogic_CMC_C05_Unum_Voluntary_LTD]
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
Purpose :	This Proc will run Job specific logic for the Proprietary data feed from **Employer** to **Carrier**

Inputs  :   EmployersID
			JobID
			LoadLogID
			TestMode
			AuditMode
			TrackChanges
		
Returns :   None

Authors	:	Richard W Collins		05/15/2006		Created		TD #1068 (BAEDI)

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


EXEC 	[dbo].[sp_JobLogic_CMC_C05_Unum_Voluntary_LTD]	@intEmployersID, 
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

	SET 	@intEmployersID		= xx
	SET		@intJobsID 			= xxx
	SET		@intLogLoadID 		= -1
	SET		@intTestMode 		= 1
	SET		@intAuditMode		= 0
	SET		@intTrackChanges	= 0
*/


SET NOCOUNT ON

SET @varStoredProc = 'sp_JobLogic_CMC_C05_Unum_Voluntary_LTD'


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



/***********************************************************
	Add Type - Fill in with 'O' if this is a rehire
	Rehire is defined as having a termination record previous 
	file which has a termination date of less than 30 days from 
	the current date.
***********************************************************/
UPDATE		DO
SET			[AddType] =	'O'
FROM		DataOutCMCC05UnumVolLTD DO
				INNER JOIN	ArchiveDataOutCMCC05UnumVolLTD AS ADO	
											ON		ADO.[mapJobsID]		=		DO.[mapJobsID]
											AND		ADO.[MapperID]		=		DO.[MapperID]
WHERE		DO.[mapJobsID] = @intJobsID
AND			ADO.[TermDate] IS NOT NULL
AND			Cast(ADO.[TermDate] as datetime) >= DateAdd(d,-30,getdate())		



/*************************************************************************
BUSINESS RULE
*************************************************************************/

exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutCMCC05UnumVolLTD', 'DOH',				101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutCMCC05UnumVolLTD', 'DOB',				101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutCMCC05UnumVolLTD', 'EffectiveDate',	101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutCMCC05UnumVolLTD', 'TermDate',	101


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
		/**********************************************************************************************	
						Update Records added back from Archive to have most recent Demographic
						data and class
		**********************************************************************************************/
		UPDATE		DO
		SET			Class 		=	P.[eeClassID],
					FirstName	=	P.[FirstName],
					MiddleName	=	P.[MiddleName],
					LastName	=	P.[LastName],
					DOB			=	P.[DateOfBirth],
					Suffix		=	P.[NameSuffix],
					DOH			=	P.[AdjustedHireDate],
					Salary		=	PSV.[Salary2Value]
		FROM		DataOutCMCC05UnumVolLTD	DO
					INNER JOIN Persons50 AS P				
															ON	P.[mapJobsID]		=	DO.[mapJobsID]
															AND	P.[PersonsID]		=	DO.[PersonsID]
					INNER JOIN PersonSalaryValue50 AS PSV
															ON	PSV.[mapJobsID]		=	P.[mapJobsID]
															AND	PSV.[EmployersID]	=	P.[EmployersID]
															AND	PSV.[PersonsID]		=	P.[PersonsID]
		WHERE		DO.[mapJobsID]	=	@intJobsID
		AND			DO.[ActionFlag]	=	'T'
		
		/***********************************************************
			Determine the Termination Reason and Termination Date if any.
		***********************************************************/
		
		/***********************************************************
			Case #1, Employee Terminated from Employment (PersonsStatus = 1, 13 or 16)
			Use Employee Termination date as the TermDate
		***********************************************************/
		UPDATE		DO
		SET			[TermReason]	=	'TE',
					[TermDate]		=	P.[TerminationDate]
		FROM		DataOutCMCC05UnumVolLTD DO
						INNER JOIN	Persons50 AS P	
													ON		P.[mapJobsID]	=	DO.[mapJobsID]
													AND		P.[MapperID]	=	DO.[MapperID]
		WHERE		DO.[mapJobsID]	=	@intJobsID
		AND			P.[eePersonStatusID]	in (1,13,16)
		AND			DO.[ActionFlag] = 'T'
		
		
		/***********************************************************
			Case #2, Employee not Terminated from Employment (PersonsStatus not in 1, 13 or 16) but there is a coverage end date present
			Use Coverage End Date as the TermDate
		***********************************************************/
		UPDATE		DO
		SET			[TermReason]	=	'DC',
					[TermDate]		=	PC.[CoverageEndDate]
		FROM		DataOutCMCC05UnumVolLTD DO
						INNER JOIN	Persons50 AS P	
													ON		P.[mapJobsID]	=	DO.[mapJobsID]
													AND		P.[MapperID]	=	DO.[MapperID]
						INNER JOIN PersonCoverage50 AS PC
													ON 		PC.[mapJobsID] 		=	P.[mapJobsID] 
													AND		PC.[EmployersID] 	=	P.[EmployersID]
													AND 	PC.[PersonsID] 		= 	P.[PersonsID]
						INNER JOIN camProducts AS PROD
													ON  	PROD.[EmployersID] 	= 	PC.[EmployersID]
													AND 	PROD.[ProductsID] 	= 	PC.[ProductsID]
													AND		PROD.[EmployerKey]	=	'68'
						INNER JOIN camOptions AS OPT
													ON  	OPT.[EmployersID] 	= 	PC.[EmployersID]
													AND 	OPT.[ProductsID] 	= 	PC.[ProductsID]
													AND 	OPT.[OptionsID] 	= 	PC.[OptionsID]							
													AND		OPT.[OptOutFlag]	=	0		-- Non Opt-Out
		WHERE		DO.[mapJobsID]	=	@intJobsID
		AND			P.[eePersonStatusID] not in (1,13,16) 		-- Person Status not terminated
		AND			PC.[CoverageEndDate] IS NOT NULL			-- Coverage End date is present
		AND			P.[eeClassID]	=	P.[PreviouseeClassID]	-- No Class Change
		AND			DO.[ActionFlag] = 'T'
		
		
		/***********************************************************
			 Case #3, Class change from Eligible to Ineligible
		***********************************************************/
	
		UPDATE		DO
		SET			[TermReason]	=	'CT',
					[TermDate]		=	PC.[CoverageEndDate] ---?????
		FROM		DataOutCMCC05UnumVolLTD DO
					INNER JOIN	ArchiveDataOutCMCC05UnumVolLTD AS ADO	
												ON		ADO.[mapJobsID]	=	DO.[mapJobsID]
												AND		ADO.[MapperID]	=	DO.[MapperID]
												AND		ADO.[AdditionalInformation]	in ('1','4','8','29') 	--Eligible Classes 
					INNER JOIN Persons50 AS P				
												ON		P.[mapJobsID]	=	DO.[mapJobsID]
												AND		P.[PersonsID]	=	DO.[PersonsID]							
												AND		P.[eeClassID] in (30,31)							-- Ineligible Class
					INNER JOIN PersonCoverage50 AS PC
												ON 		PC.[mapJobsID] 		=	P.[mapJobsID] 
												AND		PC.[EmployersID] 	=	P.[EmployersID]
												AND 	PC.[PersonsID] 		= 	P.[PersonsID]		
					INNER JOIN camProducts AS PROD
												ON  	PROD.[EmployersID] 	= 	PC.[EmployersID]
												AND 	PROD.[ProductsID] 	= 	PC.[ProductsID]
												AND		PROD.[EmployerKey]	=	'68'
					INNER JOIN camOptions AS OPT
												ON  	OPT.[EmployersID] 	= 	PC.[EmployersID]
												AND 	OPT.[ProductsID] 	= 	PC.[ProductsID]
												AND 	OPT.[OptionsID] 	= 	PC.[OptionsID]							
												AND		OPT.[OptOutFlag]	=	0		-- Non Opt-Out												
		WHERE		DO.[mapJobsID]	=	@intJobsID
		AND			DO.[ActionFlag] = 'T'
		AND			DO.[TermDate] IS NOT NULL
		

		/**********************************************************************************************	
						Format records added back from Archive
		**********************************************************************************************/
		exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutCMCC05UnumVolLTD', 'DOH',		101
		exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutCMCC05UnumVolLTD', 'DOB',		101
		exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutCMCC05UnumVolLTD', 'TermDate',	101
		
		/**********************************************************************************************	
		--				Do not send "New" terms
		**********************************************************************************************/
		UPDATE	DO
		SET		[ErrorFlag] = '1'
		FROM	DataOutCMCC05UnumVolLTD DO
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		DO.[ActionFlag] = 'N'
		AND		DO.[TermReason] IS NOT NULL
		
		/**********************************************************************************************	
		--				Do not send term
		**********************************************************************************************/
		EXEC sp_br_DoNotSendTerm	@intJobsID,
									@vcTableName	= 'DataOutCMCC05UnumVolLTD',
									@vcColumnName	= 'TermDate',
									@intTimeOrDays	= 1
		
		SET @varLogMsg = 'Track Changes Logic'
		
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

	
/*************************************************************************
	Populate eEnroll2 on 1st record only
*************************************************************************/

DECLARE @intRecordCount int
DECLARE @intTopRecordID int

SELECT	@intRecordCount = Count(*)
FROM	DataOutCMCC05UnumVolLTD DO
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[ErrorFlag] IS NULL
AND		DO.[ActionFlag] IS NOT NULL

SELECT	top 1 @intTopRecordID = RecordID
FROM	DataOutCMCC05UnumVolLTD DO
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[ErrorFlag] IS NULL
AND		DO.[ActionFlag] IS NOT NULL
ORDER BY
		DO.[MemberID]	ASC
	
			
UPDATE	DO
SET		[eEnroll2] = @intRecordCount
FROM	DataOutCMCC05UnumVolLTD DO
WHERE	DO.[mapJobsID] 	= 	@intJobsID
AND		DO.[RecordID]	=	@intTopRecordID	

/*************************************************************************
BUSINESS RULES
*************************************************************************/
--**** THIS MUST GO AFTER THE sp_br_ChangeDateFormat (If ZeroPad applies to Dates that will be changed, ZeroPad will screw up the dates royally :)
exec sp_br_ZeroPad	@intEmployersID, 
					@intJobsID

					
SET @varLogMsg = 'Zero Pad'

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg

RETURN


ERRORHANDLER:
	--Get the SP Name from the SysObjects Table
	SELECT	@varSPName = Name
	FROM	SysObjects
	WHERE	ID = @@PROCID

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

GO

