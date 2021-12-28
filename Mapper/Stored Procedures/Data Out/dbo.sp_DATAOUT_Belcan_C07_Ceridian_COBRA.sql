create procedure stage.sp_DATAOUT_Belcan_C07_Ceridian_COBRA 
						(	
							@intEmployersID 	as int,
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

Authors	:	Thuy Bui			08/30/2004

History:	Thuy Bui			08/30/2004	Created

			Richard W Collins	09/08/2004	Logic added per TD #1525.  MultiBenTerm = 'N' when only one coverage end date 
											is present.

			Richard W Collins	09/22/2004	Modified per ISD Revision 2004.02

			Thuy Bui			10/01/2004	Version 2004.04
											If the Event Date is 1 day later than the Coverage End Date, 
											then set to the Coverage End Date, else set to Event Date.

												Per Nuchada:
												For eeEventsID = 69, we only send dependent as Participant
												I found out from Ceridian today that Entitlement to Medicare is a 
												dependent event. We should not include employee record in the file. 
												The spouse should be reported as participant and the child should be 
												reported as dependent.


			Nathan Johnson		10/14/2004	Do not send any Cobra record with event date prior to 10/1/2004. TD #1525.

			Thuy Bui			11/16/2004	Nuchada Prypriroonrojn <nprypiroonrojn>, 11/15/2004: 
											I've updated the inclusion exclusion criteria in the ISD v2004.07 to:
											· If the employee has a Life Event id 65 Reduction in Hours and the benefit 
											changes to Opt-out, the employee will be reported in the Participant Record 
											and the dependent will be reported in a Dependent Record.

			Nathan Johnson		03/24/2005	Per TD #3608, the changes made on 11/16 removed code that needed to be here to handle
											certain eeEventIDs.  I have restored the original code, and added the insert statement 
											that gets Persons with eeEventsID = 65 and no COBRA record.  I will need to consult
											with Thuy on this, this may be a temporary fix.

			Nathan Johnson		03/29/2005	Modified
											For the eeEventsID=65 (reduction in hours), I removed the filter "OPT.OptOutFlag=0"
											because if the reduction in hours causes the coverage to be changed to an opt-out, 
											we want the record to be added.  (TD #3608).

			Nathan Johnson		04/01/2005	Modified
											Removed the code to error out records that have current coverage records with 
											CoverageEndDate=NULL, because if they moved to Opt-Out, we don't want to error
											the record out.  (TD#3608).

			Thuy Bui			08/03/2005	Added eeEventsID = 67
			
			Thuy Bui			08/11/2005	If the employee has a single coverage level, then do not send dependent records.
											Per conversation w/ Yogesh, if the dep has coverage, he/she will be added to the
											COBRA for termination event. We might need to check all COBRA feed for this!
											Remmed out code to add dependent for termination event (36).
											
			Richard W Collins	11/07/2008	TD #3200 (BAEDI) and ITG #93529
											Fixed bug in DependentCoverageCoverage records where joins to PDCC were not 
											made with Dependents table
Notes:		
*******************************************************************/

DECLARE	@intError		int
DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)

DECLARE @varSQL 		varchar(1000)


/*
	DECLARE @intEmployersID 	as int
	DECLARE	@intJobsID 			as int
	DECLARE	@intFileLoadLogID	as int
	
	SET @intEmployersID 		= 26
	SET @intJobsID 				= 524
	SET @intFileLoadLogID 		= -1
*/

SET NOCOUNT ON


--Purge the data for the load
-- Participant Table
DELETE
FROM	DataOutBelcanCeridianCobraParticipant
WHERE	mapJobsID = @intJobsID


IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 1
		GOTO 	ERRORHANDLER
	END


/************************************************************
		Insert the PERSON Data into  -- DataOutBelcanCeridianCobraParticipant --
		
		Add all PERSONS with a Termination Date into the Participant Record
		who have a record in the Cobra Table and are Terminated
		(eeEventID = 36)
************************************************************/
INSERT	INTO DataOutBelcanCeridianCobraParticipant(
		[mapEmployersID],
		[mapJobsID],
		[mapFileLoadLogID],
		--[RecordID],
		[PersonsID],
		[PersonsMapperID],
		[DependentsMapperID],
		[MapperID],
		[RecType],
		[EventType],
		[AcctNum],
		[DivCode],
		-- [UnitCode],
		-- [FMC],
		[GroupNum],
		[EmplNum],
		[SSN],
		[ESSN],
		[Relt],
		[LName],
		[FName],
		[MI],
		[Street1],
		[Street2],
		[City],
		[State],
		[Zip],
		[Phone],
		[Sex],
		[DOB],
		[Marital],
		[QEDate],
		[QECode],
		-- [MultiBenTerm],
		-- [BenTermDt],
		-- [PaidThru],
		-- [FSAAmt],
		-- [MedCar],
		-- [MedOpt],
		-- [MedFamStat],
		-- [MedBenTerm],
		-- [DentCar],
		-- [DentOpt],
		-- [DentFamStat],
		-- [DentBenTerm],
		-- [VisCar],
		-- [VisOpt],
		-- [VisFamStat],
		-- [VisBenTerm],
		-- [MiscCar],
		-- [MiscOpt],
		-- [MiscFamStat],
		-- [HrmgBenTerm],
		-- [PresCar],
		-- [PresOpt],
		-- [PresFamStat],
		-- [PresBenTerm],
		-- [OthCar],
		-- [OthOpt],
		-- [OthFamStat],
		-- [OthBenTerm],
		-- [SPDCarr],
		-- [SPDOpt],
		-- [SPDFamStat],
		-- [SPDBenTerm],
		-- [CllCArr],
		-- [CllOpt],
		-- [CllFamStat],
		-- [CllBenTerm],
		-- [Subsid],
		-- [DtSubCvEnd],
		-- [FSABenTerm],
		-- [Filler65],
		-- [TableRecordIDMed],
		-- [TableRecordIDent],
		-- [TableRecordIDFSA],
		-- [TableRecordIDOth],
		-- [CoverageEndDate1],
		-- [CoverageEndDate2],
		-- [CoverageEndDate19],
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
				P.[MapperID],                                              -- [PersonsMapperID]
				NULL,                                           				-- [DependentsMapperID]
				P.[MapperID],                                                     -- [MapperID]
				'P',                                                      		-- [RecType]
				'N',                                                    		-- [EventType]
				'311312684',                                                      -- [AcctNum]
				RIGHT(EL.[EmployerKey], 2),                                       -- [DivCode]
				-- NULL,                                                     		-- [UnitCode]
				-- P.[FMC],                                                          -- [FMC]
				'311312684',                                                     -- [GroupNum]
				P.[EmployerKey],                                                      -- [EmplNum]
				P.[SSN],                                                          -- [SSN]
				P.[SSN],                                                         -- [ESSN]
				-1,                                                         	-- [Relt]
				P.[LastName],                                                        -- [LName]
				P.[FirstName],                                                        -- [FName]
				P.[MiddleName],                                                           -- [MI]
				P.[Address],                  -- [Street1]
				P.[Address2],                                                      -- [Street2]
				P.[City],                                                         -- [City]
				P.[State],                                                        -- [State]
				P.[Zip],                                                          -- [Zip]
				P.[HomePhone],                                                        -- [Phone]
				P.[eeGenderID],                                                          -- [Sex]
				P.[DateOfBirth],                                                          -- [DOB]
				P.[eeMaritalStatusID],                                                      -- [Marital]
--				PDCC.[EventDate],                                                       -- [QEDate]
				CASE
					WHEN PDCC.[EventDate] = DATEADD(d, 1, PDCC.[CoverageEndDate]) THEN PDCC.[CoverageEndDate]
					ELSE PDCC.[EventDate]
				END,		                                                       -- [QEDate]
				PDCC.[eeEventsID],                                                       -- [QECode]
				-- P.[MultiBenTerm],                                                 -- [MultiBenTerm]
				-- P.[BenTermDt],                                                    -- [BenTermDt]
				-- P.[PaidThru],                                                     -- [PaidThru]
				-- P.[FSAAmt],                                                       -- [FSAAmt]
				-- P.[MedCar],                                                       -- [MedCar]
				-- P.[MedOpt],                                                       -- [MedOpt]
				-- P.[MedFamStat],                                                   -- [MedFamStat]
				-- P.[MedBenTerm],                                                   -- [MedBenTerm]
				-- P.[DentCar],                                                      -- [DentCar]
				-- P.[DentOpt],                                                      -- [DentOpt]
				-- P.[DentFamStat],                                                  -- [DentFamStat]
				-- P.[DentBenTerm],                                                  -- [DentBenTerm]
				-- P.[VisCar],                                                       -- [VisCar]
				-- P.[VisOpt],                                                       -- [VisOpt]
				-- P.[VisFamStat],                                                   -- [VisFamStat]
				-- P.[VisBenTerm],                                                   -- [VisBenTerm]
				-- P.[MiscCar],                                                      -- [MiscCar]
				-- P.[MiscOpt],                                                      -- [MiscOpt]
				-- P.[MiscFamStat],                                                  -- [MiscFamStat]
				-- P.[HrmgBenTerm],                                                  -- [HrmgBenTerm]
				-- P.[PresCar],                                                      -- [PresCar]
				-- P.[PresOpt],                                                      -- [PresOpt]
				-- P.[PresFamStat],                                                  -- [PresFamStat]
				-- P.[PresBenTerm],                                                  -- [PresBenTerm]
				-- P.[OthCar],                                                       -- [OthCar]
				-- P.[OthOpt],                                                       -- [OthOpt]
				-- P.[OthFamStat],                                                   -- [OthFamStat]
				-- P.[OthBenTerm],                                                   -- [OthBenTerm]
				-- P.[SPDCarr],                                                      -- [SPDCarr]
				-- P.[SPDOpt],                                                       -- [SPDOpt]
				-- P.[SPDFamStat],                                                   -- [SPDFamStat]
				-- P.[SPDBenTerm],                                                   -- [SPDBenTerm]
				-- P.[CllCArr],             -- [CllCArr]
				-- P.[CllOpt],                                                       -- [CllOpt]
				-- P.[CllFamStat],                                                   -- [CllFamStat]
				-- P.[CllBenTerm],                                                   -- [CllBenTerm]
				-- P.[Subsid],                                                       -- [Subsid]
				-- P.[DtSubCvEnd],                                                   -- [DtSubCvEnd]
				-- P.[FSABenTerm],                                                   -- [FSABenTerm]
				-- P.[Filler65],                                                     -- [Filler65]
				-- P.[TableRecordIDMed],                                             -- [TableRecordIDMed]
				-- P.[TableRecordIDent],                                             -- [TableRecordIDent]
				-- P.[TableRecordIDFSA],                                             -- [TableRecordIDFSA]
				-- P.[TableRecordIDOth],                                             -- [TableRecordIDOth]
				-- P.[CoverageEndDate1],                                             -- [CoverageEndDate1]
				-- P.[CoverageEndDate2],                                             -- [CoverageEndDate2]
				-- P.[CoverageEndDate19],                                            -- [CoverageEndDate19]
				NULL,                                                           	-- [ErrorFlag]
				CAST(PDCC.[eeEventsID] AS varchar)                                  -- [ActionFlag]
		FROM 	Persons50 P 
				INNER JOIN PersonDependentCobraCoverage45 AS PDCC 	ON 	PDCC.[mapJobsID] 			= 	P.[mapJobsID]
																	AND	PDCC.[EmployersID]			=	P.[EmployersID]
																	AND	PDCC.[PersonsID] 			= 	P.[PersonsID]
				INNER JOIN PersonCoverage50 AS PERCOV 				ON 	PERCOV.[mapJobsID] 			= 	P.[mapJobsID]
																	AND	PERCOV.[EmployersID]		=	P.[EmployersID]
																	AND PERCOV.[PersonsID]			= 	P.[PersonsID]
																	AND	PERCOV.[ProductsID] 		= 	PDCC.[ProductsID]
																	-- TNB 20040924 CODECHANGE
																	-- We do not join on Option ID because for a class change & opt out
																	-- the option id on the COBRA table and coverage table will not match
																	-- AND	PERCOV.[OptionsID]			= 	PDCC.[OptionsID]
				INNER JOIN camProducts AS PROD 						ON 	PROD.[EmployersID]			=	PDCC.[EmployersID]
																	AND	PROD.[ProductsID]			= 	PDCC.[ProductsID]
				INNER JOIN camOptions AS OPT 						ON 	OPT.[EmployersID]			=	PDCC.[EmployersID]
																	AND OPT.[ProductsID]			= 	PDCC.[ProductsID]
																	AND	OPT.[OptionsID]				= 	PDCC.[OptionsID]
				INNER JOIN camEmployersLocation	AS EL				ON 	EL.[EmployersID]			=	P.[EmployersID]
																	AND	EL.[EmployersLocationID] 	= 	P.[EmployersLocationID]
		WHERE 	P.[mapJobsID] 				= 	@intJobsID
		AND		EL.[LocationFlag] 			= 	0									-- 	Non Test Location
		AND		PROD.[EmployerKey] 			IN 	('1', '2', '19')					--	1 == Medical, 2 == Dental, 19 == FSA
		AND		OPT.[OptOutFlag] 			= 	0
		AND		PDCC.[DependentsID] 		IS 	NULL								--	Employee
		AND		PDCC.[eeEventsID] 			=	36									-- 	36	== Status to Termination
		AND		PERCOV.[CoverageBeginDate] 	!= 	PDCC.[CoverageEndDate]
		AND 		PDCC.[EventDate] >= cast('2004-10-01' as datetime)
		)


IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 2
		GOTO 	ERRORHANDLER
	END


-- Dependent Table
DELETE
FROM	DataOutBelcanCeridianCobraDependent
WHERE	mapJobsID = @intJobsID


IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 3
		GOTO 	ERRORHANDLER
	END


/************************************************************
		Insert new DEPENDENT Data for DataOutBelcanCeridianCobraDependent 
		Add all DEPENDENT with a Termination Date into the Dependent Record
		who have a record in the Cobra Table and are Terminated (eeEventID = 36)
		Where the Employee is in the DataOutBelcanCeridianCobraParticipant
************************************************************/
INSERT	INTO DataOutBelcanCeridianCobraDependent(
		[mapEmployersID],
		[mapJobsID],
		[mapFileLoadLogID],
		--[RecordID],
		[PersonsID],
		[PersonsMapperID],
		[DependentsMapperID],
		[MapperID],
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
		[DOB],
		[Relt],
		[Sex],
		-- [MedCov],
		-- [DentCov],
		-- [VisCov],
		-- [HrngCov],
		-- [PresCov],
		-- [OthCov],
		-- [SPDCov],
		-- [CllCov],
		-- [Filler23],
		-- [TableRecordIDMed],
		-- [TableRecordIDent],
		-- [TableRecordIDFSA],
		-- [TableRecordIDOth],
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
				P.[MapperID],                                              -- [PersonsMapperID]
				D.[MapperID],                                           -- [DependentsMapperID]
				D.[MapperID],                                                     -- [MapperID]
				'D',                                                      -- [RecType]
				P.[SSN],                                                      -- [PartSSN]
				D.[SSN],                                                          -- [SSN]
				D.[LastName],                                                        -- [LName]
				D.[FirstName],                                                        -- [FName]
				D.[MiddleName],                                                           -- [MI]
				[Address] = 
					CASE D.[SameAddressAsPerson]
						WHEN 1 THEN NULL
						WHEN 0 THEN D.[Address]
					END,															-- [Street1]
				[Address2] = 
					CASE D.[SameAddressAsPerson]
						WHEN 1 THEN NULL
						WHEN 0 THEN D.[Address2]
					END,															-- [Street2]
				[City] = 
					CASE D.[SameAddressAsPerson]
						WHEN 1 THEN NULL
						WHEN 0 THEN D.[City]
					END,															-- [City]
				[State] = 
					CASE D.[SameAddressAsPerson]
						WHEN 1 THEN NULL
						WHEN 0 THEN D.[State]
					END,															-- [State]
				[Zip] = 
					CASE D.[SameAddressAsPerson]
						WHEN 1 THEN NULL
						WHEN 0 THEN D.[Zip]
					END,															-- [Zip]
				D.[DateOfBirth],                                                          -- [DOB]
				D.[eeDependentRelationID],                                                         -- [Relt]
				D.[eeGenderID],                                                          -- [Sex]
				-- P.[MedCov],                                                       -- [MedCov]
				-- P.[DentCov],                                                      -- [DentCov]
				-- P.[VisCov],                                                       -- [VisCov]
				-- P.[HrngCov],                                                      -- [HrngCov]
				-- P.[PresCov],                                                      -- [PresCov]
				-- P.[OthCov],                                                       -- [OthCov]
				-- P.[SPDCov],                                                       -- [SPDCov]
				-- P.[CllCov],                                                       -- [CllCov]
				-- P.[Filler23],                                                     -- [Filler23]
				-- P.[TableRecordIDMed],                                             -- [TableRecordIDMed]
				-- P.[TableRecordIDent],                                             -- [TableRecordIDent]
				-- P.[TableRecordIDFSA],                                             -- [TableRecordIDFSA]
				-- P.[TableRecordIDOth],                                             -- [TableRecordIDOth]
				NULL,                                                          -- [ErrorFlag]
				CAST(PDCC.[eeEventsID] AS varchar)                                  -- [ActionFlag]
		FROM 	Persons50 P 
				INNER JOIN PersonDependentCobraCoverage45 AS PDCC 	ON 	PDCC.[mapJobsID] 			= 	P.[mapJobsID]
																	AND	PDCC.[EmployersID]			=	P.[EmployersID]
																	AND	PDCC.[PersonsID] 			= 	P.[PersonsID]
																	AND	PDCC.[DependentsID] 		IS 	NOT NULL							--	Dependent
																	AND	PDCC.[eeEventsID] 			IN 	(22, 36, 67)						-- 	22	== Benefit Group Change
																																			-- 	36	== Status to Termination
																																			--	67	==	???
																	AND PDCC.[EventDate] 			>= 	cast('2004-10-01' as datetime)
				INNER JOIN PersonCoverage50 AS PERCOV 				ON 	PERCOV.[mapJobsID] 			= 	P.[mapJobsID]
																	AND	PERCOV.[EmployersID]		=	P.[EmployersID]
																	AND PERCOV.[PersonsID]			= 	P.[PersonsID]
																	AND	PERCOV.[ProductsID] 		= 	PDCC.[ProductsID]
																	-- TNB 20040924 CODECHANGE
																	-- We do not join on Option ID because for a class change & opt out
																	-- the option id on the COBRA table and coverage table will not match
																	-- AND	PERCOV.[OptionsID]			= 	PDCC.[OptionsID]
				INNER JOIN camProducts AS PROD 						ON 	PROD.[EmployersID]			=	PDCC.[EmployersID]
																	AND	PROD.[ProductsID]			= 	PDCC.[ProductsID]
																	AND	PROD.[EmployerKey] 				IN 	('1', '2', '19')					--	1 == Medical, 2 == Dental, 19 == FSA
				INNER JOIN camOptions AS OPT 						ON 	OPT.[EmployersID]			=	PDCC.[EmployersID]
																	AND OPT.[ProductsID]			= 	PDCC.[ProductsID]
																	AND	OPT.[OptionsID]				= 	PDCC.[OptionsID]
																	AND	OPT.[OptOutFlag] 			= 	0
				INNER JOIN camEmployersLocation	AS EL				ON 	EL.[EmployersID]			=	P.[EmployersID]
																	AND	EL.[EmployersLocationID] 	= 	P.[EmployersLocationID]
																	AND	EL.[LocationFlag] 			= 	0									-- 	Non Test Location
				INNER JOIN Dependents50	AS D						ON 	D.[mapJobsID]				= 	P.[mapJobsID]
																	AND	D.[EmployersID]				=	P.[EmployersID]
																	AND	D.[PersonsID]				= 	P.[PersonsID]
				INNER JOIN DependentCoverage50 AS DC 				ON	DC.[mapJobsID] 				= 	D.[mapJobsID]
																	AND	DC.[EmployersID]			=	D.[EmployersID]
																	AND	DC.[DependentsID] 			= 	D.[DependentsID]
																	AND	DC.[DependentsID] 			= 	PDCC.[DependentsID]
																	AND DC.[PersonsCoverageID]		= 	PERCOV.[PersonsCoverageID]
																	-- TNB 20050503 Removed the join on eeEventID & EventDate per meeting 
																	-- w/ Al, Sharon, & Yogesh on 5/2/2005
																	-- AND	DC.[eeEventID]				= 	PDCC.[eeEventsID]	--CCR Added More Join to force strict on same event
																	-- AND	DC.[EventDate] 				= 	PDCC.[EventDate]
																	AND	DC.[CoverageBeginDate] 		!= 	PDCC.[CoverageEndDate]
		WHERE 	P.[mapJobsID] 			= 	@intJobsID
		)
		

IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 4
		GOTO 	ERRORHANDLER
	END


/************************************************************
		Insert the PERSON Data into  -- DataOutBelcanCeridianCobraParticipant --
		
		Add all PERSONS that are not terminated into the Participant Record
		(eeEventID != 36)
************************************************************/
INSERT	INTO DataOutBelcanCeridianCobraParticipant(
		[mapEmployersID],
		[mapJobsID],
		[mapFileLoadLogID],
		--[RecordID],
		[PersonsID],
		[PersonsMapperID],
		[DependentsMapperID],
		[MapperID],
		[RecType],
		[EventType],
		[AcctNum],
		[DivCode],
		-- [UnitCode],
		-- [FMC],
		[GroupNum],
		[EmplNum],
		[SSN],
		[ESSN],
		[Relt],
		[LName],
		[FName],
		[MI],
		[Street1],
		[Street2],
		[City],
		[State],
		[Zip],
		[Phone],
		[Sex],
		[DOB],
		[Marital],
		[QEDate],
		[QECode],
		-- [MultiBenTerm],
		-- [BenTermDt],
		-- [PaidThru],
		-- [FSAAmt],
		-- [MedCar],
		-- [MedOpt],
		-- [MedFamStat],
		-- [MedBenTerm],
		-- [DentCar],
		-- [DentOpt],
		-- [DentFamStat],
		-- [DentBenTerm],
		-- [VisCar],
		-- [VisOpt],
		-- [VisFamStat],
		-- [VisBenTerm],
		-- [MiscCar],
		-- [MiscOpt],
		-- [MiscFamStat],
		-- [HrmgBenTerm],
		-- [PresCar],
		-- [PresOpt],
		-- [PresFamStat],
		-- [PresBenTerm],
		-- [OthCar],
		-- [OthOpt],
		-- [OthFamStat],
		-- [OthBenTerm],
		-- [SPDCarr],
		-- [SPDOpt],
		-- [SPDFamStat],
		-- [SPDBenTerm],
		-- [CllCArr],
		-- [CllOpt],
		-- [CllFamStat],
		-- [CllBenTerm],
		-- [Subsid],
		-- [DtSubCvEnd],
		-- [FSABenTerm],
		-- [Filler65],
		-- [TableRecordIDMed],
		-- [TableRecordIDent],
		-- [TableRecordIDFSA],
		-- [TableRecordIDOth],
		-- [CoverageEndDate1],
		-- [CoverageEndDate2],
		-- [CoverageEndDate19],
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
				P.[MapperID],                                              -- [PersonsMapperID]
				NULL,                                           				-- [DependentsMapperID]
				P.[MapperID],                                                     -- [MapperID]
				'P',                                                      		-- [RecType]
				'N',                                                    		-- [EventType]
				'311312684',                                                      -- [AcctNum]
				RIGHT(EL.[EmployerKey], 2),                                       -- [DivCode]
				-- NULL,                                                     		-- [UnitCode]
				-- P.[FMC],                                                          -- [FMC]
				'311312684',                                                     -- [GroupNum]
				P.[EmployerKey],                                                      -- [EmplNum]
				P.[SSN],                                                          -- [SSN]
				P.[SSN],                                                         -- [ESSN]
				-1,                                                         	-- [Relt]
				P.[LastName],                                                        -- [LName]
				P.[FirstName],                                                        -- [FName]
				P.[MiddleName],                                                           -- [MI]
				P.[Address],                                                      -- [Street1]
				P.[Address2],                                                      -- [Street2]
				P.[City],                                                         -- [City]
				P.[State],                                                        -- [State]
				P.[Zip],                                                          -- [Zip]
				P.[HomePhone],                                                        -- [Phone]
				P.[eeGenderID],                                                          -- [Sex]
				P.[DateOfBirth],                                                          -- [DOB]
				P.[eeMaritalStatusID],                                                      -- [Marital]
--				PDCC.[EventDate],                                                       -- [QEDate]
				CASE
					WHEN PDCC.[EventDate] = DATEADD(d, 1, PDCC.[CoverageEndDate]) THEN PDCC.[CoverageEndDate]
					ELSE PDCC.[EventDate]
				END,		                                                       -- [QEDate]
				PDCC.[eeEventsID],                                                       -- [QECode]
				-- P.[MultiBenTerm],                                -- [MultiBenTerm]
				-- P.[BenTermDt],                                                    -- [BenTermDt]
				-- P.[PaidThru],                                                     -- [PaidThru]
				-- P.[FSAAmt],                                                       -- [FSAAmt]
				-- P.[MedCar],                                                       -- [MedCar]
				-- P.[MedOpt],                                                       -- [MedOpt]
				-- P.[MedFamStat],                                                   -- [MedFamStat]
				-- P.[MedBenTerm],                                                   -- [MedBenTerm]
				-- P.[DentCar],                                                      -- [DentCar]
				-- P.[DentOpt],                                                      -- [DentOpt]
				-- P.[DentFamStat],                                                  -- [DentFamStat]
				-- P.[DentBenTerm],                                                  -- [DentBenTerm]
				-- P.[VisCar],                                                       -- [VisCar]
				-- P.[VisOpt],                                                       -- [VisOpt]
				-- P.[VisFamStat],                                                   -- [VisFamStat]
				-- P.[VisBenTerm],                                                   -- [VisBenTerm]
				-- P.[MiscCar],                                                      -- [MiscCar]
				-- P.[MiscOpt],                                                      -- [MiscOpt]
				-- P.[MiscFamStat],                                                  -- [MiscFamStat]
				-- P.[HrmgBenTerm],                                                  -- [HrmgBenTerm]
				-- P.[PresCar],                                                      -- [PresCar]
				-- P.[PresOpt],                                                      -- [PresOpt]
				-- P.[PresFamStat],                                                  -- [PresFamStat]
				-- P.[PresBenTerm],                                                  -- [PresBenTerm]
				-- P.[OthCar],                                                       -- [OthCar]
				-- P.[OthOpt],                                                       -- [OthOpt]
				-- P.[OthFamStat],                                                   -- [OthFamStat]
				-- P.[OthBenTerm],                                                   -- [OthBenTerm]
				-- P.[SPDCarr],                                                      -- [SPDCarr]
				-- P.[SPDOpt],                                                       -- [SPDOpt]
				-- P.[SPDFamStat],                                                   -- [SPDFamStat]
				-- P.[SPDBenTerm],                                                   -- [SPDBenTerm]
				-- P.[CllCArr],                                                      -- [CllCArr]
				-- P.[CllOpt],                                                       -- [CllOpt]
				-- P.[CllFamStat],                                                   -- [CllFamStat]
				-- P.[CllBenTerm],                                                   -- [CllBenTerm]
				-- P.[Subsid],                                                       -- [Subsid]
				-- P.[DtSubCvEnd],                                                   -- [DtSubCvEnd]
				-- P.[FSABenTerm],                                                   -- [FSABenTerm]
				-- P.[Filler65],                                                     -- [Filler65]
				-- P.[TableRecordIDMed],                                             -- [TableRecordIDMed]
				-- P.[TableRecordIDent],                                             -- [TableRecordIDent]
				-- P.[TableRecordIDFSA],                                             -- [TableRecordIDFSA]
				-- P.[TableRecordIDOth],                                             -- [TableRecordIDOth]
				-- P.[CoverageEndDate1],                                             -- [CoverageEndDate1]
				-- P.[CoverageEndDate2],                                             -- [CoverageEndDate2]
				-- P.[CoverageEndDate19],                                            -- [CoverageEndDate19]
				NULL,                                                           -- [ErrorFlag]
				CAST(PDCC.[eeEventsID] AS varchar)                                  -- [ActionFlag]
		FROM 	Persons50 P 
				INNER JOIN PersonDependentCobraCoverage45 AS PDCC 	ON 	PDCC.[mapJobsID] 			= 	P.[mapJobsID]
																	AND	PDCC.[EmployersID]			=	P.[EmployersID]
																	AND	PDCC.[PersonsID] 			= 	P.[PersonsID]
				INNER JOIN PersonCoverage50 AS PERCOV 				ON 	PERCOV.[mapJobsID] 			= 	P.[mapJobsID]
																	AND	PERCOV.[EmployersID]		=	P.[EmployersID]
																	AND PERCOV.[PersonsID]			= 	P.[PersonsID]
																	AND	PERCOV.[ProductsID] 		= 	PDCC.[ProductsID]
																	-- TNB 20040924 CODECHANGE
																	-- We do not join on Option ID because for a class change & opt out
																	-- the option id on the COBRA table and coverage table will not match
																	-- AND	PERCOV.[OptionsID]			= 	PDCC.[OptionsID]
				INNER JOIN camProducts AS PROD 						ON 	PROD.[EmployersID]			=	PDCC.[EmployersID]
																	AND	PROD.[ProductsID]			= 	PDCC.[ProductsID]
				INNER JOIN camOptions AS OPT 						ON 	OPT.[EmployersID]			=	PDCC.[EmployersID]
																	AND OPT.[ProductsID]			= 	PDCC.[ProductsID]
																	AND	OPT.[OptionsID]				= 	PDCC.[OptionsID]
				INNER JOIN camEmployersLocation	AS EL				ON 	EL.[EmployersID]			=	P.[EmployersID]
																	AND	EL.[EmployersLocationID] 	= 	P.[EmployersLocationID]
		WHERE 	P.[mapJobsID] 				= 	@intJobsID
		AND		EL.[LocationFlag] 			= 	0									-- 	Non Test Location
		AND		PROD.[EmployerKey] 			IN 	('1', '2', '19')					--	1 == Medical, 2 == Dental, 19 == FSA
		AND		OPT.[OptOutFlag] 			= 	0
		AND		PDCC.[DependentsID] 		IS 	NULL								--	Make sure this is only a Persons Record
		AND		PDCC.[eeEventsID] 			!=	36									-- 	36	==	Status to Termination
		AND		PERCOV.[CoverageBeginDate] 	!= 	PDCC.[CoverageEndDate]
		AND 		PDCC.[EventDate] >= cast('2004-10-01' as datetime)
		)


IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 5
		GOTO 	ERRORHANDLER
	END



/************************************************************
		Insert the PERSON Data into  -- DataOutBelcanCeridianCobraParticipant --
		
		Add all PERSONS that have (eeEventID = 65) into the Participant Record
		If the employee has a Life Event id 65 Reduction in Hours and the benefit 
		changes to Opt-out
************************************************************/
INSERT	INTO DataOutBelcanCeridianCobraParticipant(
		[mapEmployersID],
		[mapJobsID],
		[mapFileLoadLogID],
		--[RecordID],
		[PersonsID],
		[PersonsMapperID],
		[DependentsMapperID],
		[MapperID],
		[RecType],
		[EventType],
		[AcctNum],
		[DivCode],
		-- [UnitCode],
		-- [FMC],
		[GroupNum],
		[EmplNum],
		[SSN],
		[ESSN],
		[Relt],
		[LName],
		[FName],
		[MI],
		[Street1],
		[Street2],
		[City],
		[State],
		[Zip],
		[Phone],
		[Sex],
		[DOB],
		[Marital],
		[QEDate],
		[QECode],
		-- [MultiBenTerm],
		-- [BenTermDt],
		-- [PaidThru],
		-- [FSAAmt],
		-- [MedCar],
		-- [MedOpt],
		-- [MedFamStat],
		-- [MedBenTerm],
		-- [DentCar],
		-- [DentOpt],
		-- [DentFamStat],
		-- [DentBenTerm],
		-- [VisCar],
		-- [VisOpt],
		-- [VisFamStat],
		-- [VisBenTerm],
		-- [MiscCar],
		-- [MiscOpt],
		-- [MiscFamStat],
		-- [HrmgBenTerm],
		-- [PresCar],
		-- [PresOpt],
		-- [PresFamStat],
		-- [PresBenTerm],
		-- [OthCar],
		-- [OthOpt],
		-- [OthFamStat],
		-- [OthBenTerm],
		-- [SPDCarr],
		-- [SPDOpt],
		-- [SPDFamStat],
		-- [SPDBenTerm],
		-- [CllCArr],
		-- [CllOpt],
		-- [CllFamStat],
		-- [CllBenTerm],
		-- [Subsid],
		-- [DtSubCvEnd],
		-- [FSABenTerm],
		-- [Filler65],
		-- [TableRecordIDMed],
		-- [TableRecordIDent],
		-- [TableRecordIDFSA],
		-- [TableRecordIDOth],
		-- [CoverageEndDate1],
		-- [CoverageEndDate2],
		-- [CoverageEndDate19],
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
				P.[MapperID],                                              -- [PersonsMapperID]
				NULL,                                           				-- [DependentsMapperID]
				P.[MapperID],                                                     -- [MapperID]
				'P',                                                      		-- [RecType]
				'N',                                                    		-- [EventType]
				'311312684',                                                      -- [AcctNum]
				RIGHT(EL.[EmployerKey], 2),                                       -- [DivCode]
				-- NULL,                                                     		-- [UnitCode]
				-- P.[FMC],                                                          -- [FMC]
				'311312684',                                                     -- [GroupNum]
				P.[EmployerKey],                                                      -- [EmplNum]
				P.[SSN],                                                          -- [SSN]
				P.[SSN],                                                         -- [ESSN]
				-1,                                                         	-- [Relt]
				P.[LastName],                                                        -- [LName]
				P.[FirstName],                                                        -- [FName]
				P.[MiddleName],                                                           -- [MI]
				P.[Address],                                                      -- [Street1]
				P.[Address2],                                                      -- [Street2]
				P.[City],                                                         -- [City]
				P.[State],                                                        -- [State]
				P.[Zip],                                                          -- [Zip]
				P.[HomePhone],                                                        -- [Phone]
				P.[eeGenderID],                                                          -- [Sex]
				P.[DateOfBirth],                                                          -- [DOB]
				P.[eeMaritalStatusID],                                                      -- [Marital]
--				PDCC.[EventDate],                                                       -- [QEDate]
				CASE
					WHEN PERCOV.[EventDate] = DATEADD(d, 1, PERCOV.[CoverageEndDate]) THEN PERCOV.[CoverageEndDate]
					ELSE PERCOV.[EventDate]
				END,		                                                       -- [QEDate]
				PERCOV.[eeEventID],                                                       -- [QECode]
				-- P.[MultiBenTerm],                                                 -- [MultiBenTerm]
				-- P.[BenTermDt],                                                    -- [BenTermDt]
				-- P.[PaidThru],                                                     -- [PaidThru]
				-- P.[FSAAmt],                                                       -- [FSAAmt]
				-- P.[MedCar],                                                       -- [MedCar]
				-- P.[MedOpt],                                                       -- [MedOpt]
				-- P.[MedFamStat],                                                   -- [MedFamStat]
				-- P.[MedBenTerm],                                                   -- [MedBenTerm]
				-- P.[DentCar],                                                      -- [DentCar]
				-- P.[DentOpt],                                    -- [DentOpt]
				-- P.[DentFamStat],                                                  -- [DentFamStat]
				-- P.[DentBenTerm],                                                  -- [DentBenTerm]
				-- P.[VisCar],                                                       -- [VisCar]
				-- P.[VisOpt],                                                       -- [VisOpt]
				-- P.[VisFamStat],                                                   -- [VisFamStat]
				-- P.[VisBenTerm],                                                   -- [VisBenTerm]
				-- P.[MiscCar],                                                      -- [MiscCar]
				-- P.[MiscOpt],                                                      -- [MiscOpt]
				-- P.[MiscFamStat],                                                  -- [MiscFamStat]
				-- P.[HrmgBenTerm],                                                  -- [HrmgBenTerm]
				-- P.[PresCar],                                                      -- [PresCar]
				-- P.[PresOpt],                                                      -- [PresOpt]
				-- P.[PresFamStat],                                                  -- [PresFamStat]
				-- P.[PresBenTerm],                                                  -- [PresBenTerm]
				-- P.[OthCar],                                                       -- [OthCar]
				-- P.[OthOpt],                                                       -- [OthOpt]
				-- P.[OthFamStat],                                                   -- [OthFamStat]
				-- P.[OthBenTerm],                                                   -- [OthBenTerm]
				-- P.[SPDCarr],                                                      -- [SPDCarr]
				-- P.[SPDOpt],                                                       -- [SPDOpt]
				-- P.[SPDFamStat],                                                   -- [SPDFamStat]
				-- P.[SPDBenTerm],                                                   -- [SPDBenTerm]
				-- P.[CllCArr],                                                      -- [CllCArr]
				-- P.[CllOpt],                                                       -- [CllOpt]
				-- P.[CllFamStat],                                                   -- [CllFamStat]
				-- P.[CllBenTerm],                                                   -- [CllBenTerm]
				-- P.[Subsid],                                                       -- [Subsid]
				-- P.[DtSubCvEnd],                                                   -- [DtSubCvEnd]
				-- P.[FSABenTerm],                                                   -- [FSABenTerm]
				-- P.[Filler65],                                                     -- [Filler65]
				-- P.[TableRecordIDMed],                                             -- [TableRecordIDMed]
				-- P.[TableRecordIDent],                                             -- [TableRecordIDent]
				-- P.[TableRecordIDFSA],                                             -- [TableRecordIDFSA]
				-- P.[TableRecordIDOth],                                             -- [TableRecordIDOth]
				-- P.[CoverageEndDate1],                                             -- [CoverageEndDate1]
				-- P.[CoverageEndDate2],                                             -- [CoverageEndDate2]
				-- P.[CoverageEndDate19],                                            -- [CoverageEndDate19]
				NULL,                                                           -- [ErrorFlag]
				CAST(PERCOV.[eeEventID] AS varchar)                                  -- [ActionFlag]
		FROM 	Persons50 P 
			INNER JOIN PersonCoverage50 AS PERCOV 				
				ON 	PERCOV.[mapJobsID] 			= 	P.[mapJobsID]
				AND	PERCOV.[EmployersID]		=	P.[EmployersID]
				AND PERCOV.[PersonsID]			= 	P.[PersonsID]
				AND	PERCOV.[eeEventID] 			=	65		-- 	65	==	Reduction in hours
				-- TNB 20040924 CODECHANGE
				-- We do not join on Option ID because for a class change & opt out
				-- the option id on the COBRA table and coverage table will not match
				-- AND	PERCOV.[OptionsID]			= 	PDCC.[OptionsID]
			INNER JOIN camProducts AS PROD 						
				ON 	PROD.[EmployersID]			=	PERCOV.[EmployersID]
				AND	PROD.[ProductsID]			= 	PERCOV.[ProductsID]
			INNER JOIN camOptions AS OPT 						
				ON 	OPT.[EmployersID]			=	PERCOV.[EmployersID]
				AND OPT.[ProductsID]			= 	PERCOV.[ProductsID]
				AND	OPT.[OptionsID]				= 	PERCOV.[OptionsID]
			INNER JOIN camEmployersLocation	AS EL				
				ON 	EL.[EmployersID]			=	P.[EmployersID]
				AND	EL.[EmployersLocationID] 	= 	P.[EmployersLocationID]
		WHERE 	P.[mapJobsID] 				= 	@intJobsID
			AND		EL.[LocationFlag] 			= 	0			-- 	Non Test Location
			AND		PROD.[EmployerKey] 			IN 	('1', '2', '19')	--	1 == Medical, 2 == Dental, 19 == FSA
			--AND		OPT.[OptOutFlag] = 0  /* removed 3/29/2005 ntjohnson */
		AND 	PERCOV.[EventDate] >= cast('2004-10-01' as datetime)
		)


/*$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$*/
/************************************************************
		Insert new DEPENDENT Data for DataOutBelcanCeridianCobraParticipant
		Where the Dependent is not of terminate or Entitlement to Medicare events
		(eeEventsID != 36)
************************************************************/
INSERT	INTO DataOutBelcanCeridianCobraParticipant(
		[mapEmployersID],
		[mapJobsID],
		[mapFileLoadLogID],
		--[RecordID],
		[PersonsID],
		[PersonsMapperID],
		[DependentsMapperID],
		[MapperID],
		[RecType],
		[EventType],
		[AcctNum],
		[DivCode],
		-- [UnitCode],
		-- [FMC],
		[GroupNum],
		[EmplNum],
		[SSN],
		[ESSN],
		[Relt],
		[LName],
		[FName],
		[MI],
		[Street1],
		[Street2],
		[City],
		[State],
		[Zip],
		[Phone],
		[Sex],
		[DOB],
		[Marital],
		[QEDate],
		[QECode],
		-- [MultiBenTerm],
		-- [BenTermDt],
		-- [PaidThru],
		-- [FSAAmt],
		-- [MedCar],
		-- [MedOpt],
		-- [MedFamStat],
		-- [MedBenTerm],
		-- [DentCar],
		-- [DentOpt],
		-- [DentFamStat],
		-- [DentBenTerm],
		-- [VisCar],
		-- [VisOpt],
		-- [VisFamStat],
		-- [VisBenTerm],
		-- [MiscCar],
		-- [MiscOpt],
		-- [MiscFamStat],
		-- [HrmgBenTerm],
		-- [PresCar],
		-- [PresOpt],
		-- [PresFamStat],
		-- [PresBenTerm],
		-- [OthCar],
		-- [OthOpt],
		-- [OthFamStat],
		-- [OthBenTerm],
		-- [SPDCarr],
		-- [SPDOpt],
		-- [SPDFamStat],
		-- [SPDBenTerm],
		-- [CllCArr],
		-- [CllOpt],
		-- [CllFamStat],
		-- [CllBenTerm],
		-- [Subsid],
		-- [DtSubCvEnd],
		-- [FSABenTerm],
		-- [Filler65],
		-- [TableRecordIDMed],
		-- [TableRecordIDent],
		-- [TableRecordIDFSA],
		-- [TableRecordIDOth],
		-- [CoverageEndDate1],
		-- [CoverageEndDate2],
		-- [CoverageEndDate19],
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
				P.[MapperID],                                              -- [PersonsMapperID]
				D.[MapperID],                                           				-- [DependentsMapperID]
				D.[MapperID],                                                     -- [MapperID]
				'P',                                                      		-- [RecType]
				'N',                                                    		-- [EventType]
				'311312684',                                                      -- [AcctNum]
				RIGHT(EL.[EmployerKey], 2),                                       -- [DivCode]
				-- NULL,                                                     		-- [UnitCode]
				-- P.[FMC],                                                          -- [FMC]
				'311312684',                          -- [GroupNum]
				P.[EmployerKey],                                                      -- [EmplNum]
				D.[SSN],                                                          -- [SSN]
				P.[SSN],                                                         -- [ESSN]
				D.[eeDependentRelationID],                                                         	-- [Relt]
				D.[LastName],                                                        -- [LName]
				D.[FirstName],                                                        -- [FName]
				D.[MiddleName],                                                           -- [MI]
				[Address] = 
					CASE D.[SameAddressAsPerson]
						WHEN 1 THEN NULL
						WHEN 0 THEN D.[Address]
					END,															-- [Street1]
				[Address2] = 
					CASE D.[SameAddressAsPerson]
						WHEN 1 THEN NULL
						WHEN 0 THEN D.[Address2]
					END,															-- [Street2]
				[City] = 
					CASE D.[SameAddressAsPerson]
						WHEN 1 THEN NULL
						WHEN 0 THEN D.[City]
					END,															-- [City]
				[State] = 
					CASE D.[SameAddressAsPerson]
						WHEN 1 THEN NULL
						WHEN 0 THEN D.[State]
					END,															-- [State]
				[Zip] = 
					CASE D.[SameAddressAsPerson]
						WHEN 1 THEN NULL
						WHEN 0 THEN D.[Zip]
					END,															-- [Zip]
				D.[HomePhone],                                                        -- [Phone]
				D.[eeGenderID],                                                          -- [Sex]
				D.[DateOfBirth],                                                          -- [DOB]
				D.[eeMaritalStatusID],                                                      -- [Marital]
--				PDCC.[EventDate],                                                       -- [QEDate]
				CASE
					WHEN PDCC.[EventDate] = DATEADD(d, 1, PDCC.[CoverageEndDate]) THEN PDCC.[CoverageEndDate]
					ELSE PDCC.[EventDate]
				END,		                                                       -- [QEDate]
				PDCC.[eeEventsID],                                                       -- [QECode]
				-- P.[MultiBenTerm],                                                 -- [MultiBenTerm]
				-- P.[BenTermDt],                                                    -- [BenTermDt]
				-- P.[PaidThru],                                                     -- [PaidThru]
				-- P.[FSAAmt],                                                       -- [FSAAmt]
				-- P.[MedCar],                                                       -- [MedCar]
				-- P.[MedOpt],                                                       -- [MedOpt]
				-- P.[MedFamStat],                                                   -- [MedFamStat]
				-- P.[MedBenTerm],                                                   -- [MedBenTerm]
				-- P.[DentCar],                                                      -- [DentCar]
				-- P.[DentOpt],                                                      -- [DentOpt]
				-- P.[DentFamStat],                                                  -- [DentFamStat]
				-- P.[DentBenTerm],                                                  -- [DentBenTerm]
				-- P.[VisCar],                                                       -- [VisCar]
				-- P.[VisOpt],                                                       -- [VisOpt]
				-- P.[VisFamStat],                                                   -- [VisFamStat]
				-- P.[VisBenTerm],                                                   -- [VisBenTerm]
				-- P.[MiscCar],                                                      -- [MiscCar]
				-- P.[MiscOpt],                                                      -- [MiscOpt]
				-- P.[MiscFamStat],                                                  -- [MiscFamStat]
				-- P.[HrmgBenTerm],                                                  -- [HrmgBenTerm]
				-- P.[PresCar],                                                      -- [PresCar]
				-- P.[PresOpt],                              -- [PresOpt]
				-- P.[PresFamStat],                                                  -- [PresFamStat]
				-- P.[PresBenTerm],                                                  -- [PresBenTerm]
				-- P.[OthCar],                                                       -- [OthCar]
				-- P.[OthOpt],                                                       -- [OthOpt]
				-- P.[OthFamStat],                                                   -- [OthFamStat]
				-- P.[OthBenTerm],                                                   -- [OthBenTerm]
				-- P.[SPDCarr],                                                      -- [SPDCarr]
				-- P.[SPDOpt],                                                       -- [SPDOpt]
				-- P.[SPDFamStat],                                                   -- [SPDFamStat]
				-- P.[SPDBenTerm],                                                   -- [SPDBenTerm]
				-- P.[CllCArr],                                                      -- [CllCArr]
				-- P.[CllOpt],                                                       -- [CllOpt]
				-- P.[CllFamStat],                                                   -- [CllFamStat]
				-- P.[CllBenTerm],                                                   -- [CllBenTerm]
				-- P.[Subsid],                                                       -- [Subsid]
				-- P.[DtSubCvEnd],                                                   -- [DtSubCvEnd]
				-- P.[FSABenTerm],                                                   -- [FSABenTerm]
				-- P.[Filler65],                                                     -- [Filler65]
				-- P.[TableRecordIDMed],                                             -- [TableRecordIDMed]
				-- P.[TableRecordIDent],                                             -- [TableRecordIDent]
				-- P.[TableRecordIDFSA],                                             -- [TableRecordIDFSA]
				-- P.[TableRecordIDOth],                                             -- [TableRecordIDOth]
				-- P.[CoverageEndDate1],                                             -- [CoverageEndDate1]
				-- P.[CoverageEndDate2],                                             -- [CoverageEndDate2]
				-- P.[CoverageEndDate19],                                            -- [CoverageEndDate19]
				NULL,                                                           -- [ErrorFlag]
				CAST(PDCC.[eeEventsID] AS varchar)                                  -- [ActionFlag]
		FROM 	Persons50 P 
		INNER JOIN PersonDependentCobraCoverage45 AS PDCC 	
			ON 	PDCC.[mapJobsID] 			= 	P.[mapJobsID]
			AND	PDCC.[EmployersID]			=	P.[EmployersID]
			AND	PDCC.[PersonsID] 			= 	P.[PersonsID]
		INNER JOIN PersonCoverage50 AS PERCOV 				
			ON 	PERCOV.[mapJobsID] 			= 	P.[mapJobsID]
			AND	PERCOV.[EmployersID]		=	P.[EmployersID]
			AND PERCOV.[PersonsID]			= 	P.[PersonsID]
			AND	PERCOV.[ProductsID] 		= 	PDCC.[ProductsID]
			-- TNB 20040924 CODECHANGE
			-- We do not join on Option ID because for a class change & opt out
			-- the option id on the COBRA table and coverage table will not match
			-- AND	PERCOV.[OptionsID]			= 	PDCC.[OptionsID]
		INNER JOIN camProducts AS PROD 						
			ON 	PROD.[EmployersID]			=	PDCC.[EmployersID]
			AND	PROD.[ProductsID]			= 	PDCC.[ProductsID]
		INNER JOIN camOptions AS OPT 						
			ON 	OPT.[EmployersID]			=	PDCC.[EmployersID]
			AND 	OPT.[ProductsID]			= 	PDCC.[ProductsID]
			AND	OPT.[OptionsID]				= 	PDCC.[OptionsID]
		INNER JOIN camEmployersLocation	AS EL				
			ON 	EL.[EmployersID]			=	P.[EmployersID]
			AND	EL.[EmployersLocationID] 	= 	P.[EmployersLocationID]
		INNER JOIN Dependents50	AS D						
			ON 	D.[mapJobsID]				= 	P.[mapJobsID]
			AND	D.[EmployersID]				=	P.[EmployersID]
			AND	D.[PersonsID]				= 	P.[PersonsID]
		INNER JOIN DependentCoverage50 AS DC 				
			ON	DC.[mapJobsID] 				= 	D.[mapJobsID]
			AND	DC.[EmployersID]			=	D.[EmployersID]
			AND	DC.[DependentsID] 			= 	D.[DependentsID]
			AND	DC.[DependentsID] 			= 	PDCC.[DependentsID]
			AND DC.[PersonsCoverageID]		= 	PERCOV.[PersonsCoverageID]
			-- TNB 20050503 Removed the join on eeEventID & EventDate per meeting 
			-- w/ Al, Sharon, & Yogesh on 5/2/2005
			-- AND	DC.[eeEventID]				= 	PDCC.[eeEventsID]	--CCR Added More Join to force strict on same event
			-- AND	DC.[EventDate] 				= 	PDCC.[EventDate]
		WHERE 	P.[mapJobsID] 			= @intJobsID
		AND		EL.[LocationFlag] 		= 0									-- 	Non Test Location
		AND		PROD.[EmployerKey] 		IN ('1', '2', '19')					--	1 == Medical, 2 == Dental, 19 == FSA
		AND		OPT.[OptOutFlag] 		= 0
		AND		PDCC.[DependentsID] 	IS NOT NULL							--	This is a dependent
		AND		PDCC.[eeEventsID] 		NOT IN 	(22, 36, 67)				-- 	22	== Benefit Group Change
																			-- 	36	== Status to Termination
																			-- 	67	== ?????
		AND		DC.[CoverageBeginDate] 	!= PDCC.[CoverageEndDate]
		AND		D.[MapperID] NOT IN 
				(
					SELECT	DISTINCT [DependentsMapperID]
					FROM   	DataOutBelcanCeridianCobraParticipant
					WHERE  	[mapJobsID] = @intJobsID
					AND		[DependentsMapperID] IS Not NULL
				)
		/*** ntjohnson 3/30/2005... if this Dependent's EE is already in the Particpant Table,
		     don't insert here, insert into the DataOut..Dependents table (below) ****/
		AND		D.[PersonsID] NOT IN 
				(
					SELECT	DISTINCT [PersonsID]
					FROM   	DataOutBelcanCeridianCobraParticipant
					WHERE  	[mapJobsID] = @intJobsID
					AND 	[DependentsMapperID] IS NULL   -- EE Records...
				)
		AND 		PDCC.[EventDate] >= cast('2004-10-01' as datetime)
		)


IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 6
		GOTO 	ERRORHANDLER
	END


/************************************************************
		Insert new DEPENDENT Data for DataOutBelcanCeridianCobraDependent 
		Add all DEPENDENTS who have a record in the Cobra Table and 
		eeEventID not in (36, 22, 67) (Termination -- these were added above).
		Where the Employee is ALREADY in the DataOutBelcanCeridianCobraParticipant.
************************************************************/
INSERT	INTO DataOutBelcanCeridianCobraDependent(
		[mapEmployersID],
		[mapJobsID],
		[mapFileLoadLogID],
		--[RecordID],
		[PersonsID],
		[PersonsMapperID],
		[DependentsMapperID],
		[MapperID],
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
		[DOB],
		[Relt],
		[Sex],
		-- [MedCov],
		-- [DentCov],
		-- [VisCov],
		-- [HrngCov],
		-- [PresCov],
		-- [OthCov],
		-- [SPDCov],
		-- [CllCov],
		-- [Filler23],
		-- [TableRecordIDMed],
		-- [TableRecordIDent],
		-- [TableRecordIDFSA],
		-- [TableRecordIDOth],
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
				P.[MapperID],                                              -- [PersonsMapperID]
				D.[MapperID],                                           -- [DependentsMapperID]
				D.[MapperID],                                                     -- [MapperID]
				'D',                                                      -- [RecType]
				P.[SSN],                                                      -- [PartSSN]
				D.[SSN],                                                          -- [SSN]
				D.[LastName],                                                        -- [LName]
				D.[FirstName],                                                        -- [FName]
				D.[MiddleName],                                                           -- [MI]
				[Address] = 
					CASE D.[SameAddressAsPerson]
						WHEN 1 THEN NULL
						WHEN 0 THEN D.[Address]
					END,															-- [Street1]
				[Address2] = 
					CASE D.[SameAddressAsPerson]
						WHEN 1 THEN NULL
						WHEN 0 THEN D.[Address2]
					END,															-- [Street2]
				[City] = 
					CASE D.[SameAddressAsPerson]
						WHEN 1 THEN NULL
						WHEN 0 THEN D.[City]
					END,															-- [City]
				[State] = 
					CASE D.[SameAddressAsPerson]
						WHEN 1 THEN NULL
						WHEN 0 THEN D.[State]
					END,															-- [State]
				[Zip] = 
					CASE D.[SameAddressAsPerson]
						WHEN 1 THEN NULL
						WHEN 0 THEN D.[Zip]
					END,															-- [Zip]
				D.[DateOfBirth],                                                          -- [DOB]
				D.[eeDependentRelationID],                                                         -- [Relt]
				D.[eeGenderID],                                                          -- [Sex]
				-- P.[MedCov],                                                       -- [MedCov]
				-- P.[DentCov],                                                      -- [DentCov]
				-- P.[VisCov],                                                       -- [VisCov]
				-- P.[HrngCov],                                                      -- [HrngCov]
				-- P.[PresCov],                                                      -- [PresCov]
				-- P.[OthCov],                                                       -- [OthCov]
				-- P.[SPDCov],                                                       -- [SPDCov]
				-- P.[CllCov],                                                       -- [CllCov]
				-- P.[Filler23],                                                     -- [Filler23]
				-- P.[TableRecordIDMed],                                             -- [TableRecordIDMed]
				-- P.[TableRecordIDent],                                             -- [TableRecordIDent]
				-- P.[TableRecordIDFSA],                                             -- [TableRecordIDFSA]
				-- P.[TableRecordIDOth],                                             -- [TableRecordIDOth]
				NULL,                                                           -- [ErrorFlag]
				CAST(PDCC.[eeEventsID] AS varchar)                                  -- [ActionFlag]
		FROM 	Persons50 P 
		INNER JOIN PersonDependentCobraCoverage45 AS PDCC 	
			ON 	PDCC.[mapJobsID] 			= 	P.[mapJobsID]
			AND	PDCC.[EmployersID]			=	P.[EmployersID]
			AND	PDCC.[PersonsID] 			= 	P.[PersonsID]
		INNER JOIN PersonCoverage50 AS PERCOV 				
			ON 	PERCOV.[mapJobsID] 			= 	P.[mapJobsID]
			AND	PERCOV.[EmployersID]		=	P.[EmployersID]
			AND PERCOV.[PersonsID]			= 	P.[PersonsID]
			AND	PERCOV.[ProductsID] 		= 	PDCC.[ProductsID]
			-- TNB 20040924 CODECHANGE
			-- We do not join on Option ID because for a class change & opt out
			-- the option id on the COBRA table and coverage table will not match
			-- AND	PERCOV.[OptionsID]			= 	PDCC.[OptionsID]
		INNER JOIN camProducts AS PROD 						
			ON 	PROD.[EmployersID]			=	PDCC.[EmployersID]
			AND	PROD.[ProductsID]			= 	PDCC.[ProductsID]
		INNER JOIN camOptions AS OPT 						
			ON 	OPT.[EmployersID]			=	PDCC.[EmployersID]
			AND 	OPT.[ProductsID]			= 	PDCC.[ProductsID]
			AND	OPT.[OptionsID]				= 	PDCC.[OptionsID]
		INNER JOIN camEmployersLocation	AS EL				
			ON 	EL.[EmployersID]			=	P.[EmployersID]
			AND	EL.[EmployersLocationID] 		= 	P.[EmployersLocationID]
		INNER JOIN Dependents50	AS D						
			ON 	D.[mapJobsID]				= 	P.[mapJobsID]
			AND	D.[EmployersID]				=	P.[EmployersID]
			AND	D.[PersonsID]				= 	P.[PersonsID]
		INNER JOIN DependentCoverage50 AS DC 				
			ON	DC.[mapJobsID] 				= 	D.[mapJobsID]
			AND	DC.[EmployersID]			=	D.[EmployersID]
			AND	DC.[DependentsID] 			= 	D.[DependentsID]
			AND	DC.[DependentsID] 			= 	PDCC.[DependentsID]
			AND DC.[PersonsCoverageID]		= 	PERCOV.[PersonsCoverageID]
			-- TNB 20050503 Removed the join on eeEventID & EventDate per meeting 
			-- w/ Al, Sharon, & Yogesh on 5/2/2005
			-- AND	DC.[eeEventID]				= 	PDCC.[eeEventsID]	--CCR Added More Join to force strict on same event
			-- AND	DC.[EventDate] 				= 	PDCC.[EventDate]
		WHERE 	P.[mapJobsID] 			= 	@intJobsID
		AND		EL.[LocationFlag] 		= 	0			-- 	Non Test Location
		AND		PROD.[EmployerKey] 		IN 	('1', '2', '19')	--	1 == Medical, 2 == Dental, 19 == FSA
		AND		OPT.[OptOutFlag] 		= 	0
		AND		PDCC.[DependentsID] 	IS 	NOT NULL			--	Dependent
		AND		PDCC.[eeEventsID] 		NOT IN 	(22, 36, 67)	-- 	22	== Benefit Group Change
																-- 	36	== Status to Termination
																-- 	67	== ?????
		AND		DC.[CoverageBeginDate] 	!= 	PDCC.[CoverageEndDate]
		/*** ntjohnson 3/30/2005... if this Dependent's EE is already in the Particpant Table,
		     insert into DataOutBelcanCeridianCobraDependent ****/
		AND		D.[PersonsID] IN 
				(
					SELECT	DISTINCT [PersonsID]
					FROM   	DataOutBelcanCeridianCobraParticipant
					WHERE  	[mapJobsID] = @intJobsID
					AND	[DependentsMapperID] IS NULL  -- EE Records...
				)
		AND 	PDCC.[EventDate] >= cast('2004-10-01' as datetime)
		)


/************************************************************
		Insert new DEPENDENT Data for DataOutBelcanCeridianCobraParticipant
		For the Dependent of dead employees
		(eeEventsID = 37)
************************************************************/
INSERT	INTO DataOutBelcanCeridianCobraParticipant(
		[mapEmployersID],
		[mapJobsID],
		[mapFileLoadLogID],
		--[RecordID],
		[PersonsID],
		[PersonsMapperID],
		[DependentsMapperID],
		[MapperID],
		[RecType],
		[EventType],
		[AcctNum],
		[DivCode],
		-- [UnitCode],
		-- [FMC],
		[GroupNum],
		[EmplNum],
		[SSN],
		[ESSN],
		[Relt],
		[LName],
		[FName],
		[MI],
		[Street1],
		[Street2],
		[City],
		[State],
		[Zip],
		[Phone],
		[Sex],
		[DOB],
		[Marital],
		[QEDate],
		[QECode],
		-- [MultiBenTerm],
		-- [BenTermDt],
		-- [PaidThru],
		-- [FSAAmt],
		-- [MedCar],
		-- [MedOpt],
		-- [MedFamStat],
		-- [MedBenTerm],
		-- [DentCar],
		-- [DentOpt],
		-- [DentFamStat],
		-- [DentBenTerm],
		-- [VisCar],
		-- [VisOpt],
		-- [VisFamStat],
		-- [VisBenTerm],
		-- [MiscCar],
		-- [MiscOpt],
		-- [MiscFamStat],
		-- [HrmgBenTerm],
		-- [PresCar],
		-- [PresOpt],
		-- [PresFamStat],
		-- [PresBenTerm],
		-- [OthCar],
		-- [OthOpt],
		-- [OthFamStat],
		-- [OthBenTerm],
		-- [SPDCarr],
		-- [SPDOpt],
		-- [SPDFamStat],
		-- [SPDBenTerm],
		-- [CllCArr],
		-- [CllOpt],
		-- [CllFamStat],
		-- [CllBenTerm],
		-- [Subsid],
		-- [DtSubCvEnd],
		-- [FSABenTerm],
		-- [Filler65],
		-- [TableRecordIDMed],
		-- [TableRecordIDent],
		-- [TableRecordIDFSA],
		-- [TableRecordIDOth],
		-- [CoverageEndDate1],
		-- [CoverageEndDate2],
		-- [CoverageEndDate19],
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
				P.[MapperID],                                              -- [PersonsMapperID]
				D.[MapperID],                                           				-- [DependentsMapperID]
				D.[MapperID],                                                     -- [MapperID]
				'P',                                                      		-- [RecType]
				'N',                                                    		-- [EventType]
				'311312684',                                                      -- [AcctNum]
				RIGHT(EL.[EmployerKey], 2),                                       -- [DivCode]
				-- NULL,                                                     		-- [UnitCode]
				-- P.[FMC],               -- [FMC]
				'311312684',                                                     -- [GroupNum]
				P.[EmployerKey],                                                      -- [EmplNum]
				D.[SSN],                                                          -- [SSN]
				P.[SSN],                                                         -- [ESSN]
				D.[eeDependentRelationID],                                                         	-- [Relt]
				D.[LastName],                                                        -- [LName]
				D.[FirstName],                                                        -- [FName]
				D.[MiddleName],                                                           -- [MI]
				[Address] = 
					CASE D.[SameAddressAsPerson]
						WHEN 1 THEN NULL
						WHEN 0 THEN D.[Address]
					END,															-- [Street1]
				[Address2] = 
					CASE D.[SameAddressAsPerson]
						WHEN 1 THEN NULL
						WHEN 0 THEN D.[Address2]
					END,															-- [Street2]
				[City] = 
					CASE D.[SameAddressAsPerson]
						WHEN 1 THEN NULL
						WHEN 0 THEN D.[City]
					END,															-- [City]
				[State] = 
					CASE D.[SameAddressAsPerson]
						WHEN 1 THEN NULL
						WHEN 0 THEN D.[State]
					END,															-- [State]
				[Zip] = 
					CASE D.[SameAddressAsPerson]
						WHEN 1 THEN NULL
						WHEN 0 THEN D.[Zip]
					END,															-- [Zip]
				D.[HomePhone],                                                        -- [Phone]
				D.[eeGenderID],                                                          -- [Sex]
				D.[DateOfBirth],                                                          -- [DOB]
				D.[eeMaritalStatusID],                                                      -- [Marital]
--				PDCC.[EventDate],                                                       -- [QEDate]
				CASE
					WHEN PDCC.[EventDate] = DATEADD(d, 1, PDCC.[CoverageEndDate]) THEN PDCC.[CoverageEndDate]
					ELSE PDCC.[EventDate]
				END,		                                                       -- [QEDate]
				PDCC.[eeEventsID],                                                       -- [QECode]
				-- P.[MultiBenTerm],                                                 -- [MultiBenTerm]
				-- P.[BenTermDt],                                                    -- [BenTermDt]
				-- P.[PaidThru],                                                     -- [PaidThru]
				-- P.[FSAAmt],                                                       -- [FSAAmt]
				-- P.[MedCar],                                                       -- [MedCar]
				-- P.[MedOpt],                                                       -- [MedOpt]
				-- P.[MedFamStat],                                                   -- [MedFamStat]
				-- P.[MedBenTerm],                                                   -- [MedBenTerm]
				-- P.[DentCar],                                                      -- [DentCar]
				-- P.[DentOpt],                                                      -- [DentOpt]
				-- P.[DentFamStat],                                                  -- [DentFamStat]
				-- P.[DentBenTerm],                                                  -- [DentBenTerm]
				-- P.[VisCar],                                                       -- [VisCar]
				-- P.[VisOpt],                                                       -- [VisOpt]
				-- P.[VisFamStat],                                                   -- [VisFamStat]
				-- P.[VisBenTerm],                                                   -- [VisBenTerm]
				-- P.[MiscCar],                                                      -- [MiscCar]
				-- P.[MiscOpt],                                                      -- [MiscOpt]
				-- P.[MiscFamStat],                                                  -- [MiscFamStat]
				-- P.[HrmgBenTerm],                                                  -- [HrmgBenTerm]
				-- P.[PresCar],           -- [PresCar]
				-- P.[PresOpt],                                                      -- [PresOpt]
				-- P.[PresFamStat],                                                  -- [PresFamStat]
				-- P.[PresBenTerm],                                                  -- [PresBenTerm]
				-- P.[OthCar],                                                       -- [OthCar]
				-- P.[OthOpt],                                                       -- [OthOpt]
				-- P.[OthFamStat],                                                   -- [OthFamStat]
				-- P.[OthBenTerm],                                                   -- [OthBenTerm]
				-- P.[SPDCarr],                                                      -- [SPDCarr]
				-- P.[SPDOpt],                                                       -- [SPDOpt]
				-- P.[SPDFamStat],                                                   -- [SPDFamStat]
				-- P.[SPDBenTerm],                                                   -- [SPDBenTerm]
				-- P.[CllCArr],                                                      -- [CllCArr]
				-- P.[CllOpt],                                                       -- [CllOpt]
				-- P.[CllFamStat],                                                   -- [CllFamStat]
				-- P.[CllBenTerm],                                                   -- [CllBenTerm]
				-- P.[Subsid],                                                       -- [Subsid]
				-- P.[DtSubCvEnd],                                                   -- [DtSubCvEnd]
				-- P.[FSABenTerm],                                                   -- [FSABenTerm]
				-- P.[Filler65],                                                     -- [Filler65]
				-- P.[TableRecordIDMed],                                             -- [TableRecordIDMed]
				-- P.[TableRecordIDent],                                             -- [TableRecordIDent]
				-- P.[TableRecordIDFSA],                                             -- [TableRecordIDFSA]
				-- P.[TableRecordIDOth],                                             -- [TableRecordIDOth]
				-- P.[CoverageEndDate1],                                             -- [CoverageEndDate1]
				-- P.[CoverageEndDate2],                                             -- [CoverageEndDate2]
				-- P.[CoverageEndDate19],                                            -- [CoverageEndDate19]
				NULL,                                                           	-- [ErrorFlag]
				CAST(PDCC.[eeEventsID] AS varchar)                                  -- [ActionFlag]
		FROM 	Persons50 P 
				INNER JOIN PersonDependentCobraCoverage45 AS PDCC 	ON 	PDCC.[mapJobsID] 			= 	P.[mapJobsID]
																	AND	PDCC.[EmployersID]			=	P.[EmployersID]
																	AND	PDCC.[PersonsID] 			= 	P.[PersonsID]
				INNER JOIN PersonCoverage50 AS PERCOV 				ON 	PERCOV.[mapJobsID] 			= 	P.[mapJobsID]
																	AND	PERCOV.[EmployersID]		=	P.[EmployersID]
																	AND PERCOV.[PersonsID]			= 	P.[PersonsID]
																	AND	PERCOV.[ProductsID] 		= 	PDCC.[ProductsID]
																	-- TNB 20040924 CODECHANGE
																	-- We do not join on Option ID because for a class change & opt out
																	-- the option id on the COBRA table and coverage table will not match
																	-- AND	PERCOV.[OptionsID]			= 	PDCC.[OptionsID]
				INNER JOIN camProducts AS PROD 						ON 	PROD.[EmployersID]			=	PDCC.[EmployersID]
																	AND	PROD.[ProductsID]			= 	PDCC.[ProductsID]
				INNER JOIN camOptions AS OPT 						ON 	OPT.[EmployersID]			=	PDCC.[EmployersID]
																	AND OPT.[ProductsID]			= 	PDCC.[ProductsID]
																	AND	OPT.[OptionsID]				= 	PDCC.[OptionsID]
				INNER JOIN camEmployersLocation	AS EL				ON 	EL.[EmployersID]			=	P.[EmployersID]
																	AND	EL.[EmployersLocationID] 	= 	P.[EmployersLocationID]
				INNER JOIN Dependents50	AS D						ON 	D.[mapJobsID]				= 	P.[mapJobsID]
																	AND	D.[EmployersID]				=	P.[EmployersID]
																	AND	D.[PersonsID]				= 	P.[PersonsID]
				INNER JOIN DependentCoverage50 AS DC 				ON	DC.[mapJobsID] 				= 	D.[mapJobsID]
																	AND	DC.[EmployersID]			=	D.[EmployersID]
																	AND	DC.[DependentsID] 			= 	D.[DependentsID]
																	AND DC.[PersonsCoverageID]		= 	PERCOV.[PersonsCoverageID]
																	-- TNB 20050503 Removed the join on eeEventID & EventDate per meeting 
																	-- w/ Al, Sharon, & Yogesh on 5/2/2005
																	-- AND	DC.[eeEventID]				= 	PDCC.[eeEventsID]	--CCR Added More Join to force strict on same event
																	-- AND	DC.[EventDate] 				= 	PDCC.[EventDate]
		WHERE 	P.[mapJobsID] 			= @intJobsID
		AND		EL.[LocationFlag] 		= 0									-- 	Non Test Location
		AND		PROD.[EmployerKey] 		IN ('1', '2', '19')					--	1 == Medical, 2 == Dental, 19 == FSA
		AND		OPT.[OptOutFlag] 		= 0
		AND		PDCC.[DependentsID] 	IS NULL								--	This is a employee
		AND		PDCC.[eeEventsID] 		= 	37								-- 	37	== Status to Death
		AND		DC.[CoverageBeginDate] 	!= PDCC.[CoverageEndDate]
		AND		D.[MapperID] NOT IN 
				(
					SELECT	DISTINCT [DependentsMapperID]
					FROM   	DataOutBelcanCeridianCobraParticipant
					WHERE  	[mapJobsID] = @intJobsID
					AND		[DependentsMapperID] IS Not NULL
				)
		/************************************************************
			Nathan Johnson 10/14/2004
			Do not send any Cobra record with event date prior
			to 10/1/2004
		************************************************************/
		AND 		PDCC.[EventDate] >= cast('2004-10-01' as datetime)
		)


IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 13
		GOTO 	ERRORHANDLER
	END


/************************************************************
		Insert new DEPENDENT Data for DataOutBelcanCeridianCobraDependent 
		
		Add all DEPENDENT of Medicare (eeEventsID = 69)
		If there are spouse and child(ren), move the child(ren)
************************************************************/
INSERT	INTO DataOutBelcanCeridianCobraDependent(
		[mapEmployersID],
		[mapJobsID],
		[mapFileLoadLogID],
		--[RecordID],
		[PersonsID],
		[PersonsMapperID],
		[DependentsMapperID],
		[MapperID],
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
		[DOB],
		[Relt],
		[Sex],
		-- [MedCov],
		-- [DentCov],
		-- [VisCov],
		-- [HrngCov],
		-- [PresCov],
		-- [OthCov],
		-- [SPDCov],
		-- [CllCov],
		-- [Filler23],
		-- [TableRecordIDMed],
		-- [TableRecordIDent],
		-- [TableRecordIDFSA],
		-- [TableRecordIDOth],
		[ErrorFlag],
		[ActionFlag]
		)
		(
		SELECT DISTINCT
				@intEmployersID,                                               -- [mapEmployersID]
				@intJobsID,                                                    -- [mapJobsID]
				@intFileLoadLogID,                                             -- [mapFileLoadLogID]
				--RecordID,                                                     -- [RecordID]
				DOPC.[PersonsID],                                                    -- [PersonsID]
				DOPC.[PersonsMapperID],                                              -- [PersonsMapperID]
				DOPC.[DependentsMapperID],                                           -- [DependentsMapperID]
				DOPC.[MapperID],                                                     -- [MapperID]
				'D',                                                      -- [RecType]
				DOPC.[ESSN],                                                      -- [PartSSN]
				DOPC.[SSN],                                                          -- [SSN]
				DOPC.[LName],                                                        -- [LName]
				DOPC.[FName],                                                        -- [FName]
				DOPC.[MI],                                                           -- [MI]
				DOPC.[Street1],															-- [Street1]
				DOPC.[Street2],															-- [Street2]
				DOPC.[City],															-- [City]
				DOPC.[State],															-- [State]
				DOPC.[Zip],															-- [Zip]
				DOPC.[DOB],                                                          -- [DOB]
				DOPC.[Relt],                                                         -- [Relt]
				DOPC.[Sex],                                                          -- [Sex]
				-- P.[MedCov],                                                       -- [MedCov]
				-- P.[DentCov],                                                      -- [DentCov]
				-- P.[VisCov],                                                       -- [VisCov]
				-- P.[HrngCov],                                                      -- [HrngCov]
				-- P.[PresCov],                                                      -- [PresCov]
				-- P.[OthCov],                                                       -- [OthCov]
				-- P.[SPDCov],                                                       -- [SPDCov]
				-- P.[CllCov],                                                       -- [CllCov]
				-- P.[Filler23],                                                     -- [Filler23]
				-- P.[TableRecordIDMed],                                             -- [TableRecordIDMed]
				-- P.[TableRecordIDent],                                             -- [TableRecordIDent]
				-- P.[TableRecordIDFSA],                                             -- [TableRecordIDFSA]
				-- P.[TableRecordIDOth],                                             -- [TableRecordIDOth]
				NULL,                                                           -- [ErrorFlag]
				DOPC.[ActionFlag]												-- [ActionFlag]
		FROM 	DataOutBelcanCeridianCobraParticipant AS DOPS
				INNER JOIN DataOutBelcanCeridianCobraParticipant AS DOPC	ON	DOPC.[mapJobsID]		=	DOPS.[mapJobsID]
																			AND	DOPC.[PersonsMapperID]	=	DOPS.[PersonsMapperID]
																			AND	DOPC.[QECode] = '69'
																			AND	DOPC.[Relt] IN ('1', '24', '27')
		WHERE	DOPS.[mapJobsID] = @intJobsID
		AND		DOPS.[QECode] = '69'
		AND		DOPS.[Relt] = '2'
		AND		DOPC.[MapperID] NOT IN 
				(
					SELECT	DISTINCT [DependentsMapperID]
					FROM   	DataOutBelcanCeridianCobraDependent
					WHERE  	[mapJobsID] = @intJobsID
					AND		[DependentsMapperID] IS NOT NULL
				)
		)
		

IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 14
		GOTO 	ERRORHANDLER
	END


/************************************************************
		Err out "69 - Medicare" child record that inserted
		to DataOutBelcanCeridianCobraDependent table
************************************************************/
UPDATE	DOPC
SET		[ErrorFlag] = 4
FROM 	DataOutBelcanCeridianCobraParticipant AS DOPS
		INNER JOIN DataOutBelcanCeridianCobraParticipant AS DOPC	ON	DOPC.[mapJobsID]		=	DOPS.[mapJobsID]
																	AND	DOPC.[PersonsMapperID]	=	DOPS.[PersonsMapperID]
																	AND	DOPC.[QECode] = '69'
																	AND	DOPC.[Relt] IN ('1', '24', '27')
WHERE	DOPS.[mapJobsID] = @intJobsID
AND		DOPS.[QECode] = '69'
AND		DOPS.[Relt] = '2'


/************************************************************
		Populate coverage data for DataOutBelcanCeridianCobraParticipant
		Medical
************************************************************/
UPDATE	DO
SET		[MedCar] 			= 	OPT.[EmployerKey],
		[MedOpt] 			= 	OPT.[EmployerKey],
		[MedFamStat] 		= 	PDCC.[eeCoverageLevelsID],
		[CoverageEndDate1] 	= 	PDCC.[CoverageEndDate],
		[TableRecordIDMed] 	= 	PDCC.[TableRecordID]
FROM	DataOutBelcanCeridianCobraParticipant AS DO
		INNER JOIN PersonDependentCobraCoverage45  	AS PDCC	ON 	PDCC.[mapJobsID] 	= 	DO.[mapJobsID]
															AND PDCC.[PersonsID] 	= 	DO.[PersonsID]
		INNER JOIN PersonCoverage50 				AS PC 	ON 	PC.[mapJobsID] 		= 	PDCC.[mapJobsID]
															AND PC.[EmployersID] 	= 	PDCC.[EmployersID]
															AND PC.[PersonsID] 		= 	PDCC.[PersonsID]
															AND	PC.[ProductsID]		= 	PDCC.[ProductsID]
		INNER JOIN camProducts 						PROD	ON 	PROD.[EmployersID] 	= 	PDCC.[EmployersID]
															AND PROD.[ProductsID]	= 	PDCC.[ProductsID]
															AND	PROD.[EmployerKey] 	= 	'1'				-- 1 == Medical
		INNER JOIN camOptions 						OPT 	ON 	OPT.[EmployersID] 	= 	PDCC.[EmployersID]
															AND	OPT.[ProductsID] 	= 	PDCC.[ProductsID]
															AND	OPT.[OptionsID] 	= 	PDCC.[OptionsID]
WHERE	DO.[mapJobsID] = @intJobsID


IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 8
		GOTO 	ERRORHANDLER
	END


/************************************************************
		Populate coverage data for DataOutBelcanCeridianCobraParticipant
		Dental
************************************************************/
UPDATE	DO
SET		[DentCar] 			= 	OPT.[EmployerKey],
		[DentOpt] 			= 	OPT.[EmployerKey],
		[DentFamStat] 		= 	PDCC.[eeCoverageLevelsID],
		[CoverageEndDate2] 	= 	PDCC.[CoverageEndDate],
		[TableRecordIDent] 	= 	PDCC.[TableRecordID]
FROM	DataOutBelcanCeridianCobraParticipant AS DO
		INNER JOIN PersonDependentCobraCoverage45  	AS PDCC	ON 	PDCC.[mapJobsID] 	= 	DO.[mapJobsID]
															AND PDCC.[PersonsID] 	= 	DO.[PersonsID]
		INNER JOIN PersonCoverage50 				AS PC 	ON 	PC.[mapJobsID] 		= 	PDCC.[mapJobsID]
															AND PC.[EmployersID] 	= 	PDCC.[EmployersID]
															AND PC.[PersonsID] 		= 	PDCC.[PersonsID]
															AND	PC.[ProductsID]		= 	PDCC.[ProductsID]
		INNER JOIN camProducts 						PROD	ON 	PROD.[EmployersID] 	= 	PDCC.[EmployersID]
															AND PROD.[ProductsID]	= 	PDCC.[ProductsID]
															AND	PROD.[EmployerKey] 	= 	'2'				-- 2 == Dental
		INNER JOIN camOptions 						OPT 	ON 	OPT.[EmployersID] 	= 	PDCC.[EmployersID]
															AND	OPT.[ProductsID] 	= 	PDCC.[ProductsID]
															AND	OPT.[OptionsID] 	= 	PDCC.[OptionsID]
WHERE	DO.[mapJobsID] = @intJobsID


IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 9
		GOTO 	ERRORHANDLER
	END


/************************************************************
		Populate coverage data for DataOutBelcanCeridianCobraParticipant
		FSA
************************************************************/
UPDATE	DO
SET		[FSAAmt] 			= 	PC.[MonthlyCostPre],
		[CoverageEndDate19] = 	PDCC.[CoverageEndDate],
		[TableRecordIDFSA] 	= 	PDCC.[TableRecordID]
FROM	DataOutBelcanCeridianCobraParticipant AS DO
		INNER JOIN PersonDependentCobraCoverage45  	AS PDCC	ON 	PDCC.[mapJobsID] 	= 	DO.[mapJobsID]
															AND PDCC.[PersonsID] 	= 	DO.[PersonsID]
		INNER JOIN PersonCoverage50 				AS PC 	ON 	PC.[mapJobsID] 		= 	PDCC.[mapJobsID]
															AND PC.[EmployersID] 	= 	PDCC.[EmployersID]
															AND PC.[PersonsID] 		= 	PDCC.[PersonsID]
															AND	PC.[ProductsID]		= 	PDCC.[ProductsID]
		INNER JOIN camProducts 						PROD	ON 	PROD.[EmployersID] 	= 	PDCC.[EmployersID]
															AND PROD.[ProductsID]	= 	PDCC.[ProductsID]
															AND	PROD.[EmployerKey] 	= 	'19'				-- 19 == FSA
		INNER JOIN camOptions 						OPT 	ON 	OPT.[EmployersID] 	= 	PDCC.[EmployersID]
															AND	OPT.[ProductsID] 	= 	PDCC.[ProductsID]
															AND	OPT.[OptionsID] 	= 	PDCC.[OptionsID]
WHERE	DO.[mapJobsID] = @intJobsID


IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 10
		GOTO 	ERRORHANDLER
	END


/************************************************************
		Populate coverage data for DataOutBelcanCeridianCobraDependent
		Medical
		
		TD #3200 - Modified joins to move Depedents50 up and added 
		AND	PDCC.[DependentsID]	=	D.[DependentsID] to join
************************************************************/
UPDATE	DO
SET		[MedCov] 			= 	Convert(datetime, DC.[CoverageBeginDate], 112),
		[TableRecordIDMed] 	= 	PDCC.[TableRecordID]
FROM	DataOutBelcanCeridianCobraDependent AS DO
		INNER JOIN Dependents50						AS D	ON	D.[mapJobsID]		= 	DO.[mapJobsID]
															AND	D.[MapperID]		= 	DO.[MapperID]
		INNER JOIN PersonDependentCobraCoverage45  	AS PDCC	ON 	PDCC.[mapJobsID] 	= 	DO.[mapJobsID]
															AND PDCC.[PersonsID] 	= 	DO.[PersonsID]
															AND	PDCC.[DependentsID]	=	D.[DependentsID]
		INNER JOIN PersonCoverage50 				AS PC 	ON 	PC.[mapJobsID] 		= 	PDCC.[mapJobsID]
															AND PC.[EmployersID] 	= 	PDCC.[EmployersID]
															AND PC.[PersonsID] 		= 	PDCC.[PersonsID]
															AND	PC.[ProductsID]		= 	PDCC.[ProductsID]
		INNER JOIN camProducts 						PROD	ON 	PROD.[EmployersID] 	= 	PDCC.[EmployersID]
															AND PROD.[ProductsID]	= 	PDCC.[ProductsID]
															AND	PROD.[EmployerKey] 	= 	'1'					-- 1 == Medical
		INNER JOIN camOptions 						OPT 	ON 	OPT.[EmployersID] 	= 	PDCC.[EmployersID]
															AND	OPT.[ProductsID] 	= 	PDCC.[ProductsID]
															AND	OPT.[OptionsID] 	= 	PDCC.[OptionsID]
		INNER JOIN DependentCoverage50				AS DC	ON	DC.[mapJobsID]		= 	DO.[mapJobsID]
															AND	DC.[DependentsID]	= 	D.[DependentsID]
															AND DC.[PersonsCoverageID] 	= PC.[PersonsCoverageID]
WHERE	DO.[mapJobsID] = @intJobsID


IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 11
		GOTO 	ERRORHANDLER
	END


/************************************************************
		Populate coverage data for DataOutBelcanCeridianCobraDependent
		Dental
		
		TD #3200 - Modified joins to move Depedents50 up and added 
		AND	PDCC.[DependentsID]	=	D.[DependentsID] to join
************************************************************/
UPDATE	DO
SET		[DentCov] 			= 	Convert(datetime, DC.[CoverageBeginDate], 112),
		[TableRecordIDent] 	= 	PDCC.[TableRecordID]
FROM	DataOutBelcanCeridianCobraDependent AS DO
		INNER JOIN Dependents50						AS D	ON	D.[mapJobsID]		= 	DO.[mapJobsID]
															AND	D.[MapperID]		= 	DO.[MapperID]
		INNER JOIN PersonDependentCobraCoverage45  	AS PDCC	ON 	PDCC.[mapJobsID] 	= 	DO.[mapJobsID]
															AND PDCC.[PersonsID] 	= 	DO.[PersonsID]
															AND	PDCC.[DependentsID]	=	D.[DependentsID]
		INNER JOIN PersonCoverage50 				AS PC 	ON 	PC.[mapJobsID] 		= 	PDCC.[mapJobsID]
															AND PC.[EmployersID] 	= 	PDCC.[EmployersID]
															AND PC.[PersonsID] 		= 	PDCC.[PersonsID]
															AND	PC.[ProductsID]		= 	PDCC.[ProductsID]
		INNER JOIN camProducts 						PROD	ON 	PROD.[EmployersID] 	= 	PDCC.[EmployersID]
															AND PROD.[ProductsID]	= 	PDCC.[ProductsID]
															AND	PROD.[EmployerKey] 	= 	'2'					-- 2 == Dental
		INNER JOIN camOptions 						OPT 	ON 	OPT.[EmployersID] 	= 	PDCC.[EmployersID]
															AND	OPT.[ProductsID] 	= 	PDCC.[ProductsID]
															AND	OPT.[OptionsID] 	= 	PDCC.[OptionsID]
		INNER JOIN DependentCoverage50				AS DC	ON	DC.[mapJobsID]		= 	DO.[mapJobsID]
															AND	DC.[DependentsID]	= 	D.[DependentsID]
															AND DC.[PersonsCoverageID] 	= PC.[PersonsCoverageID]
WHERE	DO.[mapJobsID] = @intJobsID


IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 12
		GOTO 	ERRORHANDLER
	END


/************************************************************
		Populate coverage data for DataOutBelcanCeridianCobraDependent
		FSA
		
		TD #3200 - Modified joins to move Depedents50 up and added 
		AND	PDCC.[DependentsID]	=	D.[DependentsID] to join
************************************************************/
UPDATE	DO
SET		[TableRecordIDFSA] 	= 	PDCC.[TableRecordID]
FROM	DataOutBelcanCeridianCobraDependent AS DO
		INNER JOIN Dependents50						AS D	ON	D.[mapJobsID]		= 	DO.[mapJobsID]
															AND	D.[MapperID]		= 	DO.[MapperID]
		INNER JOIN PersonDependentCobraCoverage45  	AS PDCC	ON 	PDCC.[mapJobsID] 	= 	DO.[mapJobsID]
															AND PDCC.[PersonsID] 	= 	DO.[PersonsID]
															AND	PDCC.[DependentsID]	=	D.[DependentsID]
		INNER JOIN PersonCoverage50 				AS PC 	ON 	PC.[mapJobsID] 		= 	PDCC.[mapJobsID]
															AND PC.[EmployersID] 	= 	PDCC.[EmployersID]
															AND PC.[PersonsID] 		= 	PDCC.[PersonsID]
															AND	PC.[ProductsID]		= 	PDCC.[ProductsID]
		INNER JOIN camProducts 						PROD	ON 	PROD.[EmployersID] 	= 	PDCC.[EmployersID]
															AND PROD.[ProductsID]	= 	PDCC.[ProductsID]
															AND	PROD.[EmployerKey] 	= 	'19'					-- 19 == FSA
		INNER JOIN camOptions 						OPT 	ON 	OPT.[EmployersID] 	= 	PDCC.[EmployersID]
															AND	OPT.[ProductsID] 	= 	PDCC.[ProductsID]
															AND	OPT.[OptionsID] 	= 	PDCC.[OptionsID]
WHERE	DO.[mapJobsID] = @intJobsID


IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 12
		GOTO 	ERRORHANDLER
	END


/************************************************************
		Err out Death employee record
************************************************************/
UPDATE	DOP
SET		[ErrorFlag] = 2
FROM	DataOutBelcanCeridianCobraParticipant AS DOP
WHERE	DOP.[mapJobsID] 			= 	@intJobsID
AND		DOP.[DependentsMapperID] 	IS 	NULL					--	Employee
AND		DOP.[QECode] 				= 	'37'					-- 	37	==	Death
AND		DOP.[ErrorFlag] 			IS 	NULL


/************************************************************
		Default Blank SSN to 999-99-9999
************************************************************/
UPDATE	DOP
SET		[SSN] = '999-99-9999'
FROM	DataOutBelcanCeridianCobraParticipant AS DOP
WHERE	DOP.[mapJobsID] 			= 	@intJobsID
AND		(
			DOP.[SSN] IS NULL OR
			LTRIM(RTRIM(DOP.[SSN])) = ''
		)

RETURN


ERRORHANDLER:
	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 	THEN 'Error There was a Problem Deleting data from DataOutBelcanCeridianCobraParticipant.'
			WHEN 2 	THEN 'Error There was a Problem Inserting data into DataOutBelcanCeridianCobraParticipant (Termination).'
			WHEN 3 	THEN 'Error There was a Problem Deleting data from DataOutBelcanCeridianCobraDependent.'
			WHEN 2 	THEN 'Error There was a Problem Inserting data into DataOutBelcanCeridianCobraDependent (Termination).'
			WHEN 5 	THEN 'Error There was a Problem Inserting data into DataOutBelcanCeridianCobraParticipant (Non Term).'
			WHEN 6 	THEN 'Error There was a Problem Inserting data into DataOutBelcanCeridianCobraParticipant.(InEligible)'
			WHEN 7 	THEN 'Error There was a Problem Inserting data into  DataOutBelcanCeridianCobraParticipant (Entitlement to Medicare).'
			WHEN 8 	THEN 'Error There was a Problem Populating data into DataOutBelcanCeridianCobraParticipant (Medical).'
			WHEN 9 	THEN 'Error There was a Problem Populating data into DataOutBelcanCeridianCobraParticipant (Dental).'
			WHEN 10	THEN 'Error There was a Problem Populating data into DataOutBelcanCeridianCobraParticipant (FSA).'
			WHEN 11 THEN 'Error There was a Problem Populating data into DataOutBelcanCeridianCobraDependent (Medical).'
			WHEN 12	THEN 'Error There was a Problem Populating data into DataOutBelcanCeridianCobraDependent (Dental).'
			WHEN 13	THEN 'Error There was a Problem Populating data into DataOutBelcanCeridianCobraParticipant (Death Dependent).'
			WHEN 14	THEN 'Error There was a Problem Populating data into DataOutBelcanCeridianCobraDependent (Termination Dependent).'
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
