CREATE PROCEDURE stage.sp_DATAOUT_ICW_C08_ASHP
	(	
		@intEmployersID 	as int, 
		@intJobsID 			as int,
		@intFileLoadLogID	as int
	)

AS

/******************************************************************
Purpose :   This will Populate The DataOutICWC08ASHPSubscriber table

Inputs  :   EmployersID	@mapEmployersId 
			JobID		@mapJobsId 
		
Returns :   None

Authors :	Hung Bui	12/08/2002
			Thuy Bui	12/15/2003	Version 2004.2, Changed OptionsID to 6
			Thuy Bui	12/17/2003	Pull option 2 for CY & 6 for NY
			Thuy Bui	04/21/2006	TD #1270, ICW-C08-ASHP: Include another option on file
*******************************************************************/

DECLARE	@intError		int
DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)

DECLARE	@varCurrentYear	varchar(255)
DECLARE	@intOption		int


/*
	DECLARE @intEmployersID 	int
	DECLARE @intJobsID			int
	DECLARE	@intFileLoadLogID	int
	
	SET @intEmployersID 		= 25
	SET @intJobsID 				= 316
	SET	@intFileLoadLogID		= -1
*/

SET NOCOUNT ON

EXEC	sp_mapGetDBRegValue @intEmployersID, @intJobsID, 'CurrentYear', 	@varCurrentYear OUTPUT

IF @varCurrentYear IS NULL OR @varCurrentYear = '0'
	SET @intOption = 6
ELSE
	SET @intOption = 2
	

-- Delete the DataOutICWC08ASHPSubscriber Table
DELETE
FROM	DataOutICWC08ASHPSubscriber
WHERE	mapJobsID = @intJobsID


IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 1
		GOTO 	ERRORHANDLER
	END


/************************************************************
		Insert new PERSON Data 
************************************************************/
INSERT	INTO DataOutICWC08ASHPSubscriber(
		[mapEmployersID],
		[mapJobsID],
		[mapFileLoadLogID],
		-- [RecordID],
		[PersonsID],
		[PersonsMapperID],
		[DependentsMapperID],
		[MapperID],
		[RecordType],
		[EmployeeSSN],
		[LastName],
		[FirstName],
		[DateOfBirth],
		[Gender],
		[Relationship],
		[Address],
		[Address2],
		[City],
		[State],
		[Zip],
		[EffectiveDate],
		[TermDate],
		[ErrorFlag],
		[ActionFlag]
		)
		(
		SELECT
				P.[mapEmployersID],                                             -- [mapEmployersID]
				P.[mapJobsID],                                                  -- [mapJobsID]
				P.[mapFileLoadLogID],                                           -- [mapFileLoadLogID]
				-- [RecordID],                                                    -- [RecordID]
				P.[PersonsID],                                                  -- [PersonsID]
				P.[MapperID],                                             		-- [PersonsMapperID]
				Null,                                          					-- [DependentsMapperID]
				P.[MapperID],                                                   -- [MapperID]
				'E',                                                 			-- [RecordType]
				P.[SSN],                                                		-- [EmployeeSSN]
				P.[LastName],                                                   -- [LastName]
				P.[FirstName],                                                  -- [FirstName]
				P.[DateOfBirth],                                                -- [DateOfBirth]
				P.[eeGenderID],                                                 -- [Gender]
				'Employee',                                               		-- [Relationship]
				P.[Address],                                                    -- [Address]
				P.[Address2],                                                   -- [Address2]
				P.[City],                                                       -- [City]
				P.[State],                                                      -- [State]
				P.[Zip],                                                        -- [Zip]
				PC.[CoverageBeginDate],                                         -- [EffectiveDate]
				PC.[CoverageEndDate],                                           -- [TermDate]
				Null,                                          					-- [ErrorFlag]
				Null                             					-- [ActionFlag]
		FROM 	Persons45 AS P
				INNER JOIN camEmployersLocation AS CEL	ON 	CEL.[EmployersID]			=	P.[EmployersID]
														AND	CEL.EmployersLocationID 	= 	P.EmployersLocationID
														AND CEL.[LocationFlag] 			= 	0
				INNER JOIN PersonCoverage45 AS PC		ON 	PC.mapJobsID 				= 	P.mapJobsID
														AND PC.[EmployersID]			=	P.[EmployersID]
														AND	PC.PersonsID 				= 	P.PersonsID
				INNER JOIN camProducts AS PROD			ON 	PROD.[EmployersID]			=	PC.[EmployersID]
														AND	PROD.ProductsID 			= 	PC.ProductsID
														AND	PROD.EmployerKey			= 	'1'								-- 1	==	Medical/Vision
				INNER JOIN camOptions AS OPT			ON 	OPT.[EmployersID]			=	PC.[EmployersID]
														AND	OPT.ProductsID 				= 	PC.ProductsID
														AND OPT.OptionsID 				= 	PC.OptionsID
														--	AND		(CAST(OPT.EmployerKey AS int) = 2)								-- 2	==	Blue Cross POS/Vision/ASHP
														--	AND		(CAST(OPT.EmployerKey AS int) = @intOption)						-- 6	==	Blue Cross POS/Vision/ASHP
														AND	OPT.[EmployerKey]			IN	('6', '8')														
		WHERE 	P.mapJobsID = @intJobsID
	)
		
IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 2
		GOTO 	ERRORHANDLER
	END


/************************************************************
		Insert new DEPENDENT Data 
************************************************************/
INSERT	INTO DataOutICWC08ASHPSubscriber(
		[mapEmployersID],
		[mapJobsID],
		[mapFileLoadLogID],
		-- [RecordID],
		[PersonsID],
		[PersonsMapperID],
		[DependentsMapperID],
		[MapperID],
		[RecordType],
		[EmployeeSSN],
		[LastName],
		[FirstName],
		[DateOfBirth],
		[Gender],
		[Relationship],
		[Address],
		[Address2],
		[City],
		[State],
		[Zip],
		[EffectiveDate],
		[TermDate],
		[ErrorFlag],
		[ActionFlag]
		)
		(
		SELECT
				D.[mapEmployersID],                                             -- [mapEmployersID]
				D.[mapJobsID],                                                  -- [mapJobsID]
				D.[mapFileLoadLogID],                                           -- [mapFileLoadLogID]
				-- [RecordID],                                                    -- [RecordID]
				D.[PersonsID],                                                  -- [PersonsID]
				P.[MapperID],                                             		-- [PersonsMapperID]
				D.[MapperID],                                          			-- [DependentsMapperID]
				D.[MapperID],                                                   -- [MapperID]
				'D',                                                 			-- [RecordType]
				P.[SSN],                                                		-- [EmployeeSSN]
				D.[LastName],                                                   -- [LastName]
				D.[FirstName],                                                  -- [FirstName]
				D.[DateOfBirth],                                                -- [DateOfBirth]
				D.[eeGenderID],                                                 -- [Gender]
				D.[eeDependentRelationID],                                      -- [Relationship]
				D.[Address],                                                    -- [Address]
				D.[Address2],                                                   -- [Address2]
				D.[City],                                                       -- [City]
				D.[State],                                                      -- [State]
				D.[Zip],                                                        -- [Zip]
				DC.[CoverageBeginDate],                                         -- [EffectiveDate]
				DC.[CoverageEndDate],                                           -- [TermDate]
				Null,                                          					-- [ErrorFlag]
				Null                                          					-- [ActionFlag]
		FROM 	Persons45 AS P
				INNER JOIN camEmployersLocation AS CEL	ON 	CEL.[EmployersID]			=	P.[EmployersID]
														AND	CEL.EmployersLocationID 	= 	P.EmployersLocationID
														AND CEL.[LocationFlag] 			= 	0
				INNER JOIN PersonCoverage45 AS PC		ON 	PC.mapJobsID 				= 	P.mapJobsID
														AND PC.[EmployersID]			=	P.[EmployersID]
														AND	PC.PersonsID 				= 	P.PersonsID
				INNER JOIN camProducts AS PROD			ON 	PROD.[EmployersID]			=	PC.[EmployersID]
														AND	PROD.ProductsID 			= 	PC.ProductsID
														AND	PROD.EmployerKey			= 	'1'								-- 1	==	Medical/Vision
				INNER JOIN camOptions AS OPT			ON 	OPT.[EmployersID]			=	PC.[EmployersID]
														AND	OPT.ProductsID 				= 	PC.ProductsID
														AND OPT.OptionsID 				= 	PC.OptionsID
														--	AND		(CAST(OPT.EmployerKey AS int) = 2)								-- 2	==	Blue Cross POS/Vision/ASHP
														--	AND		(CAST(OPT.EmployerKey AS int) = @intOption)						-- 6	==	Blue Cross POS/Vision/ASHP
														AND	OPT.[EmployerKey]			IN	('6', '8')														
				INNER JOIN Dependents45 AS D 			ON 	D.mapJobsID 				= 	P.mapJobsID
														AND D.PersonsID 				= 	P.PersonsID
				INNER JOIN DependentCoverage45 AS DC 	ON 	DC.mapJobsID 				= 	D.mapJobsID
														AND DC.DependentsID 			= 	D.DependentsID
														AND DC.PersonsCoverageID 		= 	PC.PersonsCoverageID
				INNER JOIN cameeDependentRelation AS DR	ON 	DR.[eeDependentRelationID] 	= 	D.[eeDependentRelationID]
		WHERE 	P.mapJobsID = @intJobsID
	)
		

IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 3
		GOTO 	ERRORHANDLER
	END


RETURN


ERRORHANDLER:
	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 THEN 'Error There was a Problem Delete the DataOutICWC08ASHPSubscriber Table.'
			WHEN 2 THEN 'Error There was a Problem Insert new PERSON Data.'
			WHEN 3 THEN 'Error There was a Problem Insert new DEPENDENT Data.'
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
