create procedure stage.sp_DATAOUT_ICW_C04_Barney_FSA
										(	
										@intEmployersID 	as int, 
										@intJobsID 			as int,
										@intFileLoadLogID	as int
										)

AS

/******************************************************************
Purpose :   This will Populate The DataOutICWC04BarneyFSA table

Inputs  :   EmployersID	@mapEmployersId 
			JobID		@mapJobsId 
		
Returns :   None

Authors :	Hung Bui	Created		12/02/2002
*******************************************************************/

DECLARE	@intError		int
DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)


/*
	DECLARE @intEmployersID 	int
	DECLARE @intJobsID			int
	DECLARE	@intFileLoadLogID	int
	SET @intEmployersID 		= 25
	SET @intJobsID 				= 277
	SET	@intFileLoadLogID		= -1
*/

SET NOCOUNT ON

-- Delete the DataOutICWC04BarneyFSA Tables
DELETE
FROM	DataOutICWC04BarneyFSA
WHERE	mapJobsID = @intJobsID


/************************************************************
-- Insert new PERSON Data 
************************************************************/
INSERT INTO DataOutICWC04BarneyFSA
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
		[CoverageBeginDate],
		[CoverageEndDate],
		[EmployeeSSN],
		[Relationship],
		[LastName],
		[FirstName],
		[MiddleInitial],
		[DateOfBirth],
		[Address],
		[Address2],
		[City],
		[State],
		[Zip],
		[Product],
		[PerPayPeriodDeduction],
		[AnnualDeduction],
		[EventIndicator],
		[ErrorFlag],
		[ActionFlag] 
		)
		(
		SELECT 	
				@intEmployersID,										-- [mapEmployersID],
				@intJobsID,												-- [mapJobsID],
				@intFileLoadLogID,										-- [mapFileLoadLogID],
																		-- [RecordID],
				P.[PersonsID],											-- [PersonsID],
				P.[MapperID],											-- [PersonsMapperID],
				Null,													-- [DependentsMapperID],
				P.[MapperID],											-- [MapperID],
				'P',													-- [RecordSource],
				PC.[ProductsID],										-- [ProductsID],
				PC.[OptionsID],											-- [OptionsID],
				PC.[CoverageBeginDate],									-- [CoverageBeginDate],
				PC.[CoverageEndDate],									-- [CoverageEndDate],
				P.[SSN],												-- [EmployeeSSN],
				'Employee',												-- [Relationship],
				P.[LastName],											-- [LastName],
				P.[FirstName],											-- [FirstName],
				P.[MiddleName],											-- [MiddleInitial],
				CAST(P.[DateOfBirth] AS varchar),						-- [DateOfBirth],
				P.[Address],											-- [Address],
				P.[Address2],											-- [Address2],
				P.[City],												-- [City],
				P.[State],												-- [State],
				P.[Zip],												-- [Zip],
				PROD.[EmployerKey],										-- [Product],
				CASE PROD.[TaxBasis]	
					WHEN 0 THEN CONVERT(varchar, ABS(PC.[PayPeriodCostPost]))					-- [DeductionAmount] Post tax
					WHEN 1 THEN CONVERT(varchar, (-1 * ABS(PC.[PayPeriodCostPre])))				-- [DeductionAmount] Pre  tax
					WHEN 2 THEN CONVERT(varchar, ABS(PC.[PayPeriodCostPost]))					-- [DeductionAmount] Post tax
					ELSE CONVERT(varchar, PC.[PayPeriodCostPre] + PC.[PayPeriodCostPost])		-- [DeductionAmount] Both
				END,							-- [PerPayPeriodDeduction],
				PC.[GoalAmount],				-- [AnnualDeduction],
				Null,							-- [EventIndicator],
				Null,							-- [ErrorFlag],
				Null 							-- [ActionFlag] 
		FROM 	Persons45 AS P
				INNER JOIN camEmployersLocation AS CEL 
					ON CEL.EmployersLocationID = P.EmployersLocationID
				INNER JOIN PersonCoverage45 AS PC
					ON PC.PersonsID = P.PersonsID
				INNER JOIN camProducts AS PROD
					ON PROD.ProductsID = PC.ProductsID
				INNER JOIN camOptions AS OPT
					ON OPT.ProductsID = PC.ProductsID
					AND OPT.OptionsID = PC.OptionsID
		WHERE 	P.mapJobsID = @intJobsID
		AND 	CEL.LocationFlag = 0
		AND		((CAST(PROD.EmployerKey AS int) = 19) OR				-- 19	==	Medical FSA 
				 (CAST(PROD.Employerkey AS int) = 20))					-- 20	==	Dependent FSA 
		AND		OPT.OptOutFlag = 0										-- Only pull non opt out options
		)
		

IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 1
		GOTO 	ERRORHANDLER
	END


/************************************************************
-- Insert new DEPENDENT Data 
************************************************************/
INSERT	INTO DataOutICWC04BarneyFSA(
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
		[CoverageBeginDate],
		[CoverageEndDate],
		[EmployeeSSN],
		[Relationship],
		[LastName],
		[FirstName],
		[MiddleInitial],
		[DateOfBirth],
		[Address],
		[Address2],
		[City],
		[State],
		[Zip],
		[Product],
		[PerPayPeriodDeduction],
		[AnnualDeduction],
		[EventIndicator],
		[ErrorFlag],
		[ActionFlag] 
		)
		(
		SELECT	DISTINCT
				D.[mapEmployersID],                                             -- [mapEmployersID]
				D.[mapJobsID],                                                  -- [mapJobsID]
				D.[mapFileLoadLogID],                                           -- [mapFileLoadLogID]
				-- [RecordID],                                                  -- [RecordID]
				P.[PersonsID],                                                  -- [PersonsID]
				P.[MapperID],                                              		-- [PersonsMapperID]
				D.[MapperID],                                           		-- [DependentsMapperID]
				D.[MapperID],                                                   -- [MapperID]
				'D',															-- [RecordSource],
				Null,                                                    		-- [ProductsID],
				Null,                                                    		-- [OptionsID],
				PC.[CoverageBeginDate],											-- [CoverageBeginDate],
				PC.[CoverageEndDate],											-- [CoverageEndDate],
				P.[SSN],                                                        -- [EmployeeSSN]
				D.[eeDependentRelationID],										-- [Relationship],
				D.[LastName],                                                   -- [LastName]
				D.[FirstName],                                                  -- [FirstName]
				D.[MiddleName],                                              	-- [MiddleInitial]
				D.[DateOfBirth],                                                -- [DateOfBirth]
				Null,                                                    		-- [Address]
				Null,                                                    		-- [Address2]
				Null,                                                    		-- [City]
				Null,                                                    		-- [State]
				Null,                                                    		-- [Zip]
				Null,                                                    		-- [ProductName]
				Null,                                                    		-- [PerPayPeriodDeduction]
				Null,                                                    		-- [AnnualDeduction]
				Null,                                                    		-- [EventIndicator]
				Null,                                                    		-- [ErrorFlag]
				Null                                                    		-- [ActionFlag]
		FROM 	Persons45 AS P
				INNER JOIN camEmployersLocation AS CEL 
					ON CEL.EmployersLocationID = P.EmployersLocationID
				INNER JOIN PersonCoverage45 AS PC
					ON PC.PersonsID = P.PersonsID
				INNER JOIN camProducts AS PROD
					ON PROD.ProductsID = PC.ProductsID
				INNER JOIN camOptions AS OPT
					ON OPT.ProductsID = PC.ProductsID
					AND OPT.OptionsID = PC.OptionsID
				INNER JOIN Dependents45 AS D
					ON D.PersonsID = P.PersonsID
		WHERE 	P.mapJobsID = @intJobsID
		AND 	CEL.LocationFlag = 0
		AND		((CAST(PROD.EmployerKey AS int) = 19) OR						-- 19	==	FSA Medical
				 (CAST(PROD.Employerkey AS int) = 20))							-- 20	==	FSA Dependent
		AND		OPT.OptOutFlag = 0												-- Only pull non opt out options
		AND		D.[IsBeneficiary] BETWEEN 2 AND 3								-- Dependent not Beneficiary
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
			WHEN 1 THEN 'Error There was a Problem performing the DataOutICWC04BarneyFSA Extract.'
			WHEN 2 THEN 'Error There was a Problem performing the DataOutICWC04BarneyFSA Dependent Extract.'
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
