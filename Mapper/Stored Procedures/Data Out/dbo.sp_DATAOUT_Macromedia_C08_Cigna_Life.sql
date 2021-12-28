create procedure stage.sp_DATAOUT_Macromedia_C08_Cigna_Life
										(	
										@intEmployersID 	as int, 
										@intJobsID 			as int,
										@intFileLoadLogID	as int
										)

AS

/******************************************************************
Purpose :   This will Populate The DataOutMacromediaC08UnumHeader and Detail tables

Inputs  :   EmployersID	@intEmployersID 
			JobID		@intJobsID 
		
Returns :   None

Authors :	Richard W Collins	Created		2/2/2005

History :	Richard W Collins	Modified	3/1/2005
		 	Rearranged MaintenanceDate to be populated in DO table 
		 	in a seperate Update statement to prevent duplicate records
		 	from being generated.  TD #3364
		 	
		 	Richard W Collins	Modified	3/9/2005
		 	Changed field #28 to pull Salary3Value per TD #3394
		 	
		 	Jason Carden		Modified	7/26/2005	Per Quickbase Item #251
		 	Added logic to Employee address info.
		 	
		 	Richard W Collins	Modified	08/18/2005	
		 	Per TD #4611 modified the logic to pull Product 14 records only to prevent
		 	multiple rows when different events are present on different products.  Products 16,18 are 
		 	dependent on Product 14 per Nuchada.
*******************************************************************/

DECLARE	@intError		int
DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)
DECLARE @intTestMode			int
DECLARE	@intAuditMode			int
DECLARE @intNextYearMode		int
DECLARE @intTrackChanges		int

/*
	DECLARE 	@intEmployersID 		int
	DECLARE 	@intJobsID				int
	DECLARE		@intFileLoadLogID		int
	SET 		@intEmployersID 		= 62
	SET			@intJobsID 				= 641
	SET			@intFileLoadLogID		= -1
*/


SET NOCOUNT ON


--Set the Defaults for these Vars
exec sp_get_ANSI_Job_Prefs	@intEmployersID, 
							@intJobsID,
							@intTestMode 		OUTPUT,
							@intNextYearMode	OUTPUT,
							@intTrackChanges	OUTPUT,
							@intAuditMode		OUTPUT


/*	

	Insert Data into Header Record

*/
--Purge the data for the load
DELETE
FROM	DataOutMacromediaC08CignaLifeHeader
WHERE	mapJobsID = @intJobsID


/************************************************************
--Insert the PERSON Data into  -- DataOutMacromediaC08CignaLifeHeader --
************************************************************/
INSERT	INTO DataOutMacromediaC08CignaLifeHeader(
	[mapEmployersID],
	[mapJobsID],
	[mapFileLoadLogID],
	--[RecordID],
	[PersonsID],
	[SubscriberMapperID],
	[IsSubscriber],
	[PersonsMapperID],
	[DependentsMapperID],
	[MapperID],
	[FileHeaderIdentifier],
	[ClientID],
	[TestIndicator],
	[FileDate],
	[EmployerName],
	[FileMaintenanceReason],
	[FileReasonCode],
	[ProductBAFFCode],
	[OptionBAFFCode],
	[CoverageLevelBAFFCode],
	[AdditionalInformation],
	[CampusProductsID],
	[CampusOptionsID],
	[CampuseeCoverageLevelsID],
	[ProcessOrder],
	[IncludeInFile],
	[ArchiveData],
	[ErrorFlag],
	[ActionFlag]
	)
	(
	SELECT DISTINCT
	@intEmployersID,                                               -- [mapEmployersID]
	@intJobsID,                                                    -- [mapJobsID]
	@intFileLoadLogID,                                             -- [mapFileLoadLogID]
	--RecordID,                                                     -- [RecordID]
	NULL,                                                    -- [PersonsID]
	NULL,                                           -- [SubscriberMapperID]
	NULL,                                                 -- [IsSubscriber]
	NULL,                                              -- [PersonsMapperID]
	NULL,                                           -- [DependentsMapperID]
	NULL,                                                     -- [MapperID]
	'HD',                                         -- [FileHeaderIdentifier]
	'174813634',                                                     -- [ClientID]
	CASE	@intTestMode
			WHEN 0 THEN 'P'
			ELSE 'T'
	END,                                                -- [TestIndicator]
	GetDate(),                                                     -- [FileDate]
	'Macromedia, Inc.',                                                 -- [EmployerName]
	'003',                                        -- [FileMaintenanceReason]
	'00',                                               -- [FileReasonCode]
	NULL,                                              -- [ProductBAFFCode]
	NULL,                                               -- [OptionBAFFCode]
	NULL,                                        -- [CoverageLevelBAFFCode]
	NULL,                                        -- [AdditionalInformation]
	NULL,                                             -- [CampusProductsID]
	NULL,                                              -- [CampusOptionsID]
	NULL,                                     -- [CampuseeCoverageLevelsID]
	NULL,                                                 -- [ProcessOrder]
	1,                                               -- [IncludeInFile]
	1,                                                  -- [ArchiveData]
	NULL,                                                           -- [ErrorFlag]
	NULL                                                            -- [ActionFlag]
	)


--Purge the data in the DataOutMacromediaC08CignaLifeDetail table
DELETE
FROM	DataOutMacromediaC08CignaLifeDetail
WHERE	mapJobsID = @intJobsID


/************************************************************
--Insert the PERSON Data into  -- DataOutMacromediaC08CignaLifeDetail --
************************************************************/
INSERT	INTO DataOutMacromediaC08CignaLifeDetail(
	[mapEmployersID],
	[mapJobsID],
	[mapFileLoadLogID],
	--[RecordID],
	[PersonsID],
	[SubscriberMapperID],
	[IsSubscriber],
	[PersonsMapperID],
	[DependentsMapperID],
	[MapperID],
	[MaintenanceReasonType],
	[MaintenanceReasonCode],
	[MaintenanceDate],
	[BillingLocation],
	[EmployeesWorksiteLocation],
	[EmploymentStatusCode],
	[EmployeeIdentificationNumber],
	[Filler8],
	[EmployeesPINNumber],
	[EmployeeLastName],
	[EmployeeFirstName],
	[EmployeeMiddleName],
	[EmployeeNamePrefix],
	[EmployeeNameSuffix],
	[EmployeeSSN],
	[DateofHire],
	[EmployeeMailAddress1],
	[EmployeeMailAddress2],
	[EmployeeMailCity],
	[EmployeeMailState],
	[EmployeeMailZipCode],
	[EmployeeCountry],
	[EmployeeResidenceState],
	[EmployeeDateofBirth],
	[EmployeeGender],
	[EmployeeMaritalStatus],
	[EmployeeClassCode],
	[EmployeeAnnualSalary],
	[EmployeeSmokerStatus],
	[EmployeePhoneNumber],
	[SpouseMaintenanceReasonType],
	[SpouseMaintenanceReasonCode],
	[SpouseMaintenanceDate],
	[SpouseLastName],
	[SpouseFirstName],
	[SpouseMiddleName],
	[SpouseNamePrefix],
	[SpouseNameSuffix],
	[SpouseSSN],
	[SpouseDateofBirth],
	[SpouseGender],
	[SpouseSmokerStatus],
	[JobTitle],
	[DateofLastChangeinEarnings],
	[PayType],
	[EmployeesUnionNumber],
	[EmployeeDisabilityTypeCode],
	[NumberofProducts],
	[ProductCode],
	[EmployeePreviousAmount],
	[EmployeePreviousSalary],
	[SpousePreviousAmount],
	[ChildPreviousAmount],
	[EmployeeIssuedAmount],
	[EmployeeIssuedSalary],
	[SpouseIssuedAmount],
	[ChildIssuedAmount],
	[EmployeeAppliedAmount],
	[EmployeeAppliedSalaryMultiple],
	[SpouseAppliedAmount],
	[ChildAppliedAmount],
	[EmployeePendingAmount],
	[EmployeePendingSalaryMultiple],
	[SpousePendingAmount],
	[ChildPendingAmount],
	[EmployeeMonthlyCashAccumulationFundAmount],
	[SpouseMonthlyCashAccumulationFundAmount],
	[EmployeeAIOIndicator],
	[EmployeeADDADBIndicator],
	[SpouseADDADBIndicator],
	[EmployeeAPBIndicator],
	[SpouseAPBIndicator],
	[PAIplanoption],
	[ProductBAFFCode],
	[OptionBAFFCode],
	[CoverageLevelBAFFCode],
	[AdditionalInformation],
	[CampusProductsID],
	[CampusOptionsID],
	[CampuseeCoverageLevelsID],
	[ProcessOrder],
	[IncludeInFile],
	[ArchiveData],
	[ErrorFlag],
	[ActionFlag]
	)
	(
	SELECT DISTINCT
	@intEmployersID,                                               -- [mapEmployersID]
	@intJobsID,                                                    -- [mapJobsID]
	@intFileLoadLogID,                                             -- [mapFileLoadLogID]
	--RecordID,                                                     -- [RecordID]
	P.[PersonsID],                                                    -- [PersonsID]
	P.[MapperID],                                           -- [SubscriberMapperID]
	1,                                                 -- [IsSubscriber]
	P.[MapperID],                                              -- [PersonsMapperID]
	NULL,                                           -- [DependentsMapperID]
	P.[MapperID],                                                     -- [MapperID]
	CASE	PC.[eeEventID]
		WHEN 1 THEN '021'   -- 1 ==  New Hire
		ELSE '001'
	END,                                        -- [MaintenanceReasonType]
	CASE	PC.[eeEventID]
		WHEN 1  THEN '42'   -- 1  ==  New Hire
		WHEN 34 THEN '42'   -- 34 ==  New Hire by Admin
		WHEN 57 THEN '20'   -- 57 ==  Rehire *System Event*
		ELSE '25'
	END,                                        -- [MaintenanceReasonCode]
	NULL, --PC.[EventDate],                                              -- [MaintenanceDate]
	'0000',                                              -- [BillingLocation]
	NULL,                                    -- [EmployeesWorksiteLocation]
	CASE	P.[eePersonStatusID]
		WHEN 14 THEN 'AC'  -- 14 == Active
		WHEN 4  THEN 'L1'  -- 4  == Leave of Absense
		WHEN 1  THEN 'TE'  -- 1  == Termination
		WHEN 2  THEN 'DI'  -- 2  == Death
	END,                                         -- [EmploymentStatusCode]
	NULL,                                 -- [EmployeeIdentificationNumber]
	NULL,                                                      -- [Filler8]
	NULL,                                           -- [EmployeesPINNumber]
	P.[LastName],                                             -- [EmployeeLastName]
	P.[FirstName],                                            -- [EmployeeFirstName]
	P.[MiddleName],                                           -- [EmployeeMiddleName]
	NULL,                                           -- [EmployeeNamePrefix]
	NULL,                                           -- [EmployeeNameSuffix]
	P.[SSN],                                                  -- [EmployeeSSN]
	P.[HireDate],                                                   -- [DateofHire]
	[Address] =	(case 
					when P.[state] = 'FC' then '601 Townsend St.'
					when P.[zip] = '99999' then '601 Townsend St.'
					else P.[Address]
					end),   							-- [EmployeeAddressLine1]
	[Address2] = (case 
					when P.[state] = 'FC' then ''
					when P.[zip] = '99999' then ''
					else P.[Address2]
					end),                                      -- [EmployeeAddressLine2]
	[City] =	(case 
					when P.[state] = 'FC' then 'San Francisco'
					when P.[zip] = '99999' then 'San Francisco'
					else P.[City]
					end),                                                -- [EmployeeCity]
	[State] =	(case 
					when P.[state] = 'FC' then 'CA'
					when P.[zip] = '99999' then 'CA'
					else P.[State]
					end),                                               -- [EmployeeState]
	[Zip] =		(case 
					when P.[state] = 'FC' then '94103'
					when P.[zip] = '99999' then '94103'				
					else P.[zip]
					end),                                            -- [EmployeeZipCode]
	'United States',                                              -- [EmployeeCountry]
	P.[State],                                       -- [EmployeeResidenceState]
	P.[DateofBirth],                                          -- [EmployeeDateofBirth]
	CASE	P.[eeGenderID]
		WHEN 2 THEN 'F'
		ELSE 'M'
	END,                                               -- [EmployeeGender]
	CASE	P.[eeMaritalStatusID]
		WHEN 3 THEN 'D'  -- 3 == Divorce
		WHEN 1 THEN 'I'  -- 1 == Single
		WHEN 5 THEN 'K'  -- 5 == Windowed
		WHEN 0 THEN 'K'  -- 0 == Unknown
		WHEN 2 THEN 'M'  -- 2 == Married
		WHEN 4 THEN 'S'  -- 4 == Separated
		WHEN 6 THEN 'X'  -- 6 == Legally Seperated
	END,                                        -- [EmployeeMaritalStatus]
	'001',                                            -- [EmployeeClassCode]
	PSV.[Salary3Value],                                         -- [EmployeeAnnualSalary]
	'U',                                         -- [EmployeeSmokerStatus]
	P.[HomePhone],                                          -- [EmployeePhoneNumber]
	CASE	PC.[eeEventID]
		WHEN 1 THEN '021'   -- 1 ==  New Hire
		ELSE '001'
	END,                                              -- [SpouseMaintenanceReasonType]
	CASE	PC.[eeEventID]
		WHEN 11 THEN '01'   -- 11 ==  Divorce
		ELSE '25'
	END,                             -- [SpouseMaintenanceReasonCode]
	NULL,-- PC.[EventDate],                                        -- [SpouseMaintenanceDate]
	NULL,                                               -- [SpouseLastName]
	NULL,                                              -- [SpouseFirstName]
	NULL,                                             -- [SpouseMiddleName]
	NULL,                                             -- [SpouseNamePrefix]
	NULL,                                             -- [SpouseNameSuffix]
	NULL,                                                    -- [SpouseSSN]
	NULL,                                            -- [SpouseDateofBirth]
	NULL,                                                 -- [SpouseGender]
	'U',                                           -- [SpouseSmokerStatus]
	P.[Title],                                                     -- [JobTitle]
	PSV.[DataChangeDate],                                   -- [DateofLastChangeinEarnings]
	NULL,                                                      -- [PayType]
	NULL,                                         -- [EmployeesUnionNumber]
	'4',                                   -- [EmployeeDisabilityTypeCode]
	'01',                                             -- [NumberofProducts]
	'AC',                                                  -- [ProductCode]
	'000000000',                                       -- [EmployeePreviousAmount]
	'000000000',                                       -- [EmployeePreviousSalary]
	'000000000',                                         -- [SpousePreviousAmount]
	'000000000',                                          -- [ChildPreviousAmount]
	'000000000',                                         -- [EmployeeIssuedAmount]
	'000000000',                                         -- [EmployeeIssuedSalary]
	'000000000',                                           -- [SpouseIssuedAmount]
	'000000000',                                            -- [ChildIssuedAmount]
	'000000000',                                        -- [EmployeeAppliedAmount]
	'0000',                               -- [EmployeeAppliedSalaryMultiple]
	'000000000',                                          -- [SpouseAppliedAmount]
	'000000000',                                           -- [ChildAppliedAmount]
	'000000000',                                        -- [EmployeePendingAmount]
	'0000',                                -- [EmployeePendingSalaryMultiple]
	'000000000',                                          -- [SpousePendingAmount]
	'000000000',                                           -- [ChildPendingAmount]
	'000000000',                    -- [EmployeeMonthlyCashAccumulationFundAmount]
	'000000000',                      -- [SpouseMonthlyCashAccumulationFundAmount]
	NULL,                                         -- [EmployeeAIOIndicator]
	NULL,                                      -- [EmployeeADDADBIndicator]
    NULL,                                        -- [SpouseADDADBIndicator]
	NULL,                                         -- [EmployeeAPBIndicator]
	NULL,                                           -- [SpouseAPBIndicator]
	NULL,                                               -- [PAIplanoption]
	NULL,                     -- [ProductBAFFCode]
	NULL,                                              -- [OptionBAFFCode]
	NULL,                                        -- [CoverageLevelBAFFCode]
	NULL,                                       -- [AdditionalInformation]
	NULL,                                             -- [CampusProductsID]
	NULL,                                             -- [CampusOptionsID]
	NULL,                                    -- [CampuseeCoverageLevelsID]
	NULL,                                                 -- [ProcessOrder]
	1,                                                -- [IncludeInFile]
	1,                                                  -- [ArchiveData]
	NULL,                                                           -- [ErrorFlag]
	NULL                                                            -- [ActionFlag]
	FROM 	Persons50 P 
	INNER JOIN camEmployersLocation AS EL 	ON 	EL.[EmployersID] = P.[EmployersID]
						AND	EL.[EmployersLocationID] = P.[EmployersLocationID]
	INNER JOIN PersonSalaryValue50	AS PSV	ON	P.[PersonsID] = PSV.[PersonsID]		
						AND	P.[mapJobsID]= PSV.[mapJobsID]
--	INNER JOIN ConsolidatedPendingPersCoverage50 	AS PC	ON 	PC.[EmployersID] = P.[EmployersID]
	INNER JOIN PersonCoverage50 	AS PC	ON 	PC.[EmployersID] = P.[EmployersID]
						AND	PC.[PersonsID] = P.[PersonsID]
						AND	PC.[mapJobsID] = P.[mapJobsID]
	INNER JOIN camProducts 		AS PROD ON 	PROD.[EmployersID] = PC.[EmployersID]
						AND	PROD.[ProductsID] = PC.[ProductsID]
	INNER JOIN camOptions 		AS OPT	ON 	OPT.[EmployersID] = PC.[EmployersID]	
						AND 	OPT.[ProductsID] = PC.[ProductsID]
						AND 	OPT.[OptionsID] = PC.[OptionsID]
	INNER JOIN PersonOrgValue50 	AS ORG	ON 	ORG.[EmployersID] = P.[EmployersID]
						AND	ORG.[PersonsID] = P.[PersonsID]
	INNER JOIN camOrgFieldsValues31 AS CORG	ON	CORG.[EmployersID] = ORG.[EmployersID]
						AND	CORG.[OrgFieldID] = ORG.[OrgField1ID]

	WHERE 	P.mapJobsID = @intJobsID
--	AND		CAST(PROD.EmployerKey AS int) in (14,16,18)
	AND		CAST(PROD.EmployerKey AS int)  = 14
	AND		CAST(OPT.Employerkey AS int) <> 99
	)			 
	

/************************************************************
-- 		Update Maintenance Date
************************************************************/

UPDATE	DO
SET		[MaintenanceDate] = PC.[EventDate]
FROM 	DataOutMacromediaC08CignaLifeDetail AS DO
INNER JOIN PersonCoverage50 	AS PC
										ON 	PC.PersonsID 				= DO.PersonsID
										AND	PC.EmployersID 				= DO.mapEmployersID
										AND	PC.[mapJobsID] 				= DO.[mapJobsID]
INNER JOIN camProducts 			AS PROD ON 	PROD.[EmployersID] 			= PC.[EmployersID]
										AND	PROD.[ProductsID] 			= PC.[ProductsID]
INNER JOIN camOptions 			AS OPT	ON 	OPT.[EmployersID] 			= PC.[EmployersID]	
										AND	OPT.[ProductsID] 			= PC.[ProductsID]
										AND	OPT.[OptionsID] 			= PC.[OptionsID]
WHERE 	DO.mapJobsID = @intJobsID
AND		CAST(PROD.EmployerKey AS int) in (14,16,18)
AND		CAST(OPT.Employerkey AS int) <> 99							

	
/************************************************************
-- 		Update EmployeeIssuedAmount for Product 14
************************************************************/

UPDATE	DO
SET		[EmployeeIssuedAmount] = PC.[Volume]
FROM	DataOutMacromediaC08CignaLifeDetail AS DO
		INNER JOIN PersonCoverage50 AS PC
			ON PC.PersonsID = DO.PersonsID
		INNER JOIN camProducts AS PROD
			ON PROD.ProductsID = PC.ProductsID
		INNER JOIN camOptions AS OPT
			ON OPT.ProductsID = PC.ProductsID
			AND OPT.OptionsID = PC.OptionsID
WHERE 	DO.[mapJobsID] = @intJobsID
AND	(CAST(PROD.EmployerKey AS int) = 14) 								-- 14	==	Employee Supplemental Life


/************************************************************
-- 		Update SpouseIssuedAmount for Product 16
************************************************************/

UPDATE	DO
SET		[SpouseIssuedAmount] = PC.[Volume]
FROM	DataOutMacromediaC08CignaLifeDetail AS DO
		INNER JOIN PersonCoverage50 AS PC
			ON PC.PersonsID = DO.PersonsID
		INNER JOIN camProducts AS PROD
			ON PROD.ProductsID = PC.ProductsID
		INNER JOIN camOptions AS OPT
			ON OPT.ProductsID = PC.ProductsID
			AND OPT.OptionsID = PC.OptionsID
WHERE 	DO.[mapJobsID] = @intJobsID
AND	(CAST(PROD.EmployerKey AS int) = 16) 								-- 16	==	Spouse Supplemental Life

/************************************************************
-- 		Update SpouseIssuedAmount for Product 18
************************************************************/

UPDATE	DO
SET		[ChildIssuedAmount] = PC.[Volume]
FROM	DataOutMacromediaC08CignaLifeDetail AS DO
		INNER JOIN PersonCoverage50 AS PC
			ON PC.PersonsID = DO.PersonsID
		INNER JOIN camProducts AS PROD
			ON PROD.ProductsID = PC.ProductsID
		INNER JOIN camOptions AS OPT
			ON OPT.ProductsID = PC.ProductsID
			AND OPT.OptionsID = PC.OptionsID
WHERE 	DO.[mapJobsID] = @intJobsID
AND	(CAST(PROD.EmployerKey AS int) = 18) 								-- 18	==	Child(ren) Supplemental Life


/************************************************************
-- 		Update EmployeeAppliedAmount for Product 14
************************************************************/

UPDATE	DO
SET		[EmployeeAppliedAmount] = PPC.[Volume]
FROM	DataOutMacromediaC08CignaLifeDetail AS DO
		INNER JOIN PendingPersCoverage50 AS PPC
			ON PPC.PersonsID = DO.PersonsID
		INNER JOIN camProducts AS PROD
			ON PROD.ProductsID = PPC.ProductsID
		INNER JOIN camOptions AS OPT
			ON OPT.ProductsID = PPC.ProductsID
			AND OPT.OptionsID = PPC.OptionsID
WHERE 	DO.[mapJobsID] = @intJobsID
AND	(CAST(PROD.EmployerKey AS int) = 14) 								-- 14	==	Employee Supplemental Life


/************************************************************
-- 		Update SpouseAppliedAmount for Product 16
************************************************************/

UPDATE	DO
SET		[SpouseAppliedAmount] = PPC.[Volume]
FROM	DataOutMacromediaC08CignaLifeDetail AS DO
		INNER JOIN PendingPersCoverage50 AS PPC
			ON PPC.PersonsID = DO.PersonsID
		INNER JOIN camProducts AS PROD
			ON PROD.ProductsID = PPC.ProductsID
		INNER JOIN camOptions AS OPT
			ON OPT.ProductsID = PPC.ProductsID
			AND OPT.OptionsID = PPC.OptionsID
WHERE 	DO.[mapJobsID] = @intJobsID
AND	(CAST(PROD.EmployerKey AS int) = 16) 								-- 16	==	Spouse Supplemental Life


/************************************************************
-- 		Update ChildAppliedAmount for Product 16
************************************************************/

UPDATE	DO
SET		[ChildAppliedAmount] = PPC.[Volume]
FROM	DataOutMacromediaC08CignaLifeDetail AS DO
		INNER JOIN PendingPersCoverage50 AS PPC
			ON PPC.PersonsID = DO.PersonsID
		INNER JOIN camProducts AS PROD
			ON PROD.ProductsID = PPC.ProductsID
		INNER JOIN camOptions AS OPT
			ON OPT.ProductsID = PPC.ProductsID
			AND OPT.OptionsID = PPC.OptionsID
WHERE 	DO.[mapJobsID] = @intJobsID
AND	(CAST(PROD.EmployerKey AS int) = 18) 								-- 18	==	Child(ren) Supplemental Life

/************************************************************
-- 		Update PendingAmounts for Products 14
		PendingAmount = AppliedAmount (Requested) minus EmployeeIssuedAmount (Approved)
		as long as a pending record exists and the applied amount field was populated
************************************************************/

UPDATE	DO
SET		[EmployeePendingAmount] = ISNULL(Cast([EmployeeAppliedAmount] as float),0) - ISNULL(cast([EmployeeIssuedAmount] as float),0)
FROM	DataOutMacromediaC08CignaLifeDetail AS DO
		INNER JOIN PendingPersCoverage50 AS PPC
			ON PPC.PersonsID = DO.PersonsID
		INNER JOIN camProducts AS PROD
			ON PROD.ProductsID = PPC.ProductsID
		INNER JOIN camOptions AS OPT
			ON OPT.ProductsID = PPC.ProductsID
			AND OPT.OptionsID = PPC.OptionsID
WHERE 	DO.[mapJobsID] = @intJobsID
AND		PROD.[EmployerKey] = '14'
AND		ISNULL(Cast([EmployeeAppliedAmount] as float),0) > 0



/************************************************************
-- 		Update PendingAmounts for Product 16
		PendingAmount = AppliedAmount (Requested) minus EmployeeIssuedAmount (Approved)
		as long as a pending record exists and the applied amount field was populated
************************************************************/

UPDATE	DO
SET		[SpousePendingAmount] = ISNULL(Cast([SpouseAppliedAmount] as float),0) - ISNULL(cast([SpouseIssuedAmount] as float),0)
FROM	DataOutMacromediaC08CignaLifeDetail AS DO
		INNER JOIN PendingPersCoverage50 AS PPC
			ON PPC.PersonsID = DO.PersonsID
		INNER JOIN camProducts AS PROD
			ON PROD.ProductsID = PPC.ProductsID
		INNER JOIN camOptions AS OPT
			ON OPT.ProductsID = PPC.ProductsID
			AND OPT.OptionsID = PPC.OptionsID
WHERE 	DO.[mapJobsID] = @intJobsID
AND		PROD.[EmployerKey] = '16'
AND		ISNULL(Cast([SpouseAppliedAmount] as float),0) > 0


/************************************************************
-- 		Update PendingAmounts for Product 18
		PendingAmount = AppliedAmount (Requested) minus EmployeeIssuedAmount (Approved)
		as long as a pending record exists and the applied amount field was populated
************************************************************/

UPDATE	DO
SET		[ChildPendingAmount] = ISNULL(Cast([ChildAppliedAmount] as float),0) - ISNULL(cast([ChildIssuedAmount] as float),0)
FROM	DataOutMacromediaC08CignaLifeDetail AS DO
		INNER JOIN PendingPersCoverage50 AS PPC
			ON PPC.PersonsID = DO.PersonsID
		INNER JOIN camProducts AS PROD
			ON PROD.ProductsID = PPC.ProductsID
		INNER JOIN camOptions AS OPT
			ON OPT.ProductsID = PPC.ProductsID
			AND OPT.OptionsID = PPC.OptionsID
WHERE 	DO.[mapJobsID] = @intJobsID
AND		PROD.[EmployerKey] = '18'
AND		ISNULL(Cast([ChildAppliedAmount] as float),0) > 0


/************************************************************
-- Update PERSON Spouse Data 
************************************************************/
UPDATE	DO
SET		[SpouseMaintenanceDate] = 	PC.[EventDate],
		[SpouseFirstName]		= 	D.[FirstName],
		[SpouseLastName] 		= 	D.[LastName],
		[SpouseMiddleName] 		= 	D.[MiddleName],
		[SpouseSSN] 			=	D.[SSN],
		[SpouseDateOfBirth]		=	D.[DateOfBirth],
		[SpouseGender]			= 	CASE D.[eeGenderID]
										WHEN 2 THEN 'F'
										WHEN 1 THEN 'M'
									ELSE NULL
									END
FROM	DataOutMacromediaC08CignaLifeDetail AS DO
	INNER JOIN PersonCoverage50 AS PC
		ON PC.PersonsID = DO.PersonsID
	INNER JOIN camProducts AS PROD
		ON PROD.ProductsID = PC.ProductsID
	INNER JOIN camOptions AS OPT
		ON OPT.ProductsID = PC.ProductsID
		AND OPT.OptionsID = PC.OptionsID
	INNER JOIN Dependents50 AS D
		ON D.PersonsID = DO.PersonsID
WHERE 	DO.[mapJobsID] = @intJobsID
AND		D.[DependentOrder] = 2												



/*************************************************************************
HEADER / TRAILER
*************************************************************************/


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
			WHEN 1 THEN 'Error There was a Problem performing the DataOut BAFF 4.5 Extract'
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
