CREATE PROCEDURE stage.sp_JobLogic_Tomasello_DBA_CMC_C05_Unum_Voluntary_LTD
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
Purpose :	This Proc will run Job specific logic for the Proprietary data feed
			for CMC from Campus Voluntary LTD and AD&D CMC to Unum iServices
			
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

SET 	@intEmployersID		= 85
SET		@intJobsID 			= 856
SET		@intLogLoadID 		= -1
SET		@intTestMode 		= 1
SET		@intAuditMode		= 0
SET		@intTrackChanges	= 0


EXEC 	[dbo].[sp_JobLogic_Tomasello_DBA_CMC_C05_Unum_Voluntary_LTD]	@intEmployersID, 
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

	SET 	@intEmployersID		= 85
	SET		@intJobsID 			= 856
	SET		@intLogLoadID 		= -1
	SET		@intTestMode 		= 1
	SET		@intAuditMode		= 0
	SET		@intTrackChanges	= 0
*/


SET NOCOUNT ON

SET @varStoredProc = 'sp_JobLogic_Tomasello_DBA_CMC_C05_Unum_Voluntary_LTD'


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
SET @varLogMsg = 'Conversions'

EXEC sp_Conversion_ForJobTables	@intEmployersID, 
								@intJobsID
								
	

							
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
SET @varLogMsg = 'Add Type'

UPDATE		DO
SET			[AddType] =	'O'
FROM		DataOutCMCC05UnumVolLTD DO
				INNER JOIN	ArchiveDataOutCMCC05UnumVolLTD AS ADO	
											ON		ADO.[mapJobsID]		=		DO.[mapJobsID]
											AND		ADO.[MapperID]		=		DO.[MapperID]
WHERE		DO.[mapJobsID] = @intJobsID
AND			ADO.[TermDate] IS NOT NULL
AND			Cast(ADO.[TermDate] as datetime) >= DateAdd(d,-30,getdate())		
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR


/*************************************************************************
BUSINESS RULE
*************************************************************************/
SET @varLogMsg = 'Business Rules'

exec sp_br_ReplaceField			@intEmployersID, @intJobsID, 'DataOutCMCC05UnumVolLTD', 'MemberID', '-', ''
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutCMCC05UnumVolLTD', 'DOH',				101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutCMCC05UnumVolLTD', 'DOB',				101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutCMCC05UnumVolLTD', 'EffectiveDate',	101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutCMCC05UnumVolLTD', 'TermDate',	101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutCMCC05UnumVolLTD', 'SignatureDate',	101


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
		SET @varLogMsg = 'sp_Change_Mark_New_Records'
	
		/*********************************************
				Flag the New Records with a N
		*********************************************/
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
		/**********************************************************************************************	
						Update Records added back from Archive to have most recent Demographic
						data and class
		**********************************************************************************************/
		SET @varLogMsg = 'Update Term add-back with recent Demographic data from Campus'	
		
		UPDATE		DO
		SET			Class 		=	P.[eeClassID],
					FirstName	=	P.[FirstName],
					MiddleName	=	P.[MiddleName],
					LastName	=	P.[LastName],
					DOB			=	P.[DateOfBirth],
					Suffix		=	P.[NameSuffix],
					DOH			=	P.[AdjustedHireDate],
					Salary		=	PSV.[Salary2Value],
					EffectiveDate = PC.[CoverageChangeDate]
		FROM		DataOutCMCC05UnumVolLTD	DO
					INNER JOIN Persons50 AS P				
						ON	P.[mapJobsID]		=	DO.[mapJobsID]
						AND	P.[PersonsID]		=	DO.[PersonsID]
					INNER JOIN PersonSalaryValue50 AS PSV
						ON	PSV.[mapJobsID]		=	P.[mapJobsID]
						AND	PSV.[EmployersID]	=	P.[EmployersID]
						AND	PSV.[PersonsID]		=	P.[PersonsID]
					INNER JOIN PersonCoverage50 PC
						ON 	PC.[mapJobsID]		=	DO.[mapJobsID]
						AND	PC.[PersonsID]		=	DO.[PersonsID] 
					INNER JOIN camProducts AS PROD
						ON  	PROD.[EmployersID] 	= 	PC.[EmployersID]
						AND 	PROD.[ProductsID] 	= 	PC.[ProductsID]
						AND		PROD.[EmployerKey]	=	'68'
					INNER JOIN camOptions AS OPT
						ON  	OPT.[EmployersID] 	= 	PC.[EmployersID]
						AND 	OPT.[ProductsID] 	= 	PC.[ProductsID]
						AND 	OPT.[OptionsID] 	= 	PC.[OptionsID]							
		WHERE		DO.[mapJobsID]	=	@intJobsID
		AND			DO.[ActionFlag]	=	'T'
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		
		/***********************************************************
			Determine the Termination Reason and Termination Date if any.
		***********************************************************/
		
		/***********************************************************
			Case #1, Employee Terminated from Employment (PersonsStatus = 1, 13 or 16)
			Use Employee Termination date as the TermDate
		***********************************************************/
		SET @varLogMsg = 'Update Term Reason - TE'	
		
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
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		
		
		/***********************************************************
			 Case #2, Class change from Eligible to Ineligible
		***********************************************************/
		SET @varLogMsg = 'Update Term Reason - CT'	
	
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
												AND		P.[eeClassID] in (30,31)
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
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		
			
		/***********************************************************
			Case #3, Employee not Terminated from Employment (PersonsStatus not in 1, 13 or 16)
			but there is a coverage end date present
			Use Coverage End Date as the TermDate
		***********************************************************/
		SET @varLogMsg = 'Update Term Reason - DC'	
		
		UPDATE		DO
		SET			[TermReason]	=	'DC',
					[TermDate]		=	DateAdd(d,-1,PC.[CoverageBeginDate])
		FROM		DataOutCMCC05UnumVolLTD DO
						INNER JOIN ArchiveDataOutCMCC05UnumVolLTD ADO
							ON	ADO.[mapJobsID] = DO.[mapJobsID]
							AND ADO.[PersonsID] = DO.[PersonsID]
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
		WHERE		DO.[mapJobsID]	=	@intJobsID
		AND			P.[eePersonStatusID] not in (1,13,16) 		-- Person Status not terminated
		AND			Cast(P.[eeClassID] as varchar)	=	ADO.[AdditionalInformation]	-- No Class Change
		AND			DO.[ActionFlag] = 'T'
		AND			DO.[TermReason] IS NULL
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		

		/**********************************************************************************************	
						Format records added back from Archive
		**********************************************************************************************/
		exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutCMCC05UnumVolLTD', 'DOH',		101
		exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutCMCC05UnumVolLTD', 'DOB',		101
		exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutCMCC05UnumVolLTD', 'TermDate',	101
		exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutCMCC05UnumVolLTD', 'EffectiveDate',	101
		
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
									
									
		/**********************************************************************************************	
				Clear enroll2 field and set Class = 0001
		**********************************************************************************************/
		UPDATE	DO
		SET		[eEnroll2] = NULL,
				[Class] = '0001'
		FROM	DataOutCMCC05UnumVolLTD DO
		WHERE	DO.[mapJobsID] = @intJobsID

									
		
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
UPDATE	DO
SET		[eEnroll2] = NULL
FROM	DataOutCMCC05UnumVolLTD DO
WHERE	DO.[mapJobsID] = @intJobsID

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
