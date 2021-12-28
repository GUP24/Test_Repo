create procedure stage.sp_DATAOUT_ICW_C06_COBRA_2007
										(	
										@intEmployersID 	as int,
										@intJobsID 			as int,
										@intFileLoadLogID	as int
										)

AS

/******************************************************************
Purpose :   This will Populate The DataOutICWC06CobraSubscriber table - 2006 version

Inputs  :   EmployersID	@mapEmployersId
			JobID		@mapJobsId
		
Returns :   None

Authors :	Richard W Collins		Copied from sp_DATAOUT_ICW_C06_COBRA

History :	Richard W Collins		TD #1100 - Dependent Records not marked with proper TableRecordID
									due to loose joins from PDCC to Dependents
		
			Gopala					Modified 9/22/2006 per TD #1607
									Added new options for Product 1. Modified Employee and Dependent records
									per ISD.
									
			Richard W Collins		Modified 01/12/2007	TD #1928 and ITG #46912
									Added new Options for 2007 Plan Year
									
exec 	sp_DATAOUT_ICW_C06_COBRA_2007 	@intEmployersID, @intJobsID
*******************************************************************/

DECLARE	@intError		int
DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)


/*
	DECLARE @intEmployersID 	int
	DECLARE @intJobsID			int
	DECLARE	@intFileLoadLogID	int
	SET @intEmployersID 		= 25
	SET @intJobsID 				= 819
	SET	@intFileLoadLogID		= -1
*/

SET NOCOUNT ON

-- Delete the DataOutICWC06CobraSubscriber Table
/*
DELETE
FROM	DataOutICWC06CobraSubscriber
WHERE	mapJobsID = @intJobsID
*/

-- We have to do this so that the RecordNumber starting out with 1
-- This table s/b for ICW C06 only. Do not share this table w/ other.

/****************************************
	Modified to Remove truncate
****************************************/
DELETE FROM DataOutICWC06CobraSubscriber


IF @@ERROR != 0
	BEGIN
		SET 	@intError = 1
		GOTO 	ERRORHANDLER
	END


/************************************************************
		Insert new PERSON Data
************************************************************/
INSERT	INTO DataOutICWC06CobraSubscriber(
		[mapEmployersID],
		[mapJobsID],
		[mapFileLoadLogID],
		-- [RecordID],
		[PersonsID],
		[PersonsMapperID],
		[DependentsMapperID],
		[MapperID],
		-- [TableRecordID1],
		[TableRecordType],
		-- [TableRecordID2],
		-- [TableRecordID19],
		-- [TableRecordID20],
		[CompanyIdentifier],
		[RecordNumber],
		[RecordType],
		[EmployeeID],
		[EmployeeSSN],
		[DependentSSN],
		[Relationship],
		[LastName],
		[FirstName],
		[MiddleInitial],
		[Sex],
		[StreetAddress1],
		[StreetAddress2],
		[City],
		[State],
		[Zip],
		[Phone],
		[EmailAddress],
		[DateOfBirth],
		[WaitingPeriodStartDate],
		[MedicalCoverageStartDate],
		[CompanyDivision],
		[PaidThroughDate],
		[QualifyingEventCode],
		[QualifyingEventDate],
		[Disabled],
		[ElectiveDate],
		[TransmitDate],
		-- [ElectionNoticeMailDate],
		-- [SeveranceDate],
		-- [Filler1],
		-- [Filler2],
		-- [PlanType1],
		-- [PlanID1],
		-- [CoverageLevel1],
		-- [PreCOBRACoverageEndDate1],
		-- [EmployeeOnlyPremium1],
		-- [DependentCoveragePremium1],
		-- [TotalPremium1],
		-- [Filler31],
		-- [Filler41],
		-- [Filler51],
		-- [PlanType1V],
		-- [PlanID1V],
		-- [CoverageLevel1V],
		-- [PreCOBRACoverageEndDate1V],
		-- [EmployeeOnlyPremium1V],
		-- [DependentCoveragePremium1V],
		-- [TotalPremium1V],
		-- [Filler31V],
		-- [Filler41V],
		-- [Filler51V],
		-- [PlanType1A],
		-- [PlanID1A],
		-- [CoverageLevel1A],
		-- [PreCOBRACoverageEndDate1A],
		-- [EmployeeOnlyPremium1A],
		-- [DependentCoveragePremium1A],
		-- [TotalPremium1A],
		-- [Filler31A],
		-- [Filler41A],
		-- [Filler51A],
		-- [PlanType2],
		-- [PlanID2],
		-- [CoverageLevel2],
		-- [PreCOBRACoverageEndDate2],
		-- [EmployeeOnlyPremium2],
		-- [DependentCoveragePremium2],
		-- [TotalPremium2],
		-- [Filler32],
		-- [Filler42],
		-- [Filler52],
		-- [PlanType19],
		-- [PlanID19],
		-- [CoverageLevel19],
		-- [PreCOBRACoverageEndDate19],
		-- [EmployeeOnlyPremium19],
		-- [DependentCoveragePremium19],
		-- [TotalPremium19],
		-- [Filler319],
		-- [Filler419],
		-- [Filler519],
		-- [PlanType20],
		-- [PlanID20],
		-- [CoverageLevel20],
		-- [PreCOBRACoverageEndDate20],
		-- [EmployeeOnlyPremium20],
		-- [DependentCoveragePremium20],
		-- [TotalPremium20],
		-- [Filler320],
		-- [Filler420],
		-- [Filler520],
		[ErrorFlag],
		[ActionFlag]
		)
		(
		SELECT	DISTINCT
				P.[mapEmployersID],                                             -- [mapEmployersID]
				P.[mapJobsID],                                                  -- [mapJobsID]
				P.[mapFileLoadLogID],                                           -- [mapFileLoadLogID]
				--[RecordID],                                                   -- [RecordID]
				P.[PersonsID],                                                  -- [PersonsID]
				P.[MapperID],                                             		-- [PersonsMapperID]
				Null,                                         					-- [DependentsMapperID]
				P.[MapperID],                                                   -- [MapperID]
				-- PDCC.[TableRecordID],											-- [TableRecordID1],
				'E',															-- [TableRecordType],
				-- PDCC.[TableRecordID],											-- [TableRecordID2],
				-- PDCC.[TableRecordID],											-- [TableRecordID19],
				-- PDCC.[TableRecordID],											-- [TableRecordID20],
				'ICW Group',                                          			-- [CompanyIdentifier]
				Null,                                         					-- [RecordNumber]
				'E',                                                 			-- [RecordType]
				Null,                                         					-- [EmployeeID]
				P.[SSN],                                                		-- [EmployeeSSN]
				Null,                                         					-- [DependentSSN]
				'0',                                               				-- [Relationship]
				P.[LastName],                                                   -- [LastName]
				P.[FirstName],                                                  -- [FirstName]
				P.[MiddleName],                                              	-- [MiddleInitial]
				CAST(P.[eeGenderID] AS varchar),                                -- [Sex]
				P.[Address],                                             		-- [StreetAddress1]
				P.[Address2],                                             		-- [StreetAddress2]
				P.[City],                                                       -- [City]
				P.[State],                                                      -- [State]
				P.[Zip],                                                        -- [Zip]
				P.[HomePhone],                                                  -- [Phone]
				P.[Email],                                               		-- [EmailAddress]
				CAST(P.[DateOfBirth] AS varchar),                               -- [DateOfBirth]
				Null,                                  							-- [WaitingPeriodStartDate]
				Null,                                         					-- [MedicalCoverageStartDate]
				'01',                                            				-- [CompanyDivision]
				Null,                                         					-- [PaidThroughDate]
				CAST(PDCC.[eeEventsID] AS varchar),                                -- [QualifyingEventCode]
				PDCC.[EventDate],                                        			-- [QualifyingEventDate]
				Null,                                         					-- [Disabled]
				Null,                                         					-- [ElectiveDate]
				CAST(GETDATE() AS varchar),                                     -- [TransmitDate]
				-- P.[ElectionNoticeMailDate],                                     -- [ElectionNoticeMailDate]
				-- P.[SeveranceDate],                                         		-- [SeveranceDate]
				-- P.[Filler1],                                         			-- [Filler1]
				-- P.[Filler2],                                         			-- [Filler2]
				-- P.[PlanType1],                                                  -- [PlanType1]
				-- P.[PlanID1],                                                    -- [PlanID1]
				-- P.[CoverageLevel1],                                             -- [CoverageLevel1]
				-- P.[PreCOBRACoverageEndDate1],                                   -- [PreCOBRACoverageEndDate1]
				-- P.[EmployeeOnlyPremium1],                                       -- [EmployeeOnlyPremium1]
				-- P.[DependentCoveragePremium1],                                  -- [DependentCoveragePremium1]
				-- P.[TotalPremium1],                                              -- [TotalPremium1]
				-- P.[Filler31],                                                   -- [Filler31]
				-- P.[Filler41],                                                   -- [Filler41]
				-- P.[Filler51],                                                   -- [Filler51]
				-- P.[PlanType1V],                                                 -- [PlanType1V]
				-- P.[PlanID1V],                                                   -- [PlanID1V]
				-- P.[CoverageLevel1V],                                            -- [CoverageLevel1V]
				-- P.[PreCOBRACoverageEndDate1V],                                  -- [PreCOBRACoverageEndDate1V]
				-- P.[EmployeeOnlyPremium1V],                                      -- [EmployeeOnlyPremium1V]
				-- P.[DependentCoveragePremium1V],                                 -- [DependentCoveragePremium1V]
				-- P.[TotalPremium1V],                                             -- [TotalPremium1V]
				-- P.[Filler31V],                                                  -- [Filler31V]
				-- P.[Filler41V],                                                  -- [Filler41V]
				-- P.[Filler51V],                                                  -- [Filler51V]
				-- P.[PlanType1A],                                                 -- [PlanType1A]
				-- P.[PlanID1A],                                                   -- [PlanID1A]
				-- P.[CoverageLevel1A],                                            -- [CoverageLevel1A]
				-- P.[PreCOBRACoverageEndDate1A],                                  -- [PreCOBRACoverageEndDate1A]
				-- P.[EmployeeOnlyPremium1A],                                      -- [EmployeeOnlyPremium1A]
				-- P.[DependentCoveragePremium1A],                                 -- [DependentCoveragePremium1A]
				-- P.[TotalPremium1A],                                             -- [TotalPremium1A]
				-- P.[Filler31A],                                                  -- [Filler31A]
				-- P.[Filler41A],                                                  -- [Filler41A]
				-- P.[Filler51A],                                                  -- [Filler51A]
				-- P.[PlanType2],                                                  -- [PlanType2]
				-- P.[PlanID2],                                                    -- [PlanID2]
				-- P.[CoverageLevel2],                                             -- [CoverageLevel2]
				-- P.[PreCOBRACoverageEndDate2],                                   -- [PreCOBRACoverageEndDate2]
				-- P.[EmployeeOnlyPremium2],                                       -- [EmployeeOnlyPremium2]
				-- P.[DependentCoveragePremium2],                                  -- [DependentCoveragePremium2]
				-- P.[TotalPremium2],                                              -- [TotalPremium2]
				-- P.[Filler32],                                                   -- [Filler32]
				-- P.[Filler42],                                                   -- [Filler42]
				-- P.[Filler52],                                                   -- [Filler52]
				-- P.[PlanType19],                                                 -- [PlanType19]
				-- P.[PlanID19],                                                   -- [PlanID19]
				-- P.[CoverageLevel19],                    -- [CoverageLevel19]
				-- P.[PreCOBRACoverageEndDate19],                                  -- [PreCOBRACoverageEndDate19]
				-- P.[EmployeeOnlyPremium19],                                      -- [EmployeeOnlyPremium19]
				-- P.[DependentCoveragePremium19],                                 -- [DependentCoveragePremium19]
				-- P.[TotalPremium19],                                             -- [TotalPremium19]
				-- P.[Filler319],                                                  -- [Filler319]
				-- P.[Filler419],                                                  -- [Filler419]
				-- P.[Filler519],                                                  -- [Filler519]
				-- P.[PlanType20],                                                 -- [PlanType20]
				-- P.[PlanID20],                                                   -- [PlanID20]
				-- P.[CoverageLevel20],                                            -- [CoverageLevel20]
				-- P.[PreCOBRACoverageEndDate20],                                  -- [PreCOBRACoverageEndDate20]
				-- P.[EmployeeOnlyPremium20],                                      -- [EmployeeOnlyPremium20]
				-- P.[DependentCoveragePremium20],                                 -- [DependentCoveragePremium20]
				-- P.[TotalPremium20],                                             -- [TotalPremium20]
				-- P.[Filler320],                                                  -- [Filler320]
				-- P.[Filler420],                                                  -- [Filler420]
				-- P.[Filler520],                                                  -- [Filler520]
				Null,                                         					-- [ErrorFlag]
				'COE'																-- [ActionFlag]
		FROM 	Persons50 AS P
				INNER JOIN PersonDependentCobraCoverage45 	AS PDCC	ON 	PDCC.[PersonsID] 			= P.[PersonsID]
				INNER JOIN PersonCoverage50 				AS PC	ON 	PC.[PersonsID] 				= P.[PersonsID]
																	AND	PC.[PersonsID] 				= PDCC.[PersonsID]
																	AND PC.[ProductsID] 			= PDCC.[ProductsID]
																	AND PC.[OptionsID] 				= PDCC.[OptionsID]
				INNER JOIN camEmployersLocation 			AS EL 	ON 	EL.[EmployersLocationID] 	= P.[EmployersLocationID]
				INNER JOIN camProducts 						AS CP 	ON 	CP.[ProductsID] 			= PDCC.[ProductsID]
				INNER JOIN camOptions 						AS CO	ON 	CO.[ProductsID] 			= PDCC.[ProductsID]
																	AND CO.[OptionsID] 				= PDCC.[OptionsID]
		WHERE	P.[mapJobsID] = @intJobsID
		AND		PDCC.[DependentsID] IS NULL
		AND		CAST(PC.[CoverageBeginDate] AS datetime) != CAST(PDCC.[CoverageEndDate] AS datetime)
		AND		P.[DeathDate] IS NULL
		AND		CP.[EmployerKey] IN ('1', '2', '19', '55')							-- 1 	== Medical UHC
																					-- 2 	== Dental
																					-- 19 	== Medical FSA
																					-- 55	== EAP
		AND		CO.[OptOutFlag] = 0
		AND 	EL.[LocationFlag] = 0											-- Excluding Test Locations
		AND		DATEDIFF(d, PDCC.[EventDate], GETDATE()) <= 180
	)
		
IF @@ERROR != 0
	BEGIN
		SET 	@intError = 2
		GOTO 	ERRORHANDLER
	END


/************************************************************
		Insert new DEPENDENT Data
************************************************************/
INSERT	INTO DataOutICWC06CobraSubscriber(
		[mapEmployersID],
		[mapJobsID],
		[mapFileLoadLogID],
		-- [RecordID],
		[PersonsID],
		[PersonsMapperID],
		[DependentsMapperID],
		[MapperID],
		-- [TableRecordID1],
		[TableRecordType],
		-- [TableRecordID2],
		-- [TableRecordID19],
		-- [TableRecordID20],
		[CompanyIdentifier],
		[RecordNumber],
		[RecordType],
		[EmployeeID],
		[EmployeeSSN],
		[DependentSSN],
		[Relationship],
		[LastName],
		[FirstName],
		[MiddleInitial],
		[Sex],
		[StreetAddress1],
		[StreetAddress2],
		[City],
		[State],
		[Zip],
		[Phone],
		[EmailAddress],
		[DateOfBirth],
		[WaitingPeriodStartDate],
		[MedicalCoverageStartDate],
		[CompanyDivision],
		[PaidThroughDate],
		[QualifyingEventCode],
		[QualifyingEventDate],
		[Disabled],
		[ElectiveDate],
		[TransmitDate],
		-- [ElectionNoticeMailDate],
		-- [SeveranceDate],
		-- [Filler1],
		-- [Filler2],
		-- [PlanType1],
		-- [PlanID1],
		-- [CoverageLevel1],
		-- [PreCOBRACoverageEndDate1],
		-- [EmployeeOnlyPremium1],
		-- [DependentCoveragePremium1],
		-- [TotalPremium1],
		-- [Filler31],
		-- [Filler41],
		-- [Filler51],
		-- [PlanType1V],
		-- [PlanID1V],
		-- [CoverageLevel1V],
		-- [PreCOBRACoverageEndDate1V],
		-- [EmployeeOnlyPremium1V],
		-- [DependentCoveragePremium1V],
		-- [TotalPremium1V],
		-- [Filler31V],
		-- [Filler41V],
		-- [Filler51V],
		-- [PlanType1A],
		-- [PlanID1A],
		-- [CoverageLevel1A],
		-- [PreCOBRACoverageEndDate1A],
		-- [EmployeeOnlyPremium1A],
		-- [DependentCoveragePremium1A],
		-- [TotalPremium1A],
		-- [Filler31A],
		-- [Filler41A],
		-- [Filler51A],
		-- [PlanType2],
		-- [PlanID2],
		-- [CoverageLevel2],
		-- [PreCOBRACoverageEndDate2],
		-- [EmployeeOnlyPremium2],
		-- [DependentCoveragePremium2],
		-- [TotalPremium2],
		-- [Filler32],
		-- [Filler42],
		-- [Filler52],
		-- [PlanType19],
		-- [PlanID19],
		-- [CoverageLevel19],
		-- [PreCOBRACoverageEndDate19],
		-- [EmployeeOnlyPremium19],
		-- [DependentCoveragePremium19],
		-- [TotalPremium19],
		-- [Filler319],
		-- [Filler419],
		-- [Filler519],
		-- [PlanType20],
		-- [PlanID20],
		-- [CoverageLevel20],
		-- [PreCOBRACoverageEndDate20],
		-- [EmployeeOnlyPremium20],
		-- [DependentCoveragePremium20],
		-- [TotalPremium20],
		-- [Filler320],
		-- [Filler420],
		-- [Filler520],
		[ErrorFlag],
		[ActionFlag]
		)
		(
		SELECT	DISTINCT
				P.[mapEmployersID],                                             -- [mapEmployersID]
				P.[mapJobsID],                                                  -- [mapJobsID]
				P.[mapFileLoadLogID],                                           -- [mapFileLoadLogID]
				--[RecordID],                                                   -- [RecordID]
				P.[PersonsID],                                                  -- [PersonsID]
				P.[MapperID],                                             		-- [PersonsMapperID]
				D.[MapperID],                                             		-- [DependentsMapperID]
				D.[MapperID],                                                   -- [MapperID]
				-- PDCC.[TableRecordID],											-- [TableRecordID1],
				'D',															-- [TableRecordType],
				-- PDCC.[TableRecordID],											-- [TableRecordID2],
				-- PDCC.[TableRecordID],											-- [TableRecordID19],
				-- PDCC.[TableRecordID],											-- [TableRecordID20],
				'ICW Group',                                          			-- [CompanyIdentifier]
				Null,                                         					-- [RecordNumber]
				'E',                                                 			-- [RecordType]
				Null,                                         					-- [EmployeeID]
				P.[SSN],                                                		-- [EmployeeSSN]
				D.[SSN],                                                		-- [DependentSSN]
				[Relationship] =
					CASE
						WHEN D.[eeDependentRelationID] = 2 THEN '1'
						WHEN D.[eeDependentRelationID] IN (1, 24, 27, 39, 40, 41) THEN '2'
						WHEN D.[eeDependentRelationID] = 8 THEN '5'
						ELSE '6'
					END,                                      					-- [Relationship]
				D.[LastName],                                                   -- [LastName]
				D.[FirstName],                                                  -- [FirstName]
				D.[MiddleName],                                              	-- [MiddleInitial]
				CAST(D.[eeGenderID] AS varchar),                                -- [Sex]
				D.[Address],                                             		-- [StreetAddress1]
				D.[Address2],                                             		-- [StreetAddress2]
				D.[City],      -- [City]
				D.[State],                                                      -- [State]
				D.[Zip],                                                        -- [Zip]
				-- D.[HomePhone],                                                  -- [Phone]
				NULL,                                                  			-- [Phone]
				-- D.[Email],                                               		-- [EmailAddress]
				NULL,                                               		-- [EmailAddress]
				CAST(D.[DateOfBirth] AS varchar),                               -- [DateOfBirth]
				Null,                                  							-- [WaitingPeriodStartDate]
				Null,                                         					-- [MedicalCoverageStartDate]
				'01',                                            				-- [CompanyDivision]
				Null,                                         					-- [PaidThroughDate]
				CAST(PDCC.[eeEventsID] AS varchar),                                -- [QualifyingEventCode]
				PDCC.[EventDate],                                        			-- [QualifyingEventDate]
				Null,                                         					-- [Disabled]
				Null,                                         					-- [ElectiveDate]
				CAST(GETDATE() AS varchar),                                     -- [TransmitDate]
				-- P.[ElectionNoticeMailDate],                                     -- [ElectionNoticeMailDate]
				-- P.[SeveranceDate],                                         		-- [SeveranceDate]
				-- P.[Filler1],                                         			-- [Filler1]
				-- P.[Filler2],                                         			-- [Filler2]
				-- P.[PlanType1],                                                  -- [PlanType1]
				-- P.[PlanID1],                                                    -- [PlanID1]
				-- P.[CoverageLevel1],                                             -- [CoverageLevel1]
				-- P.[PreCOBRACoverageEndDate1],                                   -- [PreCOBRACoverageEndDate1]
				-- P.[EmployeeOnlyPremium1],                                       -- [EmployeeOnlyPremium1]
				-- P.[DependentCoveragePremium1],                                  -- [DependentCoveragePremium1]
				-- P.[TotalPremium1],                                              -- [TotalPremium1]
				-- P.[Filler31],                                                   -- [Filler31]
				-- P.[Filler41],                                                   -- [Filler41]
				-- P.[Filler51],                                                   -- [Filler51]
				-- P.[PlanType1V],                                                 -- [PlanType1V]
				-- P.[PlanID1V],                                                   -- [PlanID1V]
				-- P.[CoverageLevel1V],                                            -- [CoverageLevel1V]
				-- P.[PreCOBRACoverageEndDate1V],                                  -- [PreCOBRACoverageEndDate1V]
				-- P.[EmployeeOnlyPremium1V],                                      -- [EmployeeOnlyPremium1V]
				-- P.[DependentCoveragePremium1V],                                 -- [DependentCoveragePremium1V]
				-- P.[TotalPremium1V],                                             -- [TotalPremium1V]
				-- P.[Filler31V],                                                  -- [Filler31V]
				-- P.[Filler41V],                                                  -- [Filler41V]
				-- P.[Filler51V],                                                  -- [Filler51V]
				-- P.[PlanType1A],                                                 -- [PlanType1A]
				-- P.[PlanID1A],                                                   -- [PlanID1A]
				-- P.[CoverageLevel1A],                                            -- [CoverageLevel1A]
				-- P.[PreCOBRACoverageEndDate1A],                                  -- [PreCOBRACoverageEndDate1A]
				-- P.[EmployeeOnlyPremium1A],                                      -- [EmployeeOnlyPremium1A]
				-- P.[DependentCoveragePremium1A],                                 -- [DependentCoveragePremium1A]
				-- P.[TotalPremium1A],                                             -- [TotalPremium1A]
				-- P.[Filler31A],                                                  -- [Filler31A]
				-- P.[Filler41A],                                                  -- [Filler41A]
				-- P.[Filler51A],                                                  -- [Filler51A]
				-- P.[PlanType2],                                                  -- [PlanType2]
				-- P.[PlanID2],                                                    -- [PlanID2]
				-- P.[CoverageLevel2],                                             -- [CoverageLevel2]
				-- P.[PreCOBRACoverageEndDate2],                                   -- [PreCOBRACoverageEndDate2]
				-- P.[EmployeeOnlyPremium2],                                       -- [EmployeeOnlyPremium2]
				-- P.[DependentCoveragePremium2],                                  -- [DependentCoveragePremium2]
				-- P.[TotalPremium2],                                              -- [TotalPremium2]
				-- P.[Filler32],                                                   -- [Filler32]
				-- P.[Filler42],                                                   -- [Filler42]
				-- P.[Filler52],                                                   -- [Filler52]
				-- P.[PlanType19],                                                 -- [PlanType19]
				-- P.[PlanID19],                                                   -- [PlanID19]
				-- P.[CoverageLevel19],                                            -- [CoverageLevel19]
				-- P.[PreCOBRACoverageEndDate19],                                  -- [PreCOBRACoverageEndDate19]
				-- P.[EmployeeOnlyPremium19],                                      -- [EmployeeOnlyPremium19]
				-- P.[DependentCoveragePremium19],                                 -- [DependentCoveragePremium19]
				-- P.[TotalPremium19],                                             -- [TotalPremium19]
				-- P.[Filler319],                                                  -- [Filler319]
				-- P.[Filler419],                                                  -- [Filler419]
				-- P.[Filler519],                                                  -- [Filler519]
				-- P.[PlanType20],                                                 -- [PlanType20]
				-- P.[PlanID20],                                                   -- [PlanID20]
				-- P.[CoverageLevel20],                                            -- [CoverageLevel20]
				-- P.[PreCOBRACoverageEndDate20],                                  -- [PreCOBRACoverageEndDate20]
				-- P.[EmployeeOnlyPremium20],                                      -- [EmployeeOnlyPremium20]
				-- P.[DependentCoveragePremium20],                                 -- [DependentCoveragePremium20]
				-- P.[TotalPremium20],                                             -- [TotalPremium20]
				-- P.[Filler320],                                                  -- [Filler320]
				-- P.[Filler420],                                                  -- [Filler420]
				-- P.[Filler520],                                                  -- [Filler520]
				Null,                                         					-- [ErrorFlag]
				'COD'																-- [ActionFlag]
		FROM 	Persons50 P
				INNER JOIN Dependents50 					AS D 	ON  D.[PersonsID] 				= P.[PersonsID]
																	AND	D.[mapJobsID] 				= @intJobsID
				INNER JOIN PersonDependentCobraCoverage45 	AS PDCC	ON 	PDCC.[PersonsID] 			= P.[PersonsID]
																	AND PDCC.[DependentsID] 		= D.[DependentsID]
																	AND	PDCC.[mapJobsID] 			= @intJobsID
				INNER JOIN PersonCoverage50 				AS PC	ON 	PC.[PersonsID] 				= P.[PersonsID]
																	AND	PC.[PersonsID] 				= PDCC.[PersonsID]
																	AND PC.[ProductsID] 			= PDCC.[ProductsID]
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
		AND		CP.[EmployerKey] IN ('1', '2', '19', '55')							-- 1 	== Medical/Vision
																					-- 2 	== Dental
																					-- 19 	== Medical FSA
																					-- 55	== EAP
		AND		CO.[OptOutFlag] = 0
		AND 	EL.[LocationFlag] = 0											-- Excluding Test Locations
		AND		DATEDIFF(d, PDCC.[EventDate], GETDATE()) <= 180
	)
		
IF @@ERROR != 0
	BEGIN
		SET 	@intError = 3
		GOTO 	ERRORHANDLER
	END


/************************************************************
		Insert new PERSON Data
		Death
************************************************************/
INSERT	INTO DataOutICWC06CobraSubscriber(
		[mapEmployersID],
		[mapJobsID],
		[mapFileLoadLogID],
		-- [RecordID],
		[PersonsID],
		[PersonsMapperID],
		[DependentsMapperID],
		[MapperID],
		-- [TableRecordID1],
		[TableRecordType],
		-- [TableRecordID2],
		-- [TableRecordID19],
		-- [TableRecordID20],
		[CompanyIdentifier],
		[RecordNumber],
		[RecordType],
		[EmployeeID],
		[EmployeeSSN],
		[DependentSSN],
		[Relationship],
		[LastName],
		[FirstName],
		[MiddleInitial],
		[Sex],
		[StreetAddress1],
		[StreetAddress2],
		[City],
		[State],
		[Zip],
		[Phone],
		[EmailAddress],
		[DateOfBirth],
		[WaitingPeriodStartDate],
		[MedicalCoverageStartDate],
		[CompanyDivision],
		[PaidThroughDate],
		[QualifyingEventCode],
		[QualifyingEventDate],
		[Disabled],
		[ElectiveDate],
		[TransmitDate],
		-- [ElectionNoticeMailDate],
		-- [SeveranceDate],
		-- [Filler1],
		-- [Filler2],
		-- [PlanType1],
		-- [PlanID1],
		-- [CoverageLevel1],
		-- [PreCOBRACoverageEndDate1],
		-- [EmployeeOnlyPremium1],
		-- [DependentCoveragePremium1],
		-- [TotalPremium1],
		-- [Filler31],
		-- [Filler41],
		-- [Filler51],
		-- [PlanType1V],
		-- [PlanID1V],
		-- [CoverageLevel1V],
		-- [PreCOBRACoverageEndDate1V],
		-- [EmployeeOnlyPremium1V],
		-- [DependentCoveragePremium1V],
		-- [TotalPremium1V],
		-- [Filler31V],
		-- [Filler41V],
		-- [Filler51V],
		-- [PlanType1A],
		-- [PlanID1A],
		-- [CoverageLevel1A],
		-- [PreCOBRACoverageEndDate1A],
		-- [EmployeeOnlyPremium1A],
		-- [DependentCoveragePremium1A],
		-- [TotalPremium1A],
		-- [Filler31A],
		-- [Filler41A],
		-- [Filler51A],
		-- [PlanType2],
		-- [PlanID2],
		-- [CoverageLevel2],
		-- [PreCOBRACoverageEndDate2],
		-- [EmployeeOnlyPremium2],
		-- [DependentCoveragePremium2],
		-- [TotalPremium2],
		-- [Filler32],
		-- [Filler42],
		-- [Filler52],
		-- [PlanType19],
		-- [PlanID19],
		-- [CoverageLevel19],
		-- [PreCOBRACoverageEndDate19],
		-- [EmployeeOnlyPremium19],
		-- [DependentCoveragePremium19],
		-- [TotalPremium19],
		-- [Filler319],
		-- [Filler419],
		-- [Filler519],
		-- [PlanType20],
		-- [PlanID20],
		-- [CoverageLevel20],
		-- [PreCOBRACoverageEndDate20],
		-- [EmployeeOnlyPremium20],
		-- [DependentCoveragePremium20],
		-- [TotalPremium20],
		-- [Filler320],
		-- [Filler420],
		-- [Filler520],
		[ErrorFlag],
		[ActionFlag]
		)
		(
		SELECT	DISTINCT
				P.[mapEmployersID],                                             -- [mapEmployersID]
				P.[mapJobsID],                                                  -- [mapJobsID]
				P.[mapFileLoadLogID],                                           -- [mapFileLoadLogID]
				--[RecordID],                                                   -- [RecordID]
				P.[PersonsID],                                                  -- [PersonsID]
				P.[MapperID],                                             		-- [PersonsMapperID]
				D.[MapperID],                                         					-- [DependentsMapperID]
				D.[MapperID],                                                   -- [MapperID]
				-- PDCC.[TableRecordID],											-- [TableRecordID1],
				'D',															-- [TableRecordType],
				-- PDCC.[TableRecordID],											-- [TableRecordID2],
				-- PDCC.[TableRecordID],											-- [TableRecordID19],
				-- PDCC.[TableRecordID],											-- [TableRecordID20],
				'ICW Group',                                          			-- [CompanyIdentifier]
				Null,                                         					-- [RecordNumber]
				'E',                                                 			-- [RecordType]
				Null,                                         					-- [EmployeeID]
				P.[SSN],                                                		-- [EmployeeSSN]
				D.[SSN],                                         				-- [DependentSSN]
				[Relationship] =
					CASE
						WHEN D.[eeDependentRelationID] = 2 THEN '1'
						WHEN D.[eeDependentRelationID] IN (1, 24, 27, 39, 40, 41) THEN '2'
						WHEN D.[eeDependentRelationID] = 8 THEN '5'
						ELSE '6'
					END,                                      					-- [Relationship]
				D.[LastName],                                                   -- [LastName]
				D.[FirstName],                                                  -- [FirstName]
				D.[MiddleName],                                              	-- [MiddleInitial]
				CAST(D.[eeGenderID] AS varchar),                                -- [Sex]
				D.[Address],                                             		-- [StreetAddress1]
				D.[Address2],                                             		-- [StreetAddress2]
				D.[City],                                                       -- [City]
				D.[State],                                                      -- [State]
				D.[Zip],                                                        -- [Zip]
				Null,                                                  			-- [Phone]
				Null,                                               			-- [EmailAddress]
				CAST(D.[DateOfBirth] AS varchar),                               -- [DateOfBirth]
				Null,                                  							-- [WaitingPeriodStartDate]
				Null,                                         					-- [MedicalCoverageStartDate]
				'01',                                            				-- [CompanyDivision]
				Null,                                         					-- [PaidThroughDate]
				CAST(PDCC.[eeEventsID] AS varchar),                                -- [QualifyingEventCode]
				PDCC.[EventDate],                                        			-- [QualifyingEventDate]
				Null,                                         					-- [Disabled]
				Null,                                         					-- [ElectiveDate]
				CAST(GETDATE() AS varchar),                                     -- [TransmitDate]
				-- P.[ElectionNoticeMailDate],                                     -- [ElectionNoticeMailDate]
				-- P.[SeveranceDate],                                         		-- [SeveranceDate]
				-- P.[Filler1],                                         			-- [Filler1]
				-- P.[Filler2],                                         			-- [Filler2]
				-- P.[PlanType1],                                                  -- [PlanType1]
				-- P.[PlanID1],                                                    -- [PlanID1]
				-- P.[CoverageLevel1],                                             -- [CoverageLevel1]
				-- P.[PreCOBRACoverageEndDate1],                                   -- [PreCOBRACoverageEndDate1]
				-- P.[EmployeeOnlyPremium1],                                       -- [EmployeeOnlyPremium1]
				-- P.[DependentCoveragePremium1],                                  -- [DependentCoveragePremium1]
				-- P.[TotalPremium1],                                              -- [TotalPremium1]
				-- P.[Filler31],                                                   -- [Filler31]
				-- P.[Filler41],                                                   -- [Filler41]
				-- P.[Filler51],                                                   -- [Filler51]
				-- P.[PlanType1V],                                                 -- [PlanType1V]
				-- P.[PlanID1V],                                                   -- [PlanID1V]
				-- P.[CoverageLevel1V],                                            -- [CoverageLevel1V]
				-- P.[PreCOBRACoverageEndDate1V],                                  -- [PreCOBRACoverageEndDate1V]
				-- P.[EmployeeOnlyPremium1V],                                      -- [EmployeeOnlyPremium1V]
				-- P.[DependentCoveragePremium1V],                                 -- [DependentCoveragePremium1V]
				-- P.[TotalPremium1V],                                             -- [TotalPremium1V]
				-- P.[Filler31V],                                                  -- [Filler31V]
				-- P.[Filler41V],                                                  -- [Filler41V]
				-- P.[Filler51V],                                                  -- [Filler51V]
				-- P.[PlanType1A],                                                 -- [PlanType1A]
				-- P.[PlanID1A],                                                   -- [PlanID1A]
				-- P.[CoverageLevel1A],                                            -- [CoverageLevel1A]
				-- P.[PreCOBRACoverageEndDate1A],                                  -- [PreCOBRACoverageEndDate1A]
				-- P.[EmployeeOnlyPremium1A],                                      -- [EmployeeOnlyPremium1A]
				-- P.[DependentCoveragePremium1A],                                 -- [DependentCoveragePremium1A]
				-- P.[TotalPremium1A],                                             -- [TotalPremium1A]
				-- P.[Filler31A],                                                  -- [Filler31A]
				-- P.[Filler41A],                                                  -- [Filler41A]
				-- P.[Filler51A],                                                  -- [Filler51A]
				-- P.[PlanType2],                                                  -- [PlanType2]
				-- P.[PlanID2],                                                    -- [PlanID2]
				-- P.[CoverageLevel2],                                             -- [CoverageLevel2]
				-- P.[PreCOBRACoverageEndDate2],                                   -- [PreCOBRACoverageEndDate2]
				-- P.[EmployeeOnlyPremium2],                                       -- [EmployeeOnlyPremium2]
				-- P.[DependentCoveragePremium2],                                  -- [DependentCoveragePremium2]
				-- P.[TotalPremium2],                                              -- [TotalPremium2]
				-- P.[Filler32],                                                   -- [Filler32]
				-- P.[Filler42],                                                   -- [Filler42]
				-- P.[Filler52],                                                   -- [Filler52]
				-- P.[PlanType19],                                                 -- [PlanType19]
				-- P.[PlanID19],                                                   -- [PlanID19]
				-- P.[CoverageLevel19],                                            -- [CoverageLevel19]
				-- P.[PreCOBRACoverageEndDate19],                                  -- [PreCOBRACoverageEndDate19]
				-- P.[EmployeeOnlyPremium19],                                      -- [EmployeeOnlyPremium19]
				-- P.[DependentCoveragePremium19],                                 -- [DependentCoveragePremium19]
				-- P.[TotalPremium19],                                             -- [TotalPremium19]
				-- P.[Filler319],                                                  -- [Filler319]
				-- P.[Filler419],                                               -- [Filler419]
				-- P.[Filler519],                                                  -- [Filler519]
				-- P.[PlanType20],                                                 -- [PlanType20]
				-- P.[PlanID20],                                                   -- [PlanID20]
				-- P.[CoverageLevel20],                                            -- [CoverageLevel20]
				-- P.[PreCOBRACoverageEndDate20],                                  -- [PreCOBRACoverageEndDate20]
				-- P.[EmployeeOnlyPremium20],                                      -- [EmployeeOnlyPremium20]
				-- P.[DependentCoveragePremium20],                                 -- [DependentCoveragePremium20]
				-- P.[TotalPremium20],                                             -- [TotalPremium20]
				-- P.[Filler320],                                                  -- [Filler320]
				-- P.[Filler420],                                                  -- [Filler420]
				-- P.[Filler520],                                                  -- [Filler520]
				Null,                                         					-- [ErrorFlag]
				'DEATH'																-- [ActionFlag]
		FROM 	Persons50 P
				INNER JOIN Dependents50 					AS D 	ON  D.[PersonsID] 				= P.[PersonsID]
																	AND	D.[mapJobsID] 				= @intJobsID
				INNER JOIN PersonDependentCobraCoverage45 	AS PDCC	ON 	PDCC.[PersonsID] 			= P.[PersonsID]
																	AND	PDCC.[mapJobsID] 			= @intJobsID
				INNER JOIN PersonCoverage50 				AS PC	ON 	PC.[PersonsID] 				= P.[PersonsID]
																	AND	PC.[PersonsID] 				= PDCC.[PersonsID]
																	AND PC.[ProductsID] 			= PDCC.[ProductsID]
				INNER JOIN camEmployersLocation 			AS EL 	ON 	EL.[EmployersLocationID] 	= P.[EmployersLocationID]
				INNER JOIN camProducts 						AS CP 	ON 	CP.[ProductsID] 			= PDCC.[ProductsID]
				INNER JOIN camOptions 						AS CO	ON 	CO.[ProductsID] 			= PDCC.[ProductsID]
																	AND CO.[OptionsID] 				= PDCC.[OptionsID]
				INNER JOIN camClasses						AS CL	ON	CL.[EmployersID]			= P.[EmployersID]
																	AND	CL.[eeClassID]				= P.[eeClassID]
				INNER JOIN DependentCoverage50 				AS DC 	ON 	DC.[DependentsID] 			= D.[DependentsID]
																	AND DC.[PersonsCoverageID] 		= PC.[PersonsCoverageID]
																	AND DC.[mapJobsID] 				= @intJobsID
																	AND	DC.[EventDate] 				= PDCC.[EventDate]
				INNER JOIN cameeDependentRelation 			AS DR	ON 	DR.[eeDependentRelationID] 	= D.[eeDependentRelationID]
		WHERE	P.[mapJobsID] = @intJobsID
		AND		ISNULL(DC.[CoverageBeginDate], '') != ISNULL(PDCC.[CoverageEndDate], '')
		AND		CP.[EmployerKey] IN ('1', '2', '19', '55')							-- 1 	== Medical UHC
																					-- 2 	== Dental
																					-- 19 	== Medical FSA
																					-- 55 	== Medical FSA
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
		AND		DATEDIFF(d, PDCC.[EventDate], GETDATE()) <= 180
	)
		
IF @@ERROR != 0
	BEGIN
		SET 	@intError = 2
		GOTO 	ERRORHANDLER
	END


/************************************************************
		Insert new PERSON Data
		Divorce, Legal Separation, Dependent No Longer Eligible,
		Class Change, & Death
************************************************************/
INSERT	INTO DataOutICWC06CobraSubscriber(
		[mapEmployersID],
		[mapJobsID],
		[mapFileLoadLogID],
		-- [RecordID],
		[PersonsID],
		[PersonsMapperID],
		[DependentsMapperID],
		[MapperID],
		-- [TableRecordID1],
		[TableRecordType],
		-- [TableRecordID2],
		-- [TableRecordID19],
		-- [TableRecordID20],
		[CompanyIdentifier],
		[RecordNumber],
		[RecordType],
		[EmployeeID],
		[EmployeeSSN],
		[DependentSSN],
		[Relationship],
		[LastName],
		[FirstName],
		[MiddleInitial],
		[Sex],
		[StreetAddress1],
		[StreetAddress2],
		[City],
		[State],
		[Zip],
		[Phone],
		[EmailAddress],
		[DateOfBirth],
		[WaitingPeriodStartDate],
		[MedicalCoverageStartDate],
		[CompanyDivision],
		[PaidThroughDate],
		[QualifyingEventCode],
		[QualifyingEventDate],
		[Disabled],
		[ElectiveDate],
		[TransmitDate],
		-- [ElectionNoticeMailDate],
		-- [SeveranceDate],
		-- [Filler1],
		-- [Filler2],
		-- [PlanType1],
		-- [PlanID1],
		-- [CoverageLevel1],
		-- [PreCOBRACoverageEndDate1],
		-- [EmployeeOnlyPremium1],
		-- [DependentCoveragePremium1],
		-- [TotalPremium1],
		-- [Filler31],
		-- [Filler41],
		-- [Filler51],
		-- [PlanType1V],
		-- [PlanID1V],
		-- [CoverageLevel1V],
		-- [PreCOBRACoverageEndDate1V],
		-- [EmployeeOnlyPremium1V],
		-- [DependentCoveragePremium1V],
		-- [TotalPremium1V],
		-- [Filler31V],
		-- [Filler41V],
		-- [Filler51V],
		-- [PlanType1A],
		-- [PlanID1A],
		-- [CoverageLevel1A],
		-- [PreCOBRACoverageEndDate1A],
		-- [EmployeeOnlyPremium1A],
		-- [DependentCoveragePremium1A],
		-- [TotalPremium1A],
		-- [Filler31A],
		-- [Filler41A],
		-- [Filler51A],
		-- [PlanType2],
		-- [PlanID2],
		-- [CoverageLevel2],
		-- [PreCOBRACoverageEndDate2],
		-- [EmployeeOnlyPremium2],
		-- [DependentCoveragePremium2],
		-- [TotalPremium2],
		-- [Filler32],
		-- [Filler42],
		-- [Filler52],
		-- [PlanType19],
		-- [PlanID19],
		-- [CoverageLevel19],
		-- [PreCOBRACoverageEndDate19],
		-- [EmployeeOnlyPremium19],
		-- [DependentCoveragePremium19],
		-- [TotalPremium19],
		-- [Filler319],
		-- [Filler419],
		-- [Filler519],
		-- [PlanType20],
		-- [PlanID20],
		-- [CoverageLevel20],
		-- [PreCOBRACoverageEndDate20],
		-- [EmployeeOnlyPremium20],
		-- [DependentCoveragePremium20],
		-- [TotalPremium20],
		-- [Filler320],
		-- [Filler420],
		-- [Filler520],
		[ErrorFlag],
		[ActionFlag]
		)
		(
		SELECT	DISTINCT
				P.[mapEmployersID],                                             -- [mapEmployersID]
				P.[mapJobsID],                                                  -- [mapJobsID]
				P.[mapFileLoadLogID],                                           -- [mapFileLoadLogID]
				--[RecordID],                                                   -- [RecordID]
				P.[PersonsID],                                                  -- [PersonsID]
				P.[MapperID],                                             		-- [PersonsMapperID]
				Null,                                         					-- [DependentsMapperID]
				P.[MapperID],                                                   -- [MapperID]
				-- PDCC.[TableRecordID],											-- [TableRecordID1],
				'E',															-- [TableRecordType],
				-- PDCC.[TableRecordID],											-- [TableRecordID2],
				-- PDCC.[TableRecordID],											-- [TableRecordID19],
				-- PDCC.[TableRecordID],											-- [TableRecordID20],
				'ICW Group',                                          			-- [CompanyIdentifier]
				Null,                                         					-- [RecordNumber]
				'E',                                                 			-- [RecordType]
				Null,                                         					-- [EmployeeID]
				P.[SSN],                                                		-- [EmployeeSSN]
				Null,                                         					-- [DependentSSN]
				'0',                                               				-- [Relationship]
				P.[LastName],                                                   -- [LastName]
				P.[FirstName],                                                  -- [FirstName]
				P.[MiddleName],                                              	-- [MiddleInitial]
				CAST(P.[eeGenderID] AS varchar),                                -- [Sex]
				P.[Address],                                             		-- [StreetAddress1]
				P.[Address2],                                             		-- [StreetAddress2]
				P.[City],                                                       -- [City]
				P.[State],                                                      -- [State]
				P.[Zip],                                                        -- [Zip]
				P.[HomePhone],                                                  -- [Phone]
				P.[Email],                                               		-- [EmailAddress]
				CAST(P.[DateOfBirth] AS varchar),                               -- [DateOfBirth]
				Null,                                  							-- [WaitingPeriodStartDate]
				Null,                                         					-- [MedicalCoverageStartDate]
				'01',                                            				-- [CompanyDivision]
				Null,                                         					-- [PaidThroughDate]
				CAST(PDCC.[eeEventsID] AS varchar),                                -- [QualifyingEventCode]
				PDCC.[EventDate],                                        			-- [QualifyingEventDate]
				Null,                                         					-- [Disabled]
				Null,                                         					-- [ElectiveDate]
				CAST(GETDATE() AS varchar),                                     -- [TransmitDate]
				-- P.[ElectionNoticeMailDate],                                     -- [ElectionNoticeMailDate]
				-- P.[SeveranceDate],                                         		-- [SeveranceDate]
				-- P.[Filler1],                                         			-- [Filler1]
				-- P.[Filler2],                                         			-- [Filler2]
				-- P.[PlanType1],                                                  -- [PlanType1]
				-- P.[PlanID1],                                                    -- [PlanID1]
				-- P.[CoverageLevel1],                                             -- [CoverageLevel1]
				-- P.[PreCOBRACoverageEndDate1],                                   -- [PreCOBRACoverageEndDate1]
				-- P.[EmployeeOnlyPremium1],                                       -- [EmployeeOnlyPremium1]
				-- P.[DependentCoveragePremium1],                                  -- [DependentCoveragePremium1]
				-- P.[TotalPremium1],                                              -- [TotalPremium1]
				-- P.[Filler31],                                                   -- [Filler31]
				-- P.[Filler41],                                                   -- [Filler41]
				-- P.[Filler51],                                                   -- [Filler51]
				-- P.[PlanType1V],                                                 -- [PlanType1V]
				-- P.[PlanID1V],                                                   -- [PlanID1V]
				-- P.[CoverageLevel1V],                                            -- [CoverageLevel1V]
				-- P.[PreCOBRACoverageEndDate1V],                                  -- [PreCOBRACoverageEndDate1V]
				-- P.[EmployeeOnlyPremium1V],                                      -- [EmployeeOnlyPremium1V]
				-- P.[DependentCoveragePremium1V],                                 -- [DependentCoveragePremium1V]
				-- P.[TotalPremium1V],                                             -- [TotalPremium1V]
				-- P.[Filler31V],                                                  -- [Filler31V]
				-- P.[Filler41V],                                                  -- [Filler41V]
				-- P.[Filler51V],                                                  -- [Filler51V]
				-- P.[PlanType1A],                                                 -- [PlanType1A]
				-- P.[PlanID1A],                                                   -- [PlanID1A]
				-- P.[CoverageLevel1A],                                            -- [CoverageLevel1A]
				-- P.[PreCOBRACoverageEndDate1A],                                  -- [PreCOBRACoverageEndDate1A]
				-- P.[EmployeeOnlyPremium1A],                                      -- [EmployeeOnlyPremium1A]
				-- P.[DependentCoveragePremium1A],                 -- [DependentCoveragePremium1A]
				-- P.[TotalPremium1A],                                             -- [TotalPremium1A]
				-- P.[Filler31A],                                                  -- [Filler31A]
				-- P.[Filler41A],                                                  -- [Filler41A]
				-- P.[Filler51A],                                                  -- [Filler51A]
				-- P.[PlanType2],                                                  -- [PlanType2]
				-- P.[PlanID2],                                                    -- [PlanID2]
				-- P.[CoverageLevel2],                                             -- [CoverageLevel2]
				-- P.[PreCOBRACoverageEndDate2],                                   -- [PreCOBRACoverageEndDate2]
				-- P.[EmployeeOnlyPremium2],                                       -- [EmployeeOnlyPremium2]
				-- P.[DependentCoveragePremium2],                                  -- [DependentCoveragePremium2]
				-- P.[TotalPremium2],                                              -- [TotalPremium2]
				-- P.[Filler32],                                                   -- [Filler32]
				-- P.[Filler42],                                                   -- [Filler42]
				-- P.[Filler52],                                                   -- [Filler52]
				-- P.[PlanType19],                                                 -- [PlanType19]
				-- P.[PlanID19],                                                   -- [PlanID19]
				-- P.[CoverageLevel19],                                            -- [CoverageLevel19]
				-- P.[PreCOBRACoverageEndDate19],                                  -- [PreCOBRACoverageEndDate19]
				-- P.[EmployeeOnlyPremium19],                                      -- [EmployeeOnlyPremium19]
				-- P.[DependentCoveragePremium19],                                 -- [DependentCoveragePremium19]
				-- P.[TotalPremium19],                                             -- [TotalPremium19]
				-- P.[Filler319],                                                  -- [Filler319]
				-- P.[Filler419],                                                  -- [Filler419]
				-- P.[Filler519],                                                  -- [Filler519]
				-- P.[PlanType20],                                                 -- [PlanType20]
				-- P.[PlanID20],                                                   -- [PlanID20]
				-- P.[CoverageLevel20],                                            -- [CoverageLevel20]
				-- P.[PreCOBRACoverageEndDate20],                                  -- [PreCOBRACoverageEndDate20]
				-- P.[EmployeeOnlyPremium20],                                      -- [EmployeeOnlyPremium20]
				-- P.[DependentCoveragePremium20],                                 -- [DependentCoveragePremium20]
				-- P.[TotalPremium20],                                             -- [TotalPremium20]
				-- P.[Filler320],                                                  -- [Filler320]
				-- P.[Filler420],                                                  -- [Filler420]
				-- P.[Filler520],                                                  -- [Filler520]
				Null,                                         					-- [ErrorFlag]
				'COE1'																-- [ActionFlag]
		FROM 	Persons50 P
				INNER JOIN PersonDependentCobraCoverage45 	AS PDCC	ON 	PDCC.[PersonsID] 			= P.[PersonsID]
																	AND	PDCC.[mapJobsID] 			= P.[mapJobsID]
				INNER JOIN PersonCoverage50 				AS PC	ON 	PC.[PersonsID] 				= P.[PersonsID]
																	AND	PC.[PersonsID] 				= PDCC.[PersonsID]
																	AND PC.[ProductsID] 			= PDCC.[ProductsID]
				INNER JOIN camEmployersLocation 			AS EL 	ON 	EL.[EmployersLocationID] 	= P.[EmployersLocationID]
				INNER JOIN camProducts 						AS CP 	ON 	CP.[ProductsID] 			= PDCC.[ProductsID]
				INNER JOIN camOptions 						AS CO	ON 	CO.[ProductsID] 			= PDCC.[ProductsID]
																	AND CO.[OptionsID] 				= PDCC.[OptionsID]
				INNER JOIN camClasses						AS CL	ON	CL.[EmployersID]			= P.[EmployersID]
																	AND	CL.[eeClassID]				= P.[eeClassID]
		WHERE	P.[mapJobsID] = @intJobsID
		AND		ISNULL(PC.[CoverageBeginDate], '') != ISNULL(PDCC.[CoverageEndDate], '')
		AND		CP.[EmployerKey] IN ('1', '2', '19', '55')							-- 1 	== Medical UHC
																					-- 2 	== Dental
																					-- 19 	== Medical FSA
																					-- 55 	== EAP
		AND		CO.[OptOutFlag] = 0
		AND 	EL.[LocationFlag] = 0											-- Excluding Test Locations
		AND		PDCC.[eeEventsID] IN (11, 12, 16, 22, 37, 67)						-- 37	== Status To Death
		AND		P.[MapperID] NOT IN
				(
					SELECT	[MapperID]
					FROM	DataOutICWC06CobraSubscriber
					WHERE	[mapJobsID] = @intJobsID
				)
		AND		DATEDIFF(d, PDCC.[EventDate], GETDATE()) <= 180
	)
		
IF @@ERROR != 0
	BEGIN
		SET 	@intError = 2
		GOTO 	ERRORHANDLER
	END


/************************************************************
		Insert new DEPENDENT Data for termed
************************************************************/
INSERT	INTO DataOutICWC06CobraSubscriber(
		[mapEmployersID],
		[mapJobsID],
		[mapFileLoadLogID],
		-- [RecordID],
		[PersonsID],
		[PersonsMapperID],
		[DependentsMapperID],
		[MapperID],
		-- [TableRecordID1],
		[TableRecordType],
		[CompanyIdentifier],
		[RecordNumber],
		[RecordType],
		[EmployeeID],
		[EmployeeSSN],
		[DependentSSN],
		[Relationship],
		[LastName],
		[FirstName],
		[MiddleInitial],
		[Sex],
		[StreetAddress1],
		[StreetAddress2],
		[City],
		[State],
		[Zip],
		[Phone],
		[EmailAddress],
		[DateOfBirth],
		[WaitingPeriodStartDate],
		[MedicalCoverageStartDate],
		[CompanyDivision],
		[PaidThroughDate],
		[QualifyingEventCode],
		[QualifyingEventDate],
		[Disabled],
		[ElectiveDate],
		[TransmitDate],
		-- [ElectionNoticeMailDate],
		-- [SeveranceDate],
		-- [Filler1],
		-- [Filler2],
		-- [PlanType1],
		-- [PlanID1],
		-- [CoverageLevel1],
		-- [PreCOBRACoverageEndDate1],
		-- [EmployeeOnlyPremium1],
		-- [DependentCoveragePremium1],
		-- [TotalPremium1],
		-- [Filler31],
		-- [Filler41],
		-- [Filler51],
		-- [PlanType1V],
		-- [PlanID1V],
		-- [CoverageLevel1V],
		-- [PreCOBRACoverageEndDate1V],
		-- [EmployeeOnlyPremium1V],
		-- [DependentCoveragePremium1V],
		-- [TotalPremium1V],
		-- [Filler31V],
		-- [Filler41V],
		-- [Filler51V],
		-- [PlanType1A],
		-- [PlanID1A],
		-- [CoverageLevel1A],
		-- [PreCOBRACoverageEndDate1A],
		-- [EmployeeOnlyPremium1A],
		-- [DependentCoveragePremium1A],
		-- [TotalPremium1A],
		-- [Filler31A],
		-- [Filler41A],
		-- [Filler51A],
		-- [PlanType2],
		-- [PlanID2],
		-- [CoverageLevel2],
		-- [PreCOBRACoverageEndDate2],
		-- [EmployeeOnlyPremium2],
		-- [DependentCoveragePremium2],
		-- [TotalPremium2],
		-- [Filler32],
		-- [Filler42],
		-- [Filler52],
		-- [PlanType19],
		-- [PlanID19],
		-- [CoverageLevel19],
		-- [PreCOBRACoverageEndDate19],
		-- [EmployeeOnlyPremium19],
		-- [DependentCoveragePremium19],
		-- [TotalPremium19],
		-- [Filler319],
		-- [Filler419],
		-- [Filler519],
		-- [PlanType20],
		-- [PlanID20],
		-- [CoverageLevel20],
		-- [PreCOBRACoverageEndDate20],
		-- [EmployeeOnlyPremium20],
		-- [DependentCoveragePremium20],
		-- [TotalPremium20],
		-- [Filler320],
		-- [Filler420],
		-- [Filler520],
		[ErrorFlag],
		[ActionFlag]
		)
		(
		SELECT	DISTINCT
				P.[mapEmployersID],                                             -- [mapEmployersID]
				P.[mapJobsID],                                                  -- [mapJobsID]
				P.[mapFileLoadLogID],                                           -- [mapFileLoadLogID]
				--[RecordID],                                                   -- [RecordID]
				P.[PersonsID],                                                  -- [PersonsID]
				P.[MapperID],                                             		-- [PersonsMapperID]
				D.[MapperID],                              		-- [DependentsMapperID]
				D.[MapperID],                                                   -- [MapperID]
				-- PDCC.[TableRecordID],											-- [TableRecordID1],
				'D',															-- [TableRecordType],
				-- PDCC.[TableRecordID],											-- [TableRecordID2],
				-- PDCC.[TableRecordID],											-- [TableRecordID19],
				-- PDCC.[TableRecordID],											-- [TableRecordID20],
				'ICW Group',                                          			-- [CompanyIdentifier]
				Null,                                         					-- [RecordNumber]
				'E',                                                 			-- [RecordType]
				Null,                                         					-- [EmployeeID]
				P.[SSN],                                                		-- [EmployeeSSN]
				D.[SSN],                                                		-- [DependentSSN]
				[Relationship] =
					CASE
						WHEN D.[eeDependentRelationID] = 2 THEN '1'
						WHEN D.[eeDependentRelationID] IN (1, 24, 27, 39, 40, 41) THEN '2'
						WHEN D.[eeDependentRelationID] = 8 THEN '5'
						ELSE '6'
					END,                                      					-- [Relationship]
				D.[LastName],                                                   -- [LastName]
				D.[FirstName],                                                  -- [FirstName]
				D.[MiddleName],                                              	-- [MiddleInitial]
				CAST(D.[eeGenderID] AS varchar),                                -- [Sex]
				D.[Address],                                             		-- [StreetAddress1]
				D.[Address2],                                             		-- [StreetAddress2]
				D.[City],                                                       -- [City]
				D.[State],                                                      -- [State]
				D.[Zip],                                                        -- [Zip]
				-- D.[HomePhone],                                                  -- [Phone]
				NULL,                                                  			-- [Phone]
				-- D.[Email],                                               		-- [EmailAddress]
				NULL,                                               			-- [EmailAddress]
				CAST(D.[DateOfBirth] AS varchar),                               -- [DateOfBirth]
				Null,                                  							-- [WaitingPeriodStartDate]
				Null,                                         					-- [MedicalCoverageStartDate]
				'01',                                            				-- [CompanyDivision]
				Null,                                         					-- [PaidThroughDate]
				CAST(PDCC.[eeEventsID] AS varchar),                                -- [QualifyingEventCode]
				PDCC.[EventDate],                                        			-- [QualifyingEventDate]
				Null,                                         					-- [Disabled]
				Null,                                         					-- [ElectiveDate]
				CAST(GETDATE() AS varchar),                                     -- [TransmitDate]
				-- P.[ElectionNoticeMailDate],                                     -- [ElectionNoticeMailDate]
				-- P.[SeveranceDate],                                         		-- [SeveranceDate]
				-- P.[Filler1],                                         			-- [Filler1]
				-- P.[Filler2],                                         			-- [Filler2]
				-- P.[PlanType1],                                                  -- [PlanType1]
				-- P.[PlanID1],                                                    -- [PlanID1]
				-- P.[CoverageLevel1],                                             -- [CoverageLevel1]
				-- P.[PreCOBRACoverageEndDate1],                                   -- [PreCOBRACoverageEndDate1]
				-- P.[EmployeeOnlyPremium1],                                       -- [EmployeeOnlyPremium1]
				-- P.[DependentCoveragePremium1],                                  -- [DependentCoveragePremium1]
				-- P.[TotalPremium1],                                              -- [TotalPremium1]
				-- P.[Filler31],                                                   -- [Filler31]
				-- P.[Filler41],                                                   -- [Filler41]
				-- P.[Filler51],                                                   -- [Filler51]
				-- P.[PlanType1V],                                                 -- [PlanType1V]
				-- P.[PlanID1V],                                                   -- [PlanID1V]
				-- P.[CoverageLevel1V],                                            -- [CoverageLevel1V]
				-- P.[PreCOBRACoverageEndDate1V],                                  -- [PreCOBRACoverageEndDate1V]
				-- P.[EmployeeOnlyPremium1V],                                      -- [EmployeeOnlyPremium1V]
				-- P.[DependentCoveragePremium1V],                                 -- [DependentCoveragePremium1V]
				-- P.[TotalPremium1V],                                             -- [TotalPremium1V]
				-- P.[Filler31V],                                                  -- [Filler31V]
				-- P.[Filler41V],                                                  -- [Filler41V]
				-- P.[Filler51V],                                                  -- [Filler51V]
				-- P.[PlanType1A],                                                 -- [PlanType1A]
				-- P.[PlanID1A],                                                   -- [PlanID1A]
				-- P.[CoverageLevel1A],                                            -- [CoverageLevel1A]
				-- P.[PreCOBRACoverageEndDate1A],                                  -- [PreCOBRACoverageEndDate1A]
				-- P.[EmployeeOnlyPremium1A],                                      -- [EmployeeOnlyPremium1A]
				-- P.[DependentCoveragePremium1A],                                 -- [DependentCoveragePremium1A]
				-- P.[TotalPremium1A],                                             -- [TotalPremium1A]
				-- P.[Filler31A],                                                  -- [Filler31A]
				-- P.[Filler41A],                                                  -- [Filler41A]
				-- P.[Filler51A],                                                  -- [Filler51A]
				-- P.[PlanType2],                                                  -- [PlanType2]
				-- P.[PlanID2],                                                    -- [PlanID2]
				-- P.[CoverageLevel2],                                             -- [CoverageLevel2]
				-- P.[PreCOBRACoverageEndDate2],                                   -- [PreCOBRACoverageEndDate2]
				-- P.[EmployeeOnlyPremium2],                                       -- [EmployeeOnlyPremium2]
				-- P.[DependentCoveragePremium2],                                  -- [DependentCoveragePremium2]
				-- P.[TotalPremium2],                                              -- [TotalPremium2]
				-- P.[Filler32],                                                   -- [Filler32]
				-- P.[Filler42],                                                   -- [Filler42]
				-- P.[Filler52],                                                   -- [Filler52]
				-- P.[PlanType19],                                                 -- [PlanType19]
				-- P.[PlanID19],                                                   -- [PlanID19]
				-- P.[CoverageLevel19],                                            -- [CoverageLevel19]
				-- P.[PreCOBRACoverageEndDate19],                                  -- [PreCOBRACoverageEndDate19]
				-- P.[EmployeeOnlyPremium19],                                      -- [EmployeeOnlyPremium19]
				-- P.[DependentCoveragePremium19],                                 -- [DependentCoveragePremium19]
				-- P.[TotalPremium19],                                             -- [TotalPremium19]
				-- P.[Filler319],                                                  -- [Filler319]
				-- P.[Filler419],                                                  -- [Filler419]
				-- P.[Filler519],                -- [Filler519]
				-- P.[PlanType20],                                                 -- [PlanType20]
				-- P.[PlanID20],                                                   -- [PlanID20]
				-- P.[CoverageLevel20],                                            -- [CoverageLevel20]
				-- P.[PreCOBRACoverageEndDate20],                                  -- [PreCOBRACoverageEndDate20]
				-- P.[EmployeeOnlyPremium20],                                      -- [EmployeeOnlyPremium20]
				-- P.[DependentCoveragePremium20],                                 -- [DependentCoveragePremium20]
				-- P.[TotalPremium20],                                             -- [TotalPremium20]
				-- P.[Filler320],                                                  -- [Filler320]
				-- P.[Filler420],                                                  -- [Filler420]
				-- P.[Filler520],                                                  -- [Filler520]
				Null,                                         					-- [ErrorFlag]
				'TERM'																-- [ActionFlag]
		FROM 	Persons50 P
				INNER JOIN Dependents50 					AS D 	ON  D.[PersonsID] 				= P.[PersonsID]
																	AND	D.[mapJobsID] 				= @intJobsID
				INNER JOIN PersonDependentCobraCoverage45 	AS PDCC	ON 	PDCC.[PersonsID] 			= P.[PersonsID]
																	AND	PDCC.[mapJobsID] 			= @intJobsID
				INNER JOIN PersonCoverage50 				AS PC	ON 	PC.[PersonsID] 				= P.[PersonsID]
																	AND	PC.[PersonsID] 				= PDCC.[PersonsID]
																	AND PC.[ProductsID] 			= PDCC.[ProductsID]
				INNER JOIN camEmployersLocation 			AS EL 	ON 	EL.[EmployersLocationID] 	= P.[EmployersLocationID]
				INNER JOIN camProducts 						AS CP 	ON 	CP.[ProductsID] 			= PDCC.[ProductsID]
				INNER JOIN camOptions 						AS CO	ON 	CO.[ProductsID] 			= PDCC.[ProductsID]
																	AND CO.[OptionsID] 				= PDCC.[OptionsID]
				INNER JOIN DependentCoverage50 				AS DC 	ON 	DC.[DependentsID] 			= D.[DependentsID]
																	AND DC.[PersonsCoverageID] 		= PC.[PersonsCoverageID]
																	AND DC.[mapJobsID] 				= @intJobsID
																	AND	DC.[EventDate] 				= PDCC.[EventDate]
				INNER JOIN cameeDependentRelation 			AS DR	ON 	DR.[eeDependentRelationID] 	= D.[eeDependentRelationID]
		WHERE	P.[mapJobsID] = @intJobsID
		AND 	P.[TerminationDate] IS NOT NULL
		AND		ISNULL(DC.[CoverageBeginDate], '') != ISNULL(PDCC.[CoverageEndDate], '')
		AND		CP.[EmployerKey] IN ('1', '2', '19', '55')						-- 1 	== Medical/Vision
																				-- 2 	== Dental
																				-- 19 	== Medical FSA
																				-- 55 	== EAP
		AND		CO.[OptOutFlag] = 0
		AND 	EL.[LocationFlag] = 0											-- Excluding Test Locations
		AND		D.[MapperID] NOT IN
				(
					SELECT	[DependentsMapperID]
					FROM	DataOutICWC06CobraSubscriber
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
		AND		DATEDIFF(d, PDCC.[EventDate], GETDATE()) <= 180
		)
		
IF @@ERROR != 0
	BEGIN
		SET 	@intError = 4
		GOTO 	ERRORHANDLER
	END


/************************************************************
		Update Medical information for Employee
************************************************************/
UPDATE	DO
SET		[MedicalCoverageStartDate] = PC.[CoverageChangeDate],
		[WaitingPeriodStartDate] = CAST(P.[HireDate] AS varchar),
		[TableRecordID1] = PDCC.[TableRecordID],
		[PlanType1] = 'H',
		[PlanID1] = OPT.[EmployerKey],
		[CoverageLevel1] = PDCC.[eeCoverageLevelsID],
		[PreCOBRACoverageEndDate1] = PDCC.[CoverageEndDate],
--TD #1607
--		[PlanType1V] = 'V',
--		[PlanID1V] = OPT.[EmployerKey],
--		[CoverageLevel1V] = PDCC.[eeCoverageLevelsID],
--		[PreCOBRACoverageEndDate1V] = PDCC.[CoverageEndDate],
--TD #1607
		[TotalPremium1] = PC.[MonthlyPremium]
FROM 	DataOutICWC06CobraSubscriber AS DO
		INNER JOIN Persons50						AS P	ON 	P.[PersonsID]	=	DO.[PersonsID]
		INNER JOIN PersonDependentCobraCoverage45 	AS PDCC ON 	PDCC.PersonsID 	= 	DO.PersonsID
		INNER JOIN PersonCoverage50 				AS PC	ON 	PC.PersonsID 	= 	DO.PersonsID
															AND	PC.ProductsID 	= 	PDCC.ProductsID
		INNER JOIN camProducts 						AS PROD	ON 	PROD.ProductsID = 	PDCC.ProductsID
		INNER JOIN camOptions 						AS OPT	ON 	OPT.ProductsID 	= 	PDCC.ProductsID
															AND OPT.OptionsID 	= 	PDCC.OptionsID
WHERE 	DO.mapJobsID = @intJobsID
AND		PDCC.DependentsID IS NULL
AND		(CAST(PROD.EmployerKey AS int) = 1)								-- 1	==	Medical/Vision
AND		(OPT.EmployerKey in ('44', '45', '46', '47', '48', '49' ,'50', '51', '52', '53', '54', '55', '56', '57', '58', '59', '60', '61','62', '63', '64', '65', '66', '67', '68', '69', '70', '71', '73', '74')) --	Medical/Vision
AND		DO.[TableRecordType] = 'E'
AND		OPT.[OptOutFlag] = 0
		
IF @@ERROR != 0
	BEGIN
		SET 	@intError = 5
		GOTO 	ERRORHANDLER
	END

/************************************************************
		Update Vision information for Employee
************************************************************/
UPDATE	DO
SET		[MedicalCoverageStartDate] = PC.[CoverageChangeDate],
		[WaitingPeriodStartDate] = CAST(P.[HireDate] AS varchar),
		[TableRecordID1] = PDCC.[TableRecordID],
--TD #1607
--		[PlanType1] = 'H',
--		[PlanID1] = OPT.[EmployerKey],
--		[CoverageLevel1] = PDCC.[eeCoverageLevelsID],
--		[PreCOBRACoverageEndDate1] = PDCC.[CoverageEndDate],
--TD #1607
		[PlanType1V] = 'V',
		[PlanID1V] = OPT.[EmployerKey],
		[CoverageLevel1V] = PDCC.[eeCoverageLevelsID],
		[PreCOBRACoverageEndDate1V] = PDCC.[CoverageEndDate]
--		[TotalPremium1] = PC.[MonthlyPremium]
FROM 	DataOutICWC06CobraSubscriber AS DO
		INNER JOIN Persons50						AS P	ON 	P.[PersonsID]	=	DO.[PersonsID]
		INNER JOIN PersonDependentCobraCoverage45 	AS PDCC ON 	PDCC.PersonsID 	= 	DO.PersonsID
		INNER JOIN PersonCoverage50 				AS PC	ON 	PC.PersonsID 	= 	DO.PersonsID
															AND	PC.ProductsID 	= 	PDCC.ProductsID
		INNER JOIN camProducts 						AS PROD	ON 	PROD.ProductsID = 	PDCC.ProductsID
		INNER JOIN camOptions 						AS OPT	ON 	OPT.ProductsID 	= 	PDCC.ProductsID
															AND OPT.OptionsID 	= 	PDCC.OptionsID
WHERE 	DO.mapJobsID = @intJobsID
AND		PDCC.DependentsID IS NULL
AND		(CAST(PROD.EmployerKey AS int) = 1)								-- 1	==	Medical/Vision
AND		(OPT.EmployerKey in ('44', '45', '46', '47', '48', '49' ,'50', '51', '52', '53', '54', '55', '56', '57', '58', '59', '60', '61','62', '63', '64', '65', '66', '67', '68', '69', '70', '71', '73', '74')) --	Medical/Vision
AND		DO.[TableRecordType] = 'E'
AND		OPT.[OptOutFlag] = 0
		
IF @@ERROR != 0
	BEGIN
		SET 	@intError = 5
		GOTO 	ERRORHANDLER
	END

/************************************************************
-- Update Chiropractic (ASHP) information for Employee
************************************************************/
UPDATE	DO
SET		[PlanType1A] = 'A',
		[PlanID1A] = OPT.[EmployerKey],
		[CoverageLevel1A] = PDCC.[eeCoverageLevelsID],
		[PreCOBRACoverageEndDate1A] = PDCC.[CoverageEndDate]
FROM 	DataOutICWC06CobraSubscriber AS DO
		INNER JOIN PersonDependentCobraCoverage45 	AS PDCC ON 	PDCC.PersonsID 	= DO.PersonsID
		INNER JOIN PersonCoverage50 				AS PC	ON 	PC.PersonsID 	= DO.PersonsID
															AND	PC.ProductsID 	= PDCC.ProductsID
		INNER JOIN camProducts 						AS PROD	ON 	PROD.ProductsID = PDCC.ProductsID
		INNER JOIN camOptions 						AS OPT	ON 	OPT.ProductsID 	= PDCC.ProductsID
															AND OPT.OptionsID 	= PDCC.OptionsID
WHERE 	DO.mapJobsID = @intJobsID
AND		PDCC.DependentsID IS NULL
AND		(CAST(PROD.EmployerKey AS int) = 1)								-- 1	==	Medical/Vision/ASHP
AND		(CAST(OPT.EmployerKey AS int) in (6,8,12,20))					-- 2	==	Medical/Vision/ASHP
AND		DO.[TableRecordType] = 'E'
AND		OPT.[OptOutFlag] = 0
		
IF @@ERROR != 0
	BEGIN
		SET 	@intError = 14
		GOTO 	ERRORHANDLER
	END


/************************************************************
-- Update Dental information for Employee
************************************************************/
UPDATE	DO
SET		[TableRecordID2] = PDCC.[TableRecordID],
		[PlanType2] = 'D',
		[PlanID2] = OPT.[EmployerKey],
		[CoverageLevel2] = PDCC.[eeCoverageLevelsID],
		[PreCOBRACoverageEndDate2] = PDCC.[CoverageEndDate],
		[TotalPremium2] = PC.[MonthlyPremium]
FROM 	DataOutICWC06CobraSubscriber AS DO
		INNER JOIN PersonDependentCobraCoverage45 	AS PDCC ON 	PDCC.PersonsID 	= DO.PersonsID
		INNER JOIN PersonCoverage50 				AS PC	ON 	PC.PersonsID 	= DO.PersonsID
															AND	PC.ProductsID 	= PDCC.ProductsID
		INNER JOIN camProducts 						AS PROD	ON 	PROD.ProductsID = PDCC.ProductsID
		INNER JOIN camOptions 						AS OPT	ON 	OPT.ProductsID 	= PDCC.ProductsID
															AND OPT.OptionsID 	= PDCC.OptionsID
WHERE 	DO.mapJobsID = @intJobsID
AND		PDCC.DependentsID IS NULL
AND		(CAST(PROD.EmployerKey AS int) = 2)								-- 2	==	Dental
AND		OPT.EmployerKey in ('4', '5', '6', '7') -- Dental Options
AND		DO.[TableRecordType] = 'E'
AND		OPT.[OptOutFlag] = 0
		
IF @@ERROR != 0
	BEGIN
		SET 	@intError = 6
		GOTO 	ERRORHANDLER
	END


/************************************************************
-- Update Medical FSA information for Employee
************************************************************/
UPDATE	DO
SET		[TableRecordID19] = PDCC.[TableRecordID],
		[PlanType19] = 'U',
		[PlanID19] = OPT.[EmployerKey],
--		[CoverageLevel19] = PDCC.[eeCoverageLevelsID],
		[CoverageLevel19] = 'COM',
		[PreCOBRACoverageEndDate19] = PDCC.[CoverageEndDate],
		[EmployeeOnlyPremium19] = PC.[MonthlyCostPre] * 2,
		[TotalPremium19] = PC.[MonthlyCostPre] * 2
FROM 	DataOutICWC06CobraSubscriber AS DO
		INNER JOIN PersonDependentCobraCoverage45 	AS PDCC ON 	PDCC.PersonsID 	= DO.PersonsID
		INNER JOIN PersonCoverage50 				AS PC	ON 	PC.PersonsID 	= DO.PersonsID
															AND	PC.ProductsID 	= PDCC.ProductsID
		INNER JOIN camProducts 						AS PROD	ON 	PROD.ProductsID = PDCC.ProductsID
		INNER JOIN camOptions 						AS OPT	ON 	OPT.ProductsID 	= PDCC.ProductsID
															AND OPT.OptionsID 	= PDCC.OptionsID
WHERE 	DO.mapJobsID = @intJobsID
AND		PDCC.DependentsID IS NULL
AND		(CAST(PROD.EmployerKey AS int) = 19)								-- 19	==	Medical FSA
AND		DO.[TableRecordType] = 'E'
AND		OPT.[OptOutFlag] = 0
		
IF @@ERROR != 0
	BEGIN
		SET 	@intError = 7
		GOTO 	ERRORHANDLER
	END

/************************************************************
-- Update EAP information for Employee
************************************************************/
UPDATE	DO
SET		[TableRecordID55] = PDCC.[TableRecordID],
		[PlanType55] = 'M',
		[PlanID55] = 'MHNEAP',		--TD #1100, Changed from OPT.[EmployerKey]
--		[CoverageLevel19] = PDCC.[eeCoverageLevelsID],
		[PreCOBRACoverageEndDate55] = PDCC.[CoverageEndDate],
		[TotalPremium55] = PC.[MonthlyPremium]
FROM 	DataOutICWC06CobraSubscriber AS DO
		INNER JOIN PersonDependentCobraCoverage45 	AS PDCC ON 	PDCC.PersonsID 	= DO.PersonsID
		INNER JOIN PersonCoverage50 				AS PC	ON 	PC.PersonsID 	= DO.PersonsID
															AND	PC.ProductsID 	= PDCC.ProductsID
		INNER JOIN camProducts 						AS PROD	ON 	PROD.ProductsID = PDCC.ProductsID
		INNER JOIN camOptions 						AS OPT	ON 	OPT.ProductsID 	= PDCC.ProductsID
															AND OPT.OptionsID 	= PDCC.OptionsID
WHERE 	DO.mapJobsID = @intJobsID
AND		PDCC.DependentsID IS NULL
AND		(CAST(PROD.EmployerKey AS int) = 55)								-- 55	==	EAP
AND		DO.[TableRecordType] = 'E'
AND		OPT.[OptOutFlag] = 0
		
IF @@ERROR != 0
	BEGIN
		SET 	@intError = 8
		GOTO 	ERRORHANDLER
	END


/************************************************************
-- Update Dependent FSA information for Employee
************************************************************/
/*
UPDATE	DO
SET		[TableRecordID20] = PDCC.[TableRecordID],
		[PlanType20] = 'U',
		[PlanID20] = OPT.[EmployerKey],
		[CoverageLevel20] = PDCC.[eeCoverageLevelsID],
		[PreCOBRACoverageEndDate20] = PDCC.[CoverageEndDate],
		[TotalPremium20] = PC.[MonthlyPremium]*2
FROM 	DataOutICWC06CobraSubscriber AS DO
		INNER JOIN PersonDependentCobraCoverage45 	AS PDCC ON 	PDCC.PersonsID 	= DO.PersonsID
		INNER JOIN PersonCoverage50 				AS PC	ON 	PC.PersonsID 	= DO.PersonsID
															AND PC.PersonsID 	= PDCC.PersonsID
															AND	PC.ProductsID 	= PDCC.ProductsID
		INNER JOIN camProducts 						AS PROD	ON 	PROD.ProductsID = PDCC.ProductsID
		INNER JOIN camOptions 						AS OPT	ON 	OPT.ProductsID 	= PDCC.ProductsID
															AND OPT.OptionsID 	= PDCC.OptionsID
WHERE 	DO.mapJobsID = @intJobsID
AND		PDCC.DependentsID IS NULL
AND		(CAST(PROD.EmployerKey AS int) = 20)								-- 20	==	Dependent FSA
AND		DO.[TableRecordType] = 'E'
AND		OPT.[OptOutFlag] = 0
		
IF @@ERROR != 0
	BEGIN
		SET 	@intError = 8
		GOTO 	ERRORHANDLER
	END
*/


/************************************************************
-- Update Medical/Vision information for Dependent
************************************************************/
UPDATE	DO
SET		[MedicalCoverageStartDate] = PC.[CoverageChangeDate],
		[WaitingPeriodStartDate] = CAST(P.[HireDate] AS varchar),
		[TableRecordID1] = PDCC.[TableRecordID],
		[PlanType1] = 'H',
		[PlanID1] = OPT.[EmployerKey],
		[CoverageLevel1] = PDCC.[eeCoverageLevelsID],
		[PreCOBRACoverageEndDate1] = PDCC.[CoverageEndDate],
--TD #1607
--		[PlanType1V] = 'V',
--		[PlanID1V] = OPT.[EmployerKey],
--		[CoverageLevel1V] = PDCC.[eeCoverageLevelsID],
--		[PreCOBRACoverageEndDate1V] = PDCC.[CoverageEndDate],
--TD #1607
		[TotalPremium1] = PC.[MonthlyPremium]
FROM 	DataOutICWC06CobraSubscriber AS DO
-- TD #1100
		INNER JOIN Persons50 P 									ON 		P.[mapJobsID] 				= 		DO.[mapJobsID]
																AND 	P.[PersonsID] 				= 		DO.[PersonsID]
		INNER JOIN Dependents50 AS D						 	ON  	D.[PersonsID]				= 		P.[PersonsID]
																AND		D.[mapJobsID]				= 		DO.[mapJobsID]
																AND		D.[MapperID] 				= 		DO.[DependentsMapperID]
		INNER JOIN PersonDependentCobraCoverage45 	AS PDCC		ON 		PDCC.[PersonsID] 			= 		P.[PersonsID]
																AND		PDCC.[mapJobsID]			= 		DO.[mapJobsID]
																AND		PDCC.[DependentsID] 		= 		D.[DependentsID]
		INNER JOIN PersonCoverage50			AS PC				ON 		PC.[PersonsID]				=		P.[PersonsID]
																AND		PC.[PersonsID]				= 		PDCC.[PersonsID]
																AND 	PC.[ProductsID]				= 		PDCC.[ProductsID]
		INNER JOIN camProducts				AS PROD 			ON 		PROD.[ProductsID] 			= 		PDCC.[ProductsID]
		INNER JOIN camOptions				AS OPT				ON 		OPT.[ProductsID] 			= 		PDCC.[ProductsID]
																AND 	OPT.[OptionsID] 			= 		PDCC.[OptionsID]
		INNER JOIN DependentCoverage50 		AS DC			 	ON 		DC.[DependentsID] 			= 		D.[DependentsID]
																AND 	DC.[PersonsCoverageID] 		= 		PC.[PersonsCoverageID]
																AND 	DC.[mapJobsID] 				= 		DO.[mapJobsID]
WHERE 	DO.mapJobsID = @intJobsID
AND		(CAST(PROD.EmployerKey AS int) = 1)								-- 1	==	Medical/Vision
AND		(OPT.EmployerKey in ('44', '45', '46', '47', '48', '49' ,'50', '51', '52', '53', '54', '55', '56', '57', '58', '59', '60', '61','62', '63', '64', '65', '66', '67', '68', '69', '70', '71', '73', '74')) --	Medical/Vision
AND		DO.[TableRecordType] = 'D'
AND		OPT.[OptOutFlag] = 0
		
IF @@ERROR != 0
	BEGIN
		SET 	@intError = 9
		GOTO 	ERRORHANDLER
	END

/************************************************************
-- Update Vision information for Dependent
************************************************************/
UPDATE	DO
SET		[MedicalCoverageStartDate] = PC.[CoverageChangeDate],
		[WaitingPeriodStartDate] = CAST(P.[HireDate] AS varchar),
		[TableRecordID1] = PDCC.[TableRecordID],
--TD #1607
--		[PlanType1] = 'H',
--		[PlanID1] = OPT.[EmployerKey],
--		[CoverageLevel1] = PDCC.[eeCoverageLevelsID],
--		[PreCOBRACoverageEndDate1] = PDCC.[CoverageEndDate],
--TD #1607
		[PlanType1V] = 'V',
		[PlanID1V] = OPT.[EmployerKey],
		[CoverageLevel1V] = PDCC.[eeCoverageLevelsID],
		[PreCOBRACoverageEndDate1V] = PDCC.[CoverageEndDate]
--		[TotalPremium1] = PC.[MonthlyPremium]
FROM 	DataOutICWC06CobraSubscriber AS DO
-- TD #1100
		INNER JOIN Persons50 P 									ON 		P.[mapJobsID] 				= 		DO.[mapJobsID]
																AND 	P.[PersonsID] 				= 		DO.[PersonsID]
		INNER JOIN Dependents50 AS D						 	ON  	D.[PersonsID]				= 		P.[PersonsID]
																AND		D.[mapJobsID]				= 		DO.[mapJobsID]
																AND		D.[MapperID] 				= 		DO.[DependentsMapperID]
		INNER JOIN PersonDependentCobraCoverage45 	AS PDCC		ON 		PDCC.[PersonsID] 			= 		P.[PersonsID]
																AND		PDCC.[mapJobsID]			= 		DO.[mapJobsID]
																AND		PDCC.[DependentsID] 		= 		D.[DependentsID]
		INNER JOIN PersonCoverage50			AS PC				ON 		PC.[PersonsID]				=		P.[PersonsID]
																AND		PC.[PersonsID]				= 		PDCC.[PersonsID]
																AND 	PC.[ProductsID]				= 		PDCC.[ProductsID]
		INNER JOIN camProducts				AS PROD 			ON 		PROD.[ProductsID] 			= 		PDCC.[ProductsID]
		INNER JOIN camOptions				AS OPT				ON 		OPT.[ProductsID] 			= 		PDCC.[ProductsID]
																AND 	OPT.[OptionsID] 			= 		PDCC.[OptionsID]
		INNER JOIN DependentCoverage50 		AS DC			 	ON 		DC.[DependentsID] 			= 		D.[DependentsID]
																AND 	DC.[PersonsCoverageID] 		= 		PC.[PersonsCoverageID]
																AND 	DC.[mapJobsID] 				= 		DO.[mapJobsID]
WHERE 	DO.mapJobsID = @intJobsID
AND		(CAST(PROD.EmployerKey AS int) = 1)								-- 1	==	Medical/Vision
AND		(OPT.EmployerKey in ('44', '45', '46', '47', '48', '49' ,'50', '51', '52', '53', '54', '55', '56', '57', '58', '59', '60', '61','62', '63', '64', '65', '66', '67', '68', '69', '70', '71', '73', '74')) --	Medical/Vision
AND		DO.[TableRecordType] = 'D'
AND		OPT.[OptOutFlag] = 0
		
IF @@ERROR != 0
	BEGIN
		SET 	@intError = 9
		GOTO 	ERRORHANDLER
	END


UPDATE	DOD
SET		[MedicalCoverageStartDate] = DOE.[MedicalCoverageStartDate]
FROM 	DataOutICWC06CobraSubscriber AS DOE
		INNER JOIN DataOutICWC06CobraSubscriber AS DOD
			ON 	DOD.[PersonsMapperID] = DOE.[PersonsMapperID]
			AND	DOD.[TableRecordType] = 'D'
			AND	DOD.[MedicalCoverageStartDate] IS NULL
WHERE 	DOE.[mapJobsID] = @intJobsID
AND		DOE.[TableRecordType] = 'E'
AND		DOE.[MedicalCoverageStartDate] IS NOT NULL

IF @@ERROR != 0
	BEGIN
		SET 	@intError = 16
		GOTO 	ERRORHANDLER
	END


/************************************************************
-- Update Chiropractic information for Dependent
************************************************************/
UPDATE	DO
SET		[PlanType1A] = 'A',
		[PlanID1A] = OPT.[EmployerKey],
		[CoverageLevel1A] = PDCC.[eeCoverageLevelsID],
		[PreCOBRACoverageEndDate1A] = PDCC.[CoverageEndDate]
FROM 	DataOutICWC06CobraSubscriber AS DO
-- TD #1100
		INNER JOIN Persons50 P 									ON 		P.[mapJobsID] 				= 		DO.[mapJobsID]
																AND 	P.[PersonsID] 				= 		DO.[PersonsID]
		INNER JOIN Dependents50 AS D						 	ON  	D.[PersonsID]				= 		P.[PersonsID]
																AND		D.[mapJobsID]				= 		DO.[mapJobsID]
																AND		D.[MapperID] 				= 		DO.[DependentsMapperID]
		INNER JOIN PersonDependentCobraCoverage45 	AS PDCC		ON 		PDCC.[PersonsID] 			= 		P.[PersonsID]
																AND		PDCC.[mapJobsID]			= 		DO.[mapJobsID]
																AND		PDCC.[DependentsID] 		= 		D.[DependentsID]
		INNER JOIN PersonCoverage50			AS PC				ON 		PC.[PersonsID]				=		P.[PersonsID]
																AND		PC.[PersonsID]				= 		PDCC.[PersonsID]
																AND 	PC.[ProductsID]				= 		PDCC.[ProductsID]
		INNER JOIN camProducts				AS PROD 			ON 		PROD.[ProductsID] 			= 		PDCC.[ProductsID]
		INNER JOIN camOptions				AS OPT				ON 		OPT.[ProductsID] 			= 		PDCC.[ProductsID]
																AND 	OPT.[OptionsID] 			= 		PDCC.[OptionsID]
		INNER JOIN DependentCoverage50 		AS DC			 	ON 		DC.[DependentsID] 			= 		D.[DependentsID]
																AND 	DC.[PersonsCoverageID] 		= 		PC.[PersonsCoverageID]
																AND 	DC.[mapJobsID] 				= 		DO.[mapJobsID]
WHERE 	DO.mapJobsID = @intJobsID
AND		(CAST(PROD.EmployerKey AS int) = 1)								-- 1	==	Medical/Vision/ASHP
AND		(CAST(OPT.EmployerKey AS int) in (6,8,12,20))					-- 2	==	Medical/Vision/ASHP
AND		DO.[TableRecordType] = 'D'
AND		OPT.[OptOutFlag] = 0
		
IF @@ERROR != 0
	BEGIN
		SET 	@intError = 15
		GOTO 	ERRORHANDLER
	END


/************************************************************
-- Update Dental information for Dependent
************************************************************/
UPDATE	DO
SET		[TableRecordID2] = PDCC.[TableRecordID],
		[PlanType2] = 'D',
		[PlanID2] = OPT.[EmployerKey],
		[CoverageLevel2] = PDCC.[eeCoverageLevelsID],
		[PreCOBRACoverageEndDate2] = PDCC.[CoverageEndDate]
FROM 	DataOutICWC06CobraSubscriber AS DO
-- TD #1100
		INNER JOIN Persons50 P 									ON 		P.[mapJobsID] 				= 		DO.[mapJobsID]
																AND 	P.[PersonsID] 				= 		DO.[PersonsID]
		INNER JOIN Dependents50 AS D						 	ON  	D.[PersonsID]				= 		P.[PersonsID]
																AND		D.[mapJobsID]				= 		DO.[mapJobsID]
																AND		D.[MapperID] 				= 		DO.[DependentsMapperID]
		INNER JOIN PersonDependentCobraCoverage45 	AS PDCC		ON 		PDCC.[PersonsID] 			= 		P.[PersonsID]
																AND		PDCC.[mapJobsID]			= 		DO.[mapJobsID]
																AND		PDCC.[DependentsID] 		= 		D.[DependentsID]
		INNER JOIN PersonCoverage50			AS PC				ON 		PC.[PersonsID]				=		P.[PersonsID]
																AND		PC.[PersonsID]				= 		PDCC.[PersonsID]
																AND 	PC.[ProductsID]				= 		PDCC.[ProductsID]
		INNER JOIN camProducts				AS PROD 			ON 		PROD.[ProductsID] 			= 		PDCC.[ProductsID]
		INNER JOIN camOptions				AS OPT				ON 		OPT.[ProductsID] 			= 		PDCC.[ProductsID]
																AND 	OPT.[OptionsID] 			= 		PDCC.[OptionsID]
		INNER JOIN DependentCoverage50 		AS DC			 	ON 		DC.[DependentsID] 			= 		D.[DependentsID]
																AND 	DC.[PersonsCoverageID] 		= 		PC.[PersonsCoverageID]
																AND 	DC.[mapJobsID] 				= 		DO.[mapJobsID]
WHERE 	DO.mapJobsID = @intJobsID
AND		(CAST(PROD.EmployerKey AS int) = 2)								-- 2	==	Dental
AND		OPT.EmployerKey in ('4', '5', '6', '7') -- Dental Options
AND		DO.[TableRecordType] = 'D'
AND		OPT.[OptOutFlag] = 0
		
IF @@ERROR != 0
	BEGIN
		SET 	@intError = 10
		GOTO 	ERRORHANDLER
	END


/************************************************************
-- Update Medical FSA information for Dependent
************************************************************/
UPDATE	DO
SET		[TableRecordID19] = PDCC.[TableRecordID],
		[PlanType19] = 'U',
		[PlanID19] = OPT.[EmployerKey],
--		[CoverageLevel19] = PDCC.[eeCoverageLevelsID],
		[CoverageLevel19] = 'COM',
		[PreCOBRACoverageEndDate19] = PDCC.[CoverageEndDate]
FROM 	DataOutICWC06CobraSubscriber AS DO
-- TD #1100
		INNER JOIN Persons50 P 									ON 		P.[mapJobsID] 				= 		DO.[mapJobsID]
																AND 	P.[PersonsID] 				= 		DO.[PersonsID]
		INNER JOIN Dependents50 AS D						 	ON  	D.[PersonsID]				= 		P.[PersonsID]
																AND		D.[mapJobsID]				= 		DO.[mapJobsID]
																AND		D.[MapperID] 				= 		DO.[DependentsMapperID]																
		INNER JOIN PersonDependentCobraCoverage45 	AS PDCC		ON 		PDCC.[PersonsID] 			= 		P.[PersonsID]
																AND		PDCC.[mapJobsID]			= 		DO.[mapJobsID]
																AND		PDCC.[DependentsID] 		= 		D.[DependentsID]
		INNER JOIN PersonCoverage50			AS PC				ON 		PC.[PersonsID]				=		P.[PersonsID]
																AND		PC.[PersonsID]				= 		PDCC.[PersonsID]
																AND 	PC.[ProductsID]				= 		PDCC.[ProductsID]
		INNER JOIN camProducts				AS PROD 			ON 		PROD.[ProductsID] 			= 		PDCC.[ProductsID]
		INNER JOIN camOptions				AS OPT				ON 		OPT.[ProductsID] 			= 		PDCC.[ProductsID]
																AND 	OPT.[OptionsID] 			= 		PDCC.[OptionsID]
		INNER JOIN DependentCoverage50 		AS DC			 	ON 		DC.[DependentsID] 			= 		D.[DependentsID]
																AND 	DC.[PersonsCoverageID] 		= 		PC.[PersonsCoverageID]
																AND 	DC.[mapJobsID] 				= 		DO.[mapJobsID]
WHERE 	DO.mapJobsID = @intJobsID
AND		(CAST(PROD.EmployerKey AS int) = 19)								-- 19	==	Medical FSA
AND		DO.[TableRecordType] = 'D'
AND		OPT.[OptOutFlag] = 0
		
IF @@ERROR != 0
	BEGIN
		SET 	@intError = 11
		GOTO 	ERRORHANDLER
	END
	
/************************************************************
-- Update EAP information for Dependent
************************************************************/
UPDATE	DO
SET		[TableRecordID55] = PDCC.[TableRecordID],
		[PlanType55] = 'M',
		[PlanID55] = OPT.[EmployerKey],
--		[CoverageLevel19] = PDCC.[eeCoverageLevelsID],
		[PreCOBRACoverageEndDate55] = PDCC.[CoverageEndDate]
FROM 	DataOutICWC06CobraSubscriber AS DO
-- TD #1100
		INNER JOIN Persons50 P 									ON 		P.[mapJobsID] 				= 		DO.[mapJobsID]
																AND 	P.[PersonsID] 				= 		DO.[PersonsID]
		INNER JOIN Dependents50 AS D						 	ON  	D.[PersonsID]				= 		P.[PersonsID]
																AND		D.[mapJobsID]				= 		DO.[mapJobsID]
																AND		D.[MapperID] 				= 		DO.[DependentsMapperID]
		INNER JOIN PersonDependentCobraCoverage45 	AS PDCC		ON 		PDCC.[PersonsID] 			= 		P.[PersonsID]
																AND		PDCC.[mapJobsID]			= 		DO.[mapJobsID]
																AND		PDCC.[DependentsID] 		= 		D.[DependentsID]
		INNER JOIN PersonCoverage50			AS PC				ON 		PC.[PersonsID]				=		P.[PersonsID]
																AND		PC.[PersonsID]				= 		PDCC.[PersonsID]
																AND 	PC.[ProductsID]				= 		PDCC.[ProductsID]
		INNER JOIN camProducts				AS PROD 			ON 		PROD.[ProductsID] 			= 		PDCC.[ProductsID]
		INNER JOIN camOptions				AS OPT				ON 		OPT.[ProductsID] 			= 		PDCC.[ProductsID]
																AND 	OPT.[OptionsID] 			= 		PDCC.[OptionsID]
		INNER JOIN DependentCoverage50 		AS DC			 	ON 		DC.[DependentsID] 			= 		D.[DependentsID]
																AND 	DC.[PersonsCoverageID] 		= 		PC.[PersonsCoverageID]
																AND 	DC.[mapJobsID] 				= 		DO.[mapJobsID]
WHERE 	DO.mapJobsID = @intJobsID
AND		(CAST(PROD.EmployerKey AS int) = 55)								-- 55	==	EAP
AND		DO.[TableRecordType] = 'D'
AND		OPT.[OptOutFlag] = 0
		
IF @@ERROR != 0
	BEGIN
		SET 	@intError = 12
		GOTO 	ERRORHANDLER
	END


/************************************************************
-- Update Dependent FSA information for Dependent
************************************************************/
/*
UPDATE	DO
SET		[TableRecordID20] = PDCC.[TableRecordID],
		[PlanType20] = 'U',
		[PlanID20] = OPT.[EmployerKey],
		[CoverageLevel20] = PDCC.[eeCoverageLevelsID],
		[PreCOBRACoverageEndDate20] = PDCC.[CoverageEndDate]
FROM 	DataOutICWC06CobraSubscriber AS DO
		INNER JOIN Dependents50 					AS D 	ON 	D.PersonsID 	= DO.PersonsID
		INNER JOIN PersonDependentCobraCoverage45 	AS PDCC ON 	PDCC.PersonsID 	= DO.PersonsID
		INNER JOIN PersonCoverage50 				AS PC	ON 	PC.PersonsID 	= DO.PersonsID
															AND PC.PersonsID 	= PDCC.PersonsID
															AND	PC.ProductsID 	= PDCC.ProductsID
		INNER JOIN camProducts 						AS PROD	ON 	PROD.ProductsID = PDCC.ProductsID
		INNER JOIN camOptions 						AS OPT	ON 	OPT.ProductsID 	= PDCC.ProductsID
															AND OPT.OptionsID 	= PDCC.OptionsID
WHERE 	DO.mapJobsID = @intJobsID
AND		(CAST(PROD.EmployerKey AS int) = 20)								-- 20	==	Dependent FSA
AND		DO.[TableRecordType] = 'D'
AND		OPT.[OptOutFlag] = 0
		
IF @@ERROR != 0
	BEGIN
		SET 	@intError = 12
		GOTO 	ERRORHANDLER
	END
*/


/************************************************************
		Update Medical/Vision information for Employee
************************************************************/
UPDATE	DO
SET		[MedicalCoverageStartDate] = PC.[CoverageChangeDate],
		[WaitingPeriodStartDate] = CAST(P.[HireDate] AS varchar),
		[TableRecordID1] = PDCC.[TableRecordID],
		[PlanType1] = 'H',
		[PlanID1] = OPT.[EmployerKey],
		[CoverageLevel1] = PDCC.[eeCoverageLevelsID],
		[PreCOBRACoverageEndDate1] = PDCC.[CoverageEndDate],
--TD #1607
--		[PlanType1V] = 'V',
--		[PlanID1V] = OPT.[EmployerKey],
--		[CoverageLevel1V] = PDCC.[eeCoverageLevelsID],
--		[PreCOBRACoverageEndDate1V] = PDCC.[CoverageEndDate],
--TD #1607
		[TotalPremium1] = PC.[MonthlyPremium]
FROM 	DataOutICWC06CobraSubscriber AS DO
		INNER JOIN Persons50						AS P	ON 	P.[PersonsID]	=	DO.[PersonsID]
		INNER JOIN PersonDependentCobraCoverage45 	AS PDCC ON 	PDCC.PersonsID 	= 	DO.PersonsID
		INNER JOIN PersonCoverage50 				AS PC	ON 	PC.PersonsID 	= 	DO.PersonsID
															AND	PC.ProductsID 	= 	PDCC.ProductsID
		INNER JOIN camProducts 						AS PROD	ON 	PROD.ProductsID = 	PDCC.ProductsID
		INNER JOIN camOptions 						AS OPT	ON 	OPT.ProductsID 	= 	PDCC.ProductsID
															AND OPT.OptionsID 	= 	PDCC.OptionsID
WHERE 	DO.[mapJobsID] = @intJobsID
AND		(CAST(PROD.[EmployerKey] AS int) = 1)								-- 1	==	Medical/Vision
AND		(OPT.EmployerKey in ('44', '45', '46', '47', '48', '49' ,'50', '51', '52', '53', '54', '55', '56', '57', '58', '59', '60', '61','62', '63', '64', '65', '66', '67', '68', '69', '70', '71', '73', '74')) --	Medical/Vision
AND		DO.[TableRecordType] = 'E'
AND		OPT.[OptOutFlag] = 0
AND		DO.[ActionFlag] = 'COE1'
		
IF @@ERROR != 0
	BEGIN
		SET 	@intError = 17
		GOTO 	ERRORHANDLER
	END

/************************************************************
		Update Vision information for Employee
************************************************************/
UPDATE	DO
SET		[MedicalCoverageStartDate] = PC.[CoverageChangeDate],
		[WaitingPeriodStartDate] = CAST(P.[HireDate] AS varchar),
		[TableRecordID1] = PDCC.[TableRecordID],
--TD #1607
--		[PlanType1] = 'H',
--		[PlanID1] = OPT.[EmployerKey],
--		[CoverageLevel1] = PDCC.[eeCoverageLevelsID],
--		[PreCOBRACoverageEndDate1] = PDCC.[CoverageEndDate],
--TD #1607
		[PlanType1V] = 'V',
		[PlanID1V] = OPT.[EmployerKey],
		[CoverageLevel1V] = PDCC.[eeCoverageLevelsID],
		[PreCOBRACoverageEndDate1V] = PDCC.[CoverageEndDate]
--		[TotalPremium1] = PC.[MonthlyPremium]
FROM 	DataOutICWC06CobraSubscriber AS DO
		INNER JOIN Persons50						AS P	ON 	P.[PersonsID]	=	DO.[PersonsID]
		INNER JOIN PersonDependentCobraCoverage45 	AS PDCC ON 	PDCC.PersonsID 	= 	DO.PersonsID
		INNER JOIN PersonCoverage50 				AS PC	ON 	PC.PersonsID 	= 	DO.PersonsID
															AND	PC.ProductsID 	= 	PDCC.ProductsID
		INNER JOIN camProducts 						AS PROD	ON 	PROD.ProductsID = 	PDCC.ProductsID
		INNER JOIN camOptions 						AS OPT	ON 	OPT.ProductsID 	= 	PDCC.ProductsID
															AND OPT.OptionsID 	= 	PDCC.OptionsID
WHERE 	DO.[mapJobsID] = @intJobsID
AND		(CAST(PROD.[EmployerKey] AS int) = 1)								-- 1	==	Medical/Vision
AND		(OPT.EmployerKey in ('44', '45', '46', '47', '48', '49' ,'50', '51', '52', '53', '54', '55', '56', '57', '58', '59', '60', '61','62', '63', '64', '65', '66', '67', '68', '69', '70', '71', '73', '74')) --	Medical/Vision
AND		DO.[TableRecordType] = 'E'
AND		OPT.[OptOutFlag] = 0
AND		DO.[ActionFlag] = 'COE1'
		
IF @@ERROR != 0
	BEGIN
		SET 	@intError = 17
		GOTO 	ERRORHANDLER
	END


/************************************************************
		Update Chiropractic (ASHP) information for Employee
		ActionFlag = 'COE1'
		Record is not in the COBRA but dependent is
************************************************************/
UPDATE	DO
SET		[PlanType1A] = 'A',
		[PlanID1A] = OPT.[EmployerKey],
		[CoverageLevel1A] = PDCC.[eeCoverageLevelsID],
		[PreCOBRACoverageEndDate1A] = PDCC.[CoverageEndDate]
FROM 	DataOutICWC06CobraSubscriber AS DO
		INNER JOIN PersonDependentCobraCoverage45 	AS PDCC ON 	PDCC.PersonsID 	= DO.PersonsID
		INNER JOIN PersonCoverage50 				AS PC	ON 	PC.PersonsID 	= DO.PersonsID
															AND	PC.ProductsID 	= PDCC.ProductsID
		INNER JOIN camProducts 						AS PROD	ON 	PROD.ProductsID = PDCC.ProductsID
		INNER JOIN camOptions 						AS OPT	ON 	OPT.ProductsID 	= PDCC.ProductsID
															AND OPT.OptionsID 	= PDCC.OptionsID
WHERE 	DO.[mapJobsID] = @intJobsID
AND		(CAST(PROD.[EmployerKey] AS int) = 1)								-- 1	==	Medical/Vision/ASHP
AND		(CAST(OPT.EmployerKey AS int) in (6,8,12,20))					-- 2	==	Medical/Vision/ASHP
AND		DO.[TableRecordType] = 'E'
AND		OPT.[OptOutFlag] = 0
AND		DO.[ActionFlag] = 'COE1'
		
IF @@ERROR != 0
	BEGIN
		SET 	@intError = 18
		GOTO 	ERRORHANDLER
	END


/************************************************************
-- Update Dental information for Employee
************************************************************/
UPDATE	DO
SET		[TableRecordID2] = PDCC.[TableRecordID],
		[PlanType2] = 'D',
		[PlanID2] = OPT.[EmployerKey],
		[CoverageLevel2] = PDCC.[eeCoverageLevelsID],
		[PreCOBRACoverageEndDate2] = PDCC.[CoverageEndDate],
		[TotalPremium2] = PC.[MonthlyPremium]
FROM 	DataOutICWC06CobraSubscriber AS DO
		INNER JOIN PersonDependentCobraCoverage45 	AS PDCC ON 	PDCC.PersonsID 	= DO.PersonsID
		INNER JOIN PersonCoverage50 				AS PC	ON 	PC.PersonsID 	= DO.PersonsID
															AND	PC.ProductsID 	= PDCC.ProductsID
		INNER JOIN camProducts 						AS PROD	ON 	PROD.ProductsID = PDCC.ProductsID
		INNER JOIN camOptions 						AS OPT	ON 	OPT.ProductsID 	= PDCC.ProductsID
															AND OPT.OptionsID 	= PDCC.OptionsID
WHERE 	DO.[mapJobsID] = @intJobsID
AND		(CAST(PROD.[EmployerKey] AS int) = 2)								-- 2	==	Dental
AND		OPT.EmployerKey in ('4', '5', '6', '7') -- Dental Options
AND		DO.[TableRecordType] = 'E'
AND		OPT.[OptOutFlag] = 0
AND		DO.[ActionFlag] = 'COE1'
		
IF @@ERROR != 0
	BEGIN
		SET 	@intError = 19
		GOTO 	ERRORHANDLER
	END


/************************************************************
-- Update Medical FSA information for Employee
************************************************************/
UPDATE	DO
SET		[TableRecordID19] = PDCC.[TableRecordID],
		[PlanType19] = 'U',
		[PlanID19] = OPT.[EmployerKey],
		[CoverageLevel19] = 'COM',
		[PreCOBRACoverageEndDate19] = PDCC.[CoverageEndDate],
		[EmployeeOnlyPremium19] = PC.[MonthlyCostPre] * 2,
		[TotalPremium19] = PC.[MonthlyCostPre] * 2
FROM 	DataOutICWC06CobraSubscriber AS DO
		INNER JOIN PersonDependentCobraCoverage45 	AS PDCC ON 	PDCC.PersonsID 	= DO.PersonsID
		INNER JOIN PersonCoverage50 				AS PC	ON 	PC.PersonsID 	= DO.PersonsID
															AND	PC.ProductsID 	= PDCC.ProductsID
		INNER JOIN camProducts 						AS PROD	ON 	PROD.ProductsID = PDCC.ProductsID
		INNER JOIN camOptions 						AS OPT	ON 	OPT.ProductsID 	= PDCC.ProductsID
															AND OPT.OptionsID 	= PDCC.OptionsID
WHERE 	DO.[mapJobsID] = @intJobsID
AND		(CAST(PROD.[EmployerKey] AS int) = 19)								-- 19	==	Medical FSA
AND		DO.[TableRecordType] = 'E'
AND		OPT.[OptOutFlag] = 0
AND		DO.[ActionFlag] = 'COE1'
		
IF @@ERROR != 0
	BEGIN
		SET 	@intError = 20
		GOTO 	ERRORHANDLER
	END


/************************************************************
	Get the lowest recordID
************************************************************/
DECLARE @RecIDMin as int

SELECT	@RecIDMin = Min(RecordID)
FROM	DataOutICWC06CobraSubscriber DO
WHERE 	DO.[mapJobsID] = @intJobsID

/************************************************************
	Update RecordNumber to RecordID, subtract the Min from the RecordID + 1 to start
	the count at 1 since we no longer truncate the DataOutTable
************************************************************/
UPDATE	DO
SET		[RecordNumber] = CAST(([RecordID] - @RecIDMin + 1) AS varchar)
FROM 	DataOutICWC06CobraSubscriber AS DO
WHERE 	DO.mapJobsID = @intJobsID
		
IF @@ERROR != 0
	BEGIN
		SET 	@intError = 13
		GOTO 	ERRORHANDLER
	END



/************************************************************
		Qualifying Event 37 (ED, Employee Death) should not be sent
		when there are no covered Dependents that lose coverage due to this event
		(see employee Niespodziany)
************************************************************/
UPDATE	DOE
SET 	[ErrorFlag] = 1
FROM 	DataOutICWC06CobraSubscriber AS DOE
		LEFT JOIN DataOutICWC06CobraSubscriber AS DOD
			ON 	DOD.[mapJobsID]			=	DOE.[mapJobsID]
			AND	DOD.[PersonsMapperID]	=	DOE.[PersonsMapperID]
			AND	DOD.[TableRecordType] 	= 	'D'
WHERE 	DOE.[mapJobsID] = @intJobsID
AND		DOE.[ErrorFlag] IS NULL
AND		DOE.[TableRecordType] = 'E'
AND		DOE.[QualifyingEventCode] = '37'
AND		DOD.[PersonsMapperID] IS NULL


RETURN


ERRORHANDLER:
	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



	-- Store the Error Message in the var
	SELECT @varMessage =
		CASE @intError
			WHEN 1 THEN 'Error There was a Problem Delete the DataOutICWC06CobraSubscriber Table.'
			WHEN 2 THEN 'Error There was a Problem Insert new PERSON Data.'
			WHEN 3 THEN 'Error There was a Problem Insert new DEPENDENT Data.'
			WHEN 4 THEN 'Error There was a Problem Insert new DEPENDENT Data for termed.'
			WHEN 5 THEN 'Error There was a Problem Update Medical/Vision information for Employee.'
			WHEN 6 THEN 'Error There was a Problem Update Dental information for Employee.'
			WHEN 7 THEN 'Error There was a Problem Update Medical FSA information for Employee.'
			WHEN 8 THEN 'Error There was a Problem Update EAP information for Employee.'
			WHEN 9 THEN 'Error There was a Problem Update Medical/Vision information for Dependent.'
			WHEN 10 THEN 'Error There was a Problem Update Dental information for Dependent.'
			WHEN 11 THEN 'Error There was a Problem Update Medical FSA information for Dependent.'
			WHEN 12 THEN 'Error There was a Problem Update EAP information for Dependent.'
			WHEN 13 THEN 'Error There was a Problem Update RecordNumber to RecordID.'
			WHEN 14 THEN 'Error There was a Problem Update Chriropactic information for Employee.'
			WHEN 15 THEN 'Error There was a Problem Update Chriropactic information for Dependent.'
			WHEN 16 THEN 'Error There was a Problem Update MedicalCoverageStartDate information for Dependent.'
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
