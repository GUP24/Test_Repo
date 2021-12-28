CREATE PROCEDURE stage.sp_JobLogic_ICW_C08_ASHP
	(  
		@intEmployersID  	as int,   
		@intJobsID    		as int,  
		@intLogLoadID  		as int,  
		@intTestMode  		as int,  
		@intAuditMode  		as int,  
		@intTrackChanges  	as int  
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

Authors	:	Thuy Bui		06/30/2006

History:	

Notes:		

Sample:

DECLARE	@intEmployersID		int
DECLARE	@intJobsID			int
DECLARE	@intLogLoadID		int
DECLARE	@intTestMode		int
DECLARE	@intAuditMode		int
DECLARE	@intTrackChanges	int

SET 	@intEmployersID		= 25
SET		@intJobsID 			= 316
SET		@intLogLoadID 		= -1
SET		@intTestMode 		= 1
SET		@intAuditMode		= 0
SET		@intTrackChanges	= 0

EXEC 	[dbo].[sp_JobLogic_ICW_C08_ASHP]	@intEmployersID, 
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

	SET 	@intEmployersID		= 25
	SET		@intJobsID 			= 316
	SET		@intLogLoadID 		= -1
	SET		@intTestMode 		= 1
	SET		@intAuditMode		= 0
	SET		@intTrackChanges	= 0
*/

SET NOCOUNT ON

SET @varStoredProc = 'sp_JobLogic_ICW_C08_ASHP'

/*************************************************************************
CLIENT SPECIFIC TABLES
Move the information to the CLIENT SPECIFIC TABLES
*************************************************************************/
SET @varLogMsg = 'sp_DATAOUT_ICW_C08_ASHP'

exec sp_DATAOUT_ICW_C08_ASHP		@intEmployersID, 
									@intJobsID,
									@intLogLoadID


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

exec sp_br_SSN_To_AllNumeric	@intEmployersID, @intJobsID, 'DataOutICWC08ASHPSubscriber', 'EmployeeSSN'

EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutICWC08ASHPSubscriber', 'DateOfBirth', 		112
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutICWC08ASHPSubscriber', 'EffectiveDate', 	112
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutICWC08ASHPSubscriber', 'TermDate', 		112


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
		
		UPDATE	DO
		SET		[TermDate] = DATEADD(day, -1, PC.[CoverageBeginDate])
		FROM	DataOutICWC08ASHPSubscriber DO
				INNER JOIN Persons45 P 			ON DO.[MapperID] = P.[MapperID]
				INNER JOIN PersonCoverage45 PC 	ON P.[PersonsID] = PC.[PersonsID]
				INNER JOIN camProducts PROD 	ON PC.[ProductsID] = PROD.[ProductsID]
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		DO.[ActionFlag] = 'T'
		AND		DO.[RecordType] = 'E'
		AND		PROD.[EmployerKey] = '1'


		UPDATE	DO
		SET		[TermDate] = DATEADD(day, -1, DC.[CoverageBeginDate])
		FROM	DataOutICWC08ASHPSubscriber DO
				INNER JOIN Dependents45 D 			ON 	DO.[MapperID] 			= D.[MapperID]
				INNER JOIN Persons45 P 				ON 	D.[PersonsID] 			= P.[PersonsID]
				INNER JOIN PersonCoverage45 PC 		ON 	P.[PersonsID] 			= PC.[PersonsID]
				INNER JOIN DependentCoverage45 DC 	ON 	D.[DependentsID] 		= DC.[DependentsID]
													AND PC.[PersonsCoverageID] 	= DC.[PersonsCoverageID]
				INNER JOIN camProducts PROD 		ON 	PC.[ProductsID] 		= PROD.[ProductsID]
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		DO.[ActionFlag] = 'T'
		AND		DO.[RecordType] = 'D'
		AND		PROD.[EmployerKey] = '1'


		/*
			Update anyone that is still NULL to the NULL Param passed in
		*/
		UPDATE	DO
		SET		[TermDate] = @varValue
		FROM	DataOutICWC08ASHPSubscriber AS DO
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		DO.[ActionFlag] = 'T'
		AND		DO.[TermDate] IS NULL


		exec sp_br_ChangeDateFormat	@intEmployersID, 
									@intJobsID, 
									'DataOutICWC08ASHPSubscriber', 
									'TermDate', 
									112


		/**********************************************************************************************	
				Do not send term
		**********************************************************************************************/
		SET @varLogMsg = 'Do not send term'

		UPDATE	DO
		SET		[ErrorFlag] = 1
		FROM	DataOutICWC08ASHPSubscriber AS DO
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		DATEDIFF(d, CAST(DO.[TermDate] AS datetime), GETDATE()) > 60
		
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


/**********************************************************************************************	
		ICW-C08-ASHP:Old addresses sent on terminations
**********************************************************************************************/
--	Employee
UPDATE	DO
SET		[EmployeeSSN]	=	P.[SSN],
		[LastName]		=	P.[LastName],
		[FirstName]		=	P.[FirstName],
		[DateOfBirth]	=	P.[DateOfBirth],
		[Gender]		=	P.[eeGenderID],
		[Address]		=	P.[Address],
		[Address2]		=	P.[Address2],
		[City]			=	P.[City],
		[State]			=	P.[State],
		[Zip]			=	P.[Zip]
FROM 	DataOutICWC08ASHPSubscriber AS DO
		INNER JOIN Persons45 AS P				ON 	P.[mapJobsID] 				= 	DO.[mapJobsID]
												AND	P.[MapperID]				=	DO.[MapperID]
		INNER JOIN camEmployersLocation AS CEL	ON 	CEL.[EmployersID]			=	P.[EmployersID]
												AND	CEL.EmployersLocationID 	= 	P.EmployersLocationID
												AND CEL.[LocationFlag] 			= 	0
		INNER JOIN PersonCoverage45 AS PC		ON	PC.[mapJobsID] 				= 	P.[mapJobsID]
												AND	PC.[EmployersID]			=	P.[EmployersID]
												AND	PC.PersonsID 				= 	P.PersonsID
		INNER JOIN camProducts AS PROD			ON 	PROD.[EmployersID]			=	PC.[EmployersID]
												AND	PROD.ProductsID 			= 	PC.ProductsID
												AND	(CAST(PROD.EmployerKey AS int) = 1)								-- 1	==	Medical/Vision
		INNER JOIN camOptions AS OPT			ON 	OPT.[EmployersID]			=	PC.[EmployersID]
												AND	OPT.ProductsID 				= 	PC.ProductsID
												AND OPT.OptionsID 				= 	PC.OptionsID
												AND	(CAST(OPT.EmployerKey AS int) = 6)						-- 6	==	Blue Cross POS/Vision/ASHP
WHERE 	DO.[mapJobsID] = @intJobsID
AND		DO.[DependentsMapperID] IS NULL
AND		ISNULL(DO.[ActionFlag], '') LIKE 'T%'


--	Dependent
UPDATE	DO
SET		[EmployeeSSN]	=	P.[SSN],
		[LastName]		=	D.[LastName],
		[FirstName]		=	D.[FirstName],
		[DateOfBirth]	=	D.[DateOfBirth],
		[Gender]		=	D.[eeGenderID],
		[Address]		=	
			CASE
				WHEN D.[SameAddressAsPerson] = 1 THEN P.[Address]
				ELSE D.[Address]
			END,
		[Address2]		=	
			CASE
				WHEN D.[SameAddressAsPerson] = 1 THEN P.[Address2]
				ELSE D.[Address2]
			END,
		[City]			=	
			CASE
				WHEN D.[SameAddressAsPerson] = 1 THEN P.[City]
				ELSE D.[City]
			END,
		[State]			=	
			CASE
				WHEN D.[SameAddressAsPerson] = 1 THEN P.[State]
				ELSE D.[State]
			END,
		[Zip]			=	
			CASE
				WHEN D.[SameAddressAsPerson] = 1 THEN P.[Zip]
				ELSE D.[Zip]
			END
FROM 	DataOutICWC08ASHPSubscriber AS DO
		INNER JOIN Persons45 AS P				ON 	P.[mapJobsID] 				= 	DO.[mapJobsID]
												AND	P.[MapperID]				=	DO.[MapperID]
		INNER JOIN camEmployersLocation AS CEL	ON 	CEL.[EmployersID]			=	P.[EmployersID]
												AND	CEL.EmployersLocationID 	= 	P.EmployersLocationID
												AND CEL.[LocationFlag] 			= 	0
		INNER JOIN PersonCoverage45 AS PC		ON	PC.[mapJobsID] 				= 	P.[mapJobsID]
												AND	PC.[EmployersID]			=	P.[EmployersID]
												AND	PC.PersonsID 				= 	P.PersonsID
		INNER JOIN camProducts AS PROD			ON 	PROD.[EmployersID]			=	PC.[EmployersID]
												AND	PROD.ProductsID 			= 	PC.ProductsID
												AND	(CAST(PROD.EmployerKey AS int) = 1)								-- 1	==	Medical/Vision
		INNER JOIN camOptions AS OPT			ON 	OPT.[EmployersID]			=	PC.[EmployersID]
												AND	OPT.ProductsID 				= 	PC.ProductsID
												AND OPT.OptionsID 				= 	PC.OptionsID
												AND	(CAST(OPT.EmployerKey AS int) = 6)						-- 6	==	Blue Cross POS/Vision/ASHP
		INNER JOIN Dependents45 AS D 			ON 	D.[mapJobsID] 				= 	P.[mapJobsID]
												AND	D.PersonsID 				= 	P.PersonsID
		INNER JOIN DependentCoverage45 AS DC 	ON 	DC.[mapJobsID] 				= 	D.[mapJobsID]
												AND	DC.DependentsID 			= 	D.DependentsID
												AND DC.PersonsCoverageID 		= 	PC.PersonsCoverageID
WHERE 	DO.[mapJobsID] = @intJobsID
AND		DO.[DependentsMapperID] IS NULL
AND		ISNULL(DO.[ActionFlag], '') LIKE 'T%'


/*************************************************************************
CONVERSION
*************************************************************************/
EXEC sp_Conversion_ForJobTables	@intEmployersID, 
								@intJobsID


EXEC sp_br_SSN_To_AllNumeric	@intEmployersID, @intJobsID, 'DataOutICWC08ASHPSubscriber', 'EmployeeSSN'

EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutICWC08ASHPSubscriber', 'DateOfBirth', 		112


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
