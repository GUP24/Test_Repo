create procedure stage.sp_DATAOUT_Northside_C03_QCD_Weekly
										(	
										@intEmployersID 	as int, 
										@intJobsID 			as int,
										@intFileLoadLogID	as int
										)

AS

/******************************************************************
Purpose :   This will Populate The DataOutNorthsideQCDSubscriber table

Inputs  :   EmployersID	@mapEmployersId 
			JobID		@mapJobsId 
		
Returns :   None

Authors :	Hung Bui	Created		10/02/2002
*******************************************************************/

DECLARE	@intError		int
DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)


/*
	DECLARE @intEmployersID 	int
	DECLARE @intJobsID			int
	DECLARE	@intFileLoadLogID	int
	SET @intEmployersID 		= 24
	SET @intJobsID 				= 245
	SET	@intFileLoadLogID		= -1
*/


SET NOCOUNT ON


-- Clean out data from DataOut Tables
DELETE
FROM	DataOutNorthsideQCDSubscriber
WHERE	mapJobsID = @intJobsID

DELETE
FROM	DataOutNorthsideQCDDependent
WHERE	mapJobsID = @intJobsID


/************************************************************
-- Insert new PERSON Data 
************************************************************/
INSERT	INTO DataOutNorthsideQCDSubscriber(
		[mapEmployersID],
		[mapJobsID],
		[mapFileLoadLogID],
		-- [RecordID],
		[PersonsID],
		[PersonsMapperID],
		[DependentsMapperID],
		[MapperID],
		[CoverageEndDate],
		[SSN],
		[LastName],
		[FirstName],
		[MiddleName],
		[eeGenderID],
		[DateOfBirth],
		[PriorCoverageEffectiveDate],
		[CoverageEffectiveDate],
		[eeCoverageLevelsID],
		[Address],
		[City],
		[State],
		[Zip],
		[HomePhoneNumber],
		[TypeOfTransaction],
		[PlanType],
		[DownloadCreationDate],
		[ElectronicSignature],
		[TerminationDate],
		[ErrorFlag],
		[ActionFlag]
		)
		
		(
		SELECT
				P.[mapEmployersID],                                             -- [mapEmployersID]
				P.[mapJobsID],                                                  -- [mapJobsID]
				P.[mapFileLoadLogID],                                           -- [mapFileLoadLogID]
				-- [RecordID],                                                  -- [RecordID]
				P.[PersonsID],                                                  -- [PersonsID]
				P.[MapperID],                                              		-- [PersonsMapperID]
				Null,															-- [DependentsMapperID]
				P.[MapperID],													-- [MapperID],
				PC.[CoverageEndDate],											-- [CoverageEndDate],
				P.[SSN],                                                        -- [SSN]
				P.[LastName],                                                   -- [LastName]
				P.[FirstName],                                                  -- [FirstName]
				P.[MiddleName],                                                 -- [MiddleName]
				CAST(P.[eeGenderID] AS varchar),                                -- [eeGenderID]
				CAST(P.[DateOfBirth] AS varchar),                               -- [DateOfBirth]
				Null,															-- [PriorCoverageEffectiveDate]
				-- CAST(PC.[CoverageBeginDate] AS varchar),                       	-- [CoverageEffectiveDate]
				CAST(PC.[CoverageChangeDate] AS varchar),                       -- [CoverageEffectiveDate]
				CAST(PC.[eeCoverageLevelsID] AS varchar),                       -- [eeCoverageLevelsID]
				P.[Address],                                                    -- [Address]
				P.[City],                                                       -- [City]
				P.[State],                                                      -- [State]
				P.[Zip],                                                        -- [Zip]
				P.[HomePhone],                                            		-- [HomePhoneNumber]
				Null,															-- [TypeOfTransaction]
				OPT.[EmployerKey],                                              -- [PlanType]
				CAST(GETDATE() AS varchar),                                     -- [DownloadCreationDate]
				Null,															-- [ElectronicSignature]
				-- P.[TerminationDate],                                            -- [TerminationDate]
				PC.[CoverageEndDate],                                           -- [TerminationDate]
				Null,															-- [ErrorFlag]
				Null															-- [ActionFlag]
		
		FROM 	Persons45 AS P
				INNER JOIN camEmployersLocation AS CEL 
					ON CEL.[EmployersLocationID] = P.[EmployersLocationID]
				INNER JOIN PersonCoverage45 AS PC
					ON PC.[PersonsID] = P.[PersonsID]
				INNER JOIN camProducts AS PROD
					ON PROD.[ProductsID] = PC.[ProductsID]
				INNER JOIN camOptions AS OPT
					ON OPT.[ProductsID] = PC.[ProductsID]
					AND OPT.[OptionsID] = PC.[OptionsID]
		WHERE 	P.[mapJobsID] = @intJobsID
		AND		CEL.[LocationFlag] = 0
		AND		(
				(PROD.[EmployerKey] = '2') AND									-- 2	==	Dental
				(OPT.[Employerkey] IN ('3', '4'))								-- 3	==	QCD Dental Scheduled
																				-- 4	==	QCD Discount Dental
				)
		)


/************************************************************
-- Insert new DEPENDENT Data 
************************************************************/
INSERT	INTO DataOutNorthsideQCDDependent(
		[mapEmployersID],
		[mapJobsID],
		[mapFileLoadLogID],
		-- [RecordID],
		[PersonsID],
		[PersonsMapperID],
		[DependentsMapperID],
		[MapperID],
		[SSN],
		[LastName],
		[FirstName],
		[MiddleName],
		[eeDependentRelationID],
		[eeGenderID],
		[DateOfBirth],
		[CoverageEffectiveDate],
		[TerminationDate],
		[ErrorFlag],
		[ActionFlag]
		)
		
		(
		SELECT
				D.[mapEmployersID],                                             -- [mapEmployersID]
				D.[mapJobsID],                                                  -- [mapJobsID]
				D.[mapFileLoadLogID],                                           -- [mapFileLoadLogID]
				-- [RecordID],                                                  -- [RecordID]
				P.[PersonsID],                                                  -- [PersonsID]
				P.[MapperID],                                              		-- [PersonsMapperID]
				D.[MapperID],													-- [DependentsMapperID]
				D.[MapperID],													-- [MapperID],
				P.[SSN],                                                        -- [SSN]
				D.[LastName],                                                   -- [LastName]
				D.[FirstName],                                                  -- [FirstName]
				D.[MiddleName],                                                 -- [MiddleName]
				[eeDependentRelationID] =
					CASE D.[eeDependentRelationID]
						WHEN 1 THEN 'CHILD'
						WHEN 2 THEN 'SPOUSE'
						ELSE 'OTHER'
					END,														-- [eeDependentRelationID],
				CAST(D.[eeGenderID] AS varchar),                                -- [eeGenderID]
				CAST(D.[DateOfBirth] AS varchar),                               -- [DateOfBirth]
				-- CAST(PC.[CoverageBeginDate] AS varchar),                       	-- [CoverageEffectiveDate]
				CAST(DC.[CoverageChangeDate] AS varchar),                       -- [CoverageEffectiveDate]
				-- Null,															-- [TerminationDate]
				CAST(DC.[CoverageEndDate] AS varchar),                       	-- [TerminationDate]
				Null,															-- [ErrorFlag]
				Null															-- [ActionFlag]
		
		FROM 	Persons45 AS P
				INNER JOIN camEmployersLocation AS CEL 
					ON CEL.[EmployersLocationID] = P.[EmployersLocationID]
				INNER JOIN PersonCoverage45 AS PC
					ON PC.[PersonsID] = P.[PersonsID]
				INNER JOIN camProducts AS PROD
					ON PROD.[ProductsID] = PC.[ProductsID]
				INNER JOIN camOptions AS OPT
					ON OPT.[ProductsID] = PC.[ProductsID]
					AND OPT.[OptionsID] = PC.[OptionsID]
				INNER JOIN Dependents45 AS D
					ON D.[PersonsID] = P.[PersonsID]
				INNER JOIN DependentCoverage45 AS DC
					ON DC.[DependentsID] = D.[DependentsID]
					AND DC.[PersonsCoverageID] = PC.[PersonsCoverageID]
		WHERE 	P.[mapJobsID] = @intJobsID
		AND		CEL.[LocationFlag] = 0
		AND		(
				(PROD.[EmployerKey] = '2') AND									-- 2	==	Dental
				(OPT.[Employerkey] IN ('3', '4'))								-- 3	==	QCD Dental Scheduled
																				-- 4	==	QCD Discount Dental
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
			WHEN 1 THEN 'Error There was a Problem performing the DataOutNorthsideQCDSubscriber Extract'
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
