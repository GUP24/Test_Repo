CREATE PROCEDURE [Stage].[sp_JobLogic_SPL_C10_WageWorks_FSA]
	(  
		@intEmployersID  	as int,   
		@intJobsID    		as int,  
		@intLogLoadID  		as int,  
		@intTestMode  		as int,  
		@intAuditMode  		as int,  
		@intTrackChanges	as int  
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

Authors	:	Thuy Bui			08/22/2006

History:	Richard W. Collins	12/15/2005	(TD #441, BAEDI)
											Added logic for fields 22,26 to show greater of 
											CoverageBeginDate or ProductPlanStartDate

			Thuy Bui			02/28/2006	TD #1119
											SPL WorldGroup C10 - Terms not dropping off file

Notes:		

Sample:

DECLARE	@intEmployersID		int
DECLARE	@intJobsID			int
DECLARE	@intLogLoadID		int
DECLARE	@intTestMode		int
DECLARE	@intAuditMode		int
DECLARE	@intTrackChanges	int

SET 	@intEmployersID		= 67
SET		@intJobsID 			= 814
SET		@intLogLoadID 		= -1
SET		@intTestMode 		= 1
SET		@intAuditMode		= 0
SET		@intTrackChanges	= 0


EXEC 	[dbo].[sp_JobLogic_SPL_C10_WageWorks_FSA]	@intEmployersID, 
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

	SET 	@intEmployersID		= 67
	SET		@intJobsID 			= 814
	SET		@intLogLoadID 		= -1
	SET		@intTestMode 		= 1
	SET		@intAuditMode		= 0
	SET		@intTrackChanges	= 0
*/


SET NOCOUNT ON

SET @varStoredProc = 'sp_JobLogic_SPL_C10_WageWorks_FSA'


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
CONVERSION
*************************************************************************/
SET @varLogMsg = 'Conversions'

/*************************************************************************
	Health Care FSA Mapping - Product #19
*************************************************************************/
UPDATE	DO
SET		DO.[HealthCarePlanYearElectionAmount]	= PC.[GoalAmount],
		DO.[HealthCareCoverageEffectiveDate] 	= CASE WHEN Cast(PC.[CoverageBeginDate] as Datetime) > Cast(PROD.[ProductPlanStartDate] as datetime)
													THEN PC.[CoverageBeginDate]
													ELSE PROD.[ProductPlanStartDate]
												  END,	
		DO.[HealthCareCoverageEndDate] 			= PC.[CoverageEndDate],
		DO.[HealthCareEligibilityEndDate] 		= PC.[CoverageEndDate]
FROM 	DataOutSPLWorldGroupC10WageWorksFSA DO	
		INNER JOIN Persons50 AS P				ON	DO.[mapJobsID]				=	P.[mapJobsID]
												AND DO.[PersonsID]				=	P.[PersonsID]
		INNER JOIN PersonCoverage50 AS PC		ON 	PC.[mapJobsID] 				= 	P.[mapJobsID]
												AND	PC.[EmployersID] 			= 	P.[EmployersID]
												AND	PC.[PersonsID] 				= 	P.[PersonsID]
		INNER JOIN camProducts AS PROD			ON 	PROD.[EmployersID] 			= 	PC.[EmployersID]
												AND	PROD.[ProductsID] 			= 	PC.[ProductsID]
												AND	PROD.[EmployerKey]			=	'19'
		INNER JOIN camOptions AS OPT			ON 	OPT.[EmployersID] 			= 	PC.[EmployersID]
												AND	OPT.[ProductsID]			= 	PC.[ProductsID]
												AND OPT.[OptionsID] 			= 	PC.[OptionsID]
												AND	OPT.[EmployerKey]			=	'1'
WHERE	DO.[mapJobsID] = @intJobsID
												

/*************************************************************************
	Dependent Care FSA Mapping - Product #20
*************************************************************************/
UPDATE	DO
SET		DO.[DependentCarePlanYearElectionAmount]	= PC.[GoalAmount],
		DO.[DependentCareCoverageEffectiveDate] 	= CASE WHEN Cast(PC.[CoverageBeginDate] as Datetime) > Cast(PROD.[ProductPlanStartDate] as datetime)
														THEN PC.[CoverageBeginDate]
														ELSE PROD.[ProductPlanStartDate]
												  	  END,	
		DO.[HealthCareCoverageEndDate] 				= PC.[CoverageEndDate],
		DO.[DependentCareEligibilityEndDate] 		= PC.[CoverageEndDate]
FROM 	DataOutSPLWorldGroupC10WageWorksFSA DO	
		INNER JOIN Persons50 AS P				ON	DO.[mapJobsID]				=	P.[mapJobsID]
												AND DO.[PersonsID]				=	P.[PersonsID]
		INNER JOIN PersonCoverage50 AS PC		ON 	PC.[mapJobsID] 				= 	P.[mapJobsID]
												AND	PC.[EmployersID] 			= 	P.[EmployersID]
												AND	PC.[PersonsID] 				= 	P.[PersonsID]
		INNER JOIN camProducts AS PROD			ON 	PROD.[EmployersID] 			= 	PC.[EmployersID]
												AND	PROD.[ProductsID] 			= 	PC.[ProductsID]
												AND	PROD.[EmployerKey]			=	'20'
		INNER JOIN camOptions AS OPT			ON 	OPT.[EmployersID] 			= 	PC.[EmployersID]
												AND	OPT.[ProductsID]			= 	PC.[ProductsID]
												AND OPT.[OptionsID] 			= 	PC.[OptionsID]
												AND	OPT.[EmployerKey]			=	'1'
WHERE	DO.[mapJobsID] = @intJobsID	


/*************************************************************************
	Zip Code Extension
*************************************************************************/
UPDATE	DO
SET		DO.[ZipCodeExtension] = RIGHT(P.[Zip],4)
FROM 	DataOutSPLWorldGroupC10WageWorksFSA DO	
		INNER JOIN Persons50 AS P				ON	DO.[mapJobsID]				=	P.[mapJobsID]
												AND DO.[PersonsID]				=	P.[PersonsID]
WHERE	DO.[mapJobsID] = @intJobsID
AND		LEN(P.[ZIP]) > 5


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

exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutSPLWorldGroupC10WageWorksFSA', 'BirthDate',	101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutSPLWorldGroupC10WageWorksFSA', 'EmploymentHireDate',	101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutSPLWorldGroupC10WageWorksFSA', 'EmploymentTerminationDate',	101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutSPLWorldGroupC10WageWorksFSA', 'HealthCareCoverageEffectiveDate',	101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutSPLWorldGroupC10WageWorksFSA', 'HealthCareCoverageEndDate',	101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutSPLWorldGroupC10WageWorksFSA', 'DependentCareCoverageEffectiveDate',	101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutSPLWorldGroupC10WageWorksFSA', 'DependentCareCoverageEndDate',	101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutSPLWorldGroupC10WageWorksFSA', 'HealthCareEligibilityEndDate',	101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutSPLWorldGroupC10WageWorksFSA', 'DependentCareEligibilityEndDate',	101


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


		/**********************************************************************************************	
		--		Set Coverage End Date for termed records
		**********************************************************************************************/
		SET @varLogMsg = 'Set Coverage End Date for termed records'
		
		DECLARE	@varValue	varchar(255)
		SET		@varValue = CAST(GETDATE() as varchar)
		
		-- Product 19 --
		EXEC sp_TC_StampTermDate	@intEmployersID 		= @intEmployersID, 
									@intJobsID 				= @intJobsID,
									@varTableName			= 'DataOutSPLWorldGroupC10WageWorksFSA',
									@varActionFlag			= 'T',
									@varDOFieldName			= 'HealthCareCoverageEndDate',
									@intCoverageDate		= 1,
									@varCampusVersionTable	= '50',
									@varDateMinus1Day		= 'CoverageBeginDate',
									@varProductEmployerKey	= '19',
									@varDateForNulls		= @varValue,
									@intConvertDateFormat	= 101
									
		EXEC sp_TC_StampTermDate	@intEmployersID 		= @intEmployersID, 
									@intJobsID 				= @intJobsID,
									@varTableName			= 'DataOutSPLWorldGroupC10WageWorksFSA',
									@varActionFlag			= 'T',
									@varDOFieldName			= 'HealthCareEligibilityEndDate',
									@intCoverageDate		= 1,
									@varCampusVersionTable	= '50',
									@varDateMinus1Day		= 'CoverageBeginDate',
									@varProductEmployerKey	= '19',
									@varDateForNulls		= @varValue,
									@intConvertDateFormat	= 101
									
		-- Product 20
		EXEC sp_TC_StampTermDate	@intEmployersID 		= @intEmployersID, 
									@intJobsID 				= @intJobsID,
									@varTableName			= 'DataOutSPLWorldGroupC10WageWorksFSA',
									@varActionFlag			= 'T',
									@varDOFieldName			= 'DependentCareCoverageEndDate',
									@intCoverageDate		= 1,
									@varCampusVersionTable	= '50',
									@varDateMinus1Day		= 'CoverageBeginDate',
									@varProductEmployerKey	= '20',
									@varDateForNulls		= @varValue,
									@intConvertDateFormat	= 101

		EXEC sp_TC_StampTermDate	@intEmployersID 		= @intEmployersID, 
									@intJobsID 				= @intJobsID,
									@varTableName			= 'DataOutSPLWorldGroupC10WageWorksFSA',
									@varActionFlag			= 'T',
									@varDOFieldName			= 'DependentCareEligibilityEndDate',
									@intCoverageDate		= 1,
									@varCampusVersionTable	= '50',
									@varDateMinus1Day		= 'CoverageBeginDate',
									@varProductEmployerKey	= '20',
									@varDateForNulls		= @varValue,
									@intConvertDateFormat	= 101
		IF @@ERROR != 0 
			BEGIN
				SET @intError = 10
				GOTO ERRORHANDLER
			END


		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1


		/**********************************************************************************************	
				Update Demographic Information from Campus for Records added back
				from the Archive data table.
		**********************************************************************************************/
		UPDATE	DO
		SET		[EmployeeID] 			= 	P.[EmployerKey],
				[SocialSecurityNumber] 	= 	P.[SSN],
				[LastName]				=	P.[LastName],
				[FirstName]				=	P.[FirstName],
				[MiddleInitial]			=	P.[MiddleName],
				[StreetAddress1]		=	P.[Address],
				[StreetAddress2]		=	P.[Address2],
				[City]					=	P.[City],			
				[State]					=	P.[State],
				[ZipCode]				=	P.[Zip],
				[BirthDate]				=	P.[DateOfBirth],
				[EmailAddress]			=	P.[Email],
				[LocationOfficeCode]	=	EL.[EmployerKey],
				[EmploymentHireDate]	=	P.[HireDate],
				[EmploymentTerminationDate]	=	P.[TerminationDate],
				[WorkPhone]				=	P.[WorkPhone]
		FROM	DataOutSPLWorldGroupC10WageWorksFSA AS DO
				INNER JOIN Persons50 AS P				ON 	P.[mapJobsID] 				= 	DO.[mapJobsID]
														AND	P.[PersonsID] 				= 	DO.[PersonsID]
				INNER JOIN camEmployersLocation AS EL	ON 	EL.[EmployersID] 			= 	P.[EmployersID]
														AND	EL.[EmployersLocationID] 	= 	P.[EmployersLocationID]
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		ISNULL(DO.[ActionFlag], '') = 'T'
		
		
		/**********************************************************************************************	
				Do not send term
		**********************************************************************************************/
			
		/*
		EXEC sp_br_DoNotSendTerm	@intJobsID,
									@vcTableName	= 'DataOUTxxx',
									@vcColumnName	= 'Fieldxxx',
									@intTimeOrDays	= 0
		*/
		/**********************************************************************************************	
					Send Terms Once
		**********************************************************************************************/
		SET @varLogMsg = 'Track Changes Logic'

		UPDATE	DO
		SET		[ErrorFlag] = 1
		FROM	DataOutSPLWorldGroupC10WageWorksFSA DO
				INNER JOIN ArchiveDataOutSPLWorldGroupC10WageWorksFSA ADO 	ON	DO.[mapJobsID] 		=	ADO.[mapJobsID]
																			AND	DO.[PersonsID]		=	ADO.[PersonsID]
																			AND	ISNULL(DO.[EmploymentTerminationDate],'') 		= ISNULL(ADO.[EmploymentTerminationDate],'') 
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		DO.[ErrorFlag] IS NULL
		AND		DO.[EmploymentTerminationDate] IS NOT NULL


		UPDATE	DO
		SET		[ErrorFlag] = 1
		FROM	DataOutSPLWorldGroupC10WageWorksFSA DO
				INNER JOIN ArchiveDataOutSPLWorldGroupC10WageWorksFSA ADO 	ON	DO.[mapJobsID] 		=	ADO.[mapJobsID]
																			AND	DO.[PersonsID]		=	ADO.[PersonsID]
																			AND	ISNULL(DO.[HealthCareCoverageEndDate],'') 		= ISNULL(ADO.[HealthCareCoverageEndDate],'') 
																			AND	ISNULL(DO.[DependentCareCoverageEndDate],'') 	= ISNULL(ADO.[DependentCareCoverageEndDate],'') 
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		DO.[ErrorFlag] IS NULL
		AND		DO.[HealthCareCoverageEndDate] IS NOT NULL
		AND		DO.[DependentCareCoverageEndDate] IS NOT NULL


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
/*
SET @varLogMsg = 'HEADER / TRAILER'	



IF @@ERROR != 0 
			BEGIN
				SET		@intError = 10
				GOTO 	ERRORHANDLER
		END
	

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg

*/


SET @varLogMsg = 'Set up mapFileCreator.FileName'

DECLARE @varPlanYearStartDate as varchar(25)

-- SET @varPlanYearStartDate = '20060101'
select 	@varPlanYearStartDate = Convert(varchar, [ProductPlanStartDate], 112)
from 	camProducts 
where 	employerKey = '19'


--	UPDATE FILENAME
UPDATE 	mapFileCreator
SET 	[FileName] = @varPlanYearStartDate + '.' + CONVERT(varchar, GetDate(), 112)
WHERE 	[mapJobsID] = @intJobsID

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1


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
