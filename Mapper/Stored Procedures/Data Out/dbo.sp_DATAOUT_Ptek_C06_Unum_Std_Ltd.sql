create procedure stage.sp_DATAOUT_Ptek_C06_Unum_Std_Ltd
										(	
										@intEmployersID 	as int, 
										@intJobsID 			as int
										)

AS

/******************************************************************
Purpose :   This will Populate The DataOutBelcanC05FSAMedicalMutual table

Inputs  :   EmployersID	@mapEmployersId 
			JobID		@mapJobsId 
		
Returns :   None

Authors :	Christopher Richards	11/20/2002
			Thuy Bui				09/17/2003		Modified
													Move code for Header & Trailer to Interface sp
*******************************************************************/

DECLARE	@intError		int
DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)

DECLARE	@varDedcFreq	varchar(255)
DECLARE	@varPayCycle	varchar(255)
DECLARE	@varFirstFeed	varchar(255)
DECLARE	@varSecondFeed	varchar(255)

/*
	DECLARE @intEmployersID 	int
	DECLARE @intJobsID			int
	SET @intEmployersID 		= 1
	SET @intJobsID 				= 146
*/

SET NOCOUNT ON

/*************************************
-- Delete the Ptek Unum Tables
*************************************/
DELETE
FROM	DataOutPtekC06UnumHeader
WHERE	mapJobsID = @intJobsID

DELETE
FROM	DataOutPtekC06UnumEmployeeData
WHERE	mapJobsID = @intJobsID

DELETE
FROM	DataOutPtekC06UnumCoverage
WHERE	mapJobsID = @intJobsID

DELETE
FROM	DataOutPtekC06UnumTrailer
WHERE	mapJobsID = @intJobsID


/************************************************************
-- Insert new PERSON Data 
************************************************************/
INSERT	INTO DataOutPtekC06UnumEmployeeData(
		[mapEmployersID],
		[mapJobsID],
		[mapFileLoadLogID],
		--[RecordID],
		[PersonsID],
		[PersonsMapperID],
		[DependentsMapperID],
		[MapperID],
		[RecordType],
		[CustomerNumber],
		[EmployeeID],
		[EmployeeIDType],
		[EmployeeFirstName],
		[EmployeeMiddleName],
		[EmployeeLastName],
		[StreetAddress1],
		[StreetAddress2],
		[StreetAddress3],
		[City],
		[State],
		[PostalCode],
		[CountryCode],
		[WorkState],
		[DateOfBirth],
		[Gender],
		[MaritalStatus],
		[Occupation],
		[HireDate],
		[EmploymentTerminationDate],
		[EmploymentStatus],
		[WeeklyScheduledWorkHours],
		[DateOfLastSalaryChange],
		[AccommodatesRestrictions],
		[SickPayHours],
		[TaxPayerID],
		[OriginalHireDate],
		[Filler29],
		[ErrorFlag],
		[ActionFlag]
		)
	(SELECT	DISTINCT
			P.[mapEmployersID],                 -- [mapEmployersID]
			P.[mapJobsID],                      -- [mapJobsID]
			P.[mapFileLoadLogID],               -- [mapFileLoadLogID]
			--P.[RecordID],                       -- [RecordID]
			P.[PersonsID],                      -- [PersonsID]
			P.[MapperID],                       -- [PersonsMapperID]
			NULL,	                            -- [DependentsMapperID]
			P.[MapperID],                       -- [MapperID]
			'02',                               -- [RecordType]
			'330948957',                        -- [CustomerNumber]
			P.SSN,                              -- [EmployeeID]
			'SSN',                              -- [EmployeeIDType]
			P.[FirstName],                      -- [EmployeeFirstName]
			P.[MiddleName],                     -- [EmployeeMiddleName]
			P.[LastName],                       -- [EmployeeLastName]
			P.[Address],                        -- [StreetAddress1]
			P.[Address2],                       -- [StreetAddress2]
			NULL,                               -- [StreetAddress3]
			P.[City],                           -- [City]
			P.[State],                          -- [State]
			P.[Zip],                            -- [PostalCode]
			'US',                               -- [CountryCode]
			ISNULL(O6.EmployerKey,''),          -- [WorkState]
			P.[DateOfBirth],                    -- [DateOfBirth]
			P.[eeGenderID],                     -- [Gender]
			P.[eeMaritalStatusID],              -- [MaritalStatus]
			NULL,                               -- [Occupation]
			P.[HireDate],                       -- [HireDate]
			P.[TerminationDate],                -- [EmploymentTerminationDate]
			P.[eePersonStatusID],               -- [EmploymentStatus]
			'04000',                            -- [WeeklyScheduledWorkHours]
			POS.DataChangeDate,    				-- [DateOfLastSalaryChange]
			'Y',                                -- [AccommodatesRestrictions]
			'0',                                -- [SickPayHours]
			P.SSN,                              -- [TaxPayerID]
			P.[AdjustedHireDate],               -- [OriginalHireDate]
			NULL,                               -- [Filler29]
			NULL,                               -- [ErrorFlag]
			NULL                                -- [ActionFlag]
	FROM 	Persons45 AS P
			INNER JOIN PersonOrgValue45		AS POV	ON P.PersonsID = POV.PersonsID
			INNER JOIN PersonCoverage45		AS PC	ON P.PersonsID = PC.PersonsID
			INNER JOIN PersonSalaryValue45	AS POS	ON P.PersonsID = POS.PersonsID
			INNER JOIN camProducts 			AS PROD ON PC.ProductsID = PROD.ProductsID
			LEFT JOIN camOrgFieldsValues31 	AS O6	ON POV.OrgField6ID = O6.OrgFieldID
	WHERE 	P.mapJobsID = @intJobsID
	AND		PROD.EmployerKey IN ('5','6')
	)



INSERT	INTO DataOutPtekC06UnumCoverage(
		[mapEmployersID],
		[mapJobsID],
		[mapFileLoadLogID],
		--[RecordID],
		[PersonsID],
		[PersonsMapperID],
		[DependentsMapperID],
		[MapperID],
		[RecordType],
		[CustomerNumber],
		[EmployeeID],
		[Product],
		[Policy],
		[Division],
		[PolicyEligibilityGroup],
		[Choice],
		[EffectiveDate],
		[CoverageTerminationDate],
		[Earnings],
		[EarningsPeriod],
		[EmployeePostTaxContribution],
		[Filler14],
		[ProductID],
		[ProductEmployerKey],
		[OptionID],
		[OptionEmployerKey],
		[WorkState],
		[ErrorFlag],
		[ActionFlag]
		)
	(SELECT	DISTINCT
			P.[mapEmployersID],                  -- [mapEmployersID]
			P.[mapJobsID],                       -- [mapJobsID]
			P.[mapFileLoadLogID],                -- [mapFileLoadLogID]
			--[RecordID],                        -- [RecordID]
			P.[PersonsID],                       -- [PersonsID]
			P.[MapperID],                        -- [PersonsMapperID]
			NULL,                                -- [DependentsMapperID]
			P.[MapperID],                        -- [MapperID]
			'03',                                -- [RecordType]
			'330948957',                         -- [CustomerNumber]
			P.[SSN],                             -- [EmployeeID]
			PROD.EmployerKey,                    -- [Product]
			PROD.EmployerKey,                    -- [Policy]
			EL.EmployerKey,                      -- [Division]
			'000',                               -- [PolicyEligibilityGroup]
			NULL,                                -- [Choice]
			PC.CoverageBeginDate,                -- [EffectiveDate]
			PC.CoverageEndDate,                  -- [CoverageTerminationDate]
			CAST((CAST(PSV.Salary2Value as money)) as varchar),	-- [Earnings]
			NULL,                                -- [EarningsPeriod]
			'000000',                            -- [EmployeePostTaxContribution]
			NULL,                                -- [Filler14]
			PC.ProductsID,                       -- [ProductID]
			PROD.EmployerKey,                    -- [ProductEmployerKey]
			PC.OptionsID,                        -- [OptionID]
			OPT.EmployerKey,                     -- [OptionEmployerKey]
			ISNULL(O6.EmployerKey,''),           -- [WorkState]
			NULL,                                -- [ErrorFlag]
			NULL                                 -- [ActionFlag]
	FROM 	Persons45 AS P
			INNER JOIN camEmployersLocation AS EL	ON P.EmployersLocationID = EL.EmployersLocationID
			INNER JOIN PersonOrgValue45		AS POV	ON P.PersonsID = POV.PersonsID
			INNER JOIN PersonSalaryValue45 	AS PSV	ON P.PersonsID = PSV.PersonsID
			INNER JOIN PersonCoverage45		AS PC	ON P.PersonsID = PC.PersonsID
			INNER JOIN camProducts 			AS PROD ON PC.ProductsID = PROD.ProductsID
			INNER JOIN camOptions			AS OPT 	ON PC.ProductsID = OPT.ProductsID
													AND PC.OptionsID = OPT.OptionsID
			LEFT JOIN camOrgFieldsValues31 	AS O6	ON POV.OrgField6ID = O6.OrgFieldID
	WHERE 	P.mapJobsID = @intJobsID
	AND		PROD.EmployerKey IN ('5','6')
	)

--Update the Salary
UPDATE	DataOutPtekC06UnumCoverage
SET		[Earnings] = CASE ProductEmployerKey
							WHEN '5' THEN CAST((CAST(Earnings as money)/52) as varchar)
							ELSE CAST((CAST(Earnings as money)/12) as varchar)
							END,
		[EarningsPeriod] = CASE ProductEmployerKey
							WHEN '5' THEN 'WK'
							ELSE 'MO'
							END
WHERE	mapJobsID = @intJobsID							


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
			WHEN 1 THEN 'Error There was a Problem performing the DataOutBelcanC05FSAMedicalMutual Extract.'
			WHEN 2 THEN 'Error There was a Problem Update FSA coverage data.'
			WHEN 3 THEN 'Error There was a Problem Update Dependent FSA coverage data.'
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
