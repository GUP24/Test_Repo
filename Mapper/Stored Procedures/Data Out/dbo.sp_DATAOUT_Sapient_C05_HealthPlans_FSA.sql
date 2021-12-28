create procedure stage.sp_DATAOUT_Sapient_C05_HealthPlans_FSA
										(	
										@intEmployersID 	as int, 
										@intJobsID 			as int,
										@intFileLoadLogID	as int
										)

AS

/******************************************************************
Purpose :   This will Populate The DataOutSapientC05HealthPlansFSA table

Inputs  :   EmployersID	@mapEmployersId 
			JobID		@mapJobsId 
		
Returns :   None

Authors :	Hung Bui	Created		08/14/2002

			Hung Bui	Modified	09/10/2002	
									Only pull non opt out options
									
			Hung Bui	Modified	01/17/2003	
									Only records with CoverageEndDate greater than ProductPlanStartDate

			Hung Bui	Modified	03/28/2003	
									Termed records were not sent
									
			R. Collins	Modified	06/27/2005
									Replaced TRUNC. with Delete (TD #4018)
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
	SET @intJobsID 				= 226
	SET	@intFileLoadLogID		= -1
*/

SET NOCOUNT ON

-- Delete the DataOutSapientC05HealthPlansFSA Tables
DELETE FROM DataOutSapientC05HealthPlansFSA WHERE mapJobsID = @intJobsID


/************************************************************
-- Insert new PERSON Data 
************************************************************/
INSERT INTO DataOutSapientC05HealthPlansFSA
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
		[ProductsID],
		[OptionsID],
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
		[Product],
		[PerPayPeriodDeduction],
		[AnnualDeduction],
		[EventIndicator],
		[EffectiveDate],
		[LifeEvent],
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
				PC.[ProductsID],				-- [ProductsID],
				PC.[OptionsID],					-- [OptionsID],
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
				PROD.[ProductName],				-- [Product],
				CASE PROD.[TaxBasis]	
					WHEN 0 THEN CONVERT(varchar, ABS(PC.[PayPeriodCostPost]))					-- [DeductionAmount] Post tax
					WHEN 1 THEN CONVERT(varchar, (-1 * ABS(PC.[PayPeriodCostPre])))				-- [DeductionAmount] Pre  tax
					WHEN 2 THEN CONVERT(varchar, ABS(PC.[PayPeriodCostPost]))					-- [DeductionAmount] Post tax
					ELSE CONVERT(varchar, PC.[PayPeriodCostPre] + PC.[PayPeriodCostPost])		-- [DeductionAmount] Both
				END,							-- [PerPayPeriodDeduction],
				PC.[GoalAmount],				-- [AnnualDeduction],
				CASE
					WHEN PC.[CoverageEndDate] IS NULL THEN NULL
					ELSE 'Delete'
				END,								-- [EventIndicator] 
				[EffectiveDate] = ISNULL(PC.[CoverageEndDate], PC.[CoverageBeginDate]),			-- [EffectiveDate]
				Null,                           -- [LifeEvent]
				Null,							-- [ErrorFlag],
				CASE
					WHEN PC.[CoverageEndDate] IS NULL THEN NULL
					ELSE 'T'
				END								-- [ActionFlag] 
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
		WHERE 	P.mapJobsID = @intJobsID
		AND 	CEL.LocationFlag = 0
		AND		((CAST(PROD.EmployerKey AS int) = 19) OR				-- 19	==	FSA Medical
				 (CAST(PROD.Employerkey AS int) = 20))					-- 20	==	FSA Dependent
		AND		OPT.OptOutFlag = 0										-- Only pull non opt out options
		AND		(
				(PC.[CoverageEndDate] IS NULL) OR
				(PC.[CoverageEndDate] > PROD.[ProductPlanStartDate])
				)
	)
		

IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 1
		GOTO 	ERRORHANDLER
	END


/************************************************************
-- Insert new DEPENDENT Data 
************************************************************/
INSERT	INTO DataOutSapientC05HealthPlansFSA(
		[mapEmployersID],
		[mapJobsID],
		[mapFileLoadLogID],
		-- [RecordID],
		[PersonsID],
		[PersonsMapperID],
		[DependentsMapperID],
		[MapperID],
		[RecordSource],
		[ProductsID],
		[OptionsID],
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
		[Product],
		[PerPayPeriodDeduction],
		[AnnualDeduction],
		[EventIndicator],
		[EffectiveDate],
		[LifeEvent],
		[ErrorFlag],
		[ActionFlag] 
		)
		(
		SELECT	DISTINCT
				D.[mapEmployersID],                                             -- [mapEmployersID]
				D.[mapJobsID],                                                  -- [mapJobsID]
				D.[mapFileLoadLogID],                                           -- [mapFileLoadLogID]
				-- [RecordID],                                                  -- [RecordID]
				DO.[PersonsID],                                                 -- [PersonsID]
				DO.[MapperID],                                              	-- [PersonsMapperID]
				D.[MapperID],                                           		-- [DependentsMapperID]
				D.[MapperID],                                                   -- [MapperID]
				'D',															-- [RecordSource],
				Null,                                                    		-- [ProductsID],
				Null,                                                    		-- [OptionsID],
				DO.[SSN],                                                       -- [SSN]
				D.[LastName],                                                   -- [LastName]
				D.[FirstName],                                                  -- [FirstName]
				D.[MiddleName],                                              	-- [MiddleInitial]
				D.[DateOfBirth],                                                -- [DateOfBirth]
				D.[eeDependentRelationID],                                      -- [StreetAddress]
				D.[eeGenderID],                                                 -- [StreetAddress2]
				Null,                                                    		-- [City]
				Null,                                                    		-- [State]
				Null,                                                    		-- [Zip]
				Null,                                                    		-- [ProductName]
				Null,                                                    		-- [PerPayPeriodDeduction]
				Null,                                                    		-- [AnnualDeduction]
				Null,                                                    		-- [EventIndicator]
				Null,                                                    		-- [EffectiveDate]
				Null,                                                    		-- [LifeEvent]
				Null,                                                    		-- [ErrorFlag]
				Null                                                    		-- [ActionFlag]
		FROM 	DataOutSapientC05HealthPlansFSA AS DO
				INNER JOIN Dependents45 AS D
					ON D.[mapJobsID] = DO.[mapJobsID]
					AND D.[PersonsID] = DO.[PersonsID]
		WHERE 	DO.mapJobsID = @intJobsID
		AND		D.[IsBeneficiary] IN (2, 3)										-- Don't pull Beneficiary only
		)


IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 2
		GOTO 	ERRORHANDLER
	END


RETURN

ERRORHANDLER:
	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 THEN 'Error There was a Problem performing the DataOutSapientC05HealthPlansFSA Extract.'
			WHEN 2 THEN 'Error There was a Problem performing the DataOutSapientC05HealthPlansFSA Dependent Extract.'
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
