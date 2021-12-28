create procedure stage.sp_DATAOUT_Northside_C05_SBS
										(	
										@intEmployersID 	as int, 
										@intJobsID 			as int,
										@intFileLoadLogID	as int
										)

AS

/******************************************************************
Purpose :   This will Populate The DataOutNorthsideC05SBS table

Inputs  :   EmployersID			@mapEmployersId 
			JobID				@mapJobsId 
			intFileLoadLogID	@intFileLoadLogID
		
Returns :   None

Authors :	Hung Bui	Created		10/14/2002
			Hung Bui	Modified	11/21/2002
									Changed N/A to 
			R. Collins	Modified	08/24/2005
									Removed TRUNCATE per TD #4018
									Tightened joins to include mapJobsID
*******************************************************************/

DECLARE	@intError		int

DECLARE	@cNA			char(3)
DECLARE	@cSuppLife		char(5)

DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)


/*
	DECLARE @intEmployersID 	int
	DECLARE @intJobsID			int
	DECLARE	@intFileLoadLogID	int
	SET @intEmployersID 		= 24
	SET @intJobsID 				= 247
	SET	@intFileLoadLogID		= -1
*/


SET NOCOUNT ON

SET @cNA = '.00'
SET @cSuppLife = '10.13'

-- Delete the DataOutNorthsideC05SBS Tables
DELETE FROM DataOutNorthsideC05SBS WHERE [mapJobsID] = @intJobsID


/************************************************************
-- Insert new PERSON Data 
************************************************************/
INSERT	INTO DataOutNorthsideC05SBS(
		[mapEmployersID],
		[mapJobsID],
		[mapFileLoadLogID],
		-- [RecordID],
		[PersonsID],
		[PersonsMapperID],
		[DependentsMapperID],
		[MapperID],
		[Prod1OptionsID],
		[Prod2OptionsID],
		[Prod3OptionsID],
		[Prod14OptionsID],
		[Prod19OptionsID],
		[Prod20OptionsID],
		[Prod56OptionsID],
		[MedicalPayPeriodCostPretax],
		[DentalPayPeriodCostPretax],
		[VisionPayPeriodCostPretax],
		[SupplementalLifePayPeriodCostPretax],
		[HealthCarePayPeriodCostPretax],
		[DependentCarePayPeriodCostPretax],
		[SupplementalLifeVolume],
		[SSN],
		[CampusNo],
		[LastName],
		[FirstName],
		[MiddleName],
		[DateOfBirth],
		[eeGenderID],
		[Address],
		[City],
		[State],
		[Zip],
		[PreTaxBenefits],
		[HMOHigh],
		[PPO],
		[HMOLow],
		[CoreHospitalIndemnityPlan],
		[CignaPPO],
		[CignaDMO],
		[QCDDentalScheduled],
		[QCDDiscountDental],
		[ColeVision],
		[SupplementalLife],
		[HealthCareSpendingAccount],
		[DependentCareSpendingAccount],
		[NumberOfPayPeriodInPlanYear],
		[NumberOfMonthsInContract],
		[CoverageBeginDate],
		[CoverageEndDate],
		[ErrorFlag],
		[ActionFlag]
		)
		(
		SELECT	DISTINCT
				P.[mapEmployersID],                                               	-- [mapEmployersID]
				P.[mapJobsID],                                                    	-- [mapJobsID]
				P.[mapFileLoadLogID],                                             	-- [mapFileLoadLogID]
				-- [RecordID],                                                    	-- [RecordID]
				P.[PersonsID],                                                    	-- [PersonsID]
				P.[MapperID],                                              			-- [PersonsMapperID]
				Null,																-- [DependentsMapperID]
				P.[MapperID],                                              			-- [MapperID]
				Null,																-- [Prod1OptionsID]
				Null,																-- [Prod2OptionsID]
				Null,																-- [Prod3OptionsID]
				Null,																-- [Prod14OptionsID]
				Null,																-- [Prod19OptionsID]
				Null,																-- [Prod20OptionsID]
				[Prod56OptionsID] = OPT.[EmployerKey],								-- [Prod56OptionsID]
				Null,																-- [MedicalPayPeriodCostPretax]
				Null,																-- [DentalPayPeriodCostPretax]
				Null,																-- [VisionPayPeriodCostPretax]
				Null,																-- [SupplementalLifePayPeriodCostPretax]
				Null,																-- [HealthCarePayPeriodCostPretax]
				Null,																-- [DependentCarePayPeriodCostPretax]
				Null,																-- [SupplementalLifeVolume]
				P.[SSN],                                                          	-- [SSN]
				OV.[OrgField1ID],                                                	-- [CampusNo]
				P.[LastName],                                                     	-- [LastName]
				P.[FirstName],                                                    	-- [FirstName]
				P.[MiddleName],                                                   	-- [MiddleName]
				CAST(P.[DateOfBirth] AS varchar),                                   -- [DateOfBirth]
				CAST(P.[eeGenderID] AS varchar),                                   	-- [eeGenderID]
				P.[Address],                                                      	-- [Address]
				P.[City],                                                         	-- [City]
				P.[State],                                                        	-- [State]
				P.[Zip],                                                          	-- [Zip]
				Null,																-- [PreTaxBenefits]
				@cNA,                                                      			-- [HMOHigh]
				@cNA,                                                      			-- [PPO]
				@cNA,                                                      			-- [HMOLow]
				@cNA,                                                      			-- [CoreHospitalIndemnityPlan]
				@cNA,                                                      			-- [CignaPPO]
				@cNA,                                                      			-- [CignaDMO]
				@cNA,                                                      			-- [QCDDentalScheduled]
				@cNA,                                                      			-- [QCDDiscountDental]
				@cNA,                                                      			-- [ColeVision]
				@cNA,                                                      			-- [SupplementalLife]
				@cNA,                                                      			-- [HealthCareSpendingAccount]
				@cNA,                                                      			-- [DependentCareSpendingAccount]
				CAST(Pay.[NbOfPayChecks] AS varchar),                               -- [NumberOfPayPeriodInPlanYear]
				OV.[OrgField2ID],                                     				-- [NumberOfMonthsInContract]
				[CoverageBeginDate] = PC.[CoverageBeginDate],                       -- [CoverageBeginDate]
				[CoverageEndDate] = PC.[CoverageEndDate],                           -- [CoverageEndDate]
				Null,                                     							-- [ErrorFlag]
				Null                                     							-- [ActionFlag]

		FROM 	Persons45 AS P
				INNER JOIN camEmployersLocation AS CEL 
					ON CEL.[EmployersLocationID] = P.[EmployersLocationID]
				-- RWC Tightened joins to include mapJobsID  06/23/2005
				INNER JOIN PersonOrgValue45 AS OV
					ON  OV.[mapJobsID] = P.[mapJobsID]								
					AND OV.[PersonsID] = P.[PersonsID]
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
					ON Pay.[EmployersID] = P.[EmployersID]
					AND Pay.[PayCycleID] = P.[PayCycleID]
				
		WHERE 	P.[mapEmployersID] = @intEmployersID
		AND		P.[mapJobsID] = @intJobsID
		AND		CEL.[LocationFlag] = 0												-- Excluding test locations
		AND		CAST(PROD.[EmployerKey] AS int) = 56								-- Premium Tax Sheltering
		AND		CAST(OPT.[EmployerKey] AS int) = 1									-- Not Opt Out
		AND		PC.[CoverageEndDate] IS NULL
	)
		

IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 1
		GOTO 	ERRORHANDLER
	END


-- Medical
UPDATE	DO
SET		[Prod1OptionsID] = OPT.[EmployerKey],								-- [Prod1OptionsID]
		[MedicalPayPeriodCostPretax] =
			CASE
				WHEN PROD.[TaxBasis] = 1 THEN CAST(PC.[PayPeriodCostPre] AS varchar)
				ELSE CAST(PC.[PayPeriodCostPre] + PC.[PayPeriodCostPost] AS varchar)
			END																-- [MedicalPayPeriodCostPretax]

FROM 	DataOutNorthsideC05SBS AS DO
		INNER JOIN Persons45 AS P
			ON P.[MapperID] = DO.[MapperID]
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

WHERE 	P.[mapEmployersID] = @intEmployersID
AND		P.[mapJobsID] = @intJobsID
AND		CEL.[LocationFlag] = 0												-- Excluding test locations
AND		CAST(PROD.[EmployerKey] AS int) = 1									-- Medical


-- Dental
UPDATE	DO
SET		[Prod2OptionsID] = OPT.[EmployerKey],								-- [Prod2OptionsID]
		[DentalPayPeriodCostPretax] =
			CASE
				WHEN PROD.[TaxBasis] = 1 THEN CAST(PC.[PayPeriodCostPre] AS varchar)
				ELSE CAST(PC.[PayPeriodCostPre] + PC.[PayPeriodCostPost] AS varchar)
			END																-- [DentalPayPeriodCostPretax]

FROM 	DataOutNorthsideC05SBS AS DO
		INNER JOIN Persons45 AS P
			ON P.[MapperID] = DO.[MapperID]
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

WHERE 	P.[mapEmployersID] = @intEmployersID
AND		P.[mapJobsID] = @intJobsID
AND		CEL.[LocationFlag] = 0												-- Excluding test locations
AND		CAST(PROD.[EmployerKey] AS int) = 2									-- Dental


-- Vision
UPDATE	DO

SET		[Prod3OptionsID] = OPT.[EmployerKey],								-- [Prod3OptionsID]
		[VisionPayPeriodCostPretax] =
			CASE
				WHEN PROD.[TaxBasis] = 1 THEN CAST(PC.[PayPeriodCostPre] AS varchar)
				ELSE CAST(PC.[PayPeriodCostPre] + PC.[PayPeriodCostPost] AS varchar)
			END																-- [VisionPayPeriodCostPretax]

FROM 	DataOutNorthsideC05SBS AS DO
		INNER JOIN Persons45 AS P
			ON P.[MapperID] = DO.[MapperID]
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

WHERE 	P.[mapEmployersID] = @intEmployersID
AND		P.[mapJobsID] = @intJobsID
AND		CEL.[LocationFlag] = 0												-- Excluding test locations
AND		CAST(PROD.[EmployerKey] AS int) = 3									-- Vision


-- Supplemental Life
UPDATE	DO
SET		[Prod14OptionsID] = OPT.[EmployerKey],								-- [Prod14OptionsID]
		[SupplementalLifePayPeriodCostPretax] =
			CASE
				WHEN PROD.[TaxBasis] = 1 THEN CAST(PC.[PayPeriodCostPre] AS varchar)
				ELSE CAST(PC.[PayPeriodCostPre] + PC.[PayPeriodCostPost] AS varchar)
			END,																-- [SupplementalLifePayPeriodCostPretax]
		[SupplementalLifeVolume] = CAST(PC.[Volume] AS varchar)					-- [SupplementalLifeVolume]

FROM 	DataOutNorthsideC05SBS AS DO
		-- RWC Tightened joins to include mapJobsID  06/23/2005
		INNER JOIN Persons45 AS P
			ON	P.[mapJobsID] 	= DO.[mapJobsID]	 
			AND P.[MapperID] 	= DO.[MapperID]
		INNER JOIN camEmployersLocation AS CEL 
			ON CEL.[EmployersLocationID] = P.[EmployersLocationID]
		INNER JOIN PersonCoverage45 AS PC
			ON  PC.[mapJobsID] = P.[mapJobsID]
			AND PC.[PersonsID] = P.[PersonsID]
		-- End RWC mods 6/23/2005
		INNER JOIN camProducts AS PROD
			ON PROD.[ProductsID] = PC.[ProductsID]
		INNER JOIN camOptions AS OPT
			ON OPT.[ProductsID] = PC.[ProductsID]
			AND OPT.[OptionsID] = PC.[OptionsID]

WHERE 	P.[mapEmployersID] = @intEmployersID
AND		P.[mapJobsID] = @intJobsID
AND		CEL.[LocationFlag] = 0													-- Excluding test locations
AND		CAST(PROD.[EmployerKey] AS int) = 14									-- Supplemental Life


-- Health Care Spending Account
UPDATE	DO
SET		[Prod19OptionsID] = OPT.[EmployerKey],									-- [Prod19OptionsID]
		[HealthCarePayPeriodCostPretax] =
			CASE
				WHEN PROD.[TaxBasis] = 1 THEN CAST(PC.[PayPeriodCostPre] AS varchar)
				ELSE CAST(PC.[PayPeriodCostPre] + PC.[PayPeriodCostPost] AS varchar)
			END

FROM 	DataOutNorthsideC05SBS AS DO
		-- RWC Tightened joins to include mapJobsID  06/23/2005
		INNER JOIN Persons45 AS P
			ON	P.[mapJobsID] 	= DO.[mapJobsID]	 
			AND P.[MapperID] 	= DO.[MapperID]
		INNER JOIN camEmployersLocation AS CEL 
			ON CEL.[EmployersLocationID] = P.[EmployersLocationID]
		INNER JOIN PersonCoverage45 AS PC
			ON  PC.[mapJobsID] = P.[mapJobsID]
			AND PC.[PersonsID] = P.[PersonsID]
		-- End RWC mods 6/23/2005
		INNER JOIN camProducts AS PROD
			ON PROD.[ProductsID] = PC.[ProductsID]
		INNER JOIN camOptions AS OPT
			ON OPT.[ProductsID] = PC.[ProductsID]
			AND OPT.[OptionsID] = PC.[OptionsID]

WHERE 	P.[mapEmployersID] = @intEmployersID
AND		P.[mapJobsID] = @intJobsID
AND		CEL.[LocationFlag] = 0													-- Excluding test locations
AND		CAST(PROD.[EmployerKey] AS int) = 19									-- Health Care Sending Account


-- Dependent Care Spending Account
UPDATE	DO
SET		[Prod20OptionsID] = OPT.[EmployerKey],									-- [Prod20OptionsID]
		[DependentCarePayPeriodCostPretax] =
			CASE
				WHEN PROD.[TaxBasis] = 1 THEN CAST(PC.[PayPeriodCostPre] AS varchar)
				ELSE CAST(PC.[PayPeriodCostPre] + PC.[PayPeriodCostPost] AS varchar)
			END																	-- [DependentCarePayPeriodCostPretax]

FROM 	DataOutNorthsideC05SBS AS DO
		-- RWC Tightened joins to include mapJobsID  06/23/2005
		INNER JOIN Persons45 AS P
			ON	P.[mapJobsID] 	= DO.[mapJobsID]	 
			AND P.[MapperID] 	= DO.[MapperID]
		INNER JOIN camEmployersLocation AS CEL 
			ON CEL.[EmployersLocationID] = P.[EmployersLocationID]
		INNER JOIN PersonCoverage45 AS PC
			ON  PC.[mapJobsID] = P.[mapJobsID]
			AND PC.[PersonsID] = P.[PersonsID]
		-- End RWC mods 6/23/2005
		INNER JOIN camProducts AS PROD
			ON PROD.[ProductsID] = PC.[ProductsID]
		INNER JOIN camOptions AS OPT
			ON OPT.[ProductsID] = PC.[ProductsID]
			AND OPT.[OptionsID] = PC.[OptionsID]

WHERE 	P.[mapEmployersID] = @intEmployersID
AND		P.[mapJobsID] = @intJobsID
AND		CEL.[LocationFlag] = 0													-- Excluding test locations
AND		CAST(PROD.[EmployerKey] AS int) = 20									-- Dependent Care Spending Account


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
			WHEN 1 THEN 'Error There was a Problem performing the DataOutNorthsideC05SBS Extract'
			WHEN 2 THEN 'Error There was a Problem updating data on DataOutNorthsideC05SBS table'
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
