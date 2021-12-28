CREATE PROCEDURE [STAGE].[sp_JobLogic_Euro_C07_AAAA_Benefits]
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
Purpose :	This Proc will run Job specific logic for the Proprietary data feed from
			Euro to AAAA Benefits 

Inputs  :   EmployersID
			JobID
			LoadLogID
			TestMode
			AuditMode
			TrackChanges
		
Returns :   None

Authors	:	Thuy Bui			06/27/2006

History:	Richard W Collins	07/27/2006	TD #1534 (BAEDI), ITG #39198
											Added mapping for Products 6,7 in EnrollinLTD field.
											
			Thuy Bui			10/23/2006	TD #1768, Euro-C07-AAAA: Some terms not showing up
											"Euro-C07-AAAA LTD: Old addresses sent on terminations", mapping for Location
											is incorrect. It s/b cOrg.EmployerKey not Org5.EmployerKey
			
			Anthony Bowman		02/12/2009	TD #3402 - Additional mappings for ElectedLTD		
			
			Richard W Collins	06/01/2009 	TD #3476 - 	Added Terms sent once logic to fix changes 
														for setting TerminationDate to null for TD #3402
														
			Anthony Bowman		06/04/2009	TD #3476 - Always set LocationChangeDate = Org5.DataChangeDate or Archive LocationChangeDate
			
			Bobby Viall			08/21/2009	TD #3559 - Adjusted Terms logic that was altered in TD #3476
			
											
Notes:		

Sample:

DECLARE	@intEmployersID		int
DECLARE	@intJobsID			int
DECLARE	@intLogLoadID		int
DECLARE	@intTestMode		int
DECLARE	@intAuditMode		int
DECLARE	@intTrackChanges	int

SET 	@intEmployersID		= 45
SET		@intJobsID 			= 810
SET		@intLogLoadID 		= -1
SET		@intTestMode 		= 1
SET		@intAuditMode		= 0
SET		@intTrackChanges	= 0


EXEC 	[dbo].[sp_JobLogic_Euro_C07_AAAA_Benefits]	@intEmployersID, 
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
DECLARE	@varTableName		varchar(255)

/*
	DECLARE	@intEmployersID		int
	DECLARE	@intJobsID			int
	DECLARE	@intLogLoadID		int
	DECLARE	@intTestMode		int
	DECLARE	@intAuditMode		int
	DECLARE	@intTrackChanges	int

	SET 	@intEmployersID		= 45
	SET		@intJobsID 			= 810
	SET		@intLogLoadID 		= -1
	SET		@intTestMode 		= 1
	SET		@intAuditMode		= 0
	SET		@intTrackChanges	= 0
*/

SET NOCOUNT ON

SET @varStoredProc = 'sp_JobLogic_Euro_C07_AAAA_Benefits'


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

-- SalaryEffectiveDate
UPDATE	DO
SET		[SalaryEffectiveDate] = DO.[SalaryDataChangeDate]
FROM	DataOutEuroOxfordHealthPlansAAAA AS DO
		LEFT JOIN ArchiveDataOutEuroOxfordHealthPlansAAAA AS ADO
			ON 	ADO.[mapJobsID]  				= DO.[mapJobsID] 
			AND	ADO.[MapperID] 					= DO.[MapperID]
			AND	ISNULL(ADO.[AnnualSalary], 0) 	!= ISNULL(DO.[AnnualSalary], 0)
WHERE	DO.[mapJobsID] = @intJobsID


-- AddressEffectiveDate
UPDATE	DO
SET		[AddressEffectiveDate] = DO.[AddressChangeDate]
FROM	DataOutEuroOxfordHealthPlansAAAA AS DO
		LEFT JOIN ArchiveDataOutEuroOxfordHealthPlansAAAA AS ADO
			ON 	ADO.[mapJobsID]  	= DO.[mapJobsID] 
			AND	ADO.[MapperID] 		= DO.[MapperID]
			AND	(
					ISNULL(ADO.[Address1], '') 	!= ISNULL(DO.[Address1], '') OR
					ISNULL(ADO.[Address2], '') 	!= ISNULL(DO.[Address2], '') OR
					ISNULL(ADO.[City], '') 		!= ISNULL(DO.[City], '') OR
					ISNULL(ADO.[State], '') 	!= ISNULL(DO.[State], '') 
				)
WHERE	DO.[mapJobsID] = @intJobsID


-- LocationChangeDate

-- TD #3476 - TAB:  Always set LocationChangeDate = Org5.DataChangeDate 
UPDATE	DO
SET		[LocationChangeDate] = Org5.[DataChangeDate]
FROM	DataOutEuroOxfordHealthPlansAAAA AS DO
		INNER JOIN ArchiveDataOutEuroOxfordHealthPlansAAAA AS ADO
			ON 	ADO.[mapJobsID]  			= 	DO.[mapJobsID] 
			AND	ADO.[MapperID] 				= 	DO.[MapperID]
			AND	ISNULL(ADO.[Location], '') 	!= 	ISNULL(DO.[Location], '')
		INNER JOIN PersonOrgValue50 AS Org5		
			ON	Org5.[mapJobsID]			=	DO.[mapJobsID]
			AND	Org5.[PersonsID]			=	DO.[PersonsID]
WHERE	DO.[mapJobsID] = @intJobsID


UPDATE	DO
SET		[LocationChangeDate] = ADO.[LocationChangeDate]
FROM	DataOutEuroOxfordHealthPlansAAAA AS DO
		INNER JOIN ArchiveDataOutEuroOxfordHealthPlansAAAA AS ADO
			ON 	ADO.[mapJobsID]  			= 	DO.[mapJobsID] 
			AND	ADO.[MapperID] 				= 	DO.[MapperID]
			AND	ISNULL(ADO.[Location], '') 	= 	ISNULL(DO.[Location], '')
WHERE	DO.[mapJobsID] = @intJobsID

-- TD #1534
-- ElectedLTD
UPDATE	DO
SET		[ElectedLTD] = 'Y'
FROM	DataOutEuroOxfordHealthPlansAAAA AS DO
		INNER JOIN Persons50 AS P 
			ON	P.[mapJobsID] = DO.[mapJobsID]
			AND	P.[PersonsID] = DO.[PersonsID]
		INNER JOIN camEmployersLocation AS EL
			ON 	EL.[EmployersLocationID] = P.[EmployersLocationID]
		INNER JOIN PersonCoverage50 AS PC
			ON 	PC.[PersonsID] = P.[PersonsID]
		INNER JOIN camProducts AS PROD
			ON 	PROD.[ProductsID] = PC.[ProductsID]
		INNER JOIN camOptions AS OPT
			ON 	OPT.[ProductsID] = PC.[ProductsID]
			AND OPT.[OptionsID] = PC.[OptionsID]
WHERE	DO.[mapJobsID] = @intJobsID
AND		PROD.[EmployerKey] = '6'
AND		OPT.[EmployerKey] in ('1', '2', '3')


-- ElectedLTD
UPDATE	DO
SET		[ElectedLTD] = 'Y'
FROM	DataOutEuroOxfordHealthPlansAAAA AS DO
		INNER JOIN Persons50 AS P 
			ON	P.[mapJobsID] = DO.[mapJobsID]
			AND	P.[PersonsID] = DO.[PersonsID]
		INNER JOIN camEmployersLocation AS EL
			ON 	EL.[EmployersLocationID] = P.[EmployersLocationID]
		INNER JOIN PersonCoverage50 AS PC
			ON 	PC.[PersonsID] = P.[PersonsID]
		INNER JOIN camProducts AS PROD
			ON 	PROD.[ProductsID] = PC.[ProductsID]
		INNER JOIN camOptions AS OPT
			ON 	OPT.[ProductsID] = PC.[ProductsID]
			AND OPT.[OptionsID] = PC.[OptionsID]
WHERE	DO.[mapJobsID] = @intJobsID
AND		PROD.[EmployerKey] = '7'
AND		OPT.[EmployerKey] = '1'


SET	@varTableName = 'DataOutEuroOxfordHealthPlansAAAA'

exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @varTableName, 'DateOfBirth', 			101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @varTableName, 'EligibilityDate', 		101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @varTableName, 'HireDate', 			101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @varTableName, 'SalaryEffectiveDate', 	101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @varTableName, 'AddressEffectiveDate', 101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @varTableName, 'TerminationDate', 		101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @varTableName, 'LocationChangeDate', 	101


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
				Set Coverage End Date for termed records
		**********************************************************************************************/
		DECLARE	@varValue	varchar(255)
		SET		@varValue = CAST(GETDATE() as varchar)
		
		EXEC dbo.sp_TC_StampTermDate	@intEmployersID 		= @intEmployersID, 
										@intJobsID 				= @intJobsID,
										@varTableName			= @varTableName,
										@varActionFlag			= 'T',
										@varDOFieldName			= 'TerminationDate',
										@intCoverageDate		= 1,
										@varCampusVersionTable	= '50',
										@varDateMinus1Day		= 'CoverageBeginDate',
										@varProductEmployerKey	= '6',
										@varDateForNulls		= @varValue,
										@intConvertDateFormat	= 101
										
										
		EXEC dbo.sp_TC_StampTermDate	@intEmployersID 		= @intEmployersID, 
										@intJobsID 				= @intJobsID,
										@varTableName			= @varTableName,
										@varActionFlag			= 'T',
										@varDOFieldName			= 'TerminationDate',
										@intCoverageDate		= 1,
										@varCampusVersionTable	= '50',
										@varDateMinus1Day		= 'CoverageBeginDate',
										@varProductEmployerKey	= '7',
										@varDateForNulls		= @varValue,
										@intConvertDateFormat	= 101								


		/**********************************************************************************************	
				Do not send term
		**********************************************************************************************/
		SET @varLogMsg = 'Track Changes Logic'


/*		
		TD #3476 (removed logic and replaced with custom term logic below)
		EXEC	dbo.sp_br_DoNotSendTerm	@intJobsID 		= @intJobsID,
										@vcTableName	= 'DataOutEuroOxfordHealthPlansAAAA',
										@vcColumnName	= 'TerminationDate',
										@intTimeOrDays	= 1
*/								
		-- TD #3476
		-- Added to handle scenario where termination date is set to NULL when 
		-- ElectedLTD  -- TD #3402 (Set ElectedLTD to 'N' and TerminationDate to null)
		-- for people that opt out of coverage and are still active
		-- and we archive a null term record then try to do change analysis
		
		-- TD #3559
		-- changed	"ADO.[TerminationDate] IS NULL		AND DO.[TerminationDate] IS NOT NULL"
		-- to		"ADO.[TerminationDate] IS NOT NULL	AND DO.[TerminationDate] IS NULL"
		
		UPDATE	DO
		SET		[ErrorFlag] = 98
		FROM	DataOutEuroOxfordHealthPlansAAAA AS DO
				INNER JOIN ArchiveDataOutEuroOxfordHealthPlansAAAA AS ADO
					ON 	ADO.[mapJobsID] 	= 	DO.[mapJobsID]
					AND	ADO.[MapperID] 		= 	DO.[MapperID]
					AND	ISNULL(ADO.[ProductBAFFCode], '') 		= 	ISNULL(DO.[ProductBAFFCode], '')
					AND	(
							(
								ISNULL(ADO.[TerminationDate], '') 	= 	ISNULL(DO.[TerminationDate], '')
							)
							OR 
							(
								ADO.[TerminationDate] IS NOT NULL AND DO.[TerminationDate] IS NULL
							)
						)
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		DO.[ErrorFlag] IS NULL
		AND		DO.[TerminationDate] IS NOT NULL								
		
		IF @@ERROR != 0 
			BEGIN
				SET		@intError = 10
				GOTO 	ERRORHANDLER
			END
		
		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1


		/**********************************************************************************************	
				Euro-C07-AAAA LTD: Old addresses sent on terminations
		**********************************************************************************************/
		UPDATE	DO
		SET		[AddressChangeDate]		=	P.[AddressChangeDate],
				[FirstName]				=	P.[FirstName],
				[MiddleInitial]			=	P.[MiddleName],
				[LastName]				=	P.[LastName],
				[DateOfBirth]			=	P.[DateOfBirth],
				[Title]					=	P.[eeSalutationID],
				[SocialSecurityNumber]	=	P.[SSN],
				[HireDate]				=	P.[HireDate],
				[AnnualSalary]			=	Sal.[Salary1Value],
				[Sex]					=	P.[eeGenderID],
				[Address1]				=	P.[Address],
				[Address2]				=	P.[Address2],
				[City]					=	P.[City],
				[State]					=	P.[State],
				[Location]				=	cOrg.[EmployerKey],
				[LocationChangeDate]	=	P.[LocationChangeDate]
		FROM	DataOutEuroOxfordHealthPlansAAAA AS DO
				INNER JOIN Persons50 AS P				ON	P.[mapJobsID]		=	DO.[mapJobsID]
														AND	P.[MapperID]		=	DO.[MapperID]
				LEFT JOIN PersonSalaryValue50 AS Sal	ON	Sal.[mapJobsID]		=	P.[mapJobsID]
														AND	Sal.[EmployersID]	=	P.[EmployersID]
														AND	Sal.[PersonsID]		=	P.[PersonsID]
				LEFT JOIN PersonOrgValue50 AS Org5		ON	Org5.[mapJobsID]	=	P.[mapJobsID]
														AND	Org5.[EmployersID]	=	P.[EmployersID]
														AND	Org5.[PersonsID]	=	P.[PersonsID]
				INNER JOIN camOrgFieldsValues31 AS cOrg	ON	cOrg.[EmployersID]	=	Org5.[EmployersID]
														AND	cOrg.[OrgFieldID]	=	Org5.[OrgField5ID]
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		ISNULL(DO.[ActionFlag], '') LIKE 'T%'
		
		
		
		/***************************************************************
			ElectedLTD  -- TD #3402
			Set ElectedLTD to 'N' and TerminationDate to null
			for people that opt out of coverage and are still active
		****************************************************************/
		/*	-- moved to business rule to prevent null term date from being archived
		
		UPDATE	DO
		SET		[ElectedLTD] = 'N',
				[TerminationDate] = null
		FROM	DataOutEuroOxfordHealthPlansAAAA AS DO
				INNER JOIN Persons50 AS P 
					ON	P.[mapJobsID] = DO.[mapJobsID]
					AND	P.[PersonsID] = DO.[PersonsID]
				INNER JOIN camEmployersLocation AS EL
					ON 	EL.[EmployersLocationID] = P.[EmployersLocationID]
				INNER JOIN PersonCoverage50 AS PC
					ON 	PC.[PersonsID] = P.[PersonsID]
				INNER JOIN camProducts AS PROD
					ON 	PROD.[ProductsID] = PC.[ProductsID]
				INNER JOIN camOptions AS OPT
					ON 	OPT.[ProductsID] = PC.[ProductsID]
					AND OPT.[OptionsID] = PC.[OptionsID]
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		PROD.[EmployerKey] IN('6','7')
		AND		OPT.[OptOutFlag] = '1'
		AND		P.[TerminationDate] is null
		*/
		
		/*************************************************************************
		CONVERSION
		*************************************************************************/
		EXEC sp_Conversion_ForJobTables	@intEmployersID, 
										@intJobsID


		exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @varTableName, 'DateOfBirth', 			101
		exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @varTableName, 'HireDate', 			101
		exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @varTableName, 'SalaryEffectiveDate', 	101
		exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @varTableName, 'AddressEffectiveDate', 101
		exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @varTableName, 'LocationChangeDate', 	101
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