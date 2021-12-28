create procedure stage.sp_DATAOUT_Sapient_C06_HealthPlans_COBRA
										(	
										@intEmployersID 	as int, 
										@intJobsID 			as int,
										@intFileLoadLogID	as int
										)

AS

/******************************************************************
Purpose :   This will Populate The DataOutSapientC06HealthPlansCOBRA table

Inputs  :   EmployersID	@mapEmployersId 
			JobID		@mapJobsId 
		
Returns :   None

Authors :	Hung Bui	Created		08/13/2002
			Hung Bui	Modified	09/10/2002		Change code according to doc revision 1.1
													Include more specific COBRA events
													Added Qualifying Event Date
													Added Dependent address information
			Hung Bui	Modified	12/05/2002		Change code to use DC instead of PC for event date
			Thuy Bui	Modified	12/06/2003		Revision 2003.4
														Remove Vision
														Added Street Address 2
			Thuy Bui	Modified	04/27/2004		Revision 2004.3
														Changed Event Date to be the Coverage End Date per the carrier.
			R. Collins	Modified	08/24/2005		Removed TRUNC. per TD #4018
													Tightened Joins
*******************************************************************/

DECLARE	@intError		int
DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)


/*
	DECLARE @intEmployersID 	int
	DECLARE @intJobsID			int
	DECLARE	@intFileLoadLogID	int
	SET @intEmployersID 		= 18
	SET @intJobsID 				= 227
	SET	@intFileLoadLogID		= -1
*/

SET NOCOUNT ON

-- Delete the DataOutSapientC06HealthPlansCOBRA Table
DELETE FROM DataOutSapientC06HealthPlansCOBRA WHERE mapJobsID = @intJobsID


/************************************************************
-- Insert new PERSON Data 
************************************************************/
INSERT INTO DataOutSapientC06HealthPlansCOBRA
	(
		[mapEmployersID],
		[mapJobsID],
		[mapFileLoadLogID],
		-- [RecordID],
		[PersonsID],
		[PersonsMapperID],
		[DependentsMapperID],
		[MapperID],
		[RecordSource],
		[TableRecordID],
		[SSN],
		[LastName],
		[FirstName],
		[MiddleInitial],
		[DateOfBirth],
		[StreetAddress],
		[StreetAddress2],
		[City],
		[State],
		[Zip],
		[DateOfHire],
		[Product],
		[Option],
		[CoverageTier],
		[ProductBeginDate],
		[ProductEndDate],
		[QualifyingEvent],
		[QualifyingEventDate],
		[ErrorFlag],
		[ActionFlag] 
	)
	(
		SELECT 	
				@intEmployersID,				-- [mapEmployersID],
				@intJobsID,						-- [mapJobsID],
				@intFileLoadLogID,				-- [mapFileLoadLogID],
												-- [RecordID],
				P.[PersonsID],					-- [PersonsID],
				P.[MapperID],					-- [PersonsMapperID],
				Null,							-- [DependentsMapperID],
				P.[MapperID],					-- [MapperID],
				'P',							-- [RecordSource],
				PDCC.[TableRecordID],			-- [TableRecordID],
				P.[SSN],						-- [SSN],
				P.[LastName],					-- [LastName],
				P.[FirstName],					-- [FirstName],
				P.[MiddleName],					-- [MiddleInitial],
				P.[DateOfBirth],				-- [DateOfBirth],
				P.[Address],					-- [StreetAddress],
				P.[Address2],					-- [StreetAddress2],
				P.[City],						-- [City],
				P.[State],						-- [State],
				P.[Zip],						-- [Zip],
				P.[HireDate],					-- [DateOfHire],
				PROD.[ProductName],				-- [Product],
				[Option] = 
					CASE
						WHEN OPT.[OptOutFlag] = 1 THEN ''
						ELSE OPT.[OptionName]
					END,						-- [Option],
				CL.[CoverageLevelDescription],	-- [CoverageTier],
				PC.[CoverageBeginDate],			-- [ProductBeginDate],
				PC.[CoverageEndDate],			-- [ProductEndDate],
				EVNT.[EventName],				-- [QualifyingEvent],
				-- PC.[EventDate],					-- [QualifyingEventDate],
				PDCC.[CoverageEndDate],			-- [QualifyingEventDate],
				Null,							-- [ErrorFlag],
				Null 							-- [ActionFlag] 
		FROM 	Persons45 AS P
				INNER JOIN camEmployersLocation AS CEL 
					ON CEL.EmployersLocationID = P.EmployersLocationID
				INNER JOIN PersonDependentCobraCoverage45 PDCC 
					ON	PDCC.[mapJobsID] = P.[mapJobsID]
					AND PDCC.PersonsID = P.PersonsID
				INNER JOIN PersonCoverage45 AS PC
					ON	PC.[mapJobsID] = P.[mapJobsID]
					AND PC.PersonsID = P.PersonsID
					AND PC.PersonsID = PDCC.PersonsID
					AND	PC.ProductsID = PDCC.ProductsID
					AND PC.OptionsID = PDCC.OptionsID
				INNER JOIN camProducts AS PROD
					ON PROD.ProductsID = PDCC.ProductsID
				INNER JOIN camOptions AS OPT
					ON OPT.ProductsID = PDCC.ProductsID
					AND OPT.OptionsID = PDCC.OptionsID
				INNER JOIN cameeEvents AS EVNT
					ON EVNT.eeEventsID = PC.eeEventID
				INNER JOIN cameeCoverageLevels AS CL
					ON CL.[eeCoverageLevelsID] = PC.[eeCoverageLevelsID]
		WHERE 	P.mapJobsID = @intJobsID
		AND		PDCC.DependentsID IS NULL
		AND		PC.CoverageBeginDate != PDCC.CoverageEndDate
		AND		P.DeathDate IS NULL
--		AND		(CAST(PROD.EmployerKey AS int) BETWEEN 1 AND 3)			-- 1	==	Medical
		AND		(CAST(PROD.EmployerKey AS int) BETWEEN 1 AND 2)			-- 1	==	Medical
																		-- 2	==	Dental
																		-- 3	==	Vision
	)
		

/************************************************************
-- Insert new DEPENDENT Data 
************************************************************/
INSERT INTO DataOutSapientC06HealthPlansCOBRA
	(
		[mapEmployersID],
		[mapJobsID],
		[mapFileLoadLogID],
		-- [RecordID],
		[PersonsID],
		[PersonsMapperID],
		[DependentsMapperID],
		[MapperID],
		[RecordSource],
		[TableRecordID],
		[SSN],
		[LastName],
		[FirstName],
		[MiddleInitial],
		[DateOfBirth],
		[StreetAddress],
		[StreetAddress2],
		[City],
		[State],
		[Zip],
		[DateOfHire],
		[Product],
		[Option],
		[CoverageTier],
		[ProductBeginDate],
		[ProductEndDate],
		[QualifyingEvent],
		[QualifyingEventDate],
		[ErrorFlag],
		[ActionFlag] 
	)
	(
		SELECT 	
				@intEmployersID,				-- [mapEmployersID],
				@intJobsID,						-- [mapJobsID],
				@intFileLoadLogID,				-- [mapFileLoadLogID],
												-- [RecordID],
				P.[PersonsID],					-- [PersonsID],
				P.[MapperID],					-- [PersonsMapperID],
				D.[MapperID],					-- [DependentsMapperID],
				D.[MapperID],					-- [MapperID],
				'D',							-- [RecordSource],
				PDCC.[TableRecordID],			-- [TableRecordID],
				P.[SSN],						-- [SSN],
				D.[LastName],					-- [LastName],
				D.[FirstName],					-- [FirstName],
				D.[MiddleName],					-- [MiddleInitial],
				D.[DateOfBirth],				-- [DateOfBirth],
				D.[Address],					-- [StreetAddress],
				D.[Address2],					-- [StreetAddress2],
				D.[City],						-- [City],
				D.[State],						-- [State],
				D.[Zip],						-- [Zip],
				Null,							-- [DateOfHire],
				PROD.[ProductName],				-- [Product],
				[Option] = 
					CASE
						WHEN OPT.[OptOutFlag] = 1 THEN ''
						ELSE OPT.[OptionName]
					END,						-- [Option],
				DR.[RelationShipName],			-- [CoverageTier],
				DC.[CoverageBeginDate],			-- [ProductBeginDate],
				DC.[CoverageEndDate],			-- [ProductEndDate],
				EVNT.[EventName],				-- [QualifyingEvent],
				-- DC.[EventDate],					-- [QualifyingEventDate],
				PDCC.[CoverageEndDate],					-- [QualifyingEventDate],
				Null,							-- [ErrorFlag],
				Null 							-- [ActionFlag] 
		FROM 	Persons45 AS P
				INNER JOIN camEmployersLocation AS CEL 
					ON CEL.EmployersLocationID = P.EmployersLocationID
				INNER JOIN Dependents45 AS D 
					ON 	D.[mapJobsID] = P.[mapJobsID]
					AND D.PersonsID = P.PersonsID
				INNER JOIN PersonDependentCobraCoverage45 PDCC 
					ON	PDCC.[mapJobsID] = P.[mapJobsID]
					AND PDCC.PersonsID = P.PersonsID
					AND PDCC.DependentsID = D.DependentsID
				INNER JOIN PersonCoverage45 AS PC
					ON	PC.[mapJobsID] = P.[mapJobsID]
					AND PC.PersonsID = P.PersonsID
					AND PC.PersonsID = PDCC.PersonsID
					AND	PC.ProductsID = PDCC.ProductsID
					AND PC.OptionsID = PDCC.OptionsID
				INNER JOIN DependentCoverage45 AS DC 
					ON	DC.[mapJobsID] = D.[mapJobsID]
					AND DC.DependentsID = D.DependentsID
					AND DC.PersonsCoverageID = PC.PersonsCoverageID
				INNER JOIN camProducts AS PROD
					ON PROD.ProductsID = PDCC.ProductsID
				INNER JOIN camOptions AS OPT
					ON OPT.ProductsID = PDCC.ProductsID
					AND OPT.OptionsID = PDCC.OptionsID
				INNER JOIN cameeEvents AS EVNT
					ON EVNT.eeEventsID = DC.eeEventID
				INNER JOIN cameeDependentRelation AS DR
					ON DR.[eeDependentRelationID] = D.[eeDependentRelationID]
		WHERE 	P.mapJobsID = @intJobsID
		AND		DC.CoverageBeginDate != PDCC.CoverageEndDate
		AND		P.DeathDate IS NULL
--		AND		(CAST(PROD.EmployerKey AS int) BETWEEN 1 AND 3)			-- 1	==	Medical
		AND		(CAST(PROD.EmployerKey AS int) BETWEEN 1 AND 2)			-- 1	==	Medical
																		-- 2	==	Dental
																		-- 3	==	Vision
	)
		

/************************************************************
-- Insert new DEPENDENT Data for termed
************************************************************/
INSERT INTO DataOutSapientC06HealthPlansCOBRA
	(
		[mapEmployersID],
		[mapJobsID],
		[mapFileLoadLogID],
		-- [RecordID],
		[PersonsID],
		[PersonsMapperID],
		[DependentsMapperID],
		[MapperID],
		[RecordSource],
		[TableRecordID],
		[SSN],
		[LastName],
		[FirstName],
		[MiddleInitial],
		[DateOfBirth],
		[StreetAddress],
		[StreetAddress2],
		[City],
		[State],
		[Zip],
		[DateOfHire],
		[Product],
		[Option],
		[CoverageTier],
		[ProductBeginDate],
		[ProductEndDate],
		[QualifyingEvent],
		[QualifyingEventDate],
		[ErrorFlag],
		[ActionFlag] 
	)
	(
		SELECT 	
				@intEmployersID,				-- [mapEmployersID],
				@intJobsID,						-- [mapJobsID],
				@intFileLoadLogID,				-- [mapFileLoadLogID],
												-- [RecordID],
				P.[PersonsID],					-- [PersonsID],
				P.[MapperID],					-- [PersonsMapperID],
				D.[MapperID],					-- [DependentsMapperID],
				D.[MapperID],					-- [MapperID],
				'D',							-- [RecordSource],
				PDCC.[TableRecordID],			-- [TableRecordID],
				P.[SSN],						-- [SSN],
				D.[LastName],					-- [LastName],
				D.[FirstName],					-- [FirstName],
				D.[MiddleName],					-- [MiddleInitial],
				D.[DateOfBirth],				-- [DateOfBirth],
				D.[Address],					-- [StreetAddress],
				D.[Address2],					-- [StreetAddress2],
				D.[City],						-- [City],
				D.[State],						-- [State],
				D.[Zip],						-- [Zip],
				Null,							-- [DateOfHire],
				PROD.[ProductName],				-- [Product],
				[Option] = 
					CASE
						WHEN OPT.[OptOutFlag] = 1 THEN ''
						ELSE OPT.[OptionName]
					END,						-- [Option],
				DR.[RelationShipName],			-- [CoverageTier],
				DC.[CoverageBeginDate],			-- [ProductBeginDate],
				DC.[CoverageEndDate],			-- [ProductEndDate],
				EVNT.[EventName],				-- [QualifyingEvent],
				-- DC.[EventDate],					-- [QualifyingEventDate],
				PDCC.[CoverageEndDate],			-- [QualifyingEventDate],
				Null,							-- [ErrorFlag],
				Null 							-- [ActionFlag] 
		FROM 	Persons45 AS P
				INNER JOIN camEmployersLocation AS CEL 
					ON CEL.EmployersLocationID = P.EmployersLocationID
				INNER JOIN Dependents45 AS D 
					ON	D.[mapJobsID] = P.[mapJobsID]
					AND D.PersonsID = P.PersonsID
				INNER JOIN PersonDependentCobraCoverage45 PDCC 
					ON	PDCC.[mapJobsID] = P.[mapJobsID]
					AND PDCC.PersonsID = P.PersonsID
				INNER JOIN PersonCoverage45 AS PC
					ON	PC.[mapJobsID] = P.[mapJobsID]
					AND PC.PersonsID = P.PersonsID
					AND PC.PersonsID = PDCC.PersonsID
					AND	PC.ProductsID = PDCC.ProductsID
					AND PC.OptionsID = PDCC.OptionsID
				INNER JOIN DependentCoverage45 AS DC 
					ON	DC.[mapJobsID] = D.[mapJobsID]
					AND DC.DependentsID = D.DependentsID
					AND DC.PersonsCoverageID = PC.PersonsCoverageID
					AND	PDCC.eeEventsID = DC.eeEventID	--CCR Added More Join to force strict on same event
					AND	PDCC.EventDate = DC.EventDate
				INNER JOIN camProducts AS PROD
					ON PROD.ProductsID = PDCC.ProductsID
				INNER JOIN camOptions AS OPT
					ON OPT.ProductsID = PDCC.ProductsID
					AND OPT.OptionsID = PDCC.OptionsID
				INNER JOIN cameeEvents AS EVNT
					ON EVNT.eeEventsID = DC.eeEventID
				INNER JOIN cameeDependentRelation AS DR
					ON DR.[eeDependentRelationID] = D.[eeDependentRelationID]
		WHERE 	P.mapJobsID = @intJobsID
		AND		DC.CoverageBeginDate != PDCC.CoverageEndDate
--		AND		(CAST(PROD.EmployerKey AS int) BETWEEN 1 AND 3)			-- 1	==	Medical
		AND		(CAST(PROD.EmployerKey AS int) BETWEEN 1 AND 2)			-- 1	==	Medical
																		-- 2	==	Dental
																		-- 3	==	Vision
		AND		P.TerminationDate IS NOT NULL
		AND		D.DependentsID NOT IN
				(
				SELECT	D.DependentsID
				FROM	DataOutSapientC06HealthPlansCOBRA AS DO
						INNER JOIN Dependents45 AS D
							ON	D.[mapJobsID] = DO.[mapJobsID]
							AND D.MapperID = DO.DependentsMapperID
				WHERE	D.mapJobsID = @intJobsID
				AND		D.DependentsID IS NOT NULL
				)
		AND		D.DependentsID NOT IN
				(
				SELECT	DependentsID
				FROM	PersonDependentCobraCoverage45
				WHERE	PersonsID = D.PersonsID
				AND		DependentsID IS NOT NULL
				)
		)
		

IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 1
		GOTO 	ERRORHANDLER
	END


RETURN


ERRORHANDLER:
	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 THEN 'Error There was a Problem performing the DataOutSapientC06HealthPlansCOBRA Extract'
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
