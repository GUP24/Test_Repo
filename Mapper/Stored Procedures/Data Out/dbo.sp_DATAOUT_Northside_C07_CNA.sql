create procedure stage.sp_DATAOUT_Northside_C07_CNA
										(	
										@intEmployersID 	as int, 
										@intJobsID 			as int,
										@intFileLoadLogID	as int
										)

AS

/******************************************************************
Purpose :   This will Populate The DataOutNorthsideC07CNA table

Inputs  :   EmployersID			@mapEmployersId 
			JobID				@mapJobsId 
			intFileLoadLogID	@intFileLoadLogID
		
Returns :   None

Authors :	Hung Bui	Created		11/06/2002

			Thuy Bui	Modified	05/27/2004
									Version 2004.2
									3	TRANS-TYPE           	ALPHA-NUMERIC 	2	‘01’ – new enrollee
									‘01’ – OE file
									‘21’ – Termination
									Active set to “01”
									Terminated set to “21”
									6	DATE-CHANGE          	ALPHA-NUMERIC 	8	Enrollment date.
									Coverage Change Date for Active Enrollees
									Coverage End Date for Terminations
									Format:“MMDDCCYY”
									22	EMPLOYEE DAILY BENEFIT	NUMERIC	3	
									BAFF=1,4 ‘100’ 
									BAFF=2,5 ‘175’
									BAFF=3, 6 ‘250’
									
			R. Collins	Modified	08/24/2005
									Removed TRUNCATE per TD #4018
									Tightened joins to include mapJobsID
*******************************************************************/

DECLARE	@intError		int

DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)

/*
	DECLARE @intEmployersID 	int
	DECLARE @intJobsID			int
	DECLARE	@intFileLoadLogID	int
	SET @intEmployersID 		= 24
	SET @intJobsID 				= 257
	SET	@intFileLoadLogID		= -1
*/


SET NOCOUNT ON

-- Delete the DataOutNorthsideC07CNA Tables
DELETE FROM DataOutNorthsideC07CNA WHERE [mapJobsID] = @intJobsID


/************************************************************
-- Insert new PERSON Data 
************************************************************/
INSERT	INTO DataOutNorthsideC07CNA(
		[mapEmployersID],
		[mapJobsID],
		[mapFileLoadLogID],
		-- [RecordID],
		[PersonsID],
		[PersonsMapperID],
		[DependentsMapperID],
		[MapperID],
		[EmployerNbr],
		[EmployeeID],
		[TransType],
		[RemitAmt],
		[RecordFormat],
		[DateChange],
		[PayrollLocation],
		[EmployeeLocation],
		[FullName],
		[Address],
		[Address2],
		[City],
		[State],
		[Zip],
		[SignField],
		[HireDate],
		[SPSPremAmt],
		[Filler1],
		[DedFrequency],
		[PayPeriodCost],
		[EmployeeElectPlan],
		[EmployeeDailyBenefit],
		[EmployeePlanEffectiveDate],
		[SSN],
		[DateOfBirth],
		[eeGenderID],
		[SpouseName],
		[SpouseDateOfBirth],
		[SpouseeeGenderID],
		[SpouseElectPlan],
		[SpouseDailyBenefit],
		[SPSPlanEffectiveDate],
		[SpouseSSN],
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
				P.[MapperID],                                            		-- [PersonsMapperID]
				Null,															-- [DependentsMapperID]
				P.[MapperID],                                                   -- [MapperID]
				Null,															-- [EmployerNbr]
				P.[SSN],                                                 		-- [EmployeeID]
				-- Null,															-- [TransType]
				[TransType] = 
					CASE
						WHEN PC.[CoverageEndDate] IS NULL THEN '01'
						ELSE '21'
					END,															-- [TransType]
				Null,															-- [RemitAmt]
				'03',															-- [RecordFormat]
				-- Null,															-- [DateChange]
				ISNULL(PC.[CoverageEndDate], PC.[CoverageChangeDate]),			-- [DateChange]
				'001',															-- [PayrollLocation]
				Null,															-- [EmployeeLocation]
				P.[LastName] + ',' + 
				P.[FirstName] + ',' + 
				ISNULL(P.[MiddleName], ''),      								-- [FullName]
				P.[Address],                                                    -- [Address]
				P.[Address2],                                                   -- [Address2]
				P.[City],                                                       -- [City]
				P.[State],                                                      -- [State]
				P.[Zip],                                                        -- [Zip]
				Null,															-- [SignField]
				CAST(P.[HireDate] AS varchar),                                  -- [HireDate]
				Null,															-- [SPSPremAmt]
				Null,															-- [Filler1]
				Pay.[EmployerKey],                                              -- [DedFrequency]
				[PayPeriodCost] =
					CASE
						WHEN PROD.[TaxBasis] = 1 THEN CAST(ABS(PC.[PayPeriodCostPre]) AS varchar)
						ELSE CAST((ABS(PC.[PayPeriodCostPre]) + ABS(PC.[PayPeriodCostPost])) AS varchar)
					END,                                              			-- [PayPeriodCost]
				Null,															-- [EmployeeElectPlan]
				[EmployeeDailyBenefit] = OPT.[EmployerKey],                     -- [EmployeeDailyBenefit]
				CAST(PC.[ProductStartDate] AS varchar),                   		-- [EmployeePlanEffectiveDate]
				P.[SSN],                                                        -- [SSN]
				CAST(P.[DateOfBirth] AS varchar),                               -- [DateOfBirth]
				CAST(P.[eeGenderID] AS varchar),                                -- [eeGenderID]
				Null,															-- [SpouseName]
				Null,															-- [SpouseDateOfBirth]
				Null,															-- [SpouseeeGenderID]
				Null,															-- [SpouseElectPlan]
				Null,															-- [SpouseDailyBenefit]
				Null,															-- [SPSPlanEffectiveDate]
				Null,															-- [SpouseSSN]
				Null,															-- [ErrorFlag]
				Null															-- [ActionFlag]
		FROM 	Persons45 AS P
				INNER JOIN camEmployersLocation AS CEL 
					ON CEL.[EmployersLocationID] = P.[EmployersLocationID]
				-- RWC Tightened joins to include mapJobsID  06/23/2005
				INNER JOIN PersonCoverage45 AS PC
					ON  PC.[mapJobsID] = P.[mapJobsID]
					AND PC.[PersonsID] = P.[PersonsID]
				-- End RWC mods 6/23/2005	
				INNER JOIN camProducts AS PROD
					ON PROD.[ProductsID] = PC.[ProductsID]
				INNER JOIN camOptions AS OPT
					ON OPT.[ProductsID] = PC.[ProductsID]
					AND OPT.[OptionsID] = PC.[OptionsID]
				INNER JOIN camPayCycle AS Pay
					ON Pay.[PayCycleID] = P.[PayCycleID]
		WHERE 	P.[mapEmployersID] = @intEmployersID
		AND		P.[mapJobsID] = @intJobsID
		AND		CEL.[LocationFlag] = 0											-- Exclude test locations
		AND		P.eePersonStatusID = 14											-- Active employee only
		AND		CAST(PROD.[EmployerKey] AS int) = 43							-- Long Term Care product only
		AND		OPT.[OptOutFlag] = 0											-- Non opt out options only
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
			WHEN 1 THEN 'Error There was a Problem performing the DataOutNorthsideC07CNA Employees Extract'
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
