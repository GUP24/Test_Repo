CREATE PROCEDURE stage.sp_TrackChanges_ICW_C08_ASHP
								(	
									@intEmployersID		as int,
									@intJobsID 			as int,
									@intTestMode 		as int,
									@intFileLoadLogID	as int
								)

AS


/******************************************************************
Purpose :	This Proc will Track the Changes for Euro C04 FSA Mediplan file


Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Thuy Bui				12/19/2003

History:	Thuy Bui				12/19/2003	Created

			Thuy Bui				12/16/2005	TD #786, ICW-C08-ASHP:Old addresses sent on terminations

Notes:		

Sample:

exec 	sp_TrackChanges_ICW_C08_ASHP	25, 316, 1, -1
*******************************************************************/

DECLARE	@intError			int
DECLARE	@varMessage			varchar(255)
DECLARE	@varSPName			varchar(50)

DECLARE @intBaseTranCount	int
DECLARE	@intRecordID 		int

DECLARE	@varTableName		varchar(255)

/*
	DECLARE @intEmployersID 	int
	DECLARE @intJobsID			int
	DECLARE	@intTestMode		int
	DECLARE	@intFileLoadLogID	int

	SET @intEmployersID 		= 25
	SET @intJobsID 				= 316
	SET	@intTestMode			= 1
	SET	@intFileLoadLogID		= -1
*/

--Get the base TranCount
SET	@intBaseTranCount = @@TRANCOUNT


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
		SET @intError = 1
		GOTO ERRORHANDLER
	END
	

/**********************************************************************************************	
		Set Coverage End Date for termed records
**********************************************************************************************/
DECLARE	@varValue	varchar(255)
SET		@varValue = CAST(GETDATE() as varchar)

SET	@varTableName = 'DataOutICWC08ASHPSubscriber'

/*
EXEC dbo.sp_TC_StampTermDate	@intEmployersID 		= @intEmployersID, 
								@intJobsID 				= @intJobsID,
								@varTableName			= @varTableName,
								@varActionFlag			= 'T',
								@varDOFieldName			= 'TermDate',
								@intCoverageDate		= 1,
								@varCampusVersionTable	= '50',
								@varDateMinus1Day		= 'CoverageBeginDate',
								@varProductEmployerKey	= '1',
								@varDateForNulls		= @varValue,
								@intConvertDateFormat	= 112
*/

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
		Only send termination record once
**********************************************************************************************/
/*
UPDATE	DO
SET		[ErrorFlag] = 1
FROM	DataOutICWC08ASHPSubscriber AS DO
		INNER JOIN DataOutICWC08ASHPSubscriber AS ADO
			ON 	ADO.[MapperID] 						= DO.[MapperID]
			AND	ISNULL(ADO.[TerminationDate], '') 	= ISNULL(DO.[TerminationDate], '')
WHERE	DO.[mapJobsID] = @intJobsID
*/


/**********************************************************************************************	
		Only send termination record for 60 days
**********************************************************************************************/
UPDATE	DO
SET		[ErrorFlag] = 1
FROM	DataOutICWC08ASHPSubscriber AS DO
WHERE	DO.[mapJobsID] = @intJobsID
AND		DATEDIFF(d, CAST(DO.[TermDate] AS datetime), GETDATE()) > 60


/**********************************************************************************************	
		Log the Changes if we are not running in Test Mode
**********************************************************************************************/
EXEC sp_br_ArchiveDataOut	@intEmployersID, 
							@intJobsID,
							@intTestMode,
							@intLogHistory	= 1,
							@intLogErrorsToArchive = 1

IF @@ERROR != 0 
	BEGIN
		SET @intError = 2

		GOTO ERRORHANDLER
	END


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
EXEC sp_Conversion 					@intEmployersID, @intJobsID, 'DataOutICWC08ASHPSubscriber'

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 9
		GOTO 	ERRORHANDLER
	END


EXEC sp_br_SSN_To_AllNumeric	@intEmployersID, @intJobsID, 'DataOutICWC08ASHPSubscriber', 'EmployeeSSN'

EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutICWC08ASHPSubscriber', 'DateOfBirth', 		112


RETURN


ERRORHANDLER:
	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 THEN 'Error There was a Problem executing sp_Change_Mark_New_Records stored procedure.'
			WHEN 2 THEN 'Error There was a Problem executing sp_br_ArchiveDataOut stored procedure.'
			WHEN 9 THEN 'Error There was a Problem executing sp_Conversiont stored procedure.'
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
