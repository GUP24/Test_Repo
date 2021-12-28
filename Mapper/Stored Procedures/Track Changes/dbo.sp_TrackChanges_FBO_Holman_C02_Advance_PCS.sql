CREATE PROCEDURE stage.sp_TrackChanges_FBO_Holman_C02_Advance_PCS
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

Authors	:	Thuy Bui				01/14/2004

History:	Thuy Bui				01/14/2004	Created

			Richard W Collins		05/13/2005	Updated Send Terms once code to remove restriction on ActionFlag = 'T' 
												per TD #3927.
			
			Richard W Collins		05/17/2005	Added code to retrieve old group ID from archive for a termination per 
												TD #3927

			Thuy Bui				12/16/2005	TD #776
												Holman-C02-Caremark: Are old addresses being sent on termination records?
												
			Richard W Collins		01/04/2006	TD #888
												Added check for ActionFlag like 'T%' to prevent code such as:
												[MemberID] = [MemberID] + [DependentOrderID] from running a 2nd time for data 
												not added back from Archives.  Added this clause to all Updates done as a result
												of TD #776.
Notes:		

Sample:

exec 	sp_TrackChanges_FBO_Holman_C02_Advance_PCS	50, 463, 1, -1
*******************************************************************/

DECLARE	@intError			int
DECLARE	@varMessage			varchar(255)
DECLARE	@varSPName			varchar(50)

DECLARE @intBaseTranCount	int
DECLARE	@intRecordID 		int

DECLARE	@varTableName		varchar(255)
DECLARE @intBaseYear			int

/*
	DECLARE @intEmployersID 	int
	DECLARE @intJobsID			int
	DECLARE	@intTestMode		int
	DECLARE	@intFileLoadLogID	int

	SET @intEmployersID 		= 50
	SET @intJobsID 				= 463
	SET	@intTestMode			= 1
	SET	@intFileLoadLogID		= -1
*/

--Get the base TranCount
SET	@intBaseTranCount 	= @@TRANCOUNT
SET	@intBaseYear		= 2000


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

SET	@varTableName = 'DataOutFBOHolmanC02AdvancePCSDetail'

EXEC dbo.sp_TC_StampTermDate	@intEmployersID 		= @intEmployersID, 
								@intJobsID 				= @intJobsID,
								@varTableName			= @varTableName,
								@varActionFlag			= 'T',
								@varDOFieldName			= 'TerminationDate',
								@intCoverageDate		= 1,
								@varCampusVersionTable	= '50',
								@varDateMinus1Day		= 'CoverageBeginDate',
								@varProductEmployerKey	= '4',
								@varDateForNulls		= @varValue,
								@intConvertDateFormat	= 112


EXEC dbo.sp_TC_StampTermDate	@intEmployersID 		= @intEmployersID, 
								@intJobsID 				= @intJobsID,
								@varTableName			= @varTableName,
								@varActionFlag			= 'T',
								@varDOFieldName			= 'TerminationDate',
								@intCoverageDate		= 2,
								@varCampusVersionTable	= '50',
								@varDateMinus1Day		= 'CoverageBeginDate',
								@varProductEmployerKey	= '4',
								@varDateForNulls		= @varValue,
								@intConvertDateFormat	= 112


/*************************************************************************
		TerminationDate
*************************************************************************/
UPDATE	DO
SET		[TerminationDate] = 
			CASE 
				WHEN	CAST(YEAR(CAST([TerminationDate] AS datetime)) AS int)	< 	@intBaseYear THEN
							'0' + 
							SUBSTRING([TerminationDate], 3, 2) + 
							RIGHT([TerminationDate], 4)
				ELSE	'1' + 
						SUBSTRING([TerminationDate], 3, 2) + 
						RIGHT([TerminationDate], 4)
			END
FROM	DataOutFBOHolmanC02AdvancePCSDetail AS DO
WHERE	[mapJobsID] = @intJobsID
AND		[ActionFlag] = 'T'
AND		(
			[TerminationDate] IS NOT NULL AND
			LEN([TerminationDate]) = 8
		)

/*********************************************************************************************	
	Richard W Collins	5/17/2005
	
 	Retrieve old group ID from terminated record per TD #3927
**********************************************************************************************/		
UPDATE	DO
SET		DO.[Group] = ADO.[Group]
FROM	DataOutFBOHolmanC02AdvancePCSDetail AS DO
		INNER JOIN ArchiveDataOutFBOHolmanC02AdvancePCSDetail AS ADO
			ON 	ADO.[MapperID] 						= DO.[MapperID]
WHERE	DO.[mapJobsID] = @intJobsID
AND		(
			DO.[TerminationDate] IS NOT NULL AND		
			DO.[TerminationDate] != '9999999'
		)


	
/**********************************************************************************************	
		Richard W Collins	5/17/2005

		Only send termination record once - Modified to remove code keeping term record on file.
**********************************************************************************************/
UPDATE	DO
SET		[ErrorFlag] = 1
FROM	DataOutFBOHolmanC02AdvancePCSDetail AS DO
		INNER JOIN ArchiveDataOutFBOHolmanC02AdvancePCSDetail AS ADO
			ON 	ADO.[MapperID] 						= DO.[MapperID]
			AND	ISNULL(ADO.[TerminationDate], '') 	= ISNULL(DO.[TerminationDate], '')
WHERE	DO.[mapJobsID] = @intJobsID
AND		(
			DO.[TerminationDate] IS NOT NULL AND		
			DO.[TerminationDate] != '9999999'
		)
-- Removed per TD #3927
--AND		DO.[ActionFlag] = 'T'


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
		Holman-C02-Caremark: Are old addresses being sent on termination records?
**********************************************************************************************/
UPDATE	DO
SET		[Group]			=	SUBSTRING(EL.[EmployerKey], 3, 3),
		[MemberID]		=	P.[SSN],
		[LastName]		=	P.[LastName],
		[FirstName]		=	P.[FirstName],
		[MiddleInitial]	=	P.[MiddleName],
		[SexCode]		=	P.[eeGenderID],
		[DateOfBirth]	=	P.[DateOfBirth],
		[Address1]		=	P.[Address],
		[Address2]		=	P.[Address2],
		[City]			=	P.[City],
		[State]			=	P.[State],
		[Zip1]			=	P.[Zip],
		[Zip2]			=	P.[Zip],
		[PhoneNumber]	=	P.[HomePhone],
		[SSN]			=	P.[SSN]
FROM	DataOutFBOHolmanC02AdvancePCSDetail AS DO
		INNER JOIN Persons50 AS P				ON	P.[mapJobsID]				=	DO.[mapJobsID]
												AND	P.[MapperID]				=	DO.[MapperID]
		INNER JOIN camEmployersLocation AS EL	ON 	EL.[EmployersID] 			= 	P.[EmployersID]
												AND	EL.[EmployersLocationID] 	= 	P.[EmployersLocationID]
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[DependentsMapperID] IS NULL
AND		ISNULL(DO.[ActionFlag], '') LIKE 'T%'


UPDATE	DO
SET		[Group]				=	SUBSTRING(EL.[EmployerKey], 3, 3),
		[MemberID]			=	P.[SSN],
		[PersonCode]		=	'0' + CAST(D.[DependentOrder] AS varchar),
		[Relationship]		=	CAST(D.[eeDependentRelationID] AS varchar),
		[LastName]			=	D.[LastName],
		[FirstName]			=	D.[FirstName],
		[MiddleInitial]		=	D.[MiddleName],
		[SexCode]			=	D.[eeGenderID],
		[DateOfBirth]		=	D.[DateOfBirth],
		[Address1]			=
				CASE
					WHEN D.[SameAddressAsPerson] = 1 THEN P.[Address]
					ELSE D.[Address]
				END,
		[Address2]			=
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
		[Zip1]			=
				CASE
					WHEN D.[SameAddressAsPerson] = 1 THEN P.[Zip]
					ELSE D.[Zip]
				END,
		[Zip2]			=
				CASE
					WHEN D.[SameAddressAsPerson] = 1 THEN P.[Zip]
					ELSE D.[Zip]
				END,
		[PhoneNumber]		=	D.[HomePhone],
		[SSN]				=	P.[SSN],
		[DependentOrderID]	=	'0' + CAST(D.[DependentOrder] AS varchar)
FROM	DataOutFBOHolmanC02AdvancePCSDetail AS DO
		INNER JOIN Persons50 AS P				ON	P.[mapJobsID]				=	DO.[mapJobsID]
												AND	P.[MapperID]				=	DO.[PersonsMapperID]
		INNER JOIN camEmployersLocation AS EL	ON 	EL.[EmployersID] 			= 	P.[EmployersID]
												AND	EL.[EmployersLocationID] 	= 	P.[EmployersLocationID]
		INNER JOIN Dependents50			AS D	ON 	D.[mapJobsID]				=	P.[mapJobsID]
												AND	D.[EmployersID]				=	P.[EmployersID]
												AND	D.[PersonsID] 				= 	P.[PersonsID]
												AND	D.[MapperID]				=	DO.[MapperID]
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[DependentsMapperID] IS NOT NULL
AND		ISNULL(DO.[ActionFlag], '') LIKE 'T%'


/*************************************************************************
CONVERSION
*************************************************************************/
EXEC sp_Conversion_ForJobTables	@intEmployersID, 
								@intJobsID


/*************************************************************************
		Zip
*************************************************************************/
UPDATE	DO
SET		[Zip2] = Null
FROM	DataOutFBOHolmanC02AdvancePCSDetail AS DO
WHERE	[mapJobsID] = @intJobsID
AND		LEN(LTRIM(RTRIM([Zip2]))) < 10
AND		ISNULL(DO.[ActionFlag], '') LIKE 'T%'

UPDATE	DO
SET		[Zip2] = RIGHT([Zip2], 4)
FROM	DataOutFBOHolmanC02AdvancePCSDetail AS DO
WHERE	[mapJobsID] = @intJobsID
AND		LEN(LTRIM(RTRIM([Zip2]))) = 10
AND		ISNULL(DO.[ActionFlag], '') LIKE 'T%'

/*************************************************************************
		MemberID
*************************************************************************/
UPDATE	DO
SET		[MemberID] = [MemberID] + [DependentOrderID]
FROM	DataOutFBOHolmanC02AdvancePCSDetail AS DO
WHERE	[mapJobsID] = @intJobsID
AND		ISNULL(DO.[ActionFlag], '') LIKE 'T%'


/*************************************************************************
		Relationship
*************************************************************************/
UPDATE	DO
SET		[Relationship] = 
			CASE
				WHEN CAST([PersonCode] AS int) < 3 THEN CAST(CAST([PersonCode] AS int) AS varchar)
				ELSE '3'
			END
FROM	DataOutFBOHolmanC02AdvancePCSDetail AS DO
WHERE	[mapJobsID] = @intJobsID
AND		ISNULL(DO.[ActionFlag], '') LIKE 'T%'

/*************************************************************************
BUSINESS RULE
*************************************************************************/
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @varTableName, 'DateOfBirth', 		112

EXEC [dbo].[sp_br_ReplaceField]	@intEmployersID, @intJobsID, @varTableName, 'MemberID', 	'-', ''
EXEC [dbo].[sp_br_ReplaceField]	@intEmployersID, @intJobsID, @varTableName, 'PhoneNumber', 	'-', ''
EXEC [dbo].[sp_br_ReplaceField]	@intEmployersID, @intJobsID, @varTableName, 'FamilyID', 	'-', ''


/*************************************************************************
		Relationship
*************************************************************************/
UPDATE	DO
SET		[Relationship] = '3'
FROM	DataOutFBOHolmanC02AdvancePCSDetail AS DO
WHERE	[mapJobsID] = @intJobsID
AND		CAST([Relationship] AS int) > 3


RETURN


ERRORHANDLER:
	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 THEN 'Error There was a Problem executing sp_Change_Mark_New_Records stored procedure.'
			WHEN 2 THEN 'Error There was a Problem executing sp_br_ArchiveDataOut stored procedure.'
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
