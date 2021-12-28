create procedure stage.sp_DATAOUT_PLIC_C12_UHC_COBRA(	
														@intEmployersID 	as int,
														@intJobsID 			as int,
														@intFileLoadLogID	as int
														)
AS

SET NOCOUNT ON

/*
	DECLARE @intEmployersID 	int
	DECLARE @intJobsID			int
	DECLARE	@intFileLoadLogID	int
	SET @intEmployersID 		= 49
	SET @intJobsID 				= 376
	SET @intFileLoadLogID		= -1
*/

DECLARE @HCFSAOptionCode	varchar(50)

SET @HCFSAOptionCode = 'HEALTH CARE FLEXIBLE SPENDING ACCOUNT'


--Purge the data for the load
DELETE
FROM	DataOutPLICC12UHCCOBRA
WHERE	mapJobsID = @intJobsID


/************************************************************
	Insert the PERSON Data into  -- DataOutPLICC12UHCCOBRA
************************************************************/
INSERT	INTO DataOutPLICC12UHCCOBRA(
		[mapEmployersID],
		[mapJobsID],
		[mapFileLoadLogID],
		-- [RecordID],
		-- [SubscriberMapperID],
		-- [IsSubscriber],
		[PersonsID],
		[PersonsMapperID],
		-- [DependentsMapperID],
		[MapperID],
		[RecordSource],
		[CampusLocation],
		[OrgField3ID],
		[eeClassID],
		[OrgField1ID],
		[Age],
		[OrgField4ID],
		[OrgDate3],
		-- [MedicalOptionEmployerKey],
		-- [DentalOptionEmployerKey],
		-- [VisionOptionEmployerKey],
		-- [FSAOptionEmployerKey],
		-- [TableRecordIDMedical],
		-- [TableRecordIDDental],
		-- [TableRecordIDVision],
		-- [TableRecordIDFSA],
		[eeEventsID],
		-- [CoverageEndDate],
		-- [EMPLOYER_EIN],
		-- [ACTION_CODE],
		[LAST_NAME],
		[FIRST_NAME],
		[MIDDLE_INITIAL],
		[EMPLOYEE_SSN],
		-- [DEPENDENT_SSN],
		-- [EMPLOYEE_NUMBER],
		[DIVISION],
		[EMPLOYEE_CLASS],
		[RELATIONSHIP],
		[GENDER],
		[HIRE_DATE],
		[BIRTH_DATE],
		[ADDRESS_1],
		[ADDRESS_2],
		[CITY],
		[STATE],
		[ZIP],
		[COUNTRY],
		-- [FILLER_1],
		-- [COBRA_ELIGIBLE],
		-- [PREFERRED_LANGUAGE],
		-- [PHONE_NUMBER],
		-- [E_MAIL_ADDRESS],
		-- [INITIAL_NOTIFICATION_COBRA],
		-- [INITIAL_NOTIFICATION_HIPAA],
		-- [WAITING_START_DATE],
		-- [COVERAGE_BEGIN_DATE],
		-- [FILLER_2],
		-- [QUALIFYING_EVENT_DATE],
		-- [LAST_PRECOBRA_COVERED],
		-- [QUALIFYING_EVENT_TYPE],
		-- [ELIGIBILITY_END_DATE],
		[SEVERANCE_THROUGH],
		-- [SEVERANCE_PERCENT],
		-- [SEVERANCE_MONTHLY],
		-- [SEVERANCE_CREDIT],
		-- [BILLING_START_DATE],
		-- [ELECTION_NOTICE_MAILED_DATE],
		-- [ELECTION_DATE],
		-- [FILLER_3],
		-- [PLAN_NAME1],
		-- [PLAN_COV_CODE1],
		-- [PLAN_COV_START1],
		-- [PLAN_COV_END1],
		-- [PLAN_RATE1],
		-- [PLAN_FILLER1],
		-- [PLAN_NAME2],
		-- [PLAN_COV_CODE2],
		-- [PLAN_COV_START2],
		-- [PLAN_COV_END2],
		-- [PLAN_RATE2],
		-- [PLAN_FILLER2],
		-- [PLAN_NAME3],
		-- [PLAN_COV_CODE3],
		-- [PLAN_COV_START3],
		-- [PLAN_COV_END3],
		-- [PLAN_RATE3],
		-- [PLAN_FILLER3],
		-- [PLAN_NAME4],
		-- [PLAN_COV_CODE4],
		-- [PLAN_COV_START4],
		-- [PLAN_COV_END4],
		-- [PLAN_RATE4],
		-- [PLAN_FILLER4],
		-- [ProductBAFFCode],
		-- [OptionBAFFCode],
		-- [CoverageLevelBAFFCode],
		-- [AdditionalInformation],
		-- [CampusProductsID],
		-- [CampusOptionsID],
		-- [CampuseeCoverageLevelsID],
		-- [ProcessOrder],
		-- [IncludeInFile],
		-- [ArchiveData],
		[ErrorFlag],
		[ActionFlag]
		)
		(
		SELECT 	DISTINCT
				@intEmployersID,                                               	-- [mapEmployersID]
				@intJobsID,                                                    	-- [mapJobsID]
				@intFileLoadLogID,                                           	-- [mapFileLoadLogID]
				-- RecordID,                                                     -- [RecordID]
				-- P.[SubscriberMapperID],                                           -- [SubscriberMapperID]
				-- P.[IsSubscriber],                                                 -- [IsSubscriber]
				P.[PersonsID],                                                  -- [PersonsID]
				P.[MapperID],                                              		-- [PersonsMapperID]
				-- P.[DependentsMapperID],                                         -- [DependentsMapperID]
				P.[MapperID],                                                   -- [MapperID]
				'P',                                               				-- [RecordSource]
				EL.[EmployerKey],                                             	-- [CampusLocation]
				Org3.[EmployerKey],                                             -- [OrgField3ID]
				P.[eeClassID],                                                  -- [eeClassID]
				Org1.[EmployerKey],                                             -- [OrgField1ID]
				[dbo].[CalcAge](P.[DateOfBirth], GETDATE()),   					-- [Age]
				Org4.[EmployerKey],                                             -- [OrgField4ID]
				OrgD.[OrgDate3],                                                   -- [OrgDate3]
				-- P.[MedicalOptionEmployerKey],                                   -- [MedicalOptionEmployerKey]
				-- P.[DentalOptionEmployerKey],                                    -- [DentalOptionEmployerKey]
				-- P.[VisionOptionEmployerKey],                                    -- [VisionOptionEmployerKey]
				-- P.[FSAOptionEmployerKey],                                       -- [FSAOptionEmployerKey]
				-- P.[TableRecordIDMedical],                                         -- [TableRecordIDMedical]
				-- P.[TableRecordIDDental],                                          -- [TableRecordIDDental]
				-- P.[TableRecordIDVision],                                          -- [TableRecordIDVision]
				-- P.[TableRecordIDFSA],                                             -- [TableRecordIDFSA]
				PDCC.[eeEventsID],                                              -- [eeEventsID]
				-- PDCC.[CoverageEndDate],                                         -- [CoverageEndDate]
				-- P.[EMPLOYER_EIN],                                               -- [EMPLOYER_EIN]
				-- P.[ACTION_CODE],                                                -- [ACTION_CODE]
				P.[LastName],                                                  	-- [LAST_NAME]
				P.[FirstName],                                                 	-- [FIRST_NAME]
				P.[MiddleName],                                             	-- [MIDDLE_INITIAL]
				P.[SSN],                                               			-- [EMPLOYEE_SSN]
				-- P.[DEPENDENT_SSN],                                              -- [DEPENDENT_SSN]
				-- P.[EMPLOYEE_NUMBER],                                            -- [EMPLOYEE_NUMBER]
				EL.[EmployerKey],                                               -- [DIVISION]
				Org3.[EmployerKey],                                             -- [EMPLOYEE_CLASS]
				'E',                                               				-- [RELATIONSHIP]
				P.[eeGenderID],                                                 -- [GENDER]
				P.[HireDate],                                                  	-- [HIRE_DATE]
				P.[DateOfBirth],                                                -- [BIRTH_DATE]
				P.[Address],                                                  	-- [ADDRESS_1]
				P.[Address2],                                                  	-- [ADDRESS_2]
				P.[City],                                                       -- [CITY]
				P.[State],                                                      -- [STATE]
				P.[Zip],                                                        -- [ZIP]
				P.[Country],                                                    -- [COUNTRY]
				-- P.[FILLER_1],                                                   -- [FILLER_1]
				-- P.[COBRA_ELIGIBLE],                                             -- [COBRA_ELIGIBLE]
				-- P.[PREFERRED_LANGUAGE],                                         -- [PREFERRED_LANGUAGE]
				-- P.[PHONE_NUMBER],                                               -- [PHONE_NUMBER]
				-- P.[E_MAIL_ADDRESS],                                             -- [E_MAIL_ADDRESS]
				-- P.[INITIAL_NOTIFICATION_COBRA],                                 -- [INITIAL_NOTIFICATION_COBRA]
				-- P.[INITIAL_NOTIFICATION_HIPAA],                                 -- [INITIAL_NOTIFICATION_HIPAA]
				-- P.[HireDate],                                         -- [WAITING_START_DATE]
				-- P.[COVERAGE_BEGIN_DATE],                                        -- [COVERAGE_BEGIN_DATE]
				-- P.[FILLER_2],                                                   -- [FILLER_2]
				-- P.[QUALIFYING_EVENT_DATE],                                      -- [QUALIFYING_EVENT_DATE]
				-- P.[LAST_PRECOBRA_COVERED],                                      -- [LAST_PRECOBRA_COVERED]
				-- P.[QUALIFYING_EVENT_TYPE],                                      -- [QUALIFYING_EVENT_TYPE]
				-- P.[ELIGIBILITY_END_DATE],                                       -- [ELIGIBILITY_END_DATE]
				OrgD.[OrgDate4],                                          			-- [SEVERANCE_THROUGH]
				-- P.[SEVERANCE_PERCENT],                                          -- [SEVERANCE_PERCENT]
				-- P.[SEVERANCE_MONTHLY],                                          -- [SEVERANCE_MONTHLY]
				-- P.[SEVERANCE_CREDIT],                                           -- [SEVERANCE_CREDIT]
				-- P.[BILLING_START_DATE],                                         -- [BILLING_START_DATE]
				-- P.[ELECTION_NOTICE_MAILED_DATE],                                -- [ELECTION_NOTICE_MAILED_DATE]
				-- P.[ELECTION_DATE],                                              -- [ELECTION_DATE]
				-- P.[FILLER_3],                                                   -- [FILLER_3]
				-- P.[PLAN_NAME1],                                                 -- [PLAN_NAME1]
				-- P.[PLAN_COV_CODE1],                                             -- [PLAN_COV_CODE1]
				-- P.[PLAN_COV_START1],                                            -- [PLAN_COV_START1]
				-- P.[PLAN_COV_END1],                                              -- [PLAN_COV_END1]
				-- P.[PLAN_RATE1],                                                 -- [PLAN_RATE1]
				-- P.[PLAN_FILLER1],                                               -- [PLAN_FILLER1]
				-- P.[PLAN_NAME2],                                                 -- [PLAN_NAME2]
				-- P.[PLAN_COV_CODE2],                                             -- [PLAN_COV_CODE2]
				-- P.[PLAN_COV_START2],                                            -- [PLAN_COV_START2]
				-- P.[PLAN_COV_END2],                                              -- [PLAN_COV_END2]
				-- P.[PLAN_RATE2],                                                 -- [PLAN_RATE2]
				-- P.[PLAN_FILLER2],                                               -- [PLAN_FILLER2]
				-- P.[PLAN_NAME3],                                                 -- [PLAN_NAME3]
				-- P.[PLAN_COV_CODE3],                                             -- [PLAN_COV_CODE3]
				-- P.[PLAN_COV_START3],                                            -- [PLAN_COV_START3]
				-- P.[PLAN_COV_END3],                                              -- [PLAN_COV_END3]
				-- P.[PLAN_RATE3],                                                 -- [PLAN_RATE3]
				-- P.[PLAN_FILLER3],                                               -- [PLAN_FILLER3]
				-- P.[PLAN_NAME4],                                                 -- [PLAN_NAME4]
				-- P.[PLAN_COV_CODE4],                                             -- [PLAN_COV_CODE4]
				-- P.[PLAN_COV_START4],                                            -- [PLAN_COV_START4]
				-- P.[PLAN_COV_END4],                                              -- [PLAN_COV_END4]
				-- P.[PLAN_RATE4],                                                 -- [PLAN_RATE4]
				-- P.[PLAN_FILLER4],                                               -- [PLAN_FILLER4]
				-- P.[ProductBAFFCode],                                              -- [ProductBAFFCode]
				-- P.[OptionBAFFCode],                                               -- [OptionBAFFCode]
				-- P.[CoverageLevelBAFFCode],                                        -- [CoverageLevelBAFFCode]
				-- P.[AdditionalInformation],                                        -- [AdditionalInformation]
				-- P.[CampusProductsID],                                             -- [CampusProductsID]
				-- P.[CampusOptionsID],                                              -- [CampusOptionsID]
				-- P.[CampuseeCoverageLevelsID],                                     -- [CampuseeCoverageLevelsID]
				-- P.[ProcessOrder],                                                 -- [ProcessOrder]
				-- P.[IncludeInFile],                                                -- [IncludeInFile]
				-- P.[ArchiveData],                                                  -- [ArchiveData]
				NULL,                                                           -- [ErrorFlag]
				NULL                                                            -- [ActionFlag]

	FROM 	Persons50 P 
			INNER JOIN PersonDependentCobraCoverage45 	AS PDCC	ON 	PDCC.[PersonsID] 	= P.[PersonsID]
			INNER JOIN PersonCoverage50 				AS PC	ON 	PC.[PersonsID] 		= P.[PersonsID]
																AND	PC.[PersonsID] 		= PDCC.[PersonsID]
																AND PC.[ProductsID] 	= PDCC.[ProductsID]
																AND PC.[OptionsID] 		= PDCC.[OptionsID]
			INNER JOIN camEmployersLocation 			AS EL 	ON 	EL.[EmployersLocationID] = P.[EmployersLocationID]
			INNER JOIN camProducts 						AS CP 	ON 	CP.[ProductsID] 	= PDCC.[ProductsID]
			INNER JOIN camOptions 						AS CO	ON 	CO.[ProductsID] 	= PDCC.[ProductsID]
																AND CO.[OptionsID] 		= PDCC.[OptionsID]
			INNER JOIN camClasses 						AS CC 	ON 	CC.[EmployersID] 	= P.[EmployersID]
																AND CC.[eeClassID] 		= P.[eeClassID]
			INNER JOIN PersonOrgValue50					AS Org	ON	Org.[PersonsID]		= P.[PersonsID]
			INNER JOIN camOrgFieldsValues31				AS Org1	ON	Org1.[OrgFieldID]	= Org.[OrgField1ID]
			INNER JOIN camOrgFieldsValues31				AS Org3	ON	Org3.[OrgFieldID]	= Org.[OrgField3ID]
			INNER JOIN camOrgFieldsValues31				AS Org4	ON	Org4.[OrgFieldID]	= Org.[OrgField4ID]
			INNER JOIN PersonOrgDateValue50				AS OrgD	ON	OrgD.[PersonsID]	= P.[PersonsID]
	WHERE	P.[mapJobsID] = @intJobsID
	AND		PDCC.[DependentsID] IS NULL
	AND		ISNULL(PC.[CoverageBeginDate], '') != ISNULL(PDCC.[CoverageEndDate], '')
	AND		P.[DeathDate] IS NULL
	AND		(
					( ( CP.[EmployerKey] = '1' ) 	AND ( CO.[EmployerKey] NOT IN ( '12', '13' ) ) )	-- 1 	== Medical
				OR 	( (CP.[EmployerKey] = '2')		AND ( CO.[EmployerKey] NOT IN ( '5', '6' ) ) )		-- 2 	== Dental
				OR 	( (CP.[EmployerKey] = '3') 		AND ( CO.[EmployerKey] NOT IN ( '2' ) ) )			-- 3 	== Vision
				OR 	( (CP.[EmployerKey] = '17') 	AND ( CO.[OptOutFlag] = 0))							-- 17 	== HealthCare FSA
			)
	AND 	EL.[LocationFlag] = 0															-- Excluding Test Locations
	AND		CAST(CC.[EmployerKey] AS smallint) NOT BETWEEN 10 AND 20						-- Excluding Retirees
	AND		CAST(CC.[EmployerKey] AS smallint) NOT BETWEEN 5 AND 6							-- Excluding Direct Pay
	AND		CAST(CC.[EmployerKey] AS smallint) != 7											-- Excluding COBRA Class
	)
		

/************************************************************
	Insert the DEPENDENT Data into  -- DataOutPLICC12UHCCOBRA
************************************************************/
INSERT	INTO DataOutPLICC12UHCCOBRA(
		[mapEmployersID],
		[mapJobsID],
		[mapFileLoadLogID],
		-- [RecordID],
		-- [SubscriberMapperID],
		-- [IsSubscriber],
		[PersonsID],
		[PersonsMapperID],
		[DependentsMapperID],
		[MapperID],
		[RecordSource],
		[CampusLocation],
		[OrgField3ID],
		[eeClassID],
		[OrgField1ID],
		[Age],
		[OrgField4ID],
		[OrgDate3],
		-- [MedicalOptionEmployerKey],
		-- [DentalOptionEmployerKey],
		-- [VisionOptionEmployerKey],
		-- [FSAOptionEmployerKey],
		-- [TableRecordIDMedical],
		-- [TableRecordIDDental],
		-- [TableRecordIDVision],
		-- [TableRecordIDFSA],
		[eeEventsID],
		-- [CoverageEndDate],
		-- [EMPLOYER_EIN],
		-- [ACTION_CODE],
		[LAST_NAME],
		[FIRST_NAME],
		[MIDDLE_INITIAL],
		[EMPLOYEE_SSN],
		[DEPENDENT_SSN],
		-- [EMPLOYEE_NUMBER],
		[DIVISION],
		[EMPLOYEE_CLASS],
		[RELATIONSHIP],
		[GENDER],
		[HIRE_DATE],
		[BIRTH_DATE],
		[ADDRESS_1],
		[ADDRESS_2],
		[CITY],
		[STATE],
		[ZIP],
		[COUNTRY],
		-- [FILLER_1],
		-- [COBRA_ELIGIBLE],
		-- [PREFERRED_LANGUAGE],
		-- [PHONE_NUMBER],
		-- [E_MAIL_ADDRESS],
		-- [INITIAL_NOTIFICATION_COBRA],
		-- [INITIAL_NOTIFICATION_HIPAA],
		-- [WAITING_START_DATE],
		-- [COVERAGE_BEGIN_DATE],
		-- [FILLER_2],
		-- [QUALIFYING_EVENT_DATE],
		-- [LAST_PRECOBRA_COVERED],
		-- [QUALIFYING_EVENT_TYPE],
		-- [ELIGIBILITY_END_DATE],
		[SEVERANCE_THROUGH],
		-- [SEVERANCE_PERCENT],
		-- [SEVERANCE_MONTHLY],
		-- [SEVERANCE_CREDIT],
		-- [BILLING_START_DATE],
		-- [ELECTION_NOTICE_MAILED_DATE],
		-- [ELECTION_DATE],
		-- [FILLER_3],
		-- [PLAN_NAME1],
		-- [PLAN_COV_CODE1],
		-- [PLAN_COV_START1],
		-- [PLAN_COV_END1],
		-- [PLAN_RATE1],
		-- [PLAN_FILLER1],
		-- [PLAN_NAME2],
		-- [PLAN_COV_CODE2],
		-- [PLAN_COV_START2],
		-- [PLAN_COV_END2],
		-- [PLAN_RATE2],
		-- [PLAN_FILLER2],
		-- [PLAN_NAME3],
		-- [PLAN_COV_CODE3],
		-- [PLAN_COV_START3],
		-- [PLAN_COV_END3],
		-- [PLAN_RATE3],
		-- [PLAN_FILLER3],
		-- [PLAN_NAME4],
		-- [PLAN_COV_CODE4],
		-- [PLAN_COV_START4],
		-- [PLAN_COV_END4],
		-- [PLAN_RATE4],
		-- [PLAN_FILLER4],
		-- [ProductBAFFCode],
		-- [OptionBAFFCode],
		-- [CoverageLevelBAFFCode],
		-- [AdditionalInformation],
		-- [CampusProductsID],
		-- [CampusOptionsID],
		-- [CampuseeCoverageLevelsID],
		-- [ProcessOrder],
		-- [IncludeInFile],
		-- [ArchiveData],
		[ErrorFlag],
		[ActionFlag]
		)
		(
		SELECT 	DISTINCT
				@intEmployersID,                                               	-- [mapEmployersID]
				@intJobsID,                                                    	-- [mapJobsID]
				@intFileLoadLogID,                                           	-- [mapFileLoadLogID]
				-- RecordID,                                                     -- [RecordID]
				-- P.[SubscriberMapperID],                                           -- [SubscriberMapperID]
				-- P.[IsSubscriber],                                                 -- [IsSubscriber]
				P.[PersonsID],                                                  -- [PersonsID]
				P.[MapperID],                                              		-- [PersonsMapperID]
				D.[MapperID],                                         			-- [DependentsMapperID]
				D.[MapperID],                                                   -- [MapperID]
				'D',                                               				-- [RecordSource]
				EL.[EmployerKey],                                             	-- [CampusLocation]
				Org3.[EmployerKey],                                             -- [OrgField3ID]
				P.[eeClassID],                                                  -- [eeClassID]
				Org1.[EmployerKey],                                             -- [OrgField1ID]
				CAST([dbo].[CalcAge](D.[DateOfBirth], GETDATE()) AS varchar),   -- [Age]
				Org4.[EmployerKey],                                             -- [OrgField4ID]
				OrgD.[OrgDate3],                                                   -- [OrgDate3]
				-- P.[MedicalOptionEmployerKey],                                   -- [MedicalOptionEmployerKey]
				-- P.[DentalOptionEmployerKey],                                    -- [DentalOptionEmployerKey]
				-- P.[VisionOptionEmployerKey],                                    -- [VisionOptionEmployerKey]
				-- P.[FSAOptionEmployerKey],                                       -- [FSAOptionEmployerKey]
				-- P.[TableRecordIDMedical],                                         -- [TableRecordIDMedical]
				-- P.[TableRecordIDDental],                                          -- [TableRecordIDDental]
				-- P.[TableRecordIDVision],                                          -- [TableRecordIDVision]
				-- P.[TableRecordIDFSA],                                             -- [TableRecordIDFSA]
				PDCC.[eeEventsID],                                              -- [eeEventsID]
				-- PDCC.[CoverageEndDate],                                         -- [CoverageEndDate]
				-- P.[EMPLOYER_EIN],                                               -- [EMPLOYER_EIN]
				-- P.[ACTION_CODE],                                                -- [ACTION_CODE]
				D.[LastName],                                                  	-- [LAST_NAME]
				D.[FirstName],                                                 	-- [FIRST_NAME]
				D.[MiddleName],                                             	-- [MIDDLE_INITIAL]
				P.[SSN],                                               			-- [EMPLOYEE_SSN]
				D.[SSN],                                              			-- [DEPENDENT_SSN]
				-- P.[EMPLOYEE_NUMBER],                                            -- [EMPLOYEE_NUMBER]
				EL.[EmployerKey],                                               -- [DIVISION]
				Org3.[EmployerKey],                                             -- [EMPLOYEE_CLASS]
				[RELATIONSHIP] = 
					CASE D.[eeDependentRelationID]
						WHEN 1 THEN 'C'
						WHEN 2 THEN 'S'
						WHEN 8 THEN 'W'
						ELSE 'X'
					END,														-- [RELATIONSHIP]
				D.[eeGenderID],                                                 -- [GENDER]
				P.[HireDate],                                                  	-- [HIRE_DATE]
				D.[DateOfBirth],                                                -- [BIRTH_DATE]
				CASE D.[SameAddressAsPerson]
					WHEN 1 THEN P.[Address]
					ELSE 
						CASE LEN(D.[Address])
							WHEN 0 THEN P.[Address]
							ELSE ISNULL(D.[Address], P.[Address])
						END
				END,															-- [ADDRESS_1]
				CASE D.[SameAddressAsPerson]
					WHEN 1 THEN P.[Address2]
					ELSE 
						CASE LEN(D.[Address2])
							WHEN 0 THEN P.[Address2]
							ELSE ISNULL(D.[Address2], P.[Address2])
						END
				END,															-- [ADDRESS_2]
				CASE D.[SameAddressAsPerson]
					WHEN 1 THEN P.[City]
					ELSE 
						CASE LEN(D.[City])
							WHEN 0 THEN P.[City]
							ELSE ISNULL(D.[City], P.[City])
						END
				END,															-- [CITY]
				CASE D.[SameAddressAsPerson]
					WHEN 1 THEN P.[State]
					ELSE 
						CASE LEN(D.[State])
							WHEN 0 THEN P.[State]
							ELSE ISNULL(D.[State], P.[State])
						END
				END,															-- [STATE]
				CASE D.[SameAddressAsPerson]
					WHEN 1 THEN P.[Zip]
					ELSE 
						CASE LEN(D.[Zip])
							WHEN 0 THEN P.[Zip]
							ELSE ISNULL(D.[Zip], P.[Zip])
						END
				END,															-- [ZIP]
				CASE D.[SameAddressAsPerson]
					WHEN 1 THEN P.[Country]
					ELSE 
						CASE LEN(D.[Country])
							WHEN 0 THEN P.[Country]
							ELSE ISNULL(D.[Country], P.[Country])
						END
				END,															-- [COUNTRY]
				-- P.[FILLER_1],                                                   -- [FILLER_1]
				-- P.[COBRA_ELIGIBLE],                                             -- [COBRA_ELIGIBLE]
				-- P.[PREFERRED_LANGUAGE],                                         -- [PREFERRED_LANGUAGE]
				-- P.[PHONE_NUMBER],                                               -- [PHONE_NUMBER]
				-- P.[E_MAIL_ADDRESS],                                             -- [E_MAIL_ADDRESS]
				-- P.[INITIAL_NOTIFICATION_COBRA],                                 -- [INITIAL_NOTIFICATION_COBRA]
				-- P.[INITIAL_NOTIFICATION_HIPAA],                                 -- [INITIAL_NOTIFICATION_HIPAA]
				-- P.[HireDate],                                         -- [WAITING_START_DATE]
				-- P.[COVERAGE_BEGIN_DATE],                                        -- [COVERAGE_BEGIN_DATE]
				-- P.[FILLER_2],                                                   -- [FILLER_2]
				-- P.[QUALIFYING_EVENT_DATE],                                      -- [QUALIFYING_EVENT_DATE]
				-- P.[LAST_PRECOBRA_COVERED],                                      -- [LAST_PRECOBRA_COVERED]
				-- P.[QUALIFYING_EVENT_TYPE],                                      -- [QUALIFYING_EVENT_TYPE]
				-- P.[ELIGIBILITY_END_DATE],                                       -- [ELIGIBILITY_END_DATE]
				OrgD.[OrgDate4],                                          			-- [SEVERANCE_THROUGH]
				-- P.[SEVERANCE_PERCENT],                                          -- [SEVERANCE_PERCENT]
				-- P.[SEVERANCE_MONTHLY],                                          -- [SEVERANCE_MONTHLY]
				-- P.[SEVERANCE_CREDIT],                                           -- [SEVERANCE_CREDIT]
				-- P.[BILLING_START_DATE],                                         -- [BILLING_START_DATE]
				-- P.[ELECTION_NOTICE_MAILED_DATE],                                -- [ELECTION_NOTICE_MAILED_DATE]
				-- P.[ELECTION_DATE],                                              -- [ELECTION_DATE]
				-- P.[FILLER_3],                                                   -- [FILLER_3]
				-- P.[PLAN_NAME1],                                                 -- [PLAN_NAME1]
				-- P.[PLAN_COV_CODE1],                                             -- [PLAN_COV_CODE1]
				-- P.[PLAN_COV_START1],                                            -- [PLAN_COV_START1]
				-- P.[PLAN_COV_END1],                                              -- [PLAN_COV_END1]
				-- P.[PLAN_RATE1],                                                 -- [PLAN_RATE1]
				-- P.[PLAN_FILLER1],                                               -- [PLAN_FILLER1]
				-- P.[PLAN_NAME2],                                                 -- [PLAN_NAME2]
				-- P.[PLAN_COV_CODE2],                                             -- [PLAN_COV_CODE2]
				-- P.[PLAN_COV_START2],                                            -- [PLAN_COV_START2]
				-- P.[PLAN_COV_END2],                                              -- [PLAN_COV_END2]
				-- P.[PLAN_RATE2],                                                 -- [PLAN_RATE2]
				-- P.[PLAN_FILLER2],                                               -- [PLAN_FILLER2]
				-- P.[PLAN_NAME3],                                                 -- [PLAN_NAME3]
				-- P.[PLAN_COV_CODE3],                                             -- [PLAN_COV_CODE3]
				-- P.[PLAN_COV_START3],                                            -- [PLAN_COV_START3]
				-- P.[PLAN_COV_END3],                                              -- [PLAN_COV_END3]
				-- P.[PLAN_RATE3],                                                 -- [PLAN_RATE3]
				-- P.[PLAN_FILLER3],                                               -- [PLAN_FILLER3]
				-- P.[PLAN_NAME4],                                                 -- [PLAN_NAME4]
				-- P.[PLAN_COV_CODE4],                                             -- [PLAN_COV_CODE4]
				-- P.[PLAN_COV_START4],                                            -- [PLAN_COV_START4]
				-- P.[PLAN_COV_END4],                                              -- [PLAN_COV_END4]
				-- P.[PLAN_RATE4],                                                 -- [PLAN_RATE4]
				-- P.[PLAN_FILLER4],                                               -- [PLAN_FILLER4]
				-- P.[ProductBAFFCode],                                              -- [ProductBAFFCode]
				-- P.[OptionBAFFCode],                                               -- [OptionBAFFCode]
				-- P.[CoverageLevelBAFFCode],                                        -- [CoverageLevelBAFFCode]
				-- P.[AdditionalInformation],                                        -- [AdditionalInformation]
				-- P.[CampusProductsID],                                             -- [CampusProductsID]
				-- P.[CampusOptionsID],                                              -- [CampusOptionsID]
				-- P.[CampuseeCoverageLevelsID],                                     -- [CampuseeCoverageLevelsID]
				-- P.[ProcessOrder],                                                 -- [ProcessOrder]
				-- P.[IncludeInFile],                                                -- [IncludeInFile]
				-- P.[ArchiveData],                                                  -- [ArchiveData]
				NULL,                                                           -- [ErrorFlag]
				NULL                                                            -- [ActionFlag]

	FROM 	Persons50 P 
			INNER JOIN Dependents50 					AS D 	ON  D.[PersonsID] 		= P.[PersonsID]
			INNER JOIN PersonDependentCobraCoverage45 	AS PDCC	ON 	PDCC.[PersonsID] 	= P.[PersonsID]
																AND PDCC.[DependentsID] = D.[DependentsID]
			INNER JOIN PersonCoverage50 				AS PC	ON 	PC.[PersonsID] 		= P.[PersonsID]
																AND	PC.[PersonsID] 		= PDCC.[PersonsID]
																AND PC.[ProductsID] 	= PDCC.[ProductsID]
																AND PC.[OptionsID] 		= PDCC.[OptionsID]
			INNER JOIN camEmployersLocation 			AS EL 	ON 	EL.[EmployersLocationID] = P.[EmployersLocationID]
			INNER JOIN camProducts 						AS CP ON 	CP.[ProductsID] 	= PDCC.[ProductsID]
			INNER JOIN camOptions 						AS CO	ON 	CO.[ProductsID] 	= PDCC.[ProductsID]
																AND CO.[OptionsID] 	= PDCC.[OptionsID]
			INNER JOIN camClasses 						AS CC 	ON CC.[EmployersID] 	= P.[EmployersID]
																AND CC.[eeClassID] 		= P.[eeClassID]
			INNER JOIN DependentCoverage50 				AS DC 	ON DC.[DependentsID] 	= D.[DependentsID]
																AND DC.[PersonsCoverageID] = PC.[PersonsCoverageID]
			INNER JOIN cameeDependentRelation 			AS DR	ON DR.[eeDependentRelationID] = D.[eeDependentRelationID]
			INNER JOIN PersonOrgValue50					AS Org	ON	Org.[PersonsID]		= P.[PersonsID]
			INNER JOIN camOrgFieldsValues31				AS Org1	ON	Org1.[OrgFieldID]	= Org.[OrgField1ID]
			INNER JOIN camOrgFieldsValues31				AS Org3	ON	Org3.[OrgFieldID]	= Org.[OrgField3ID]
			INNER JOIN camOrgFieldsValues31				AS Org4	ON	Org4.[OrgFieldID]	= Org.[OrgField4ID]
			INNER JOIN PersonOrgDateValue50				AS OrgD	ON	OrgD.[PersonsID]	= P.[PersonsID]
	WHERE	P.[mapJobsID] = @intJobsID
	AND		ISNULL(DC.[CoverageBeginDate], '') != ISNULL(PDCC.[CoverageEndDate], '')
	AND		(
			(
				(
					CP.[EmployerKey] = '1') 		AND (CO.[EmployerKey] NOT IN ('12', '13')))	-- 1 	== Medical
					OR ((CP.[EmployerKey] = '2')	AND (CO.[EmployerKey] NOT IN ('5', '6')))	-- 2 	== Dental
					OR ((CP.[EmployerKey] = '3') 	AND (CO.[EmployerKey] NOT IN ('2')))		-- 3 	== Vision
					OR ((CP.[EmployerKey] = '17') 	AND (CO.[OptOutFlag] = 0)
				)																				-- 17 	== HealthCare FSA
			)
	AND 	EL.[LocationFlag] = 0																-- Excluding Test Locations
	AND		(
				(
					(CAST(CC.[EmployerKey] AS smallint) NOT BETWEEN 10 AND 20) AND				-- Excluding Retirees
					(CAST(CC.[EmployerKey] AS smallint) NOT BETWEEN 5 AND 6)
				)																				-- Excluding Direct Pay
				OR		
				(
					(
						(CAST(CC.[EmployerKey] AS smallint) BETWEEN 10 AND 20) OR				-- Retirees
						(CAST(CC.[EmployerKey] AS smallint) BETWEEN 5 AND 6)
					)																			-- Direct Pay
					AND (DC.[OverageCoverageFlag] = 1)											-- Overage
					AND	(DR.[RelationType] IN (4, 5))
				)
				OR		
				(
					(
						(CAST(CC.[EmployerKey] AS smallint) BETWEEN 10 AND 20) OR				-- Retirees
						(CAST(CC.[EmployerKey] AS smallint) BETWEEN 5 AND 6)
					)																			-- Direct Pay
					AND	(PDCC.[eeEventsID] = 11)												-- Divorce
				)
			)
	AND		CAST(CC.[EmployerKey] AS smallint) != 7												-- Excluding COBRA Class
	)
		

/************************************************************
	Insert the DEPENDENT Data into  -- DataOutPLICC12UHCCOBRA 2
	This will get Dependents where the Employee has Termed/Death/...
************************************************************/
INSERT	INTO DataOutPLICC12UHCCOBRA(
		[mapEmployersID],
		[mapJobsID],
		[mapFileLoadLogID],
		-- [RecordID],
		-- [SubscriberMapperID],
		-- [IsSubscriber],
		[PersonsID],
		[PersonsMapperID],
		[DependentsMapperID],
		[MapperID],
		[RecordSource],
		[CampusLocation],
		[OrgField3ID],
		-- [CampusProductsID],
		-- [ProductEmployerKey],
		-- [CampusOptionsID],
		-- [OptionsEmployerKey],
		-- [CampuseeCoverageLevelsID],
		-- [IncludeInFile],
		-- [ArchiveData],
		[eeClassID],
		[OrgField1ID],
		[Age],
		[OrgField4ID],
		[OrgDate3],
		-- [MedicalOptionEmployerKey],
		-- [DentalOptionEmployerKey],
		-- [VisionOptionEmployerKey],
		-- [FSAOptionEmployerKey],
		-- [TableRecordIDMedical],
		-- [TableRecordIDDental],
		-- [TableRecordIDVision],
		-- [TableRecordIDFSA],
		[eeEventsID],
		-- [CoverageEndDate],
		-- [EMPLOYER_EIN],
		-- [ACTION_CODE],
		[LAST_NAME],
		[FIRST_NAME],
		[MIDDLE_INITIAL],
		[EMPLOYEE_SSN],
		[DEPENDENT_SSN],
		-- [EMPLOYEE_NUMBER],
		[DIVISION],
		[EMPLOYEE_CLASS],
		[RELATIONSHIP],
		[GENDER],
		[HIRE_DATE],
		[BIRTH_DATE],
		[ADDRESS_1],
		[ADDRESS_2],
		[CITY],
		[STATE],
		[ZIP],
		[COUNTRY],
		-- [FILLER_1],
		-- [COBRA_ELIGIBLE],
		-- [PREFERRED_LANGUAGE],
		-- [PHONE_NUMBER],
		-- [E_MAIL_ADDRESS],
		-- [INITIAL_NOTIFICATION_COBRA],
		-- [INITIAL_NOTIFICATION_HIPAA],
		-- [WAITING_START_DATE],
		-- [COVERAGE_BEGIN_DATE],
		-- [FILLER_2],
		-- [QUALIFYING_EVENT_DATE],
		-- [LAST_PRECOBRA_COVERED],
		-- [QUALIFYING_EVENT_TYPE],
		-- [ELIGIBILITY_END_DATE],
		[SEVERANCE_THROUGH],
		-- [SEVERANCE_PERCENT],
		-- [SEVERANCE_MONTHLY],
		-- [SEVERANCE_CREDIT],
		-- [BILLING_START_DATE],
		-- [ELECTION_NOTICE_MAILED_DATE],
		-- [ELECTION_DATE],
		-- [FILLER_3],
		-- [PLAN_NAME1],
		-- [PLAN_COV_CODE1],
		-- [PLAN_COV_START1],
		-- [PLAN_COV_END1],
		-- [PLAN_RATE1],
		-- [PLAN_FILLER1],
		-- [PLAN_NAME2],
		-- [PLAN_COV_CODE2],
		-- [PLAN_COV_START2],
		-- [PLAN_COV_END2],
		-- [PLAN_RATE2],
		-- [PLAN_FILLER2],
		-- [PLAN_NAME3],
		-- [PLAN_COV_CODE3],
		-- [PLAN_COV_START3],
		-- [PLAN_COV_END3],
		-- [PLAN_RATE3],
		-- [PLAN_FILLER3],
		-- [PLAN_NAME4],
		-- [PLAN_COV_CODE4],
		-- [PLAN_COV_START4],
		-- [PLAN_COV_END4],
		-- [PLAN_RATE4],
		-- [PLAN_FILLER4],
		-- [ProductBAFFCode],
		-- [OptionBAFFCode],
		-- [CoverageLevelBAFFCode],
		-- [AdditionalInformation],
		-- [CampusProductsID],
		-- [CampusOptionsID],
		-- [CampuseeCoverageLevelsID],
		-- [ProcessOrder],
		-- [IncludeInFile],
		-- [ArchiveData],
		[ErrorFlag],
		[ActionFlag]
		)
		(
		SELECT 	DISTINCT
				@intEmployersID,                                               	-- [mapEmployersID]
				@intJobsID,                                                    	-- [mapJobsID]
				@intFileLoadLogID,                                           	-- [mapFileLoadLogID]
				-- RecordID,                                                     -- [RecordID]
				-- P.[SubscriberMapperID],                                           -- [SubscriberMapperID]
				-- P.[IsSubscriber],                                                 -- [IsSubscriber]
				P.[PersonsID],                                                  -- [PersonsID]
				P.[MapperID],                                              		-- [PersonsMapperID]
				D.[MapperID],                                         			-- [DependentsMapperID]
				D.[MapperID],                                                   -- [MapperID]
				'D',                                               				-- [RecordSource]
				EL.[EmployerKey],                                             	-- [CampusLocation]
				Org3.[EmployerKey],                                             -- [OrgField3ID]
				P.[eeClassID],                                                  -- [eeClassID]
				Org1.[EmployerKey],                                             -- [OrgField1ID]
				CAST([dbo].[CalcAge](D.[DateOfBirth], GETDATE()) AS varchar),   -- [Age]
				Org4.[EmployerKey],                                             -- [OrgField4ID]
				OrgD.[OrgDate3],                                                -- [OrgDate3]
				-- P.[MedicalOptionEmployerKey],                                   -- [MedicalOptionEmployerKey]
				-- P.[DentalOptionEmployerKey],                                    -- [DentalOptionEmployerKey]
				-- P.[VisionOptionEmployerKey],                                    -- [VisionOptionEmployerKey]
				-- P.[FSAOptionEmployerKey],                                       -- [FSAOptionEmployerKey]
				-- P.[TableRecordIDMedical],                                         -- [TableRecordIDMedical]
				-- P.[TableRecordIDDental],                                          -- [TableRecordIDDental]
				-- P.[TableRecordIDVision],                                          -- [TableRecordIDVision]
				-- P.[TableRecordIDFSA],                                             -- [TableRecordIDFSA]
				PDCC.[eeEventsID],                                              -- [eeEventsID]
				-- PDCC.[CoverageEndDate],                                         -- [CoverageEndDate]
				-- P.[EMPLOYER_EIN],                                               -- [EMPLOYER_EIN]
				-- P.[ACTION_CODE],                                                -- [ACTION_CODE]
				D.[LastName],                                                  	-- [LAST_NAME]
				D.[FirstName],                                                 	-- [FIRST_NAME]
				D.[MiddleName],                                             	-- [MIDDLE_INITIAL]
				P.[SSN],                                               			-- [EMPLOYEE_SSN]
				D.[SSN],                                              			-- [DEPENDENT_SSN]
				-- P.[EMPLOYEE_NUMBER],                                            -- [EMPLOYEE_NUMBER]
				EL.[EmployerKey],                                               -- [DIVISION]
				Org3.[EmployerKey],                                             -- [EMPLOYEE_CLASS]
				[RELATIONSHIP] = 
					CASE D.[eeDependentRelationID]
						WHEN 1 THEN 'C'
						WHEN 2 THEN 'S'
						WHEN 8 THEN 'W'
						ELSE 'X'
					END,														-- [RELATIONSHIP]
				D.[eeGenderID],                                                 -- [GENDER]
				P.[HireDate],                                                  	-- [HIRE_DATE]
				D.[DateOfBirth],                                                -- [BIRTH_DATE]
				CASE D.[SameAddressAsPerson]
					WHEN 1 THEN P.[Address]
					ELSE 
						CASE LEN(D.[Address])
							WHEN 0 THEN P.[Address]
							ELSE ISNULL(D.[Address], P.[Address])
						END
				END,															-- [ADDRESS_1]
				CASE D.[SameAddressAsPerson]
					WHEN 1 THEN P.[Address2]
					ELSE 
						CASE LEN(D.[Address2])
							WHEN 0 THEN P.[Address2]
							ELSE ISNULL(D.[Address2], P.[Address2])
						END
				END,															-- [ADDRESS_2]
				CASE D.[SameAddressAsPerson]
					WHEN 1 THEN P.[City]
					ELSE 
						CASE LEN(D.[City])
							WHEN 0 THEN P.[City]
							ELSE ISNULL(D.[City], P.[City])
						END
				END,															-- [CITY]
				CASE D.[SameAddressAsPerson]
					WHEN 1 THEN P.[State]
					ELSE 
						CASE LEN(D.[State])
							WHEN 0 THEN P.[State]
							ELSE ISNULL(D.[State], P.[State])
						END
				END,															-- [STATE]
				CASE D.[SameAddressAsPerson]
					WHEN 1 THEN P.[Zip]
					ELSE 
						CASE LEN(D.[Zip])
							WHEN 0 THEN P.[Zip]
							ELSE ISNULL(D.[Zip], P.[Zip])
						END
				END,															-- [ZIP]
				CASE D.[SameAddressAsPerson]
					WHEN 1 THEN P.[Country]
					ELSE 
						CASE LEN(D.[Country])
							WHEN 0 THEN P.[Country]
							ELSE ISNULL(D.[Country], P.[Country])
						END
				END,															-- [COUNTRY]
				-- P.[FILLER_1],                                                   -- [FILLER_1]
				-- P.[COBRA_ELIGIBLE],                                             -- [COBRA_ELIGIBLE]
				-- P.[PREFERRED_LANGUAGE],                                         -- [PREFERRED_LANGUAGE]
				-- P.[PHONE_NUMBER],                                               -- [PHONE_NUMBER]
				-- P.[E_MAIL_ADDRESS],                                             -- [E_MAIL_ADDRESS]
				-- P.[INITIAL_NOTIFICATION_COBRA],                                 -- [INITIAL_NOTIFICATION_COBRA]
				-- P.[INITIAL_NOTIFICATION_HIPAA],                                 -- [INITIAL_NOTIFICATION_HIPAA]
				-- P.[HireDate],                                         -- [WAITING_START_DATE]
				-- P.[COVERAGE_BEGIN_DATE],                                        -- [COVERAGE_BEGIN_DATE]
				-- P.[FILLER_2],                                                   -- [FILLER_2]
				-- P.[QUALIFYING_EVENT_DATE],                                      -- [QUALIFYING_EVENT_DATE]
				-- P.[LAST_PRECOBRA_COVERED],                                      -- [LAST_PRECOBRA_COVERED]
				-- P.[QUALIFYING_EVENT_TYPE],                                      -- [QUALIFYING_EVENT_TYPE]
				-- P.[ELIGIBILITY_END_DATE],                                       -- [ELIGIBILITY_END_DATE]
				OrgD.[OrgDate4],                                          			-- [SEVERANCE_THROUGH]
				-- P.[SEVERANCE_PERCENT],                                          -- [SEVERANCE_PERCENT]
				-- P.[SEVERANCE_MONTHLY],                                          -- [SEVERANCE_MONTHLY]
				-- P.[SEVERANCE_CREDIT],                                           -- [SEVERANCE_CREDIT]
				-- P.[BILLING_START_DATE],                                         -- [BILLING_START_DATE]
				-- P.[ELECTION_NOTICE_MAILED_DATE],                                -- [ELECTION_NOTICE_MAILED_DATE]
				-- P.[ELECTION_DATE],                                              -- [ELECTION_DATE]
				-- P.[FILLER_3],                                                   -- [FILLER_3]
				-- P.[PLAN_NAME1],                                                 -- [PLAN_NAME1]
				-- P.[PLAN_COV_CODE1],                                             -- [PLAN_COV_CODE1]
				-- P.[PLAN_COV_START1],                                            -- [PLAN_COV_START1]
				-- P.[PLAN_COV_END1],                                              -- [PLAN_COV_END1]
				-- P.[PLAN_RATE1],                                                 -- [PLAN_RATE1]
				-- P.[PLAN_FILLER1],                                               -- [PLAN_FILLER1]
				-- P.[PLAN_NAME2],                                                 -- [PLAN_NAME2]
				-- P.[PLAN_COV_CODE2],                                             -- [PLAN_COV_CODE2]
				-- P.[PLAN_COV_START2],                                            -- [PLAN_COV_START2]
				-- P.[PLAN_COV_END2],                                              -- [PLAN_COV_END2]
				-- P.[PLAN_RATE2],                                                 -- [PLAN_RATE2]
				-- P.[PLAN_FILLER2],                                               -- [PLAN_FILLER2]
				-- P.[PLAN_NAME3],                                                 -- [PLAN_NAME3]
				-- P.[PLAN_COV_CODE3],                                             -- [PLAN_COV_CODE3]
				-- P.[PLAN_COV_START3],                                            -- [PLAN_COV_START3]
				-- P.[PLAN_COV_END3],                                              -- [PLAN_COV_END3]
				-- P.[PLAN_RATE3],                                                 -- [PLAN_RATE3]
				-- P.[PLAN_FILLER3],                                               -- [PLAN_FILLER3]
				-- P.[PLAN_NAME4],                                                 -- [PLAN_NAME4]
				-- P.[PLAN_COV_CODE4],                                             -- [PLAN_COV_CODE4]
				-- P.[PLAN_COV_START4],                                            -- [PLAN_COV_START4]
				-- P.[PLAN_COV_END4],                                              -- [PLAN_COV_END4]
				-- P.[PLAN_RATE4],                                                 -- [PLAN_RATE4]
				-- P.[PLAN_FILLER4],                                               -- [PLAN_FILLER4]
				-- P.[ProductBAFFCode],                                              -- [ProductBAFFCode]
				-- P.[OptionBAFFCode],                                               -- [OptionBAFFCode]
				-- P.[CoverageLevelBAFFCode],                                        -- [CoverageLevelBAFFCode]
				-- P.[AdditionalInformation],                                        -- [AdditionalInformation]
				-- P.[CampusProductsID],                                             -- [CampusProductsID]
				-- P.[CampusOptionsID],                                              -- [CampusOptionsID]
				-- P.[CampuseeCoverageLevelsID],                                     -- [CampuseeCoverageLevelsID]
				-- P.[ProcessOrder],                                                 -- [ProcessOrder]
				-- P.[IncludeInFile],                                                -- [IncludeInFile]
				-- P.[ArchiveData],                                                  -- [ArchiveData]
				NULL,                                                           -- [ErrorFlag]
				NULL                                                            -- [ActionFlag]

	FROM 	Persons50 P 
			INNER JOIN Dependents50 					AS D 	ON  D.[PersonsID] 		= P.[PersonsID]
			INNER JOIN PersonDependentCobraCoverage45 	AS PDCC	ON 	PDCC.[PersonsID] 	= P.[PersonsID]
																-- AND PDCC.[DependentsID] = D.[DependentsID]
			INNER JOIN PersonCoverage50 				AS PC	ON 	PC.[PersonsID] 		= P.[PersonsID]
																AND	PC.[PersonsID] 		= PDCC.[PersonsID]
																AND PC.[ProductsID] 	= PDCC.[ProductsID]
																AND PC.[OptionsID] 		= PDCC.[OptionsID]
			INNER JOIN DependentCoverage50 				AS DC 	ON 	DC.[DependentsID] 	= D.[DependentsID]
																AND DC.[PersonsCoverageID] = PC.[PersonsCoverageID]
																AND	DC.[eeEventID] 		= PDCC.[eeEventsID]	--CCR Added More Join to force strict on same event
																AND	DC.[EventDate] 		= PDCC.[EventDate]
			INNER JOIN camEmployersLocation 			AS EL 	ON 	EL.[EmployersLocationID] = P.[EmployersLocationID]
			INNER JOIN camProducts 						AS CP 	ON 	CP.[ProductsID] 	= PDCC.[ProductsID]
			INNER JOIN camOptions 						AS CO	ON 	CO.[ProductsID] 	= PDCC.[ProductsID]
																AND CO.[OptionsID] 		= PDCC.[OptionsID]
			INNER JOIN camClasses 						AS CC 	ON 	CC.[EmployersID] 	= P.[EmployersID]
																AND CC.[eeClassID] 		= P.[eeClassID]
			INNER JOIN cameeDependentRelation 			AS DR	ON 	DR.[eeDependentRelationID] = D.[eeDependentRelationID]
			INNER JOIN PersonOrgValue50					AS Org	ON	Org.[PersonsID]		= P.[PersonsID]
			INNER JOIN camOrgFieldsValues31				AS Org1	ON	Org1.[OrgFieldID]	= Org.[OrgField1ID]
			INNER JOIN camOrgFieldsValues31				AS Org3	ON	Org3.[OrgFieldID]	= Org.[OrgField3ID]
			INNER JOIN camOrgFieldsValues31				AS Org4	ON	Org4.[OrgFieldID]	= Org.[OrgField4ID]
			INNER JOIN PersonOrgDateValue50				AS OrgD	ON	OrgD.[PersonsID]	= P.[PersonsID]
	WHERE	P.[mapJobsID] = @intJobsID
	AND		ISNULL(DC.[CoverageBeginDate], '') != ISNULL(PDCC.[CoverageEndDate], '')
	AND		(
			(
				(
					CP.[EmployerKey] = '1') 		AND (CO.[EmployerKey] NOT IN ('12', '13')))	-- 1 	== Medical
					OR ((CP.[EmployerKey] = '2')	AND (CO.[EmployerKey] NOT IN ('5', '6')))	-- 2 	== Dental
					OR ((CP.[EmployerKey] = '3') 	AND (CO.[EmployerKey] NOT IN ('2')))		-- 3 	== Vision
					OR ((CP.[EmployerKey] = '17') 	AND (CO.[OptOutFlag] = 0)
				)																				-- 17 	== HealthCare FSA
			)
	AND 	EL.[LocationFlag] = 0																-- Excluding Test Locations
	AND		P.[TerminationDate] IS NOT NULL
	AND		PDCC.[eeEventsID] = 36																-- 36	== Status To Termination
	AND		D.[MapperID] NOT IN
			(
				SELECT	DependentsMapperID
				FROM	DataOutPLICC12UHCCOBRA
				WHERE	mapJobsID = @intJobsID
				AND		RecordSource = 'D'
				AND		DependentsMapperID IS NOT NULL
			)
	AND		D.[DependentsID] NOT IN
			(
				SELECT	DependentsID
				FROM	PersonDependentCobraCoverage45
				WHERE	PersonsID = D.PersonsID
				AND		DependentsID IS NOT NULL
			)
	AND		(
				(
					(CAST(CC.[EmployerKey] AS smallint) NOT BETWEEN 10 	AND 20) AND				-- Excluding Retirees
					(CAST(CC.[EmployerKey] AS smallint) NOT BETWEEN 5 	AND 6)
				)																				-- Excluding Direct Pay
				OR		
				(
					(
						(CAST(CC.[EmployerKey] AS smallint) BETWEEN 10 AND 20) OR				-- Retirees
						(CAST(CC.[EmployerKey] AS smallint) BETWEEN 5 AND 6)
					)																			-- Direct Pay
					AND (DC.[OverageCoverageFlag] = 1)											-- Overage
					AND	(DR.[RelationType] IN (4, 5))
				)
				OR		
				(
					(
						(CAST(CC.[EmployerKey] AS smallint) BETWEEN 10 AND 20) OR				-- Retirees
						(CAST(CC.[EmployerKey] AS smallint) BETWEEN 5 AND 6)
					)																			-- Direct Pay
					AND	(PDCC.[eeEventsID] = 11)												-- Divorce
				)
			)
	AND		CAST(CC.[EmployerKey] AS smallint) != 7												-- Excluding COBRA Class
	)


/************************************************************
	Insert the DEPENDENT Data into  -- DataOutPLICC12UHCCOBRA 3
	This will get Dependents where the Employee has Termed/Death/...
************************************************************/
INSERT	INTO DataOutPLICC12UHCCOBRA(
		[mapEmployersID],
		[mapJobsID],
		[mapFileLoadLogID],
		-- [RecordID],
		-- [SubscriberMapperID],
		-- [IsSubscriber],
		[PersonsID],
		[PersonsMapperID],
		[DependentsMapperID],
		[MapperID],
		[RecordSource],
		[CampusLocation],
		[OrgField3ID],
		-- [CampusProductsID],
		-- [ProductEmployerKey],
		-- [CampusOptionsID],
		-- [OptionsEmployerKey],
		-- [CampuseeCoverageLevelsID],
		-- [IncludeInFile],
		-- [ArchiveData],
		[eeClassID],
		[OrgField1ID],
		[Age],
		[OrgField4ID],
		[OrgDate3],
		-- [MedicalOptionEmployerKey],
		-- [DentalOptionEmployerKey],
		-- [VisionOptionEmployerKey],
		-- [FSAOptionEmployerKey],
		-- [TableRecordIDMedical],
		-- [TableRecordIDDental],
		-- [TableRecordIDVision],
		-- [TableRecordIDFSA],
		[eeEventsID],
		-- [CoverageEndDate],
		-- [EMPLOYER_EIN],
		-- [ACTION_CODE],
		[LAST_NAME],
		[FIRST_NAME],
		[MIDDLE_INITIAL],
		[EMPLOYEE_SSN],
		[DEPENDENT_SSN],
		-- [EMPLOYEE_NUMBER],
		[DIVISION],
		[EMPLOYEE_CLASS],
		[RELATIONSHIP],
		[GENDER],
		[HIRE_DATE],
		[BIRTH_DATE],
		[ADDRESS_1],
		[ADDRESS_2],
		[CITY],
		[STATE],
		[ZIP],
		[COUNTRY],
		-- [FILLER_1],
		-- [COBRA_ELIGIBLE],
		-- [PREFERRED_LANGUAGE],
		-- [PHONE_NUMBER],
		-- [E_MAIL_ADDRESS],
		-- [INITIAL_NOTIFICATION_COBRA],
		-- [INITIAL_NOTIFICATION_HIPAA],
		-- [WAITING_START_DATE],
		-- [COVERAGE_BEGIN_DATE],
		-- [FILLER_2],
		-- [QUALIFYING_EVENT_DATE],
		-- [LAST_PRECOBRA_COVERED],
		-- [QUALIFYING_EVENT_TYPE],
		-- [ELIGIBILITY_END_DATE],
		[SEVERANCE_THROUGH],
		-- [SEVERANCE_PERCENT],
		-- [SEVERANCE_MONTHLY],
		-- [SEVERANCE_CREDIT],
		-- [BILLING_START_DATE],
		-- [ELECTION_NOTICE_MAILED_DATE],
		-- [ELECTION_DATE],
		-- [FILLER_3],
		-- [PLAN_NAME1],
		-- [PLAN_COV_CODE1],
		-- [PLAN_COV_START1],
		-- [PLAN_COV_END1],
		-- [PLAN_RATE1],
		-- [PLAN_FILLER1],
		-- [PLAN_NAME2],
		-- [PLAN_COV_CODE2],
		-- [PLAN_COV_START2],
		-- [PLAN_COV_END2],
		-- [PLAN_RATE2],
		-- [PLAN_FILLER2],
		-- [PLAN_NAME3],
		-- [PLAN_COV_CODE3],
		-- [PLAN_COV_START3],
		-- [PLAN_COV_END3],
		-- [PLAN_RATE3],
		-- [PLAN_FILLER3],
		-- [PLAN_NAME4],
		-- [PLAN_COV_CODE4],
		-- [PLAN_COV_START4],
		-- [PLAN_COV_END4],
		-- [PLAN_RATE4],
		-- [PLAN_FILLER4],
		-- [ProductBAFFCode],
		-- [OptionBAFFCode],
		-- [CoverageLevelBAFFCode],
		-- [AdditionalInformation],
		-- [CampusProductsID],
		-- [CampusOptionsID],
		-- [CampuseeCoverageLevelsID],
		-- [ProcessOrder],
		-- [IncludeInFile],
		-- [ArchiveData],
		[ErrorFlag],
		[ActionFlag]
		)
		(
		SELECT 	DISTINCT
				@intEmployersID,                                               	-- [mapEmployersID]
				@intJobsID,                                                    	-- [mapJobsID]
				@intFileLoadLogID,                                           	-- [mapFileLoadLogID]
				-- RecordID,                                                     -- [RecordID]
				-- P.[SubscriberMapperID],                                           -- [SubscriberMapperID]
				-- P.[IsSubscriber],                                                 -- [IsSubscriber]
				P.[PersonsID],                                                  -- [PersonsID]
				P.[MapperID],                                              		-- [PersonsMapperID]
				D.[MapperID],                                         			-- [DependentsMapperID]
				D.[MapperID],                                                   -- [MapperID]
				'D',                                               				-- [RecordSource]
				EL.[EmployerKey],                                             	-- [CampusLocation]
				Org3.[EmployerKey],                                             -- [OrgField3ID]
				P.[eeClassID],                                                  -- [eeClassID]
				Org1.[EmployerKey],                                             -- [OrgField1ID]
				CAST([dbo].[CalcAge](D.[DateOfBirth], GETDATE()) AS varchar),   -- [Age]
				Org4.[EmployerKey],                                             -- [OrgField4ID]
				OrgD.[OrgDate3],                                                -- [OrgDate3]
				-- P.[MedicalOptionEmployerKey],                                   -- [MedicalOptionEmployerKey]
				-- P.[DentalOptionEmployerKey],                                    -- [DentalOptionEmployerKey]
				-- P.[VisionOptionEmployerKey],                                    -- [VisionOptionEmployerKey]
				-- P.[FSAOptionEmployerKey],                                       -- [FSAOptionEmployerKey]
				-- P.[TableRecordIDMedical],                                         -- [TableRecordIDMedical]
				-- P.[TableRecordIDDental],                                          -- [TableRecordIDDental]
				-- P.[TableRecordIDVision],                                          -- [TableRecordIDVision]
				-- P.[TableRecordIDFSA],                                             -- [TableRecordIDFSA]
				PDCC.[eeEventsID],                                              -- [eeEventsID]
				-- PDCC.[CoverageEndDate],                                         -- [CoverageEndDate]
				-- P.[EMPLOYER_EIN],                                               -- [EMPLOYER_EIN]
				-- P.[ACTION_CODE],                                                -- [ACTION_CODE]
				D.[LastName],                                                  	-- [LAST_NAME]
				D.[FirstName],                                                 	-- [FIRST_NAME]
				D.[MiddleName],                                             	-- [MIDDLE_INITIAL]
				P.[SSN],                                               			-- [EMPLOYEE_SSN]
				D.[SSN],                                              			-- [DEPENDENT_SSN]
				-- P.[EMPLOYEE_NUMBER],                                            -- [EMPLOYEE_NUMBER]
				EL.[EmployerKey],                                               -- [DIVISION]
				Org3.[EmployerKey],                                             -- [EMPLOYEE_CLASS]
				[RELATIONSHIP] = 
					CASE D.[eeDependentRelationID]
						WHEN 1 THEN 'C'
						WHEN 2 THEN 'S'
						WHEN 8 THEN 'W'
						ELSE 'X'
					END,														-- [RELATIONSHIP]
				D.[eeGenderID],                                                 -- [GENDER]
				P.[HireDate],                                                  	-- [HIRE_DATE]
				D.[DateOfBirth],                                                -- [BIRTH_DATE]
				CASE D.[SameAddressAsPerson]
					WHEN 1 THEN P.[Address]
					ELSE 
						CASE LEN(D.[Address])
							WHEN 0 THEN P.[Address]
							ELSE ISNULL(D.[Address], P.[Address])
						END
				END,															-- [ADDRESS_1]
				CASE D.[SameAddressAsPerson]
					WHEN 1 THEN P.[Address2]
					ELSE 
						CASE LEN(D.[Address2])
							WHEN 0 THEN P.[Address2]
							ELSE ISNULL(D.[Address2], P.[Address2])
						END
				END,															-- [ADDRESS_2]
				CASE D.[SameAddressAsPerson]
					WHEN 1 THEN P.[City]
					ELSE 
						CASE LEN(D.[City])
							WHEN 0 THEN P.[City]
							ELSE ISNULL(D.[City], P.[City])
						END
				END,															-- [CITY]
				CASE D.[SameAddressAsPerson]
					WHEN 1 THEN P.[State]
					ELSE 
						CASE LEN(D.[State])
							WHEN 0 THEN P.[State]
							ELSE ISNULL(D.[State], P.[State])
						END
				END,															-- [STATE]
				CASE D.[SameAddressAsPerson]
					WHEN 1 THEN P.[Zip]
					ELSE 
						CASE LEN(D.[Zip])
							WHEN 0 THEN P.[Zip]
							ELSE ISNULL(D.[Zip], P.[Zip])
						END
				END,															-- [ZIP]
				CASE D.[SameAddressAsPerson]
					WHEN 1 THEN P.[Country]
					ELSE 
						CASE LEN(D.[Country])
							WHEN 0 THEN P.[Country]
							ELSE ISNULL(D.[Country], P.[Country])
						END
				END,															-- [COUNTRY]
				-- P.[FILLER_1],                                                   -- [FILLER_1]
				-- P.[COBRA_ELIGIBLE],                                             -- [COBRA_ELIGIBLE]
				-- P.[PREFERRED_LANGUAGE],                                         -- [PREFERRED_LANGUAGE]
				-- P.[PHONE_NUMBER],                                               -- [PHONE_NUMBER]
				-- P.[E_MAIL_ADDRESS],                                             -- [E_MAIL_ADDRESS]
				-- P.[INITIAL_NOTIFICATION_COBRA],                                 -- [INITIAL_NOTIFICATION_COBRA]
				-- P.[INITIAL_NOTIFICATION_HIPAA],                                 -- [INITIAL_NOTIFICATION_HIPAA]
				-- P.[HireDate],                                         -- [WAITING_START_DATE]
				-- P.[COVERAGE_BEGIN_DATE],                                        -- [COVERAGE_BEGIN_DATE]
				-- P.[FILLER_2],                                                   -- [FILLER_2]
				-- P.[QUALIFYING_EVENT_DATE],                                      -- [QUALIFYING_EVENT_DATE]
				-- P.[LAST_PRECOBRA_COVERED],                                      -- [LAST_PRECOBRA_COVERED]
				-- P.[QUALIFYING_EVENT_TYPE],                                      -- [QUALIFYING_EVENT_TYPE]
				-- P.[ELIGIBILITY_END_DATE],                                       -- [ELIGIBILITY_END_DATE]
				OrgD.[OrgDate4],                                          			-- [SEVERANCE_THROUGH]
				-- P.[SEVERANCE_PERCENT],                                          -- [SEVERANCE_PERCENT]
				-- P.[SEVERANCE_MONTHLY],                                          -- [SEVERANCE_MONTHLY]
				-- P.[SEVERANCE_CREDIT],                                           -- [SEVERANCE_CREDIT]
				-- P.[BILLING_START_DATE],                                         -- [BILLING_START_DATE]
				-- P.[ELECTION_NOTICE_MAILED_DATE],                                -- [ELECTION_NOTICE_MAILED_DATE]
				-- P.[ELECTION_DATE],                                              -- [ELECTION_DATE]
				-- P.[FILLER_3],                                                   -- [FILLER_3]
				-- P.[PLAN_NAME1],                                                 -- [PLAN_NAME1]
				-- P.[PLAN_COV_CODE1],                                             -- [PLAN_COV_CODE1]
				-- P.[PLAN_COV_START1],                                            -- [PLAN_COV_START1]
				-- P.[PLAN_COV_END1],                                              -- [PLAN_COV_END1]
				-- P.[PLAN_RATE1],                                                 -- [PLAN_RATE1]
				-- P.[PLAN_FILLER1],                                               -- [PLAN_FILLER1]
				-- P.[PLAN_NAME2],                                                 -- [PLAN_NAME2]
				-- P.[PLAN_COV_CODE2],                                             -- [PLAN_COV_CODE2]
				-- P.[PLAN_COV_START2],                                            -- [PLAN_COV_START2]
				-- P.[PLAN_COV_END2],                                              -- [PLAN_COV_END2]
				-- P.[PLAN_RATE2],                                                 -- [PLAN_RATE2]
				-- P.[PLAN_FILLER2],                                               -- [PLAN_FILLER2]
				-- P.[PLAN_NAME3],                                                 -- [PLAN_NAME3]
				-- P.[PLAN_COV_CODE3],                                             -- [PLAN_COV_CODE3]
				-- P.[PLAN_COV_START3],                                            -- [PLAN_COV_START3]
				-- P.[PLAN_COV_END3],                                              -- [PLAN_COV_END3]
				-- P.[PLAN_RATE3],                                                 -- [PLAN_RATE3]
				-- P.[PLAN_FILLER3],                                               -- [PLAN_FILLER3]
				-- P.[PLAN_NAME4],                                                 -- [PLAN_NAME4]
				-- P.[PLAN_COV_CODE4],                                             -- [PLAN_COV_CODE4]
				-- P.[PLAN_COV_START4],                                            -- [PLAN_COV_START4]
				-- P.[PLAN_COV_END4],                                              -- [PLAN_COV_END4]
				-- P.[PLAN_RATE4],                                                 -- [PLAN_RATE4]
				-- P.[PLAN_FILLER4],                                               -- [PLAN_FILLER4]
				-- P.[ProductBAFFCode],                                              -- [ProductBAFFCode]
				-- P.[OptionBAFFCode],                                               -- [OptionBAFFCode]
				-- P.[CoverageLevelBAFFCode],                                        -- [CoverageLevelBAFFCode]
				-- P.[AdditionalInformation],                                        -- [AdditionalInformation]
				-- P.[CampusProductsID],                                             -- [CampusProductsID]
				-- P.[CampusOptionsID],                                              -- [CampusOptionsID]
				-- P.[CampuseeCoverageLevelsID],                                     -- [CampuseeCoverageLevelsID]
				-- P.[ProcessOrder],                                                 -- [ProcessOrder]
				-- P.[IncludeInFile],                                                -- [IncludeInFile]
				-- P.[ArchiveData],                                                  -- [ArchiveData]
				NULL,                                                           -- [ErrorFlag]
				NULL                                                            -- [ActionFlag]

	FROM 	Persons50 P 
			INNER JOIN Dependents50 					AS D 	ON  D.[PersonsID] 		= P.[PersonsID]
			INNER JOIN PersonDependentCobraCoverage45 	AS PDCC	ON 	PDCC.[PersonsID] 	= P.[PersonsID]
																-- AND PDCC.[DependentsID] = D.[DependentsID]
			INNER JOIN PersonCoverage50 				AS PC	ON 	PC.[PersonsID] 		= P.[PersonsID]
																AND	PC.[PersonsID] 		= PDCC.[PersonsID]
																AND PC.[ProductsID] 	= PDCC.[ProductsID]
																AND PC.[OptionsID] 		= PDCC.[OptionsID]
			INNER JOIN DependentCoverage50 				AS DC 	ON 	DC.[DependentsID] 	= D.[DependentsID]
																AND DC.[PersonsCoverageID] = PC.[PersonsCoverageID]
																AND	DC.[eeEventID] 		= PDCC.[eeEventsID]	--CCR Added More Join to force strict on same event
																AND	DC.[EventDate] 		= PDCC.[EventDate]
			INNER JOIN camEmployersLocation 			AS EL 	ON 	EL.[EmployersLocationID] = P.[EmployersLocationID]
			INNER JOIN camProducts 						AS CP 	ON 	CP.[ProductsID] 	= PDCC.[ProductsID]
			INNER JOIN camOptions 						AS CO	ON 	CO.[ProductsID] 	= PDCC.[ProductsID]
																AND CO.[OptionsID] 		= PDCC.[OptionsID]
			INNER JOIN camClasses 						AS CC 	ON 	CC.[EmployersID] 	= P.[EmployersID]
																AND CC.[eeClassID] 		= P.[eeClassID]
			INNER JOIN cameeDependentRelation 			AS DR	ON 	DR.[eeDependentRelationID] = D.[eeDependentRelationID]
			INNER JOIN PersonOrgValue50					AS Org	ON	Org.[PersonsID]		= P.[PersonsID]
			INNER JOIN camOrgFieldsValues31				AS Org1	ON	Org1.[OrgFieldID]	= Org.[OrgField1ID]
			INNER JOIN camOrgFieldsValues31				AS Org3	ON	Org3.[OrgFieldID]	= Org.[OrgField3ID]
			INNER JOIN camOrgFieldsValues31				AS Org4	ON	Org4.[OrgFieldID]	= Org.[OrgField4ID]
			INNER JOIN PersonOrgDateValue50				AS OrgD	ON	OrgD.[PersonsID]	= P.[PersonsID]
	WHERE	P.[mapJobsID] = @intJobsID
	AND		ISNULL(DC.[CoverageBeginDate], '') != ISNULL(PDCC.[CoverageEndDate], '')
	AND		(
			(
				(
					CP.[EmployerKey] = '1') 		AND (CO.[EmployerKey] NOT IN ('12', '13')))	-- 1 	== Medical
					OR ((CP.[EmployerKey] = '2')	AND (CO.[EmployerKey] NOT IN ('5', '6')))	-- 2 	== Dental
					OR ((CP.[EmployerKey] = '3') 	AND (CO.[EmployerKey] NOT IN ('2')))		-- 3 	== Vision
					OR ((CP.[EmployerKey] = '17') 	AND (CO.[OptOutFlag] = 0)
				)																				-- 17 	== HealthCare FSA
			)
	AND 	EL.[LocationFlag] = 0																-- Excluding Test Locations
	AND		PDCC.[eeEventsID] = 37																-- 37	== Status To Death
	AND		D.[MapperID] NOT IN
			(
				SELECT	DependentsMapperID
				FROM	DataOutPLICC12UHCCOBRA
				WHERE	mapJobsID = @intJobsID
				AND		RecordSource = 'D'
				AND		DependentsMapperID IS NOT NULL
			)
	AND		D.[DependentsID] NOT IN
			(
				SELECT	DependentsID
				FROM	PersonDependentCobraCoverage45
				WHERE	PersonsID = D.PersonsID
				AND		DependentsID IS NOT NULL
			)
	AND		(
				(
					(CAST(CC.[EmployerKey] AS smallint) NOT BETWEEN 10 	AND 20) AND				-- Excluding Retirees
					(CAST(CC.[EmployerKey] AS smallint) NOT BETWEEN 5 	AND 6)
				)																				-- Excluding Direct Pay
				OR		
				(
					(
						(CAST(CC.[EmployerKey] AS smallint) BETWEEN 10 AND 20) OR				-- Retirees
						(CAST(CC.[EmployerKey] AS smallint) BETWEEN 5 AND 6)
					)																			-- Direct Pay
					AND (DC.[OverageCoverageFlag] = 1)											-- Overage
					AND	(DR.[RelationType] IN (4, 5))
				)
				OR		
				(
					(
						(CAST(CC.[EmployerKey] AS smallint) BETWEEN 10 AND 20) OR				-- Retirees
						(CAST(CC.[EmployerKey] AS smallint) BETWEEN 5 AND 6)
					)																			-- Direct Pay
					AND	(PDCC.[eeEventsID] = 11)												-- Divorce
				)
			)
	AND		CAST(CC.[EmployerKey] AS smallint) != 7												-- Excluding COBRA Class
	)


/************************************************************
	Add an Employee record if there is not one for a matching
	Dependent record
************************************************************/
create table #Temp
      (PersonsID	int)


INSERT	INTO #Temp

SELECT	DISTINCT [PersonsID]
FROM	DataOutPLICC12UHCCOBRA AS UHCD
WHERE	UHCD.[mapJobsID] = @intJobsID
AND		UHCD.[RecordSource] = 'D'
AND		UHCD.[PersonsID] NOT IN
		(
			SELECT	DISTINCT [PersonsID]
			FROM	DataOutPLICC12UHCCOBRA AS UHCE
			WHERE	UHCE.[mapJobsID] = @intJobsID
			AND		UHCE.[RecordSource] = 'P'
		)


/************************************************************
	Insert the PERSON Data into  -- DataOutPLICC12UHCCOBRA
************************************************************/
INSERT	INTO DataOutPLICC12UHCCOBRA(
		[mapEmployersID],
		[mapJobsID],
		[mapFileLoadLogID],
		-- [RecordID],
		-- [SubscriberMapperID],
		-- [IsSubscriber],
		[PersonsID],
		[PersonsMapperID],
		-- [DependentsMapperID],
		[MapperID],
		[RecordSource],
		[CampusLocation],
		[OrgField3ID],
		[eeClassID],
		[OrgField1ID],
		[Age],
		[OrgField4ID],
		[OrgDate3],
		-- [MedicalOptionEmployerKey],
		-- [DentalOptionEmployerKey],
		-- [VisionOptionEmployerKey],
		-- [FSAOptionEmployerKey],
		-- [TableRecordIDMedical],
		-- [TableRecordIDDental],
		-- [TableRecordIDVision],
		-- [TableRecordIDFSA],
		[eeEventsID],
		-- [CoverageEndDate],
		-- [EMPLOYER_EIN],
		-- [ACTION_CODE],
		[LAST_NAME],
		[FIRST_NAME],
		[MIDDLE_INITIAL],
		[EMPLOYEE_SSN],
		-- [DEPENDENT_SSN],
		-- [EMPLOYEE_NUMBER],
		[DIVISION],
		[EMPLOYEE_CLASS],
		[RELATIONSHIP],
		[GENDER],
		[HIRE_DATE],
		[BIRTH_DATE],
		[ADDRESS_1],
		[ADDRESS_2],
		[CITY],
		[STATE],
		[ZIP],
		[COUNTRY],
		-- [FILLER_1],
		-- [COBRA_ELIGIBLE],
		-- [PREFERRED_LANGUAGE],
		-- [PHONE_NUMBER],
		-- [E_MAIL_ADDRESS],
		-- [INITIAL_NOTIFICATION_COBRA],
		-- [INITIAL_NOTIFICATION_HIPAA],
		-- [WAITING_START_DATE],
		-- [COVERAGE_BEGIN_DATE],
		-- [FILLER_2],
		-- [QUALIFYING_EVENT_DATE],
		-- [LAST_PRECOBRA_COVERED],
		-- [QUALIFYING_EVENT_TYPE],
		-- [ELIGIBILITY_END_DATE],
		[SEVERANCE_THROUGH],
		-- [SEVERANCE_PERCENT],
		-- [SEVERANCE_MONTHLY],
		-- [SEVERANCE_CREDIT],
		-- [BILLING_START_DATE],
		-- [ELECTION_NOTICE_MAILED_DATE],
		-- [ELECTION_DATE],
		-- [FILLER_3],
		-- [PLAN_NAME1],
		-- [PLAN_COV_CODE1],
		-- [PLAN_COV_START1],
		-- [PLAN_COV_END1],
		-- [PLAN_RATE1],
		-- [PLAN_FILLER1],
		-- [PLAN_NAME2],
		-- [PLAN_COV_CODE2],
		-- [PLAN_COV_START2],
		-- [PLAN_COV_END2],
		-- [PLAN_RATE2],
		-- [PLAN_FILLER2],
		-- [PLAN_NAME3],
		-- [PLAN_COV_CODE3],
		-- [PLAN_COV_START3],
		-- [PLAN_COV_END3],
		-- [PLAN_RATE3],
		-- [PLAN_FILLER3],
		-- [PLAN_NAME4],
		-- [PLAN_COV_CODE4],
		-- [PLAN_COV_START4],
		-- [PLAN_COV_END4],
		-- [PLAN_RATE4],
		-- [PLAN_FILLER4],
		-- [ProductBAFFCode],
		-- [OptionBAFFCode],
		-- [CoverageLevelBAFFCode],
		-- [AdditionalInformation],
		-- [CampusProductsID],
		-- [CampusOptionsID],
		-- [CampuseeCoverageLevelsID],
		-- [ProcessOrder],
		-- [IncludeInFile],
		-- [ArchiveData],
		[ErrorFlag],
		[ActionFlag]
		)
		(
		SELECT 	DISTINCT
				@intEmployersID,                                               	-- [mapEmployersID]
				@intJobsID,                                                    	-- [mapJobsID]
				@intFileLoadLogID,                                           	-- [mapFileLoadLogID]
				-- RecordID,                                                     -- [RecordID]
				-- P.[SubscriberMapperID],                                           -- [SubscriberMapperID]
				-- P.[IsSubscriber],                                                 -- [IsSubscriber]
				P.[PersonsID],                                                  -- [PersonsID]
				P.[MapperID],                                              		-- [PersonsMapperID]
				-- P.[DependentsMapperID],                                         -- [DependentsMapperID]
				P.[MapperID],                                                   -- [MapperID]
				'P',                                               				-- [RecordSource]
				UHC.[CampusLocation],                                           -- [CampusLocation]
				UHC.[OrgField3ID],                                             	-- [OrgField3ID]
				UHC.[eeClassID],                                                -- [eeClassID]
				UHC.[OrgField1ID],                                             	-- [OrgField1ID]
				[dbo].[CalcAge](P.[DateOfBirth], GETDATE()),   					-- [Age]
				UHC.[OrgField4ID],                                             	-- [OrgField4ID]
				UHC.[OrgDate3],                                                 -- [OrgDate3]
				-- P.[MedicalOptionEmployerKey],                                   -- [MedicalOptionEmployerKey]
				-- P.[DentalOptionEmployerKey],                                    -- [DentalOptionEmployerKey]
				-- P.[VisionOptionEmployerKey],                                    -- [VisionOptionEmployerKey]
				-- P.[FSAOptionEmployerKey],                                       -- [FSAOptionEmployerKey]
				-- P.[TableRecordIDMedical],                                         -- [TableRecordIDMedical]
				-- P.[TableRecordIDDental],                                          -- [TableRecordIDDental]
				-- P.[TableRecordIDVision],                                          -- [TableRecordIDVision]
				-- P.[TableRecordIDFSA],                                             -- [TableRecordIDFSA]
				UHC.[eeEventsID],                                              -- [eeEventsID]
				-- PDCC.[CoverageEndDate],                                         -- [CoverageEndDate]
				-- P.[EMPLOYER_EIN],                                               -- [EMPLOYER_EIN]
				-- P.[ACTION_CODE],                                                -- [ACTION_CODE]
				P.[LastName],                                                  	-- [LAST_NAME]
				P.[FirstName],                                                 	-- [FIRST_NAME]
				P.[MiddleName],                                             	-- [MIDDLE_INITIAL]
				P.[SSN],                                               			-- [EMPLOYEE_SSN]
				-- P.[DEPENDENT_SSN],                                              -- [DEPENDENT_SSN]
				-- P.[EMPLOYEE_NUMBER],                                            -- [EMPLOYEE_NUMBER]
				UHC.[DIVISION],                                               	-- [DIVISION]
				UHC.[EMPLOYEE_CLASS],                                           -- [EMPLOYEE_CLASS]
				'E',                                               				-- [RELATIONSHIP]
				P.[eeGenderID],                                                 -- [GENDER]
				P.[HireDate],                                                  	-- [HIRE_DATE]
				P.[DateOfBirth],                                                -- [BIRTH_DATE]
				P.[Address],                                                  	-- [ADDRESS_1]
				P.[Address2],                                                  	-- [ADDRESS_2]
				P.[City],                                                       -- [CITY]
				P.[State],                                                      -- [STATE]
				P.[Zip],                                                        -- [ZIP]
				P.[Country],                                                    -- [COUNTRY]
				-- P.[FILLER_1],                                                   -- [FILLER_1]
				-- P.[COBRA_ELIGIBLE],                                             -- [COBRA_ELIGIBLE]
				-- P.[PREFERRED_LANGUAGE],                                         -- [PREFERRED_LANGUAGE]
				-- P.[PHONE_NUMBER],                                               -- [PHONE_NUMBER]
				-- P.[E_MAIL_ADDRESS],                                             -- [E_MAIL_ADDRESS]
				-- P.[INITIAL_NOTIFICATION_COBRA],                                 -- [INITIAL_NOTIFICATION_COBRA]
				-- P.[INITIAL_NOTIFICATION_HIPAA],                                 -- [INITIAL_NOTIFICATION_HIPAA]
				-- P.[HireDate],                                         -- [WAITING_START_DATE]
				-- P.[COVERAGE_BEGIN_DATE],                                        -- [COVERAGE_BEGIN_DATE]
				-- P.[FILLER_2],                                                   -- [FILLER_2]
				-- P.[QUALIFYING_EVENT_DATE],                                      -- [QUALIFYING_EVENT_DATE]
				-- P.[LAST_PRECOBRA_COVERED],                                      -- [LAST_PRECOBRA_COVERED]
				-- P.[QUALIFYING_EVENT_TYPE],                                      -- [QUALIFYING_EVENT_TYPE]
				-- P.[ELIGIBILITY_END_DATE],                                       -- [ELIGIBILITY_END_DATE]
				UHC.[SEVERANCE_THROUGH],                                           -- [SEVERANCE_THROUGH]
				-- P.[SEVERANCE_PERCENT],                                          -- [SEVERANCE_PERCENT]
				-- P.[SEVERANCE_MONTHLY],                                          -- [SEVERANCE_MONTHLY]
				-- P.[SEVERANCE_CREDIT],                                           -- [SEVERANCE_CREDIT]
				-- P.[BILLING_START_DATE],                                         -- [BILLING_START_DATE]
				-- P.[ELECTION_NOTICE_MAILED_DATE],                                -- [ELECTION_NOTICE_MAILED_DATE]
				-- P.[ELECTION_DATE],                                              -- [ELECTION_DATE]
				-- P.[FILLER_3],                                                   -- [FILLER_3]
				-- P.[PLAN_NAME1],                                                 -- [PLAN_NAME1]
				-- P.[PLAN_COV_CODE1],                                             -- [PLAN_COV_CODE1]
				-- P.[PLAN_COV_START1],                                            -- [PLAN_COV_START1]
				-- P.[PLAN_COV_END1],                                              -- [PLAN_COV_END1]
				-- P.[PLAN_RATE1],                                                 -- [PLAN_RATE1]
				-- P.[PLAN_FILLER1],                                               -- [PLAN_FILLER1]
				-- P.[PLAN_NAME2],                                                 -- [PLAN_NAME2]
				-- P.[PLAN_COV_CODE2],                                             -- [PLAN_COV_CODE2]
				-- P.[PLAN_COV_START2],                                            -- [PLAN_COV_START2]
				-- P.[PLAN_COV_END2],                                              -- [PLAN_COV_END2]
				-- P.[PLAN_RATE2],                                                 -- [PLAN_RATE2]
				-- P.[PLAN_FILLER2],                                               -- [PLAN_FILLER2]
				-- P.[PLAN_NAME3],                                                 -- [PLAN_NAME3]
				-- P.[PLAN_COV_CODE3],                                             -- [PLAN_COV_CODE3]
				-- P.[PLAN_COV_START3],                                            -- [PLAN_COV_START3]
				-- P.[PLAN_COV_END3],                                              -- [PLAN_COV_END3]
				-- P.[PLAN_RATE3],                                                 -- [PLAN_RATE3]
				-- P.[PLAN_FILLER3],                                               -- [PLAN_FILLER3]
				-- P.[PLAN_NAME4],                                                 -- [PLAN_NAME4]
				-- P.[PLAN_COV_CODE4],                                             -- [PLAN_COV_CODE4]
				-- P.[PLAN_COV_START4],                                            -- [PLAN_COV_START4]
				-- P.[PLAN_COV_END4],                                              -- [PLAN_COV_END4]
				-- P.[PLAN_RATE4],                                                 -- [PLAN_RATE4]
				-- P.[PLAN_FILLER4],                                               -- [PLAN_FILLER4]
				-- P.[ProductBAFFCode],                                              -- [ProductBAFFCode]
				-- P.[OptionBAFFCode],                                               -- [OptionBAFFCode]
				-- P.[CoverageLevelBAFFCode],                                        -- [CoverageLevelBAFFCode]
				-- P.[AdditionalInformation],                                        -- [AdditionalInformation]
				-- P.[CampusProductsID],                                             -- [CampusProductsID]
				-- P.[CampusOptionsID],                                              -- [CampusOptionsID]
				-- P.[CampuseeCoverageLevelsID],                                     -- [CampuseeCoverageLevelsID]
				-- P.[ProcessOrder],                                                 -- [ProcessOrder]
				-- P.[IncludeInFile],                                                -- [IncludeInFile]
				-- P.[ArchiveData],                                                  -- [ArchiveData]
				NULL,                                                           -- [ErrorFlag]
				NULL                                                            -- [ActionFlag]

	FROM 	DataOutPLICC12UHCCOBRA AS UHC
			INNER JOIN #Temp AS T
				ON T.[PersonsID] = UHC.[PersonsID]
			INNER JOIN Persons50 AS P
				ON P.[PersonsID] = UHC.[PersonsID]
	WHERE	UHC.[mapEmployersID] = @intEmployersID
	AND		UHC.[mapJobsID] = @intJobsID
	AND		UHC.[RecordSource] = 'D'
	)


DROP TABLE #Temp


/************************************************************
	Update existing PERSON Data for DataOutPLICC12UHCCOBRA
	Employee's QUALIFYING_EVENT_DATE, LAST_PRECOBRA_COVERED, 
	BILLING_START_DATE
	
	TNB 20040701 CODECHANGE
	Used join to distinguish between Employee and Dependent
************************************************************/
UPDATE 	UHC
SET		[QUALIFYING_EVENT_DATE] = PDCC.[EventDate],
		[LAST_PRECOBRA_COVERED] = PDCC.[CoverageEndDate],
		[QUALIFYING_EVENT_TYPE] = CAST(PDCC.[eeEventsID] AS varchar),
		[BILLING_START_DATE] 	= Null
FROM 	DataOutPLICC12UHCCOBRA AS UHC
		INNER JOIN PersonDependentCobraCoverage45 PDCC 
			ON UHC.[PersonsID] = PDCC.[PersonsID]
		INNER JOIN PersonCoverage50 AS PERCOV 
			ON PERCOV.[mapEmployersID] = UHC.[mapEmployersID]
			AND	PERCOV.[mapJobsID] = UHC.[mapJobsID] 
			AND PERCOV.[PersonsID] = UHC.[PersonsID]
			AND	PERCOV.[PersonsID] = PDCC.[PersonsID]
			AND	PERCOV.[ProductsID] = PDCC.[ProductsID]
			-- AND	PERCOV.[OptionsID] = PDCC.[OptionsID]
		INNER JOIN camEmployers AS E 
			ON E.[EmployerKey] = CAST(UHC.[mapEmployersID] AS VARCHAR)
		INNER JOIN camProducts AS CP 
			ON CP.[EmployersID] = E.[EmployersID]
			AND CP.[ProductsID] = PDCC.[ProductsID]
		INNER JOIN camOptions AS CO 
			ON CO.[EmployersID] = PDCC.[EmployersID]
			AND CO.[ProductsID] = PDCC.[ProductsID]
			AND CO.[OptionsID] 	= PDCC.[OptionsID]
WHERE	UHC.[mapJobsID] = @intJobsID
AND		(
			((CP.[EmployerKey] = '1') 		AND (CO.[EmployerKey] NOT IN ('12', '13')))	-- 1 == Medical
			OR ((CP.[EmployerKey] = '2') 	AND (CO.[EmployerKey] NOT IN ('5', '6')))	-- 2 == Dental
			OR ((CP.[EmployerKey] = '3') 	AND (CO.[EmployerKey] NOT IN ('2')))		-- 3 == Vision
			OR (CP.[EmployerKey] = '17')												-- 17 == HealthCare FSA
		)

/*
UPDATE 	UHC
SET		[QUALIFYING_EVENT_DATE] = PDCC.[EventDate],
		[LAST_PRECOBRA_COVERED] = PDCC.[CoverageEndDate],
		[QUALIFYING_EVENT_TYPE] = CAST(PDCC.[eeEventsID] AS varchar),
		[BILLING_START_DATE] 	= Null
FROM 	DataOutPLICC12UHCCOBRA AS UHC
		INNER JOIN PersonDependentCobraCoverage45 PDCC 
			ON 	UHC.[PersonsID] = PDCC.[PersonsID]
			AND	PDCC.[DependentsID] IS NULL
		INNER JOIN PersonCoverage50 AS PERCOV 
			ON 	PERCOV.[mapEmployersID] = UHC.[mapEmployersID]
			AND	PERCOV.[mapJobsID] 		= UHC.[mapJobsID] 
			AND PERCOV.[PersonsID] 		= UHC.[PersonsID]
			AND	PERCOV.[PersonsID] 		= PDCC.[PersonsID]
			AND	PERCOV.[ProductsID]		= PDCC.[ProductsID]
			-- AND	PERCOV.[OptionsID] 		= PDCC.[OptionsID]
		INNER JOIN camEmployers AS E 
			ON 	E.[EmployerKey] = CAST(UHC.[mapEmployersID] AS VARCHAR)
		INNER JOIN camProducts AS CP 
			ON 	CP.[EmployersID] = E.[EmployersID]
			AND CP.[ProductsID] = PDCC.[ProductsID]
		INNER JOIN camOptions AS CO 
			ON 	CO.[EmployersID] = PDCC.[EmployersID]
			AND CO.[ProductsID] = PDCC.[ProductsID]
			AND CO.[OptionsID] 	= PDCC.[OptionsID]
WHERE	UHC.[mapJobsID] = @intJobsID
AND		(
			((CP.[EmployerKey] = '1') 		AND (CO.[EmployerKey] NOT IN ('12', '13')))	-- 1 == Medical
			OR ((CP.[EmployerKey] = '2') 	AND (CO.[EmployerKey] NOT IN ('5', '6')))	-- 2 == Dental
			OR ((CP.[EmployerKey] = '3') 	AND (CO.[EmployerKey] NOT IN ('2')))		-- 3 == Vision
			OR (CP.[EmployerKey] = '17')												-- 17 == HealthCare FSA
		)
AND		UHC.[RecordSource] = 'P'


UPDATE 	UHC
SET		[QUALIFYING_EVENT_DATE] = PDCC.[EventDate],
		[LAST_PRECOBRA_COVERED] = PDCC.[CoverageEndDate],
		[QUALIFYING_EVENT_TYPE] = CAST(PDCC.[eeEventsID] AS varchar),
		[BILLING_START_DATE] 	= Null
FROM 	DataOutPLICC12UHCCOBRA AS UHC
		INNER JOIN PersonDependentCobraCoverage45 PDCC 
			ON 	UHC.[PersonsID] = PDCC.[PersonsID]
			AND	PDCC.[DependentsID] IS NOT NULL
		INNER JOIN PersonCoverage50 AS PERCOV 
			ON 	PERCOV.[mapEmployersID] = UHC.[mapEmployersID]
			AND	PERCOV.[mapJobsID] 		= UHC.[mapJobsID] 
			AND PERCOV.[PersonsID] 		= UHC.[PersonsID]
			AND	PERCOV.[PersonsID] 		= PDCC.[PersonsID]
			AND	PERCOV.[ProductsID]		= PDCC.[ProductsID]
			-- AND	PERCOV.[OptionsID] 		= PDCC.[OptionsID]
		INNER JOIN camEmployers AS E 
			ON 	E.[EmployerKey] = CAST(UHC.[mapEmployersID] AS VARCHAR)
		INNER JOIN camProducts AS CP 
			ON 	CP.[EmployersID] = E.[EmployersID]
			AND CP.[ProductsID] = PDCC.[ProductsID]
		INNER JOIN camOptions AS CO 
			ON 	CO.[EmployersID] = PDCC.[EmployersID]
			AND CO.[ProductsID] = PDCC.[ProductsID]
			AND CO.[OptionsID] 	= PDCC.[OptionsID]
WHERE	UHC.[mapJobsID] = @intJobsID
AND		(
			((CP.[EmployerKey] = '1') 		AND (CO.[EmployerKey] NOT IN ('12', '13')))	-- 1 == Medical
			OR ((CP.[EmployerKey] = '2') 	AND (CO.[EmployerKey] NOT IN ('5', '6')))	-- 2 == Dental
			OR ((CP.[EmployerKey] = '3') 	AND (CO.[EmployerKey] NOT IN ('2')))		-- 3 == Vision
			OR (CP.[EmployerKey] = '17')												-- 17 == HealthCare FSA
		)
AND		UHC.[RecordSource] = 'D'
*/


/************************************************************
	Employee's Qualifying Event Type
	If Event id = 37 (Status to Death) set Employee Event Type 
	to 21 and all Dependents Event Type to 14
************************************************************/
UPDATE	UHC
SET		[QUALIFYING_EVENT_TYPE] = '21',
		[ACTION_CODE] = '04'
FROM 	DataOutPLICC12UHCCOBRA AS UHC
WHERE	UHC.[mapJobsID] = @intJobsID
AND		UHC.[RecordSource] = 'P'
AND		UHC.[eeEventsID] = 37


/************************************************************
	Dependent's Qualifying Event Type
************************************************************/
UPDATE	UHCD
SET		[QUALIFYING_EVENT_TYPE] = '14',
		[ACTION_CODE] = '06'
FROM 	DataOutPLICC12UHCCOBRA AS UHCE
		INNER JOIN DataOutPLICC12UHCCOBRA AS UHCD
			ON 	UHCD.[mapJobsID] 		= UHCE.[mapJobsID]
			AND UHCD.[PersonsMapperID] 	= UHCE.[PersonsMapperID]
			AND UHCD.[eeEventsID] 		= UHCE.[eeEventsID]
WHERE	UHCE.[mapJobsID] = @intJobsID
AND		UHCE.[RecordSource] = 'P'
AND		UHCD.[RecordSource] = 'D'
AND		UHCE.[eeEventsID] = 37


/************************************************************
	Employee's Qualifying Event Type
	If Event id = 11 or 12  (Divorce or Legal Separation) set 
	Employee Event Type to Null and Spouse Event Type to 11 and 
	DO NOT send other Dependents
************************************************************/
UPDATE	UHC
SET		[QUALIFYING_EVENT_TYPE] = Null,
		[ACTION_CODE] = '01'
FROM 	DataOutPLICC12UHCCOBRA AS UHC
WHERE	UHC.[mapJobsID] = @intJobsID
AND		UHC.[RecordSource] = 'P'
AND		UHC.[eeEventsID] IN (11, 12)


/************************************************************
	Dependent's Qualifying Event Type
************************************************************/
UPDATE	UHCD
SET		[QUALIFYING_EVENT_TYPE] = '11',
		[ACTION_CODE] = '06'
FROM 	DataOutPLICC12UHCCOBRA AS UHCE
		INNER JOIN DataOutPLICC12UHCCOBRA AS UHCD
			ON 	UHCD.[mapJobsID] 		= UHCE.[mapJobsID]
			AND UHCD.[PersonsMapperID] 	= UHCE.[PersonsMapperID]
			AND UHCD.[eeEventsID] 		= UHCE.[eeEventsID]
WHERE	UHCE.[mapJobsID] = @intJobsID
AND		UHCE.[RecordSource] = 'P'
AND		UHCD.[RecordSource] = 'D'
AND		UHCE.[eeEventsID] IN (11, 12)


UPDATE	UHCD
SET		[ErrorFlag] = 1
FROM 	DataOutPLICC12UHCCOBRA AS UHCD
WHERE	UHCD.[mapJobsID] = @intJobsID
AND		UHCD.[RecordSource] = 'D'
AND		UHCD.[QUALIFYING_EVENT_TYPE] = '11'
AND		UHCD.[RELATIONSHIP] != 'S'			-- Not Spouse


/************************************************************
	Employee's Qualifying Event Type
	If Event id = 16 (Dependent no longer eligible due to age) 
	set Employee Event Type to Null and Dependent Event Type to 12
************************************************************/
UPDATE	UHC
SET		[QUALIFYING_EVENT_TYPE] = Null,
		[ACTION_CODE] = '01'
FROM 	DataOutPLICC12UHCCOBRA AS UHC
WHERE	UHC.[mapJobsID] = @intJobsID
AND		UHC.[RecordSource] = 'P'
AND		UHC.[eeEventsID] = 16


/************************************************************
	Dependent's Qualifying Event Type
************************************************************/
UPDATE	UHCD
SET		[QUALIFYING_EVENT_TYPE] = '12',
		[ACTION_CODE] = '06'
FROM 	DataOutPLICC12UHCCOBRA AS UHCE
		INNER JOIN DataOutPLICC12UHCCOBRA AS UHCD
			ON 	UHCD.[mapJobsID] 		= UHCE.[mapJobsID]
			AND UHCD.[PersonsMapperID] 	= UHCE.[PersonsMapperID]
			AND UHCD.[eeEventsID] 		= UHCE.[eeEventsID]
WHERE	UHCE.[mapJobsID] = @intJobsID
AND		UHCE.[RecordSource] = 'P'
AND		UHCD.[RecordSource] = 'D'
AND		UHCE.[eeEventsID] = 16


/************************************************************
	Employee's Qualifying Event Type
	If Event id = 22 (Class Change) set Employee Event Type to 
	04 and Do not send dependents
************************************************************/
UPDATE	UHC
SET		[QUALIFYING_EVENT_TYPE] = '04',
		[ACTION_CODE] = '03'
FROM 	DataOutPLICC12UHCCOBRA AS UHC
WHERE	UHC.[mapJobsID] = @intJobsID
AND		UHC.[RecordSource] = 'P'
AND		UHC.[eeEventsID] = 22


/************************************************************
	Dependent's Qualifying Event Type
************************************************************/
UPDATE	UHCD
SET		[QUALIFYING_EVENT_TYPE] = Null,
		[ACTION_CODE] = '02',
		[ErrorFlag] = 2
FROM 	DataOutPLICC12UHCCOBRA AS UHCE
		INNER JOIN DataOutPLICC12UHCCOBRA AS UHCD
			ON 	UHCD.[mapJobsID] 		= UHCE.[mapJobsID]
			AND UHCD.[PersonsMapperID] 	= UHCE.[PersonsMapperID]
			AND UHCD.[eeEventsID] 		= UHCE.[eeEventsID]
WHERE	UHCE.[mapJobsID] = @intJobsID
AND		UHCE.[RecordSource] = 'P'
AND		UHCD.[RecordSource] = 'D'
AND		UHCE.[eeEventsID] = 22


/************************************************************
	Employee's Qualifying Event Type
	If Event id = 51 (Termination due to Gross Mis-Conduct) 
	set Employee Event Type to 08 and Do not send dependents
************************************************************/
UPDATE	UHC
SET		[QUALIFYING_EVENT_TYPE] = '08',
		[ACTION_CODE] = '03'
FROM 	DataOutPLICC12UHCCOBRA AS UHC
WHERE	UHC.[mapJobsID] = @intJobsID
AND		UHC.[RecordSource] = 'P'
AND		UHC.[eeEventsID] = 51


/************************************************************
	Dependent's Qualifying Event Type
************************************************************/
UPDATE	UHCD
SET		[QUALIFYING_EVENT_TYPE] = Null,
		[ACTION_CODE] = '02',
		[ErrorFlag] = 3
FROM 	DataOutPLICC12UHCCOBRA AS UHCE
		INNER JOIN DataOutPLICC12UHCCOBRA AS UHCD
			ON 	UHCD.[mapJobsID] 		= UHCE.[mapJobsID]
			AND UHCD.[PersonsMapperID] 	= UHCE.[PersonsMapperID]
			AND UHCD.[eeEventsID] 		= UHCE.[eeEventsID]
WHERE	UHCE.[mapJobsID] = @intJobsID
AND		UHCE.[RecordSource] = 'P'
AND		UHCD.[RecordSource] = 'D'
AND		UHCE.[eeEventsID] = 51


/************************************************************
	Employee's Qualifying Event Type
	If Event id = 36 (Termination) set Employee Event Type to 
	02 and Do not send dependents
************************************************************/
UPDATE	UHC
SET		[QUALIFYING_EVENT_TYPE] = '02',
		[ACTION_CODE] = '03'
FROM 	DataOutPLICC12UHCCOBRA AS UHC
WHERE	UHC.[mapJobsID] = @intJobsID
AND		UHC.[RecordSource] = 'P'
AND		UHC.[eeEventsID] = 36


/************************************************************
	Dependent's Qualifying Event Type
************************************************************/
UPDATE	UHCD
SET		[QUALIFYING_EVENT_TYPE] = Null,
		[ACTION_CODE] = '02',
		[ErrorFlag] = 4
FROM 	DataOutPLICC12UHCCOBRA AS UHCE
		INNER JOIN DataOutPLICC12UHCCOBRA AS UHCD
			ON 	UHCD.[mapJobsID] 		= UHCE.[mapJobsID]
			AND UHCD.[PersonsMapperID] 	= UHCE.[PersonsMapperID]
			AND UHCD.[eeEventsID] 		= UHCE.[eeEventsID]
WHERE	UHCE.[mapJobsID] = @intJobsID
AND		UHCE.[RecordSource] = 'P'
AND		UHCD.[RecordSource] = 'D'
AND		UHCE.[eeEventsID] = 36


/************************************************************
	Update existing PERSON Data for DataOutPLICC12UHCCOBRA, 
	Employee's Medical Product Selection
************************************************************/
UPDATE 	UHC
SET		[MedicalOptionEmployerKey] = CO.[EmployerKey],
		[PLAN_NAME1] = CO.[EmployerKey],
		[PLAN_COV_CODE1] = PDCC.[eeCoverageLevelsID],
		[PLAN_COV_START1] = PERCOV.[CoverageBeginDate],
		[PLAN_COV_END1] = PDCC.[CoverageEndDate],
		[CoverageEndDate] = PDCC.[CoverageEndDate],
		[TableRecordIDMedical] = PDCC.[TableRecordID]
FROM 	DataOutPLICC12UHCCOBRA AS UHC
		INNER JOIN PersonDependentCobraCoverage45 PDCC 
			ON UHC.[PersonsID] = PDCC.[PersonsID]
		INNER JOIN PersonCoverage50 AS PERCOV 
			ON PERCOV.[mapEmployersID] = UHC.[mapEmployersID]
			AND	PERCOV.[mapJobsID] = UHC.[mapJobsID]
			AND PERCOV.[PersonsID] = UHC.[PersonsID]
			AND	PERCOV.[PersonsID] = PDCC.[PersonsID]
			AND	PERCOV.[ProductsID] = PDCC.[ProductsID]
			AND	PERCOV.[OptionsID] = PDCC.[OptionsID]
		INNER JOIN camEmployers AS E 
			ON E.[EmployerKey] = CAST(UHC.[mapEmployersID] AS VARCHAR)
		INNER JOIN camProducts AS CP 
			ON CP.[EmployersID] = E.[EmployersID]
			AND CP.[ProductsID] = PDCC.[ProductsID]
		INNER JOIN camOptions AS CO 
			ON CO.[EmployersID] = CP.[EmployersID]
			AND CO.[ProductsID] = CP.[ProductsID]
			AND CO.[OptionsID] = PDCC.[OptionsID]
WHERE	UHC.[mapJobsID] = @intJobsID
AND		UHC.[RecordSource] = 'P'
AND		PDCC.[DependentsID] IS NULL
AND		((CP.[EmployerKey] = '1') AND (CO.[EmployerKey] NOT IN ('12', '13')))	-- 1 == Medical


/************************************************************
	Update existing Dependent Data for DataOutPLICC12UHCCOBRA, 
	Dependent's Medical Product Selection

	For the dependent, if Org Field 4 (Retiree Alternative Plan) exists and 
	Org date 3 (Alternative Option End Date) is null, use Org Field 4 to determine Medical Plan
************************************************************/
UPDATE 	UHC
SET		[MedicalOptionEmployerKey] = 
			CASE
				WHEN (ISNULL(OF4.[EmployerKey], 0) != 0) AND (ODate.[OrgDate3] IS NULL) THEN OF4.[EmployerKey]
				ELSE CO.[EmployerKey]
			END,		
		[PLAN_NAME1] = 
			CASE
				WHEN (ISNULL(OF4.[EmployerKey], 0) != 0) AND (ODate.[OrgDate3] IS NULL) THEN OF4.[EmployerKey]
				ELSE CO.[EmployerKey]
			END,		
		[PLAN_COV_CODE1] = PDCC.[eeCoverageLevelsID],
		[PLAN_COV_START1] = PERCOV.[CoverageBeginDate],
		[PLAN_COV_END1] = PDCC.[CoverageEndDate],
		[CoverageEndDate] = PDCC.[CoverageEndDate],
		[TableRecordIDMedical] = PDCC.[TableRecordID]
FROM 	DataOutPLICC12UHCCOBRA AS UHC
		INNER JOIN Dependents50 AS D 
			ON UHC.[PersonsID] = D.[PersonsID]
			AND UHC.[DependentsMapperID] = D.[MapperID]
		INNER JOIN PersonDependentCobraCoverage45 PDCC 
			ON UHC.[PersonsID] = PDCC.[PersonsID]
		INNER JOIN PersonCoverage50 AS PERCOV 
			ON PERCOV.[mapEmployersID] = UHC.[mapEmployersID]
			AND	PERCOV.[mapJobsID] = UHC.[mapJobsID]
			AND PERCOV.[PersonsID] = UHC.[PersonsID]
			AND	PERCOV.[PersonsID] = PDCC.[PersonsID]
			AND	PERCOV.[ProductsID] = PDCC.[ProductsID]
			AND	PERCOV.[OptionsID] = PDCC.[OptionsID]
		INNER JOIN camEmployers AS E 
			ON E.[EmployerKey] = CAST(UHC.[mapEmployersID] AS VARCHAR)
		INNER JOIN camProducts AS CP 
			ON CP.[EmployersID] = E.[EmployersID]
			AND CP.[ProductsID] = PDCC.[ProductsID]
		INNER JOIN camOptions AS CO 
			ON CO.[EmployersID] = CP.[EmployersID]
			AND CO.[ProductsID] = CP.[ProductsID]
			AND CO.[OptionsID] = PDCC.[OptionsID]
		INNER JOIN DependentCoverage50 AS DC 
			ON D.[DependentsID] = DC.[DependentsID]
			AND PERCOV.[PersonsCoverageID] = DC.[PersonsCoverageID]
		INNER JOIN Persons50 AS P
			ON P.[PersonsID] = UHC.[PersonsID]
		INNER JOIN PersonOrgValue50 AS Org
			ON Org.[PersonsID] = P.[PersonsID]
		INNER JOIN camOrgFieldsValues31 AS OF4 
			ON Org.[OrgField4ID] = OF4.[OrgFieldID]
		INNER JOIN PersonOrgDateValue50 AS ODate
			ON ODate.[PersonsID] = P.[PersonsID]
WHERE	UHC.[mapJobsID] = @intJobsID
AND		UHC.[RecordSource] = 'D'
AND		((CP.[EmployerKey] = '1') AND (CO.[EmployerKey] NOT IN ('12', '13')))	-- 1 == Medical


/************************************************************
	Update existing Dependent Data for DataOutPLICC12UHCCOBRA, 
	Dependent's Medical Product Selection
	DEPENDENT Records FOR TERMD Employees
************************************************************/
UPDATE 	UHC
SET		[MedicalOptionEmployerKey] = 
			CASE
				WHEN (ISNULL(OF4.[EmployerKey], 0) != 0) AND (ODate.[OrgDate3] IS NULL) THEN OF4.[EmployerKey]
				ELSE CO.[EmployerKey]
			END,		
		[PLAN_NAME1] = 
			CASE
				WHEN (ISNULL(OF4.[EmployerKey], 0) != 0) AND (ODate.[OrgDate3] IS NULL) THEN OF4.[EmployerKey]
				ELSE CO.[EmployerKey]
			END,		
		[PLAN_COV_CODE1] = PDCC.[eeCoverageLevelsID],
		[PLAN_COV_START1] = PERCOV.[CoverageBeginDate],
		[PLAN_COV_END1] = PDCC.[CoverageEndDate],
		[CoverageEndDate] = PDCC.[CoverageEndDate],
		[TableRecordIDMedical] = PDCC.[TableRecordID]
FROM 	DataOutPLICC12UHCCOBRA AS UHC
		INNER JOIN Dependents50 AS D 
			ON UHC.[PersonsID] = D.[PersonsID]
			AND UHC.[DependentsMapperID] = D.[MapperID]
		INNER JOIN PersonDependentCobraCoverage45 PDCC 
			ON UHC.[PersonsID] = PDCC.[PersonsID]
		INNER JOIN PersonCoverage50 AS PERCOV 
			ON PERCOV.[mapEmployersID] = UHC.[mapEmployersID]
			AND	PERCOV.[mapJobsID] = UHC.[mapJobsID]
			AND PERCOV.[PersonsID] = UHC.[PersonsID]
			AND	PERCOV.[PersonsID] = PDCC.[PersonsID]
			AND	PERCOV.[ProductsID] = PDCC.[ProductsID]
			AND	PERCOV.[OptionsID] = PDCC.[OptionsID]
		INNER JOIN camEmployers AS E 
			ON E.[EmployerKey] = CAST(UHC.[mapEmployersID] AS VARCHAR)
		INNER JOIN camProducts AS CP 
			ON CP.[EmployersID] = E.[EmployersID]
			AND CP.[ProductsID] = PDCC.[ProductsID]
		INNER JOIN camOptions AS CO 
			ON CO.[EmployersID] = CP.[EmployersID]
			AND CO.[ProductsID] = CP.[ProductsID]
			AND CO.[OptionsID] = PDCC.[OptionsID]
		INNER JOIN DependentCoverage50 AS DC 
			ON DC.[DependentsID] = D.[DependentsID]
			AND DC.[PersonsCoverageID] = PERCOV.[PersonsCoverageID]
		INNER JOIN Persons50 AS P
			ON P.[PersonsID] = UHC.[PersonsID]
		INNER JOIN PersonOrgValue50 AS Org
			ON Org.[PersonsID] = P.[PersonsID]
		INNER JOIN camOrgFieldsValues31 AS OF4 
			ON Org.[OrgField4ID] = OF4.[OrgFieldID]
		INNER JOIN PersonOrgDateValue50 AS ODate
			ON ODate.[PersonsID] = P.[PersonsID]
WHERE	UHC.[mapJobsID] = @intJobsID
AND		UHC.[RecordSource] = 'D'
AND		((CP.[EmployerKey] = '1') AND (CO.[EmployerKey] NOT IN ('12', '13')))	-- 1 == Medical
AND		UHC.[PLAN_NAME1] IS NULL


/************************************************************
	Update existing PERSON Data for DataOutPLICC12UHCCOBRA, 
	Employee's Dental Insurance Election
************************************************************/
UPDATE 	UHC
SET		[DentalOptionEmployerKey] = CO.[EmployerKey],
		[PLAN_NAME2] = CO.[EmployerKey],
		[PLAN_COV_CODE2] = PDCC.[eeCoverageLevelsID],
		[PLAN_COV_START2] = PERCOV.[CoverageBeginDate],
		[PLAN_COV_END2] = PDCC.[CoverageEndDate],
		[CoverageEndDate] = PDCC.[CoverageEndDate],
		[TableRecordIDDental] = PDCC.[TableRecordID]
FROM 	DataOutPLICC12UHCCOBRA AS UHC
		INNER JOIN PersonDependentCobraCoverage45 PDCC 
			ON UHC.[PersonsID] = PDCC.[PersonsID]
		INNER JOIN PersonCoverage50 AS PERCOV 
			ON PERCOV.[mapEmployersID] = UHC.[mapEmployersID]
			AND	PERCOV.[mapJobsID] = UHC.[mapJobsID]
			AND PERCOV.[PersonsID] = UHC.[PersonsID]
			AND	PERCOV.[PersonsID] = PDCC.[PersonsID]
			AND	PERCOV.[ProductsID] = PDCC.[ProductsID]
			AND	PERCOV.[OptionsID] = PDCC.[OptionsID]
		INNER JOIN camEmployers AS E 
			ON E.[EmployerKey] = CAST(UHC.[mapEmployersID] AS VARCHAR)
		INNER JOIN camProducts AS CP 
			ON CP.[EmployersID] = E.[EmployersID]
			AND CP.[ProductsID] = PDCC.[ProductsID]
		INNER JOIN camOptions AS CO 
			ON CO.[EmployersID] = CP.[EmployersID]
			AND CO.[ProductsID] = CP.[ProductsID]
			AND CO.[OptionsID] = PDCC.[OptionsID]
WHERE	UHC.[mapJobsID] = @intJobsID
AND		UHC.[RecordSource] = 'P'
AND		PDCC.[DependentsID] IS NULL
AND		((CP.EmployerKey = '2') AND (CO.EmployerKey NOT IN ('5', '6')))	-- 2 == Dental


/************************************************************
	Update existing Dependent Data for DataOutPLICC12UHCCOBRA, 
	Dependent's Dental Product Selection
************************************************************/
UPDATE 	UHC
SET		[DentalOptionEmployerKey] = CO.[EmployerKey],
		[PLAN_NAME2] = CO.[EmployerKey],		
		[PLAN_COV_CODE2] = PDCC.[eeCoverageLevelsID],
		[PLAN_COV_START2] = PERCOV.[CoverageBeginDate],
		[PLAN_COV_END2] = PDCC.[CoverageEndDate],
		[CoverageEndDate] = PDCC.[CoverageEndDate],
		[TableRecordIDDental] = PDCC.[TableRecordID]
FROM 	DataOutPLICC12UHCCOBRA AS UHC
		INNER JOIN Dependents50 AS D 
			ON UHC.[PersonsID] = D.[PersonsID]
			AND UHC.[DependentsMapperID] = D.[MapperID]
		INNER JOIN PersonDependentCobraCoverage45 PDCC 
			ON UHC.[PersonsID] = PDCC.[PersonsID]
		INNER JOIN PersonCoverage50 AS PERCOV 
			ON PERCOV.[mapEmployersID] = UHC.[mapEmployersID]
			AND	PERCOV.[mapJobsID] = UHC.[mapJobsID]
			AND PERCOV.[PersonsID] = UHC.[PersonsID]
			AND	PERCOV.[PersonsID] = PDCC.[PersonsID]
			AND	PERCOV.[ProductsID] = PDCC.[ProductsID]
			AND	PERCOV.[OptionsID] = PDCC.[OptionsID]
		INNER JOIN camEmployers AS E 
			ON E.[EmployerKey] = CAST(UHC.[mapEmployersID] AS VARCHAR)
		INNER JOIN camProducts AS CP 
			ON CP.[EmployersID] = E.[EmployersID]
			AND CP.[ProductsID] = PDCC.[ProductsID]
		INNER JOIN camOptions AS CO 
			ON CO.[EmployersID] = CP.[EmployersID]
			AND CO.[ProductsID] = CP.[ProductsID]
			AND CO.[OptionsID] = PDCC.[OptionsID]
		INNER JOIN DependentCoverage50 AS DC 
			ON D.[DependentsID] = DC.[DependentsID]
			AND PERCOV.[PersonsCoverageID] = DC.[PersonsCoverageID]
WHERE	UHC.[mapJobsID] = @intJobsID
AND		UHC.[RecordSource] = 'D'
AND		((CP.EmployerKey = '2') AND (CO.EmployerKey NOT IN ('5', '6')))	-- 2 == Dental


/************************************************************
	Update existing Dependent Data for DataOutPLICC12UHCCOBRA, 
	Dependent's Dental Product Selection
	DEPENDENT Records FOR TERMD Employees
************************************************************/
UPDATE 	UHC
SET		[DentalOptionEmployerKey] = CO.[EmployerKey],
		[PLAN_NAME2] = CO.[EmployerKey],		
		[PLAN_COV_CODE2] = PDCC.[eeCoverageLevelsID],
		[PLAN_COV_START2] = PERCOV.[CoverageBeginDate],
		[PLAN_COV_END2] = PDCC.[CoverageEndDate],
		[CoverageEndDate] = PDCC.[CoverageEndDate],
		[TableRecordIDDental] = PDCC.[TableRecordID]
FROM 	DataOutPLICC12UHCCOBRA AS UHC
		INNER JOIN Dependents50 AS D 
			ON UHC.[PersonsID] = D.[PersonsID]
			AND UHC.[DependentsMapperID] = D.[MapperID]
		INNER JOIN PersonDependentCobraCoverage45 PDCC 
			ON UHC.[PersonsID] = PDCC.[PersonsID]
		INNER JOIN PersonCoverage50 AS PERCOV 
			ON PERCOV.[mapEmployersID] = UHC.[mapEmployersID]
			AND	PERCOV.[mapJobsID] = UHC.[mapJobsID]
			AND PERCOV.[PersonsID] = UHC.[PersonsID]
			AND	PERCOV.[PersonsID] = PDCC.[PersonsID]
			AND	PERCOV.[ProductsID] = PDCC.[ProductsID]
			AND	PERCOV.[OptionsID] = PDCC.[OptionsID]
		INNER JOIN camEmployers AS E 
			ON E.[EmployerKey] = CAST(UHC.[mapEmployersID] AS VARCHAR)
		INNER JOIN camProducts AS CP 
			ON CP.[EmployersID] = E.[EmployersID]
			AND CP.[ProductsID] = PDCC.[ProductsID]
		INNER JOIN camOptions AS CO 
			ON CO.[EmployersID] = CP.[EmployersID]
			AND CO.[ProductsID] = CP.[ProductsID]
			AND CO.[OptionsID] = PDCC.[OptionsID]
		INNER JOIN DependentCoverage50 AS DC 
			ON D.[DependentsID] = DC.[DependentsID]
			AND PERCOV.[PersonsCoverageID] = DC.[PersonsCoverageID]
WHERE	UHC.[mapJobsID] = @intJobsID
AND		UHC.[RecordSource] = 'D'
AND		((CP.EmployerKey = '2') AND (CO.EmployerKey NOT IN ('5', '6')))	-- 2 == Dental
AND		UHC.[PLAN_NAME2] IS NULL


/************************************************************
	Update existing PERSON Data for DataOutPLICC010UHCSentry, 
	Employee's Vision Insurance Election
************************************************************/
UPDATE 	UHC
SET		[VisionOptionEmployerKey] = CO.[EmployerKey],
		[PLAN_NAME3] = CO.[EmployerKey],
		[PLAN_COV_CODE3] = PDCC.[eeCoverageLevelsID],
		[PLAN_COV_START3] = PERCOV.[CoverageBeginDate],
		[PLAN_COV_END3] = PDCC.[CoverageEndDate],
		[CoverageEndDate] = PDCC.[CoverageEndDate],
		[TableRecordIDVision] = PDCC.[TableRecordID]
FROM 	DataOutPLICC12UHCCOBRA AS UHC
		INNER JOIN PersonDependentCobraCoverage45 PDCC 
			ON UHC.[PersonsID] = PDCC.[PersonsID]
		INNER JOIN PersonCoverage50 AS PERCOV 
			ON PERCOV.[mapEmployersID] = UHC.[mapEmployersID]
			AND	PERCOV.[mapJobsID] = UHC.[mapJobsID]
			AND PERCOV.[PersonsID] = UHC.[PersonsID]
			AND	PERCOV.[PersonsID] = PDCC.[PersonsID]
			AND	PERCOV.[ProductsID] = PDCC.[ProductsID]
			AND	PERCOV.[OptionsID] = PDCC.[OptionsID]
		INNER JOIN camEmployers AS E 
			ON E.[EmployerKey] = CAST(UHC.[mapEmployersID] AS VARCHAR)
		INNER JOIN camProducts AS CP 
			ON CP.[EmployersID] = E.[EmployersID]
			AND CP.[ProductsID] = PDCC.[ProductsID]
		INNER JOIN camOptions AS CO 
			ON CO.[EmployersID] = CP.[EmployersID]
			AND CO.[ProductsID] = CP.[ProductsID]
			AND CO.[OptionsID] = PDCC.[OptionsID]
WHERE	UHC.[mapJobsID] = @intJobsID
AND		UHC.[RecordSource] = 'P'
AND		PDCC.[DependentsID] IS NULL
AND		((CP.EmployerKey = '3') AND (CO.EmployerKey NOT IN ('2')))		-- 3 == Vision


/************************************************************
	Update existing Dependent Data for DataOutPLICC12UHCCOBRA, 
	Dependent's Vision Product Selection
************************************************************/
UPDATE 	UHC
SET		[VisionOptionEmployerKey] = CO.[EmployerKey],
		[PLAN_NAME3] = CO.[EmployerKey],		
		[PLAN_COV_CODE3] = PDCC.[eeCoverageLevelsID],
		[PLAN_COV_START3] = PERCOV.[CoverageBeginDate],
		[PLAN_COV_END3] = PDCC.[CoverageEndDate],
		[CoverageEndDate] = PDCC.[CoverageEndDate],
		[TableRecordIDVision] = PDCC.[TableRecordID]
FROM 	DataOutPLICC12UHCCOBRA AS UHC
		INNER JOIN Dependents50 AS D 
			ON UHC.[PersonsID] = D.[PersonsID]
			AND UHC.[DependentsMapperID] = D.[MapperID]
		INNER JOIN PersonDependentCobraCoverage45 PDCC 
			ON UHC.[PersonsID] = PDCC.[PersonsID]
		INNER JOIN PersonCoverage50 AS PERCOV 
			ON PERCOV.[mapEmployersID] = UHC.[mapEmployersID]
			AND	PERCOV.[mapJobsID] = UHC.[mapJobsID]
			AND PERCOV.[PersonsID] = UHC.[PersonsID]
			AND	PERCOV.[PersonsID] = PDCC.[PersonsID]
			AND	PERCOV.[ProductsID] = PDCC.[ProductsID]
			AND	PERCOV.[OptionsID] = PDCC.[OptionsID]
		INNER JOIN camEmployers AS E 
			ON E.[EmployerKey] = CAST(UHC.[mapEmployersID] AS VARCHAR)
		INNER JOIN camProducts AS CP 
			ON CP.[EmployersID] = E.[EmployersID]
			AND CP.[ProductsID] = PDCC.[ProductsID]
		INNER JOIN camOptions AS CO 
			ON CO.[EmployersID] = CP.[EmployersID]
			AND CO.[ProductsID] = CP.[ProductsID]
			AND CO.[OptionsID] = PDCC.[OptionsID]
		INNER JOIN DependentCoverage50 AS DC 
			ON D.[DependentsID] = DC.[DependentsID]
			AND PERCOV.[PersonsCoverageID] = DC.[PersonsCoverageID]
WHERE	UHC.[mapJobsID] = @intJobsID
AND		UHC.[RecordSource] = 'D'
AND		((CP.EmployerKey = '3') AND (CO.EmployerKey NOT IN ('2')))		-- 3 == Vision


/************************************************************
	Update existing Dependent Data for DataOutPLICC12UHCCOBRA, 
	Dependent's Vision Product Selection
	DEPENDENT Records FOR TERMD Employees
************************************************************/
UPDATE 	UHC
SET		[VisionOptionEmployerKey] = CO.[EmployerKey],
		[PLAN_NAME3] = CO.[EmployerKey],		
		[PLAN_COV_CODE3] = PDCC.[eeCoverageLevelsID],
		[PLAN_COV_START3] = PERCOV.[CoverageBeginDate],
		[PLAN_COV_END3] = PDCC.[CoverageEndDate],
		[CoverageEndDate] = PDCC.[CoverageEndDate],
		[TableRecordIDVision] = PDCC.[TableRecordID]
FROM 	DataOutPLICC12UHCCOBRA AS UHC
		INNER JOIN Dependents50 AS D 
			ON UHC.[PersonsID] = D.[PersonsID]
			AND UHC.[DependentsMapperID] = D.[MapperID]
		INNER JOIN PersonDependentCobraCoverage45 PDCC 
			ON UHC.[PersonsID] = PDCC.[PersonsID]
		INNER JOIN PersonCoverage50 AS PERCOV 
			ON PERCOV.[mapEmployersID] = UHC.[mapEmployersID]
			AND	PERCOV.[mapJobsID] = UHC.[mapJobsID]
			AND PERCOV.[PersonsID] = UHC.[PersonsID]
			AND	PERCOV.[PersonsID] = PDCC.[PersonsID]
			AND	PERCOV.[ProductsID] = PDCC.[ProductsID]
			AND	PERCOV.[OptionsID] = PDCC.[OptionsID]
		INNER JOIN camEmployers AS E 
			ON E.[EmployerKey] = CAST(UHC.[mapEmployersID] AS VARCHAR)
		INNER JOIN camProducts AS CP 
			ON CP.[EmployersID] = E.[EmployersID]
			AND CP.[ProductsID] = PDCC.[ProductsID]
		INNER JOIN camOptions AS CO 
			ON CO.[EmployersID] = CP.[EmployersID]
			AND CO.[ProductsID] = CP.[ProductsID]
			AND CO.[OptionsID] = PDCC.[OptionsID]
		INNER JOIN DependentCoverage50 AS DC 
			ON D.[DependentsID] = DC.[DependentsID]
			AND PERCOV.[PersonsCoverageID] = DC.[PersonsCoverageID]
WHERE	UHC.[mapJobsID] = @intJobsID
AND		UHC.[RecordSource] = 'D'
AND		((CP.EmployerKey = '3') AND (CO.EmployerKey NOT IN ('2')))		-- 3 == Vision
AND		UHC.[PLAN_NAME3] IS NULL


/************************************************************
	Update existing PERSON Data for DataOutPLICC12UHCCOBRA, 
	Employee's HealthCare Flexible Spending Account
************************************************************/
UPDATE 	UHC
SET		[FSAOptionEmployerKey] = CO.[EmployerKey],
		[PLAN_NAME4] = 
			CASE CO.[EmployerKey]
				WHEN '1' THEN @HCFSAOptionCode
				ELSE Null
			END,	
		[PLAN_COV_CODE4] = PDCC.[eeCoverageLevelsID],
		[PLAN_COV_START4] = PERCOV.[CoverageBeginDate],
		[PLAN_COV_END4] = PDCC.[CoverageEndDate],
		[CoverageEndDate] = PDCC.[CoverageEndDate],
		[PLAN_RATE4] = (PERCOV.[MonthlyCostPre] + PERCOV.[MonthlyCostPost]),
		[TableRecordIDFSA] = PDCC.[TableRecordID]
FROM 	DataOutPLICC12UHCCOBRA AS UHC
		INNER JOIN PersonDependentCobraCoverage45 PDCC 
			ON UHC.[PersonsID] = PDCC.[PersonsID]
		INNER JOIN PersonCoverage50 AS PERCOV 
			ON PERCOV.[mapEmployersID] = UHC.[mapEmployersID]
			AND	PERCOV.[mapJobsID] = UHC.[mapJobsID]
			AND PERCOV.[PersonsID] = UHC.[PersonsID]
			AND	PERCOV.[PersonsID] = PDCC.[PersonsID]
			AND	PERCOV.[ProductsID] = PDCC.[ProductsID]
			AND	PERCOV.[OptionsID] = PDCC.[OptionsID]
		INNER JOIN camEmployers AS E 
			ON E.[EmployerKey] = CAST(UHC.[mapEmployersID] AS VARCHAR)
		INNER JOIN camProducts AS CP 
			ON CP.[EmployersID] = E.[EmployersID]
			AND CP.[ProductsID] = PDCC.[ProductsID]
		INNER JOIN camOptions AS CO 
			ON CO.[EmployersID] = CP.[EmployersID]
			AND CO.[ProductsID] = CP.[ProductsID]
			AND CO.[OptionsID] = PDCC.[OptionsID]
WHERE	UHC.[mapJobsID] = @intJobsID
AND		UHC.[RecordSource] = 'P'
AND		PDCC.[DependentsID] IS NULL
AND		((CP.EmployerKey = '17') AND (CO.OptOutFlag = 0))				-- 17 == HealthCare FSA


/************************************************************
	Update existing Dependent Data for DataOutPLICC010UHCSentry, 
	Dependent's HealthCare Flexible Spending Account
************************************************************/
UPDATE 	UHC
SET		[FSAOptionEmployerKey] = CO.[EmployerKey],
		[PLAN_NAME4] = 
			CASE CO.[EmployerKey]
				WHEN '1' THEN @HCFSAOptionCode
				ELSE Null
			END,		
		[PLAN_COV_CODE4] = PDCC.[eeCoverageLevelsID],
		[PLAN_COV_START4] = PERCOV.[CoverageBeginDate],
		[PLAN_COV_END4] = PDCC.[CoverageEndDate],
		[CoverageEndDate] = PDCC.[CoverageEndDate],
		[PLAN_RATE4] = (PERCOV.[MonthlyCostPre] + PERCOV.[MonthlyCostPost]),
		[TableRecordIDFSA] = PDCC.[TableRecordID]
FROM 	DataOutPLICC12UHCCOBRA AS UHC
		INNER JOIN Dependents50 AS D 
			ON UHC.[PersonsID] = D.[PersonsID]
			AND UHC.[DependentsMapperID] = D.[MapperID]
		INNER JOIN PersonDependentCobraCoverage45 PDCC 
			ON UHC.[PersonsID] = PDCC.[PersonsID]
		INNER JOIN PersonCoverage50 AS PERCOV 
			ON PERCOV.[mapEmployersID] = UHC.[mapEmployersID]
			AND	PERCOV.[mapJobsID] = UHC.[mapJobsID]
			AND PERCOV.[PersonsID] = UHC.[PersonsID]
			AND	PERCOV.[PersonsID] = PDCC.[PersonsID]
			AND	PERCOV.[ProductsID] = PDCC.[ProductsID]
			AND	PERCOV.[OptionsID] = PDCC.[OptionsID]
		INNER JOIN camEmployers AS E 
			ON E.[EmployerKey] = CAST(UHC.[mapEmployersID] AS VARCHAR)
		INNER JOIN camProducts AS CP 
			ON CP.[EmployersID] = E.[EmployersID]
			AND CP.[ProductsID] = PDCC.[ProductsID]
		INNER JOIN camOptions AS CO 
			ON CO.[EmployersID] = CP.[EmployersID]
			AND CO.[ProductsID] = CP.[ProductsID]
			AND CO.[OptionsID] = PDCC.[OptionsID]
		INNER JOIN DependentCoverage50 AS DC 
			ON D.[DependentsID] = DC.[DependentsID]
			AND PERCOV.[PersonsCoverageID] = DC.[PersonsCoverageID]
WHERE	UHC.[mapJobsID] = @intJobsID
AND		UHC.[RecordSource] = 'D'
AND		((CP.EmployerKey = '17') AND (CO.OptOutFlag = 0))				-- 17 == HealthCare FSA


/************************************************************
	Update existing Dependent Data for DataOutPLICC12UHCCOBRA, 
	Dependent's HealthCare Flexible Spending Account
	DEPENDENT Records FOR TERMD Employees
************************************************************/
UPDATE 	UHC
SET		[FSAOptionEmployerKey] = CO.[EmployerKey],
		[PLAN_NAME4] = 
			CASE CO.[EmployerKey]
				WHEN '1' THEN @HCFSAOptionCode
				ELSE Null
			END,		
		[PLAN_COV_CODE4] = PDCC.[eeCoverageLevelsID],
		[PLAN_COV_START4] = PERCOV.[CoverageBeginDate],
		[PLAN_COV_END4] = PDCC.[CoverageEndDate],
		[CoverageEndDate] = PDCC.[CoverageEndDate],
		[PLAN_RATE4] = (PERCOV.[MonthlyCostPre] + PERCOV.[MonthlyCostPost]),
		[TableRecordIDFSA] = PDCC.[TableRecordID]
FROM 	DataOutPLICC12UHCCOBRA AS UHC
		INNER JOIN Dependents50 AS D 
			ON UHC.[PersonsID] = D.[PersonsID]
			AND UHC.[DependentsMapperID] = D.[MapperID]
		INNER JOIN PersonDependentCobraCoverage45 PDCC 
			ON UHC.[PersonsID] = PDCC.[PersonsID]
		INNER JOIN PersonCoverage50 AS PERCOV 
			ON PERCOV.[mapEmployersID] = UHC.[mapEmployersID]
			AND	PERCOV.[mapJobsID] = UHC.[mapJobsID]
			AND PERCOV.[PersonsID] = UHC.[PersonsID]
			AND	PERCOV.[PersonsID] = PDCC.[PersonsID]
			AND	PERCOV.[ProductsID] = PDCC.[ProductsID]
			AND	PERCOV.[OptionsID] = PDCC.[OptionsID]
		INNER JOIN camEmployers AS E 
			ON E.[EmployerKey] = CAST(UHC.[mapEmployersID] AS VARCHAR)
		INNER JOIN camProducts AS CP 
			ON CP.[EmployersID] = E.[EmployersID]
			AND CP.[ProductsID] = PDCC.[ProductsID]
		INNER JOIN camOptions AS CO 
			ON CO.[EmployersID] = CP.[EmployersID]
			AND CO.[ProductsID] = CP.[ProductsID]
			AND CO.[OptionsID] = PDCC.[OptionsID]
		INNER JOIN DependentCoverage50 AS DC 
			ON D.[DependentsID] = DC.[DependentsID]
			AND PERCOV.[PersonsCoverageID] = DC.[PersonsCoverageID]
WHERE	UHC.[mapJobsID] = @intJobsID
AND		UHC.[RecordSource] = 'D'
AND		((CP.EmployerKey = '17') AND (CO.OptOutFlag = 0))				-- 17 == HealthCare FSA


/************************************************************
	Employee's Action Code

	TNB CODECHANGE 20031121
	The [ACTION_CODE] is now being set along with [QUALIFYING_EVENT_TYPE]
	up above.

	If Employee has a qualifying event set Action code to 03. 
	If there are any dependents that lose coverage due to this 
	event, set the dependents action code to 02
************************************************************/
/*
UPDATE	UHC
SET		[ACTION_CODE] = '03'
FROM 	DataOutPLICC12UHCCOBRA AS UHC
WHERE	UHC.[mapJobsID] = @intJobsID
AND		UHC.[RecordSource] = 'P'
AND		UHC.[CoverageEndDate] IS NOT NULL
*/


/************************************************************
	Dependent's Action Code
************************************************************/
/*
UPDATE	UHCD
SET		[ACTION_CODE] = '02'
FROM 	DataOutPLICC12UHCCOBRA AS UHCE
		INNER JOIN DataOutPLICC12UHCCOBRA AS UHCD
			ON UHCD.[mapJobsID] = UHCE.[mapJobsID]
			AND UHCD.[PersonsMapperID] = UHCE.[PersonsMapperID]
WHERE	UHCE.[mapJobsID] = @intJobsID
AND		UHCE.[RecordSource] = 'P'
AND		UHCD.[RecordSource] = 'D'
AND		UHCE.[CoverageEndDate] IS NOT NULL
AND		UHCD.[CoverageEndDate] IS NOT NULL
*/


/************************************************************
	Employee's Action Code
	If a dependent loses coverage but the employee doesn’t, 
	set the action code on the employee to 01 and the dependent 
	action code to 06.
************************************************************/
/*
UPDATE	UHC
SET		[ACTION_CODE] = '01'
FROM 	DataOutPLICC12UHCCOBRA AS UHC
WHERE	UHC.[mapJobsID] = @intJobsID
AND		UHC.[RecordSource] = 'P'
AND		UHC.[CoverageEndDate] IS NULL
*/


/************************************************************
	Dependent's Action Code
************************************************************/
/*
UPDATE	UHCD
SET		[ACTION_CODE] = '06'
FROM 	DataOutPLICC12UHCCOBRA AS UHCE
		INNER JOIN DataOutPLICC12UHCCOBRA AS UHCD
			ON UHCD.[mapJobsID] = UHCE.[mapJobsID]
			AND UHCD.[PersonsMapperID] = UHCE.[PersonsMapperID]
WHERE	UHCE.[mapJobsID] = @intJobsID
AND		UHCE.[RecordSource] = 'P'
AND		UHCD.[RecordSource] = 'D'
AND		UHCE.[CoverageEndDate] IS NULL
AND		UHCD.[CoverageEndDate] IS NOT NULL
*/

/************************************************************
	Employee's Action Code
	If the employee is deceased, set the action code on the 
	employee to 04 and the dependent action code to 06. 
************************************************************/
/*
UPDATE	UHC
SET		[ACTION_CODE] = '04'
FROM 	DataOutPLICC12UHCCOBRA AS UHC
		INNER JOIN Persons50 AS P
			ON P.[MapperID]  = UHC.[PersonsMapperID]
WHERE	UHC.[mapJobsID] = @intJobsID
AND		UHC.[RecordSource] = 'P'
AND		P.[eePersonStatusID] = 2
*/


/************************************************************
	Dependent's Action Code
************************************************************/
/*
UPDATE	UHCD
SET		[ACTION_CODE] = '06'
FROM 	DataOutPLICC12UHCCOBRA AS UHCE
		INNER JOIN DataOutPLICC12UHCCOBRA AS UHCD
			ON UHCD.[mapJobsID] = UHCE.[mapJobsID]
			AND UHCD.[PersonsMapperID] = UHCE.[PersonsMapperID]
WHERE	UHCE.[mapJobsID] = @intJobsID
AND		UHCE.[RecordSource] = 'P'
AND		UHCD.[RecordSource] = 'D'
AND		UHCE.[ACTION_CODE] = '04'
*/

--Clear the Waiting Rule per for ActionCode not in 03,06
	--CCR 7/2/2003
/*
UPDATE	UHC
SET		[WAITING_START_DATE] = NULL
FROM 	DataOutPLICC12UHCCOBRA AS UHC
WHERE	UHC.[mapJobsID] = @intJobsID
AND		UHC.[ACTION_CODE] NOT IN ('03','06')
*/

UPDATE	UHC
SET		PLAN_COV_CODE4 = '98'
FROM 	DataOutPLICC12UHCCOBRA AS UHC
WHERE	UHC.[mapJobsID] = @intJobsID
AND		UHC.FSAOptionEmployerKey = '1'

UPDATE	UHC
SET		PLAN_COV_CODE1 = NULL
FROM 	DataOutPLICC12UHCCOBRA AS UHC
WHERE	UHC.[mapJobsID] = @intJobsID
AND		UHC.[ACTION_CODE] = '04'


/************************************************************
	Update the Items that are NOT using Org1
************************************************************/
UPDATE 	UHC
SET 	[PLAN_NAME1] = [PlanName]
FROM 	DataOutPLICC12UHCCOBRA UHC
		INNER JOIN carC12UHCMedicalPlanCoding carUHC 
			ON UHC.[mapEmployersID] = carUHC.[mapEmployersID]
			AND UHC.[mapJobsID] = carUHC.[mapJobsID]
			AND UHC.[CampusLocation] = carUHC.[Location]
			AND UHC.[MedicalOptionEmployerKey] = carUHC.[BAOptionsID]
			AND UHC.[OrgField3ID] = carUHC.[Org3]
WHERE 	UHC.[mapEmployersID] = @intEmployersID
AND 	UHC.[mapJobsID] = @intJobsID
AND		(
			(UHC.[MedicalOptionEmployerKey] BETWEEN 1 	AND 5) OR
			(UHC.[MedicalOptionEmployerKey] BETWEEN 10 	AND 11) OR
			(UHC.[MedicalOptionEmployerKey] BETWEEN 14 	AND 18)
		)
AND 	UHC.[Age] >= carUHC.[MinAge]
AND 	UHC.[Age] <= carUHC.[MaxAge]
AND 	carUHC.[UseOrg1] = 0


/************************************************************
	Update the Items that are using Org1
************************************************************/
UPDATE 	UHC
SET 	[PLAN_NAME1] = [PlanName]
FROM 	DataOutPLICC12UHCCOBRA UHC
		INNER JOIN carC12UHCMedicalPlanCoding carUHC 
			ON UHC.[mapEmployersID] = carUHC.[mapEmployersID]
			AND UHC.[mapJobsID] = carUHC.[mapJobsID]
			AND UHC.[CampusLocation] = carUHC.[Location]
			AND UHC.[MedicalOptionEmployerKey] = carUHC.[BAOptionsID]
			AND UHC.[OrgField3ID] = carUHC.[Org3]
			AND UHC.[OrgField1ID] = carUHC.[Org1]
WHERE 	UHC.[mapEmployersID] = @intEmployersID
AND 	UHC.[mapJobsID] = @intJobsID
AND		(
			(UHC.[MedicalOptionEmployerKey] BETWEEN 1 	AND 5) OR
			(UHC.[MedicalOptionEmployerKey] BETWEEN 10 	AND 11) OR
			(UHC.[MedicalOptionEmployerKey] BETWEEN 14 	AND 18)
		)
AND 	UHC.[Age] >= carUHC.[MinAge]
AND 	UHC.[Age] <= carUHC.[MaxAge]
AND 	carUHC.[UseOrg1] = 1
	

/************************************************************
	Update the Dependents with NULL Plan Name with the Employee's
************************************************************/
UPDATE	UHC1
SET 	[PLAN_NAME1] = UHC2.[PLAN_NAME1]
FROM	DataOutPLICC12UHCCOBRA UHC1
		INNER JOIN DataOutPLICC12UHCCOBRA UHC2 
			ON UHC1.[PersonsID] = UHC2.[PersonsID]
WHERE	UHC1.[mapEmployersID] = @intEmployersID
AND		UHC2.[mapEmployersID] = @intEmployersID
AND		UHC1.[mapJobsID] = @intJobsID
AND		UHC2.[mapJobsID] = @intJobsID
AND		UHC1.[RecordSource] = 'D'
AND		UHC2.[RecordSource] = 'E'
AND		UHC1.[PLAN_NAME1] IS NULL


/************************************************************
	Update the Records Using the Class
************************************************************/
UPDATE 	UHC
SET 	[PLAN_NAME1] = [PlanName]
FROM 	DataOutPLICC12UHCCOBRA UHC
		INNER JOIN carC12UHCMedicalPlanCoding carUHC 
			ON UHC.[mapEmployersID] = carUHC.[mapEmployersID]
			AND UHC.[mapJobsID] = carUHC.[mapJobsID]
			AND UHC.[CampusLocation] = carUHC.[Location]
			AND UHC.[MedicalOptionEmployerKey] = carUHC.[BAOptionsID]
		INNER JOIN Persons50 P 
			ON UHC.[PersonsID] = P.[PersonsID]
		INNER JOIN camClasses CLAS 
			ON P.[eeClassID] = CLAS.[eeClassID]
			AND carUHC.[ClassID] = CLAS.[EmployerKey]
WHERE 	UHC.[mapEmployersID] = @intEmployersID
AND 	UHC.[mapJobsID] = @intJobsID
AND		UHC.[PLAN_NAME1] IS NULL
AND 	carUHC.[UseClass] = 1








go
dba.stagetodbo
go
