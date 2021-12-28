create procedure stage.sp_DATAOUT_Sapient_C01
										(	
										@intEmployersID 	as int, 
										@intJobsID 			as int,
										@intFileLoadLogID	as int
										)

AS

/******************************************************************
Purpose :   This will Populate The DataOutSapientC01 table

Inputs  :   EmployersID	@mapEmployersId 
			JobID		@mapJobsId 
		
Returns :   None

Authors :	Hung Bui	Created		08/13/2002
			Hung Bui	Modified	10/24/2002
									Removed Opt Out options code
			Hung Bui	Modified	01/09/2003
									Removed Vision
									
			R. Collins	Modified	08/24/2005
									Removed TRUNC.
									Tightened joins to Persons, PersonsCoverage with mapJobsID
									
Notes:		

Sample:

DECLARE		@intEmployersID		int
DECLARE		@intJobsID			int
DECLARE		@intFileLoadLogID	int

SET 		@intEmployersID		= 18
SET			@intJobsID 			= 221
SET			@intFileLoadLogID	= -1

exec 	sp_DATAOUT_Sapient_C01 @intEmployersID, @intJobsID
*******************************************************************/

DECLARE	@intError		int
DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)


/*
	DECLARE @intEmployersID 	int
	DECLARE @intJobsID			int
	DECLARE	@intFileLoadLogID	int
	
	SET @intEmployersID 		= 18
	SET @intJobsID 				= 221
	SET	@intFileLoadLogID		= -1
*/


SET NOCOUNT ON


-- Delete the DataOutSapientC01 Table
DELETE FROM DataOutSapientC01 Where mapJobsID = @intJobsID


/************************************************************
-- Insert new PERSON Data 
************************************************************/
INSERT INTO DataOutSapientC01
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
		[HomePhone],
		[Division],
		[DateOfHire],
		[Gender],
		[MaritalStatus],
		[MedicalProduct],
		[DentalProduct],
		[VisionProduct],
		[MedicalCoverageTier],
		[DentalCoverageTier],
		[VisionCoverageTier],
		[MedicalStartDate],
		[MedicalStopDate],
		[DentalStartDate],
		[DentalStopDate],
		[VisionStartDate],
		[VisionStopDate],
		[EventIndicator],
		[ErrorFlag],
		[ActionFlag] 
	)
	(
		SELECT 	DISTINCT
				@intEmployersID,				-- [mapEmployersID],
				@intJobsID,						-- [mapJobsID],
				@intFileLoadLogID,				-- [mapFileLoadLogID],
												-- [RecordID],
				P.[PersonsID],					-- [PersonsID],
				P.[MapperID],					-- [PersonsMapperID],
				Null,							-- [DependentsMapperID],
				P.[MapperID],					-- [MapperID],
				'P',							-- [RecordSource],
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
				P.[HomePhone],					-- [HomePhone],
				P.[Department],					-- [Division],
				P.[HireDate],					-- [DateOfHire],
				G.[GenderName],					-- [Gender],
				MS.[MaritalStatusName],			-- [MaritalStatus],
				Null,							-- [MedicalProduct],
				Null,							-- [DentalProduct],
				Null,							-- [VisionProduct],
				Null,							-- [MedicalCoverageTier],
				Null,							-- [DentalCoverageTier],
				Null,							-- [VisionCoverageTier],
				Null,							-- [MedicalStartDate],
				Null,							-- [MedicalStopDate],
				Null,							-- [DentalStartDate],
				Null,							-- [DentalStopDate],
				Null,							-- [VisionStartDate],
				Null,							-- [VisionStopDate],
				Null,							-- [EventIndicator],
				Null,							-- [ErrorFlag],
				Null 							-- [ActionFlag] 
		FROM 	Persons45 AS P
				INNER JOIN camEmployersLocation AS CEL 
					ON CEL.[EmployersLocationID] = P.[EmployersLocationID]
				INNER JOIN PersonCoverage45 AS PC
					ON	PC.[mapJobsID] = P.[mapJobsID]
					AND PC.[PersonsID] = P.[PersonsID]
				INNER JOIN camProducts AS PROD
					ON PROD.[ProductsID] = PC.[ProductsID]
				INNER JOIN camOptions AS OPT
					ON OPT.[ProductsID] = PC.[ProductsID]
					AND OPT.[OptionsID] = PC.[OptionsID]
				INNER JOIN cameeGender AS G
					ON G.[eeGenderID] = P.[eeGenderID]
				INNER JOIN cameeMaritalStatus AS MS
					ON MS.[eeMaritalStatusID] = P.[eeMaritalStatusID]
		WHERE 	P.mapJobsID = @intJobsID
		AND		(
				(
				(CAST(PROD.EmployerKey AS int) = 1) AND					-- 1	==	Medical
				(CAST(OPT.Employerkey AS int) = 2)						-- 2	==	Health Plans PPO
				)
		OR		(
				(CAST(PROD.EmployerKey AS int) = 2) AND					-- 2	==	Dental
				(CAST(OPT.Employerkey AS int) = 1) 						-- 1	==	Health Plans Dental
				)
/*		OR		(
				(CAST(PROD.EmployerKey AS int) = 3) AND					-- 3	==	Vision
				(CAST(OPT.Employerkey AS int) = 1) 						-- 1	==	Eye Care Plan of America
				)
*/				)
	)
		

/************************************************************
-- Update PERSON Medical Coverage Data 
************************************************************/
UPDATE	DO
SET		[MedicalProduct] = OPT.[OptionName],
		[MedicalCoverageTier] = CL.[CoverageLevelDescription],
		[MedicalStartDate] = PC.[CoverageBeginDate],
		[MedicalStopDate] = PC.[CoverageEndDate]
FROM	DataOutSapientC01 AS DO
		INNER JOIN Persons45 AS P
			ON P.[MapperID] = DO.[PersonsMapperID]
		INNER JOIN PersonCoverage45 AS PC
			ON	PC.[mapJobsID] = P.[mapJobsID]
			AND PC.[PersonsID] = P.[PersonsID]
		INNER JOIN camProducts AS PROD
			ON PROD.[ProductsID] = PC.[ProductsID]
		INNER JOIN camOptions AS OPT
			ON OPT.[ProductsID] = PC.[ProductsID]
			AND OPT.[OptionsID] = PC.[OptionsID]
		INNER JOIN cameeCoverageLevels AS CL
			ON ISNULL(CL.[eeCoverageLevelsID], 0) = ISNULL(PC.[eeCoverageLevelsID], 0)
WHERE 	P.mapJobsID = @intJobsID
AND		(
		(CAST(PROD.EmployerKey AS int) = 1) AND					-- 1	==	Medical
		(CAST(OPT.Employerkey AS int) = 2)						-- 2	==	Health Plans PPO
		)


/************************************************************
-- Update PERSON Dental Coverage Data 
************************************************************/
UPDATE	DO
SET		[DentalProduct] = OPT.[OptionName],
		[DentalCoverageTier] = CL.[CoverageLevelDescription],
		[DentalStartDate] = PC.[CoverageBeginDate],
		[DentalStopDate] = PC.[CoverageEndDate]
FROM	DataOutSapientC01 AS DO
		INNER JOIN Persons45 AS P
			ON P.[MapperID] = DO.[PersonsMapperID]
		INNER JOIN PersonCoverage45 AS PC
			ON	PC.[mapJobsID] = P.[mapJobsID]
			AND PC.[PersonsID] = P.[PersonsID]
		INNER JOIN camProducts AS PROD
			ON PROD.[ProductsID] = PC.[ProductsID]
		INNER JOIN camOptions AS OPT
			ON OPT.[ProductsID] = PC.[ProductsID]
			AND OPT.[OptionsID] = PC.[OptionsID]
		INNER JOIN cameeCoverageLevels AS CL
			ON ISNULL(CL.[eeCoverageLevelsID], 0) = ISNULL(PC.[eeCoverageLevelsID], 0)
WHERE 	P.mapJobsID = @intJobsID
AND		(
		(CAST(PROD.EmployerKey AS int) = 2) AND					-- 2	==	Dental
		(CAST(OPT.Employerkey AS int) = 1) 						-- 1	==	Health Plans Dental
		)


/************************************************************
-- Update PERSON Vision Coverage Data 
************************************************************/
/*
UPDATE	DO
SET		[VisionProduct] = OPT.[OptionName],
		[VisionCoverageTier] = CL.[CoverageLevelDescription],
		[VisionStartDate] = PC.[CoverageBeginDate],
		[VisionStopDate] = PC.[CoverageEndDate]
FROM	DataOutSapientC01 AS DO
		INNER JOIN Persons45 AS P
			ON P.[MapperID] = DO.[PersonsMapperID]
		INNER JOIN PersonCoverage45 AS PC
			ON	PC.[mapJobsID] = P.[mapJobsID]
			AND PC.[PersonsID] = P.[PersonsID]
		INNER JOIN camProducts AS PROD
			ON PROD.[ProductsID] = PC.[ProductsID]
		INNER JOIN camOptions AS OPT
			ON OPT.[ProductsID] = PC.[ProductsID]
			AND OPT.[OptionsID] = PC.[OptionsID]
		INNER JOIN cameeCoverageLevels AS CL
			ON ISNULL(CL.[eeCoverageLevelsID], 0) = ISNULL(PC.[eeCoverageLevelsID], 0)
WHERE 	P.mapJobsID = @intJobsID
AND		(
		(CAST(PROD.EmployerKey AS int) = 3) AND					-- 3	==	Vision
		(CAST(OPT.Employerkey AS int) = 1) 						-- 1	==	Eye Care Plan of America
		)
*/


/************************************************************
-- Insert new DEPENDENT Data 
************************************************************/
INSERT INTO DataOutSapientC01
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
		[HomePhone],
		[Division],
		[DateOfHire],
		[Gender],
		[MaritalStatus],
		[MedicalProduct],
		[DentalProduct],
		[VisionProduct],
		[MedicalCoverageTier],
		[DentalCoverageTier],
		[VisionCoverageTier],
		[MedicalStartDate],
		[MedicalStopDate],
		[DentalStartDate],
		[DentalStopDate],
		[VisionStartDate],
		[VisionStopDate],
		[EventIndicator],
		[ErrorFlag],
		[ActionFlag] 
	)
	(
		SELECT 	DISTINCT
				@intEmployersID,				-- [mapEmployersID],
				@intJobsID,						-- [mapJobsID],
				@intFileLoadLogID,				-- [mapFileLoadLogID],
												-- [RecordID],
				P.[PersonsID],					-- [PersonsID],
				P.[MapperID],					-- [PersonsMapperID],
				D.[MapperID],					-- [DependentsMapperID],
				D.[MapperID],					-- [MapperID],
				'D',							-- [RecordSource],
				P.[SSN],						-- [SSN],
				D.[LastName],					-- [LastName],
				D.[FirstName],					-- [FirstName],
				D.[MiddleName],					-- [MiddleInitial],
				D.[DateOfBirth],				-- [DateOfBirth],
				Null,							-- [StreetAddress],
				Null,							-- [StreetAddress2],
				Null,							-- [City],
				Null,							-- [State],
				Null,							-- [Zip],
				Null,							-- [HomePhone],
				Null,							-- [Division],
				Null,							-- [DateOfHire],
				G.[GenderName],					-- [Gender],
				MS.[MaritalStatusName],			-- [MaritalStatus],
				Null,							-- [MedicalProduct],
				Null,							-- [DentalProduct],
				Null,							-- [VisionProduct],
				Null,							-- [MedicalCoverageTier],
				Null,							-- [DentalCoverageTier],
				Null,							-- [VisionCoverageTier],
				Null,							-- [MedicalStartDate],
				Null,							-- [MedicalStopDate],
				Null,							-- [DentalStartDate],
				Null,							-- [DentalStopDate],
				Null,							-- [VisionStartDate],
				Null,							-- [VisionStopDate],
				Null,							-- [EventIndicator],
				Null,							-- [ErrorFlag],
				Null 							-- [ActionFlag] 
		FROM 	Persons45 AS P
				INNER JOIN camEmployersLocation AS CEL 
					ON CEL.EmployersLocationID = P.EmployersLocationID
				INNER JOIN PersonCoverage45 AS PC
					ON	PC.[mapJobsID] = P.[mapJobsID]
					AND PC.[PersonsID] = P.[PersonsID]
				INNER JOIN camProducts AS PROD
					ON PROD.ProductsID = PC.ProductsID
				INNER JOIN camOptions AS OPT
					ON OPT.ProductsID = PC.ProductsID
					AND OPT.OptionsID = PC.OptionsID
				INNER JOIN Dependents45 AS D
					ON D.PersonsID = PC.PersonsID
				INNER JOIN DependentCoverage45 AS DC
					ON DC.DependentsID = D.DependentsID
					AND DC.PersonsCoverageID = PC.PersonsCoverageID
				INNER JOIN cameeGender AS G
					ON G.[eeGenderID] = D.[eeGenderID]
				INNER JOIN cameeMaritalStatus AS MS
					ON MS.[eeMaritalStatusID] = D.[eeMaritalStatusID]
		WHERE 	P.mapJobsID = @intJobsID
		AND		(
				(
				(CAST(PROD.EmployerKey AS int) = 1) AND					-- 1	==	Medical
				(CAST(OPT.Employerkey AS int) = 2)						-- 2	==	Health Plans PPO
				)
		OR		(
				(CAST(PROD.EmployerKey AS int) = 2) AND					-- 2	==	Dental
				(CAST(OPT.Employerkey AS int) = 1) 						-- 1	==	Health Plans Dental
				)
/*		OR		(
				(CAST(PROD.EmployerKey AS int) = 3) AND					-- 3	==	Vision
				(CAST(OPT.Employerkey AS int) = 1) 						-- 1	==	Eye Care Plan of America
				)
*/				)
	)
		

/************************************************************
-- Update DEPENDENT Medical Coverage Data 
************************************************************/
UPDATE	DO
SET		[MedicalProduct] = OPT.[OptionName],
		[MedicalCoverageTier] = DR.[RelationShipName],
		[MedicalStartDate] = DC.[CoverageBeginDate],
		[MedicalStopDate] = DC.[CoverageEndDate]
FROM	DataOutSapientC01 AS DO
		INNER JOIN PersonCoverage45 AS PC
			ON	PC.[mapJobsID] = DO.[mapJobsID]
			AND PC.[PersonsID] = DO.[PersonsID]
		INNER JOIN camProducts AS PROD
			ON PROD.[ProductsID] = PC.[ProductsID]
		INNER JOIN camOptions AS OPT
			ON OPT.[ProductsID] = PC.[ProductsID]
			AND OPT.[OptionsID] = PC.[OptionsID]
		INNER JOIN Dependents45 AS D
			ON D.[PersonsID] = DO.[PersonsID]
			AND D.[MapperID] = DO.[DependentsMapperID]
		INNER JOIN DependentCoverage45 AS DC
			ON DC.[DependentsID] = D.[DependentsID]
			AND DC.[PersonsCoverageID] = PC.[PersonsCoverageID]
		INNER JOIN cameeDependentRelation AS DR
			ON ISNULL(DR.[eeDependentRelationID], 0) = ISNULL(D.[eeDependentRelationID], 0)
WHERE 	DO.mapJobsID = @intJobsID
AND		(
		(CAST(PROD.EmployerKey AS int) = 1) AND					-- 1	==	Medical
		(CAST(OPT.Employerkey AS int) = 2)						-- 2	==	Health Plans PPO
		)


/************************************************************
-- Update DEPENDENT Dental Coverage Data 
************************************************************/
UPDATE	DO
SET		[DentalProduct] = OPT.[OptionName],
		[DentalStartDate] = DC.[CoverageBeginDate],
		[DentalStopDate] = DC.[CoverageEndDate]
FROM	DataOutSapientC01 AS DO
		INNER JOIN PersonCoverage45 AS PC
			ON	PC.[mapJobsID] = DO.[mapJobsID]
			AND PC.[PersonsID] = DO.[PersonsID]
		INNER JOIN camProducts AS PROD
			ON PROD.[ProductsID] = PC.[ProductsID]
		INNER JOIN camOptions AS OPT
			ON OPT.[ProductsID] = PC.[ProductsID]
			AND OPT.[OptionsID] = PC.[OptionsID]
		INNER JOIN Dependents45 AS D
			ON D.[PersonsID] = DO.[PersonsID]
			AND D.[MapperID] = DO.[DependentsMapperID]
		INNER JOIN DependentCoverage45 AS DC
			ON DC.[DependentsID] = D.[DependentsID]
			AND DC.[PersonsCoverageID] = PC.[PersonsCoverageID]
		INNER JOIN cameeDependentRelation AS DR
			ON ISNULL(DR.[eeDependentRelationID], 0) = ISNULL(D.[eeDependentRelationID], 0)
WHERE 	DO.mapJobsID = @intJobsID
AND		(
		(CAST(PROD.EmployerKey AS int) = 2) AND					-- 2	==	Dental
		(CAST(OPT.Employerkey AS int) = 1) 						-- 1	==	Health Plans Dental
		)


/************************************************************
-- Update DEPENDENT Vision Coverage Data 
************************************************************/
/*
UPDATE	DO
SET		[VisionProduct] = OPT.[OptionName],
		[VisionStartDate] = DC.[CoverageBeginDate],
		[VisionStopDate] = DC.[CoverageEndDate]
FROM	DataOutSapientC01 AS DO
		INNER JOIN PersonCoverage45 AS PC
			ON	PC.[mapJobsID] = DO.[mapJobsID]
			AND PC.[PersonsID] = DO.[PersonsID]
		INNER JOIN camProducts AS PROD
			ON PROD.[ProductsID] = PC.[ProductsID]
		INNER JOIN camOptions AS OPT
			ON OPT.[ProductsID] = PC.[ProductsID]
			AND OPT.[OptionsID] = PC.[OptionsID]
		INNER JOIN Dependents45 AS D
			ON D.[PersonsID] = DO.[PersonsID]
			AND D.[MapperID] = DO.[DependentsMapperID]
		INNER JOIN DependentCoverage45 AS DC
			ON DC.[DependentsID] = D.[DependentsID]
			AND DC.[PersonsCoverageID] = PC.[PersonsCoverageID]
		INNER JOIN cameeDependentRelation AS DR
			ON ISNULL(DR.[eeDependentRelationID], 0) = ISNULL(D.[eeDependentRelationID], 0)
WHERE 	DO.mapJobsID = @intJobsID
AND		(
		(CAST(PROD.EmployerKey AS int) = 3) AND					-- 3	==	Vision
		(CAST(OPT.Employerkey AS int) = 1) 						-- 1	==	Eye Care Plan of America
		)
*/


IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 1
		GOTO 	ERRORHANDLER
	END


RETURN


ERRORHANDLER:
SELECT @varSPName = OBJECT_NAME(@@PROCID)



	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 THEN 'Error There was a Problem performing the DataOut BAFF 4.5 Extract'
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
