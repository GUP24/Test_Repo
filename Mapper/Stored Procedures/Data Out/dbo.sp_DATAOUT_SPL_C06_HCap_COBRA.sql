create procedure stage.sp_DATAOUT_SPL_C06_HCap_COBRA 
						(	
							@intEmployersID 	as int,
							@intJobsID 		as int,
							@intFileLoadLogID	as int
						)
AS

/******************************************************************
Purpose :   This Proc will Extract the COBRA Information and
			put it into the Client COBRA Tables

Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Thuy Bui				08/30/2004

History:	Thuy Bui & R Collins	11/19/2004	Created

			Nathan Johnson			01/14/2004	Added my Dependent magic.

			Nathan Johnson			01/25/2005	Per TD #2910, the single values of EventDate and CoverageBeginDate
												should be the latest date that appears (if there are more than one
												date for each field).

			Richard W Collins		08/26/2005	Tighten join when determining dependents to be shown on the file to be 
												sure they have a COBRA record per TD #4559
												
			Thuy Bui				09/22/2005	TD #106
												This COBRA feed convert all dependent COBRA information into 1 record. 
												But Mapper only store one TableRecordID for Medical, Dental, Vision, ... 
												Therefore, Mapper only marked 1 record per dependent, per product as sent 
												even though information for all dependents sent. Mapper will continue to 
												send the remaining unsent records until all of them marked as sent.
												Mapper need to store all the TableRecordID that it processed and mark
												them as sent on the date the records sent to carrier.
												
			Thuy Bui				09/26/2005	Document Revision # 2005.02
												Modified By: Deirdre Dwane
												On: 09/23/2005
												Details: Added logic to Inclusion/Exclusion regarding more than eight 
												dependents
												If there are more than eight dependents, please add a second record for 
												employee with dependents not included in first record.
												
			Richard W Collins		12/19/2005	TD #658 (BAEDI), ITG #32800
												Document Revision # 2005.04
												Modified By: Deirdre Dwane
												On: 12/13/2005
												Details: Changed Benefit Code #1 per carrier request.
												
			Richard W Collins		12/19/2005	TD #813 (BAEDI), ITG #32800
												Corrected bug with COBRA TableRecordIDs not marked with Subscriber's TableRecordID
												All dependents are marked in this stored procedure since we send subscriber + dependents
												on a single row.  However we were not using the Subscriber's TableRecordID to Mark
												Medical, Dental and Vision (which are processed in the Interface SP.
						

												
Notes:		
*******************************************************************/

DECLARE	@intError				int
DECLARE	@varMessage				varchar(255)
DECLARE	@varSPName				varchar(50)

DECLARE @varSQL 				varchar(1000)

DECLARE @intTestMode			int
DECLARE @intNextYearMode		int
DECLARE @intTrackChanges		int

DECLARE @varLSServerName		varchar(255)
DECLARE @varLSDatabaseName		varchar(255)
DECLARE @intLSCurrentDatabase	int
DECLARE @intLSServerAddressesID	int

/*
	DECLARE @intEmployersID 	as int
	DECLARE	@intJobsID 			as int
	DECLARE	@intFileLoadLogID	as int
	
	SET @intEmployersID 		= 26
	SET @intJobsID 				= 524
	SET @intFileLoadLogID 		= -1
*/

SET NOCOUNT ON


/*************************************************************************
TEST MODE - Next Year Mode
See if we are supposed to be running in Test Mode -
	TestMode = 1 		- Do not update Campus in Test Mode
	NextYearMode = 1 	- Pull from Next Year Tables
	TrackChanges = 1 	- Perform Change Detection
*************************************************************************/
--Set the Defaults for these Vars
exec sp_get_Job_Prefs	@intEmployersID, 
						@intJobsID,
						@intTestMode 		OUTPUT,
						@intNextYearMode	OUTPUT,
						@intTrackChanges	OUTPUT

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 1
		GOTO 	ERRORHANDLER
	END


/*************************************************************************
LINKED SERVER
Get the Linked Server Info and Link the Server
Get the Prefix to append to the TableName in the rest of this sp
*************************************************************************/
exec sp_Util_AddLinkServer  			@intJobsID, 
										DEFAULT, 
										@varLSServerName OUTPUT, 
										@varLSDatabaseName OUTPUT, 
										@intLSCurrentDatabase OUTPUT, 
										@intLSServerAddressesID OUTPUT

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 4
		GOTO 	ERRORHANDLER
	END


-- Purge the data for the load
DELETE
FROM	DataOutSPLC06HCapCOBRA
WHERE	mapJobsID = @intJobsID


IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 1
		GOTO 	ERRORHANDLER
	END


/************************************************************
		!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!

		Check regarding the following fields:
				[BenefitEffectiveDate],
				[QualifyingEventType],
				[QualifyingEventDate]
				
		They could be different for each product. Are we sending
		one record for each product or all on 1 record?

		If all 3 products are reported in one record, how do
		we handle the above fields?
		!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!
************************************************************/


/************************************************************
		Insert the PERSON Data into  -- DataOutSPLC06HCapCOBRA --
		
		Add all PERSONS into the Participant table who has a record in the Cobra Table
************************************************************/
INSERT	INTO DataOutSPLC06HCapCOBRA(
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
		[EmployeeSocialSecurityNumber],
		[EmployeeLastName],
		[EmployeeFirstName],
		[EmployeeMiddleInitial],
		[EmployeeAddressLine1],
		[EmployeeAddressLine2],
		[EmployeeCity],
		[EmployeeState],
		[EmployeeZipCode],
		[EmployeeCountry],
		[PhoneNumber],
		[EmployeeDateofHire],
		[EmployeeDateofTermination],
		-- [Filler14],
		[EmployeeDateofBirth],
		[EmployeeGender],
		-- [DivisionCode],
		[BenefitEffectiveDate],
		[QualifyingEventType],
		[QualifyingEventDate],
		-- [CobraStartDate],
		-- [CobraPaidThroughDate],
		-- [TerminationReason],
		-- [Filler72],
		-- [ProductBAFFCode],
		-- [OptionBAFFCode],
		-- [CoverageLevelBAFFCode],
		-- [AdditionalInformation],
		-- [CampusProductsID],
		-- [CampusOptionsID],
		-- [CampuseeCoverageLevelsID],
		-- [TableRecordIDMedical],
		-- [TableRecordIDDental],
		-- [TableRecordIDFSA],
		-- [ProcessOrder],
		[IncludeInFile],
		[ArchiveData],
		[ErrorFlag],
		[ActionFlag]
		)
		(
		SELECT 	DISTINCT
				@intEmployersID, 					-- [mapEmployersID]
				@intJobsID,							-- [mapJobsID]
				@intFileLoadLogID,					-- [mapFileLoadLogID]
				--RecordID, 						-- [RecordID]
				P.[PersonsID],						-- [PersonsID]
				P.[MapperID],						-- [SubscriberMapperID]
				1,									-- [IsSubscriber]
				P.[MapperID],						-- [PersonsMapperID]
				NULL,								-- [DependentsMapperID]
				P.[MapperID],						-- [MapperID]
				REPLACE(P.[SSN], '-', ''),			-- [EmployeeSocialSecurityNumber]
				P.[LastName],						-- [EmployeeLastName]
				P.[FirstName],						-- [EmployeeFirstName]
				P.[MiddleName],						-- [EmployeeMiddleInitial]
				P.[Address],						-- [EmployeeAddressLine1]
				P.[Address2],						-- [EmployeeAddressLine2]
				P.[City],   						-- [EmployeeCity]
				P.[State],  						-- [EmployeeState]
				P.[Zip],							-- [EmployeeZipCode]
				P.[Country],						-- [EmployeeCountry]
				P.[HomePhone],						-- [PhoneNumber]
				CONVERT(VARCHAR, P.[HireDate],  1),			-- [EmployeeDateofHire]
				CONVERT(VARCHAR, P.[TerminationDate],  1),		-- [EmployeeDateofTermination]
				-- P.[Filler14],					-- [Filler14]
				CONVERT(VARCHAR, P.[DateOfBirth],  101),		-- [EmployeeDateofBirth]
				CASE P.[eeGenderID] 
					WHEN 1 THEN 'M' 
					WHEN 2 THEN 'F' 
					ELSE 'U' 
				END,	-- [EmployeeGender]
				-- P.[DivisionCode],					-- [DivisionCode]
				CONVERT(VARCHAR, COBRA.[CoverageBeginDate],  1), 	-- [BenefitEffectiveDate]
				COBRA.[eeEventsID],					-- [QualifyingEventType]
				CONVERT(VARCHAR, COBRA.[EventDate],  1),			-- [QualifyingEventDate]
				-- P.[CobraStartDate],					-- [CobraStartDate]
				-- P.[CobraPaidThroughDate],				-- [CobraPaidThroughDate]
				-- P.[TerminationReason],				-- [TerminationReason]
				-- P.[Filler72],					-- [Filler72]
				-- P.[ProductBAFFCode],					-- [ProductBAFFCode]
				-- P.[OptionBAFFCode],					-- [OptionBAFFCode]
				-- P.[CoverageLevelBAFFCode],				-- [CoverageLevelBAFFCode]
				-- P.[AdditionalInformation],				-- [AdditionalInformation]
				-- P.[CampusProductsID],				-- [CampusProductsID]
				-- P.[CampusOptionsID],					-- [CampusOptionsID]
				-- P.[CampuseeCoverageLevelsID],			-- [CampuseeCoverageLevelsID]
				-- P.[TableRecordIDMedical],				-- [TableRecordIDMedical]
				-- P.[TableRecordIDDental],				-- [TableRecordIDDental]
				-- P.[TableRecordIDFSA],				-- [TableRecordIDFSA]
				-- P.[ProcessOrder],					-- [ProcessOrder]
				1,										-- [IncludeInFile]
				1,										-- [ArchiveData]
				NULL,									-- [ErrorFlag]
				CAST(COBRA.[eeEventsID] AS varchar)		-- [ActionFlag]
		FROM 	Persons50 P 
				INNER JOIN
						(	
							SELECT 	DISTINCT
									PDCC.mapJobsID,
									PDCC.PersonsID, 
									'eeEventsID' 		= 	max(PDCC.[eeEventsID]),
									'EventDate' 		= 	max(PDCC.[EventDate]),
									'CoverageBeginDate' = 	max(PERCOV.[CoverageBeginDate])
							FROM 	PersonDependentCobraCoverage45 AS PDCC 	
									INNER JOIN PersonCoverage50 AS PERCOV	ON 	PERCOV.[mapJobsID] 			= 	PDCC.[mapJobsID]
																			AND	PERCOV.[EmployersID]		= 	PDCC.[EmployersID]
																			AND PERCOV.[PersonsID]			= 	PDCC.[PersonsID]
																			AND	PERCOV.[ProductsID] 		= 	PDCC.[ProductsID]
																			AND	PERCOV.[CoverageBeginDate] 	!= 	PDCC.[CoverageEndDate]
									INNER JOIN camProducts AS PROD 			ON 	PROD.[EmployersID]			= 	PDCC.[EmployersID]
																			AND	PROD.[ProductsID]			= 	PDCC.[ProductsID]
																			AND	PROD.[EmployerKey] 			IN 	('1', '2', '3', '19')	-- 1 == Medical, 2 == Dental, 3 == VSP, 19 == FSA
									INNER JOIN camOptions AS OPT 			ON 	OPT.[EmployersID]			= 	PDCC.[EmployersID]
																			AND OPT.[ProductsID]			= 	PDCC.[ProductsID]
																			AND	OPT.[OptionsID]				= 	PDCC.[OptionsID]
																			AND	OPT.[OptOutFlag] 			= 	0
							WHERE	PDCC.[mapJobsID] = @intJobsID
							GROUP BY 	
									PDCC.mapJobsID,
									PDCC.PersonsID
						) AS COBRA											ON 	P.mapJobsID 				= 	COBRA.mapJobsID
																			AND P.PersonsID 				= 	COBRA.PersonsID
				INNER JOIN camEmployersLocation	AS EL						ON 	EL.[EmployersID]			= 	P.[EmployersID]
																			AND	EL.[EmployersLocationID]	= 	P.[EmployersLocationID]
																			AND	EL.[LocationFlag] 			= 	0				-- Non Test Location
		WHERE 	P.[mapJobsID] 			= @intJobsID
		)


IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 2
		GOTO 	ERRORHANDLER
	END


/************************************************************
	Add the Dependents to the DataOut records.
************************************************************/
-- Create Temp Table to hold Dependent Data
create table #Dependents 
	(
	PersonsID 			int,
	PersonsMapperID 	uniqueidentifier,
	DependentsID 		int,
	DependentsMapperID 	uniqueidentifier,
	DepSSN 				varchar(12),
	DepFirstName 		varchar(100),
	DepLastName 		varchar(100),
	DepDateOfBirth 		varchar(10),
	IsSpouse 			varchar(20),
	DepOrder 			int
	)

-- Fill the Temp Table
insert into #Dependents	
		(
		PersonsID,
		PersonsMapperID,
		DependentsID,
		DependentsMapperID,
		DepSSN,
		DepFirstName,
		DepLastName,
		DepDateOfBirth,
		IsSpouse
		)
		select distinct
				DO.PersonsID,
				DO.PersonsMapperID,
				D.DependentsID,
				D.MapperID,
				REPLACE(D.[SSN], '-', ''),
				D.FirstName,
				D.LastName,
				convert(varchar, D.DateOfBirth, 101),
				case eeDependentRelationID 
					when 2 then 1 
					else 0 
				end
		from 	DataOutSPLC06HCapCOBRA DO
				INNER JOIN PersonDependentCobraCoverage45 AS PDCC 	ON 	PDCC.[mapJobsID] 		= 	DO.[mapJobsID]
																	AND	PDCC.[PersonsID] 		= 	DO.[PersonsID]
				INNER JOIN PersonCoverage50 AS PERCOV 				ON 	PERCOV.[mapJobsID] 		= 	PDCC.[mapJobsID]
																	AND PERCOV.[PersonsID]		= 	PDCC.[PersonsID]
																	AND	PERCOV.[ProductsID] 	= 	PDCC.[ProductsID]
				INNER JOIN Dependents50	D							ON 	D.[mapJobsID]			= 	PDCC.[mapJobsID]
																	AND	D.[EmployersID]			= 	PDCC.[EmployersID]
																	AND	D.[PersonsID]			= 	PDCC.[PersonsID]
																	-- TD #4559
																	AND	D.[DependentsID]		= 	PDCC.[DependentsID]
				INNER JOIN DependentCoverage50 DC 					ON	DC.[mapJobsID] 			= 	D.[mapJobsID]
																	AND	DC.[EmployersID]		= 	D.[EmployersID]
																	AND	DC.[DependentsID] 		= 	D.[DependentsID]
																	AND DC.[PersonsCoverageID]	= 	PERCOV.[PersonsCoverageID]
																	and	DC.[CoverageBeginDate] 	!= 	PDCC.[CoverageEndDate]
		where 	DO.mapJobsID = @intJobsID
	

-- 	Stamp AdditionalInformation field w/ loop counter of 1
UPDATE	DO
SET		[AdditionalInformation] = '1'
FROM	DataOutSPLC06HCapCOBRA AS DO
		INNER JOIN #Dependents AS D	ON	D.[PersonsID]	=	DO.[PersonsID]
WHERE	DO.[mapJobsID] = @intJobsID


/************************************************************
		Insert one additional record for # of dependents > 8
************************************************************/
INSERT	INTO DataOutSPLC06HCapCOBRA
		(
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
		[EmployeeSocialSecurityNumber],
		[EmployeeLastName],
		[EmployeeFirstName],
		[EmployeeMiddleInitial],
		[EmployeeAddressLine1],
		[EmployeeAddressLine2],
		[EmployeeCity],
		[EmployeeState],
		[EmployeeZipCode],
		[EmployeeCountry],
		[PhoneNumber],
		[EmployeeDateofHire],
		[EmployeeDateofTermination],
		[Filler14],
		[EmployeeDateofBirth],
		[EmployeeGender],
		[DivisionCode],
		[BenefitEffectiveDate],
		[QualifyingEventType],
		[QualifyingEventDate],
		[CobraStartDate],
		[CobraPaidThroughDate],
		[SpouseSocialSecurityNumber],
		[SpouseLastName],
		[SpouseFirstName],
		[SpouseDateofBirth],
		[Dependant1SocialSecurityNum],
		[Dependant1LastName],
		[Dependant1FirstName],
		[Dependant1DateofBirth],
		[Dependant2SocialSecurityNum],
		[Dependant2LastName],
		[Dependant2FirstName],
		[Dependant2DateofBirth],
		[Dependant3SocialSecurityNum],
		[Dependant3LastName],
		[Dependant3FirstName],
		[Dependant3DateofBirth],
		[Dependant4SocialSecurityNum],
		[Dependant4LastName],
		[Dependant4FirstName],
		[Dependant4DateofBirth],
		[Dependant5SocialSecurityNum],
		[Dependant5LastName],
		[Dependant5FirstName],
		[Dependant5DateofBirth],
		[Dependant6SocialSecurityNum],
		[Dependant6LastName],
		[Dependant6FirstName],
		[Dependant6DateofBirth],
		[Dependant7SocialSecurityNum],
		[Dependant7LastName],
		[Dependant7FirstName],
		[Dependant7DateofBirth],
		[Dependant8SocialSecurityNum],
		[Dependant8LastName],
		[Dependant8FirstName],
		[Dependant8DateofBirth],
		[BenefitCode1],
		[BenefitTier1],
		[BenefitCode2],
		[BenefitTier2],
		[BenefitCode3],
		[BenefitTier3],
		[BenefitCode4],
		[BenefitTier4],
		[BenefitCode5],
		[BenefitTier5],
		[BenefitCode6],
		[BenefitTier6],
		[TerminationReason],
		[Filler72],
		[ProductBAFFCode],
		[OptionBAFFCode],
		[CoverageLevelBAFFCode],
		[AdditionalInformation],
		[CampusProductsID],
		[CampusOptionsID],
		[CampuseeCoverageLevelsID],
		[TableRecordIDMedical],
		[TableRecordIDDental],
		[TableRecordIDVision],
		[TableRecordIDFSA],
		[TableRecordIDEAP],
		[TableRecordIDOther],
		[ProcessOrder],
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
				P.[SubscriberMapperID],                                           -- [SubscriberMapperID]
				P.[IsSubscriber],                                                 -- [IsSubscriber]
				P.[PersonsMapperID],                                              -- [PersonsMapperID]
				P.[DependentsMapperID],                                           -- [DependentsMapperID]
				P.[MapperID],                                                     -- [MapperID]
				P.[EmployeeSocialSecurityNumber],                                 -- [EmployeeSocialSecurityNumber]
				P.[EmployeeLastName],                                             -- [EmployeeLastName]
				P.[EmployeeFirstName],                                            -- [EmployeeFirstName]
				P.[EmployeeMiddleInitial],                                        -- [EmployeeMiddleInitial]
				P.[EmployeeAddressLine1],                                         -- [EmployeeAddressLine1]
				P.[EmployeeAddressLine2],                                         -- [EmployeeAddressLine2]
				P.[EmployeeCity],                                                 -- [EmployeeCity]
				P.[EmployeeState],                                                -- [EmployeeState]
				P.[EmployeeZipCode],                                              -- [EmployeeZipCode]
				P.[EmployeeCountry],                                              -- [EmployeeCountry]
				P.[PhoneNumber],                                                  -- [PhoneNumber]
				P.[EmployeeDateofHire],                                           -- [EmployeeDateofHire]
				P.[EmployeeDateofTermination],                                    -- [EmployeeDateofTermination]
				P.[Filler14],                                                     -- [Filler14]
				P.[EmployeeDateofBirth],                                          -- [EmployeeDateofBirth]
				P.[EmployeeGender],                                               -- [EmployeeGender]
				P.[DivisionCode],                                                 -- [DivisionCode]
				P.[BenefitEffectiveDate],                                         -- [BenefitEffectiveDate]
				P.[QualifyingEventType],                                          -- [QualifyingEventType]
				P.[QualifyingEventDate],                                          -- [QualifyingEventDate]
				P.[CobraStartDate],                                               -- [CobraStartDate]
				P.[CobraPaidThroughDate],                                         -- [CobraPaidThroughDate]
				P.[SpouseSocialSecurityNumber],                                   -- [SpouseSocialSecurityNumber]
				P.[SpouseLastName],                                               -- [SpouseLastName]
				P.[SpouseFirstName],                                              -- [SpouseFirstName]
				P.[SpouseDateofBirth],                                            -- [SpouseDateofBirth]
				P.[Dependant1SocialSecurityNum],                                  -- [Dependant1SocialSecurityNum]
				P.[Dependant1LastName],                                           -- [Dependant1LastName]
				P.[Dependant1FirstName],                                          -- [Dependant1FirstName]
				P.[Dependant1DateofBirth],                                        -- [Dependant1DateofBirth]
				P.[Dependant2SocialSecurityNum],                                  -- [Dependant2SocialSecurityNum]
				P.[Dependant2LastName],                                           -- [Dependant2LastName]
				P.[Dependant2FirstName],                                          -- [Dependant2FirstName]
				P.[Dependant2DateofBirth],                                        -- [Dependant2DateofBirth]
				P.[Dependant3SocialSecurityNum],                                  -- [Dependant3SocialSecurityNum]
				P.[Dependant3LastName],                                           -- [Dependant3LastName]
				P.[Dependant3FirstName],                                          -- [Dependant3FirstName]
				P.[Dependant3DateofBirth],                                        -- [Dependant3DateofBirth]
				P.[Dependant4SocialSecurityNum],                                  -- [Dependant4SocialSecurityNum]
				P.[Dependant4LastName],                                           -- [Dependant4LastName]
				P.[Dependant4FirstName],                                          -- [Dependant4FirstName]
				P.[Dependant4DateofBirth],                                        -- [Dependant4DateofBirth]
				P.[Dependant5SocialSecurityNum],                                  -- [Dependant5SocialSecurityNum]
				P.[Dependant5LastName],                                           -- [Dependant5LastName]
				P.[Dependant5FirstName],                                          -- [Dependant5FirstName]
				P.[Dependant5DateofBirth],                                        -- [Dependant5DateofBirth]
				P.[Dependant6SocialSecurityNum],                                  -- [Dependant6SocialSecurityNum]
				P.[Dependant6LastName],                                           -- [Dependant6LastName]
				P.[Dependant6FirstName],                                          -- [Dependant6FirstName]
				P.[Dependant6DateofBirth],                                        -- [Dependant6DateofBirth]
				P.[Dependant7SocialSecurityNum],                                  -- [Dependant7SocialSecurityNum]
				P.[Dependant7LastName],                                           -- [Dependant7LastName]
				P.[Dependant7FirstName],                                          -- [Dependant7FirstName]
				P.[Dependant7DateofBirth],                                        -- [Dependant7DateofBirth]
				P.[Dependant8SocialSecurityNum],                                  -- [Dependant8SocialSecurityNum]
				P.[Dependant8LastName],                                           -- [Dependant8LastName]
				P.[Dependant8FirstName],                                          -- [Dependant8FirstName]
				P.[Dependant8DateofBirth],                                        -- [Dependant8DateofBirth]
				P.[BenefitCode1],                                                 -- [BenefitCode1]
				P.[BenefitTier1],                                                 -- [BenefitTier1]
				P.[BenefitCode2],                                                 -- [BenefitCode2]
				P.[BenefitTier2],                                                 -- [BenefitTier2]
				P.[BenefitCode3],                                                 -- [BenefitCode3]
				P.[BenefitTier3],                                                 -- [BenefitTier3]
				P.[BenefitCode4],                                                 -- [BenefitCode4]
				P.[BenefitTier4],                                                 -- [BenefitTier4]
				P.[BenefitCode5],                                                 -- [BenefitCode5]
				P.[BenefitTier5],                                                 -- [BenefitTier5]
				P.[BenefitCode6],                                                 -- [BenefitCode6]
				P.[BenefitTier6],                                                 -- [BenefitTier6]
				P.[TerminationReason],                                            -- [TerminationReason]
				P.[Filler72],                                                     -- [Filler72]
				P.[ProductBAFFCode],                                              -- [ProductBAFFCode]
				P.[OptionBAFFCode],                                               -- [OptionBAFFCode]
				P.[CoverageLevelBAFFCode],                                        -- [CoverageLevelBAFFCode]
				'2',                                        						-- [AdditionalInformation]
				P.[CampusProductsID],                                             -- [CampusProductsID]
				P.[CampusOptionsID],                                              -- [CampusOptionsID]
				P.[CampuseeCoverageLevelsID],                                     -- [CampuseeCoverageLevelsID]
				P.[TableRecordIDMedical],                                         -- [TableRecordIDMedical]
				P.[TableRecordIDDental],                                          -- [TableRecordIDDental]
				P.[TableRecordIDVision],                                          -- [TableRecordIDVision]
				P.[TableRecordIDFSA],                                             -- [TableRecordIDFSA]
				P.[TableRecordIDEAP],                                             -- [TableRecordIDEAP]
				P.[TableRecordIDOther],                                           -- [TableRecordIDOther]
				P.[ProcessOrder],                                                 -- [ProcessOrder]
				P.[IncludeInFile],                                                -- [IncludeInFile]
				P.[ArchiveData],                                                  -- [ArchiveData]
				NULL,                                                           -- [ErrorFlag]
				NULL                                                            -- [ActionFlag]

		FROM 	DataOutSPLC06HCapCOBRA AS P 
				INNER JOIN (
								SELECT	t.[PersonsID]
								FROM	#Dependents AS t
								GROUP BY
										t.[PersonsID]
								HAVING	COUNT(t.[PersonsID]) > 9
							) AS D	ON	D.[PersonsID]	=	P.[PersonsID]
		WHERE	P.[mapJobsID] = @intJobsID
		AND		P.[AdditionalInformation] = '1'
		)


/************************************************************
		Insert one additional record for # of dependents > 16
************************************************************/
INSERT	INTO DataOutSPLC06HCapCOBRA
		(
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
		[EmployeeSocialSecurityNumber],
		[EmployeeLastName],
		[EmployeeFirstName],
		[EmployeeMiddleInitial],
		[EmployeeAddressLine1],
		[EmployeeAddressLine2],
		[EmployeeCity],
		[EmployeeState],
		[EmployeeZipCode],
		[EmployeeCountry],
		[PhoneNumber],
		[EmployeeDateofHire],
		[EmployeeDateofTermination],
		[Filler14],
		[EmployeeDateofBirth],
		[EmployeeGender],
		[DivisionCode],
		[BenefitEffectiveDate],
		[QualifyingEventType],
		[QualifyingEventDate],
		[CobraStartDate],
		[CobraPaidThroughDate],
		[SpouseSocialSecurityNumber],
		[SpouseLastName],
		[SpouseFirstName],
		[SpouseDateofBirth],
		[Dependant1SocialSecurityNum],
		[Dependant1LastName],
		[Dependant1FirstName],
		[Dependant1DateofBirth],
		[Dependant2SocialSecurityNum],
		[Dependant2LastName],
		[Dependant2FirstName],
		[Dependant2DateofBirth],
		[Dependant3SocialSecurityNum],
		[Dependant3LastName],
		[Dependant3FirstName],
		[Dependant3DateofBirth],
		[Dependant4SocialSecurityNum],
		[Dependant4LastName],
		[Dependant4FirstName],
		[Dependant4DateofBirth],
		[Dependant5SocialSecurityNum],
		[Dependant5LastName],
		[Dependant5FirstName],
		[Dependant5DateofBirth],
		[Dependant6SocialSecurityNum],
		[Dependant6LastName],
		[Dependant6FirstName],
		[Dependant6DateofBirth],
		[Dependant7SocialSecurityNum],
		[Dependant7LastName],
		[Dependant7FirstName],
		[Dependant7DateofBirth],
		[Dependant8SocialSecurityNum],
		[Dependant8LastName],
		[Dependant8FirstName],
		[Dependant8DateofBirth],
		[BenefitCode1],
		[BenefitTier1],
		[BenefitCode2],
		[BenefitTier2],
		[BenefitCode3],
		[BenefitTier3],
		[BenefitCode4],
		[BenefitTier4],
		[BenefitCode5],
		[BenefitTier5],
		[BenefitCode6],
		[BenefitTier6],
		[TerminationReason],
		[Filler72],
		[ProductBAFFCode],
		[OptionBAFFCode],
		[CoverageLevelBAFFCode],
		[AdditionalInformation],
		[CampusProductsID],
		[CampusOptionsID],
		[CampuseeCoverageLevelsID],
		[TableRecordIDMedical],
		[TableRecordIDDental],
		[TableRecordIDVision],
		[TableRecordIDFSA],
		[TableRecordIDEAP],
		[TableRecordIDOther],
		[ProcessOrder],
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
				P.[SubscriberMapperID],                                           -- [SubscriberMapperID]
				P.[IsSubscriber],                                                 -- [IsSubscriber]
				P.[PersonsMapperID],                                              -- [PersonsMapperID]
				P.[DependentsMapperID],                                           -- [DependentsMapperID]
				P.[MapperID],                                                     -- [MapperID]
				P.[EmployeeSocialSecurityNumber],                                 -- [EmployeeSocialSecurityNumber]
				P.[EmployeeLastName],                                             -- [EmployeeLastName]
				P.[EmployeeFirstName],                                            -- [EmployeeFirstName]
				P.[EmployeeMiddleInitial],                                        -- [EmployeeMiddleInitial]
				P.[EmployeeAddressLine1],                                         -- [EmployeeAddressLine1]
				P.[EmployeeAddressLine2],                                         -- [EmployeeAddressLine2]
				P.[EmployeeCity],                                                 -- [EmployeeCity]
				P.[EmployeeState],                                                -- [EmployeeState]
				P.[EmployeeZipCode],                                              -- [EmployeeZipCode]
				P.[EmployeeCountry],                                              -- [EmployeeCountry]
				P.[PhoneNumber],                                                  -- [PhoneNumber]
				P.[EmployeeDateofHire],                                           -- [EmployeeDateofHire]
				P.[EmployeeDateofTermination],                                    -- [EmployeeDateofTermination]
				P.[Filler14],                                                     -- [Filler14]
				P.[EmployeeDateofBirth],                                          -- [EmployeeDateofBirth]
				P.[EmployeeGender],                                               -- [EmployeeGender]
				P.[DivisionCode],                                                 -- [DivisionCode]
				P.[BenefitEffectiveDate],                                         -- [BenefitEffectiveDate]
				P.[QualifyingEventType],                                          -- [QualifyingEventType]
				P.[QualifyingEventDate],                                          -- [QualifyingEventDate]
				P.[CobraStartDate],                                               -- [CobraStartDate]
				P.[CobraPaidThroughDate],                                         -- [CobraPaidThroughDate]
				P.[SpouseSocialSecurityNumber],                                   -- [SpouseSocialSecurityNumber]
				P.[SpouseLastName],                                               -- [SpouseLastName]
				P.[SpouseFirstName],                                              -- [SpouseFirstName]
				P.[SpouseDateofBirth],                                            -- [SpouseDateofBirth]
				P.[Dependant1SocialSecurityNum],                                  -- [Dependant1SocialSecurityNum]
				P.[Dependant1LastName],                                           -- [Dependant1LastName]
				P.[Dependant1FirstName],                                          -- [Dependant1FirstName]
				P.[Dependant1DateofBirth],                                        -- [Dependant1DateofBirth]
				P.[Dependant2SocialSecurityNum],                                  -- [Dependant2SocialSecurityNum]
				P.[Dependant2LastName],                                           -- [Dependant2LastName]
				P.[Dependant2FirstName],                                          -- [Dependant2FirstName]
				P.[Dependant2DateofBirth],                                        -- [Dependant2DateofBirth]
				P.[Dependant3SocialSecurityNum],                                  -- [Dependant3SocialSecurityNum]
				P.[Dependant3LastName],                                           -- [Dependant3LastName]
				P.[Dependant3FirstName],                                          -- [Dependant3FirstName]
				P.[Dependant3DateofBirth],                                        -- [Dependant3DateofBirth]
				P.[Dependant4SocialSecurityNum],                                  -- [Dependant4SocialSecurityNum]
				P.[Dependant4LastName],                                           -- [Dependant4LastName]
				P.[Dependant4FirstName],                                          -- [Dependant4FirstName]
				P.[Dependant4DateofBirth],                                        -- [Dependant4DateofBirth]
				P.[Dependant5SocialSecurityNum],                                  -- [Dependant5SocialSecurityNum]
				P.[Dependant5LastName],                                           -- [Dependant5LastName]
				P.[Dependant5FirstName],                                          -- [Dependant5FirstName]
				P.[Dependant5DateofBirth],                                        -- [Dependant5DateofBirth]
				P.[Dependant6SocialSecurityNum],                                  -- [Dependant6SocialSecurityNum]
				P.[Dependant6LastName],                                           -- [Dependant6LastName]
				P.[Dependant6FirstName],                                          -- [Dependant6FirstName]
				P.[Dependant6DateofBirth],                                        -- [Dependant6DateofBirth]
				P.[Dependant7SocialSecurityNum],                                  -- [Dependant7SocialSecurityNum]
				P.[Dependant7LastName],                                           -- [Dependant7LastName]
				P.[Dependant7FirstName],                                          -- [Dependant7FirstName]
				P.[Dependant7DateofBirth],                                        -- [Dependant7DateofBirth]
				P.[Dependant8SocialSecurityNum],                                  -- [Dependant8SocialSecurityNum]
				P.[Dependant8LastName],                                           -- [Dependant8LastName]
				P.[Dependant8FirstName],                                          -- [Dependant8FirstName]
				P.[Dependant8DateofBirth],                                        -- [Dependant8DateofBirth]
				P.[BenefitCode1],                                                 -- [BenefitCode1]
				P.[BenefitTier1],                                                 -- [BenefitTier1]
				P.[BenefitCode2],                                                 -- [BenefitCode2]
				P.[BenefitTier2],                                                 -- [BenefitTier2]
				P.[BenefitCode3],                                                 -- [BenefitCode3]
				P.[BenefitTier3],                                                 -- [BenefitTier3]
				P.[BenefitCode4],                                                 -- [BenefitCode4]
				P.[BenefitTier4],                                                 -- [BenefitTier4]
				P.[BenefitCode5],                            -- [BenefitCode5]
				P.[BenefitTier5],                                                 -- [BenefitTier5]
				P.[BenefitCode6],                                                 -- [BenefitCode6]
				P.[BenefitTier6],                                                 -- [BenefitTier6]
				P.[TerminationReason],                                            -- [TerminationReason]
				P.[Filler72],                                                     -- [Filler72]
				P.[ProductBAFFCode],                                              -- [ProductBAFFCode]
				P.[OptionBAFFCode],                                               -- [OptionBAFFCode]
				P.[CoverageLevelBAFFCode],                                        -- [CoverageLevelBAFFCode]
				'3',                                        						-- [AdditionalInformation]
				P.[CampusProductsID],                                             -- [CampusProductsID]
				P.[CampusOptionsID],                                              -- [CampusOptionsID]
				P.[CampuseeCoverageLevelsID],                                     -- [CampuseeCoverageLevelsID]
				P.[TableRecordIDMedical],                                         -- [TableRecordIDMedical]
				P.[TableRecordIDDental],                                          -- [TableRecordIDDental]
				P.[TableRecordIDVision],                                          -- [TableRecordIDVision]
				P.[TableRecordIDFSA],                                             -- [TableRecordIDFSA]
				P.[TableRecordIDEAP],                                             -- [TableRecordIDEAP]
				P.[TableRecordIDOther],                                           -- [TableRecordIDOther]
				P.[ProcessOrder],                                                 -- [ProcessOrder]
				P.[IncludeInFile],                                                -- [IncludeInFile]
				P.[ArchiveData],                                                  -- [ArchiveData]
				NULL,                                                           -- [ErrorFlag]
				NULL                                                            -- [ActionFlag]

		FROM 	DataOutSPLC06HCapCOBRA AS P 
				INNER JOIN (
								SELECT	t.[PersonsID]
								FROM	#Dependents AS t
								GROUP BY
										t.[PersonsID]
								HAVING	COUNT(t.[PersonsID]) > 17
							) AS D	ON	D.[PersonsID]	=	P.[PersonsID]
		WHERE	P.[mapJobsID] = @intJobsID
		AND		P.[AdditionalInformation] = '1'
		)


-- Loop through records and set the Sort Order
declare @i int

set @i = 1

while @i <= 19
	begin
		update 	t
		set 	DepOrder = @i
		from 	#Dependents t
				join (
						select 	t.PersonsID, 
								'MinDependentsID' = min(t.DependentsID)
						from 	#Dependents t
						where 	t.DepOrder is null
						and		t.IsSpouse = 0
						group by 
								t.PersonsID
						) AS a	on 	t.PersonsID 	= 	a.PersonsID
								and t.DependentsID 	= 	a.MinDependentsID
		set @i = @i +1
	end


-- UPDATE the Dependent Fields with the SPOUSE data in the #Dependents temp table.
UPDATE 	DO
SET	
		[SpouseSocialSecurityNumber] 	= 	t_spouse.DepSSN,
		[SpouseLastName]				= 	t_spouse.DepLastName,
		[SpouseFirstName]				= 	t_spouse.DepFirstName,
		[SpouseDateofBirth]				= 	t_spouse.DepDateOfBirth
from 	DataOutSPLC06HCapCOBRA DO
		left outer join #Dependents t_spouse	on 	DO.PersonsID 		= 	t_spouse.PersonsID
												and t_spouse.IsSpouse 	= 	1
WHERE 	DO.mapJobsID = @intJobsID
AND		DO.[AdditionalInformation] = '1'


-- UPDATE the Dependent Fields with the NON-SPOUSE data in the #Dependents temp table.
--	Dep 2 - 9
UPDATE 	DO
SET	
		[Dependant1SocialSecurityNum] 	= t1.DepSSN,
		[Dependant1LastName]			= t1.DepLastName,
		[Dependant1FirstName]			= t1.DepFirstName,
		[Dependant1DateofBirth]			= t1.DepDateOfBirth,
		[Dependant2SocialSecurityNum] 	= t2.DepSSN,
		[Dependant2LastName]			= t2.DepLastName,
		[Dependant2FirstName]			= t2.DepFirstName,
		[Dependant2DateofBirth]			= t2.DepDateOfBirth,
		[Dependant3SocialSecurityNum] 	= t3.DepSSN,
		[Dependant3LastName]			= t3.DepLastName,
		[Dependant3FirstName]			= t3.DepFirstName,
		[Dependant3DateofBirth]			= t3.DepDateOfBirth,
		[Dependant4SocialSecurityNum] 	= t4.DepSSN,
		[Dependant4LastName]			= t4.DepLastName,
		[Dependant4FirstName]			= t4.DepFirstName,
		[Dependant4DateofBirth]			= t4.DepDateOfBirth,
		[Dependant5SocialSecurityNum] 	= t5.DepSSN,
		[Dependant5LastName]			= t5.DepLastName,
		[Dependant5FirstName]			= t5.DepFirstName,
		[Dependant5DateofBirth]			= t5.DepDateOfBirth,
		[Dependant6SocialSecurityNum] 	= t6.DepSSN,
		[Dependant6LastName]			= t6.DepLastName,
		[Dependant6FirstName]			= t6.DepFirstName,
		[Dependant6DateofBirth]			= t6.DepDateOfBirth,
		[Dependant7SocialSecurityNum] 	= t7.DepSSN,
		[Dependant7LastName]			= t7.DepLastName,
		[Dependant7FirstName]			= t7.DepFirstName,
		[Dependant7DateofBirth]			= t7.DepDateOfBirth,
		[Dependant8SocialSecurityNum] 	= t8.DepSSN,
		[Dependant8LastName]			= t8.DepLastName,
		[Dependant8FirstName]			= t8.DepFirstName,
		[Dependant8DateofBirth]			= t8.DepDateOfBirth
from 	DataOutSPLC06HCapCOBRA DO
		left outer join #Dependents t1	on 	DO.PersonsID 	= 	t1.PersonsID
										and t1.DepOrder 	= 	1
		left outer join #Dependents t2	on 	DO.PersonsID 	= 	t2.PersonsID
										and t2.DepOrder 	= 	2
		left outer join #Dependents t3	on 	DO.PersonsID 	= 	t3.PersonsID
										and t3.DepOrder 	= 	3
		left outer join #Dependents t4	on 	DO.PersonsID 	= 	t4.PersonsID
										and t4.DepOrder 	= 	4
		left outer join #Dependents t5	on 	DO.PersonsID 	= 	t5.PersonsID
										and t5.DepOrder 	= 	5
		left outer join #Dependents t6	on 	DO.PersonsID 	= 	t6.PersonsID
										and t6.DepOrder 	= 	6
		left outer join #Dependents t7	on 	DO.PersonsID 	= 	t7.PersonsID
										and t7.DepOrder 	= 	7
		left outer join #Dependents t8	on 	DO.PersonsID 	= 	t8.PersonsID
										and t8.DepOrder 	= 	8
WHERE 	DO.[mapJobsID] = @intJobsID
AND		DO.[AdditionalInformation] = '1'
	

-- UPDATE the Dependent Fields with the NON-SPOUSE data in the #Dependents temp table.
--	Dep 10 - 17
UPDATE 	DO
SET	
		[Dependant1SocialSecurityNum] 	= t10.DepSSN,
		[Dependant1LastName]			= t10.DepLastName,
		[Dependant1FirstName]			= t10.DepFirstName,
		[Dependant1DateofBirth]			= t10.DepDateOfBirth,
		[Dependant2SocialSecurityNum] 	= t11.DepSSN,
		[Dependant2LastName]			= t11.DepLastName,
		[Dependant2FirstName]			= t11.DepFirstName,
		[Dependant2DateofBirth]			= t11.DepDateOfBirth,
		[Dependant3SocialSecurityNum] 	= t12.DepSSN,
		[Dependant3LastName]			= t12.DepLastName,
		[Dependant3FirstName]			= t12.DepFirstName,
		[Dependant3DateofBirth]			= t12.DepDateOfBirth,
		[Dependant4SocialSecurityNum] 	= t13.DepSSN,
		[Dependant4LastName]			= t13.DepLastName,
		[Dependant4FirstName]			= t13.DepFirstName,
		[Dependant4DateofBirth]			= t13.DepDateOfBirth,
		[Dependant5SocialSecurityNum] 	= t14.DepSSN,
		[Dependant5LastName]			= t14.DepLastName,
		[Dependant5FirstName]			= t14.DepFirstName,
		[Dependant5DateofBirth]			= t14.DepDateOfBirth,
		[Dependant6SocialSecurityNum] 	= t15.DepSSN,
		[Dependant6LastName]			= t15.DepLastName,
		[Dependant6FirstName]			= t15.DepFirstName,
		[Dependant6DateofBirth]			= t15.DepDateOfBirth,
		[Dependant7SocialSecurityNum] 	= t16.DepSSN,
		[Dependant7LastName]			= t16.DepLastName,
		[Dependant7FirstName]			= t16.DepFirstName,
		[Dependant7DateofBirth]			= t16.DepDateOfBirth,
		[Dependant8SocialSecurityNum] 	= t17.DepSSN,
		[Dependant8LastName]			= t17.DepLastName,
		[Dependant8FirstName]			= t17.DepFirstName,
		[Dependant8DateofBirth]			= t17.DepDateOfBirth
from 	DataOutSPLC06HCapCOBRA DO
		left outer join #Dependents t10	on 	DO.PersonsID 	= 	t10.PersonsID
										and t10.DepOrder 	= 	9
		left outer join #Dependents t11	on 	DO.PersonsID 	= 	t11.PersonsID
										and t11.DepOrder 	= 	10
		left outer join #Dependents t12	on 	DO.PersonsID 	= 	t12.PersonsID
										and t12.DepOrder 	= 	11
		left outer join #Dependents t13	on 	DO.PersonsID 	= 	t13.PersonsID
										and t13.DepOrder 	= 	12
		left outer join #Dependents t14	on 	DO.PersonsID 	= 	t14.PersonsID
										and t14.DepOrder 	= 	13
		left outer join #Dependents t15	on 	DO.PersonsID 	= 	t15.PersonsID
										and t15.DepOrder 	= 	14
		left outer join #Dependents t16	on 	DO.PersonsID 	= 	t16.PersonsID
										and t16.DepOrder 	= 	15
		left outer join #Dependents t17	on 	DO.PersonsID 	= 	t17.PersonsID
										and t17.DepOrder 	= 	16
WHERE 	DO.[mapJobsID] = @intJobsID
AND		DO.[AdditionalInformation] = '2'
	

-- UPDATE the Dependent Fields with the NON-SPOUSE data in the #Dependents temp table.
--	Dep 18 - 20
UPDATE 	DO
SET	
		[Dependant1SocialSecurityNum] 	= t18.DepSSN,
		[Dependant1LastName]			= t18.DepLastName,
		[Dependant1FirstName]			= t18.DepFirstName,
		[Dependant1DateofBirth]			= t18.DepDateOfBirth,
		[Dependant2SocialSecurityNum] 	= t19.DepSSN,
		[Dependant2LastName]			= t19.DepLastName,
		[Dependant2FirstName]			= t19.DepFirstName,
		[Dependant2DateofBirth]			= t19.DepDateOfBirth,
		[Dependant3SocialSecurityNum] 	= t20.DepSSN,
		[Dependant3LastName]			= t20.DepLastName,
		[Dependant3FirstName]			= t20.DepFirstName,
		[Dependant3DateofBirth]			= t20.DepDateOfBirth
from 	DataOutSPLC06HCapCOBRA DO
		left outer join #Dependents t18	on 	DO.PersonsID 	= 	t18.PersonsID
										and t18.DepOrder 	= 	17
		left outer join #Dependents t19	on 	DO.PersonsID 	= 	t19.PersonsID
										and t19.DepOrder 	= 	18
		left outer join #Dependents t20	on 	DO.PersonsID 	= 	t20.PersonsID
										and t20.DepOrder 	= 	19
WHERE 	DO.[mapJobsID] = @intJobsID
AND		DO.[AdditionalInformation] = '3'
	

/***********************************************************
		UPDATE THE CAMPUS with People that have been sent to COBRA
		Do Not Update the Campus if We are in TEST MODE
***********************************************************/
DECLARE	@iTableRecordID	int

IF @intTestMode = 0
	BEGIN
		DECLARE CobraUpdate CURSOR FAST_FORWARD FOR

		SELECT 	DISTINCT
				PDCC.[TableRecordID]
		FROM 	#Dependents AS D
				INNER JOIN PersonDependentCobraCoverage45 AS PDCC 	ON 	PDCC.[PersonsID] 		= 	D.[PersonsID]
																	AND	PDCC.[DependentsID] 	= 	D.[DependentsID]

		WHERE 	PDCC.[mapJobsID] = @intJobsID

		OPEN CobraUpdate

		FETCH NEXT FROM CobraUpdate INTO @iTableRecordID

		WHILE @@FETCH_STATUS = 0
			BEGIN
				--Check to see if there is a Medical Record
				IF @iTableRecordID IS NOT NULL
					BEGIN
						SET @varSQL = 
							'
							UPDATE	[PersonDependentCobraCoverage] 
							SET 	[SendStatusFlag] 	= 	1, 
									[SendToCobraDate] 	= 	''' + CAST(GetDate() as varchar) + ''',
									[AuditLogonID] 		= 	-99 
							WHERE 	[TableRecordID] 	= 	' + CAST(@iTableRecordID as varchar)

						INSERT INTO mapExecuteStatements (mapEmployersID, mapJobsID, mapServerAddressesID, SQL, Completed) 
						VALUES (@intEmployersID, @intJobsID, @intLSServerAddressesID, @varSQL, 0)
					END

				FETCH NEXT FROM CobraUpdate INTO @iTableRecordID
			END

		CLOSE CobraUpdate

		DEALLOCATE CobraUpdate
	END


IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 13
		GOTO 	ERRORHANDLER
	END


-- clean up 
drop table #Dependents


/************************************************************
		Populate coverage data for DataOutSPLC06HCapCOBRA
		Medical
		
		Updated per TD #658
		Corrected Mapping
************************************************************/
UPDATE	DO
SET		[BenefitCode1] 	= 
			CASE OPT.[EmployerKey]
				WHEN '2' THEN
					'1384ED'
				WHEN '1' THEN
					'1384EB'		
				WHEN '4' THEN
					CASE DO.[EmployeeState]
						WHEN 'MA' THEN
							'1384EK'		
						WHEN 'GA' THEN
							'1384EM'
						WHEN 'HI' THEN
							'1384EM'
						WHEN 'NC' THEN
							'1384EM'
						WHEN 'NJ' THEN
							'1384EM'
						WHEN 'OK' THEN
							'1384EM'
						WHEN 'TX' THEN
							'1384EM'
						ELSE
							'1384EH'
					END	
				WHEN '3' THEN
					'1384EF'		
				WHEN '5' THEN
					'1384EP'									
				WHEN '6' THEN
					'KAISERHMO'
				WHEN '7' THEN
					'DEDCHOICE'																	
				WHEN '8' THEN
					'PRICHOICE'									
			END,
		[BenefitTier1] 	= 
			CASE PDCC.[eeCoverageLevelsID] 
				WHEN '1' 	THEN 'EE'
				WHEN '4' 	THEN 'EE+1'
				WHEN '15' 	THEN 'EE+1'
				WHEN '23' 	THEN 'FAM'
				WHEN '24' 	THEN 'FAM'
				WHEN '28' 	THEN 'FAM'
				WHEN '50' 	THEN 'FAM'
				ELSE CAST(PDCC.[eeCoverageLevelsID] AS VARCHAR) 
			END,
		[BenefitEffectiveDate] 	= CONVERT(VARCHAR, dbo.mapMaxDate(PC.[CoverageBeginDate], [BenefitEffectiveDate]),  1),
		[QualifyingEventType] 	= PDCC.[eeEventsID],
		[QualifyingEventDate] 	= CONVERT(VARCHAR, dbo.mapMaxDate(PDCC.[EventDate], [QualifyingEventDate]),  1)
	-- 	TD #813 (Done seperately)
	--	[TableRecordIDMedical] 	= PDCC.[TableRecordID]
FROM	DataOutSPLC06HCapCOBRA DO
		INNER JOIN PersonDependentCobraCoverage45  	AS PDCC		ON 	PDCC.[mapJobsID] 	= 	DO.[mapJobsID]
																AND PDCC.[PersonsID] 	= 	DO.[PersonsID]
		INNER JOIN PersonCoverage50 				AS PC 		ON 	PC.[mapJobsID] 		= 	PDCC.[mapJobsID]
																AND PC.[EmployersID]	= 	PDCC.[EmployersID]
																AND PC.[PersonsID] 		= 	PDCC.[PersonsID]
																AND	PC.[ProductsID]		= 	PDCC.[ProductsID]
		INNER JOIN camProducts 						PROD		ON 	PROD.[EmployersID] 	= 	PDCC.[EmployersID]
																AND PROD.[ProductsID]	= 	PDCC.[ProductsID]
																AND	PROD.[EmployerKey] 	= 	'1'				-- 1 == Medical
		INNER JOIN camOptions 						OPT 		ON 	OPT.[EmployersID] 	= 	PDCC.[EmployersID]
																AND	OPT.[ProductsID] 	= 	PDCC.[ProductsID]
																AND	OPT.[OptionsID] 	= 	PDCC.[OptionsID]
WHERE	DO.[mapJobsID] = @intJobsID


IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 8
		GOTO 	ERRORHANDLER
	END


/************************************************************
		Populate coverage data for DataOutSPLC06HCapCOBRA
		Dental
************************************************************/
UPDATE	DO
SET		[BenefitCode2] 		= 'DENPPO',
		[BenefitTier2] 		= 
			CASE PDCC.[eeCoverageLevelsID] 
				WHEN '1' 	THEN 'EE'
				WHEN '4' 	THEN 'EE+1'
				WHEN '15' 	THEN 'EE+1'
				WHEN '23' 	THEN 'FAM'
				WHEN '24' 	THEN 'FAM'
				WHEN '28' 	THEN 'FAM'
				WHEN '50' 	THEN 'FAM'
				ELSE CAST(PDCC.[eeCoverageLevelsID] AS VARCHAR) 
			END,
		[BenefitEffectiveDate] 	= CONVERT(VARCHAR, dbo.mapMaxDate(PC.[CoverageBeginDate], [BenefitEffectiveDate]),  1),
		[QualifyingEventType] 	= PDCC.[eeEventsID],
		[QualifyingEventDate] 	= CONVERT(VARCHAR, dbo.mapMaxDate(PDCC.[EventDate], [QualifyingEventDate]),  1)
	-- 	TD #813 (Done seperately)		
	--	[TableRecordIDDental] 	= PDCC.[TableRecordID]
FROM	DataOutSPLC06HCapCOBRA DO
		INNER JOIN PersonDependentCobraCoverage45  	AS PDCC		ON 	PDCC.[mapJobsID] 	= 	DO.[mapJobsID]
																AND PDCC.[PersonsID] 	= 	DO.[PersonsID]
		INNER JOIN PersonCoverage50 				AS PC 		ON 	PC.[mapJobsID] 		= 	PDCC.[mapJobsID]
																AND PC.[EmployersID]	= 	PDCC.[EmployersID]
																AND PC.[PersonsID] 		= 	PDCC.[PersonsID]
																AND	PC.[ProductsID]		= 	PDCC.[ProductsID]
		INNER JOIN camProducts 						PROD		ON 	PROD.[EmployersID] 	= 	PDCC.[EmployersID]
																AND PROD.[ProductsID]	= 	PDCC.[ProductsID]
																AND	PROD.[EmployerKey] 	= 	'2'				-- 2 == Dental
		INNER JOIN camOptions 						OPT 		ON 	OPT.[EmployersID] 	= 	PDCC.[EmployersID]
																AND	OPT.[ProductsID] 	= 	PDCC.[ProductsID]
																AND	OPT.[OptionsID] 	= 	PDCC.[OptionsID]
WHERE	DO.[mapJobsID] = @intJobsID


IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 9
		GOTO 	ERRORHANDLER
	END


/************************************************************
		Populate coverage data for DataOutSPLC06HCapCOBRA
		Vision
************************************************************/
UPDATE	DO
SET		[BenefitCode3] 		= 'VSP',
		[BenefitTier3] 		= 
			CASE PDCC.[eeCoverageLevelsID] 
				WHEN '1' 	THEN 'EE'
				WHEN '4' 	THEN 'EE+1'
				WHEN '15' 	THEN 'EE+1'
				WHEN '23' 	THEN 'FAM'
				WHEN '24' 	THEN 'FAM'
				WHEN '28' 	THEN 'FAM'
				WHEN '50' 	THEN 'FAM'
				ELSE CAST(PDCC.[eeCoverageLevelsID] AS VARCHAR) 
			END,
		[BenefitEffectiveDate] 	= CONVERT(VARCHAR, dbo.mapMaxDate(PC.[CoverageBeginDate], [BenefitEffectiveDate]),  1),
		[QualifyingEventType] 	= PDCC.[eeEventsID],
		[QualifyingEventDate] 	= CONVERT(VARCHAR, dbo.mapMaxDate(PDCC.[EventDate], [QualifyingEventDate]),  1)
		-- 	TD #813 (Done seperately)
--		[TableRecordIDVision] 	= PDCC.[TableRecordID]
FROM	DataOutSPLC06HCapCOBRA DO
		INNER JOIN PersonDependentCobraCoverage45  	AS PDCC		ON 	PDCC.[mapJobsID] 	= 	DO.[mapJobsID]
																AND PDCC.[PersonsID] 	= 	DO.[PersonsID]
		INNER JOIN PersonCoverage50 				AS PC 		ON 	PC.[mapJobsID] 		= 	PDCC.[mapJobsID]
																AND PC.[EmployersID]	= 	PDCC.[EmployersID]
																AND PC.[PersonsID] 		= 	PDCC.[PersonsID]
																AND	PC.[ProductsID]		= 	PDCC.[ProductsID]
		INNER JOIN camProducts 						PROD		ON 	PROD.[EmployersID] 	= 	PDCC.[EmployersID]
																AND PROD.[ProductsID]	= 	PDCC.[ProductsID]
																AND	PROD.[EmployerKey] 	= 	'3'				-- 3 == Vision
		INNER JOIN camOptions 						OPT 		ON 	OPT.[EmployersID] 	= 	PDCC.[EmployersID]
																AND	OPT.[ProductsID] 	= 	PDCC.[ProductsID]
																AND	OPT.[OptionsID] 	= 	PDCC.[OptionsID]
WHERE	DO.[mapJobsID] 	= 	@intJobsID


IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 10
		GOTO 	ERRORHANDLER
	END


/************************************************************
		Populate coverage data for DataOutSPLC06HCapCOBRA
		FSA
************************************************************/
UPDATE	DO
SET		[BenefitCode4] 		= 'HC',
		[BenefitTier4] 		= 
		CASE PDCC.[eeCoverageLevelsID] 
			WHEN '1' 	THEN 'EE'
			WHEN '4' 	THEN 'EE+1'
			WHEN '15' 	THEN 'EE+1'
			WHEN '23' 	THEN 'FAM'
			WHEN '24' 	THEN 'FAM'
			WHEN '28' 	THEN 'FAM'
			WHEN '50' 	THEN 'FAM'
			ELSE CAST(PDCC.[eeCoverageLevelsID] AS VARCHAR) 
		END,
		[BenefitEffectiveDate] 	= CONVERT(VARCHAR, dbo.mapMaxDate(PC.[CoverageBeginDate], [BenefitEffectiveDate]),  1),
		[QualifyingEventType] 	= PDCC.[eeEventsID],
		[QualifyingEventDate] 	= CONVERT(VARCHAR, dbo.mapMaxDate(PDCC.[EventDate], [QualifyingEventDate]),  1),
		[TableRecordIDFSA] 	= PDCC.[TableRecordID]
FROM	DataOutSPLC06HCapCOBRA DO
		INNER JOIN PersonDependentCobraCoverage45  	AS PDCC		ON 	PDCC.[mapJobsID] 	= 	DO.[mapJobsID]
																AND PDCC.[PersonsID] 	= 	DO.[PersonsID]
		INNER JOIN PersonCoverage50 				AS PC 		ON 	PC.[mapJobsID] 		= 	PDCC.[mapJobsID]
																AND PC.[EmployersID]	= 	PDCC.[EmployersID]
																AND PC.[PersonsID] 		= 	PDCC.[PersonsID]
																AND	PC.[ProductsID]		= 	PDCC.[ProductsID]
		INNER JOIN camProducts 						PROD		ON 	PROD.[EmployersID] 	= 	PDCC.[EmployersID]
																AND PROD.[ProductsID]	= 	PDCC.[ProductsID]
																AND	PROD.[EmployerKey] 	= 	'19'				-- 19 == FSA
		INNER JOIN camOptions 						OPT 		ON 	OPT.[EmployersID] 	= 	PDCC.[EmployersID]
																AND	OPT.[ProductsID] 	= 	PDCC.[ProductsID]
																AND	OPT.[OptionsID] 	= 	PDCC.[OptionsID]
WHERE	DO.[mapJobsID] 	= 	@intJobsID


IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 11
		GOTO 	ERRORHANDLER
	END

	
/************************************************************
		TD #813	
		Populate TableRecordIDMedical for Subscriber
************************************************************/
UPDATE	DO
SET		[TableRecordIDMedical] 	= PDCC.[TableRecordID]
FROM	DataOutSPLC06HCapCOBRA DO
		INNER JOIN PersonDependentCobraCoverage45  	AS PDCC		ON 	PDCC.[mapJobsID] 	= 	DO.[mapJobsID]
																AND PDCC.[PersonsID] 	= 	DO.[PersonsID]
																AND	PDCC.[DependentsID]	IS NULL
		INNER JOIN PersonCoverage50 				AS PC 		ON 	PC.[mapJobsID] 		= 	PDCC.[mapJobsID]
																AND PC.[EmployersID]	= 	PDCC.[EmployersID]
																AND PC.[PersonsID] 		= 	PDCC.[PersonsID]
																AND	PC.[ProductsID]		= 	PDCC.[ProductsID]
		INNER JOIN camProducts 						PROD		ON 	PROD.[EmployersID] 	= 	PDCC.[EmployersID]
																AND PROD.[ProductsID]	= 	PDCC.[ProductsID]
																AND	PROD.[EmployerKey] 	= 	'1'				-- 1 == Medical
		INNER JOIN camOptions 						OPT 		ON 	OPT.[EmployersID] 	= 	PDCC.[EmployersID]
																AND	OPT.[ProductsID] 	= 	PDCC.[ProductsID]
																AND	OPT.[OptionsID] 	= 	PDCC.[OptionsID]
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[SubscriberMapperID] IS NOT NULL


/************************************************************
		TD #813	
		Populate TableRecordIDDental for Subscriber
************************************************************/
UPDATE	DO
SET		[TableRecordIDDental] 	= PDCC.[TableRecordID]
FROM	DataOutSPLC06HCapCOBRA DO
		INNER JOIN PersonDependentCobraCoverage45  	AS PDCC		ON 	PDCC.[mapJobsID] 	= 	DO.[mapJobsID]
																AND PDCC.[PersonsID] 	= 	DO.[PersonsID]
																AND	PDCC.[DependentsID]	IS NULL
		INNER JOIN PersonCoverage50 				AS PC 		ON 	PC.[mapJobsID] 		= 	PDCC.[mapJobsID]
																AND PC.[EmployersID]	= 	PDCC.[EmployersID]
																AND PC.[PersonsID] 		= 	PDCC.[PersonsID]
																AND	PC.[ProductsID]		= 	PDCC.[ProductsID]
		INNER JOIN camProducts 						PROD		ON 	PROD.[EmployersID] 	= 	PDCC.[EmployersID]
																AND PROD.[ProductsID]	= 	PDCC.[ProductsID]
																AND	PROD.[EmployerKey] 	= 	'2'				-- 2 == Dental
		INNER JOIN camOptions 						OPT 		ON 	OPT.[EmployersID] 	= 	PDCC.[EmployersID]
																AND	OPT.[ProductsID] 	= 	PDCC.[ProductsID]
																AND	OPT.[OptionsID] 	= 	PDCC.[OptionsID]
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[SubscriberMapperID] IS NOT NULL


/************************************************************
		TD #813	
		Populate TableRecordIDVision for Subscriber
************************************************************/
UPDATE	DO
SET		[TableRecordIDVision] 	= PDCC.[TableRecordID]
FROM	DataOutSPLC06HCapCOBRA DO
		INNER JOIN PersonDependentCobraCoverage45  	AS PDCC		ON 	PDCC.[mapJobsID] 	= 	DO.[mapJobsID]
																AND PDCC.[PersonsID] 	= 	DO.[PersonsID]
																AND	PDCC.[DependentsID]	IS NULL
		INNER JOIN PersonCoverage50 				AS PC 		ON 	PC.[mapJobsID] 		= 	PDCC.[mapJobsID]
																AND PC.[EmployersID]	= 	PDCC.[EmployersID]
																AND PC.[PersonsID] 		= 	PDCC.[PersonsID]
																AND	PC.[ProductsID]		= 	PDCC.[ProductsID]
		INNER JOIN camProducts 						PROD		ON 	PROD.[EmployersID] 	= 	PDCC.[EmployersID]
																AND PROD.[ProductsID]	= 	PDCC.[ProductsID]
																AND	PROD.[EmployerKey] 	= 	'3'				-- 3 == Vision
		INNER JOIN camOptions 						OPT 		ON 	OPT.[EmployersID] 	= 	PDCC.[EmployersID]
																AND	OPT.[ProductsID] 	= 	PDCC.[ProductsID]
																AND	OPT.[OptionsID] 	= 	PDCC.[OptionsID]
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[SubscriberMapperID] IS NOT NULL


/************************************************************
	Update event type to HCAP code.
************************************************************/
UPDATE	DO
SET		[QualifyingEventType] 	= 
			CASE [QualifyingEventType]
				WHEN '17' THEN '100'
				WHEN '18' THEN '100'
				WHEN '37' THEN '100'
				WHEN '11' THEN '101'
				WHEN '15' THEN '102'
				WHEN '16' THEN '102'
				WHEN '36' THEN '104'
			END
FROM	DataOutSPLC06HCapCOBRA DO
WHERE	DO.[mapJobsID] 	= @intJobsID

IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 12
		GOTO 	ERRORHANDLER
	END


RETURN


ERRORHANDLER:
	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 	THEN 'Error There was a Problem Deleting data from DataOutSPLC06HCapCOBRA.'
			WHEN 2 	THEN 'Error There was a Problem Inserting data into DataOutSPLC06HCapCOBRA (Termination).'
			WHEN 3 	THEN 'Error There was a Problem Deleting data from DataOutSPLC06HCapCOBRA.'
			WHEN 2 	THEN 'Error There was a Problem Inserting data into DataOutSPLC06HCapCOBRA (Termination).'
			WHEN 5 	THEN 'Error There was a Problem Inserting data into DataOutSPLC06HCapCOBRA (Non Term).'
			WHEN 6 	THEN 'Error There was a Problem Inserting data into DataOutSPLC06HCapCOBRA.(InEligible)'
			WHEN 7 	THEN 'Error There was a Problem Inserting data into  DataOutSPLC06HCapCOBRA (Entitlement to Medicare).'
			WHEN 8 	THEN 'Error There was a Problem Populating data into DataOutSPLC06HCapCOBRA (Medical).'
			WHEN 9 	THEN 'Error There was a Problem Populating data into DataOutSPLC06HCapCOBRA (Dental).'
			WHEN 10	THEN 'Error There was a Problem Populating data into DataOutSPLC06HCapCOBRA (Vision).'
			WHEN 11	THEN 'Error There was a Problem Populating data into DataOutSPLC06HCapCOBRA (FSA).'
			WHEN 12	THEN 'Error There was a Problem Updating HCAP EventType code in DataOutSPLC06HCapCOBRA.'
			WHEN 13	THEN 'Error There was a Problem Creating mapExecuteStatements.'
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
