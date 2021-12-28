create procedure stage.sp_DATAOUT_FBO_Holman_C07_Ceridian_COBRA_2005 (@intEmployersID 	as int,
																		@intJobsID 			as int,
																		@intFileLoadLogID	as int
																		)

AS

/******************************************************************
Purpose :   This Proc will Extract the COBRA Information and
			put it into the Client COBRA Tables

Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Thuy Bui		03/15/2004

History:	Thuy Bui		03/15/2004	Created

			Thuy Bui		03/30/2004	Modified
			If participant has terminated from product id 1 and is NOT active in product id 4, 
			then include record on the file.

			If participant has terminated from product id 4 and is NOT active in product id 1, 
			then include record on the file.

			If participant has terminated from product id 1 and is active in product id 4, 
			then do NOT include record on the file.  Also, do not include any dependent records.

			If participant has terminated from product id 4 and is active in product id 1, 
			then do NOT include record on the file.  Also, do not include any dependent records.


			Thuy Bui		04/02/2004	Mofified
			If the COBRA event is class change and the new class is not 62 or 63, 
			then remove record(s) from file.

			Thuy Bui		05/11/2004	Modified
			**Do not send terminations prior to 1/1/2004**

			Thuy Bui		06/07/2004	Modified
			Added new hire by admin eeeventsid = 34

			Thuy Bui		06/22/2004	Modified
			Connie Chang <cchang>, 6/22/2004: 
			Is it possible to filter out the QEDates (219-226) before 1/1/2004?

			Thuy Bui		06/25/2004	Modified
			Also for the death event - the participant records are not displaying the benefits - Sandra Rantala, Sheery Arce.

			Nathan Johnson	07/28/2004	Modified
			See TD #657, notes from 7/27.  Added code to fix Dep records when sent as Participant records.
			
			Thuy Bui		08/19/2004	Added code to Nathan code to make OthFamStat like MedFamStat
			
			Thuy bui		12/02/2004	Modified By: Connie Chang
										On: 11/18/2004
										Details: Updating family status id table for UHC plan, there are new coverage 
										levels for the 2005 plan.
			Thuy Bui		03/14/2005	Version 2005.03. New dental plan product #73
			Thuy Bui		03/29/2005	Added DentFamStat conversion for Dental Union product #73
			
			Richard Collins	05/23/2005	Per TD #4015 Added MedPlanName to capture Medical Group Health Plan Name
			
			Jason & Thuy	07/28/2005	Per QB #195: Adding new location codes to Mapping Table for DivCode and UnitCode.
			
			Gopala			01/26/2007	TD #2107	Added MedPlanName codes for options 16-19.
			
			Richard	Collins	01/26/2007	TD #2146	Added MedPlanName codes for options 13-18, Product 1
			
			Eric T. Vaughn	05/06/2008	TD #2973	Updated logic using ProductPlanStartDate to include data within 30 days prior to that date since CM updates it every 1/1

			Anthony Bowman	01/15/2009	TD #3367	Added Status Code 35 to Family Coverage.
			
			Anthony Bowman	01/26/2010	TD #3735	Corrected nulling of valid UnitCode = 0.
			
Notes:		
*******************************************************************/

DECLARE	@intError		int
DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)


/*
	DECLARE @intEmployersID as int
	DECLARE	@intJobsID 		as int
	
	SET @intEmployersID 	= 50
	SET @intJobsID 			= 486
*/

SET NOCOUNT ON


--Purge the data for the load
DELETE
FROM	DataOutFBOHolmanC07CeridianCOBRAParticipant
WHERE	mapJobsID = @intJobsID


IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 1
		GOTO 	ERRORHANDLER
	END


/************************************************************
		Insert the PERSON Data into  -- DataOutFBOHolmanC07CeridianCOBRAParticipant --
************************************************************/
INSERT	INTO DataOutFBOHolmanC07CeridianCOBRAParticipant(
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
		[DependentsID],
		[RecordSource],
		-- [RecType],
		-- [AcctNum],
		[DivCode],
		[UnitCode],
		[LName],
		[FName],
		[MI],
		[Street1],
		[Street2],
		[City],
		[State],
		[Zip],
		[Phone],
		[Gender],
		[SSN],
		[DOB],
		[ESSN],
		[Relt],
		-- [Reserved19],
		[Marital],
		[CountryCode],
		-- [RevisionFlag],
		[QECode],
		[QEDate],
		-- [BenTermDt],
		-- [PaidThru],
		-- [EmplNum],
		[EventType],
		-- [Reserved29],
		-- [FSAAmount],
		-- [Reserved31],
		[HireDate],
/*		-- [MedCar],
		-- [MedOpt],
		-- [MedFamStat],
		-- [DentCar],
		-- [DentOpt],
		-- [DentFamStat],
		-- [VisCar],
		-- [VisOpt],
		-- [VisFamStat],
		-- [HrngCar],
		-- [HrngOpt],
		-- [HrngFamStat],
		-- [PresCar],
		-- [PresOpt],
		-- [PresFamStat],
		-- [OthCar],
		-- [OthOpt],
		-- [OthFamStat],
		-- [Reserved51],
		-- [Subsidized],
		-- [SubsidyEnd],
		-- [Reserved54],
		-- [EmployeeLastName],
		-- [EmployeeFirstName],
		-- [EmployeeMiddleInitial],
		-- [Reserved58],
		-- [OracleDocumentID],
		-- [Reserved60],
		-- [WaitBeginDt],
		-- [MedCovDt],
		-- [Reserved63],
		-- [TableRecordIDMedicalUHC],
		-- [TableRecordIDDental],
		-- [TableRecordIDAetna],
		-- [TableRecordIDFSA],
		-- [ProductBAFFCode],
		-- [ProductBAFFCode1],
		-- [ProductBAFFCode2],
		-- [ProductBAFFCode4],
		-- [ProductBAFFCode19],
		-- [OptionBAFFCode],
		-- [OptionBAFFCode1],
		-- [OptionBAFFCode2],
		-- [OptionBAFFCode4],
		-- [OptionBAFFCode19],
		-- [CoverageLevelBAFFCode],
		-- [CoverageLevelBAFFCode1],
		-- [CoverageLevelBAFFCode2],
		-- [CoverageLevelBAFFCode4],
		-- [CoverageLevelBAFFCode19],
*/		[AdditionalInformation],
/*		-- [CampusProductsID],
		-- [CampusProductsID1],
		-- [CampusProductsID2],
		-- [CampusProductsID4],
		-- [CampusProductsID19],
		-- [CampusOptionsID],
		-- [CampusOptionsID1],
		-- [CampusOptionsID2],
		-- [CampusOptionsID4],
		-- [CampusOptionsID19],
		-- [CampuseeCoverageLevelsID],
		-- [CampuseeCoverageLevelsID1],
		-- [CampuseeCoverageLevelsID2],
		-- [CampuseeCoverageLevelsID4],
		-- [CampuseeCoverageLevelsID19],
		-- [CoverageEndDate1],
		-- [CoverageEndDate2],
		-- [CoverageEndDate4],
		-- [CoverageEndDate19],
*/		[EventDate],
		[eeClassID],
		-- [ProcessOrder],
		[IncludeInFile],
		[ArchiveData],
		[ErrorFlag],
		[ActionFlag]
		)
		(
		SELECT 	DISTINCT
				@intEmployersID,                                               -- [mapEmployersID]
				@intJobsID,                                                    -- [mapJobsID]
				@intFileLoadLogID,                                             -- [mapFileLoadLogID]
				--RecordID,                                                     -- [RecordID]
				P.[PersonsID],                                                    -- [PersonsID]
				P.[MapperID],                                           		-- [SubscriberMapperID]
				1,                                                 -- [IsSubscriber]
				P.[MapperID],                                              -- [PersonsMapperID]
				Null,                                           -- [DependentsMapperID]
				P.[MapperID],                                                     -- [MapperID]
				Null,                                                 -- [DependentsID]
				'P',                                                 -- [RecordSource]
				-- P.[RecType],                                                      -- [RecType]
				-- P.[AcctNum],                                                      -- [AcctNum]
				CASE
					WHEN SUBSTRING(EL.[EmployerKey], 4, 2) IN ('71', '72', '74', '75', '76', '81', '91') THEN 
							SUBSTRING(EL.[EmployerKey], 4, 2)	
					ELSE 	SUBSTRING(EL.[EmployerKey], 3, 2)
				END,                                    							-- [DivCode]
				CASE
					WHEN SUBSTRING(EL.[EmployerKey], 4, 2) IN ('71', '72', '74', '75', '76', '81', '91') THEN NULL
							-- TD #3735 - Removed line below.  There are Valid UnitCode = 0
							--SUBSTRING(EL.[EmployerKey], 6, 1)	
					WHEN SUBSTRING(EL.[EmployerKey], 4, 2) = '60' THEN
							'1'	
					ELSE 	SUBSTRING(EL.[EmployerKey], 5, 1)
				END,                                    							-- [UnitCode]
				P.[LastName],                                                        -- [LName]
				P.[FirstName],                                                        -- [FName]
				P.[MiddleName],                                                           -- [MI]
				P.[Address],                                                      -- [Street1]
				P.[Address2],                                                      -- [Street2]
				P.[City],                                                         -- [City]
				P.[State],                                                        -- [State]
				P.[Zip],                                                          -- [Zip]
				P.[HomePhone],                                                        -- [Phone]
				P.[eeGenderID],                                                       -- [Gender]
				P.[SSN],                                                          -- [SSN]
				P.[DateOfBirth],                                                          -- [DOB]
				P.[SSN],                                                         -- [ESSN]
				'-1',                                                         -- [Relt]
				-- P.[Reserved19],                                                   -- [Reserved19]
				P.[eeMaritalStatusID],                                                      -- [Marital]
				P.[Country],                                                  -- [CountryCode]
				-- P.[RevisionFlag],                                                 -- [RevisionFlag]
				PDCC.[eeEventsID],                                                       -- [QECode]
				PDCC.[EventDate],                                        			-- [QEDate]
				-- P.[BenTermDt],                                                    -- [BenTermDt]
				-- P.[PaidThru],                                                     -- [PaidThru]
				-- P.[EmplNum],                                                      -- [EmplNum]
				[EventType] = 
					CASE
						WHEN PDCC.[eeEventsID] IN (1, 34) THEN 'H'
						ELSE 'N'
					END,                                                    -- [EventType]
				-- P.[Reserved29],                                                   -- [Reserved29]
				-- [FSAAmount] = ,                                                    -- [FSAAmount]
				-- P.[Reserved31],                                                   -- [Reserved31]
				P.[HireDate],                                                     -- [HireDate]
/*				[MedCar] = 
					CASE
						WHEN CP.[EmployerKey] IN ('1', '4') THEN CO.[EmployerKey]
						ELSE NULL
					END,                                                       -- [MedCar]
				[MedOpt] =
					CASE
						WHEN CP.[EmployerKey] IN ('1', '4') THEN CO.[EmployerKey]
						ELSE NULL
					END,                                                       -- [MedOpt]
				[MedFamStat] =
					CASE
						WHEN CP.[EmployerKey] IN ('1', '4') THEN PC.[eeCoverageLevelsID]
						ELSE NULL
					END,                                                       -- [MedFamStat]
				[DentCar] = 
					CASE
						WHEN CP.[EmployerKey] = '2' THEN CO.[EmployerKey]
						ELSE NULL
					END,                                                       -- [DentCar]
				[DentOpt] = 
					CASE
						WHEN CP.[EmployerKey] = '2' THEN CO.[EmployerKey]
						ELSE NULL
					END,                                                       -- [DentOpt]
				[DentFamStat] =
					CASE
						WHEN CP.[EmployerKey] = '2' THEN PC.[eeCoverageLevelsID]
						ELSE NULL
					END,                                                       -- [DentFamStat]
				-- P.[VisCar],                     -- [VisCar]
				-- P.[VisOpt],                                                       -- [VisOpt]
				-- P.[VisFamStat],                                                   -- [VisFamStat]
				-- P.[HrngCar],                                                      -- [HrngCar]
				-- P.[HrngOpt],                                                      -- [HrngOpt]
				-- P.[HrngFamStat],                                                  -- [HrngFamStat]
				-- P.[PresCar],                                                      -- [PresCar]
				-- P.[PresOpt],                                                      -- [PresOpt]
				-- P.[PresFamStat],                                                  -- [PresFamStat]
				[OthCar] = 
					CASE
						WHEN CP.[EmployerKey] = '4' THEN 'OTH'
						ELSE NULL
					END,                                                       -- [OthCar]
				[OthOpt] = 
					CASE
						WHEN CP.[EmployerKey] = '4' THEN 'N'
						ELSE NULL
					END,                                                       -- [OthOpt]
				[OthFamStat] =
					CASE
						WHEN CP.[EmployerKey] = '4' THEN PC.[eeCoverageLevelsID]
						ELSE NULL
					END,                                                       -- [OthFamStat]
				-- P.[Reserved51],                                                   -- [Reserved51]
				-- P.[Subsidized],                                                   -- [Subsidized]
				-- P.[SubsidyEnd],                                                   -- [SubsidyEnd]
				-- P.[Reserved54],                                                   -- [Reserved54]
				-- P.[EmployeeLastName],                                             -- [EmployeeLastName]
				-- P.[EmployeeFirstName],                                            -- [EmployeeFirstName]
				-- P.[EmployeeMiddleInitial],                                        -- [EmployeeMiddleInitial]
				-- P.[Reserved58],                                                   -- [Reserved58]
				-- P.[OracleDocumentID],                                             -- [OracleDocumentID]
				-- P.[Reserved60],                                                   -- [Reserved60]
				-- P.[WaitBeginDt],                                                  -- [WaitBeginDt]
				-- P.[MedCovDt],                                                     -- [MedCovDt]
				-- P.[Reserved63],                                                   -- [Reserved63]
				[TableRecordIDMedicalUHC] =
					CASE
						WHEN CP.[EmployerKey] = '1' THEN PDCC.[TableRecordID]
						ELSE NULL
					END,                                                       -- [TableRecordIDMedicalUHC]
				[TableRecordIDDental] =
					CASE
						WHEN CP.[EmployerKey] = '2' THEN PDCC.[TableRecordID]
						ELSE NULL
					END,                                                       -- [TableRecordIDDental]
				[TableRecordIDAetna] =
					CASE
						WHEN CP.[EmployerKey] = '4' THEN PDCC.[TableRecordID]
						ELSE NULL
					END,                                                       -- [TableRecordIDAetna]
				[TableRecordIDFSA] =
					CASE
						WHEN CP.[EmployerKey] = '19' THEN PDCC.[TableRecordID]
						ELSE NULL
					END,                                                       -- [TableRecordIDFSA]
				-- P.[ProductBAFFCode],                                              -- [ProductBAFFCode]
				[ProductBAFFCode1] =
					CASE
						WHEN CP.[EmployerKey] = '1' THEN CP.[EmployerKey]
						ELSE NULL
					END,                                                       -- [ProductBAFFCode1]
				[ProductBAFFCode2] =
					CASE
						WHEN CP.[EmployerKey] = '2' THEN CP.[EmployerKey]
						ELSE NULL
					END,                                                       -- [ProductBAFFCode2]
				[ProductBAFFCode4] =
					CASE
						WHEN CP.[EmployerKey] = '4' THEN CP.[EmployerKey]
						ELSE NULL
					END,                                                       -- [ProductBAFFCode4]
				[ProductBAFFCode19] =
					CASE
						WHEN CP.[EmployerKey] = '19' THEN CP.[EmployerKey]
						ELSE NULL
					END,                                                       -- [ProductBAFFCode19]
				-- P.[OptionBAFFCode],                                               -- [OptionBAFFCode]
				[OptionBAFFCode1] =
					CASE
						WHEN CP.[EmployerKey] = '1' THEN CO.[EmployerKey]
						ELSE NULL
					END,                                                       -- [OptionBAFFCode1]
				[OptionBAFFCode2] =
					CASE
						WHEN CP.[EmployerKey] = '2' THEN CO.[EmployerKey]
						ELSE NULL
					END,                                                       -- [OptionBAFFCode2]
				[OptionBAFFCode4] =
					CASE
						WHEN CP.[EmployerKey] = '4' THEN CO.[EmployerKey]
						ELSE NULL
					END,                                                       -- [OptionBAFFCode4]
				[OptionBAFFCode19] =
					CASE
						WHEN CP.[EmployerKey] = '19' THEN CO.[EmployerKey]
						ELSE NULL
					END,                                                       -- [OptionBAFFCode19]
				-- P.[CoverageLevelBAFFCode],                                        -- [CoverageLevelBAFFCode]
				[CoverageLevelBAFFCode1] =
					CASE
						WHEN CP.[EmployerKey] = '1' THEN PC.[eeCoverageLevelsID]
						ELSE NULL
					END,                                                       -- [CoverageLevelBAFFCode1]
				[CoverageLevelBAFFCode2] =
					CASE
						WHEN CP.[EmployerKey] = '2' THEN PC.[eeCoverageLevelsID]
						ELSE NULL
					END,                                                       -- [CoverageLevelBAFFCode2]
				[CoverageLevelBAFFCode4] =
					CASE
						WHEN CP.[EmployerKey] = '4' THEN PC.[eeCoverageLevelsID]
						ELSE NULL
					END,                                                       -- [CoverageLevelBAFFCode4]
				[CoverageLevelBAFFCode19] =
					CASE
						WHEN CP.[EmployerKey] = '19' THEN PC.[eeCoverageLevelsID]
						ELSE NULL
					END,                                                       -- [CoverageLevelBAFFCode19]
*/				CAST(PDCC.[eeEventsID] AS varchar),                                        -- [AdditionalInformation]
/*				-- P.[CampusProductsID],                                             -- [CampusProductsID]
				[CampusProductsID1] =
					CASE
						WHEN CP.[EmployerKey] = '1' THEN PC.[ProductsID]
						ELSE NULL
					END,                                                       -- [CampusProductsID1]
				[CampusProductsID2] =
					CASE
						WHEN CP.[EmployerKey] = '2' THEN PC.[ProductsID]
						ELSE NULL
					END,                                                       -- [CampusProductsID2]
				[CampusProductsID4] =
					CASE
						WHEN CP.[EmployerKey] = '4' THEN PC.[ProductsID]
						ELSE NULL
					END,                                                       -- [CampusProductsID4]
				[CampusProductsID19] =
					CASE
						WHEN CP.[EmployerKey] = '19' THEN PC.[ProductsID]
						ELSE NULL
					END,                                                       -- [CampusProductsID19]
				-- P.[CampusOptionsID],                                              -- [CampusOptionsID]
				[CampusOptionsID1] =
					CASE
						WHEN CP.[EmployerKey] = '1' THEN PC.[OptionsID]
						ELSE NULL
					END,                                                       -- [CampusOptionsID1]
				[CampusOptionsID2] =
					CASE
						WHEN CP.[EmployerKey] = '2' THEN PC.[OptionsID]
						ELSE NULL
					END,                                                       -- [CampusOptionsID2]
				[CampusOptionsID4] =
					CASE
						WHEN CP.[EmployerKey] = '4' THEN PC.[OptionsID]
						ELSE NULL
					END,                                                       -- [CampusOptionsID4]
				[CampusOptionsID19] =
					CASE
						WHEN CP.[EmployerKey] = '19' THEN PC.[OptionsID]
						ELSE NULL
					END,                                                       -- [CampusOptionsID19]
				-- P.[CampuseeCoverageLevelsID],   -- [CampuseeCoverageLevelsID]
				[CampuseeCoverageLevelsID1] =
					CASE
						WHEN CP.[EmployerKey] = '1' THEN PC.[eeCoverageLevelsID]
						ELSE NULL
					END,                                                       -- [CoverageLevelBAFFCode1]
				[CampuseeCoverageLevelsID2] =
					CASE
						WHEN CP.[EmployerKey] = '2' THEN PC.[eeCoverageLevelsID]
						ELSE NULL
					END,                                                       -- [CoverageLevelBAFFCode2]
				[CampuseeCoverageLevelsID4] =
					CASE
						WHEN CP.[EmployerKey] = '4' THEN PC.[eeCoverageLevelsID]
						ELSE NULL
					END,                                                       -- [CoverageLevelBAFFCode4]
				[CampuseeCoverageLevelsID19] =
					CASE
						WHEN CP.[EmployerKey] = '19' THEN PC.[eeCoverageLevelsID]
						ELSE NULL
					END,                                                       -- [CoverageLevelBAFFCode19]
				[CoverageEndDate1] =
					CASE
						WHEN CP.[EmployerKey] = '1' THEN PDCC.[CoverageEndDate]
						ELSE NULL
					END,                                                       -- [CoverageEndDate1]
				[CoverageEndDate2] =
					CASE
						WHEN CP.[EmployerKey] = '2' THEN PDCC.[CoverageEndDate]
						ELSE NULL
					END,                                                       -- [CoverageEndDate2]
				[CoverageEndDate4] =
					CASE
						WHEN CP.[EmployerKey] = '4' THEN PDCC.[CoverageEndDate]
						ELSE NULL
					END,                                                       -- [CoverageEndDate4]
				[CoverageEndDate19] =
					CASE
						WHEN CP.[EmployerKey] = '19' THEN PDCC.[CoverageEndDate]
						ELSE NULL
					END,                                                       -- [CoverageEndDate19]
*/				PDCC.[EventDate],													-- [EventDate],
				CAST(CL.[EmployerKey] AS int),												-- [eeClassID],
				-- P.[ProcessOrder],                                                 -- [ProcessOrder]
				1,                                                -- [IncludeInFile]
				1,                                                  -- [ArchiveData]
				NULL,                                                           -- [ErrorFlag]
				'CO'                                                            -- [ActionFlag]
		FROM 	Persons50 P 
				INNER JOIN PersonDependentCobraCoverage45 	AS PDCC	ON 	PDCC.[PersonsID] 			= P.[PersonsID]
				INNER JOIN PersonCoverage50 				AS PC	ON 	PC.[PersonsID] 				= P.[PersonsID]
																	AND	PC.[PersonsID] 				= PDCC.[PersonsID]
																	AND PC.[ProductsID] 			= PDCC.[ProductsID]
																	AND PC.[OptionsID] 				= PDCC.[OptionsID]
				INNER JOIN camEmployersLocation 			AS EL 	ON 	EL.[EmployersLocationID] 	= P.[EmployersLocationID]
				INNER JOIN camProducts 						AS CP 	ON 	CP.[ProductsID] 			= PDCC.[ProductsID]
				INNER JOIN camOptions 						AS CO	ON 	CO.[ProductsID] 			= PDCC.[ProductsID]
																	AND CO.[OptionsID] 				= PDCC.[OptionsID]
				INNER JOIN camClasses						AS CL	ON	CL.[EmployersID]			= P.[EmployersID]
																	AND	CL.[eeClassID]				= P.[eeClassID]
		WHERE	P.[mapJobsID] = @intJobsID
		AND		PDCC.[DependentsID] IS NULL
		AND		ISNULL(PC.[CoverageBeginDate], '') != ISNULL(PDCC.[CoverageEndDate], '')
		AND		CAST(PDCC.[CoverageEndDate] AS datetime) >= (DateAdd(d,-30,(CAST(CP.[ProductPlanStartDate] AS datetime))))		
		AND		P.[DeathDate] IS NULL
		AND		CP.[EmployerKey] IN ('1', '2', '4', '19', '73')					-- 1 	== Medical UHC
																				-- 2 	== Dental
																				-- 4 	== Medical Aetna
																				-- 19 	== HealthCare FSA
																				-- 73 	== Dental Union
		AND		CO.[OptOutFlag] = 0
		AND 	EL.[LocationFlag] = 0											-- Excluding Test Locations
		AND		PDCC.[eeEventsID] != 15											-- 15   == Dependent Loss of Other Coverage
		AND		CAST(PDCC.[EventDate] AS datetime) >= (DateAdd(d,-30,(CAST(CP.[ProductPlanStartDate] AS datetime))))
		)

IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 2
		GOTO 	ERRORHANDLER
	END


/************************************************************
		Insert the PERSON Data into  -- DataOutFBOHolmanC07CeridianCOBRAParticipant --
		Death
************************************************************/
INSERT	INTO DataOutFBOHolmanC07CeridianCOBRAParticipant(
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
		[DependentsID],
		[RecordSource],
		-- [RecType],
		-- [AcctNum],
		[DivCode],
		[UnitCode],
		[LName],
		[FName],
		[MI],
		[Street1],
		[Street2],
		[City],
		[State],
		[Zip],
		[Phone],
		[Gender],
		[SSN],
		[DOB],
		[ESSN],
		[Relt],
		-- [Reserved19],
		[Marital],
		[CountryCode],
		-- [RevisionFlag],
		[QECode],
		[QEDate],
		-- [BenTermDt],
		-- [PaidThru],
		-- [EmplNum],
		[EventType],
		-- [Reserved29],
		-- [FSAAmount],
		-- [Reserved31],
		[HireDate],
/*		-- [MedCar],
		-- [MedOpt],
		-- [MedFamStat],
		-- [DentCar],
		-- [DentOpt],
		-- [DentFamStat],
		-- [VisCar],
		-- [VisOpt],
		-- [VisFamStat],
		-- [HrngCar],
		-- [HrngOpt],
		-- [HrngFamStat],
		-- [PresCar],
		-- [PresOpt],
		-- [PresFamStat],
		-- [OthCar],
		-- [OthOpt],
		-- [OthFamStat],
		-- [Reserved51],
		-- [Subsidized],
		-- [SubsidyEnd],
		-- [Reserved54],
		-- [EmployeeLastName],
		-- [EmployeeFirstName],
		-- [EmployeeMiddleInitial],
		-- [Reserved58],
		-- [OracleDocumentID],
		-- [Reserved60],
		-- [WaitBeginDt],
		-- [MedCovDt],
		-- [Reserved63],
		-- [TableRecordIDMedicalUHC],
		-- [TableRecordIDDental],
		-- [TableRecordIDAetna],
		-- [TableRecordIDFSA],
		-- [ProductBAFFCode],
		-- [ProductBAFFCode1],
		-- [ProductBAFFCode2],
		-- [ProductBAFFCode4],
		-- [ProductBAFFCode19],
		-- [OptionBAFFCode],
		-- [OptionBAFFCode1],
		-- [OptionBAFFCode2],
		-- [OptionBAFFCode4],
		-- [OptionBAFFCode19],
		-- [CoverageLevelBAFFCode],
		-- [CoverageLevelBAFFCode1],
		-- [CoverageLevelBAFFCode2],
		-- [CoverageLevelBAFFCode4],
		-- [CoverageLevelBAFFCode19],
*/		[AdditionalInformation],
/*		-- [CampusProductsID],
		-- [CampusProductsID1],
		-- [CampusProductsID2],
		-- [CampusProductsID4],
		-- [CampusProductsID19],
		-- [CampusOptionsID],
		-- [CampusOptionsID1],
		-- [CampusOptionsID2],
		-- [CampusOptionsID4],
		-- [CampusOptionsID19],
		-- [CampuseeCoverageLevelsID],
		-- [CampuseeCoverageLevelsID1],
		-- [CampuseeCoverageLevelsID2],
		-- [CampuseeCoverageLevelsID4],
		-- [CampuseeCoverageLevelsID19],
		-- [CoverageEndDate1],
		-- [CoverageEndDate2],
		-- [CoverageEndDate4],
		-- [CoverageEndDate19],
*/		[EventDate],
		[eeClassID],
		-- [ProcessOrder],
		[IncludeInFile],
		[ArchiveData],
		[ErrorFlag],
		[ActionFlag]
		)
		(
		SELECT 	DISTINCT
				@intEmployersID,                                               -- [mapEmployersID]
				@intJobsID,                                                    -- [mapJobsID]
				@intFileLoadLogID,                                             -- [mapFileLoadLogID]
				--RecordID,                                                     -- [RecordID]
				P.[PersonsID],                                                    -- [PersonsID]
				D.[MapperID],                                           		-- [SubscriberMapperID]
				1,                                                 -- [IsSubscriber]
				P.[MapperID],                                              -- [PersonsMapperID]
				D.[MapperID],                                           -- [DependentsMapperID]
				D.[MapperID],                                                     -- [MapperID]
				D.[DependentsID],                                                 -- [DependentsID]
				'D',                                                 -- [RecordSource]
				-- P.[RecType],                                                      -- [RecType]
				-- P.[AcctNum],                                                      -- [AcctNum]
				CASE
					WHEN SUBSTRING(EL.[EmployerKey], 4, 2) IN ('71', '72', '74', '75', '76', '81', '91') THEN
							SUBSTRING(EL.[EmployerKey], 4, 2)	
					ELSE 	SUBSTRING(EL.[EmployerKey], 3, 2)
				END,                                    							-- [DivCode]
				CASE
					WHEN SUBSTRING(EL.[EmployerKey], 4, 2) IN ('71', '72', '74', '75', '76', '81', '91') THEN NULL
							-- TD #3735 - Removed line below.  There are Valid UnitCode = 0
							--SUBSTRING(EL.[EmployerKey], 6, 1)	
					WHEN SUBSTRING(EL.[EmployerKey], 4, 2) = '60' THEN
							'1'	
					ELSE 	SUBSTRING(EL.[EmployerKey], 5, 1)
				END,                                    							-- [UnitCode]
				D.[LastName],                                                        -- [LName]
				D.[FirstName],                                                        -- [FName]
				D.[MiddleName],                                                           -- [MI]
				D.[Address],                                                      -- [Street1]
				D.[Address2],                                                      -- [Street2]
				D.[City],                                                         -- [City]
				D.[State],                                                        -- [State]
				D.[Zip],                                                          -- [Zip]
				D.[HomePhone],                                                        -- [Phone]
				D.[eeGenderID],                                                       -- [Gender]
				D.[SSN],                                                          -- [SSN]
				D.[DateOfBirth],                                                          -- [DOB]
				P.[SSN],                                                         -- [ESSN]
				D.[eeDependentRelationID],                                                         -- [Relt]
				-- P.[Reserved19],                                                   -- [Reserved19]
				D.[eeMaritalStatusID],                                                      -- [Marital]
				D.[Country],                                                  -- [CountryCode]
				-- P.[RevisionFlag],                                                 -- [RevisionFlag]
				PDCC.[eeEventsID],                                                       -- [QECode]
				PDCC.[EventDate],                                        			-- [QEDate]
				-- P.[BenTermDt],                                                    -- [BenTermDt]
				-- P.[PaidThru],                                                     -- [PaidThru]
				-- P.[EmplNum],                                                      -- [EmplNum]
				[EventType] = 
					CASE
						WHEN PDCC.[eeEventsID] IN (1, 34) THEN 'H'
						ELSE 'N'
					END,                                                    -- [EventType]
				-- P.[Reserved29],                                                   -- [Reserved29]
				-- [FSAAmount] = ,                                                    -- [FSAAmount]
				-- P.[Reserved31],                                                   -- [Reserved31]
				NULL,                                                     -- [HireDate]
/*				[MedCar] = 
					CASE
						WHEN CP.[EmployerKey] IN ('1', '4') THEN CO.[EmployerKey]
						ELSE NULL
					END,                                                       -- [MedCar]
				[MedOpt] =
					CASE
						WHEN CP.[EmployerKey] IN ('1', '4') THEN CO.[EmployerKey]
						ELSE NULL
					END,                                                       -- [MedOpt]
				[MedFamStat] =
					CASE
						WHEN CP.[EmployerKey] IN ('1', '4') THEN PC.[eeCoverageLevelsID]
						ELSE NULL
					END,                                                       -- [MedFamStat]
				[DentCar] = 
					CASE
						WHEN CP.[EmployerKey] = '2' THEN CO.[EmployerKey]
						ELSE NULL
					END,                                                       -- [DentCar]
				[DentOpt] = 
					CASE
						WHEN CP.[EmployerKey] = '2' THEN CO.[EmployerKey]
						ELSE NULL
					END,                                                       -- [DentOpt]
				[DentFamStat] =
					CASE
						WHEN CP.[EmployerKey] = '2' THEN PC.[eeCoverageLevelsID]
						ELSE NULL
					END,                                                       -- [DentFamStat]
				-- P.[VisCar],                                                       -- [VisCar]
				-- P.[VisOpt],                                                       -- [VisOpt]
				-- P.[VisFamStat],                                                   -- [VisFamStat]
				-- P.[HrngCar],                                                      -- [HrngCar]
				-- P.[HrngOpt],                                                      -- [HrngOpt]
				-- P.[HrngFamStat],                                                  -- [HrngFamStat]
				-- P.[PresCar],                                                      -- [PresCar]
				-- P.[PresOpt],                                                      -- [PresOpt]
				-- P.[PresFamStat],                                                  -- [PresFamStat]
				[OthCar] = 
					CASE
						WHEN CP.[EmployerKey] = '4' THEN 'OTH'
						ELSE NULL
					END,                                                       -- [OthCar]
				[OthOpt] = 
					CASE
						WHEN CP.[EmployerKey] = '4' THEN 'N'
						ELSE NULL
					END,                                                       -- [OthOpt]
				[OthFamStat] =
					CASE
						WHEN CP.[EmployerKey] = '4' THEN PC.[eeCoverageLevelsID]
						ELSE NULL
					END,                                                       -- [OthFamStat]
				-- P.[Reserved51],                                                   -- [Reserved51]
				-- P.[Subsidized],                                                   -- [Subsidized]
				-- P.[SubsidyEnd],                                                   -- [SubsidyEnd]
				-- P.[Reserved54],                                                   -- [Reserved54]
				-- P.[EmployeeLastName],                                             -- [EmployeeLastName]
				-- P.[EmployeeFirstName],                                            -- [EmployeeFirstName]
				-- P.[EmployeeMiddleInitial],                                        -- [EmployeeMiddleInitial]
				-- P.[Reserved58],                                                   -- [Reserved58]
				-- P.[OracleDocumentID],                                             -- [OracleDocumentID]
				-- P.[Reserved60],                                                   -- [Reserved60]
				-- P.[WaitBeginDt],                                                  -- [WaitBeginDt]
				-- P.[MedCovDt],                                                     -- [MedCovDt]
				-- P.[Reserved63],                                                   -- [Reserved63]
				[TableRecordIDMedicalUHC] =
					CASE
						WHEN CP.[EmployerKey] = '1' THEN PDCC.[TableRecordID]
						ELSE NULL
					END,                                                       -- [TableRecordIDMedicalUHC]
				[TableRecordIDDental] =
					CASE
						WHEN CP.[EmployerKey] = '2' THEN PDCC.[TableRecordID]
						ELSE NULL
					END,                                                       -- [TableRecordIDDental]
				[TableRecordIDAetna] =
					CASE
						WHEN CP.[EmployerKey] = '4' THEN PDCC.[TableRecordID]
						ELSE NULL
					END,                                                       -- [TableRecordIDAetna]
				[TableRecordIDFSA] =
					CASE
						WHEN CP.[EmployerKey] = '19' THEN PDCC.[TableRecordID]
						ELSE NULL
					END,                                                       -- [TableRecordIDFSA]
				-- P.[ProductBAFFCode],                                              -- [ProductBAFFCode]
				[ProductBAFFCode1] =
					CASE
						WHEN CP.[EmployerKey] = '1' THEN CP.[EmployerKey]
						ELSE NULL
					END, -- [ProductBAFFCode1]
				[ProductBAFFCode2] =
					CASE
						WHEN CP.[EmployerKey] = '2' THEN CP.[EmployerKey]
						ELSE NULL
					END,                                                       -- [ProductBAFFCode2]
				[ProductBAFFCode4] =
					CASE
						WHEN CP.[EmployerKey] = '4' THEN CP.[EmployerKey]
						ELSE NULL
					END,                                                       -- [ProductBAFFCode4]
				[ProductBAFFCode19] =
					CASE
						WHEN CP.[EmployerKey] = '19' THEN CP.[EmployerKey]
						ELSE NULL
					END,                                                       -- [ProductBAFFCode19]
				-- P.[OptionBAFFCode],                                               -- [OptionBAFFCode]
				[OptionBAFFCode1] =
					CASE
						WHEN CP.[EmployerKey] = '1' THEN CO.[EmployerKey]
						ELSE NULL
					END,                                                       -- [OptionBAFFCode1]
				[OptionBAFFCode2] =
					CASE
						WHEN CP.[EmployerKey] = '2' THEN CO.[EmployerKey]
						ELSE NULL
					END,                                                       -- [OptionBAFFCode2]
				[OptionBAFFCode4] =
					CASE
						WHEN CP.[EmployerKey] = '4' THEN CO.[EmployerKey]
						ELSE NULL
					END,                                                       -- [OptionBAFFCode4]
				[OptionBAFFCode19] =
					CASE
						WHEN CP.[EmployerKey] = '19' THEN CO.[EmployerKey]
						ELSE NULL
					END,                                                       -- [OptionBAFFCode19]
				-- P.[CoverageLevelBAFFCode],                                        -- [CoverageLevelBAFFCode]
				[CoverageLevelBAFFCode1] =
					CASE
						WHEN CP.[EmployerKey] = '1' THEN PC.[eeCoverageLevelsID]
						ELSE NULL
					END,                                                       -- [CoverageLevelBAFFCode1]
				[CoverageLevelBAFFCode2] =
					CASE
						WHEN CP.[EmployerKey] = '2' THEN PC.[eeCoverageLevelsID]
						ELSE NULL
					END,                                                       -- [CoverageLevelBAFFCode2]
				[CoverageLevelBAFFCode4] =
					CASE
						WHEN CP.[EmployerKey] = '4' THEN PC.[eeCoverageLevelsID]
						ELSE NULL
					END,                                                       -- [CoverageLevelBAFFCode4]
				[CoverageLevelBAFFCode19] =
					CASE
						WHEN CP.[EmployerKey] = '19' THEN PC.[eeCoverageLevelsID]
						ELSE NULL
					END,                                                       -- [CoverageLevelBAFFCode19]
*/				CAST(PDCC.[eeEventsID] AS varchar),                                        -- [AdditionalInformation]
/*				-- P.[CampusProductsID],                                             -- [CampusProductsID]
				[CampusProductsID1] =
					CASE
						WHEN CP.[EmployerKey] = '1' THEN PC.[ProductsID]
						ELSE NULL
					END,                                                       -- [CampusProductsID1]
				[CampusProductsID2] =
					CASE
						WHEN CP.[EmployerKey] = '2' THEN PC.[ProductsID]
						ELSE NULL
					END,                                                       -- [CampusProductsID2]
				[CampusProductsID4] =
					CASE
						WHEN CP.[EmployerKey] = '4' THEN PC.[ProductsID]
						ELSE NULL
					END,                                                       -- [CampusProductsID4]
				[CampusProductsID19] =
					CASE
						WHEN CP.[EmployerKey] = '19' THEN PC.[ProductsID]
						ELSE NULL
					END,                                                       -- [CampusProductsID19]
				-- P.[CampusOptionsID],                                              -- [CampusOptionsID]
				[CampusOptionsID1] =
					CASE
						WHEN CP.[EmployerKey] = '1' THEN PC.[OptionsID]
						ELSE NULL
					END,                                                       -- [CampusOptionsID1]
				[CampusOptionsID2] =
					CASE
						WHEN CP.[EmployerKey] = '2' THEN PC.[OptionsID]
						ELSE NULL
					END,                                                       -- [CampusOptionsID2]
				[CampusOptionsID4] =
					CASE
						WHEN CP.[EmployerKey] = '4' THEN PC.[OptionsID]
						ELSE NULL
					END,                                                       -- [CampusOptionsID4]
				[CampusOptionsID19] =
					CASE
						WHEN CP.[EmployerKey] = '19' THEN PC.[OptionsID]
						ELSE NULL
					END,                                                       -- [CampusOptionsID19]
				-- P.[CampuseeCoverageLevelsID],                                     -- [CampuseeCoverageLevelsID]
				[CampuseeCoverageLevelsID1] =
					CASE
						WHEN CP.[EmployerKey] = '1' THEN PC.[eeCoverageLevelsID]
						ELSE NULL
					END,                                                       -- [CoverageLevelBAFFCode1]
				[CampuseeCoverageLevelsID2] =
					CASE
						WHEN CP.[EmployerKey] = '2' THEN PC.[eeCoverageLevelsID]
						ELSE NULL
					END,                                                       -- [CoverageLevelBAFFCode2]
				[CampuseeCoverageLevelsID4] =
					CASE
						WHEN CP.[EmployerKey] = '4' THEN PC.[eeCoverageLevelsID]
						ELSE NULL
					END,                                                       -- [CoverageLevelBAFFCode4]
				[CampuseeCoverageLevelsID19] =
					CASE
						WHEN CP.[EmployerKey] = '19' THEN PC.[eeCoverageLevelsID]
						ELSE NULL
					END,                                                       -- [CoverageLevelBAFFCode19]
				[CoverageEndDate1] =
					CASE
						WHEN CP.[EmployerKey] = '1' THEN PDCC.[CoverageEndDate]
						ELSE NULL
					END,                                                       -- [CoverageEndDate1]
				[CoverageEndDate2] =
					CASE
						WHEN CP.[EmployerKey] = '2' THEN PDCC.[CoverageEndDate]
						ELSE NULL
					END,                                                       -- [CoverageEndDate2]
				[CoverageEndDate4] =
					CASE
						WHEN CP.[EmployerKey] = '4' THEN PDCC.[CoverageEndDate]
						ELSE NULL
					END,                                                       -- [CoverageEndDate4]
				[CoverageEndDate19] =
					CASE
						WHEN CP.[EmployerKey] = '19' THEN PDCC.[CoverageEndDate]
						ELSE NULL
					END,                                                       -- [CoverageEndDate19]
*/				PDCC.[EventDate],													-- [EventDate],
				CAST(CL.[EmployerKey] AS int),												-- [eeClassID],
				-- P.[ProcessOrder],                                                 -- [ProcessOrder]
				1,                                                -- [IncludeInFile]
				1,                                                  -- [ArchiveData]
				NULL,                                                           -- [ErrorFlag]
				'CO'                                                            -- [ActionFlag]
		FROM 	Persons50 P 
				INNER JOIN Dependents50 					AS D 	ON  D.[PersonsID] 				= P.[PersonsID]
																	AND	D.[mapJobsID] 				= @intJobsID
				INNER JOIN PersonDependentCobraCoverage45 	AS PDCC	ON 	PDCC.[PersonsID] 			= P.[PersonsID]
																	-- AND PDCC.[DependentsID] 		= D.[DependentsID]
																	AND	PDCC.[mapJobsID] 			= @intJobsID
				INNER JOIN PersonCoverage50 				AS PC	ON 	PC.[PersonsID] 				= P.[PersonsID]
																	AND	PC.[PersonsID] 				= PDCC.[PersonsID]
																	AND PC.[ProductsID] 			= PDCC.[ProductsID]
																	-- AND PC.[OptionsID] 				= PDCC.[OptionsID]
				INNER JOIN camEmployersLocation 			AS EL 	ON 	EL.[EmployersLocationID] 	= P.[EmployersLocationID]
				INNER JOIN camProducts 						AS CP 	ON 	CP.[ProductsID] 			= PDCC.[ProductsID]
				INNER JOIN camOptions 						AS CO	ON 	CO.[ProductsID] 			= PDCC.[ProductsID]
																	AND CO.[OptionsID] 				= PDCC.[OptionsID]
				INNER JOIN camClasses						AS CL	ON	CL.[EmployersID]			= P.[EmployersID]
																	AND	CL.[eeClassID]				= P.[eeClassID]
				INNER JOIN DependentCoverage50 				AS DC 	ON 	DC.[DependentsID] 			= D.[DependentsID]
																	AND DC.[PersonsCoverageID] 		= PC.[PersonsCoverageID]
																	AND DC.[mapJobsID] 				= @intJobsID
																	AND	DC.[eeEventID] 				= PDCC.[eeEventsID]	--CCR Added More Join to force strict on same event
																	AND	DC.[EventDate] 				= PDCC.[EventDate]
				INNER JOIN cameeDependentRelation 			AS DR	ON 	DR.[eeDependentRelationID] 	= D.[eeDependentRelationID]
		WHERE	P.[mapJobsID] = @intJobsID
		AND		ISNULL(DC.[CoverageBeginDate], '') != ISNULL(PDCC.[CoverageEndDate], '')
		AND		CAST(PDCC.[CoverageEndDate] AS datetime) >= (DateAdd(d,-30,(CAST(CP.[ProductPlanStartDate] AS datetime))))
		AND		CP.[EmployerKey] IN ('1', '2', '4', '19', '73')					-- 1 	== Medical UHC
																				-- 2 	== Dental
																				-- 4 	== Medical Aetna
																				-- 19 	== HealthCare FSA
																				-- 73 	== Dental Union
		AND		CO.[OptOutFlag] = 0
		AND 	EL.[LocationFlag] = 0											-- Excluding Test Locations
		AND		D.[DependentsID] NOT IN
				(
					SELECT	[DependentsID]
					FROM	PersonDependentCobraCoverage45
					WHERE	[PersonsID] = D.[PersonsID]
					AND		[DependentsID] IS NOT NULL
				)
		AND		PDCC.[eeEventsID] = 37											-- 37	== Status To Death
		AND		CAST(PDCC.[EventDate] AS datetime) >= (DateAdd(d,-30,(CAST(CP.[ProductPlanStartDate] AS datetime))))
		)

IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 3
		GOTO 	ERRORHANDLER
	END


/************************************************************
		Insert the PERSON Data into  -- DataOutFBOHolmanC07CeridianCOBRAParticipant --
		eeEventsID 11 == Divorce
		eeEventsID 16 == Dependent no longer eligible
************************************************************/
INSERT	INTO DataOutFBOHolmanC07CeridianCOBRAParticipant(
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
		[DependentsID],
		[RecordSource],
		-- [RecType],
		-- [AcctNum],
		[DivCode],
		[UnitCode],
		[LName],
		[FName],
		[MI],
		[Street1],
		[Street2],
		[City],
		[State],
		[Zip],
		[Phone],
		[Gender],
		[SSN],
		[DOB],
		[ESSN],
		[Relt],
		-- [Reserved19],
		[Marital],
		[CountryCode],
		-- [RevisionFlag],
		[QECode],
		[QEDate],
		-- [BenTermDt],
		-- [PaidThru],
		-- [EmplNum],
		[EventType],
		-- [Reserved29],
		-- [FSAAmount],
		-- [Reserved31],
		[HireDate],
/*		-- [MedCar],
		-- [MedOpt],
		-- [MedFamStat],
		-- [DentCar],
		-- [DentOpt],
		-- [DentFamStat],
		-- [VisCar],
		-- [VisOpt],
		-- [VisFamStat],
		-- [HrngCar],
		-- [HrngOpt],
		-- [HrngFamStat],
		-- [PresCar],
		-- [PresOpt],
		-- [PresFamStat],
		-- [OthCar],
		-- [OthOpt],
		-- [OthFamStat],
		-- [Reserved51],
		-- [Subsidized],
		-- [SubsidyEnd],
		-- [Reserved54],
		-- [EmployeeLastName],
		-- [EmployeeFirstName],
		-- [EmployeeMiddleInitial],
		-- [Reserved58],
		-- [OracleDocumentID],
		-- [Reserved60],
		-- [WaitBeginDt],
		-- [MedCovDt],
		-- [Reserved63],
		-- [TableRecordIDMedicalUHC],
		-- [TableRecordIDDental],
		-- [TableRecordIDAetna],
		-- [TableRecordIDFSA],
		-- [ProductBAFFCode],
		-- [ProductBAFFCode1],
		-- [ProductBAFFCode2],
		-- [ProductBAFFCode4],
		-- [ProductBAFFCode19],
		-- [OptionBAFFCode],
		-- [OptionBAFFCode1],
		-- [OptionBAFFCode2],
		-- [OptionBAFFCode4],
		-- [OptionBAFFCode19],
		-- [CoverageLevelBAFFCode],
		-- [CoverageLevelBAFFCode1],
		-- [CoverageLevelBAFFCode2],
		-- [CoverageLevelBAFFCode4],
		-- [CoverageLevelBAFFCode19],
*/		[AdditionalInformation],
/*		-- [CampusProductsID],
		-- [CampusProductsID1],
		-- [CampusProductsID2],
		-- [CampusProductsID4],
		-- [CampusProductsID19],
		-- [CampusOptionsID],
		-- [CampusOptionsID1],
		-- [CampusOptionsID2],
		-- [CampusOptionsID4],
		-- [CampusOptionsID19],
		-- [CampuseeCoverageLevelsID],
		-- [CampuseeCoverageLevelsID1],
		-- [CampuseeCoverageLevelsID2],
		-- [CampuseeCoverageLevelsID4],
		-- [CampuseeCoverageLevelsID19],
		-- [CoverageEndDate1],
		-- [CoverageEndDate2],
		-- [CoverageEndDate4],
		-- [CoverageEndDate19],
*/		[EventDate],
		[eeClassID],
		-- [ProcessOrder],
		[IncludeInFile],
		[ArchiveData],
		[ErrorFlag],
		[ActionFlag]
		)
		(
		SELECT 	DISTINCT
				@intEmployersID,                                               -- [mapEmployersID]
				@intJobsID,                                                    -- [mapJobsID]
				@intFileLoadLogID,                                             -- [mapFileLoadLogID]
				--RecordID,                                                     -- [RecordID]
				P.[PersonsID],                                                    -- [PersonsID]
				D.[MapperID],                                           		-- [SubscriberMapperID]
				1,                                                 -- [IsSubscriber]
				P.[MapperID],                                              -- [PersonsMapperID]
				D.[MapperID],                                           -- [DependentsMapperID]
				D.[MapperID],                                                     -- [MapperID]
				D.[DependentsID],                                                 -- [DependentsID]
				'D',                                                 -- [RecordSource]
				-- P.[RecType],                                                      -- [RecType]
				-- P.[AcctNum],                                                      -- [AcctNum]
				CASE
					WHEN SUBSTRING(EL.[EmployerKey], 4, 2) IN ('71', '72', '74', '75', '76', '81', '91') THEN
							SUBSTRING(EL.[EmployerKey], 4, 2)	
					ELSE 	SUBSTRING(EL.[EmployerKey], 3, 2)
				END,                                    							-- [DivCode]
				CASE
					WHEN SUBSTRING(EL.[EmployerKey], 4, 2) IN ('71', '72', '74', '75', '76', '81', '91') THEN NULL
							-- TD #3735 - Removed line below.  There are Valid UnitCode = 0
							--SUBSTRING(EL.[EmployerKey], 6, 1)	
					WHEN SUBSTRING(EL.[EmployerKey], 4, 2) = '60' THEN
							'1'	
					ELSE 	SUBSTRING(EL.[EmployerKey], 5, 1)
				END,                                    							-- [UnitCode]
				D.[LastName],                                                        -- [LName]
				D.[FirstName],                                                        -- [FName]
				D.[MiddleName],                                                           -- [MI]
				D.[Address],                                                      -- [Street1]
				D.[Address2],                                                      -- [Street2]
				D.[City],                                                         -- [City]
				D.[State],                                                        -- [State]
				D.[Zip],                                                          -- [Zip]
				D.[HomePhone],                                                        -- [Phone]
				D.[eeGenderID],                                                       -- [Gender]
				D.[SSN],                                                          -- [SSN]
				D.[DateOfBirth],                                                          -- [DOB]
				P.[SSN],                                                         -- [ESSN]
				D.[eeDependentRelationID],                                                         -- [Relt]
				-- P.[Reserved19],                                                   -- [Reserved19]
				D.[eeMaritalStatusID],                                                      -- [Marital]
				D.[Country],                                                  -- [CountryCode]
				-- P.[RevisionFlag],                                                 -- [RevisionFlag]
				PDCC.[eeEventsID],                                                       -- [QECode]
				PDCC.[EventDate],                                        			-- [QEDate]
				-- P.[BenTermDt],                                                    -- [BenTermDt]
				-- P.[PaidThru],                                                     -- [PaidThru]
				-- P.[EmplNum],                                                      -- [EmplNum]
				[EventType] = 
					CASE
						WHEN PDCC.[eeEventsID] IN (1, 34) THEN 'H'
						ELSE 'N'
					END,                                                    -- [EventType]
				-- P.[Reserved29],                                                   -- [Reserved29]
				-- [FSAAmount] = ,                                                    -- [FSAAmount]
				-- P.[Reserved31],                                                   -- [Reserved31]
				NULL,                                                     -- [HireDate]
/*				[MedCar] = 
					CASE
						WHEN CP.[EmployerKey] IN ('1', '4') THEN CO.[EmployerKey]
						ELSE NULL
					END,                                                       -- [MedCar]
				[MedOpt] =
					CASE
						WHEN CP.[EmployerKey] IN ('1', '4') THEN CO.[EmployerKey]
						ELSE NULL
					END,                                                       -- [MedOpt]
				[MedFamStat] =
					CASE
						WHEN CP.[EmployerKey] IN ('1', '4') THEN PC.[eeCoverageLevelsID]
						ELSE NULL
					END,                                                       -- [MedFamStat]
				[DentCar] = 
					CASE
						WHEN CP.[EmployerKey] = '2' THEN CO.[EmployerKey]
						ELSE NULL
					END,                                                       -- [DentCar]
				[DentOpt] = 
					CASE
						WHEN CP.[EmployerKey] = '2' THEN CO.[EmployerKey]
						ELSE NULL
					END,                                                       -- [DentOpt]
				[DentFamStat] =
					CASE
						WHEN CP.[EmployerKey] = '2' THEN PC.[eeCoverageLevelsID]
						ELSE NULL
					END,                                                       -- [DentFamStat]
				-- P.[VisCar],                                                       -- [VisCar]
				-- P.[VisOpt],                                                       -- [VisOpt]
				-- P.[VisFamStat],                                                   -- [VisFamStat]
				-- P.[HrngCar],                                                      -- [HrngCar]
				-- P.[HrngOpt],                                                      -- [HrngOpt]
				-- P.[HrngFamStat],                                                  -- [HrngFamStat]
				-- P.[PresCar],                                                      -- [PresCar]
				-- P.[PresOpt],                                                      -- [PresOpt]
				-- P.[PresFamStat],                                                  -- [PresFamStat]
				[OthCar] = 
					CASE
						WHEN CP.[EmployerKey] = '4' THEN 'OTH'
						ELSE NULL
					END,                                                       -- [OthCar]
				[OthOpt] = 
					CASE
						WHEN CP.[EmployerKey] = '4' THEN 'N'
						ELSE NULL
					END,                                                       -- [OthOpt]
				[OthFamStat] =
					CASE
						WHEN CP.[EmployerKey] = '4' THEN PC.[eeCoverageLevelsID]
						ELSE NULL
					END,                                                       -- [OthFamStat]
				-- P.[Reserved51],                                                   -- [Reserved51]
				-- P.[Subsidized],                                                   -- [Subsidized]
				-- P.[SubsidyEnd],                                                   -- [SubsidyEnd]
				-- P.[Reserved54],                                                   -- [Reserved54]
				-- P.[EmployeeLastName],                                             -- [EmployeeLastName]
				-- P.[EmployeeFirstName],                                            -- [EmployeeFirstName]
				-- P.[EmployeeMiddleInitial],                                        -- [EmployeeMiddleInitial]
				-- P.[Reserved58],                                                   -- [Reserved58]
				-- P.[OracleDocumentID],                                             -- [OracleDocumentID]
				-- P.[Reserved60],                                                   -- [Reserved60]
				-- P.[WaitBeginDt],                                                  -- [WaitBeginDt]
				-- P.[MedCovDt],                                                     -- [MedCovDt]
				-- P.[Reserved63],                                                   -- [Reserved63]
				[TableRecordIDMedicalUHC] =
					CASE
						WHEN CP.[EmployerKey] = '1' THEN PDCC.[TableRecordID]
						ELSE NULL
					END,                                                       -- [TableRecordIDMedicalUHC]
				[TableRecordIDDental] =
					CASE
						WHEN CP.[EmployerKey] = '2' THEN PDCC.[TableRecordID]
						ELSE NULL
					END,                                                       -- [TableRecordIDDental]
				[TableRecordIDAetna] =
					CASE
						WHEN CP.[EmployerKey] = '4' THEN PDCC.[TableRecordID]
						ELSE NULL
					END,                                                       -- [TableRecordIDAetna]
				[TableRecordIDFSA] =
					CASE
						WHEN CP.[EmployerKey] = '19' THEN PDCC.[TableRecordID]
						ELSE NULL
					END,                                                       -- [TableRecordIDFSA]
				-- P.[ProductBAFFCode],                                              -- [ProductBAFFCode]
				[ProductBAFFCode1] =
					CASE
						WHEN CP.[EmployerKey] = '1' THEN CP.[EmployerKey]
						ELSE NULL
					END,                                                       -- [ProductBAFFCode1]
				[ProductBAFFCode2] =
					CASE
						WHEN CP.[EmployerKey] = '2' THEN CP.[EmployerKey]
						ELSE NULL
					END,                                                       -- [ProductBAFFCode2]
				[ProductBAFFCode4] =
					CASE
						WHEN CP.[EmployerKey] = '4' THEN CP.[EmployerKey]
						ELSE NULL
					END,                                                       -- [ProductBAFFCode4]
				[ProductBAFFCode19] =
					CASE
						WHEN CP.[EmployerKey] = '19' THEN CP.[EmployerKey]
						ELSE NULL
					END,                                                       -- [ProductBAFFCode19]
				-- P.[OptionBAFFCode],                                               -- [OptionBAFFCode]
				[OptionBAFFCode1] =
					CASE
						WHEN CP.[EmployerKey] = '1' THEN CO.[EmployerKey]
						ELSE NULL
					END,                                                       -- [OptionBAFFCode1]
				[OptionBAFFCode2] =
					CASE
						WHEN CP.[EmployerKey] = '2' THEN CO.[EmployerKey]
						ELSE NULL
					END,                                                       -- [OptionBAFFCode2]
				[OptionBAFFCode4] =
					CASE
						WHEN CP.[EmployerKey] = '4' THEN CO.[EmployerKey]
						ELSE NULL
					END,                                                       -- [OptionBAFFCode4]
				[OptionBAFFCode19] =
					CASE
						WHEN CP.[EmployerKey] = '19' THEN CO.[EmployerKey]
						ELSE NULL
					END,                                                       -- [OptionBAFFCode19]
				-- P.[CoverageLevelBAFFCode],                                        -- [CoverageLevelBAFFCode]
				[CoverageLevelBAFFCode1] =
					CASE
						WHEN CP.[EmployerKey] = '1' THEN PC.[eeCoverageLevelsID]
						ELSE NULL
					END,                                                       -- [CoverageLevelBAFFCode1]
				[CoverageLevelBAFFCode2] =
					CASE
						WHEN CP.[EmployerKey] = '2' THEN PC.[eeCoverageLevelsID]
						ELSE NULL
					END,                                                       -- [CoverageLevelBAFFCode2]
				[CoverageLevelBAFFCode4] =
					CASE
						WHEN CP.[EmployerKey] = '4' THEN PC.[eeCoverageLevelsID]
						ELSE NULL
					END,                                                       -- [CoverageLevelBAFFCode4]
				[CoverageLevelBAFFCode19] =
					CASE
						WHEN CP.[EmployerKey] = '19' THEN PC.[eeCoverageLevelsID]
						ELSE NULL
					END,                                                       -- [CoverageLevelBAFFCode19]
*/				CAST(PDCC.[eeEventsID] AS varchar),                                        -- [AdditionalInformation]
/*				-- P.[CampusProductsID],                 -- [CampusProductsID]
				[CampusProductsID1] =
					CASE
						WHEN CP.[EmployerKey] = '1' THEN PC.[ProductsID]
						ELSE NULL
					END,                                                       -- [CampusProductsID1]
				[CampusProductsID2] =
					CASE
						WHEN CP.[EmployerKey] = '2' THEN PC.[ProductsID]
						ELSE NULL
					END,                                                       -- [CampusProductsID2]
				[CampusProductsID4] =
					CASE
						WHEN CP.[EmployerKey] = '4' THEN PC.[ProductsID]
						ELSE NULL
					END,                                                       -- [CampusProductsID4]
				[CampusProductsID19] =
					CASE
						WHEN CP.[EmployerKey] = '19' THEN PC.[ProductsID]
						ELSE NULL
					END,                                                       -- [CampusProductsID19]
				-- P.[CampusOptionsID],                                              -- [CampusOptionsID]
				[CampusOptionsID1] =
					CASE
						WHEN CP.[EmployerKey] = '1' THEN PC.[OptionsID]
						ELSE NULL
					END,                                                       -- [CampusOptionsID1]
				[CampusOptionsID2] =
					CASE
						WHEN CP.[EmployerKey] = '2' THEN PC.[OptionsID]
						ELSE NULL
					END,                                                       -- [CampusOptionsID2]
				[CampusOptionsID4] =
					CASE
						WHEN CP.[EmployerKey] = '4' THEN PC.[OptionsID]
						ELSE NULL
					END,                                                       -- [CampusOptionsID4]
				[CampusOptionsID19] =
					CASE
						WHEN CP.[EmployerKey] = '19' THEN PC.[OptionsID]
						ELSE NULL
					END,                                                       -- [CampusOptionsID19]
				-- P.[CampuseeCoverageLevelsID],                                     -- [CampuseeCoverageLevelsID]
				[CampuseeCoverageLevelsID1] =
					CASE
						WHEN CP.[EmployerKey] = '1' THEN PC.[eeCoverageLevelsID]
						ELSE NULL
					END,                                                       -- [CoverageLevelBAFFCode1]
				[CampuseeCoverageLevelsID2] =
					CASE
						WHEN CP.[EmployerKey] = '2' THEN PC.[eeCoverageLevelsID]
						ELSE NULL
					END,                                                       -- [CoverageLevelBAFFCode2]
				[CampuseeCoverageLevelsID4] =
					CASE
						WHEN CP.[EmployerKey] = '4' THEN PC.[eeCoverageLevelsID]
						ELSE NULL
					END,                                                       -- [CoverageLevelBAFFCode4]
				[CampuseeCoverageLevelsID19] =
					CASE
						WHEN CP.[EmployerKey] = '19' THEN PC.[eeCoverageLevelsID]
						ELSE NULL
					END,                                                       -- [CoverageLevelBAFFCode19]
				[CoverageEndDate1] =
					CASE
						WHEN CP.[EmployerKey] = '1' THEN PDCC.[CoverageEndDate]
						ELSE NULL
					END,                                                       -- [CoverageEndDate1]
				[CoverageEndDate2] =
					CASE
						WHEN CP.[EmployerKey] = '2' THEN PDCC.[CoverageEndDate]
						ELSE NULL
					END,                                                       -- [CoverageEndDate2]
				[CoverageEndDate4] =
					CASE
						WHEN CP.[EmployerKey] = '4' THEN PDCC.[CoverageEndDate]
						ELSE NULL
					END,                                                       -- [CoverageEndDate4]
				[CoverageEndDate19] =
					CASE
						WHEN CP.[EmployerKey] = '19' THEN PDCC.[CoverageEndDate]
						ELSE NULL
					END,                                                       -- [CoverageEndDate19]
*/				PDCC.[EventDate],													-- [EventDate],
				CAST(CL.[EmployerKey] AS int),												-- [eeClassID],
				-- P.[ProcessOrder],                                                 -- [ProcessOrder]
				1,                                                -- [IncludeInFile]
				1,                                                  -- [ArchiveData]
				NULL,                                                           -- [ErrorFlag]
				'CO'                                   -- [ActionFlag]
		FROM 	Persons50 P 
				INNER JOIN PersonDependentCobraCoverage45 	AS PDCC	ON 	PDCC.[PersonsID] 			= 	P.[PersonsID]
				INNER JOIN PersonCoverage50 				AS PC	ON 	PC.[PersonsID] 				= 	P.[PersonsID]
																	AND	PC.[PersonsID] 				= 	PDCC.[PersonsID]
																	AND PC.[ProductsID] 			= 	PDCC.[ProductsID]
																	AND PC.[OptionsID] 				= 	PDCC.[OptionsID]
				INNER JOIN camEmployersLocation 			AS EL 	ON 	EL.[EmployersLocationID] 	= 	P.[EmployersLocationID]
				INNER JOIN camProducts 						AS CP 	ON 	CP.[ProductsID] 			= 	PDCC.[ProductsID]
				INNER JOIN camOptions 						AS CO	ON 	CO.[ProductsID] 			= 	PDCC.[ProductsID]
																	AND CO.[OptionsID] 				= 	PDCC.[OptionsID]
				INNER JOIN camClasses						AS CL	ON	CL.[EmployersID]			= 	P.[EmployersID]
																	AND	CL.[eeClassID]				= 	P.[eeClassID]
				INNER JOIN Dependents50						AS D	ON 	D.[DependentsID]			=	PDCC.[DependentsID]
		WHERE	P.[mapJobsID] = @intJobsID
		AND		PDCC.[DependentsID] IS NOT NULL
		AND		ISNULL(PC.[CoverageBeginDate], '') != ISNULL(PDCC.[CoverageEndDate], '')
		AND		CAST(PDCC.[CoverageEndDate] AS datetime) >= (DateAdd(d,-30,(CAST(CP.[ProductPlanStartDate] AS datetime))))
		AND		CP.[EmployerKey] IN ('1', '2', '4', '19', '73')					-- 1 	== Medical UHC
																				-- 2 	== Dental
																				-- 4 	== Medical Aetna
																				-- 19 	== HealthCare FSA
																				-- 73 	== Dental Union
		AND		CO.[OptOutFlag] = 0
		AND 	EL.[LocationFlag] = 0											-- Excluding Test Locations
		AND		PDCC.[eeEventsID] IN (11, 16)									-- 11 == Divorce
																				-- 16 == Dependent no longer eligible
		AND		D.[DependentsID] NOT IN
				(
					SELECT	[DependentsID]
					FROM	DataOutFBOHolmanC07CeridianCOBRAParticipant
					WHERE	[mapJobsID] = @intJobsID
					AND		[DependentsID] IS NOT NULL
				)
		AND		CAST(PDCC.[EventDate] AS datetime) >= (DateAdd(d,-30,(CAST(CP.[ProductPlanStartDate] AS datetime))))
		)

IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 4
		GOTO 	ERRORHANDLER
	END


/************************************************************
		Insert the PERSON Data into  -- DataOutFBOHolmanC07CeridianCOBRAParticipant --
		New Hires
************************************************************/
INSERT	INTO DataOutFBOHolmanC07CeridianCOBRAParticipant(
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
		[DependentsID],
		[RecordSource],
		-- [RecType],
		-- [AcctNum],
		[DivCode],
		[UnitCode],
		[LName],
		[FName],
		[MI],
		[Street1],
		[Street2],
		[City],
		[State],
		[Zip],
		[Phone],
		[Gender],
		[SSN],
		[DOB],
		[ESSN],
		[Relt],
		-- [Reserved19],
		[Marital],
		[CountryCode],
		-- [RevisionFlag],
		[QECode],
		[QEDate],
		-- [BenTermDt],
		-- [PaidThru],
		-- [EmplNum],
		[EventType],
		-- [Reserved29],
		-- [FSAAmount],
		-- [Reserved31],
		[HireDate],
		-- [MedCar],
		-- [MedOpt],
		-- [MedFamStat],
		-- [DentCar],
		-- [DentOpt],
		-- [DentFamStat],
		-- [VisCar],
		-- [VisOpt],
		-- [VisFamStat],
		-- [HrngCar],
		-- [HrngOpt],
		-- [HrngFamStat],
		-- [PresCar],
		-- [PresOpt],
		-- [PresFamStat],
		-- [OthCar],
		-- [OthOpt],
		-- [OthFamStat],
		-- [Reserved51],
		-- [Subsidized],
		-- [SubsidyEnd],
		-- [Reserved54],
		-- [EmployeeLastName],
		-- [EmployeeFirstName],
		-- [EmployeeMiddleInitial],
		-- [Reserved58],
		-- [OracleDocumentID],
		-- [Reserved60],
		-- [WaitBeginDt],
		-- [MedCovDt],
		-- [Reserved63],
		-- [TableRecordIDMedicalUHC],
		-- [TableRecordIDDental],
		-- [TableRecordIDAetna],
		-- [TableRecordIDFSA],
		-- [ProductBAFFCode],
		-- [ProductBAFFCode1],
		-- [ProductBAFFCode2],
		-- [ProductBAFFCode4],
		-- [ProductBAFFCode19],
		-- [OptionBAFFCode],
		-- [OptionBAFFCode1],
		-- [OptionBAFFCode2],
		-- [OptionBAFFCode4],
		-- [OptionBAFFCode19],
		-- [CoverageLevelBAFFCode],
		-- [CoverageLevelBAFFCode1],
		-- [CoverageLevelBAFFCode2],
		-- [CoverageLevelBAFFCode4],
		-- [CoverageLevelBAFFCode19],
		-- [AdditionalInformation],
		-- [CampusProductsID],
		-- [CampusProductsID1],
		-- [CampusProductsID2],
		-- [CampusProductsID4],
		-- [CampusProductsID19],
		-- [CampusOptionsID],
		-- [CampusOptionsID1],
		-- [CampusOptionsID2],
		-- [CampusOptionsID4],
		-- [CampusOptionsID19],
		-- [CampuseeCoverageLevelsID],
		-- [CampuseeCoverageLevelsID1],
		-- [CampuseeCoverageLevelsID2],
		-- [CampuseeCoverageLevelsID4],
		-- [CampuseeCoverageLevelsID19],
		-- [CoverageEndDate1],
		-- [CoverageEndDate2],
		-- [CoverageEndDate4],
		-- [CoverageEndDate19],
		[EventDate],
		[eeClassID],
		-- [ProcessOrder],
		[IncludeInFile],
		[ArchiveData],
		[ErrorFlag],
		[ActionFlag]
		)
		(
		SELECT 	DISTINCT
				@intEmployersID,                                               -- [mapEmployersID]
				@intJobsID,                                                    -- [mapJobsID]
				@intFileLoadLogID,                                             -- [mapFileLoadLogID]
				--RecordID,                                                     -- [RecordID]
				P.[PersonsID],                                                    -- [PersonsID]
				P.[MapperID],                                           		-- [SubscriberMapperID]
				1,                                                 -- [IsSubscriber]
				P.[MapperID],                                              -- [PersonsMapperID]
				Null,                                           -- [DependentsMapperID]
				P.[MapperID],                                                     -- [MapperID]
				Null,                                                 -- [DependentsID]
				'P',                                                 -- [RecordSource]
				-- P.[RecType],                                                      -- [RecType]
				-- P.[AcctNum],                                                      -- [AcctNum]
				CASE
					WHEN SUBSTRING(EL.[EmployerKey], 4, 2) IN ('71', '72', '74', '75', '76', '81', '91') THEN
							SUBSTRING(EL.[EmployerKey], 4, 2)	
					ELSE 	SUBSTRING(EL.[EmployerKey], 3, 2)
				END,                                    							-- [DivCode]
				CASE
					WHEN SUBSTRING(EL.[EmployerKey], 4, 2) IN ('71', '72', '74', '75', '76', '81', '91') THEN NULL
							-- TD #3735 - Removed line below.  There are Valid UnitCode = 0
							--SUBSTRING(EL.[EmployerKey], 6, 1)	
					WHEN SUBSTRING(EL.[EmployerKey], 4, 2) = '60' THEN
							'1'	
					ELSE 	SUBSTRING(EL.[EmployerKey], 5, 1)
				END,                                    							-- [UnitCode]
				P.[LastName],                                                        -- [LName]
				P.[FirstName],                                                        -- [FName]
				P.[MiddleName],                                                           -- [MI]
				P.[Address],                                                      -- [Street1]
				P.[Address2],                                                      -- [Street2]
				P.[City],                                                         -- [City]
				P.[State],                                                        -- [State]
				P.[Zip],                                                          -- [Zip]
				P.[HomePhone],                                                        -- [Phone]
				P.[eeGenderID],                                                       -- [Gender]
				P.[SSN],                                                          -- [SSN]
				P.[DateOfBirth],                                                          -- [DOB]
				P.[SSN],                                                         -- [ESSN]
				'-1',                                                         -- [Relt]
				-- P.[Reserved19],                                                   -- [Reserved19]
				P.[eeMaritalStatusID],                                                      -- [Marital]
				P.[Country],                                                  -- [CountryCode]
				-- P.[RevisionFlag],                                                 -- [RevisionFlag]
				PC.[eeEventID],                                                       -- [QECode]
				PC.[EventDate],                                        			-- [QEDate]
				-- P.[BenTermDt],                                                    -- [BenTermDt]
				-- P.[PaidThru],                                                     -- [PaidThru]
				-- P.[EmplNum],                                                      -- [EmplNum]
				[EventType] = 
					CASE
						WHEN PC.[eeEventID] IN (1, 34) THEN 'H'
						ELSE 'N'
					END,                                                    -- [EventType]
				-- P.[Reserved29],                                                   -- [Reserved29]
				-- [FSAAmount] = ,                                                    -- [FSAAmount]
				-- P.[Reserved31],                                                   -- [Reserved31]
				P.[HireDate],                                                     -- [HireDate]
/*				[MedCar] = 
					CASE
						WHEN CP.[EmployerKey] IN ('1', '4') THEN CO.[EmployerKey]
						ELSE NULL
					END,                                                       -- [MedCar]
				[MedOpt] =
					CASE
						WHEN CP.[EmployerKey] IN ('1', '4') THEN CO.[EmployerKey]
						ELSE NULL
					END,                                                       -- [MedOpt]
				[MedFamStat] =
					CASE
						WHEN CP.[EmployerKey] IN ('1', '4') THEN PC.[eeCoverageLevelsID]
						ELSE NULL
					END,                                                       -- [MedFamStat]
				[DentCar] = 
					CASE
						WHEN CP.[EmployerKey] = '2' THEN CO.[EmployerKey]
						ELSE NULL
					END,                                                       -- [DentCar]
				[DentOpt] = 
					CASE
						WHEN CP.[EmployerKey] = '2' THEN CO.[EmployerKey]
						ELSE NULL
					END,                                                       -- [DentOpt]
				[DentFamStat] =
					CASE
						WHEN CP.[EmployerKey] = '2' THEN PC.[eeCoverageLevelsID]
						ELSE NULL
					END,                                                       -- [DentFamStat]
				-- P.[VisCar],                                                       -- [VisCar]
				-- P.[VisOpt],                                                       -- [VisOpt]
				-- P.[VisFamStat],                                                   -- [VisFamStat]
				-- P.[HrngCar],                                                      -- [HrngCar]
				-- P.[HrngOpt],                                                      -- [HrngOpt]
				-- P.[HrngFamStat],                                                  -- [HrngFamStat]
				-- P.[PresCar],                                                      -- [PresCar]
				-- P.[PresOpt],                                                      -- [PresOpt]
				-- P.[PresFamStat],                                                  -- [PresFamStat]
				[OthCar] = 
					CASE
						WHEN CP.[EmployerKey] = '4' THEN 'OTH'
						ELSE NULL
					END,                                                       -- [OthCar]
				[OthOpt] = 
					CASE
						WHEN CP.[EmployerKey] = '4' THEN 'N'
						ELSE NULL
					END,                                                       -- [OthOpt]
				[OthFamStat] =
					CASE
						WHEN CP.[EmployerKey] = '4' THEN PC.[eeCoverageLevelsID]
						ELSE NULL
					END,                                                       -- [OthFamStat]
				-- P.[Reserved51],                                                   -- [Reserved51]
				-- P.[Subsidized],                                                   -- [Subsidized]
				-- P.[SubsidyEnd],        -- [SubsidyEnd]
				-- P.[Reserved54],                                                   -- [Reserved54]
				-- P.[EmployeeLastName],                                             -- [EmployeeLastName]
				-- P.[EmployeeFirstName],                                            -- [EmployeeFirstName]
				-- P.[EmployeeMiddleInitial],                                        -- [EmployeeMiddleInitial]
				-- P.[Reserved58],                                                   -- [Reserved58]
				-- P.[OracleDocumentID],                                             -- [OracleDocumentID]
				-- P.[Reserved60],                                                   -- [Reserved60]
				-- P.[WaitBeginDt],                                                  -- [WaitBeginDt]
				-- P.[MedCovDt],                                                     -- [MedCovDt]
				-- P.[Reserved63],                                                   -- [Reserved63]
				[TableRecordIDMedicalUHC] =
					CASE
						WHEN CP.[EmployerKey] = '1' THEN PDCC.[TableRecordID]
						ELSE NULL
					END,                                                       -- [TableRecordIDMedicalUHC]
				[TableRecordIDDental] =
					CASE
						WHEN CP.[EmployerKey] = '2' THEN PDCC.[TableRecordID]
						ELSE NULL
					END,                                                       -- [TableRecordIDDental]
				[TableRecordIDAetna] =
					CASE
						WHEN CP.[EmployerKey] = '4' THEN PDCC.[TableRecordID]
						ELSE NULL
					END,                                                       -- [TableRecordIDAetna]
				[TableRecordIDFSA] =
					CASE
						WHEN CP.[EmployerKey] = '19' THEN PDCC.[TableRecordID]
						ELSE NULL
					END,                                                       -- [TableRecordIDFSA]
				-- P.[ProductBAFFCode],                                              -- [ProductBAFFCode]
				[ProductBAFFCode1] =
					CASE
						WHEN CP.[EmployerKey] = '1' THEN CP.[EmployerKey]
						ELSE NULL
					END,                                                       -- [ProductBAFFCode1]
				[ProductBAFFCode2] =
					CASE
						WHEN CP.[EmployerKey] = '2' THEN CP.[EmployerKey]
						ELSE NULL
					END,                                                       -- [ProductBAFFCode2]
				[ProductBAFFCode4] =
					CASE
						WHEN CP.[EmployerKey] = '4' THEN CP.[EmployerKey]
						ELSE NULL
					END,                                                       -- [ProductBAFFCode4]
				[ProductBAFFCode19] =
					CASE
						WHEN CP.[EmployerKey] = '19' THEN CP.[EmployerKey]
						ELSE NULL
					END,                                                       -- [ProductBAFFCode19]
				-- P.[OptionBAFFCode],                                               -- [OptionBAFFCode]
				[OptionBAFFCode1] =
					CASE
						WHEN CP.[EmployerKey] = '1' THEN CO.[EmployerKey]
						ELSE NULL
					END,                                                       -- [OptionBAFFCode1]
				[OptionBAFFCode2] =
					CASE
						WHEN CP.[EmployerKey] = '2' THEN CO.[EmployerKey]
						ELSE NULL
					END,                                                       -- [OptionBAFFCode2]
				[OptionBAFFCode4] =
					CASE
						WHEN CP.[EmployerKey] = '4' THEN CO.[EmployerKey]
						ELSE NULL
					END,                                                       -- [OptionBAFFCode4]
				[OptionBAFFCode19] =
					CASE
						WHEN CP.[EmployerKey] = '19' THEN CO.[EmployerKey]
						ELSE NULL
					END,                                                       -- [OptionBAFFCode19]
				-- P.[CoverageLevelBAFFCode],                                        -- [CoverageLevelBAFFCode]
				[CoverageLevelBAFFCode1] =
					CASE
						WHEN CP.[EmployerKey] = '1' THEN PC.[eeCoverageLevelsID]
						ELSE NULL
					END,                                                       -- [CoverageLevelBAFFCode1]
				[CoverageLevelBAFFCode2] =
					CASE
						WHEN CP.[EmployerKey] = '2' THEN PC.[eeCoverageLevelsID]
						ELSE NULL
					END,                                                       -- [CoverageLevelBAFFCode2]
				[CoverageLevelBAFFCode4] =
					CASE
						WHEN CP.[EmployerKey] = '4' THEN PC.[eeCoverageLevelsID]
						ELSE NULL
					END,                                                       -- [CoverageLevelBAFFCode4]
				[CoverageLevelBAFFCode19] =
					CASE
						WHEN CP.[EmployerKey] = '19' THEN PC.[eeCoverageLevelsID]
						ELSE NULL
					END,                                                       -- [CoverageLevelBAFFCode19]
				-- P.[AdditionalInformation],                                        -- [AdditionalInformation]
				-- P.[CampusProductsID],                                             -- [CampusProductsID]
				[CampusProductsID1] =
					CASE
						WHEN CP.[EmployerKey] = '1' THEN PC.[ProductsID]
						ELSE NULL
					END,                                                       -- [CampusProductsID1]
				[CampusProductsID2] =
					CASE
						WHEN CP.[EmployerKey] = '2' THEN PC.[ProductsID]
						ELSE NULL
					END,                                                       -- [CampusProductsID2]
				[CampusProductsID4] =
					CASE
						WHEN CP.[EmployerKey] = '4' THEN PC.[ProductsID]
						ELSE NULL
					END,                                                       -- [CampusProductsID4]
				[CampusProductsID19] =
					CASE
						WHEN CP.[EmployerKey] = '19' THEN PC.[ProductsID]
						ELSE NULL
					END,                                                       -- [CampusProductsID19]
				-- P.[CampusOptionsID],                                              -- [CampusOptionsID]
				[CampusOptionsID1] =
					CASE
						WHEN CP.[EmployerKey] = '1' THEN PC.[OptionsID]
						ELSE NULL
					END,                                                       -- [CampusOptionsID1]
				[CampusOptionsID2] =
					CASE
						WHEN CP.[EmployerKey] = '2' THEN PC.[OptionsID]
						ELSE NULL
					END,                                                       -- [CampusOptionsID2]
				[CampusOptionsID4] =
					CASE
						WHEN CP.[EmployerKey] = '4' THEN PC.[OptionsID]
						ELSE NULL
					END,                                                       -- [CampusOptionsID4]
				[CampusOptionsID19] =
					CASE
						WHEN CP.[EmployerKey] = '19' THEN PC.[OptionsID]
						ELSE NULL
					END,                                                       -- [CampusOptionsID19]
				-- P.[CampuseeCoverageLevelsID],                                     -- [CampuseeCoverageLevelsID]
				[CampuseeCoverageLevelsID1] =
					CASE
						WHEN CP.[EmployerKey] = '1' THEN PC.[eeCoverageLevelsID]
						ELSE NULL
					END,                                                       -- [CoverageLevelBAFFCode1]
				[CampuseeCoverageLevelsID2] =
					CASE
						WHEN CP.[EmployerKey] = '2' THEN PC.[eeCoverageLevelsID]
						ELSE NULL
					END,                                                       -- [CoverageLevelBAFFCode2]
				[CampuseeCoverageLevelsID4] =
					CASE
						WHEN CP.[EmployerKey] = '4' THEN PC.[eeCoverageLevelsID]
						ELSE NULL
					END,                                                       -- [CoverageLevelBAFFCode4]
				[CampuseeCoverageLevelsID19] =
					CASE
						WHEN CP.[EmployerKey] = '19' THEN PC.[eeCoverageLevelsID]
						ELSE NULL
					END,                                                       -- [CoverageLevelBAFFCode19]
				[CoverageEndDate1] =
					CASE
						WHEN CP.[EmployerKey] = '1' THEN PDCC.[CoverageEndDate]
						ELSE NULL
					END,                                                       -- [CoverageEndDate1]
				[CoverageEndDate2] =
					CASE
						WHEN CP.[EmployerKey] = '2' THEN PDCC.[CoverageEndDate]
						ELSE NULL
					END,                                                       -- [CoverageEndDate2]
				[CoverageEndDate4] =
					CASE
						WHEN CP.[EmployerKey] = '4' THEN PDCC.[CoverageEndDate]
						ELSE NULL
					END,                                                       -- [CoverageEndDate4]
				[CoverageEndDate19] =
					CASE
						WHEN CP.[EmployerKey] = '19' THEN PDCC.[CoverageEndDate]
						ELSE NULL
					END,                                                       -- [CoverageEndDate19]
*/				PC.[EventDate],													-- [EventDate],
				CAST(CL.[EmployerKey] AS int),												-- [eeClassID],
				-- P.[ProcessOrder],                                                 -- [ProcessOrder]
				1,                                                -- [IncludeInFile]
				1,                                                  -- [ArchiveData]
				NULL,                                                           -- [ErrorFlag]
				'NH'                                                            -- [ActionFlag]
		FROM 	Persons50 P 
				INNER JOIN PersonCoverage50 				AS PC	ON 	PC.[PersonsID] 				= P.[PersonsID]
																	AND	PC.[PersonsID] 				= PC.[PersonsID]
																	AND PC.[ProductsID] 			= PC.[ProductsID]
																	AND PC.[OptionsID] 				= PC.[OptionsID]
				INNER JOIN camEmployersLocation 			AS EL 	ON 	EL.[EmployersLocationID] 	= P.[EmployersLocationID]
				INNER JOIN camProducts 						AS CP 	ON 	CP.[ProductsID] 			= PC.[ProductsID]
				INNER JOIN camOptions 						AS CO	ON 	CO.[ProductsID] 			= PC.[ProductsID]
																	AND CO.[OptionsID] 				= PC.[OptionsID]
				INNER JOIN camClasses						AS CL	ON	CL.[EmployersID]			= P.[EmployersID]
																	AND	CL.[eeClassID]				= P.[eeClassID]
		WHERE	P.[mapJobsID] = @intJobsID
		AND		CP.[EmployerKey] IN ('1', '2', '4', '19', '73')					-- 1 	== Medical UHC
																				-- 2 	== Dental
																				-- 4 	== Medical Aetna
																				-- 19 	== HealthCare FSA
																				-- 73 	== Dental Union
		AND		CP.[COBRA_Flag] = '1' 											-- 1	==	COBRA products
		AND		CO.[OptOutFlag] = 0
		AND 	EL.[LocationFlag] = 0											-- Excluding Test Locations
		AND		PC.[eeEventID] IN (1, 34)										-- 1	== New Hire
		AND		(
					PC.[CoverageEndDate] IS NULL OR
					CAST(PC.[CoverageEndDate] AS datetime) >= (DateAdd(d,-30,(CAST(CP.[ProductPlanStartDate] AS datetime))))
				)
		AND		P.[MapperID] NOT IN
				(
					SELECT	[PersonsMapperID]
					FROM	DataOutFBOHolmanC07CeridianCOBRAParticipant
					WHERE	[mapJobsID] = @intJobsID
					AND		[DependentsMapperID] IS NULL
				)
		AND		CAST(PC.[EventDate] AS datetime) >= (DateAdd(d,-30,(CAST(CP.[ProductPlanStartDate] AS datetime))))
		)


IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 3
		GOTO 	ERRORHANDLER
	END


/************************************************************
		Update data for Medical UHC - COBRA
************************************************************/
-- Employee
UPDATE	DOP
SET		[MedCar] = CO.[EmployerKey],                                            -- [MedCar]
		[MedOpt] = CO.[EmployerKey],                                            -- [MedOpt]
		[MedFamStat] = PC.[eeCoverageLevelsID],                                 -- [MedFamStat]
		[TableRecordIDMedicalUHC] = PDCC.[TableRecordID],                       -- [TableRecordIDMedicalUHC]
		[ProductBAFFCode1] = CP.[EmployerKey],                                  -- [ProductBAFFCode1]
		[OptionBAFFCode1] = CO.[EmployerKey],                                   -- [OptionBAFFCode1]
		[CoverageLevelBAFFCode1] = PC.[eeCoverageLevelsID],                     -- [CoverageLevelBAFFCode1]
		[CampusProductsID1] = PC.[ProductsID],                                  -- [CampusProductsID1]
		[CampusOptionsID1] = PC.[OptionsID],                                    -- [CampusOptionsID1]
		[CampuseeCoverageLevelsID1] = PC.[eeCoverageLevelsID],                  -- [CoverageLevelBAFFCode1]
		[CoverageEndDate1] = PDCC.[CoverageEndDate]                            	-- [CoverageEndDate1]
FROM 	DataOutFBOHolmanC07CeridianCOBRAParticipant AS DOP 
		INNER JOIN PersonDependentCobraCoverage45 	AS PDCC	ON 	PDCC.[PersonsID] 	= DOP.[PersonsID]
		INNER JOIN PersonCoverage50 				AS PC	ON 	PC.[PersonsID] 		= DOP.[PersonsID]
															AND	PC.[PersonsID] 		= PDCC.[PersonsID]
															AND PC.[ProductsID] 	= PDCC.[ProductsID]
															AND PC.[OptionsID] 		= PDCC.[OptionsID]
		INNER JOIN camProducts 						AS CP 	ON 	CP.[ProductsID] 	= PDCC.[ProductsID]
		INNER JOIN camOptions 						AS CO	ON 	CO.[ProductsID] 	= PDCC.[ProductsID]
															AND CO.[OptionsID] 		= PDCC.[OptionsID]
WHERE	DOP.[mapJobsID] = @intJobsID
AND		DOP.[DependentsID] IS NULL
AND		DOP.[ActionFlag] = 'CO'
AND		CP.[EmployerKey] = '1'													-- 1 	== Medical UHC
AND		CO.[OptOutFlag] = 0


-- Dependent NON Death
UPDATE	DOP
SET		[MedCar] = CO.[EmployerKey],                                            -- [MedCar]
		[MedOpt] = CO.[EmployerKey],                                            -- [MedOpt]
		[MedFamStat] = PC.[eeCoverageLevelsID],                                 -- [MedFamStat]
		[TableRecordIDMedicalUHC] = PDCC.[TableRecordID],                       -- [TableRecordIDMedicalUHC]
		[ProductBAFFCode1] = CP.[EmployerKey],                                  -- [ProductBAFFCode1]
		[OptionBAFFCode1] = CO.[EmployerKey],                                   -- [OptionBAFFCode1]
		[CoverageLevelBAFFCode1] = PC.[eeCoverageLevelsID],                     -- [CoverageLevelBAFFCode1]
		[CampusProductsID1] = PC.[ProductsID],                                  -- [CampusProductsID1]
		[CampusOptionsID1] = PC.[OptionsID],                                    -- [CampusOptionsID1]
		[CampuseeCoverageLevelsID1] = PC.[eeCoverageLevelsID],                  -- [CoverageLevelBAFFCode1]
		[CoverageEndDate1] = PDCC.[CoverageEndDate]                            	-- [CoverageEndDate1]
FROM 	DataOutFBOHolmanC07CeridianCOBRAParticipant AS DOP 
		INNER JOIN PersonDependentCobraCoverage45 	AS PDCC	ON 	PDCC.[PersonsID] 	= DOP.[PersonsID]
															AND PDCC.[DependentsID] = DOP.[DependentsID]
		INNER JOIN PersonCoverage50 				AS PC	ON 	PC.[PersonsID] 		= DOP.[PersonsID]
															AND	PC.[PersonsID] 		= PDCC.[PersonsID]
															AND PC.[ProductsID] 	= PDCC.[ProductsID]
		INNER JOIN camProducts 						AS CP 	ON 	CP.[ProductsID] 	= PDCC.[ProductsID]
		INNER JOIN camOptions 						AS CO	ON 	CO.[ProductsID] 	= PDCC.[ProductsID]
															AND CO.[OptionsID] 		= PDCC.[OptionsID]
WHERE	DOP.[mapJobsID] = @intJobsID
AND		DOP.[DependentsID] IS NOT NULL
AND		DOP.[ActionFlag] = 'CO'
AND		CP.[EmployerKey] = '1'													-- 1 	== Medical UHC
AND		CO.[OptOutFlag] = 0


-- Dependent Death
UPDATE	DOP
SET		[MedCar] = CO.[EmployerKey],                                            -- [MedCar]
		[MedOpt] = CO.[EmployerKey],                                            -- [MedOpt]
		[MedFamStat] = PC.[eeCoverageLevelsID],                                 -- [MedFamStat]
		[TableRecordIDMedicalUHC] = PDCC.[TableRecordID],                       -- [TableRecordIDMedicalUHC]
		[ProductBAFFCode1] = CP.[EmployerKey],                                  -- [ProductBAFFCode1]
		[OptionBAFFCode1] = CO.[EmployerKey],                                   -- [OptionBAFFCode1]
		[CoverageLevelBAFFCode1] = PC.[eeCoverageLevelsID],                     -- [CoverageLevelBAFFCode1]
		[CampusProductsID1] = PC.[ProductsID],                                  -- [CampusProductsID1]
		[CampusOptionsID1] = PC.[OptionsID],                                    -- [CampusOptionsID1]
		[CampuseeCoverageLevelsID1] = PC.[eeCoverageLevelsID],                  -- [CoverageLevelBAFFCode1]
		[CoverageEndDate1] = PDCC.[CoverageEndDate]                            	-- [CoverageEndDate1]
FROM 	DataOutFBOHolmanC07CeridianCOBRAParticipant AS DOP 
		INNER JOIN PersonDependentCobraCoverage45 	AS PDCC	ON 	PDCC.[PersonsID] 		= DOP.[PersonsID]
		INNER JOIN PersonCoverage50 				AS PC	ON 	PC.[PersonsID] 			= DOP.[PersonsID]
															AND	PC.[PersonsID] 			= PDCC.[PersonsID]
															AND PC.[ProductsID] 		= PDCC.[ProductsID]
		INNER JOIN camProducts 						AS CP 	ON 	CP.[ProductsID] 		= PDCC.[ProductsID]
		INNER JOIN camOptions 						AS CO	ON 	CO.[ProductsID] 		= PDCC.[ProductsID]
															AND CO.[OptionsID] 			= PDCC.[OptionsID]
		INNER JOIN DependentCoverage50 				AS DC 	ON 	DC.[DependentsID] 		= DOP.[DependentsID]
															AND DC.[PersonsCoverageID] 	= PC.[PersonsCoverageID]
															AND	DC.[eeEventID] 			= PDCC.[eeEventsID]	--CCR Added More Join to force strict on same event
															AND	DC.[EventDate] 			= PDCC.[EventDate]
WHERE	DOP.[mapJobsID] = @intJobsID
AND		DOP.[DependentsID] IS NOT NULL
AND		DOP.[AdditionalInformation] = '37'										-- 37	==	Death
AND		DOP.[ActionFlag] = 'CO'
AND		CP.[EmployerKey] = '1'													-- 1 	== 	Medical UHC
AND		CO.[OptOutFlag] = 0


/************************************************************
		Update data for Medical Aetna - COBRA
************************************************************/
UPDATE	DOP
SET		[MedCar] = CO.[EmployerKey],                                            -- [MedCar]
		[MedOpt] = CO.[EmployerKey],                                            -- [MedOpt]
		[MedFamStat] = PC.[eeCoverageLevelsID],                                 -- [MedFamStat]
		[OthCar] = CO.[EmployerKey],                                            -- [OthCar]
		[OthOpt] = CO.[EmployerKey],                                            -- [OthOpt]
		[OthFamStat] = PC.[eeCoverageLevelsID],                                 -- [OthFamStat]
		[TableRecordIDAetna] = PDCC.[TableRecordID],                     		-- [TableRecordIDOthicalUHC]
		[ProductBAFFCode4] = CP.[EmployerKey],                                  -- [ProductBAFFCode4]
		[OptionBAFFCode4] = CO.[EmployerKey],                                   -- [OptionBAFFCode4]
		[CoverageLevelBAFFCode4] = PC.[eeCoverageLevelsID],                     -- [CoverageLevelBAFFCode4]
		[CampusProductsID4] = PC.[ProductsID],                                  -- [CampusProductsID4]
		[CampusOptionsID4] = PC.[OptionsID],                                    -- [CampusOptionsID4]
		[CampuseeCoverageLevelsID4] = PC.[eeCoverageLevelsID],                  -- [CoverageLevelBAFFCode4]
		[CoverageEndDate4] = PDCC.[CoverageEndDate]                            	-- [CoverageEndDate4]
FROM 	DataOutFBOHolmanC07CeridianCOBRAParticipant AS DOP 
		INNER JOIN PersonDependentCobraCoverage45 	AS PDCC	ON 	PDCC.[PersonsID] 	= DOP.[PersonsID]
		INNER JOIN PersonCoverage50 				AS PC	ON 	PC.[PersonsID] 		= DOP.[PersonsID]
															AND	PC.[PersonsID] 		= PDCC.[PersonsID]
															AND PC.[ProductsID] 	= PDCC.[ProductsID]
															AND PC.[OptionsID] 		= PDCC.[OptionsID]
		INNER JOIN camProducts 						AS CP 	ON 	CP.[ProductsID] 	= PDCC.[ProductsID]
		INNER JOIN camOptions 						AS CO	ON 	CO.[ProductsID] 	= PDCC.[ProductsID]
															AND CO.[OptionsID] 		= PDCC.[OptionsID]
WHERE	DOP.[mapJobsID] = @intJobsID
AND		DOP.[DependentsID] IS NULL
AND		DOP.[ActionFlag] = 'CO'
AND		CP.[EmployerKey] = '4'													-- 4 	== Medical Aetna
AND		CO.[OptOutFlag] = 0


UPDATE	DOP
SET		[MedCar] = CO.[EmployerKey],                                            -- [MedCar]
		[MedOpt] = CO.[EmployerKey],                                            -- [MedOpt]
		[MedFamStat] = PC.[eeCoverageLevelsID],                                 -- [MedFamStat]
		[OthCar] = CO.[EmployerKey],                                            -- [OthCar]
		[OthOpt] = CO.[EmployerKey],                                            -- [OthOpt]
		[OthFamStat] = PC.[eeCoverageLevelsID],                                 -- [OthFamStat]
		[TableRecordIDAetna] = PDCC.[TableRecordID],                     -- [TableRecordIDOthicalUHC]
		[ProductBAFFCode4] = CP.[EmployerKey],                                  -- [ProductBAFFCode4]
		[OptionBAFFCode4] = CO.[EmployerKey],                                   -- [OptionBAFFCode4]
		[CoverageLevelBAFFCode4] = PC.[eeCoverageLevelsID],                     -- [CoverageLevelBAFFCode4]
		[CampusProductsID4] = PC.[ProductsID],                                  -- [CampusProductsID4]
		[CampusOptionsID4] = PC.[OptionsID],                                    -- [CampusOptionsID4]
		[CampuseeCoverageLevelsID4] = PC.[eeCoverageLevelsID],                  -- [CoverageLevelBAFFCode4]
		[CoverageEndDate4] = PDCC.[CoverageEndDate]                            	-- [CoverageEndDate4]
FROM 	DataOutFBOHolmanC07CeridianCOBRAParticipant AS DOP 
		INNER JOIN PersonDependentCobraCoverage45 	AS PDCC	ON 	PDCC.[PersonsID] 	= DOP.[PersonsID]
															AND PDCC.[DependentsID] = DOP.[DependentsID]
		INNER JOIN PersonCoverage50 				AS PC	ON 	PC.[PersonsID] 		= DOP.[PersonsID]
															AND	PC.[PersonsID] 		= PDCC.[PersonsID]
															AND PC.[ProductsID] 	= PDCC.[ProductsID]
															-- AND PC.[OptionsID] 		= PDCC.[OptionsID]
		INNER JOIN camProducts 						AS CP 	ON 	CP.[ProductsID] 	= PDCC.[ProductsID]
		INNER JOIN camOptions 						AS CO	ON 	CO.[ProductsID] 	= PDCC.[ProductsID]
															AND CO.[OptionsID] 		= PDCC.[OptionsID]
WHERE	DOP.[mapJobsID] = @intJobsID
AND		DOP.[DependentsID] IS NOT NULL
AND		DOP.[ActionFlag] = 'CO'
AND		CP.[EmployerKey] = '4'													-- 4 	== Medical Aetna
AND		CO.[OptOutFlag] = 0


-- Dependent Death
UPDATE	DOP
SET		[MedCar] = CO.[EmployerKey],                                            -- [MedCar]
		[MedOpt] = CO.[EmployerKey],                                            -- [MedOpt]
		[MedFamStat] = PC.[eeCoverageLevelsID],                                 -- [MedFamStat]
		[OthCar] = CO.[EmployerKey],                                            -- [OthCar]
		[OthOpt] = CO.[EmployerKey],                                            -- [OthOpt]
		[OthFamStat] = PC.[eeCoverageLevelsID],                                 -- [OthFamStat]
		[TableRecordIDAetna] = PDCC.[TableRecordID],                     		-- [TableRecordIDOthicalUHC]
		[ProductBAFFCode4] = CP.[EmployerKey],                                  -- [ProductBAFFCode4]
		[OptionBAFFCode4] = CO.[EmployerKey],                                   -- [OptionBAFFCode4]
		[CoverageLevelBAFFCode4] = PC.[eeCoverageLevelsID],                     -- [CoverageLevelBAFFCode4]
		[CampusProductsID4] = PC.[ProductsID],                                  -- [CampusProductsID4]
		[CampusOptionsID4] = PC.[OptionsID],                                    -- [CampusOptionsID4]
		[CampuseeCoverageLevelsID4] = PC.[eeCoverageLevelsID],                  -- [CoverageLevelBAFFCode4]
		[CoverageEndDate4] = PDCC.[CoverageEndDate]                            	-- [CoverageEndDate4]
FROM 	DataOutFBOHolmanC07CeridianCOBRAParticipant AS DOP 
		INNER JOIN PersonDependentCobraCoverage45 	AS PDCC	ON 	PDCC.[PersonsID] 		= DOP.[PersonsID]
		INNER JOIN PersonCoverage50 				AS PC	ON 	PC.[PersonsID] 			= DOP.[PersonsID]
															AND	PC.[PersonsID] 			= PDCC.[PersonsID]
															AND PC.[ProductsID] 		= PDCC.[ProductsID]
		INNER JOIN camProducts 						AS CP 	ON 	CP.[ProductsID] 		= PDCC.[ProductsID]
		INNER JOIN camOptions 						AS CO	ON 	CO.[ProductsID] 		= PDCC.[ProductsID]
															AND CO.[OptionsID] 			= PDCC.[OptionsID]
		INNER JOIN DependentCoverage50 				AS DC 	ON 	DC.[DependentsID] 		= DOP.[DependentsID]
															AND DC.[PersonsCoverageID] 	= PC.[PersonsCoverageID]
															AND	DC.[eeEventID] 			= PDCC.[eeEventsID]	--CCR Added More Join to force strict on same event
															AND	DC.[EventDate] 			= PDCC.[EventDate]
WHERE	DOP.[mapJobsID] = @intJobsID
AND		DOP.[DependentsID] IS NOT NULL
AND		DOP.[AdditionalInformation] = '37'										-- 37	==	Death
AND		DOP.[ActionFlag] = 'CO'
AND		CP.[EmployerKey] = '4'													-- 4 	== 	Medical Aetna
AND		CO.[OptOutFlag] = 0


/************************************************************
		Update data for Dental - COBRA
************************************************************/
UPDATE	DOP
SET		[DentCar] = CO.[EmployerKey],                                         -- [DentCar]
		[DentOpt] = CO.[EmployerKey],                                         -- [DentOpt]
		[DentFamStat] = PC.[eeCoverageLevelsID],                              -- [DentFamStat]
		[TableRecordIDDental] = PDCC.[TableRecordID],                    		-- [TableRecordIDDental]
		[ProductBAFFCode2] = CP.[EmployerKey],                                  -- [ProductBAFFCode2]
		[OptionBAFFCode2] = CO.[EmployerKey],                                   -- [OptionBAFFCode2]
		[CoverageLevelBAFFCode2] = PC.[eeCoverageLevelsID],                     -- [CoverageLevelBAFFCode2]
		[CampusProductsID2] = PC.[ProductsID],                                  -- [CampusProductsID2]
		[CampusOptionsID2] = PC.[OptionsID],                                    -- [CampusOptionsID2]
		[CampuseeCoverageLevelsID2] = PC.[eeCoverageLevelsID],                  -- [CoverageLevelBAFFCode2]
		[CoverageEndDate2] = PDCC.[CoverageEndDate]                            	-- [CoverageEndDate2]
FROM 	DataOutFBOHolmanC07CeridianCOBRAParticipant AS DOP 
		INNER JOIN PersonDependentCobraCoverage45 	AS PDCC	ON 	PDCC.[PersonsID] 	= DOP.[PersonsID]
		INNER JOIN PersonCoverage50 				AS PC	ON 	PC.[PersonsID] 		= DOP.[PersonsID]
															AND	PC.[PersonsID] 		= PDCC.[PersonsID]
															AND PC.[ProductsID] 	= PDCC.[ProductsID]
															AND PC.[OptionsID] 		= PDCC.[OptionsID]
		INNER JOIN camProducts 						AS CP 	ON 	CP.[ProductsID] 	= PDCC.[ProductsID]
		INNER JOIN camOptions 						AS CO	ON 	CO.[ProductsID] 	= PDCC.[ProductsID]
															AND CO.[OptionsID] 		= PDCC.[OptionsID]
WHERE	DOP.[mapJobsID] = @intJobsID
AND		DOP.[DependentsID] IS NULL
AND		DOP.[ActionFlag] = 'CO'
AND		CP.[EmployerKey] = '2'													-- 2 	== Dental
AND		CO.[OptOutFlag] = 0


UPDATE	DOP
SET		[DentCar] = CO.[EmployerKey],                                         -- [DentCar]
		[DentOpt] = CO.[EmployerKey],                                         -- [DentOpt]
		[DentFamStat] = PC.[eeCoverageLevelsID],                              -- [DentFamStat]
		[TableRecordIDDental] = PDCC.[TableRecordID],                    		-- [TableRecordIDDental]
		[ProductBAFFCode2] = CP.[EmployerKey],                                  -- [ProductBAFFCode2]
		[OptionBAFFCode2] = CO.[EmployerKey],                                   -- [OptionBAFFCode2]
		[CoverageLevelBAFFCode2] = PC.[eeCoverageLevelsID],                     -- [CoverageLevelBAFFCode2]
		[CampusProductsID2] = PC.[ProductsID],                                  -- [CampusProductsID2]
		[CampusOptionsID2] = PC.[OptionsID],                                    -- [CampusOptionsID2]
		[CampuseeCoverageLevelsID2] = PC.[eeCoverageLevelsID],                  -- [CoverageLevelBAFFCode2]
		[CoverageEndDate2] = PDCC.[CoverageEndDate]                            	-- [CoverageEndDate2]
FROM 	DataOutFBOHolmanC07CeridianCOBRAParticipant AS DOP 
		INNER JOIN PersonDependentCobraCoverage45 	AS PDCC	ON 	PDCC.[PersonsID] 	= DOP.[PersonsID]
															AND PDCC.[DependentsID] = DOP.[DependentsID]
		INNER JOIN PersonCoverage50 				AS PC	ON 	PC.[PersonsID] 		= DOP.[PersonsID]
															AND	PC.[PersonsID] 		= PDCC.[PersonsID]
															AND PC.[ProductsID] 	= PDCC.[ProductsID]
															-- AND PC.[OptionsID] 		= PDCC.[OptionsID]
		INNER JOIN camProducts 						AS CP 	ON 	CP.[ProductsID] 	= PDCC.[ProductsID]
		INNER JOIN camOptions 						AS CO	ON 	CO.[ProductsID] 	= PDCC.[ProductsID]
															AND CO.[OptionsID] 		= PDCC.[OptionsID]
WHERE	DOP.[mapJobsID] = @intJobsID
AND		DOP.[DependentsID] IS NOT NULL
AND		DOP.[ActionFlag] = 'CO'
AND		CP.[EmployerKey] = '2'													-- 2 	== Dental
AND		CO.[OptOutFlag] = 0


-- Dependent Death
UPDATE	DOP
SET		[DentCar] = CO.[EmployerKey],                                         -- [DentCar]
		[DentOpt] = CO.[EmployerKey],                                         -- [DentOpt]
		[DentFamStat] = PC.[eeCoverageLevelsID],                              -- [DentFamStat]
		[TableRecordIDDental] = PDCC.[TableRecordID],                    		-- [TableRecordIDDental]
		[ProductBAFFCode2] = CP.[EmployerKey],                                  -- [ProductBAFFCode2]
		[OptionBAFFCode2] = CO.[EmployerKey],                                   -- [OptionBAFFCode2]
		[CoverageLevelBAFFCode2] = PC.[eeCoverageLevelsID],                     -- [CoverageLevelBAFFCode2]
		[CampusProductsID2] = PC.[ProductsID],                                  -- [CampusProductsID2]
		[CampusOptionsID2] = PC.[OptionsID],                                    -- [CampusOptionsID2]
		[CampuseeCoverageLevelsID2] = PC.[eeCoverageLevelsID],                  -- [CoverageLevelBAFFCode2]
		[CoverageEndDate2] = PDCC.[CoverageEndDate]                            	-- [CoverageEndDate2]
FROM 	DataOutFBOHolmanC07CeridianCOBRAParticipant AS DOP 
		INNER JOIN PersonDependentCobraCoverage45 	AS PDCC	ON 	PDCC.[PersonsID] 		= DOP.[PersonsID]
		INNER JOIN PersonCoverage50 				AS PC	ON 	PC.[PersonsID] 			= DOP.[PersonsID]
															AND	PC.[PersonsID] 			= PDCC.[PersonsID]
															AND PC.[ProductsID] 		= PDCC.[ProductsID]
		INNER JOIN camProducts 						AS CP 	ON 	CP.[ProductsID] 		= PDCC.[ProductsID]
		INNER JOIN camOptions 						AS CO	ON 	CO.[ProductsID] 		= PDCC.[ProductsID]
															AND CO.[OptionsID] 			= PDCC.[OptionsID]
		INNER JOIN DependentCoverage50 				AS DC 	ON 	DC.[DependentsID] 		= DOP.[DependentsID]
															AND DC.[PersonsCoverageID] 	= PC.[PersonsCoverageID]
															AND	DC.[eeEventID] 			= PDCC.[eeEventsID]	--CCR Added More Join to force strict on same event
															AND	DC.[EventDate] 			= PDCC.[EventDate]
WHERE	DOP.[mapJobsID] = @intJobsID
AND		DOP.[DependentsID] IS NOT NULL
AND		DOP.[AdditionalInformation] = '37'										-- 37	==	Death
AND		DOP.[ActionFlag] = 'CO'
AND		CP.[EmployerKey] = '2'													-- 2 	== 	Dental
AND		CO.[OptOutFlag] = 0


/************************************************************
		Update data for Dental - COBRA
		Product 73 - Union
************************************************************/
UPDATE	DOP
SET		[DentCar] = CO.[EmployerKey],                                         -- [DentCar]
		[DentOpt] = CO.[EmployerKey],                                         -- [DentOpt]
		[DentFamStat] = PC.[eeCoverageLevelsID],                              -- [DentFamStat]
		[TableRecordIDDental] = PDCC.[TableRecordID],                    		-- [TableRecordIDDental]
		[ProductBAFFCode2] = CP.[EmployerKey],                                  -- [ProductBAFFCode2]
		[OptionBAFFCode2] = CO.[EmployerKey],                                   -- [OptionBAFFCode2]
		[CoverageLevelBAFFCode2] = PC.[eeCoverageLevelsID],                     -- [CoverageLevelBAFFCode2]
		[CampusProductsID2] = PC.[ProductsID],                                  -- [CampusProductsID2]
		[CampusOptionsID2] = PC.[OptionsID],                                    -- [CampusOptionsID2]
		[CampuseeCoverageLevelsID2] = PC.[eeCoverageLevelsID],                  -- [CoverageLevelBAFFCode2]
		[CoverageEndDate2] = PDCC.[CoverageEndDate]                            	-- [CoverageEndDate2]
FROM 	DataOutFBOHolmanC07CeridianCOBRAParticipant AS DOP 
		INNER JOIN PersonDependentCobraCoverage45 	AS PDCC	ON 	PDCC.[PersonsID] 	= DOP.[PersonsID]
		INNER JOIN PersonCoverage50 				AS PC	ON 	PC.[PersonsID] 		= DOP.[PersonsID]
															AND	PC.[PersonsID] 		= PDCC.[PersonsID]
															AND PC.[ProductsID] 	= PDCC.[ProductsID]
															AND PC.[OptionsID] 		= PDCC.[OptionsID]
		INNER JOIN camProducts 						AS CP 	ON 	CP.[ProductsID] 	= PDCC.[ProductsID]
		INNER JOIN camOptions 						AS CO	ON 	CO.[ProductsID] 	= PDCC.[ProductsID]
															AND CO.[OptionsID] 		= PDCC.[OptionsID]
WHERE	DOP.[mapJobsID] = @intJobsID
AND		DOP.[DependentsID] IS NULL
AND		DOP.[ActionFlag] = 'CO'
AND		CP.[EmployerKey] = '73'													-- 73 	== Dental Union
AND		CO.[OptOutFlag] = 0


UPDATE	DOP
SET		[DentCar] = CO.[EmployerKey],                                         -- [DentCar]
		[DentOpt] = CO.[EmployerKey],                                         -- [DentOpt]
		[DentFamStat] = PC.[eeCoverageLevelsID],                              -- [DentFamStat]
		[TableRecordIDDental] = PDCC.[TableRecordID],                    		-- [TableRecordIDDental]
		[ProductBAFFCode2] = CP.[EmployerKey],                                  -- [ProductBAFFCode2]
		[OptionBAFFCode2] = CO.[EmployerKey],                                   -- [OptionBAFFCode2]
		[CoverageLevelBAFFCode2] = PC.[eeCoverageLevelsID],                     -- [CoverageLevelBAFFCode2]
		[CampusProductsID2] = PC.[ProductsID],                                  -- [CampusProductsID2]
		[CampusOptionsID2] = PC.[OptionsID],                                    -- [CampusOptionsID2]
		[CampuseeCoverageLevelsID2] = PC.[eeCoverageLevelsID],                  -- [CoverageLevelBAFFCode2]
		[CoverageEndDate2] = PDCC.[CoverageEndDate]                            	-- [CoverageEndDate2]
FROM 	DataOutFBOHolmanC07CeridianCOBRAParticipant AS DOP 
		INNER JOIN PersonDependentCobraCoverage45 	AS PDCC	ON 	PDCC.[PersonsID] 	= DOP.[PersonsID]
															AND PDCC.[DependentsID] = DOP.[DependentsID]
		INNER JOIN PersonCoverage50 				AS PC	ON 	PC.[PersonsID] 		= DOP.[PersonsID]
															AND	PC.[PersonsID] 		= PDCC.[PersonsID]
															AND PC.[ProductsID] 	= PDCC.[ProductsID]
															-- AND PC.[OptionsID] 		= PDCC.[OptionsID]
		INNER JOIN camProducts 						AS CP 	ON 	CP.[ProductsID] 	= PDCC.[ProductsID]
		INNER JOIN camOptions 						AS CO	ON 	CO.[ProductsID] 	= PDCC.[ProductsID]
															AND CO.[OptionsID] 		= PDCC.[OptionsID]
WHERE	DOP.[mapJobsID] = @intJobsID
AND		DOP.[DependentsID] IS NOT NULL
AND		DOP.[ActionFlag] = 'CO'
AND		CP.[EmployerKey] = '73'													-- 73 	== Dental Union
AND		CO.[OptOutFlag] = 0


-- Dependent Death
UPDATE	DOP
SET		[DentCar] = CO.[EmployerKey],                                         -- [DentCar]
		[DentOpt] = CO.[EmployerKey],                                         -- [DentOpt]
		[DentFamStat] = PC.[eeCoverageLevelsID],                              -- [DentFamStat]
		[TableRecordIDDental] = PDCC.[TableRecordID],                    		-- [TableRecordIDDental]
		[ProductBAFFCode2] = CP.[EmployerKey],                                  -- [ProductBAFFCode2]
		[OptionBAFFCode2] = CO.[EmployerKey],                                   -- [OptionBAFFCode2]
		[CoverageLevelBAFFCode2] = PC.[eeCoverageLevelsID],                     -- [CoverageLevelBAFFCode2]
		[CampusProductsID2] = PC.[ProductsID],                                  -- [CampusProductsID2]
		[CampusOptionsID2] = PC.[OptionsID],                                    -- [CampusOptionsID2]
		[CampuseeCoverageLevelsID2] = PC.[eeCoverageLevelsID],                  -- [CoverageLevelBAFFCode2]
		[CoverageEndDate2] = PDCC.[CoverageEndDate]                            	-- [CoverageEndDate2]
FROM 	DataOutFBOHolmanC07CeridianCOBRAParticipant AS DOP 
		INNER JOIN PersonDependentCobraCoverage45 	AS PDCC	ON 	PDCC.[PersonsID] 		= DOP.[PersonsID]
		INNER JOIN PersonCoverage50 				AS PC	ON 	PC.[PersonsID] 			= DOP.[PersonsID]
															AND	PC.[PersonsID] 			= PDCC.[PersonsID]
															AND PC.[ProductsID] 		= PDCC.[ProductsID]
		INNER JOIN camProducts 						AS CP 	ON 	CP.[ProductsID] 		= PDCC.[ProductsID]
		INNER JOIN camOptions 						AS CO	ON 	CO.[ProductsID] 		= PDCC.[ProductsID]
															AND CO.[OptionsID] 			= PDCC.[OptionsID]
		INNER JOIN DependentCoverage50 				AS DC 	ON 	DC.[DependentsID] 		= DOP.[DependentsID]
															AND DC.[PersonsCoverageID] 	= PC.[PersonsCoverageID]
															AND	DC.[eeEventID] 			= PDCC.[eeEventsID]	--CCR Added More Join to force strict on same event
															AND	DC.[EventDate] 			= PDCC.[EventDate]
WHERE	DOP.[mapJobsID] = @intJobsID
AND		DOP.[DependentsID] IS NOT NULL
AND		DOP.[AdditionalInformation] = '37'										-- 37	==	Death
AND		DOP.[ActionFlag] = 'CO'
AND		CP.[EmployerKey] = '73'													-- 73 	== Dental Union
AND		CO.[OptOutFlag] = 0


/************************************************************
		Update data for FSA - COBRA
************************************************************/
UPDATE	DOP
SET		[FSAAmount] = PC.[MonthlyCostPre],                       					-- [FSAAmount]
		[TableRecordIDFSA] = PDCC.[TableRecordID],                       		-- [TableRecordIDFSA]
		[ProductBAFFCode19] = CP.[EmployerKey],                                 -- [ProductBAFFCode19]
		[OptionBAFFCode19] = CO.[EmployerKey],                                  -- [OptionBAFFCode19]
		[CoverageLevelBAFFCode19] = PC.[eeCoverageLevelsID],                    -- [CoverageLevelBAFFCode19]
		[CampusProductsID19] = PC.[ProductsID],                                 -- [CampusProductsID19]
		[CampusOptionsID19] = PC.[OptionsID],                                   -- [CampusOptionsID19]
		[CampuseeCoverageLevelsID19] = PC.[eeCoverageLevelsID],                 -- [CoverageLevelBAFFCode19]
		[CoverageEndDate19] = PDCC.[CoverageEndDate]                            -- [CoverageEndDate19]
FROM 	DataOutFBOHolmanC07CeridianCOBRAParticipant AS DOP 
		INNER JOIN PersonDependentCobraCoverage45 	AS PDCC	ON 	PDCC.[PersonsID] 	= DOP.[PersonsID]
		INNER JOIN PersonCoverage50 				AS PC	ON 	PC.[PersonsID] 		= DOP.[PersonsID]
															AND	PC.[PersonsID] 		= PDCC.[PersonsID]
															AND PC.[ProductsID] 	= PDCC.[ProductsID]
															AND PC.[OptionsID] 		= PDCC.[OptionsID]
		INNER JOIN camProducts 						AS CP 	ON 	CP.[ProductsID] 	= PDCC.[ProductsID]
		INNER JOIN camOptions 						AS CO	ON 	CO.[ProductsID] 	= PDCC.[ProductsID]
															AND CO.[OptionsID] 		= PDCC.[OptionsID]
WHERE	DOP.[mapJobsID] = @intJobsID
AND		DOP.[DependentsID] IS NULL
AND		DOP.[ActionFlag] = 'CO'
AND		CP.[EmployerKey] = '19'													-- 19 	== FSA
AND		CO.[OptOutFlag] = 0


UPDATE	DOP
SET		[FSAAmount] = PC.[MonthlyCostPre],                       					-- [FSAAmount]
		[TableRecordIDFSA] = PDCC.[TableRecordID],                       		-- [TableRecordIDFSA]
		[ProductBAFFCode19] = CP.[EmployerKey],                                 -- [ProductBAFFCode19]
		[OptionBAFFCode19] = CO.[EmployerKey],                                  -- [OptionBAFFCode19]
		[CoverageLevelBAFFCode19] = PC.[eeCoverageLevelsID],                    -- [CoverageLevelBAFFCode19]
		[CampusProductsID19] = PC.[ProductsID],                                 -- [CampusProductsID19]
		[CampusOptionsID19] = PC.[OptionsID],                                   -- [CampusOptionsID19]
		[CampuseeCoverageLevelsID19] = PC.[eeCoverageLevelsID],                 -- [CoverageLevelBAFFCode19]
		[CoverageEndDate19] = PDCC.[CoverageEndDate]                            -- [CoverageEndDate19]
FROM 	DataOutFBOHolmanC07CeridianCOBRAParticipant AS DOP 
		INNER JOIN PersonDependentCobraCoverage45 	AS PDCC	ON 	PDCC.[PersonsID] 	= DOP.[PersonsID]
															AND PDCC.[DependentsID] = DOP.[DependentsID]
		INNER JOIN PersonCoverage50 				AS PC	ON 	PC.[PersonsID] 		= DOP.[PersonsID]
															AND	PC.[PersonsID] 		= PDCC.[PersonsID]
															AND PC.[ProductsID] 	= PDCC.[ProductsID]
															-- AND PC.[OptionsID] 		= PDCC.[OptionsID]
		INNER JOIN camProducts 						AS CP 	ON 	CP.[ProductsID] 	= PDCC.[ProductsID]
		INNER JOIN camOptions 						AS CO	ON 	CO.[ProductsID] 	= PDCC.[ProductsID]
															AND CO.[OptionsID] 		= PDCC.[OptionsID]
WHERE	DOP.[mapJobsID] = @intJobsID
AND		DOP.[DependentsID] IS NOT NULL
AND		DOP.[ActionFlag] = 'CO'
AND		CP.[EmployerKey] = '19'													-- 19	== FSA
AND		CO.[OptOutFlag] = 0


-- Dependent Death
UPDATE	DOP
SET		[FSAAmount] = PC.[MonthlyCostPre],                       					-- [FSAAmount]
		[TableRecordIDFSA] = PDCC.[TableRecordID],       		-- [TableRecordIDFSA]
		[ProductBAFFCode19] = CP.[EmployerKey],                                 -- [ProductBAFFCode19]
		[OptionBAFFCode19] = CO.[EmployerKey],                                  -- [OptionBAFFCode19]
		[CoverageLevelBAFFCode19] = PC.[eeCoverageLevelsID],                    -- [CoverageLevelBAFFCode19]
		[CampusProductsID19] = PC.[ProductsID],                                 -- [CampusProductsID19]
		[CampusOptionsID19] = PC.[OptionsID],                                   -- [CampusOptionsID19]
		[CampuseeCoverageLevelsID19] = PC.[eeCoverageLevelsID],                 -- [CoverageLevelBAFFCode19]
		[CoverageEndDate19] = PDCC.[CoverageEndDate]                            -- [CoverageEndDate19]
FROM 	DataOutFBOHolmanC07CeridianCOBRAParticipant AS DOP 
		INNER JOIN PersonDependentCobraCoverage45 	AS PDCC	ON 	PDCC.[PersonsID] 		= DOP.[PersonsID]
		INNER JOIN PersonCoverage50 				AS PC	ON 	PC.[PersonsID] 			= DOP.[PersonsID]
															AND	PC.[PersonsID] 			= PDCC.[PersonsID]
															AND PC.[ProductsID] 		= PDCC.[ProductsID]
		INNER JOIN camProducts 						AS CP 	ON 	CP.[ProductsID] 		= PDCC.[ProductsID]
		INNER JOIN camOptions 						AS CO	ON 	CO.[ProductsID] 		= PDCC.[ProductsID]
															AND CO.[OptionsID] 			= PDCC.[OptionsID]
		INNER JOIN DependentCoverage50 				AS DC 	ON 	DC.[DependentsID] 		= DOP.[DependentsID]
															AND DC.[PersonsCoverageID] 	= PC.[PersonsCoverageID]
															AND	DC.[eeEventID] 			= PDCC.[eeEventsID]	--CCR Added More Join to force strict on same event
															AND	DC.[EventDate] 			= PDCC.[EventDate]
WHERE	DOP.[mapJobsID] = @intJobsID
AND		DOP.[DependentsID] IS NOT NULL
AND		DOP.[AdditionalInformation] = '37'										-- 37	==	Death
AND		DOP.[ActionFlag] = 'CO'
AND		CP.[EmployerKey] = '19'													-- 19 	== 	FSA
AND		CO.[OptOutFlag] = 0


/************************************************************
		Update data for Medical UHC - New Hires
************************************************************/
UPDATE	DOP
SET		[MedCar] = CO.[EmployerKey],                                            -- [MedCar]
		[MedOpt] = CO.[EmployerKey],                                            -- [MedOpt]
		[MedFamStat] = PC.[eeCoverageLevelsID],                                 -- [MedFamStat]
		[ProductBAFFCode1] = CP.[EmployerKey],                                  -- [ProductBAFFCode1]
		[OptionBAFFCode1] = CO.[EmployerKey],                                   -- [OptionBAFFCode1]
		[CoverageLevelBAFFCode1] = PC.[eeCoverageLevelsID],                     -- [CoverageLevelBAFFCode1]
		[CampusProductsID1] = PC.[ProductsID],                                  -- [CampusProductsID1]
		[CampusOptionsID1] = PC.[OptionsID],                                    -- [CampusOptionsID1]
		[CampuseeCoverageLevelsID1] = PC.[eeCoverageLevelsID],                  -- [CoverageLevelBAFFCode1]
		[CoverageEndDate1] = PC.[CoverageEndDate]                            	-- [CoverageEndDate1]
FROM 	DataOutFBOHolmanC07CeridianCOBRAParticipant AS DOP 
		INNER JOIN PersonCoverage50 				AS PC	ON 	PC.[PersonsID] 		= DOP.[PersonsID]
															AND PC.[ProductsID] 	= PC.[ProductsID]
															AND PC.[OptionsID] 		= PC.[OptionsID]
		INNER JOIN camProducts 						AS CP 	ON 	CP.[ProductsID] 	= PC.[ProductsID]
		INNER JOIN camOptions 						AS CO	ON 	CO.[ProductsID] 	= PC.[ProductsID]
															AND CO.[OptionsID] 		= PC.[OptionsID]
WHERE	DOP.[mapJobsID] = @intJobsID
AND		DOP.[DependentsID] IS NULL
AND		DOP.[ActionFlag] = 'NH'
AND		CP.[EmployerKey] = '1'													-- 1 	== Medical UHC
AND		CO.[OptOutFlag] = 0


/************************************************************
		Update data for Medical Aetna - New Hires
************************************************************/
UPDATE	DOP
SET		[MedCar] = CO.[EmployerKey],                                            -- [MedCar]
		[MedOpt] = CO.[EmployerKey],          -- [MedOpt]
		[MedFamStat] = PC.[eeCoverageLevelsID],                                 -- [MedFamStat]
		[OthCar] = CO.[EmployerKey],                                            -- [OthCar]
		[OthOpt] = CO.[EmployerKey],                                            -- [OthOpt]
		[OthFamStat] = PC.[eeCoverageLevelsID],                                 -- [OthFamStat]
		[ProductBAFFCode4] = CP.[EmployerKey],                                  -- [ProductBAFFCode4]
		[OptionBAFFCode4] = CO.[EmployerKey],                                   -- [OptionBAFFCode4]
		[CoverageLevelBAFFCode4] = PC.[eeCoverageLevelsID],                     -- [CoverageLevelBAFFCode4]
		[CampusProductsID4] = PC.[ProductsID],                                  -- [CampusProductsID4]
		[CampusOptionsID4] = PC.[OptionsID],                                    -- [CampusOptionsID4]
		[CampuseeCoverageLevelsID4] = PC.[eeCoverageLevelsID],                  -- [CoverageLevelBAFFCode4]
		[CoverageEndDate4] = PC.[CoverageEndDate]                            	-- [CoverageEndDate4]
FROM 	DataOutFBOHolmanC07CeridianCOBRAParticipant AS DOP 
		INNER JOIN PersonCoverage50 				AS PC	ON 	PC.[PersonsID] 		= DOP.[PersonsID]
															AND PC.[ProductsID] 	= PC.[ProductsID]
															AND PC.[OptionsID] 		= PC.[OptionsID]
		INNER JOIN camProducts 						AS CP 	ON 	CP.[ProductsID] 	= PC.[ProductsID]
		INNER JOIN camOptions 						AS CO	ON 	CO.[ProductsID] 	= PC.[ProductsID]
															AND CO.[OptionsID] 		= PC.[OptionsID]
WHERE	DOP.[mapJobsID] = @intJobsID
AND		DOP.[DependentsID] IS NULL
AND		DOP.[ActionFlag] = 'NH'
AND		CP.[EmployerKey] = '4'													-- 4 	== Medical Aetna
AND		CO.[OptOutFlag] = 0


/************************************************************
		Update data for Dental - New Hires
************************************************************/
UPDATE	DOP
SET		[DentCar] = CO.[EmployerKey],                                         	-- [DentCar]
		[DentOpt] = CO.[EmployerKey],                                         	-- [DentOpt]
		[DentFamStat] = PC.[eeCoverageLevelsID],                              	-- [DentFamStat]
		[ProductBAFFCode2] = CP.[EmployerKey],                                  -- [ProductBAFFCode2]
		[OptionBAFFCode2] = CO.[EmployerKey],                                   -- [OptionBAFFCode2]
		[CoverageLevelBAFFCode2] = PC.[eeCoverageLevelsID],                     -- [CoverageLevelBAFFCode2]
		[CampusProductsID2] = PC.[ProductsID],                                  -- [CampusProductsID2]
		[CampusOptionsID2] = PC.[OptionsID],                                    -- [CampusOptionsID2]
		[CampuseeCoverageLevelsID2] = PC.[eeCoverageLevelsID],                  -- [CoverageLevelBAFFCode2]
		[CoverageEndDate2] = PC.[CoverageEndDate]                            	-- [CoverageEndDate2]
FROM 	DataOutFBOHolmanC07CeridianCOBRAParticipant AS DOP 
		INNER JOIN PersonCoverage50 				AS PC	ON 	PC.[PersonsID] 		= DOP.[PersonsID]
															AND PC.[ProductsID] 	= PC.[ProductsID]
															AND PC.[OptionsID] 		= PC.[OptionsID]
		INNER JOIN camProducts 						AS CP 	ON 	CP.[ProductsID] 	= PC.[ProductsID]
		INNER JOIN camOptions 						AS CO	ON 	CO.[ProductsID] 	= PC.[ProductsID]
															AND CO.[OptionsID] 		= PC.[OptionsID]
WHERE	DOP.[mapJobsID] = @intJobsID
AND		DOP.[DependentsID] IS NULL
AND		DOP.[ActionFlag] = 'NH'
AND		CP.[EmployerKey] = '2'													-- 2 	== Dental
AND		CO.[OptOutFlag] = 0


/************************************************************
		Update data for Dental - New Hires
		Product 73 - Union
************************************************************/
UPDATE	DOP
SET		[DentCar] = CO.[EmployerKey],                                         	-- [DentCar]
		[DentOpt] = CO.[EmployerKey],                                         	-- [DentOpt]
		[DentFamStat] = PC.[eeCoverageLevelsID],                              	-- [DentFamStat]
		[ProductBAFFCode2] = CP.[EmployerKey],                                -- [ProductBAFFCode2]
		[OptionBAFFCode2] = CO.[EmployerKey],                                   -- [OptionBAFFCode2]
		[CoverageLevelBAFFCode2] = PC.[eeCoverageLevelsID],                     -- [CoverageLevelBAFFCode2]
		[CampusProductsID2] = PC.[ProductsID],                                  -- [CampusProductsID2]
		[CampusOptionsID2] = PC.[OptionsID],                                    -- [CampusOptionsID2]
		[CampuseeCoverageLevelsID2] = PC.[eeCoverageLevelsID],                  -- [CoverageLevelBAFFCode2]
		[CoverageEndDate2] = PC.[CoverageEndDate]                            	-- [CoverageEndDate2]
FROM 	DataOutFBOHolmanC07CeridianCOBRAParticipant AS DOP 
		INNER JOIN PersonCoverage50 				AS PC	ON 	PC.[PersonsID] 		= DOP.[PersonsID]
															AND PC.[ProductsID] 	= PC.[ProductsID]
															AND PC.[OptionsID] 		= PC.[OptionsID]
		INNER JOIN camProducts 						AS CP 	ON 	CP.[ProductsID] 	= PC.[ProductsID]
		INNER JOIN camOptions 						AS CO	ON 	CO.[ProductsID] 	= PC.[ProductsID]
															AND CO.[OptionsID] 		= PC.[OptionsID]
WHERE	DOP.[mapJobsID] = @intJobsID
AND		DOP.[DependentsID] IS NULL
AND		DOP.[ActionFlag] = 'NH'
AND		CP.[EmployerKey] = '73'													-- 73 	== Dental Union
AND		CO.[OptOutFlag] = 0


/************************************************************
		Update data for FSA - New Hires
************************************************************/
UPDATE	DOP
SET		[FSAAmount] = PC.[MonthlyCostPre],                      				-- [FSAAmount]
		[ProductBAFFCode19] = CP.[EmployerKey],                                 -- [ProductBAFFCode19]
		[OptionBAFFCode19] = CO.[EmployerKey],                                  -- [OptionBAFFCode19]
		[CoverageLevelBAFFCode19] = PC.[eeCoverageLevelsID],                    -- [CoverageLevelBAFFCode19]
		[CampusProductsID19] = PC.[ProductsID],                                 -- [CampusProductsID19]
		[CampusOptionsID19] = PC.[OptionsID],                                   -- [CampusOptionsID19]
		[CampuseeCoverageLevelsID19] = PC.[eeCoverageLevelsID],                 -- [CoverageLevelBAFFCode19]
		[CoverageEndDate19] = PC.[CoverageEndDate]                            	-- [CoverageEndDate19]
FROM 	DataOutFBOHolmanC07CeridianCOBRAParticipant AS DOP 
		INNER JOIN PersonCoverage50 				AS PC	ON 	PC.[PersonsID] 		= DOP.[PersonsID]
															AND PC.[ProductsID] 	= PC.[ProductsID]
															AND PC.[OptionsID] 		= PC.[OptionsID]
		INNER JOIN camProducts 						AS CP 	ON 	CP.[ProductsID] 	= PC.[ProductsID]
		INNER JOIN camOptions 						AS CO	ON 	CO.[ProductsID] 	= PC.[ProductsID]
															AND CO.[OptionsID] 		= PC.[OptionsID]
WHERE	DOP.[mapJobsID] = @intJobsID
AND		DOP.[DependentsID] IS NULL
AND		DOP.[ActionFlag] = 'NH'
AND		CP.[EmployerKey] = '19'													-- 19 	== FSA
AND		CO.[OptOutFlag] = 0


--Purge the data for the load
DELETE
FROM	DataOutFBOHolmanC07CeridianCOBRADependent
WHERE	mapJobsID = @intJobsID

IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 4
		GOTO 	ERRORHANDLER
	END


/************************************************************
		Insert the DEPENDENT Data into  -- DataOutFBOHolmanC07CeridianCOBRADependent --
************************************************************/
INSERT	INTO DataOutFBOHolmanC07CeridianCOBRADependent(
		[mapEmployersID],
		[mapJobsID],
		[mapFileLoadLogID],
		-- [RecordID],
		[PersonsID],
		[SubscriberMapperID],
		[IsSubscriber],
		[PersonsMapperID],
		[DependentsMapperID],
		[MapperID],
		[DependentsID],
		-- [RecType],
		[PartSSN],
		[SSN],
		[LName],
		[FName],
		[MI],
		[Street1],
		[Street2],
		[City],
		[ST],
		[Zip],
		[Relt],
		[Gender],
		-- [Reserved14],
		[DOB],
		[CountryCode],
		-- [Reserved17],
/*		[MedCov],
		[DentCov],
		-- [VisCov],
		-- [HrngCov],
		-- [PresCov],
		[OthCov],
		-- [Reserved24],
		-- [WaitBeginDt],
		-- [MedCovDt],
		-- [Reserved27],
		-- [Filler28],
		[TableRecordIDMedicalUHC],
		[TableRecordIDDental],
		[TableRecordIDAetna],
		[TableRecordIDFSA],
		-- [ProductBAFFCode],
		[ProductBAFFCode1],
		[ProductBAFFCode2],
		[ProductBAFFCode4],
		[ProductBAFFCode19],
		-- [OptionBAFFCode],
		[OptionBAFFCode1],
		[OptionBAFFCode2],
		[OptionBAFFCode4],
		[OptionBAFFCode19],
		-- [CoverageLevelBAFFCode],
		[CoverageLevelBAFFCode1],
		[CoverageLevelBAFFCode2],
		[CoverageLevelBAFFCode4],
		[CoverageLevelBAFFCode19],
*/		[AdditionalInformation],
/*		-- [CampusProductsID],
		[CampusProductsID1],
		[CampusProductsID2],
		[CampusProductsID4],
		[CampusProductsID19],
		-- [CampusOptionsID],
		[CampusOptionsID1],
		[CampusOptionsID2],
		[CampusOptionsID4],
		[CampusOptionsID19],
		-- [CampuseeCoverageLevelsID],
		[CampuseeCoverageLevelsID1],
		[CampuseeCoverageLevelsID2],
		[CampuseeCoverageLevelsID4],
		[CampuseeCoverageLevelsID19],
		[CoverageEndDate1],
		[CoverageEndDate2],
		[CoverageEndDate4],
		[CoverageEndDate19],
*/		[EventDate],
		-- [ProcessOrder],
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
				0,                                                 -- [IsSubscriber]
				P.[MapperID],                                              -- [PersonsMapperID]
				D.[MapperID],                                           -- [DependentsMapperID]
				D.[MapperID],                                                     -- [MapperID]
				D.[DependentsID],                                                 -- [DependentsID]
				-- P.[RecType],                                                      -- [RecType]
				P.[SSN],                                                      -- [PartSSN]
				D.[SSN],                                                          -- [SSN]
				D.[LastName],                                                        -- [LName]
				D.[FirstName],                                                        -- [FName]
				D.[MiddleName],                                                           -- [MI]
				D.[Address],                                                      -- [Street1]
				D.[Address2],                                                      -- [Street2]
				D.[City],                                                      -- [City]
				D.[State],                                                      -- [State]
				D.[Zip],                                                      -- [Zip]
				D.[eeDependentRelationID],                                                         -- [Relt]
				D.[eeGenderID],                                                       -- [Gender]
				-- P.[Reserved14],                                                   -- [Reserved14]
				D.[DateOfBirth],                                                          -- [DOB]
				D.[Country],                                                  -- [CountryCode]
				-- P.[Reserved17],                                                   -- [Reserved17]
/*				[MedCov] = 
					CASE
						WHEN CP.[EmployerKey] = '1' THEN 
							CASE
								WHEN PDCC.[CoverageEndDate] IS NULL OR 
										PDCC.[CoverageEndDate] > PDCC.[EventDate] THEN 'Y'
								ELSE 'N'
							END
						ELSE 'N'
					END,                                                       		-- [MedCov]
				[DentCov] = 
					CASE
						WHEN CP.[EmployerKey] = '2' THEN 
							CASE
								WHEN PDCC.[CoverageEndDate] IS NULL OR 
										PDCC.[CoverageEndDate] > PDCC.[EventDate] THEN 'Y'
								ELSE 'N'
							END
						ELSE 'N'
					END,                                                       		-- [DentCov]
				-- P.[VisCov],                                                       -- [VisCov]
				-- P.[HrngCov],                                                      -- [HrngCov]
				-- P.[PresCov],                                                      -- [PresCov]
				[OthCov] = 
					CASE
						WHEN CP.[EmployerKey] = '4' THEN 
							CASE
								WHEN PDCC.[CoverageEndDate] IS NULL OR 
										PDCC.[CoverageEndDate] > PDCC.[EventDate] THEN 'Y'
								ELSE 'N'
							END
						ELSE 'N'
					END,                                                       		-- [OthCov]
				-- P.[Reserved24],                                                   -- [Reserved24]
				-- P.[WaitBeginDt],                                                  -- [WaitBeginDt]
				-- DC.[EventDate],                                                     -- [MedCovDt]
				-- P.[Reserved27],                                                   -- [Reserved27]
				-- P.[Filler28],                                                     -- [Filler28]
				[TableRecordIDMedicalUHC] =
					CASE
						WHEN CP.[EmployerKey] = '1' THEN PDCC.[TableRecordID]
						ELSE NULL
					END,                                                       -- [TableRecordIDMedicalUHC]
				[TableRecordIDDental] =
					CASE
						WHEN CP.[EmployerKey] = '2' THEN PDCC.[TableRecordID]
						ELSE NULL
					END,                                                       -- [TableRecordIDDental]
				[TableRecordIDAetna] =
					CASE
						WHEN CP.[EmployerKey] = '4' THEN PDCC.[TableRecordID]
						ELSE NULL
					END,                                                       -- [TableRecordIDAetna]
				[TableRecordIDFSA] =
					CASE
						WHEN CP.[EmployerKey] = '19' THEN PDCC.[TableRecordID]
						ELSE NULL
					END,                                                       -- [TableRecordIDFSA]
				-- P.[ProductBAFFCode],                                              -- [ProductBAFFCode]
				[ProductBAFFCode1] =
					CASE
						WHEN CP.[EmployerKey] = '1' THEN CP.[EmployerKey]
						ELSE NULL
					END,                                                       -- [ProductBAFFCode1]
				[ProductBAFFCode2] =
					CASE
						WHEN CP.[EmployerKey] = '2' THEN CP.[EmployerKey]
						ELSE NULL
					END,                                                       -- [ProductBAFFCode2]
				[ProductBAFFCode4] =
					CASE
						WHEN CP.[EmployerKey] = '4' THEN CP.[EmployerKey]
						ELSE NULL
					END,                                                       -- [ProductBAFFCode4]
				[ProductBAFFCode19] =
					CASE
						WHEN CP.[EmployerKey] = '10' THEN CP.[EmployerKey]
						ELSE NULL
					END,                                                       -- [ProductBAFFCode19]
				-- P.[OptionBAFFCode],                                               -- [OptionBAFFCode]
				[OptionBAFFCode1] =
					CASE
						WHEN CP.[EmployerKey] = '1' THEN CO.[EmployerKey]
						ELSE NULL
					END,                                                       -- [OptionBAFFCode1]
				[OptionBAFFCode2] =
					CASE
						WHEN CP.[EmployerKey] = '2' THEN CO.[EmployerKey]
						ELSE NULL
					END,                                                       -- [OptionBAFFCode2]
				[OptionBAFFCode4] =
					CASE
						WHEN CP.[EmployerKey] = '4' THEN CO.[EmployerKey]
						ELSE NULL
					END,                                                       -- [OptionBAFFCode4]
				[OptionBAFFCode19] =
					CASE
						WHEN CP.[EmployerKey] = '19' THEN CO.[EmployerKey]
						ELSE NULL
					END,                                                       -- [OptionBAFFCode19]
				-- P.[CoverageLevelBAFFCode],                                        -- [CoverageLevelBAFFCode]
				[CoverageLevelBAFFCode1] =
					CASE
						WHEN CP.[EmployerKey] = '1' THEN PC.[eeCoverageLevelsID]
						ELSE NULL
					END,                                                       -- [CoverageLevelBAFFCode1]
				[CoverageLevelBAFFCode2] =
					CASE
						WHEN CP.[EmployerKey] = '2' THEN PC.[eeCoverageLevelsID]
						ELSE NULL
					END,                                                       -- [CoverageLevelBAFFCode2]
				[CoverageLevelBAFFCode4] =
					CASE
						WHEN CP.[EmployerKey] = '4' THEN PC.[eeCoverageLevelsID]
						ELSE NULL
					END,                                                       -- [CoverageLevelBAFFCode4]
				[CoverageLevelBAFFCode19] =
					CASE
						WHEN CP.[EmployerKey] = '19' THEN PC.[eeCoverageLevelsID]
						ELSE NULL
					END,                                                       -- [CoverageLevelBAFFCode19]
*/				CAST(PDCC.[eeEventsID] AS varchar),                                  -- [AdditionalInformation]
/*				-- P.[CampusProductsID],                                             -- [CampusProductsID]
				[CampusProductsID1] =
					CASE
						WHEN CP.[EmployerKey] = '1' THEN PC.[ProductsID]
						ELSE NULL
					END,                                                       -- [CampusProductsID1]
				[CampusProductsID2] =
					CASE
						WHEN CP.[EmployerKey] = '2' THEN PC.[ProductsID]
						ELSE NULL
					END,                                                       -- [CampusProductsID2]
				[CampusProductsID4] =
					CASE
						WHEN CP.[EmployerKey] = '4' THEN PC.[ProductsID]
						ELSE NULL
					END,                                                       -- [CampusProductsID4]
				[CampusProductsID19] =
					CASE
						WHEN CP.[EmployerKey] = '19' THEN PC.[ProductsID]
						ELSE NULL
					END,                                                       -- [CampusProductsID19]
				-- P.[CampusOptionsID],                                              -- [CampusOptionsID]
				[CampusOptionsID1] =
					CASE
						WHEN CP.[EmployerKey] = '1' THEN PC.[OptionsID]
						ELSE NULL
					END,                                                       -- [CampusOptionsID1]
				[CampusOptionsID2] =
					CASE
						WHEN CP.[EmployerKey] = '2' THEN PC.[OptionsID]
						ELSE NULL
					END,                                                       -- [CampusOptionsID2]
				[CampusOptionsID4] =
					CASE
						WHEN CP.[EmployerKey] = '4' THEN PC.[OptionsID]
						ELSE NULL
					END,                                                       -- [CampusOptionsID4]
				[CampusOptionsID19] =
					CASE
						WHEN CP.[EmployerKey] = '19' THEN PC.[OptionsID]
						ELSE NULL
					END,                                                       -- [CampusOptionsID19]
				-- P.[CampuseeCoverageLevelsID],                                     -- [CampuseeCoverageLevelsID]
				[CampuseeCoverageLevelsID1] =
					CASE
						WHEN CP.[EmployerKey] = '1' THEN PC.[eeCoverageLevelsID]
						ELSE NULL
					END,                                                       -- [CoverageLevelBAFFCode1]
				[CampuseeCoverageLevelsID2] =
					CASE
						WHEN CP.[EmployerKey] = '2' THEN PC.[eeCoverageLevelsID]
						ELSE NULL
					END,                                                       -- [CoverageLevelBAFFCode2]
				[CampuseeCoverageLevelsID4] =
					CASE
						WHEN CP.[EmployerKey] = '4' THEN PC.[eeCoverageLevelsID]
						ELSE NULL
					END,                                                       -- [CoverageLevelBAFFCode4]
				[CampuseeCoverageLevelsID19] =
					CASE
						WHEN CP.[EmployerKey] = '19' THEN PC.[eeCoverageLevelsID]
						ELSE NULL
					END,                                                       -- [CoverageLevelBAFFCode19]
				[CoverageEndDate1] =
					CASE
						WHEN CP.[EmployerKey] = '1' THEN PDCC.[CoverageEndDate]
						ELSE NULL
					END,                                                       -- [CoverageEndDate1]
				[CoverageEndDate2] =
					CASE
						WHEN CP.[EmployerKey] = '2' THEN PDCC.[CoverageEndDate]
						ELSE NULL
					END,           -- [CoverageEndDate2]
				[CoverageEndDate4] =
					CASE
						WHEN CP.[EmployerKey] = '4' THEN PDCC.[CoverageEndDate]
						ELSE NULL
					END,                                                       -- [CoverageEndDate4]
				[CoverageEndDate19] =
					CASE
						WHEN CP.[EmployerKey] = '19' THEN PDCC.[CoverageEndDate]
						ELSE NULL
					END,                                                       -- [CoverageEndDate19]
*/				PDCC.[EventDate],													-- [EventDate],
				-- P.[ProcessOrder],                                                 -- [ProcessOrder]
				1,                                                -- [IncludeInFile]
				1,                                                  -- [ArchiveData]
				NULL,                                                           -- [ErrorFlag]
				'CO'                                                            -- [ActionFlag]
		FROM 	Persons50 P 
				INNER JOIN Dependents50 					AS D 	ON  D.[PersonsID] 				= P.[PersonsID]
																	AND	D.[mapJobsID] 				= @intJobsID
				INNER JOIN PersonDependentCobraCoverage45 	AS PDCC	ON 	PDCC.[PersonsID] 			= P.[PersonsID]
																	AND PDCC.[DependentsID] 		= D.[DependentsID]
																	AND	PDCC.[mapJobsID] 			= @intJobsID
				INNER JOIN PersonCoverage50 				AS PC	ON 	PC.[PersonsID] 				= P.[PersonsID]
																	AND	PC.[PersonsID] 				= PDCC.[PersonsID]
																	AND PC.[ProductsID] 			= PDCC.[ProductsID]
																	-- AND PC.[OptionsID] 				= PDCC.[OptionsID]
				INNER JOIN camEmployersLocation 			AS EL 	ON 	EL.[EmployersLocationID] 	= P.[EmployersLocationID]
				INNER JOIN camProducts 						AS CP 	ON 	CP.[ProductsID] 			= PDCC.[ProductsID]
				INNER JOIN camOptions 						AS CO	ON 	CO.[ProductsID] 			= PDCC.[ProductsID]
																	AND CO.[OptionsID] 				= PDCC.[OptionsID]
				INNER JOIN DependentCoverage50 				AS DC 	ON 	DC.[DependentsID] 			= D.[DependentsID]
																	AND DC.[PersonsCoverageID] 		= PC.[PersonsCoverageID]
																	AND DC.[mapJobsID] 				= @intJobsID
				INNER JOIN cameeDependentRelation 			AS DR	ON 	DR.[eeDependentRelationID] 	= D.[eeDependentRelationID]
		WHERE	P.[mapJobsID] = @intJobsID
		AND		PDCC.[DependentsID] IS NOT NULL
		AND		ISNULL(DC.[CoverageBeginDate], '') != ISNULL(PDCC.[CoverageEndDate], '')
		AND		CAST(PDCC.[CoverageEndDate] AS datetime) >= (DateAdd(d,-30,(CAST(CP.[ProductPlanStartDate] AS datetime))))
		AND		CP.[EmployerKey] IN ('1', '2', '4', '19', '73')					-- 1 	== Medical UHC
																				-- 2 	== Dental
																				-- 4 	== Medical Aetna
																				-- 19 	== HealthCare FSA
																				-- 73 	== Dental Union
		AND		CO.[OptOutFlag] = 0
		AND 	EL.[LocationFlag] = 0											-- Excluding Test Locations
		AND		PDCC.[eeEventsID] != 15											-- 15   == Dependent Loss of Other Coverage
		)

IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 4
		GOTO 	ERRORHANDLER
	END


/************************************************************
		Insert the DEPENDENT Data into  -- DataOutFBOHolmanC07CeridianCOBRADependent --
************************************************************/
INSERT	INTO DataOutFBOHolmanC07CeridianCOBRADependent(
		[mapEmployersID],
		[mapJobsID],
		[mapFileLoadLogID],
		-- [RecordID],
		[PersonsID],
		[SubscriberMapperID],
		[IsSubscriber],
		[PersonsMapperID],
		[DependentsMapperID],
		[MapperID],
		[DependentsID],
		-- [RecType],
		[PartSSN],
		[SSN],
		[LName],
		[FName],
		[MI],
		[Street1],
		[Street2],
		[City],
		[ST],
		[Zip],
		[Relt],
		[Gender],
		-- [Reserved14],
		[DOB],
		[CountryCode],
		-- [Reserved17],
/*		[MedCov],
		[DentCov],
		-- [VisCov],
		-- [HrngCov],
		-- [PresCov],
		[OthCov],
		-- [Reserved24],
		-- [WaitBeginDt],
		-- [MedCovDt],
		-- [Reserved27],
		-- [Filler28],
		[TableRecordIDMedicalUHC],
		[TableRecordIDDental],
		[TableRecordIDAetna],
		[TableRecordIDFSA],
		-- [ProductBAFFCode],
		[ProductBAFFCode1],
		[ProductBAFFCode2],
		[ProductBAFFCode4],
		[ProductBAFFCode19],
		-- [OptionBAFFCode],
		[OptionBAFFCode1],
		[OptionBAFFCode2],
		[OptionBAFFCode4],
		[OptionBAFFCode19],
		-- [CoverageLevelBAFFCode],
		[CoverageLevelBAFFCode1],
		[CoverageLevelBAFFCode2],
		[CoverageLevelBAFFCode4],
		[CoverageLevelBAFFCode19],
*/		[AdditionalInformation],
/*		-- [CampusProductsID],
		[CampusProductsID1],
		[CampusProductsID2],
		[CampusProductsID4],
		[CampusProductsID19],
		-- [CampusOptionsID],
		[CampusOptionsID1],
		[CampusOptionsID2],
		[CampusOptionsID4],
		[CampusOptionsID19],
		-- [CampuseeCoverageLevelsID],
		[CampuseeCoverageLevelsID1],
		[CampuseeCoverageLevelsID2],
		[CampuseeCoverageLevelsID4],
		[CampuseeCoverageLevelsID19],
		[CoverageEndDate1],
		[CoverageEndDate2],
		[CoverageEndDate4],
		[CoverageEndDate19],
*/		[EventDate],
		-- [ProcessOrder],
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
				0,                                                 -- [IsSubscriber]
				P.[MapperID],                                              -- [PersonsMapperID]
				D.[MapperID],                                           -- [DependentsMapperID]
				D.[MapperID],                                                     -- [MapperID]
				D.[DependentsID],                                                 -- [DependentsID]
				-- P.[RecType],                                                      -- [RecType]
				P.[SSN],                                                      -- [PartSSN]
				D.[SSN],                                                          -- [SSN]
				D.[LastName],                                                        -- [LName]
				D.[FirstName],                                                        -- [FName]
				D.[MiddleName],                                                           -- [MI]
				D.[Address],                                                      -- [Street1]
				D.[Address2],                                                      -- [Street2]
				D.[City],                                                      -- [City]
				D.[State],                                                      -- [State]
				D.[Zip],                                                      -- [Zip]
				D.[eeDependentRelationID],                                                         -- [Relt]
				D.[eeGenderID],                                                       -- [Gender]
				-- P.[Reserved14],                                                   -- [Reserved14]
				D.[DateOfBirth],                                                          -- [DOB]
				D.[Country],                                                  -- [CountryCode]
				-- P.[Reserved17],                                                   -- [Reserved17]
/*				[MedCov] = 
					CASE
						WHEN CP.[EmployerKey] = '1' THEN 
							CASE
								WHEN PDCC.[CoverageEndDate] IS NULL OR 
										PDCC.[CoverageEndDate] > PDCC.[EventDate] THEN 'Y'
								ELSE 'N'
							END
						ELSE 'N'
					END,                                                       		-- [MedCov]
				[DentCov] = 
					CASE
						WHEN CP.[EmployerKey] = '2' THEN 
							CASE
								WHEN PDCC.[CoverageEndDate] IS NULL OR 
										PDCC.[CoverageEndDate] > PDCC.[EventDate] THEN 'Y'
								ELSE 'N'
							END
						ELSE 'N'
					END,                                     		-- [DentCov]
				-- P.[VisCov],                                                       -- [VisCov]
				-- P.[HrngCov],                                                      -- [HrngCov]
				-- P.[PresCov],                                                      -- [PresCov]
				[OthCov] = 
					CASE
						WHEN CP.[EmployerKey] = '4' THEN 
							CASE
								WHEN PDCC.[CoverageEndDate] IS NULL OR 
										PDCC.[CoverageEndDate] > PDCC.[EventDate] THEN 'Y'
								ELSE 'N'
							END
						ELSE 'N'
					END,                                                       		-- [OthCov]
				-- P.[Reserved24],                                                   -- [Reserved24]
				-- P.[WaitBeginDt],                                                  -- [WaitBeginDt]
				-- DC.[EventDate],                                                     -- [MedCovDt]
				-- P.[Reserved27],                                                   -- [Reserved27]
				-- P.[Filler28],                                                     -- [Filler28]
				[TableRecordIDMedicalUHC] =
					CASE
						WHEN CP.[EmployerKey] = '1' THEN PDCC.[TableRecordID]
						ELSE NULL
					END,                                                       -- [TableRecordIDMedicalUHC]
				[TableRecordIDDental] =
					CASE
						WHEN CP.[EmployerKey] = '2' THEN PDCC.[TableRecordID]
						ELSE NULL
					END,                                                       -- [TableRecordIDDental]
				[TableRecordIDAetna] =
					CASE
						WHEN CP.[EmployerKey] = '4' THEN PDCC.[TableRecordID]
						ELSE NULL
					END,                                                       -- [TableRecordIDAetna]
				[TableRecordIDFSA] =
					CASE
						WHEN CP.[EmployerKey] = '19' THEN PDCC.[TableRecordID]
						ELSE NULL
					END,                                                       -- [TableRecordIDFSA]
				-- P.[ProductBAFFCode],                                              -- [ProductBAFFCode]
				[ProductBAFFCode1] =
					CASE
						WHEN CP.[EmployerKey] = '1' THEN CP.[EmployerKey]
						ELSE NULL
					END,                                                       -- [ProductBAFFCode1]
				[ProductBAFFCode2] =
					CASE
						WHEN CP.[EmployerKey] = '2' THEN CP.[EmployerKey]
						ELSE NULL
					END,                                                       -- [ProductBAFFCode2]
				[ProductBAFFCode4] =
					CASE
						WHEN CP.[EmployerKey] = '4' THEN CP.[EmployerKey]
						ELSE NULL
					END,                                                       -- [ProductBAFFCode4]
				[ProductBAFFCode19] =
					CASE
						WHEN CP.[EmployerKey] = '10' THEN CP.[EmployerKey]
						ELSE NULL
					END,                                                       -- [ProductBAFFCode19]
				-- P.[OptionBAFFCode],                                               -- [OptionBAFFCode]
				[OptionBAFFCode1] =
					CASE
						WHEN CP.[EmployerKey] = '1' THEN CO.[EmployerKey]
						ELSE NULL
					END,                                                       -- [OptionBAFFCode1]
				[OptionBAFFCode2] =
					CASE
						WHEN CP.[EmployerKey] = '2' THEN CO.[EmployerKey]
						ELSE NULL
					END,                                                       -- [OptionBAFFCode2]
				[OptionBAFFCode4] =
					CASE
						WHEN CP.[EmployerKey] = '4' THEN CO.[EmployerKey]
						ELSE NULL
					END,                                                       -- [OptionBAFFCode4]
				[OptionBAFFCode19] =
					CASE
						WHEN CP.[EmployerKey] = '19' THEN CO.[EmployerKey]
						ELSE NULL
					END,                                                       -- [OptionBAFFCode19]
				-- P.[CoverageLevelBAFFCode],                                        -- [CoverageLevelBAFFCode]
				[CoverageLevelBAFFCode1] =
					CASE
						WHEN CP.[EmployerKey] = '1' THEN PC.[eeCoverageLevelsID]
						ELSE NULL
					END,                                                       -- [CoverageLevelBAFFCode1]
				[CoverageLevelBAFFCode2] =
					CASE
						WHEN CP.[EmployerKey] = '2' THEN PC.[eeCoverageLevelsID]
						ELSE NULL
					END,                                                       -- [CoverageLevelBAFFCode2]
				[CoverageLevelBAFFCode4] =
					CASE
						WHEN CP.[EmployerKey] = '4' THEN PC.[eeCoverageLevelsID]
						ELSE NULL
					END,                                                       -- [CoverageLevelBAFFCode4]
				[CoverageLevelBAFFCode19] =
					CASE
						WHEN CP.[EmployerKey] = '19' THEN PC.[eeCoverageLevelsID]
						ELSE NULL
					END,                                                       -- [CoverageLevelBAFFCode19]
*/				CAST(PDCC.[eeEventsID] AS varchar),                                        -- [AdditionalInformation]
/*				-- P.[CampusProductsID],                                             -- [CampusProductsID]
				[CampusProductsID1] =
					CASE
						WHEN CP.[EmployerKey] = '1' THEN PC.[ProductsID]
						ELSE NULL
					END,                                                       -- [CampusProductsID1]
				[CampusProductsID2] =
					CASE
						WHEN CP.[EmployerKey] = '2' THEN PC.[ProductsID]
						ELSE NULL
					END,                                                       -- [CampusProductsID2]
				[CampusProductsID4] =
					CASE
						WHEN CP.[EmployerKey] = '4' THEN PC.[ProductsID]
						ELSE NULL
					END,                                                       -- [CampusProductsID4]
				[CampusProductsID19] =
					CASE
						WHEN CP.[EmployerKey] = '19' THEN PC.[ProductsID]
						ELSE NULL
					END,                                                       -- [CampusProductsID19]
				-- P.[CampusOptionsID],                                              -- [CampusOptionsID]
				[CampusOptionsID1] =
					CASE
						WHEN CP.[EmployerKey] = '1' THEN PC.[OptionsID]
						ELSE NULL
					END,                                                       -- [CampusOptionsID1]
				[CampusOptionsID2] =
					CASE
						WHEN CP.[EmployerKey] = '2' THEN PC.[OptionsID]
						ELSE NULL
					END,                                                       -- [CampusOptionsID2]
				[CampusOptionsID4] =
					CASE
						WHEN CP.[EmployerKey] = '4' THEN PC.[OptionsID]
						ELSE NULL
					END,                                                       -- [CampusOptionsID4]
				[CampusOptionsID19] =
					CASE
						WHEN CP.[EmployerKey] = '19' THEN PC.[OptionsID]
						ELSE NULL
					END,                                                       -- [CampusOptionsID19]
				-- P.[CampuseeCoverageLevelsID],                                     -- [CampuseeCoverageLevelsID]
				[CampuseeCoverageLevelsID1] =
					CASE
						WHEN CP.[EmployerKey] = '1' THEN PC.[eeCoverageLevelsID]
						ELSE NULL
					END,                                                       -- [CoverageLevelBAFFCode1]
				[CampuseeCoverageLevelsID2] =
					CASE
						WHEN CP.[EmployerKey] = '2' THEN PC.[eeCoverageLevelsID]
						ELSE NULL
					END,                                                       -- [CoverageLevelBAFFCode2]
				[CampuseeCoverageLevelsID4] =
					CASE
						WHEN CP.[EmployerKey] = '4' THEN PC.[eeCoverageLevelsID]
						ELSE NULL
					END,                                                       -- [CoverageLevelBAFFCode4]
				[CampuseeCoverageLevelsID19] =
					CASE
						WHEN CP.[EmployerKey] = '19' THEN PC.[eeCoverageLevelsID]
						ELSE NULL
					END,                                                       -- [CoverageLevelBAFFCode19]
				[CoverageEndDate1] =
					CASE
						WHEN CP.[EmployerKey] = '1' THEN PDCC.[CoverageEndDate]
						ELSE NULL
					END,                                                       -- [CoverageEndDate1]
				[CoverageEndDate2] =
					CASE
						WHEN CP.[EmployerKey] = '2' THEN PDCC.[CoverageEndDate]
						ELSE NULL
					END,                                                       -- [CoverageEndDate2]
				[CoverageEndDate4] =
					CASE
						WHEN CP.[EmployerKey] = '4' THEN PDCC.[CoverageEndDate]
						ELSE NULL
					END,                                                       -- [CoverageEndDate4]
				[CoverageEndDate19] =
					CASE
						WHEN CP.[EmployerKey] = '19' THEN PDCC.[CoverageEndDate]
						ELSE NULL
					END,                                                       -- [CoverageEndDate19]
*/				PDCC.[EventDate],													-- [EventDate],
				-- P.[ProcessOrder],                                                 -- [ProcessOrder]
				1,                                                -- [IncludeInFile]
				1,                                                  -- [ArchiveData]
				NULL,                                                           -- [ErrorFlag]
				'CO'                                                            -- [ActionFlag]
		FROM 	Persons50 P 
				INNER JOIN Dependents50 					AS D 	ON  D.[PersonsID] 				= P.[PersonsID]
																	AND	D.[mapJobsID] 				= @intJobsID
				INNER JOIN PersonDependentCobraCoverage45 	AS PDCC	ON 	PDCC.[PersonsID] 			= P.[PersonsID]
																	AND PDCC.[DependentsID] 		= D.[DependentsID]
																	AND	PDCC.[mapJobsID] 			= @intJobsID
				INNER JOIN PersonCoverage50 				AS PC	ON 	PC.[PersonsID] 				= P.[PersonsID]
																	AND	PC.[PersonsID] 				= PDCC.[PersonsID]
																	AND PC.[ProductsID] 			= PDCC.[ProductsID]
																	-- AND PC.[OptionsID] 				= PDCC.[OptionsID]
				INNER JOIN camEmployersLocation 			AS EL 	ON 	EL.[EmployersLocationID] 	= P.[EmployersLocationID]
				INNER JOIN camProducts 						AS CP 	ON 	CP.[ProductsID] 			= PDCC.[ProductsID]
				INNER JOIN camOptions 						AS CO	ON 	CO.[ProductsID] 			= PDCC.[ProductsID]
																	AND CO.[OptionsID] 				= PDCC.[OptionsID]
				INNER JOIN DependentCoverage50 				AS DC 	ON 	DC.[DependentsID] 			= D.[DependentsID]
																	AND DC.[PersonsCoverageID] 		= PC.[PersonsCoverageID]
																	AND DC.[mapJobsID] 				= @intJobsID
																	AND	DC.[eeEventID] 				= PDCC.[eeEventsID]	--CCR Added More Join to force strict on same event
																	AND	DC.[EventDate] 				= PDCC.[EventDate]
				INNER JOIN cameeDependentRelation 			AS DR	ON 	DR.[eeDependentRelationID] 	= D.[eeDependentRelationID]
		WHERE	P.[mapJobsID] = @intJobsID
		AND 	P.[TerminationDate] IS NULL
		AND		ISNULL(DC.[CoverageBeginDate], '') != ISNULL(PDCC.[CoverageEndDate], '')
		AND		CAST(PDCC.[CoverageEndDate] AS datetime) >= (DateAdd(d,-30,(CAST(CP.[ProductPlanStartDate] AS datetime))))
		AND		CP.[EmployerKey] IN ('1', '2', '4', '19', '73')					-- 1 	== Medical UHC
																				-- 2 	== Dental
																				-- 4 	== Medical Aetna
																				-- 19 	== HealthCare FSA
																				-- 73 	== Dental Union
		AND		CO.[OptOutFlag] = 0
		AND 	EL.[LocationFlag] = 0											-- Excluding Test Locations
		AND		D.[MapperID] NOT IN
				(
					SELECT	[DependentsMapperID]
					FROM	DataOutFBOHolmanC07CeridianCOBRADependent
					WHERE	[mapJobsID] = @intJobsID
					AND		[DependentsMapperID] IS NOT NULL
				)
		AND		PDCC.[eeEventsID] != 15											-- 15   == Dependent Loss of Other Coverage
		)

IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 5
		GOTO 	ERRORHANDLER
	END


/************************************************************
		Insert the DEPENDENT Data into  -- DataOutFBOHolmanC07CeridianCOBRADependent --
		Where the Employee has Term'd
		There will only be a record in the table for the Employee - Not the Dep
************************************************************/
INSERT	INTO DataOutFBOHolmanC07CeridianCOBRADependent(
		[mapEmployersID],
		[mapJobsID],
		[mapFileLoadLogID],
		-- [RecordID],
		[PersonsID],
		[SubscriberMapperID],
		[IsSubscriber],
		[PersonsMapperID],
		[DependentsMapperID],
		[MapperID],
		[DependentsID],
		-- [RecType],
		[PartSSN],
		[SSN],
		[LName],
		[FName],
		[MI],
		[Street1],
		[Street2],
		[City],
		[ST],
		[Zip],
		[Relt],
		[Gender],
		-- [Reserved14],
		[DOB],
		[CountryCode],
		-- [Reserved17],
/*		[MedCov],
		[DentCov],
		-- [VisCov],
		-- [HrngCov],
		-- [PresCov],
		[OthCov],
		-- [Reserved24],
		-- [WaitBeginDt],
		-- [MedCovDt],
		-- [Reserved27],
		-- [Filler28],
		[TableRecordIDMedicalUHC],
		[TableRecordIDDental],
		[TableRecordIDAetna],
		[TableRecordIDFSA],
		-- [ProductBAFFCode],
		[ProductBAFFCode1],
		[ProductBAFFCode2],
		[ProductBAFFCode4],
		[ProductBAFFCode19],
		-- [OptionBAFFCode],
		[OptionBAFFCode1],
		[OptionBAFFCode2],
		[OptionBAFFCode4],
		[OptionBAFFCode19],
		-- [CoverageLevelBAFFCode],
		[CoverageLevelBAFFCode1],
		[CoverageLevelBAFFCode2],
		[CoverageLevelBAFFCode4],
		[CoverageLevelBAFFCode19],
*/		[AdditionalInformation],
/*		-- [CampusProductsID],
		[CampusProductsID1],
		[CampusProductsID2],
		[CampusProductsID4],
		[CampusProductsID19],
		-- [CampusOptionsID],
		[CampusOptionsID1],
		[CampusOptionsID2],
		[CampusOptionsID4],
		[CampusOptionsID19],
		-- [CampuseeCoverageLevelsID],
		[CampuseeCoverageLevelsID1],
		[CampuseeCoverageLevelsID2],
		[CampuseeCoverageLevelsID4],
		[CampuseeCoverageLevelsID19],
		[CoverageEndDate1],
		[CoverageEndDate2],
		[CoverageEndDate4],
		[CoverageEndDate19],
*/		[EventDate],
		-- [ProcessOrder],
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
				0,                                                 -- [IsSubscriber]
				P.[MapperID],                                              -- [PersonsMapperID]
				D.[MapperID],                                           -- [DependentsMapperID]
				D.[MapperID],                                                     -- [MapperID]
				D.[DependentsID],                                                 -- [DependentsID]
				-- P.[RecType],                                                      -- [RecType]
				P.[SSN],                                                      -- [PartSSN]
				D.[SSN],                                                          -- [SSN]
				D.[LastName],                                                        -- [LName]
				D.[FirstName],                                                        -- [FName]
				D.[MiddleName],                                                           -- [MI]
				D.[Address],                                                      -- [Street1]
				D.[Address2],                                                      -- [Street2]
				D.[City],                                                      -- [City]
				D.[State],                                                      -- [State]
				D.[Zip],                                                      -- [Zip]
				D.[eeDependentRelationID],                                                         -- [Relt]
				D.[eeGenderID],                                                       -- [Gender]
				-- P.[Reserved14],                                                   -- [Reserved14]
				D.[DateOfBirth],                                                          -- [DOB]
				D.[Country],                                                  -- [CountryCode]
				-- P.[Reserved17],                                                   -- [Reserved17]
/*				[MedCov] = 
					CASE
						WHEN CP.[EmployerKey] = '1' THEN 
							CASE
								WHEN PDCC.[CoverageEndDate] IS NULL OR 
										PDCC.[CoverageEndDate] > PDCC.[EventDate] THEN 'Y'
								ELSE 'N'
							END
						ELSE 'N'
					END,                                                       		-- [MedCov]
				[DentCov] = 
					CASE
						WHEN CP.[EmployerKey] = '2' THEN 
							CASE
								WHEN PDCC.[CoverageEndDate] IS NULL OR 
										PDCC.[CoverageEndDate] > PDCC.[EventDate] THEN 'Y'
								ELSE 'N'
							END
						ELSE 'N'
					END,                                                       		-- [DentCov]
				-- P.[VisCov],                                                       -- [VisCov]
				-- P.[HrngCov],                                                      -- [HrngCov]
				-- P.[PresCov],                                                      -- [PresCov]
				[OthCov] = 
					CASE
						WHEN CP.[EmployerKey] = '4' THEN 
							CASE
								WHEN PDCC.[CoverageEndDate] IS NULL OR 
										PDCC.[CoverageEndDate] > PDCC.[EventDate] THEN 'Y'
								ELSE 'N'
							END
						ELSE 'N'
					END,                                                       		-- [OthCov]
				-- P.[Reserved24],                                                   -- [Reserved24]
				-- P.[WaitBeginDt],                                                  -- [WaitBeginDt]
				-- DC.[EventDate],                                                     -- [MedCovDt]
				-- P.[Reserved27],                                                   -- [Reserved27]
				-- P.[Filler28],                                                     -- [Filler28]
				[TableRecordIDMedicalUHC] =
					CASE
						WHEN CP.[EmployerKey] = '1' THEN PDCC.[TableRecordID]
						ELSE NULL
					END,                                                       -- [TableRecordIDMedicalUHC]
				[TableRecordIDDental] =
					CASE
						WHEN CP.[EmployerKey] = '2' THEN PDCC.[TableRecordID]
						ELSE NULL
					END,                                                       -- [TableRecordIDDental]
				[TableRecordIDAetna] =
					CASE
						WHEN CP.[EmployerKey] = '4' THEN PDCC.[TableRecordID]
						ELSE NULL
					END,                                                       -- [TableRecordIDAetna]
				[TableRecordIDFSA] =
					CASE
						WHEN CP.[EmployerKey] = '19' THEN PDCC.[TableRecordID]
						ELSE NULL
					END,                                                       -- [TableRecordIDFSA]
				-- P.[ProductBAFFCode],                                              -- [ProductBAFFCode]
				[ProductBAFFCode1] =
					CASE
						WHEN CP.[EmployerKey] = '1' THEN CP.[EmployerKey]
						ELSE NULL
					END,                                                       -- [ProductBAFFCode1]
				[ProductBAFFCode2] =
					CASE
						WHEN CP.[EmployerKey] = '2' THEN CP.[EmployerKey]
						ELSE NULL
					END,                                                       -- [ProductBAFFCode2]
				[ProductBAFFCode4] =
					CASE
						WHEN CP.[EmployerKey] = '4' THEN CP.[EmployerKey]
						ELSE NULL
					END,                                                       -- [ProductBAFFCode4]
				[ProductBAFFCode19] =
					CASE
						WHEN CP.[EmployerKey] = '10' THEN CP.[EmployerKey]
						ELSE NULL
					END,                                                       -- [ProductBAFFCode19]
				-- P.[OptionBAFFCode],                                               -- [OptionBAFFCode]
				[OptionBAFFCode1] =
					CASE
						WHEN CP.[EmployerKey] = '1' THEN CO.[EmployerKey]
						ELSE NULL
					END,                                                       -- [OptionBAFFCode1]
				[OptionBAFFCode2] =
					CASE
						WHEN CP.[EmployerKey] = '2' THEN CO.[EmployerKey]
						ELSE NULL
					END,                                                       -- [OptionBAFFCode2]
				[OptionBAFFCode4] =
					CASE
						WHEN CP.[EmployerKey] = '4' THEN CO.[EmployerKey]
						ELSE NULL
					END,                                                       -- [OptionBAFFCode4]
				[OptionBAFFCode19] =
					CASE
						WHEN CP.[EmployerKey] = '19' THEN CO.[EmployerKey]
						ELSE NULL
					END,                                                     -- [OptionBAFFCode19]
				-- P.[CoverageLevelBAFFCode],                                        -- [CoverageLevelBAFFCode]
				[CoverageLevelBAFFCode1] =
					CASE
						WHEN CP.[EmployerKey] = '1' THEN PC.[eeCoverageLevelsID]
						ELSE NULL
					END,                                                       -- [CoverageLevelBAFFCode1]
				[CoverageLevelBAFFCode2] =
					CASE
						WHEN CP.[EmployerKey] = '2' THEN PC.[eeCoverageLevelsID]
						ELSE NULL
					END,                                                       -- [CoverageLevelBAFFCode2]
				[CoverageLevelBAFFCode4] =
					CASE
						WHEN CP.[EmployerKey] = '4' THEN PC.[eeCoverageLevelsID]
						ELSE NULL
					END,                                                       -- [CoverageLevelBAFFCode4]
				[CoverageLevelBAFFCode19] =
					CASE
						WHEN CP.[EmployerKey] = '19' THEN PC.[eeCoverageLevelsID]
						ELSE NULL
					END,                                                       -- [CoverageLevelBAFFCode19]
*/				CAST(PDCC.[eeEventsID] AS varchar),                                        -- [AdditionalInformation]
/*				-- P.[CampusProductsID],                                             -- [CampusProductsID]
				[CampusProductsID1] =
					CASE
						WHEN CP.[EmployerKey] = '1' THEN PC.[ProductsID]
						ELSE NULL
					END,                                                       -- [CampusProductsID1]
				[CampusProductsID2] =
					CASE
						WHEN CP.[EmployerKey] = '2' THEN PC.[ProductsID]
						ELSE NULL
					END,                                                       -- [CampusProductsID2]
				[CampusProductsID4] =
					CASE
						WHEN CP.[EmployerKey] = '4' THEN PC.[ProductsID]
						ELSE NULL
					END,                                                       -- [CampusProductsID4]
				[CampusProductsID19] =
					CASE
						WHEN CP.[EmployerKey] = '19' THEN PC.[ProductsID]
						ELSE NULL
					END,                                                       -- [CampusProductsID19]
				-- P.[CampusOptionsID],                                              -- [CampusOptionsID]
				[CampusOptionsID1] =
					CASE
						WHEN CP.[EmployerKey] = '1' THEN PC.[OptionsID]
						ELSE NULL
					END,                                                       -- [CampusOptionsID1]
				[CampusOptionsID2] =
					CASE
						WHEN CP.[EmployerKey] = '2' THEN PC.[OptionsID]
						ELSE NULL
					END,                                                       -- [CampusOptionsID2]
				[CampusOptionsID4] =
					CASE
						WHEN CP.[EmployerKey] = '4' THEN PC.[OptionsID]
						ELSE NULL
					END,                                                       -- [CampusOptionsID4]
				[CampusOptionsID19] =
					CASE
						WHEN CP.[EmployerKey] = '19' THEN PC.[OptionsID]
						ELSE NULL
					END,                                                       -- [CampusOptionsID19]
				-- P.[CampuseeCoverageLevelsID],                                     -- [CampuseeCoverageLevelsID]
				[CampuseeCoverageLevelsID1] =
					CASE
						WHEN CP.[EmployerKey] = '1' THEN PC.[eeCoverageLevelsID]
						ELSE NULL
					END,                                                       -- [CoverageLevelBAFFCode1]
				[CampuseeCoverageLevelsID2] =
					CASE
						WHEN CP.[EmployerKey] = '2' THEN PC.[eeCoverageLevelsID]
						ELSE NULL
					END,                                                       -- [CoverageLevelBAFFCode2]
				[CampuseeCoverageLevelsID4] =
					CASE
						WHEN CP.[EmployerKey] = '4' THEN PC.[eeCoverageLevelsID]
						ELSE NULL
					END,                                                       -- [CoverageLevelBAFFCode4]
				[CampuseeCoverageLevelsID19] =
					CASE
						WHEN CP.[EmployerKey] = '19' THEN PC.[eeCoverageLevelsID]
						ELSE NULL
					END,                                                       -- [CoverageLevelBAFFCode19]
				[CoverageEndDate1] =
					CASE
						WHEN CP.[EmployerKey] = '1' THEN PDCC.[CoverageEndDate]
						ELSE NULL
					END,                                                       -- [CoverageEndDate1]
				[CoverageEndDate2] =
					CASE
						WHEN CP.[EmployerKey] = '2' THEN PDCC.[CoverageEndDate]
						ELSE NULL
					END,                                                       -- [CoverageEndDate2]
				[CoverageEndDate4] =
					CASE
						WHEN CP.[EmployerKey] = '4' THEN PDCC.[CoverageEndDate]
						ELSE NULL
					END,                                                       -- [CoverageEndDate4]
				[CoverageEndDate19] =
					CASE
						WHEN CP.[EmployerKey] = '19' THEN PDCC.[CoverageEndDate]
						ELSE NULL
					END,                                                       -- [CoverageEndDate19]
*/				PDCC.[EventDate],													-- [EventDate],
				-- P.[ProcessOrder],                                                 -- [ProcessOrder]
				1,                                                -- [IncludeInFile]
				1,                                                  -- [ArchiveData]
				NULL,                                                           -- [ErrorFlag]
				'COT'                                                           -- [ActionFlag]
		FROM 	Persons50 P 
				INNER JOIN Dependents50 					AS D 	ON  D.[PersonsID] 				= P.[PersonsID]
																	AND	D.[mapJobsID] 				= @intJobsID
				INNER JOIN PersonDependentCobraCoverage45 	AS PDCC	ON 	PDCC.[PersonsID] 			= P.[PersonsID]
																	-- AND PDCC.[DependentsID] 		= D.[DependentsID]
																	AND	PDCC.[mapJobsID] 			= @intJobsID
				INNER JOIN PersonCoverage50 				AS PC	ON 	PC.[PersonsID] 				= P.[PersonsID]
																	AND	PC.[PersonsID] 				= PDCC.[PersonsID]
																	AND PC.[ProductsID] 			= PDCC.[ProductsID]
																	-- AND PC.[OptionsID] 				= PDCC.[OptionsID]
				INNER JOIN camEmployersLocation 			AS EL 	ON 	EL.[EmployersLocationID] 	= P.[EmployersLocationID]
				INNER JOIN camProducts 						AS CP 	ON 	CP.[ProductsID] 			= PDCC.[ProductsID]
				INNER JOIN camOptions 						AS CO	ON 	CO.[ProductsID] 			= PDCC.[ProductsID]
																	AND CO.[OptionsID] 				= PDCC.[OptionsID]
				INNER JOIN DependentCoverage50 				AS DC 	ON 	DC.[DependentsID] 			= D.[DependentsID]
																	AND DC.[PersonsCoverageID] 		= PC.[PersonsCoverageID]
																	AND DC.[mapJobsID] 				= @intJobsID
																	AND	DC.[eeEventID] 				= PDCC.[eeEventsID]	--CCR Added More Join to force strict on same event
																	AND	DC.[EventDate] 				= PDCC.[EventDate]
				INNER JOIN cameeDependentRelation 			AS DR	ON 	DR.[eeDependentRelationID] 	= D.[eeDependentRelationID]
		WHERE	P.[mapJobsID] = @intJobsID
		AND 	P.[TerminationDate] IS NOT NULL
		AND		ISNULL(DC.[CoverageBeginDate], '') != ISNULL(PDCC.[CoverageEndDate], '')
		AND		CAST(PDCC.[CoverageEndDate] AS datetime) >= (DateAdd(d,-30,(CAST(CP.[ProductPlanStartDate] AS datetime))))
		AND		CP.[EmployerKey] IN ('1', '2', '4', '19', '73')					-- 1 	== Medical UHC
																				-- 2 	== Dental
																				-- 4 	== Medical Aetna
																				-- 19 	== HealthCare FSA
																				-- 73 	== Dental Union
		AND		CO.[OptOutFlag] = 0
		AND 	EL.[LocationFlag] = 0											-- Excluding Test Locations
		AND		D.[MapperID] NOT IN
				(
					SELECT	[DependentsMapperID]
					FROM	DataOutFBOHolmanC07CeridianCOBRADependent
					WHERE	[mapJobsID] = @intJobsID
					AND		[DependentsMapperID] IS NOT NULL
				)
		AND		D.[DependentsID] NOT IN
				(
					SELECT	[DependentsID]
					FROM	PersonDependentCobraCoverage45
					WHERE	[PersonsID] = D.[PersonsID]
					AND		[DependentsID] IS NOT NULL
				)
		AND		PDCC.[eeEventsID] = 36											-- 36	== Status To Termination
		)


IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 6
		GOTO 	ERRORHANDLER
	END


/************************************************************
		Insert the DEPENDENT Data into  -- DataOutFBOHolmanC07CeridianCOBRADependent --
		Where the Employee has died
************************************************************/
INSERT	INTO DataOutFBOHolmanC07CeridianCOBRADependent(
		[mapEmployersID],
		[mapJobsID],
		[mapFileLoadLogID],
		-- [RecordID],
		[PersonsID],
		[SubscriberMapperID],
		[IsSubscriber],
		[PersonsMapperID],
		[DependentsMapperID],
		[MapperID],
		[DependentsID],
		-- [RecType],
		[PartSSN],
		[SSN],
		[LName],
		[FName],
		[MI],
		[Street1],
		[Street2],
		[City],
		[ST],
		[Zip],
		[Relt],
		[Gender],
		-- [Reserved14],
		[DOB],
		[CountryCode],
		-- [Reserved17],
/*		[MedCov],
		[DentCov],
		-- [VisCov],
		-- [HrngCov],
		-- [PresCov],
		[OthCov],
		-- [Reserved24],
		-- [WaitBeginDt],
		-- [MedCovDt],
		-- [Reserved27],
		-- [Filler28],
		[TableRecordIDMedicalUHC],
		[TableRecordIDDental],
		[TableRecordIDAetna],
		[TableRecordIDFSA],
		-- [ProductBAFFCode],
		[ProductBAFFCode1],
		[ProductBAFFCode2],
		[ProductBAFFCode4],
		[ProductBAFFCode19],
		-- [OptionBAFFCode],
		[OptionBAFFCode1],
		[OptionBAFFCode2],
		[OptionBAFFCode4],
		[OptionBAFFCode19],
		-- [CoverageLevelBAFFCode],
		[CoverageLevelBAFFCode1],
		[CoverageLevelBAFFCode2],
		[CoverageLevelBAFFCode4],
		[CoverageLevelBAFFCode19],
*/		[AdditionalInformation],
/*		-- [CampusProductsID],
		[CampusProductsID1],
		[CampusProductsID2],
		[CampusProductsID4],
		[CampusProductsID19],
		-- [CampusOptionsID],
		[CampusOptionsID1],
		[CampusOptionsID2],
		[CampusOptionsID4],
		[CampusOptionsID19],
		-- [CampuseeCoverageLevelsID],
		[CampuseeCoverageLevelsID1],
		[CampuseeCoverageLevelsID2],
		[CampuseeCoverageLevelsID4],
		[CampuseeCoverageLevelsID19],
		[CoverageEndDate1],
		[CoverageEndDate2],
		[CoverageEndDate4],
		[CoverageEndDate19],
*/		[EventDate],
		-- [ProcessOrder],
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
				0,                                                 -- [IsSubscriber]
				P.[MapperID],                                              -- [PersonsMapperID]
				D.[MapperID],                                           -- [DependentsMapperID]
				D.[MapperID],                                                     -- [MapperID]
				D.[DependentsID],                                                 -- [DependentsID]
				-- P.[RecType],                                                      -- [RecType]
				P.[SSN],                                                      -- [PartSSN]
				D.[SSN],                                                          -- [SSN]
				D.[LastName],                                                        -- [LName]
				D.[FirstName],                                                        -- [FName]
				D.[MiddleName],                                                           -- [MI]
				D.[Address],                                                      -- [Street1]
				D.[Address2],                                                      -- [Street2]
				D.[City],                                                      -- [City]
				D.[State],                                                      -- [State]
				D.[Zip],                                                      -- [Zip]
				D.[eeDependentRelationID],                                                         -- [Relt]
				D.[eeGenderID],                                                       -- [Gender]
				-- P.[Reserved14],                              -- [Reserved14]
				D.[DateOfBirth],                                                          -- [DOB]
				D.[Country],                                                  -- [CountryCode]
				-- P.[Reserved17],                                                   -- [Reserved17]
/*				[MedCov] = 
					CASE
						WHEN CP.[EmployerKey] = '1' THEN 
							CASE
								WHEN PDCC.[CoverageEndDate] IS NULL OR 
										PDCC.[CoverageEndDate] > PDCC.[EventDate] THEN 'Y'
								ELSE 'N'
							END
						ELSE 'N'
					END,                                                       		-- [MedCov]
				[DentCov] = 
					CASE
						WHEN CP.[EmployerKey] = '2' THEN 
							CASE
								WHEN PDCC.[CoverageEndDate] IS NULL OR 
										PDCC.[CoverageEndDate] > PDCC.[EventDate] THEN 'Y'
								ELSE 'N'
							END
						ELSE 'N'
					END,                                                       		-- [DentCov]
				-- P.[VisCov],                                                       -- [VisCov]
				-- P.[HrngCov],                                                      -- [HrngCov]
				-- P.[PresCov],                                                      -- [PresCov]
				[OthCov] = 
					CASE
						WHEN CP.[EmployerKey] = '4' THEN 
							CASE
								WHEN PDCC.[CoverageEndDate] IS NULL OR 
										PDCC.[CoverageEndDate] > PDCC.[EventDate] THEN 'Y'
								ELSE 'N'
							END
						ELSE 'N'
					END,                                                       		-- [OthCov]
				-- P.[Reserved24],                                                   -- [Reserved24]
				-- P.[WaitBeginDt],                                                  -- [WaitBeginDt]
				-- DC.[EventDate],                                                     -- [MedCovDt]
				-- P.[Reserved27],                                                   -- [Reserved27]
				-- P.[Filler28],                                                     -- [Filler28]
				[TableRecordIDMedicalUHC] =
					CASE
						WHEN CP.[EmployerKey] = '1' THEN PDCC.[TableRecordID]
						ELSE NULL
					END,                                                       -- [TableRecordIDMedicalUHC]
				[TableRecordIDDental] =
					CASE
						WHEN CP.[EmployerKey] = '2' THEN PDCC.[TableRecordID]
						ELSE NULL
					END,                                                       -- [TableRecordIDDental]
				[TableRecordIDAetna] =
					CASE
						WHEN CP.[EmployerKey] = '4' THEN PDCC.[TableRecordID]
						ELSE NULL
					END,                                                       -- [TableRecordIDAetna]
				[TableRecordIDFSA] =
					CASE
						WHEN CP.[EmployerKey] = '19' THEN PDCC.[TableRecordID]
						ELSE NULL
					END,                                                       -- [TableRecordIDFSA]
				-- P.[ProductBAFFCode],                                              -- [ProductBAFFCode]
				[ProductBAFFCode1] =
					CASE
						WHEN CP.[EmployerKey] = '1' THEN CP.[EmployerKey]
						ELSE NULL
					END,                                                       -- [ProductBAFFCode1]
				[ProductBAFFCode2] =
					CASE
						WHEN CP.[EmployerKey] = '2' THEN CP.[EmployerKey]
						ELSE NULL
					END,                                                       -- [ProductBAFFCode2]
				[ProductBAFFCode4] =
					CASE
						WHEN CP.[EmployerKey] = '4' THEN CP.[EmployerKey]
						ELSE NULL
					END,                                                       -- [ProductBAFFCode4]
				[ProductBAFFCode19] =
					CASE
						WHEN CP.[EmployerKey] = '10' THEN CP.[EmployerKey]
						ELSE NULL
					END,                                                       -- [ProductBAFFCode19]
				-- P.[OptionBAFFCode],                                               -- [OptionBAFFCode]
				[OptionBAFFCode1] =
					CASE
						WHEN CP.[EmployerKey] = '1' THEN CO.[EmployerKey]
						ELSE NULL
					END,                                                       -- [OptionBAFFCode1]
				[OptionBAFFCode2] =
					CASE
						WHEN CP.[EmployerKey] = '2' THEN CO.[EmployerKey]
						ELSE NULL
					END,                                                       -- [OptionBAFFCode2]
				[OptionBAFFCode4] =
					CASE
						WHEN CP.[EmployerKey] = '4' THEN CO.[EmployerKey]
						ELSE NULL
					END,                                                       -- [OptionBAFFCode4]
				[OptionBAFFCode19] =
					CASE
						WHEN CP.[EmployerKey] = '19' THEN CO.[EmployerKey]
						ELSE NULL
					END,                                                       -- [OptionBAFFCode19]
				-- P.[CoverageLevelBAFFCode],                                        -- [CoverageLevelBAFFCode]
				[CoverageLevelBAFFCode1] =
					CASE
						WHEN CP.[EmployerKey] = '1' THEN PC.[eeCoverageLevelsID]
						ELSE NULL
					END,                                                       -- [CoverageLevelBAFFCode1]
				[CoverageLevelBAFFCode2] =
					CASE
						WHEN CP.[EmployerKey] = '2' THEN PC.[eeCoverageLevelsID]
						ELSE NULL
					END,                                                       -- [CoverageLevelBAFFCode2]
				[CoverageLevelBAFFCode4] =
					CASE
						WHEN CP.[EmployerKey] = '4' THEN PC.[eeCoverageLevelsID]
						ELSE NULL
					END,                                                       -- [CoverageLevelBAFFCode4]
				[CoverageLevelBAFFCode19] =
					CASE
						WHEN CP.[EmployerKey] = '19' THEN PC.[eeCoverageLevelsID]
						ELSE NULL
					END,                                                       -- [CoverageLevelBAFFCode19]
*/				CAST(PDCC.[eeEventsID] AS varchar),                                        -- [AdditionalInformation]
/*				-- P.[CampusProductsID],                                             -- [CampusProductsID]
				[CampusProductsID1] =
					CASE
						WHEN CP.[EmployerKey] = '1' THEN PC.[ProductsID]
						ELSE NULL
					END,                                                       -- [CampusProductsID1]
				[CampusProductsID2] =
					CASE
						WHEN CP.[EmployerKey] = '2' THEN PC.[ProductsID]
						ELSE NULL
					END,                                                       -- [CampusProductsID2]
				[CampusProductsID4] =
					CASE
						WHEN CP.[EmployerKey] = '4' THEN PC.[ProductsID]
						ELSE NULL
					END,                                                       -- [CampusProductsID4]
				[CampusProductsID19] =
					CASE
						WHEN CP.[EmployerKey] = '19' THEN PC.[ProductsID]
						ELSE NULL
					END,                                                       -- [CampusProductsID19]
				-- P.[CampusOptionsID],                                              -- [CampusOptionsID]
				[CampusOptionsID1] =
					CASE
						WHEN CP.[EmployerKey] = '1' THEN PC.[OptionsID]
						ELSE NULL
					END,                                                       -- [CampusOptionsID1]
				[CampusOptionsID2] =
					CASE
						WHEN CP.[EmployerKey] = '2' THEN PC.[OptionsID]
						ELSE NULL
					END,                                                       -- [CampusOptionsID2]
				[CampusOptionsID4] =
					CASE
						WHEN CP.[EmployerKey] = '4' THEN PC.[OptionsID]
						ELSE NULL
					END,                                                       -- [CampusOptionsID4]
				[CampusOptionsID19] =
					CASE
						WHEN CP.[EmployerKey] = '19' THEN PC.[OptionsID]
						ELSE NULL
					END,                                                       -- [CampusOptionsID19]
				-- P.[CampuseeCoverageLevelsID],                                     -- [CampuseeCoverageLevelsID]
				[CampuseeCoverageLevelsID1] =
					CASE
						WHEN CP.[EmployerKey] = '1' THEN PC.[eeCoverageLevelsID]
						ELSE NULL
					END,                                                       -- [CoverageLevelBAFFCode1]
				[CampuseeCoverageLevelsID2] =
					CASE
						WHEN CP.[EmployerKey] = '2' THEN PC.[eeCoverageLevelsID]
						ELSE NULL
					END,                                                       -- [CoverageLevelBAFFCode2]
				[CampuseeCoverageLevelsID4] =
					CASE
						WHEN CP.[EmployerKey] = '4' THEN PC.[eeCoverageLevelsID]
						ELSE NULL
					END,                                                       -- [CoverageLevelBAFFCode4]
				[CampuseeCoverageLevelsID19] =
					CASE
						WHEN CP.[EmployerKey] = '19' THEN PC.[eeCoverageLevelsID]
						ELSE NULL
					END,                                                       -- [CoverageLevelBAFFCode19]
				[CoverageEndDate1] =
					CASE
						WHEN CP.[EmployerKey] = '1' THEN PDCC.[CoverageEndDate]
						ELSE NULL
					END,                                                       -- [CoverageEndDate1]
				[CoverageEndDate2] =
					CASE
						WHEN CP.[EmployerKey] = '2' THEN PDCC.[CoverageEndDate]
						ELSE NULL
					END,                                                       -- [CoverageEndDate2]
				[CoverageEndDate4] =
					CASE
						WHEN CP.[EmployerKey] = '4' THEN PDCC.[CoverageEndDate]
						ELSE NULL
					END,                                                       -- [CoverageEndDate4]
				[CoverageEndDate19] =
					CASE
						WHEN CP.[EmployerKey] = '19' THEN PDCC.[CoverageEndDate]
						ELSE NULL
					END,                                                       -- [CoverageEndDate19]
*/				PDCC.[EventDate],													-- [EventDate],
				-- P.[ProcessOrder],                                                 -- [ProcessOrder]
				1,                                                -- [IncludeInFile]
				1,                                                  -- [ArchiveData]
				NULL,                                                           -- [ErrorFlag]
				'COD'                                                           -- [ActionFlag]
		FROM 	Persons50 P 
				INNER JOIN Dependents50 					AS D 	ON  D.[PersonsID] 				= P.[PersonsID]
																	AND	D.[mapJobsID] 				= @intJobsID
				INNER JOIN PersonDependentCobraCoverage45 	AS PDCC	ON 	PDCC.[PersonsID] 			= P.[PersonsID]
																	-- AND PDCC.[DependentsID] 		= D.[DependentsID]
																	AND	PDCC.[mapJobsID] 			= @intJobsID
				INNER JOIN PersonCoverage50 				AS PC	ON 	PC.[PersonsID] 				= P.[PersonsID]
																	AND	PC.[PersonsID] 				= PDCC.[PersonsID]
																	AND PC.[ProductsID] 			= PDCC.[ProductsID]
																	-- AND PC.[OptionsID] 				= PDCC.[OptionsID]
				INNER JOIN camEmployersLocation 			AS EL 	ON 	EL.[EmployersLocationID] 	= P.[EmployersLocationID]
				INNER JOIN camProducts 						AS CP 	ON 	CP.[ProductsID] 			= PDCC.[ProductsID]
				INNER JOIN camOptions 						AS CO	ON 	CO.[ProductsID] 			= PDCC.[ProductsID]
																	AND CO.[OptionsID] 				= PDCC.[OptionsID]
				INNER JOIN DependentCoverage50 				AS DC 	ON 	DC.[DependentsID] 			= D.[DependentsID]
																	AND DC.[PersonsCoverageID] 		= PC.[PersonsCoverageID]
																	AND DC.[mapJobsID] 				= @intJobsID
																	AND	DC.[eeEventID] 				= PDCC.[eeEventsID]	--CCR Added More Join to force strict on same event
																	AND	DC.[EventDate] 				= PDCC.[EventDate]
				INNER JOIN cameeDependentRelation 			AS DR	ON 	DR.[eeDependentRelationID] 	= D.[eeDependentRelationID]
		WHERE	P.[mapJobsID] = @intJobsID
		AND		ISNULL(DC.[CoverageBeginDate], '') != ISNULL(PDCC.[CoverageEndDate], '')
		AND		CAST(PDCC.[CoverageEndDate] AS datetime) >= (DateAdd(d,-30,(CAST(CP.[ProductPlanStartDate] AS datetime))))
		AND		CP.[EmployerKey] IN ('1', '2', '4', '19', '73')					-- 1 	== Medical UHC
																				-- 2 	== Dental
																				-- 4 	== Medical Aetna
																				-- 19 	== HealthCare FSA
																				-- 73 	== Dental Union
		AND		CO.[OptOutFlag] = 0
		AND 	EL.[LocationFlag] = 0											-- Excluding Test Locations
		AND		D.[MapperID] NOT IN
				(
					SELECT	[DependentsMapperID]
					FROM	DataOutFBOHolmanC07CeridianCOBRADependent
					WHERE	[mapJobsID] = @intJobsID
					AND		[DependentsMapperID] IS NOT NULL
				)
		AND		D.[DependentsID] NOT IN
				(
					SELECT	[DependentsID]
					FROM	PersonDependentCobraCoverage45
					WHERE	[PersonsID] = D.[PersonsID]
					AND		[DependentsID] IS NOT NULL
				)
		AND		PDCC.[eeEventsID] = 37											-- 37	== Status To Death
		)


IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 6
		GOTO 	ERRORHANDLER
	END


/************************************************************
		Insert the DEPENDENT Data into  -- DataOutFBOHolmanC07CeridianCOBRADependent --
		New Hires
************************************************************/
INSERT	INTO DataOutFBOHolmanC07CeridianCOBRADependent(
		[mapEmployersID],
		[mapJobsID],
		[mapFileLoadLogID],
		-- [RecordID],
		[PersonsID],
		[SubscriberMapperID],
		[IsSubscriber],
		[PersonsMapperID],
		[DependentsMapperID],
		[MapperID],
		[DependentsID],
		-- [RecType],
		[PartSSN],
		[SSN],
		[LName],
		[FName],
		[MI],
		[Street1],
		[Street2],
		[City],
		[ST],
		[Zip],
		[Relt],
		[Gender],
		-- [Reserved14],
		[DOB],
		[CountryCode],
		-- [Reserved17],
/*		[MedCov],
		[DentCov],
		-- [VisCov],
		-- [HrngCov],
		-- [PresCov],
		[OthCov],
		-- [Reserved24],
		-- [WaitBeginDt],
		-- [MedCovDt],
		-- [Reserved27],
		-- [Filler28],
		[TableRecordIDMedicalUHC],
		[TableRecordIDDental],
		[TableRecordIDAetna],
		[TableRecordIDFSA],
		-- [ProductBAFFCode],
		[ProductBAFFCode1],
		[ProductBAFFCode2],
		[ProductBAFFCode4],
		[ProductBAFFCode19],
		-- [OptionBAFFCode],
		[OptionBAFFCode1],
		[OptionBAFFCode2],
		[OptionBAFFCode4],
		[OptionBAFFCode19],
		-- [CoverageLevelBAFFCode],
		[CoverageLevelBAFFCode1],
		[CoverageLevelBAFFCode2],
		[CoverageLevelBAFFCode4],
		[CoverageLevelBAFFCode19],
		-- [AdditionalInformation],
		-- [CampusProductsID],
		[CampusProductsID1],
		[CampusProductsID2],
		[CampusProductsID4],
		[CampusProductsID19],
		-- [CampusOptionsID],
		[CampusOptionsID1],
		[CampusOptionsID2],
		[CampusOptionsID4],
		[CampusOptionsID19],
		-- [CampuseeCoverageLevelsID],
		[CampuseeCoverageLevelsID1],
		[CampuseeCoverageLevelsID2],
		[CampuseeCoverageLevelsID4],
		[CampuseeCoverageLevelsID19],
		[CoverageEndDate1],
		[CoverageEndDate2],
		[CoverageEndDate4],
		[CoverageEndDate19],	
*/		[EventDate],
		-- [ProcessOrder],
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
				0,                                                 -- [IsSubscriber]
				P.[MapperID],                                              -- [PersonsMapperID]
				D.[MapperID],                                           -- [DependentsMapperID]
				D.[MapperID],                                                     -- [MapperID]
				D.[DependentsID],                                                 -- [DependentsID]
				-- P.[RecType],                                                      -- [RecType]
				P.[SSN],                                                      -- [PartSSN]
				D.[SSN],                                                          -- [SSN]
				D.[LastName],                                                        -- [LName]
				D.[FirstName],                                                        -- [FName]
				D.[MiddleName],                                                           -- [MI]
				D.[Address],                                                      -- [Street1]
				D.[Address2],                                                      -- [Street2]
				D.[City],                                             -- [City]
				D.[State],                                                      -- [State]
				D.[Zip],                                                      -- [Zip]
				D.[eeDependentRelationID],                                                         -- [Relt]
				D.[eeGenderID],                                                       -- [Gender]
				-- P.[Reserved14],                                                   -- [Reserved14]
				D.[DateOfBirth],                                                          -- [DOB]
				D.[Country],                                                  -- [CountryCode]
				-- P.[Reserved17],                                                   -- [Reserved17]
/*				[MedCov] = 
					CASE
						WHEN CP.[EmployerKey] = '1' THEN 
							CASE
								WHEN PDCC.[CoverageEndDate] IS NULL OR 
										PDCC.[CoverageEndDate] > PDCC.[EventDate] THEN 'Y'
								ELSE 'N'
							END
						ELSE 'N'
					END,                                                       		-- [MedCov]
				[DentCov] = 
					CASE
						WHEN CP.[EmployerKey] = '2' THEN 
							CASE
								WHEN PDCC.[CoverageEndDate] IS NULL OR 
										PDCC.[CoverageEndDate] > PDCC.[EventDate] THEN 'Y'
								ELSE 'N'
							END
						ELSE 'N'
					END,                                                       		-- [DentCov]
				-- P.[VisCov],                                                       -- [VisCov]
				-- P.[HrngCov],                                                      -- [HrngCov]
				-- P.[PresCov],                                                      -- [PresCov]
				[OthCov] = 
					CASE
						WHEN CP.[EmployerKey] = '4' THEN 
							CASE
								WHEN PDCC.[CoverageEndDate] IS NULL OR 
										PDCC.[CoverageEndDate] > PDCC.[EventDate] THEN 'Y'
								ELSE 'N'
							END
						ELSE 'N'
					END,                                                       		-- [OthCov]
				-- P.[Reserved24],                                                   -- [Reserved24]
				-- P.[WaitBeginDt],                                                  -- [WaitBeginDt]
				-- DC.[EventDate],                                                     -- [MedCovDt]
				-- P.[Reserved27],                                                   -- [Reserved27]
				-- P.[Filler28],                                                     -- [Filler28]
				[TableRecordIDMedicalUHC] =
					CASE
						WHEN CP.[EmployerKey] = '1' THEN PDCC.[TableRecordID]
						ELSE NULL
					END,                                                       -- [TableRecordIDMedicalUHC]
				[TableRecordIDDental] =
					CASE
						WHEN CP.[EmployerKey] = '2' THEN PDCC.[TableRecordID]
						ELSE NULL
					END,                                                       -- [TableRecordIDDental]
				[TableRecordIDAetna] =
					CASE
						WHEN CP.[EmployerKey] = '4' THEN PDCC.[TableRecordID]
						ELSE NULL
					END,                                                       -- [TableRecordIDAetna]
				[TableRecordIDFSA] =
					CASE
						WHEN CP.[EmployerKey] = '19' THEN PDCC.[TableRecordID]
						ELSE NULL
					END,                                                       -- [TableRecordIDFSA]
				-- P.[ProductBAFFCode],                                              -- [ProductBAFFCode]
				[ProductBAFFCode1] =
					CASE
						WHEN CP.[EmployerKey] = '1' THEN CP.[EmployerKey]
						ELSE NULL
					END,                                                       -- [ProductBAFFCode1]
				[ProductBAFFCode2] =
					CASE
						WHEN CP.[EmployerKey] = '2' THEN CP.[EmployerKey]
						ELSE NULL
					END,                                                       -- [ProductBAFFCode2]
				[ProductBAFFCode4] =
					CASE
						WHEN CP.[EmployerKey] = '4' THEN CP.[EmployerKey]
						ELSE NULL
					END,                                                       -- [ProductBAFFCode4]
				[ProductBAFFCode19] =
					CASE
						WHEN CP.[EmployerKey] = '10' THEN CP.[EmployerKey]
						ELSE NULL
					END,                                                       -- [ProductBAFFCode19]
				-- P.[OptionBAFFCode],                                               -- [OptionBAFFCode]
				[OptionBAFFCode1] =
					CASE
						WHEN CP.[EmployerKey] = '1' THEN CO.[EmployerKey]
						ELSE NULL
					END,                                                       -- [OptionBAFFCode1]
				[OptionBAFFCode2] =
					CASE
						WHEN CP.[EmployerKey] = '2' THEN CO.[EmployerKey]
						ELSE NULL
					END,                                                       -- [OptionBAFFCode2]
				[OptionBAFFCode4] =
					CASE
						WHEN CP.[EmployerKey] = '4' THEN CO.[EmployerKey]
						ELSE NULL
					END,                                                       -- [OptionBAFFCode4]
				[OptionBAFFCode19] =
					CASE
						WHEN CP.[EmployerKey] = '19' THEN CO.[EmployerKey]
						ELSE NULL
					END,                                                       -- [OptionBAFFCode19]
				-- P.[CoverageLevelBAFFCode],                                        -- [CoverageLevelBAFFCode]
				[CoverageLevelBAFFCode1] =
					CASE
						WHEN CP.[EmployerKey] = '1' THEN PC.[eeCoverageLevelsID]
						ELSE NULL
					END,                                                       -- [CoverageLevelBAFFCode1]
				[CoverageLevelBAFFCode2] =
					CASE
						WHEN CP.[EmployerKey] = '2' THEN PC.[eeCoverageLevelsID]
						ELSE NULL
					END,                                                       -- [CoverageLevelBAFFCode2]
				[CoverageLevelBAFFCode4] =
					CASE
						WHEN CP.[EmployerKey] = '4' THEN PC.[eeCoverageLevelsID]
						ELSE NULL
					END,                                                       -- [CoverageLevelBAFFCode4]
				[CoverageLevelBAFFCode19] =
					CASE
						WHEN CP.[EmployerKey] = '19' THEN PC.[eeCoverageLevelsID]
						ELSE NULL
					END,                                                       -- [CoverageLevelBAFFCode19]
				-- P.[AdditionalInformation],                                        -- [AdditionalInformation]
				-- P.[CampusProductsID],                                             -- [CampusProductsID]
				[CampusProductsID1] =
					CASE
						WHEN CP.[EmployerKey] = '1' THEN PC.[ProductsID]
						ELSE NULL
					END,                                                       -- [CampusProductsID1]
				[CampusProductsID2] =
					CASE
						WHEN CP.[EmployerKey] = '2' THEN PC.[ProductsID]
						ELSE NULL
					END,                                                       -- [CampusProductsID2]
				[CampusProductsID4] =
					CASE
						WHEN CP.[EmployerKey] = '4' THEN PC.[ProductsID]
						ELSE NULL
					END,                                                       -- [CampusProductsID4]
				[CampusProductsID19] =
					CASE
						WHEN CP.[EmployerKey] = '19' THEN PC.[ProductsID]
						ELSE NULL
					END,                                                       -- [CampusProductsID19]
				-- P.[CampusOptionsID],                                              -- [CampusOptionsID]
				[CampusOptionsID1] =
					CASE
						WHEN CP.[EmployerKey] = '1' THEN PC.[OptionsID]
						ELSE NULL
					END,                                                       -- [CampusOptionsID1]
				[CampusOptionsID2] =
					CASE
						WHEN CP.[EmployerKey] = '2' THEN PC.[OptionsID]
						ELSE NULL
					END,                                                       -- [CampusOptionsID2]
				[CampusOptionsID4] =
					CASE
						WHEN CP.[EmployerKey] = '4' THEN PC.[OptionsID]
						ELSE NULL
					END,                                                       -- [CampusOptionsID4]
				[CampusOptionsID19] =
					CASE
						WHEN CP.[EmployerKey] = '19' THEN PC.[OptionsID]
						ELSE NULL
					END,                                                       -- [CampusOptionsID19]
				-- P.[CampuseeCoverageLevelsID],                                     -- [CampuseeCoverageLevelsID]
				[CampuseeCoverageLevelsID1] =
					CASE
						WHEN CP.[EmployerKey] = '1' THEN PC.[eeCoverageLevelsID]
						ELSE NULL
					END,                                                       -- [CoverageLevelBAFFCode1]
				[CampuseeCoverageLevelsID2] =
					CASE
						WHEN CP.[EmployerKey] = '2' THEN PC.[eeCoverageLevelsID]
						ELSE NULL
					END,                                                       -- [CoverageLevelBAFFCode2]
				[CampuseeCoverageLevelsID4] =
					CASE
						WHEN CP.[EmployerKey] = '4' THEN PC.[eeCoverageLevelsID]
						ELSE NULL
					END,                                                       -- [CoverageLevelBAFFCode4]
				[CampuseeCoverageLevelsID19] =
					CASE
						WHEN CP.[EmployerKey] = '19' THEN PC.[eeCoverageLevelsID]
						ELSE NULL
					END,                                                       -- [CoverageLevelBAFFCode19]
				[CoverageEndDate1] =
					CASE
						WHEN CP.[EmployerKey] = '1' THEN PDCC.[CoverageEndDate]
						ELSE NULL
					END,                                                       -- [CoverageEndDate1]
				[CoverageEndDate2] =
					CASE
						WHEN CP.[EmployerKey] = '2' THEN PDCC.[CoverageEndDate]
						ELSE NULL
					END,                                                       -- [CoverageEndDate2]
				[CoverageEndDate4] =
					CASE
						WHEN CP.[EmployerKey] = '4' THEN PDCC.[CoverageEndDate]
						ELSE NULL
					END,                                                       -- [CoverageEndDate4]
				[CoverageEndDate19] =
					CASE
						WHEN CP.[EmployerKey] = '19' THEN PDCC.[CoverageEndDate]
						ELSE NULL
					END,                                                       -- [CoverageEndDate19]
*/				DC.[EventDate],													-- [EventDate],
				-- P.[ProcessOrder],                                                 -- [ProcessOrder]
				1,                                                -- [IncludeInFile]
				1,                                                  -- [ArchiveData]
				NULL,                                                           -- [ErrorFlag]
				'NH'                                                            -- [ActionFlag]
		FROM 	Persons50 P 
				INNER JOIN Dependents50 					AS D 	ON  D.[PersonsID] 				= P.[PersonsID]
																	AND	D.[mapJobsID] 				= @intJobsID
				INNER JOIN PersonCoverage50 				AS PC	ON 	PC.[PersonsID] 				= P.[PersonsID]
				INNER JOIN camEmployersLocation 			AS EL 	ON 	EL.[EmployersLocationID] 	= P.[EmployersLocationID]
				INNER JOIN camProducts 						AS CP 	ON 	CP.[ProductsID] 			= PC.[ProductsID]
				INNER JOIN camOptions 						AS CO	ON 	CO.[ProductsID] 			= PC.[ProductsID]
																	AND CO.[OptionsID] 				= PC.[OptionsID]
				INNER JOIN DependentCoverage50 				AS DC 	ON 	DC.[DependentsID] 			= D.[DependentsID]
																	AND DC.[PersonsCoverageID] 		= PC.[PersonsCoverageID]
																	AND DC.[mapJobsID] 				= @intJobsID
				INNER JOIN cameeDependentRelation 			AS DR	ON 	DR.[eeDependentRelationID] 	= D.[eeDependentRelationID]
		WHERE	P.[mapJobsID] = @intJobsID
		AND		ISNULL(DC.[CoverageBeginDate], '') != ISNULL(PC.[CoverageEndDate], '')
		AND		(
					PC.[CoverageEndDate] IS NULL OR
					CAST(PC.[CoverageEndDate] AS datetime) >= (DateAdd(d,-30,(CAST(CP.[ProductPlanStartDate] AS datetime))))
				)
		AND		CP.[EmployerKey] IN ('1', '2', '4', '19', '73')					-- 1 	== Medical UHC
																				-- 2 	== Dental
																				-- 4 	== Medical Aetna
																				-- 19 	== HealthCare FSA
																				-- 73 	== Dental Union
		AND		CO.[OptOutFlag] = 0
		AND 	EL.[LocationFlag] = 0											-- Excluding Test Locations
		AND		PC.[eeEventID] IN (1, 34) 										-- 1	==	New Hires
		AND		D.[MapperID] NOT IN
				(
					SELECT	[DependentsMapperID]
					FROM	DataOutFBOHolmanC07CeridianCOBRADependent
					WHERE	[mapJobsID] = @intJobsID
					AND		[DependentsMapperID] IS NOT NULL
				)
		)


IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 6
		GOTO 	ERRORHANDLER
	END


/************************************************************
		Update data for Medical UHC - COBRA
************************************************************/
UPDATE	DOD
SET		[TableRecordIDMedicalUHC] = PDCC.[TableRecordID],                       -- [TableRecordIDMedicalUHC]
		[ProductBAFFCode1] = CP.[EmployerKey],                                  -- [ProductBAFFCode1]
		[OptionBAFFCode1] = CO.[EmployerKey],                                   -- [OptionBAFFCode1]
		[CoverageLevelBAFFCode1] = PC.[eeCoverageLevelsID],                     -- [CoverageLevelBAFFCode1]
		[CampusProductsID1] = PC.[ProductsID],                                  -- [CampusProductsID1]
		[CampusOptionsID1] = PC.[OptionsID],                                    -- [CampusOptionsID1]
		[CampuseeCoverageLevelsID1] = PC.[eeCoverageLevelsID],                  -- [CoverageLevelBAFFCode1]
		[CoverageEndDate1] = PDCC.[CoverageEndDate]                            	-- [CoverageEndDate1]
FROM 	DataOutFBOHolmanC07CeridianCOBRADependent AS DOD 
		INNER JOIN Dependents50 					AS D 	ON  D.[MapperID] 				= DOD.[DependentsMapperID]
		INNER JOIN PersonDependentCobraCoverage45 	AS PDCC	ON 	PDCC.[PersonsID] 			= DOD.[PersonsID]
															AND PDCC.[DependentsID] 		= D.[DependentsID]
		INNER JOIN PersonCoverage50 				AS PC	ON 	PC.[PersonsID] 				= PDCC.[PersonsID]
															AND	PC.[PersonsID] 				= PDCC.[PersonsID]
															AND PC.[ProductsID] 			= PDCC.[ProductsID]
															-- AND PC.[OptionsID] 				= PDCC.[OptionsID]
		INNER JOIN camProducts 						AS CP 	ON 	CP.[ProductsID] 			= PDCC.[ProductsID]
		INNER JOIN camOptions 						AS CO	ON 	CO.[ProductsID] 			= PDCC.[ProductsID]
															AND CO.[OptionsID] 				= PDCC.[OptionsID]
		INNER JOIN DependentCoverage50 				AS DC 	ON 	DC.[DependentsID] 			= D.[DependentsID]
															AND DC.[PersonsCoverageID] 		= PC.[PersonsCoverageID]
															AND	DC.[eeEventID] 				= PDCC.[eeEventsID]	--CCR Added More Join to force strict on same event
															AND	DC.[EventDate] 				= PDCC.[EventDate]
WHERE	DOD.[mapJobsID] = @intJobsID
AND		DOD.[ActionFlag] = 'CO'
AND		CP.[EmployerKey] = '1'													-- 1 	== Medical UHC
AND		CO.[OptOutFlag] = 0


UPDATE	DOD
SET		[ProductBAFFCode1] = CP.[EmployerKey],                                  -- [ProductBAFFCode1]
		[OptionBAFFCode1] = CO.[EmployerKey],                                   -- [OptionBAFFCode1]
		[CoverageLevelBAFFCode1] = PC.[eeCoverageLevelsID],                     -- [CoverageLevelBAFFCode1]
		[CampusProductsID1] = PC.[ProductsID],                                  -- [CampusProductsID1]
		[CampusOptionsID1] = PC.[OptionsID],                                    -- [CampusOptionsID1]
		[CampuseeCoverageLevelsID1] = PC.[eeCoverageLevelsID],                  -- [CoverageLevelBAFFCode1]
		[CoverageEndDate1] = DC.[CoverageEndDate]                            	-- [CoverageEndDate1]
FROM 	DataOutFBOHolmanC07CeridianCOBRADependent AS DOD 
		INNER JOIN Dependents50 					AS D 	ON  D.[MapperID] 				= DOD.[DependentsMapperID]
		INNER JOIN PersonCoverage50 				AS PC	ON 	PC.[PersonsID] 				= DOD.[PersonsID]
		INNER JOIN camProducts 						AS CP 	ON 	CP.[ProductsID] 			= PC.[ProductsID]
		INNER JOIN camOptions 						AS CO	ON 	CO.[ProductsID] 			= PC.[ProductsID]
															AND CO.[OptionsID] 				= PC.[OptionsID]
		INNER JOIN DependentCoverage50 				AS DC 	ON 	DC.[DependentsID] 			= D.[DependentsID]
															AND DC.[PersonsCoverageID] 		= PC.[PersonsCoverageID]
WHERE	DOD.[mapJobsID] = @intJobsID
AND		DOD.[ActionFlag] IN ('COD', 'COT')
AND		CP.[EmployerKey] = '1'													-- 1 	== Medical UHC
AND		CO.[OptOutFlag] = 0


UPDATE	DOD
SET		[ProductBAFFCode1] = CP.[EmployerKey],                                  -- [ProductBAFFCode1]
		[OptionBAFFCode1] = CO.[EmployerKey],                                   -- [OptionBAFFCode1]
		[CoverageLevelBAFFCode1] = PC.[eeCoverageLevelsID],    -- [CoverageLevelBAFFCode1]
		[CampusProductsID1] = PC.[ProductsID],                                  -- [CampusProductsID1]
		[CampusOptionsID1] = PC.[OptionsID],                                    -- [CampusOptionsID1]
		[CampuseeCoverageLevelsID1] = PC.[eeCoverageLevelsID],                  -- [CoverageLevelBAFFCode1]
		[CoverageEndDate1] = PC.[CoverageEndDate]                            	-- [CoverageEndDate1]
FROM 	DataOutFBOHolmanC07CeridianCOBRADependent 	AS DOD 
		INNER JOIN PersonCoverage50 				AS PC	ON 	PC.[PersonsID] 		= DOD.[PersonsID]
		INNER JOIN camProducts 						AS CP 	ON 	CP.[ProductsID] 	= PC.[ProductsID]
		INNER JOIN camOptions 						AS CO	ON 	CO.[ProductsID] 	= PC.[ProductsID]
															AND CO.[OptionsID] 		= PC.[OptionsID]
		INNER JOIN Dependents50						AS D	ON	D.[MapperID]			= 	DOD.[DependentsMapperID]
		INNER JOIN DependentCoverage50				AS DC	ON	DC.[DependentsID]		= 	D.[DependentsID]
															AND	DC.[PersonsCoverageID]	=	PC.[PersonsCoverageID]

WHERE	DOD.[mapJobsID] = @intJobsID
AND		DOD.[ActionFlag] = 'NH'
AND		CP.[EmployerKey] = '1'											-- 1 	== Medical UHC
AND		CO.[OptOutFlag] = 0


UPDATE	DOD
SET		[MedCov] = 
			CASE
				WHEN 	(
							[CoverageEndDate1] IS NULL OR 
							CAST([CoverageEndDate1] AS datetime) >= CAST([EventDate] AS datetime)
						) 	AND
						(
							[OptionBAFFCode1] IS NOT NULL AND
							[OptionBAFFCode1] != '99'
						)
						THEN 'Y'
				ELSE 	'N'
			END                                            					-- [DentCov]
FROM 	DataOutFBOHolmanC07CeridianCOBRADependent AS DOD 
WHERE	DOD.[mapJobsID] = @intJobsID
AND		DOD.[ProductBAFFCode1] IS NOT NULL


/************************************************************
		Update data for Medical Aetna - COBRA
************************************************************/
UPDATE	DOD
SET		[TableRecordIDMedicalAetna] = PDCC.[TableRecordID],                     -- [TableRecordIDMedicalAetna]
		[ProductBAFFCode4] = CP.[EmployerKey],                                  -- [ProductBAFFCode4]
		[OptionBAFFCode4] = CO.[EmployerKey],                                   -- [OptionBAFFCode4]
		[CoverageLevelBAFFCode4] = PC.[eeCoverageLevelsID],                     -- [CoverageLevelBAFFCode4]
		[CampusProductsID4] = PC.[ProductsID],                                  -- [CampusProductsID4]
		[CampusOptionsID4] = PC.[OptionsID],                                    -- [CampusOptionsID4]
		[CampuseeCoverageLevelsID4] = PC.[eeCoverageLevelsID],                  -- [CoverageLevelBAFFCode4]
		[CoverageEndDate4] = PDCC.[CoverageEndDate]                            	-- [CoverageEndDate4]
FROM 	DataOutFBOHolmanC07CeridianCOBRADependent AS DOD 
		INNER JOIN Dependents50 					AS D 	ON  D.[MapperID] 				= DOD.[DependentsMapperID]
		INNER JOIN PersonDependentCobraCoverage45 	AS PDCC	ON 	PDCC.[PersonsID] 			= DOD.[PersonsID]
															AND PDCC.[DependentsID] 		= D.[DependentsID]
		INNER JOIN PersonCoverage50 				AS PC	ON 	PC.[PersonsID] 				= PDCC.[PersonsID]
															AND	PC.[PersonsID] 				= PDCC.[PersonsID]
															AND PC.[ProductsID] 			= PDCC.[ProductsID]
															-- AND PC.[OptionsID] 				= PDCC.[OptionsID]
		INNER JOIN camProducts 						AS CP 	ON 	CP.[ProductsID] 			= PDCC.[ProductsID]
		INNER JOIN camOptions 						AS CO	ON 	CO.[ProductsID] 			= PDCC.[ProductsID]
															AND CO.[OptionsID] 				= PDCC.[OptionsID]
		INNER JOIN DependentCoverage50 				AS DC 	ON 	DC.[DependentsID] 			= D.[DependentsID]
															AND DC.[PersonsCoverageID] 		= PC.[PersonsCoverageID]
															AND	DC.[eeEventID] 				= PDCC.[eeEventsID]	--CCR Added More Join to force strict on same event
															AND	DC.[EventDate] 				= PDCC.[EventDate]
WHERE	DOD.[mapJobsID] = @intJobsID
AND		DOD.[ActionFlag] = 'CO'
AND		CP.[EmployerKey] = '4'													-- 4 	== Medical Aetna
AND		CO.[OptOutFlag] = 0


UPDATE	DOD
SET		[ProductBAFFCode4] = CP.[EmployerKey],                  -- [ProductBAFFCode1]
		[OptionBAFFCode4] = CO.[EmployerKey],                                   -- [OptionBAFFCode1]
		[CoverageLevelBAFFCode4] = PC.[eeCoverageLevelsID],                     -- [CoverageLevelBAFFCode1]
		[CampusProductsID4] = PC.[ProductsID],                                  -- [CampusProductsID1]
		[CampusOptionsID4] = PC.[OptionsID],                                    -- [CampusOptionsID1]
		[CampuseeCoverageLevelsID4] = PC.[eeCoverageLevelsID],                  -- [CoverageLevelBAFFCode1]
		[CoverageEndDate4] = DC.[CoverageEndDate]                            	-- [CoverageEndDate1]
FROM 	DataOutFBOHolmanC07CeridianCOBRADependent AS DOD 
		INNER JOIN Dependents50 					AS D 	ON  D.[MapperID] 				= DOD.[DependentsMapperID]
		INNER JOIN PersonCoverage50 				AS PC	ON 	PC.[PersonsID] 				= DOD.[PersonsID]
		INNER JOIN camProducts 						AS CP 	ON 	CP.[ProductsID] 			= PC.[ProductsID]
		INNER JOIN camOptions 						AS CO	ON 	CO.[ProductsID] 			= PC.[ProductsID]
															AND CO.[OptionsID] 				= PC.[OptionsID]
		INNER JOIN DependentCoverage50 				AS DC 	ON 	DC.[DependentsID] 			= D.[DependentsID]
															AND DC.[PersonsCoverageID] 		= PC.[PersonsCoverageID]
WHERE	DOD.[mapJobsID] = @intJobsID
AND		DOD.[ActionFlag] IN ('COD', 'COT')
AND		CP.[EmployerKey] = '4'													-- 4 	== Medical Aetna
AND		CO.[OptOutFlag] = 0


UPDATE	DOD
SET		[ProductBAFFCode4] = CP.[EmployerKey],                                  -- [ProductBAFFCode4]
		[OptionBAFFCode4] = CO.[EmployerKey],                                   -- [OptionBAFFCode4]
		[CoverageLevelBAFFCode4] = PC.[eeCoverageLevelsID],                     -- [CoverageLevelBAFFCode4]
		[CampusProductsID4] = PC.[ProductsID],                                  -- [CampusProductsID4]
		[CampusOptionsID4] = PC.[OptionsID],                                    -- [CampusOptionsID4]
		[CampuseeCoverageLevelsID4] = PC.[eeCoverageLevelsID],                  -- [CoverageLevelBAFFCode4]
		[CoverageEndDate4] = PC.[CoverageEndDate]                            	-- [CoverageEndDate4]
FROM 	DataOutFBOHolmanC07CeridianCOBRADependent AS DOD 
		INNER JOIN PersonCoverage50 				AS PC	ON 	PC.[PersonsID] 		= DOD.[PersonsID]
		INNER JOIN camProducts 						AS CP 	ON 	CP.[ProductsID] 	= PC.[ProductsID]
		INNER JOIN camOptions 						AS CO	ON 	CO.[ProductsID] 	= PC.[ProductsID]
															AND CO.[OptionsID] 		= PC.[OptionsID]
		INNER JOIN Dependents50						AS D	ON	D.[MapperID]			= 	DOD.[DependentsMapperID]
		INNER JOIN DependentCoverage50				AS DC	ON	DC.[DependentsID]		= 	D.[DependentsID]
															AND	DC.[PersonsCoverageID]	=	PC.[PersonsCoverageID]
WHERE	DOD.[mapJobsID] = @intJobsID
AND		DOD.[ActionFlag] = 'NH'
AND		CP.[EmployerKey] = '4'													-- 4 	== Medical Aetna
AND		CO.[OptOutFlag] = 0


UPDATE	DOD
SET		[MedCov] = 
			CASE
				WHEN 	(
							[CoverageEndDate4] IS NULL OR 
							CAST([CoverageEndDate4] AS datetime) >= CAST([EventDate] AS datetime)
						) 	AND
						(
							[OptionBAFFCode4] IS NOT NULL AND
							[OptionBAFFCode4] != '99'
						)
						THEN 'Y'
				ELSE 	'N'
			END,                                            					-- [MedCov]
		[OthCov] = 
			CASE
				WHEN 	(
							[CoverageEndDate4] IS NULL OR 
							CAST([CoverageEndDate4] AS datetime) >= CAST([EventDate] AS datetime)
						) 	AND
						(
							[OptionBAFFCode4] IS NOT NULL AND
							[OptionBAFFCode4] != '99'
						)
						THEN 'Y'
				ELSE 	'N'
			END                                           						-- [OthCov]
FROM 	DataOutFBOHolmanC07CeridianCOBRADependent AS DOD 
WHERE	DOD.[mapJobsID] = @intJobsID
AND		DOD.[ProductBAFFCode4] IS NOT NULL


/************************************************************
		Update data for Dental - COBRA
************************************************************/
UPDATE	DOD
SET		[TableRecordIDDental] = PDCC.[TableRecordID],                    		-- [TableRecordIDDental]
		[ProductBAFFCode2] = CP.[EmployerKey],                                  -- [ProductBAFFCode2]
		[OptionBAFFCode2] = CO.[EmployerKey],                                   -- [OptionBAFFCode2]
		[CoverageLevelBAFFCode2] = PC.[eeCoverageLevelsID],                     -- [CoverageLevelBAFFCode2]
		[CampusProductsID2] = PC.[ProductsID],                                  -- [CampusProductsID2]
		[CampusOptionsID2] = PC.[OptionsID],                                    -- [CampusOptionsID2]
		[CampuseeCoverageLevelsID2] = PC.[eeCoverageLevelsID],                  -- [CoverageLevelBAFFCode2]
		[CoverageEndDate2] = PDCC.[CoverageEndDate]                            	-- [CoverageEndDate2]
FROM 	DataOutFBOHolmanC07CeridianCOBRADependent AS DOD 
		INNER JOIN Dependents50 					AS D 	ON  D.[MapperID] 				= DOD.[DependentsMapperID]
		INNER JOIN PersonDependentCobraCoverage45 	AS PDCC	ON 	PDCC.[PersonsID] 			= DOD.[PersonsID]
															AND PDCC.[DependentsID] 		= D.[DependentsID]
		INNER JOIN PersonCoverage50 				AS PC	ON 	PC.[PersonsID] 				= PDCC.[PersonsID]
															AND	PC.[PersonsID] 				= PDCC.[PersonsID]
															AND PC.[ProductsID] 			= PDCC.[ProductsID]
															-- AND PC.[OptionsID] 				= PDCC.[OptionsID]
		INNER JOIN camProducts 						AS CP 	ON 	CP.[ProductsID] 			= PDCC.[ProductsID]
		INNER JOIN camOptions 						AS CO	ON 	CO.[ProductsID] 			= PDCC.[ProductsID]
															AND CO.[OptionsID] 				= PDCC.[OptionsID]
		INNER JOIN DependentCoverage50 				AS DC 	ON 	DC.[DependentsID] 			= D.[DependentsID]
															AND DC.[PersonsCoverageID] 		= PC.[PersonsCoverageID]
															AND	DC.[eeEventID] 				= PDCC.[eeEventsID]	--CCR Added More Join to force strict on same event
															AND	DC.[EventDate] 				= PDCC.[EventDate]
WHERE	DOD.[mapJobsID] = @intJobsID
AND		DOD.[ActionFlag] = 'CO'
AND		CP.[EmployerKey] = '2'													-- 2 	== Dental
AND		CO.[OptOutFlag] = 0


UPDATE	DOD
SET		[ProductBAFFCode2] = CP.[EmployerKey],                                  -- [ProductBAFFCode1]
		[OptionBAFFCode2] = CO.[EmployerKey],                                   -- [OptionBAFFCode1]
		[CoverageLevelBAFFCode2] = PC.[eeCoverageLevelsID],                     -- [CoverageLevelBAFFCode1]
		[CampusProductsID2] = PC.[ProductsID],                                  -- [CampusProductsID1]
		[CampusOptionsID2] = PC.[OptionsID],                                    -- [CampusOptionsID1]
		[CampuseeCoverageLevelsID2] = PC.[eeCoverageLevelsID],                  -- [CoverageLevelBAFFCode1]
		[CoverageEndDate2] = DC.[CoverageEndDate]                            	-- [CoverageEndDate1]
FROM 	DataOutFBOHolmanC07CeridianCOBRADependent AS DOD 
		INNER JOIN Dependents50 					AS D 	ON  D.[MapperID] 				= DOD.[DependentsMapperID]
		INNER JOIN PersonCoverage50 				AS PC	ON 	PC.[PersonsID] 				= DOD.[PersonsID]
		INNER JOIN camProducts 						AS CP 	ON 	CP.[ProductsID] 			= PC.[ProductsID]
		INNER JOIN camOptions 						AS CO	ON 	CO.[ProductsID] 			= PC.[ProductsID]
															AND CO.[OptionsID] 				= PC.[OptionsID]
		INNER JOIN DependentCoverage50 				AS DC 	ON 	DC.[DependentsID] 			= D.[DependentsID]
															AND DC.[PersonsCoverageID] 		= PC.[PersonsCoverageID]
WHERE	DOD.[mapJobsID] = @intJobsID
AND		DOD.[ActionFlag] IN ('COD', 'COT')
AND		CP.[EmployerKey] = '2'													-- 2 	== Dental
AND		CO.[OptOutFlag] = 0


UPDATE	DOD
SET		[ProductBAFFCode2] = CP.[EmployerKey],                                  -- [ProductBAFFCode2]
		[OptionBAFFCode2] = CO.[EmployerKey],                                   -- [OptionBAFFCode2]
		[CoverageLevelBAFFCode2] = PC.[eeCoverageLevelsID],                     -- [CoverageLevelBAFFCode2]
		[CampusProductsID2] = PC.[ProductsID],                                  -- [CampusProductsID2]
		[CampusOptionsID2] = PC.[OptionsID],                                    -- [CampusOptionsID2]
		[CampuseeCoverageLevelsID2] = PC.[eeCoverageLevelsID],                  -- [CoverageLevelBAFFCode2]
		[CoverageEndDate2] = PC.[CoverageEndDate]                            	-- [CoverageEndDate2]
FROM 	DataOutFBOHolmanC07CeridianCOBRADependent AS DOD 
		INNER JOIN PersonCoverage50 				AS PC	ON 	PC.[PersonsID] 		= DOD.[PersonsID]
		INNER JOIN camProducts 						AS CP 	ON 	CP.[ProductsID] 	= PC.[ProductsID]
		INNER JOIN camOptions 						AS CO	ON 	CO.[ProductsID] 	= PC.[ProductsID]
															AND CO.[OptionsID] 		= PC.[OptionsID]
		INNER JOIN Dependents50						AS D	ON	D.[MapperID]			= 	DOD.[DependentsMapperID]
		INNER JOIN DependentCoverage50				AS DC	ON	DC.[DependentsID]		= 	D.[DependentsID]
															AND	DC.[PersonsCoverageID]	=	PC.[PersonsCoverageID]
WHERE	DOD.[mapJobsID] = @intJobsID
AND		DOD.[ActionFlag] = 'NH'
AND		CP.[EmployerKey] = '2'													-- 2 	== Dental
AND		CO.[OptOutFlag] = 0


UPDATE	DOD
SET		[DentCov] = 
			CASE
				WHEN 	(
							[CoverageEndDate2] IS NULL OR 
							CAST([CoverageEndDate2] AS datetime) >= CAST([EventDate] AS datetime)
						) 	AND
						(
							[OptionBAFFCode2] IS NOT NULL AND
							[OptionBAFFCode2] != '99'
						)
						THEN 'Y'
				ELSE 	'N'
			END                                            					-- [DentCov]
FROM 	DataOutFBOHolmanC07CeridianCOBRADependent AS DOD 
WHERE	DOD.[mapJobsID] = @intJobsID


/************************************************************
		Update data for Dental - COBRA
		Product 73 - Union
************************************************************/
UPDATE	DOD
SET		[TableRecordIDDental] = PDCC.[TableRecordID],                    		-- [TableRecordIDDental]
		[ProductBAFFCode2] = CP.[EmployerKey],                                  -- [ProductBAFFCode2]
		[OptionBAFFCode2] = CO.[EmployerKey],                                   -- [OptionBAFFCode2]
		[CoverageLevelBAFFCode2] = PC.[eeCoverageLevelsID],                     -- [CoverageLevelBAFFCode2]
		[CampusProductsID2] = PC.[ProductsID],                                  -- [CampusProductsID2]
		[CampusOptionsID2] = PC.[OptionsID],                                    -- [CampusOptionsID2]
		[CampuseeCoverageLevelsID2] = PC.[eeCoverageLevelsID],                  -- [CoverageLevelBAFFCode2]
		[CoverageEndDate2] = PDCC.[CoverageEndDate]                            	-- [CoverageEndDate2]
FROM 	DataOutFBOHolmanC07CeridianCOBRADependent AS DOD 
		INNER JOIN Dependents50 					AS D 	ON  D.[MapperID] 				= DOD.[DependentsMapperID]
		INNER JOIN PersonDependentCobraCoverage45 	AS PDCC	ON 	PDCC.[PersonsID] 			= DOD.[PersonsID]
															AND PDCC.[DependentsID] 		= D.[DependentsID]
		INNER JOIN PersonCoverage50 				AS PC	ON 	PC.[PersonsID] 				= PDCC.[PersonsID]
															AND	PC.[PersonsID] 				= PDCC.[PersonsID]
															AND PC.[ProductsID] 			= PDCC.[ProductsID]
															-- AND PC.[OptionsID] 				= PDCC.[OptionsID]
		INNER JOIN camProducts 						AS CP 	ON 	CP.[ProductsID] 			= PDCC.[ProductsID]
		INNER JOIN camOptions 						AS CO	ON 	CO.[ProductsID] 			= PDCC.[ProductsID]
															AND CO.[OptionsID] 				= PDCC.[OptionsID]
		INNER JOIN DependentCoverage50 				AS DC 	ON 	DC.[DependentsID] 			= D.[DependentsID]
															AND DC.[PersonsCoverageID] 		= PC.[PersonsCoverageID]
															AND	DC.[eeEventID] 				= PDCC.[eeEventsID]	--CCR Added More Join to force strict on same event
															AND	DC.[EventDate] 				= PDCC.[EventDate]
WHERE	DOD.[mapJobsID] = @intJobsID
AND		DOD.[ActionFlag] = 'CO'
AND		CP.[EmployerKey] = '73'													-- 2 	== Dental Union
AND		CO.[OptOutFlag] = 0


UPDATE	DOD
SET		[ProductBAFFCode2] = CP.[EmployerKey],                                  -- [ProductBAFFCode1]
		[OptionBAFFCode2] = CO.[EmployerKey],                                   -- [OptionBAFFCode1]
		[CoverageLevelBAFFCode2] = PC.[eeCoverageLevelsID],                     -- [CoverageLevelBAFFCode1]
		[CampusProductsID2] = PC.[ProductsID],                                  -- [CampusProductsID1]
		[CampusOptionsID2] = PC.[OptionsID],                                    -- [CampusOptionsID1]
		[CampuseeCoverageLevelsID2] = PC.[eeCoverageLevelsID],                  -- [CoverageLevelBAFFCode1]
		[CoverageEndDate2] = DC.[CoverageEndDate]                            	-- [CoverageEndDate1]
FROM 	DataOutFBOHolmanC07CeridianCOBRADependent AS DOD 
		INNER JOIN Dependents50 					AS D 	ON  D.[MapperID] 				= DOD.[DependentsMapperID]
		INNER JOIN PersonCoverage50 				AS PC	ON 	PC.[PersonsID] 				= DOD.[PersonsID]
		INNER JOIN camProducts 						AS CP 	ON 	CP.[ProductsID] 			= PC.[ProductsID]
		INNER JOIN camOptions 						AS CO	ON 	CO.[ProductsID] 			= PC.[ProductsID]
															AND CO.[OptionsID] 				= PC.[OptionsID]
		INNER JOIN DependentCoverage50 				AS DC 	ON 	DC.[DependentsID] 			= D.[DependentsID]
															AND DC.[PersonsCoverageID] 		= PC.[PersonsCoverageID]
WHERE	DOD.[mapJobsID] = @intJobsID
AND		DOD.[ActionFlag] IN ('COD', 'COT')
AND		CP.[EmployerKey] = '73'													-- 2 	== Dental Union
AND		CO.[OptOutFlag] = 0


UPDATE	DOD
SET		[ProductBAFFCode2] = CP.[EmployerKey],                                  -- [ProductBAFFCode2]
		[OptionBAFFCode2] = CO.[EmployerKey],                                   -- [OptionBAFFCode2]
		[CoverageLevelBAFFCode2] = PC.[eeCoverageLevelsID],                     -- [CoverageLevelBAFFCode2]
		[CampusProductsID2] = PC.[ProductsID],                                  -- [CampusProductsID2]
		[CampusOptionsID2] = PC.[OptionsID],                                    -- [CampusOptionsID2]
		[CampuseeCoverageLevelsID2] = PC.[eeCoverageLevelsID],                  -- [CoverageLevelBAFFCode2]
		[CoverageEndDate2] = PC.[CoverageEndDate]                            	-- [CoverageEndDate2]
FROM 	DataOutFBOHolmanC07CeridianCOBRADependent AS DOD 
		INNER JOIN PersonCoverage50 				AS PC	ON 	PC.[PersonsID] 		= DOD.[PersonsID]
		INNER JOIN camProducts 						AS CP 	ON 	CP.[ProductsID] 	= PC.[ProductsID]
		INNER JOIN camOptions 						AS CO	ON 	CO.[ProductsID] 	= PC.[ProductsID]
															AND CO.[OptionsID] 		= PC.[OptionsID]
		INNER JOIN Dependents50						AS D	ON	D.[MapperID]			= 	DOD.[DependentsMapperID]
		INNER JOIN DependentCoverage50				AS DC	ON	DC.[DependentsID]		= 	D.[DependentsID]
															AND	DC.[PersonsCoverageID]	=	PC.[PersonsCoverageID]
WHERE	DOD.[mapJobsID] = @intJobsID
AND		DOD.[ActionFlag] = 'NH'
AND		CP.[EmployerKey] = '73'													-- 2 	== Dental Union
AND		CO.[OptOutFlag] = 0


UPDATE	DOD
SET		[DentCov] = 
			CASE
				WHEN 	(
							[CoverageEndDate2] IS NULL OR 
							CAST([CoverageEndDate2] AS datetime) >= CAST([EventDate] AS datetime)
						) 	AND
						(
							[OptionBAFFCode2] IS NOT NULL AND
							[OptionBAFFCode2] != '99'
						)
						THEN 'Y'
				ELSE 	'N'
			END                                            					-- [DentCov]
FROM 	DataOutFBOHolmanC07CeridianCOBRADependent AS DOD 
WHERE	DOD.[mapJobsID] = @intJobsID


/************************************************************
		If participant has terminated from product id 1 and is active in product id 4, 
		then do NOT include record on the file.  Also, do not include any dependent records.

		If participant has terminated from product id 4 and is active in product id 1, 
		then do NOT include record on the file.  Also, do not include any dependent records.
************************************************************/
/*
UPDATE	DOP
SET		[ErrorFlag] = 1
FROM	DataOutFBOHolmanC07CeridianCOBRAParticipant AS DOP
WHERE	[mapJobsID] = @intJobsID
AND		[ErrorFlag] IS NULL
AND		[OptionBAFFCode1] IS NOT NULL
AND		[CoverageEndDate1] IS NOT NULL
AND		[OptionBAFFCode4] IS NOT NULL
AND		[CoverageEndDate4] IS NULL


UPDATE	DOP
SET		[ErrorFlag] = 2
FROM	DataOutFBOHolmanC07CeridianCOBRAParticipant AS DOP
WHERE	[mapJobsID] = @intJobsID
AND		[ErrorFlag] IS NULL
AND		[OptionBAFFCode4] IS NOT NULL
AND		[CoverageEndDate4] IS NOT NULL
AND		[OptionBAFFCode1] IS NOT NULL
AND		[CoverageEndDate1] IS NULL


UPDATE	DOD
SET		[ErrorFlag] = 1
FROM	DataOutFBOHolmanC07CeridianCOBRADependent AS DOD
WHERE	[mapJobsID] = @intJobsID
AND		[ErrorFlag] IS NULL
AND		[OptionBAFFCode1] IS NOT NULL
AND		[CoverageEndDate1] IS NOT NULL
AND		[OptionBAFFCode4] IS NOT NULL
AND		[CoverageEndDate4] IS NULL


UPDATE	DOD
SET		[ErrorFlag] = 2
FROM	DataOutFBOHolmanC07CeridianCOBRADependent AS DOD
WHERE	[mapJobsID] = @intJobsID
AND		[ErrorFlag] IS NULL
AND		[OptionBAFFCode4] IS NOT NULL
AND		[CoverageEndDate4] IS NOT NULL
AND		[OptionBAFFCode1] IS NOT NULL
AND		[CoverageEndDate1] IS NULL
*/


/************************************************************
		If the COBRA event is class change and the new class is not 62 or 63, 
		then remove record(s) from file.
************************************************************/
UPDATE	DOP
SET		[ErrorFlag] = 1
FROM	DataOutFBOHolmanC07CeridianCOBRAParticipant AS DOP
		LEFT JOIN ArchiveDataOutFBOHolmanC07CeridianCOBRAParticipant AS ADOP
			ON 	ADOP.[mapJobsID] 	= 	DOP.[mapJobsID]
			AND	ADOP.[MapperID]		=	DOP.[MapperID]
WHERE	DOP.[mapJobsID] = @intJobsID
AND		DOP.[ErrorFlag] IS NULL
AND		DOP.[ActionFlag] = 'CO'
AND		DOP.[QECode] = '22'
AND		DOP.[eeClassID] NOT IN (62, 63)


UPDATE	DOD
SET		[ErrorFlag] = 1
FROM	DataOutFBOHolmanC07CeridianCOBRAParticipant AS DOP
		INNER JOIN DataOutFBOHolmanC07CeridianCOBRADependent AS DOD
			ON 	DOD.[mapJobsID] 		= 	DOP.[mapJobsID]
			AND	DOD.[PersonsMapperID]	=	DOP.[PersonsMapperID]
WHERE	DOD.[mapJobsID] = @intJobsID
AND		DOD.[ErrorFlag] IS NULL
-- AND		DOD.[ActionFlag] = 'CO'
AND		DOP.[ErrorFlag] = 1


/************************************************************
		Mark record that has UHC termed along with Dental, 
		Aetna, or FSA termed
************************************************************/
UPDATE	DOP
SET		[ActionFlag] = 'T'
FROM	DataOutFBOHolmanC07CeridianCOBRAParticipant AS DOP
WHERE	DOP.[mapJobsID] = @intJobsID
AND		DOP.[ErrorFlag] IS NULL
AND		DOP.[ActionFlag] = 'CO'
AND		(
			DOP.[CoverageEndDate1] IS NOT NULL
		)
AND		(
			DOP.[CoverageEndDate2] IS NOT NULL OR
			DOP.[CoverageEndDate4] IS NOT NULL OR
			DOP.[CoverageEndDate19] IS NOT NULL
		)


/************************************************************
		Insert the PERSON Data into  -- DataOutFBOHolmanC07CeridianCOBRAParticipant --
		Termed Dental, Aetna, or FSA
************************************************************/
INSERT	INTO DataOutFBOHolmanC07CeridianCOBRAParticipant(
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
		[DependentsID],
		[RecordSource],
		-- [RecType],
		-- [AcctNum],
		[DivCode],
		[UnitCode],
		[LName],
		[FName],
		[MI],
		[Street1],
		[Street2],
		[City],
		[State],
		[Zip],
		[Phone],
		[Gender],
		[SSN],
		[DOB],
		[ESSN],
		[Relt],
		-- [Reserved19],
		[Marital],
		[CountryCode],
		-- [RevisionFlag],
		[QECode],
		[QEDate],
		-- [BenTermDt],
		-- [PaidThru],
		-- [EmplNum],
		[EventType],
		-- [Reserved29],
		[FSAAmount],
		-- [Reserved31],
		[HireDate],
		-- [MedCar],
		-- [MedOpt],
		-- [MedFamStat],
		[DentCar],
		[DentOpt],
		[DentFamStat],
		-- [VisCar],
		-- [VisOpt],
		-- [VisFamStat],
		-- [HrngCar],
		-- [HrngOpt],
		-- [HrngFamStat],
		-- [PresCar],
		-- [PresOpt],
		-- [PresFamStat],
		[OthCar],
		[OthOpt],
		[OthFamStat],
		-- [Reserved51],
		-- [Subsidized],
		-- [SubsidyEnd],
		-- [Reserved54],
		-- [EmployeeLastName],
		-- [EmployeeFirstName],
		-- [EmployeeMiddleInitial],
		-- [Reserved58],
		-- [OracleDocumentID],
		-- [Reserved60],
		-- [WaitBeginDt],
		-- [MedCovDt],
		-- [Reserved63],
		[TableRecordIDMedicalUHC],
		[TableRecordIDDental],
		[TableRecordIDAetna],
		[TableRecordIDFSA],
		-- [ProductBAFFCode],
		[ProductBAFFCode1],
		[ProductBAFFCode2],
		[ProductBAFFCode4],
		[ProductBAFFCode19],
		-- [OptionBAFFCode],
		[OptionBAFFCode1],
		[OptionBAFFCode2],
		[OptionBAFFCode4],
		[OptionBAFFCode19],
		-- [CoverageLevelBAFFCode],
		[CoverageLevelBAFFCode1],
		[CoverageLevelBAFFCode2],
		[CoverageLevelBAFFCode4],
		[CoverageLevelBAFFCode19],
		[AdditionalInformation],
		-- [CampusProductsID],
		[CampusProductsID1],
		[CampusProductsID2],
		[CampusProductsID4],
		[CampusProductsID19],
		-- [CampusOptionsID],
		[CampusOptionsID1],
		[CampusOptionsID2],
		[CampusOptionsID4],
		[CampusOptionsID19],
		-- [CampuseeCoverageLevelsID],
		[CampuseeCoverageLevelsID1],
		[CampuseeCoverageLevelsID2],
		[CampuseeCoverageLevelsID4],
		[CampuseeCoverageLevelsID19],
		[CoverageEndDate1],
		[CoverageEndDate2],
		[CoverageEndDate4],
		[CoverageEndDate19],
		[EventDate],
		[eeClassID],
		-- [ProcessOrder],
		[IncludeInFile],
		[ArchiveData],
		[ErrorFlag],
		[ActionFlag]
		)
		(
		SELECT 	DISTINCT
				@intEmployersID,                                               -- [mapEmployersID]
				@intJobsID,                                                    -- [mapJobsID]
				@intFileLoadLogID,                                             -- [mapFileLoadLogID]
				--RecordID,                                                     -- [RecordID]
				DOP.[PersonsID],                                                    -- [PersonsID]
				DOP.[MapperID],                                           		-- [SubscriberMapperID]
				DOP.[IsSubscriber],                                                 -- [IsSubscriber]
				DOP.[PersonsMapperID],                                              -- [PersonsMapperID]
				DOP.[DependentsMapperID],                                           -- [DependentsMapperID]
				DOP.[MapperID],                                                     -- [MapperID]
				DOP.[DependentsID],                                                 -- [DependentsID]
				DOP.[RecordSource],                                                 -- [RecordSource]
				-- P.[RecType],                                                      -- [RecType]
				-- P.[AcctNum],                                                      -- [AcctNum]
				DOP.[DivCode],                                    -- [DivCode]
				DOP.[UnitCode],                                    -- [UnitCode]
				DOP.[LName],                                                        -- [LName]
				DOP.[FName],                                                        -- [FName]
				DOP.[MI],                                                           -- [MI]
				DOP.[Street1],                                                      -- [Street1]
				DOP.[Street2],                                                      -- [Street2]
				DOP.[City],                                                         -- [City]
				DOP.[State],                                                        -- [State]
				DOP.[Zip],                                                          -- [Zip]
				DOP.[Phone],                                                        -- [Phone]
				DOP.[Gender],                                                       -- [Gender]
				DOP.[SSN],                                                          -- [SSN]
				DOP.[DOB],                                                          -- [DOB]
				DOP.[ESSN],                                                         -- [ESSN]
				DOP.[Relt],                                                         -- [Relt]
				-- P.[Reserved19],                                                   -- [Reserved19]
				DOP.[Marital],                                                      -- [Marital]
				DOP.[CountryCode],                                                  -- [CountryCode]
				-- P.[RevisionFlag],                                                 -- [RevisionFlag]
				DOP.[QECode],                                                       -- [QECode]
				DOP.[QEDate],                                        			-- [QEDate]
				-- P.[BenTermDt],                                                    -- [BenTermDt]
				-- P.[PaidThru],                                                     -- [PaidThru]
				-- P.[EmplNum],                                                      -- [EmplNum]
				DOP.[EventType],                                                    -- [EventType]
				-- P.[Reserved29],                                                   -- [Reserved29]
				DOP.[FSAAmount],                                                    -- [FSAAmount]
				-- P.[Reserved31],                                                   -- [Reserved31]
				DOP.[HireDate],                                                     -- [HireDate]
				-- DOP.[MedCar],                                                       -- [MedCar]
				-- DOP.[MedOpt],                                                       -- [MedOpt]
				-- DOP.[MedFamStat],                                                       -- [MedFamStat]
				DOP.[DentCar],                                                       -- [DentCar]
				DOP.[DentOpt],                                                       -- [DentOpt]
				DOP.[DentFamStat],                                                       -- [DentFamStat]
				-- P.[VisCar],                                                       -- [VisCar]
				-- P.[VisOpt],                                                       -- [VisOpt]
				-- P.[VisFamStat],                                                   -- [VisFamStat]
				-- P.[HrngCar],                                                      -- [HrngCar]
				-- P.[HrngOpt],                                                      -- [HrngOpt]
				-- P.[HrngFamStat],                                                  -- [HrngFamStat]
				-- P.[PresCar],                                                      -- [PresCar]
				-- P.[PresOpt],                                                      -- [PresOpt]
				-- P.[PresFamStat],                                                  -- [PresFamStat]
				DOP.[OthCar],                                                       -- [OthCar]
				DOP.[OthOpt],                                                       -- [OthOpt]
				DOP.[OthFamStat],                                                       -- [OthFamStat]
				-- P.[Reserved51],                                                   -- [Reserved51]
				-- P.[Subsidized],                                                   -- [Subsidized]
				-- P.[SubsidyEnd],                                                   -- [SubsidyEnd]
				-- P.[Reserved54],                                                   -- [Reserved54]
				-- P.[EmployeeLastName],                                             -- [EmployeeLastName]
				-- P.[EmployeeFirstName],                                            -- [EmployeeFirstName]
				-- P.[EmployeeMiddleInitial],                                        -- [EmployeeMiddleInitial]
				-- P.[Reserved58],                                                   -- [Reserved58]
				-- P.[OracleDocumentID],                                             -- [OracleDocumentID]
				-- P.[Reserved60],                                                   -- [Reserved60]
				-- P.[WaitBeginDt],                                                  -- [WaitBeginDt]
				-- P.[MedCovDt],                                                     -- [MedCovDt]
				-- P.[Reserved63],                                                   -- [Reserved63]
				NULL,                                                       -- [TableRecordIDMedicalUHC]
				DOP.[TableRecordIDDental],                                                       -- [TableRecordIDDental]
				DOP.[TableRecordIDAetna],                                                       -- [TableRecordIDAetna]
				DOP.[TableRecordIDFSA],                                                       -- [TableRecordIDFSA]
				-- P.[ProductBAFFCode],                                              -- [ProductBAFFCode]
				NULL,                                                       -- [ProductBAFFCode1]
				DOP.[ProductBAFFCode2],                                                       -- [ProductBAFFCode2]
				DOP.[ProductBAFFCode4],                                                       -- [ProductBAFFCode4]
				DOP.[ProductBAFFCode19],                                                       -- [ProductBAFFCode19]
				-- P.[OptionBAFFCode],                                               -- [OptionBAFFCode]
				NULL,                                                       -- [OptionBAFFCode1]
				DOP.[OptionBAFFCode2],                                                       -- [OptionBAFFCode2]
				DOP.[OptionBAFFCode4],                                                       -- [OptionBAFFCode4]
				DOP.[OptionBAFFCode19],                                                       -- [OptionBAFFCode19]
				-- P.[CoverageLevelBAFFCode],                                        -- [CoverageLevelBAFFCode]
				NULL,                                                       -- [CoverageLevelBAFFCode1]
				DOP.[CoverageLevelBAFFCode2],                                                       -- [CoverageLevelBAFFCode2]
				DOP.[CoverageLevelBAFFCode4],                                                       -- [CoverageLevelBAFFCode4]
				DOP.[CoverageLevelBAFFCode19],                                                       -- [CoverageLevelBAFFCode19]
				DOP.[AdditionalInformation],                                        -- [AdditionalInformation]
				-- P.[CampusProductsID],                                             -- [CampusProductsID]
				NULL,                                                       -- [CampusProductsID1]
				DOP.[CampusProductsID2],                                                       -- [CampusProductsID2]
				DOP.[CampusProductsID4],                                                       -- [CampusProductsID4]
				DOP.[CampusProductsID19],                                                       -- [CampusProductsID19]
				-- P.[CampusOptionsID],                                              -- [CampusOptionsID]
				NULL,                                                       -- [CampusOptionsID1]
				DOP.[CampusOptionsID2],                                                       -- [CampusOptionsID2]
				DOP.[CampusOptionsID4],                                                       -- [CampusOptionsID4]
				DOP.[CampusOptionsID19],                                                       -- [CampusOptionsID19]
				-- P.[CampuseeCoverageLevelsID],                                     -- [CampuseeCoverageLevelsID]
				NULL,                                                       -- [CoverageLevelBAFFCode1]
				DOP.[CampuseeCoverageLevelsID2],                                                       -- [CoverageLevelBAFFCode2]
				DOP.[CampuseeCoverageLevelsID4],                                                       -- [CoverageLevelBAFFCode4]
				DOP.[CampuseeCoverageLevelsID19],                                                       -- [CoverageLevelBAFFCode19]
				NULL,                                                       -- [CoverageEndDate1]
				DOP.[CoverageEndDate2],                                                       -- [CoverageEndDate2]
				DOP.[CoverageEndDate4],                                                       -- [CoverageEndDate4]
				DOP.[CoverageEndDate19],                                                       -- [CoverageEndDate19]
				DOP.[EventDate],													-- [EventDate],
				DOP.[eeClassID],														-- [eeClassID],
				-- P.[ProcessOrder],                                                 -- [ProcessOrder]
				1,                                                -- [IncludeInFile]
				1,                                                  -- [ArchiveData]
				NULL,   -- [ErrorFlag]
				'A'                                                            -- [ActionFlag]
		FROM 	DataOutFBOHolmanC07CeridianCOBRAParticipant AS DOP 
		WHERE	DOP.[mapJobsID] = @intJobsID
		AND		DOP.[ActionFlag] = 'T'
		)

IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 7
		GOTO 	ERRORHANDLER
	END


/************************************************************
		Set data for termed UHC record
************************************************************/
UPDATE	DOP
SET		[BenTermDt] = [EventDate],
		DOP.[FSAAmount] = '0.00',
		DOP.[DentCar] = NULL,
		DOP.[DentOpt] = NULL,
		DOP.[DentFamStat] = NULL,
		DOP.[OthCar] = NULL,
		DOP.[OthOpt] = NULL,
		DOP.[OthFamStat] = NULL,
		DOP.[TableRecordIDDental] = NULL,
		DOP.[TableRecordIDAetna] = NULL,
		DOP.[TableRecordIDFSA] = NULL,
		DOP.[ProductBAFFCode2] = NULL,
		DOP.[ProductBAFFCode4] = NULL,
		DOP.[ProductBAFFCode19] = NULL,
		DOP.[OptionBAFFCode2] = NULL,
		DOP.[OptionBAFFCode4] = NULL,
		DOP.[OptionBAFFCode19] = NULL,
		DOP.[CoverageLevelBAFFCode2] = NULL,
		DOP.[CoverageLevelBAFFCode4] = NULL,
		DOP.[CoverageLevelBAFFCode19] = NULL,
		DOP.[CampusProductsID2] = NULL,
		DOP.[CampusProductsID4] = NULL,
		DOP.[CampusProductsID19] = NULL,
		DOP.[CampusOptionsID2] = NULL,
		DOP.[CampusOptionsID4] = NULL,
		DOP.[CampusOptionsID19] = NULL,
		DOP.[CampuseeCoverageLevelsID2] = NULL,
		DOP.[CampuseeCoverageLevelsID4] = NULL,
		DOP.[CampuseeCoverageLevelsID19] = NULL,
		DOP.[CoverageEndDate2] = NULL,
		DOP.[CoverageEndDate4] = NULL,
		DOP.[CoverageEndDate19] = NULL
FROM 	DataOutFBOHolmanC07CeridianCOBRAParticipant AS DOP 
WHERE	DOP.[mapJobsID] = @intJobsID
AND		DOP.[ActionFlag] = 'T'


IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 8
		GOTO 	ERRORHANDLER
	END


/************************************************************
		Set BenTermDt for non termed UHC record
************************************************************/
UPDATE	DOP
SET		[BenTermDt] = [dbo].[mapGetLastDayOfCurrentMonth]([EventDate])
FROM 	DataOutFBOHolmanC07CeridianCOBRAParticipant AS DOP 
WHERE	DOP.[mapJobsID] = @intJobsID
AND		DOP.[ActionFlag] = 'A'


IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 9
		GOTO 	ERRORHANDLER
	END


/************************************************************
		Set BenTermDt for the rest
************************************************************/
UPDATE	DOP
SET		[BenTermDt] = [dbo].[mapMaxDate](
											[CoverageEndDate1],
											[dbo].[mapMax3Date] (
																	[CoverageEndDate2],
																	[CoverageEndDate4],
																	[CoverageEndDate19]
																)
										)
FROM 	DataOutFBOHolmanC07CeridianCOBRAParticipant AS DOP 
WHERE	DOP.[mapJobsID] = @intJobsID
AND		DOP.[BenTermDt] IS NULL
AND		ISNULL(DOP.[ActionFlag], '') IN ('CO', 'T')


/************************************************************
		Set FSAAmount for the rest
************************************************************/
UPDATE	DOP
SET		[FSAAmount] = '0.00'
FROM 	DataOutFBOHolmanC07CeridianCOBRAParticipant AS DOP 
WHERE	DOP.[mapJobsID] = @intJobsID
AND		DOP.[FSAAmount] IS NULL


/************************************************************
		Set MedCov for the rest
************************************************************/
UPDATE	DOD
SET		[MedCov] = 'N'
FROM 	DataOutFBOHolmanC07CeridianCOBRADependent AS DOD 
WHERE	DOD.[mapJobsID] = @intJobsID
AND		DOD.[MedCov] IS NULL


/************************************************************
		Set DentCov for the rest
************************************************************/
UPDATE	DOD
SET		[DentCov] = 'N'
FROM 	DataOutFBOHolmanC07CeridianCOBRADependent AS DOD 
WHERE	DOD.[mapJobsID] = @intJobsID
AND		DOD.[DentCov] IS NULL


/************************************************************
		Set VisCov for the rest
************************************************************/
UPDATE	DOD
SET		[VisCov] = 'N'
FROM 	DataOutFBOHolmanC07CeridianCOBRADependent AS DOD 
WHERE	DOD.[mapJobsID] = @intJobsID
AND		DOD.[VisCov] IS NULL


/************************************************************
		Set HrngCov for the rest
************************************************************/
UPDATE	DOD
SET		[HrngCov] = 'N'
FROM 	DataOutFBOHolmanC07CeridianCOBRADependent AS DOD 
WHERE	DOD.[mapJobsID] = @intJobsID
AND		DOD.[HrngCov] IS NULL


/************************************************************
		Set PresCov for the rest
************************************************************/
UPDATE	DOD
SET		[PresCov] = 'N'
FROM 	DataOutFBOHolmanC07CeridianCOBRADependent AS DOD 
WHERE	DOD.[mapJobsID] = @intJobsID
AND		DOD.[PresCov] IS NULL


/************************************************************
		Set OthCov for the rest
************************************************************/
UPDATE	DOD
SET		[OthCov] = 'N'
FROM 	DataOutFBOHolmanC07CeridianCOBRADependent AS DOD 
WHERE	DOD.[mapJobsID] = @intJobsID
AND		DOD.[OthCov] IS NULL


/************************************************************
		Blank out UnitCode
************************************************************/
/************************************************************
	TD #3735 - TAB:  Removed because there are Valid Unit Codes
	that are 0's.  Moved Null to select statements above
	at first of procedure.
************************************************************/
--UPDATE	DOP
--SET		[UnitCode] = NULL
--FROM	DataOutFBOHolmanC07CeridianCOBRAParticipant AS DOP
--WHERE	[mapJobsID] = @intJobsID
--AND		[UnitCode] = '0'


/************************************************************
		DataOutFBOHolmanC07CeridianCOBRAParticipant
		Err Child(ren) of Death employee if Spouse is present
************************************************************/
UPDATE	DOC
SET		[ErrorFlag] = 2
FROM	DataOutFBOHolmanC07CeridianCOBRAParticipant AS DOS
		INNER JOIN DataOutFBOHolmanC07CeridianCOBRAParticipant AS DOC
			ON 	DOC.[mapJobsID]					=	DOS.[mapJobsID]
			AND	DOC.[PersonsMapperID]			=	DOS.[PersonsMapperID]
			AND	ISNULL(DOC.[AdditionalInformation], '') 	= 	ISNULL(DOS.[AdditionalInformation], '')
			AND	DOC.[Relt] = '1'					-- Child
WHERE	DOC.[mapJobsID] = @intJobsID
AND		DOC.[ErrorFlag] IS NULL
AND		ISNULL(DOC.[AdditionalInformation], '') = '37'			-- Death
AND		DOS.[Relt] = '2'							-- Spouse


/************************************************************
		DataOutFBOHolmanC07CeridianCOBRAParticipant
		Err Child(ren) of Divorce employee if Spouse is present
************************************************************/
UPDATE	DOC
SET		[ErrorFlag] = 3
FROM	DataOutFBOHolmanC07CeridianCOBRAParticipant AS DOS
		INNER JOIN DataOutFBOHolmanC07CeridianCOBRAParticipant AS DOC
			ON 	DOC.[mapJobsID]					=	DOS.[mapJobsID]
			AND	DOC.[PersonsMapperID]			=	DOS.[PersonsMapperID]
			AND	ISNULL(DOC.[AdditionalInformation], '') 	= 	ISNULL(DOS.[AdditionalInformation], '') 
			AND	DOC.[Relt] = '1'					-- Child
WHERE	DOC.[mapJobsID] = @intJobsID
-- AND		DOC.[ErrorFlag] IS NULL
AND		(
			DOC.[AdditionalInformation] IS NULL OR 
			ISNULL(DOC.[AdditionalInformation], '') = '11'			-- Divorce
		)
AND		DOS.[Relt] = '2'							-- Spouse


/************************************************************
		DataOutFBOHolmanC07CeridianCOBRADependent
		Err Spouse of Death employee if Spouse is already
		on DataOutFBOHolmanC07CeridianCOBRAParticipant
************************************************************/
UPDATE	DOD
SET		[ErrorFlag] = 4
FROM	DataOutFBOHolmanC07CeridianCOBRAParticipant AS DOP
		INNER JOIN DataOutFBOHolmanC07CeridianCOBRADependent AS DOD
			ON 	DOD.[mapJobsID]					=	DOP.[mapJobsID]
			AND	DOD.[MapperID]					=	DOP.[MapperID]
			AND	ISNULL(DOD.[AdditionalInformation], '') 	= 	ISNULL(DOP.[AdditionalInformation], '')
			AND	DOD.[Relt] = '2'					-- Spouse
WHERE	DOD.[mapJobsID] = @intJobsID
AND		DOD.[ErrorFlag] IS NULL
AND		ISNULL(DOD.[AdditionalInformation], '') = '37'			-- Death
AND		DOP.[Relt] = '2'							-- Spouse


/************************************************************
		DataOutFBOHolmanC07CeridianCOBRADependent
		Err Spouse of Divorce employee if Spouse is already
		on DataOutFBOHolmanC07CeridianCOBRAParticipant
************************************************************/
UPDATE	DOD
SET		[ErrorFlag] = 5
FROM	DataOutFBOHolmanC07CeridianCOBRAParticipant AS DOP
		INNER JOIN DataOutFBOHolmanC07CeridianCOBRADependent AS DOD
			ON 	DOD.[mapJobsID]					=	DOP.[mapJobsID]
			AND	DOD.[MapperID]					=	DOP.[MapperID]
			AND	ISNULL(DOD.[AdditionalInformation], '') 	= 	ISNULL(DOP.[AdditionalInformation], '')
			AND	DOD.[Relt] = '2'					-- Spouse
WHERE	DOD.[mapJobsID] = @intJobsID
AND		DOD.[ErrorFlag] IS NULL
AND		ISNULL(DOD.[AdditionalInformation], '') = '11'			-- Divorce
AND		DOP.[Relt] = '2'							-- Spouse


/************************************************************
		DataOutFBOHolmanC07CeridianCOBRADependent
		eeEventsID 
			16 == Dependent no longer eligible
************************************************************/
UPDATE	DOD
SET		[ErrorFlag] = 6
FROM	DataOutFBOHolmanC07CeridianCOBRADependent AS DOD
WHERE	DOD.[mapJobsID] = @intJobsID
AND		DOD.[ErrorFlag] IS NULL
AND		ISNULL(DOD.[AdditionalInformation], '') = '16'



/*******************************************************************************
	njohnson 7/28/2004
********************************************************************************/
-- For Dep records sent in COBRA feed as Participant records, 
-- set the SSN to the employee's SSN if the Dep SSN is not known.
UPDATE 	DOP
SET		SSN = DOP.ESSN
FROM 	DataOutFBOHolmanC07CeridianCOBRAParticipant DOP
WHERE 	DOP.SSN IS NULL


-- For Dep records sent in COBRA feed as Participant records, 
-- send the employee's address as the Dep address if it 
-- is not known.
UPDATE	DOP
SET		Street1	= P.Address,
		Street2	= P.Address2,
		City 	= P.City,
		State 	= P.State,
		Zip 	= P.Zip
FROM	DataOutFBOHolmanC07CeridianCOBRAParticipant DOP
		JOIN Persons50 P
			ON 	DOP.PersonsMapperID = P.MapperID
			AND DOP.mapJobsID = P.mapJobsID
		JOIN Dependents50 D 
			ON 	P.PersonsID = D.PersonsID
			AND P.mapJobsID = D.mapJobsID
WHERE	DOP.Street1 IS NULL


/**** UPDATE MedFamStat & DentFamStat ****/
-- Set eeEventsID (stored under AdditionalInformation) to '1' for New Hires.
UPDATE 	DOP
SET		AdditionalInformation = '1'
FROM 	DataOutFBOHolmanC07CeridianCOBRAParticipant DOP
WHERE 	DOP.mapJobsID = @intJobsID
AND		DOP.AdditionalInformation IS NULL
AND		DOP.EventType = 'H'


-- Update MedFamStat
UPDATE 	DOP
SET 	[MedFamStat] = 
			CASE
				-- New Hire, New Hire by Admin, Termination.
				WHEN DOP.[AdditionalInformation] IN ('1', '34', '36') THEN
					CASE
						WHEN DOP.[MedFamStat] = '1' 	THEN '1'
						WHEN DOP.[MedFamStat] = '3' 	THEN '9'
						WHEN DOP.[MedFamStat] = '46' 	THEN '15'
						WHEN DOP.[MedFamStat] = '5' 	THEN '3'
						WHEN DOP.[MedFamStat] = '35' 	THEN '3'  -- TD #3367
						ELSE DOP.[MedFamStat] 
					END
				-- Divorce or Death of employee.
				WHEN DOP.AdditionalInformation IN ('11', '37') THEN
					CASE 	
						WHEN DOP.[PersonsID] IN 
							(
								-- list of persons with 2 or more dependents being sent to COBRA.
								SELECT	[PersonsID]
								FROM	DataOutFBOHolmanC07CeridianCOBRAParticipant
								WHERE	([ProductBAFFCode1] = '1' OR [ProductBAFFCode4] = '4')
								GROUP BY 
										[PersonsID]
								HAVING	
										COUNT([PersonsID]) >= 2
							) 
						THEN 	CASE 	
									WHEN DOP.[ProductBAFFCode1] = '1' THEN '3'
									WHEN DOP.[ProductBAFFCode4] = '4' THEN '15'
								END
						ELSE	'1'
					END
				-- Dependent loses eligibility.
				WHEN DOP.[AdditionalInformation] = '16' THEN '1'
				-- Class change to part-time.
				WHEN DOP.[AdditionalInformation] = '22' THEN
					CASE 	
						WHEN DOP.[MedFamStat] = '1'		THEN '1'
						WHEN DOP.[MedFamStat] = '3'		THEN '9'
						WHEN DOP.[MedFamStat] = '5'		THEN '3'
						WHEN DOP.[MedFamStat] = '35'	THEN '3'  -- TD #3367
						WHEN DOP.[MedFamStat] = '46'	THEN '15'
						ELSE DOP.[MedFamStat]
					END
				ELSE DOP.[MedFamStat]
			END
FROM 	DataOutFBOHolmanC07CeridianCOBRAParticipant AS DOP
WHERE 	DOP.[mapJobsID] = @intJobsID
AND 	(
			DOP.[ProductBAFFCode1] = '1'	OR	
			DOP.[ProductBAFFCode4] = '4'
		)
AND		DOP.[MedFamStat] IS NOT NULL


-- Update DentFamStat
UPDATE 	DOP
SET 	[DentFamStat] = 
			CASE
				-- New Hire, New Hire by Admin, Termination.
				WHEN DOP.AdditionalInformation IN ('1', '34', '36') THEN
					CASE 	
						WHEN DOP.DentFamStat = '1' 	THEN '1'
						WHEN DOP.DentFamStat = '15' THEN '2'
						WHEN DOP.DentFamStat = '5' 	THEN '3'
						WHEN DOP.DentFamStat = '35' THEN '3' -- TD #3367
						ELSE DOP.DentFamStat
					END	
				-- Divorce or Death of employee.
				WHEN DOP.AdditionalInformation IN ('11', '37') THEN
					CASE 	
						WHEN DOP.PersonsID IN 
							(
								-- list of persons with 2 dependents being sent to COBRA.
								SELECT	PersonsID
								FROM	DataOutFBOHolmanC07CeridianCOBRAParticipant
								WHERE	ProductBAFFCode2 = '2'
								GROUP BY PersonsID
								HAVING	COUNT(PersonsID) = 2
							) 
							THEN '2'
						WHEN DOP.PersonsID IN 
							(
								-- list of persons with 3 or more dependents being sent to COBRA.
								SELECT	PersonsID
								FROM	DataOutFBOHolmanC07CeridianCOBRAParticipant
								WHERE	ProductBAFFCode2 = '2'
								GROUP BY PersonsID
								HAVING	COUNT(PersonsID) >= 3
							) 
							THEN '3'
						ELSE 	'1'
					END
				-- Dependent loses eligibility.
				WHEN DOP.AdditionalInformation = '16' THEN '1'
				-- Class change to part-time.
				WHEN DOP.AdditionalInformation = '22' THEN
					CASE 
						WHEN DOP.DentFamStat = '1' 	THEN '1'
						WHEN DOP.DentFamStat = '15' THEN '2'
						WHEN DOP.DentFamStat = '5' 	THEN '3'
						WHEN DOP.DentFamStat = '35' THEN '3' -- TD #3367
						ELSE DOP.DentFamStat
					END	
				ELSE DOP.DentFamStat
			END
FROM 	DataOutFBOHolmanC07CeridianCOBRAParticipant DOP
WHERE 	DOP.mapJobsID = @intJobsID
AND 	DOP.ProductBAFFCode2 IN ('2', '73')
AND		DOP.DentFamStat IS NOT NULL


-- TNB 20040819 CODECHANGE
-- Update OthFamStat
UPDATE 	DOP
SET 	OthFamStat = 
			CASE
				-- New Hire, New Hire by Admin, Termination.
				WHEN DOP.AdditionalInformation IN ('1', '34', '36') THEN
					CASE 
						WHEN DOP.ProductBAFFCode4 = '4' THEN
							CASE 
								WHEN DOP.OthFamStat = '1' 	THEN '1'
								WHEN DOP.OthFamStat = '3' 	THEN '9' 
								WHEN DOP.OthFamStat = '46' 	THEN '15' 
								WHEN DOP.OthFamStat = '5' 	THEN '3' 
								WHEN DOP.OthFamStat = '35'  THEN '3' -- TD #3367
								ELSE DOP.OthFamStat
							END
					END	
				-- Divorce or Death of employee.
				WHEN DOP.AdditionalInformation IN ('11', '37') THEN
					CASE 	
						WHEN DOP.PersonsID IN 
							(
								-- list of persons with 2 or more dependents being sent to COBRA.
								SELECT	PersonsID
								FROM	DataOutFBOHolmanC07CeridianCOBRAParticipant
								WHERE	ProductBAFFCode4 = '4'
								GROUP BY 
										PersonsID
								HAVING	
										COUNT(PersonsID) >= 2
							) 
						THEN 	
							CASE 	
								WHEN DOP.ProductBAFFCode4 = '4' THEN '15'
							END
						ELSE	'1'
					END
				-- Dependent loses eligibility.
				WHEN DOP.AdditionalInformation = '16' THEN '1'
				-- Class change to part-time.
				WHEN DOP.AdditionalInformation = '22' THEN
					CASE 	
						WHEN DOP.OthFamStat = '1' 	THEN '1'
						WHEN DOP.OthFamStat = '3' 	THEN '9' 
						WHEN DOP.OthFamStat = '46' 	THEN '15'
						WHEN DOP.OthFamStat = '5' 	THEN '3' 
						WHEN DOP.OthFamStat = '35'  THEN '3' -- TD #3367
						ELSE DOP.OthFamStat
					END
				ELSE DOP.OthFamStat
			END
FROM 	DataOutFBOHolmanC07CeridianCOBRAParticipant DOP
WHERE 	DOP.mapJobsID = @intJobsID
AND 	DOP.ProductBAFFCode4 = '4'
AND		DOP.OthFamStat IS NOT NULL


/*
		SET 	@intError = 11
		GOTO 	ERRORHANDLER
*/
/*******************************************************************************/


IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 10
		GOTO 	ERRORHANDLER
	END


/************************************************************
		We need to split the Dependent record into 2 record,
		1 for Medical and 1 for the rest
************************************************************/
INSERT	INTO DataOutFBOHolmanC07CeridianCOBRADependent(
		[mapEmployersID],
		[mapJobsID],
		[mapFileLoadLogID],
		-- [RecordID],
		[PersonsID],
		[SubscriberMapperID],
		[IsSubscriber],
		[PersonsMapperID],
		[DependentsMapperID],
		[MapperID],
		[DependentsID],
		[RecType],
		[PartSSN],
		[SSN],
		[LName],
		[FName],
		[MI],
		[Street1],
		[Street2],
		[City],
		[ST],
		[Zip],
		[Relt],
		[Gender],
		[Reserved14],
		[DOB],
		[CountryCode],
		[Reserved17],
		[MedCov],
		[DentCov],
		[VisCov],
		[HrngCov],
		[PresCov],
		[OthCov],
		[Reserved24],
		[WaitBeginDt],
		[MedCovDt],
		[Reserved27],
		[Filler28],
		[TableRecordIDMedicalUHC],
		[TableRecordIDDental],
		[TableRecordIDMedicalAetna],
		[TableRecordIDFSA],
		[ProductBAFFCode],
		[ProductBAFFCode1],
		[ProductBAFFCode2],
		[ProductBAFFCode4],
		[ProductBAFFCode19],
		[OptionBAFFCode],
		[OptionBAFFCode1],
		[OptionBAFFCode2],
		[OptionBAFFCode4],
		[OptionBAFFCode19],
		[CoverageLevelBAFFCode],
		[CoverageLevelBAFFCode1],
		[CoverageLevelBAFFCode2],
		[CoverageLevelBAFFCode4],
		[CoverageLevelBAFFCode19],
		[AdditionalInformation],
		[CampusProductsID],
		[CampusProductsID1],
		[CampusProductsID2],
		[CampusProductsID4],
		[CampusProductsID19],
		[CampusOptionsID],
		[CampusOptionsID1],
		[CampusOptionsID2],
		[CampusOptionsID4],
		[CampusOptionsID19],
		[CampuseeCoverageLevelsID],
		[CampuseeCoverageLevelsID1],
		[CampuseeCoverageLevelsID2],
		[CampuseeCoverageLevelsID4],
		[CampuseeCoverageLevelsID19],
		[CoverageEndDate1],
		[CoverageEndDate2],
		[CoverageEndDate4],
		[CoverageEndDate19],
		[EventDate],
		[ProcessOrder],
		[IncludeInFile],
		[ArchiveData],
		[ErrorFlag],
		[ActionFlag]
		)
		(
		SELECT 	DISTINCT
				DO.[mapEmployersID],
				DO.[mapJobsID],
				DO.[mapFileLoadLogID],
				-- DO.[RecordID],
				DO.[PersonsID],
				DO.[SubscriberMapperID],
				DO.[IsSubscriber],
				DO.[PersonsMapperID],
				DO.[DependentsMapperID],
				DO.[MapperID],
				DO.[DependentsID],
				DO.[RecType],
				DO.[PartSSN],
				DO.[SSN],
				DO.[LName],
				DO.[FName],
				DO.[MI],
				DO.[Street1],
				DO.[Street2],
				DO.[City],
				DO.[ST],
				DO.[Zip],
				DO.[Relt],
				DO.[Gender],
				DO.[Reserved14],
				DO.[DOB],
				DO.[CountryCode],
				DO.[Reserved17],
				'N',										-- DO.[MedCov],
				DO.[DentCov],
				DO.[VisCov],
				DO.[HrngCov],
				DO.[PresCov],
				'N',										-- DO.[OthCov],
				DO.[Reserved24],
				DO.[WaitBeginDt],
				DO.[MedCovDt],
				DO.[Reserved27],
				DO.[Filler28],
				NULL,										-- DO.[TableRecordIDMedicalUHC],
				DO.[TableRecordIDDental],
				NULL,										-- DO.[TableRecordIDMedicalAetna],
				DO.[TableRecordIDFSA],
				DO.[ProductBAFFCode],
				NULL,										-- DO.[ProductBAFFCode1],
				DO.[ProductBAFFCode2],
				NULL,										-- DO.[ProductBAFFCode4],
				DO.[ProductBAFFCode19],
				DO.[OptionBAFFCode],
				NULL,										-- DO.[OptionBAFFCode1],
				DO.[OptionBAFFCode2],
				NULL,										-- DO.[OptionBAFFCode4],
				DO.[OptionBAFFCode19],
				DO.[CoverageLevelBAFFCode],
				NULL,										-- DO.[CoverageLevelBAFFCode1],
				DO.[CoverageLevelBAFFCode2],
				NULL,										-- DO.[CoverageLevelBAFFCode4],
				DO.[CoverageLevelBAFFCode19],
				DO.[AdditionalInformation],
				DO.[CampusProductsID],
				NULL,										-- DO.[CampusProductsID1],
				DO.[CampusProductsID2],
				NULL,										-- DO.[CampusProductsID4],
				DO.[CampusProductsID19],
				DO.[CampusOptionsID],
				NULL,										-- DO.[CampusOptionsID1],
				DO.[CampusOptionsID2],
				NULL,										-- DO.[CampusOptionsID4],
				DO.[CampusOptionsID19],
				DO.[CampuseeCoverageLevelsID],
				NULL,										-- DO.[CampuseeCoverageLevelsID1],
				DO.[CampuseeCoverageLevelsID2],
				NULL,										-- DO.[CampuseeCoverageLevelsID4],
				DO.[CampuseeCoverageLevelsID19],
				NULL,										-- DO.[CoverageEndDate1],
				DO.[CoverageEndDate2],
				NULL,										-- DO.[CoverageEndDate4],
				DO.[CoverageEndDate19],
				DO.[EventDate],
				DO.[ProcessOrder],
				DO.[IncludeInFile],
				DO.[ArchiveData],
				NULL,                                                           -- [ErrorFlag]
				'DDENT'                                                            -- [ActionFlag]
		FROM	DataOutFBOHolmanC07CeridianCOBRADependent AS DO
		WHERE	[mapJobsID]	= @intJobsID
		AND		[ErrorFlag] IS NULL
		AND		(
					[ProductBAFFCode1] IS NOT NULL OR 
					[ProductBAFFCode4] IS NOT NULL
				)
		AND		(
					[ProductBAFFCode2] IS NOT NULL OR 
					[ProductBAFFCode19] IS NOT NULL
				)
		AND		[PersonsID] IN
				(
					SELECT 	[PersonsID]
					FROM 	[DataOutFBOHolmanC07CeridianCOBRAParticipant] 
					WHERE 	[mapJobsID] = @intJobsID 
					AND 	[ErrorFlag] IS NULL
					AND 	[ActionFlag] IS NOT NULL
					GROUP BY
							[PersonsID] 
					HAVING
							COUNT([PersonsID]) > 1
				)
		)


UPDATE	DOD1
SET		[DentCov]						=	'N',
		[TableRecordIDDental]			=	NULL,
		[TableRecordIDFSA]				=	NULL,
		[ProductBAFFCode2]				=	NULL,
		[ProductBAFFCode19]				=	NULL,
		[OptionBAFFCode2]				=	NULL,
		[OptionBAFFCode19]				=	NULL,
		[CoverageLevelBAFFCode2]		=	NULL,
		[CoverageLevelBAFFCode19]		=	NULL,
		[CampusProductsID2]				=	NULL,
		[CampusProductsID19]			=	NULL,
		[CampusOptionsID2]				=	NULL,
		[CampusOptionsID19]				=	NULL,
		[CampuseeCoverageLevelsID2]		=	NULL,
		[CampuseeCoverageLevelsID19]	=	NULL,
		[CoverageEndDate2]				=	NULL,
		[CoverageEndDate19]				=	NULL
FROM	DataOutFBOHolmanC07CeridianCOBRADependent AS DOD1
		INNER JOIN DataOutFBOHolmanC07CeridianCOBRADependent AS DOD2
			ON	DOD2.[mapJobsID]	=	DOD1.[mapJobsID]
			AND	DOD2.[MapperID]		=	DOD1.[MapperID]
			AND	DOD2.[ActionFlag] 	= 	'DDENT'
WHERE	DOD1.[mapJobsID] = @intJobsID
AND		DOD1.[ErrorFlag] IS NULL
AND		DOD1.[ActionFlag] != 'DDENT'


/*********************************

	Richard Collins	05/23/2005
	
	Per TD #4015 Added MedPlanName to capture Medical Group Health Plan Name
	
	TD #2146 - Added Options 13-18 for Medical Product 1

**********************************/

UPDATE	DO
SET		DO.[MedPlanName] = 
		CASE WHEN DO.[ProductBAFFCode1] = '1' AND DO.[OptionBAFFCode1] in ('11','13','14','15') THEN 'United Health Care HMO plan'
			 WHEN DO.[ProductBAFFCode1] = '1' AND DO.[OptionBAFFCode1] in ('12','16','17','18')	THEN 'United Health Care POS plan'
			 WHEN DO.[ProductBAFFCode4] = '4' AND DO.[OptionBAFFCode4] in ('13','14','15','16','17','18','19')	THEN 'Aetna POS Medical plan'
		END 
FROM	DataOutFBOHolmanC07CeridianCOBRAParticipant DO
WHERE	DO.[mapJobsID] = @intJobsID


RETURN


ERRORHANDLER:
	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 	THEN 'Error There was a Problem deleting DataOutFBOHolmanC07CeridianCOBRAParticipant.'
			WHEN 2 	THEN 'Error There was a Problem inserting Employee to DataOutFBOHolmanC07CeridianCOBRAParticipant.'
			WHEN 3 	THEN 'Error There was a Problem inserting Dependent to DataOutFBOHolmanC07CeridianCOBRAParticipant.'
			WHEN 4 	THEN 'Error There was a Problem deleting DataOutFBOHolmanC07CeridianCOBRADependent.'
			WHEN 5 	THEN 'Error There was a Problem inserting Dependent to DataOutFBOHolmanC07CeridianCOBRADependent.'
			WHEN 6 	THEN 'Error There was a Problem inserting Dependent to DataOutFBOHolmanC07CeridianCOBRADependent termed.'
			WHEN 7 	THEN 'Error There was a Problem inserting Termed Dental, Aetna, or FSA record to DataOutFBOHolmanC07CeridianCOBRAParticipant.'
			WHEN 8 	THEN 'Error There was a Problem setting data for termed UHC record.'
			WHEN 9 	THEN 'Error There was a Problem setting BenTermDt for non termed UHC record.'
			WHEN 10	THEN 'Error There was a Problem setting BenTermDt for the rest.'
			WHEN 11	THEN 'User-defined procedure exit.'
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
