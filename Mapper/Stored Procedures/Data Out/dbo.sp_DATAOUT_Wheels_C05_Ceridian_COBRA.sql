CREATE PROCEDURE stage.sp_DATAOUT_Wheels_C05_Ceridian_COBRA
										(	
										@intEmployersID 	as int, 
										@intJobsID 			as int,
										@intFileLoadLogID	as int
										)

AS

/******************************************************************
Purpose :   This will Populate The DataOutICWC06CobraSubscriber table

Inputs  :   EmployersID	@mapEmployersId 
			JobID		@mapJobsId 
		
Returns :   None

Authors :	Christopher Richards	Created		12/30/2002

History : 	Richard W. Collins		Modified	03/23/2006		TD #1182 (BAEDI) 	ITG #35524
			Bug fix to correct COBRA records not being marked for dependents. 
*******************************************************************/

DECLARE	@intError		int
DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)
DECLARE	@cFSAGoalAmt	char(7)

DECLARE	@dteBeginDate	datetime

/*
	DECLARE @intEmployersID 	int
	DECLARE @intJobsID			int
	DECLARE	@intFileLoadLogID	int
	SET @intEmployersID 		= 22
	SET @intJobsID 				= 332
	SET	@intFileLoadLogID		= -1
*/

SET NOCOUNT ON

SET @cFSAGoalAmt = '0000.00'

--Delete the Tables associated with the Job
DELETE
FROM	DataOutCeridianCOBRAHeader
WHERE	mapJobsID = @intJobsID

DELETE
FROM	DataOutCeridianCOBRAParticipant
WHERE	mapJobsID = @intJobsID

DELETE
FROM	DataOutCeridianCOBRADependent
WHERE	mapJobsID = @intJobsID

DELETE
FROM	DataOutCeridianCOBRATrailer
WHERE	mapJobsID = @intJobsID

IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 1
		GOTO 	ERRORHANDLER
	END


/************************************************************
-- Insert new PERSON Data when Employee TERMD
************************************************************/
INSERT	INTO DataOutCeridianCOBRAParticipant(
		[mapEmployersID],
		[mapJobsID],
		[mapFileLoadLogID],
		--[RecordID],
		[PersonsID],
		[PersonsMapperID],
		[DependentsMapperID],
		[MapperID],
		[DependentsID],
		[RecordSource],
		[RecType],
		[AcctNum],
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
		[Reserved19],
		[Marital],
		[CountryCode],
		[RevisionFlag],
		[QECode],
		[QEDate],
		[BenTermDt],
		[PaidThru],
		[EmplNum],
		[EventType],
		[Reserved29],
		[FSAAmount],
		[Reserved31],
		[HireDate],
		[MedCar],
		[MedOpt],
		[MedFamStat],
		[DentCar],
		[DentOpt],
		[DentFamStat],
		[Filler39],
		[EmployeeLastName],
		[EmployeeFirstName],
		[EmployeeMiddleInitial],
		[Reserved43],
		[WaitBeginDt],
		[MedCovDt],
		[Reserved46],
		[MedicalOptionsID],
		[MedicalOptionEmployerKey],
		[MedicaleeCoverageLevelsID],
		[MedicalPDCCRecordID],
		[DentalOptionsID],
		[DentalOptionEmployerKey],
		[DentaleeCoverageLevelsID],
		[DentalPDCCRecordID],
		[FSAOptionEmployerKey],
		[ErrorFlag],
		[ActionFlag]
	)
	(
	SELECT 		DISTINCT
				P.[mapEmployersID],                                               -- [mapEmployersID]
				P.[mapJobsID],                                                    -- [mapJobsID]
				P.[mapFileLoadLogID],                                             -- [mapFileLoadLogID]
				--[RecordID],                                                     -- [RecordID]
				P.[PersonsID],                                                    -- [PersonsID]
				P.[MapperID],                                              -- [PersonsMapperID]
				NULL,                                           -- [DependentsMapperID]
				P.[MapperID],                                                     -- [MapperID]
				NULL,                                                 -- [DependentsID]
				'P',                                                 -- [RecordSource]
				NULL,                                                      -- [RecType]
				NULL,                                                      -- [AcctNum]
				NULL, -- [DivCode]
				NULL,                                                     -- [UnitCode]
				P.LastName,                                                        -- [LName]
				P.FirstName,                                                        -- [FName]
				P.MiddleName,                                                           -- [MI]
				P.Address,                                                      -- [Street1]
				P.Address2,                                                      -- [Street2]
				P.City,                                                         -- [City]
				P.State,                                                        -- [State]
				P.Zip,                                                          -- [Zip]
				P.HomePhone,                                                        -- [Phone]
				P.eeGenderID,                                                       -- [Gender]
				P.SSN,                                                          -- [SSN]
				P.DateOfBirth,                                                          -- [DOB]
				P.SSN,                                                         -- [ESSN]
				'0',                                                         -- [Relt]
				NULL,                                                   -- [Reserved19]
				P.eeMaritalStatusID,                                                      -- [Marital]
				NULL,                                                  -- [CountryCode]
				NULL,                                                 -- [RevisionFlag]
				NULL, --PDCC.eeEventsID,                                                       -- [QECode]
				NULL, --PDCC.EventDate,                                                       -- [QEDate]
				NULL, --PDCC.CoverageEndDate,                                                    -- [BenTermDt]
				NULL,                                                     -- [PaidThru]
				NULL,                                                      -- [EmplNum]
				NULL, --PDCC.eeEventsID,                                                    -- [EventType]
				NULL,                                                   -- [Reserved29]
				@cFSAGoalAmt,                                                    -- [FSAAmount]
				NULL,                                                   -- [Reserved31]
				P.HireDate,                                                     -- [HireDate]
				NULL,                                                       -- [MedCar]
				NULL,                                                       -- [MedOpt]
				NULL,                                                   -- [MedFamStat]
				NULL,                                                      -- [DentCar]
				NULL,                                                      -- [DentOpt]
				NULL,                                                  -- [DentFamStat]
				NULL,                                                     -- [Filler39]
				P.LastName,                                             -- [EmployeeLastName]
				P.FirstName,                                            -- [EmployeeFirstName]
				P.MiddleName,                                        -- [EmployeeMiddleInitial]
				NULL,                                                   -- [Reserved43]
				P.HireDate,                                                  -- [WaitBeginDt]
				NULL,                                                     -- [MedCovDt]
				NULL,                                                   -- [Reserved46]
				NULL,                                             -- [MedicalOptionsID]
				NULL,                                     -- [MedicalOptionEmployerKey]
				NULL,                                    -- [MedicaleeCoverageLevelsID]
				NULL,                                          -- [MedicalPDCCRecordID]
				NULL,                                              -- [DentalOptionsID]
				NULL,                                      -- [DentalOptionEmployerKey]
				NULL,                                 -- [DentaleeCoverageLevelsID]
				NULL,                                           -- [DentalPDCCRecordID]
				NULL,                                         -- [FSAOptionEmployerKey]
				NULL,                                                    -- [ErrorFlag]
				'T'                                                   -- [ActionFlag]
		FROM 	Persons45 AS P
				INNER JOIN camEmployersLocation AS CEL 			ON 	CEL.EmployersID = P.EmployersID
																AND	CEL.EmployersLocationID = P.EmployersLocationID
				INNER JOIN PersonDependentCobraCoverage45 PDCC 	ON 	PDCC.EmployersID = P.EmployersID
																AND	PDCC.PersonsID = P.PersonsID
																AND	PDCC.DependentsID IS NULL
				INNER JOIN PersonCoverage45 AS PC				ON 	PC.EmployersID = P.EmployersID
																AND	PC.PersonsID = P.PersonsID
																AND PC.PersonsID = PDCC.PersonsID
																AND	PC.ProductsID = PDCC.ProductsID
																AND PC.OptionsID = PDCC.OptionsID
																AND	PC.CoverageBeginDate != PDCC.CoverageEndDate
				INNER JOIN camProducts AS PROD					ON 	PROD.EmployersID = PDCC.EmployersID
																AND	PROD.ProductsID = PDCC.ProductsID
																AND	PROD.EmployerKey IN ('1', '2', '19')	--(Medical/Vision/Dental/FSA)
				INNER JOIN camOptions AS OPT					ON 	OPT.EmployersID = PDCC.EmployersID
																AND	OPT.ProductsID = PDCC.ProductsID
																AND OPT.OptionsID = PDCC.OptionsID
																AND	OPT.OptOutFlag = 0
		WHERE 	P.mapJobsID = @intJobsID
	)
		
		
IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 2
		GOTO 	ERRORHANDLER
	END


/************************************************************
-- Insert new DEPENDENT Data for Divorce / Seperation
************************************************************/
INSERT	INTO DataOutCeridianCOBRAParticipant(
		[mapEmployersID],
		[mapJobsID],
		[mapFileLoadLogID],
		--[RecordID],
		[PersonsID],
		[PersonsMapperID],
		[DependentsMapperID],
		[MapperID],
		[DependentsID],
		[RecordSource],
		[RecType],
		[AcctNum],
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
		[Reserved19],
		[Marital],
		[CountryCode],
		[RevisionFlag],
		[QECode],
		[QEDate],
		[BenTermDt],
		[PaidThru],
		[EmplNum],
		[EventType],
		[Reserved29],
		[FSAAmount],
		[Reserved31],
		[HireDate],
		[MedCar],
		[MedOpt],
		[MedFamStat],
		[DentCar],
		[DentOpt],
		[DentFamStat],
		[Filler39],
		[EmployeeLastName],
		[EmployeeFirstName],
		[EmployeeMiddleInitial],
		[Reserved43],
		[WaitBeginDt],
		[MedCovDt],
		[Reserved46],
		[MedicalOptionsID],
		[MedicalOptionEmployerKey],
		[MedicaleeCoverageLevelsID],
		[MedicalPDCCRecordID],
		[DentalOptionsID],
		[DentalOptionEmployerKey],
		[DentaleeCoverageLevelsID],
		[DentalPDCCRecordID],
		[FSAOptionEmployerKey],
		[ErrorFlag],
		[ActionFlag]
	)
	(
	SELECT 		DISTINCT
				P.[mapEmployersID],                                               -- [mapEmployersID]
				P.[mapJobsID],                                                    -- [mapJobsID]
				P.[mapFileLoadLogID],                                             -- [mapFileLoadLogID]
				--[RecordID],                                                     -- [RecordID]
				P.[PersonsID],                                                    -- [PersonsID]
				P.[MapperID],                                              -- [PersonsMapperID]
				D.[MapperID],                                           -- [DependentsMapperID]
				D.[MapperID],                                                     -- [MapperID]
				D.DependentsID,                                                 -- [DependentsID]
				'P',                                                 -- [RecordSource]
				NULL,                                                      -- [RecType]
				NULL,                                                      -- [AcctNum]
				NULL,                                                      -- [DivCode]
				NULL,                                                     -- [UnitCode]
				D.LastName,                                                        -- [LName]
				D.FirstName,                                                        -- [FName]
				D.MiddleName,                                                           -- [MI]
				Address = CASE D.SameAddressAsPerson
								WHEN 1 THEN P.Address
								WHEN 0 THEN D.Address
							END,                                                      -- [Street1]
				Address2 = CASE D.SameAddressAsPerson
								WHEN 1 THEN P.Address2
								WHEN 0 THEN D.Address2
							END,                                                      -- [Street2]
				City = CASE D.SameAddressAsPerson
								WHEN 1 THEN P.City
								WHEN 0 THEN D.City
							END,                                                         -- [City]
				State = CASE D.SameAddressAsPerson
								WHEN 1 THEN P.State
								WHEN 0 THEN D.State
							END,                                                        -- [State]
				ZIP = CASE D.SameAddressAsPerson
								WHEN 1 THEN P.Zip
								WHEN 0 THEN D.Zip
							END,                                                        -- [Zip]
				HomePhone = CASE D.SameAddressAsPerson
								WHEN 1 THEN P.HomePhone
								WHEN 0 THEN D.HomePhone
							END,                                                        -- [Phone]
				D.eeGenderID,                                                       -- [Gender]
				D.SSN,                                                          -- [SSN]
				D.DateOfBirth,                                                          -- [DOB]
				D.SSN,                                                         -- [ESSN]
				-- '0',                                                         -- [Relt]
				D.[eeDependentRelationID],                                      -- [Relt]
				NULL,                                                   -- [Reserved19]
				D.eeMaritalStatusID,                                                      -- [Marital]
				NULL,                                                  -- [CountryCode]
				NULL,                                                 -- [RevisionFlag]
				NULL, --PDCC.eeEventsID,                                                       -- [QECode]
				NULL, --PDCC.EventDate,                                                       -- [QEDate]
				NULL, --PDCC.CoverageEndDate,                                                    -- [BenTermDt]
				NULL,                                                     -- [PaidThru]
				NULL,                                                      -- [EmplNum]
				NULL, --PDCC.eeEventsID,                                                    -- [EventType]
				NULL,                                                   -- [Reserved29]
				@cFSAGoalAmt,                                                    -- [FSAAmount]
				NULL,                                                   -- [Reserved31]
				P.HireDate,                                                     -- [HireDate]
				NULL,                                                       -- [MedCar]
				NULL,                                                       -- [MedOpt]
				NULL,                                                   -- [MedFamStat]
				NULL,                                                      -- [DentCar]
				NULL,                                                      -- [DentOpt]
				NULL,                                                  -- [DentFamStat]
				NULL,                                                     -- [Filler39]
				P.LastName,                                             -- [EmployeeLastName]
				P.FirstName,                                            -- [EmployeeFirstName]
				P.MiddleName,                                        -- [EmployeeMiddleInitial]
				NULL,                                                   -- [Reserved43]
				P.HireDate,                                                  -- [WaitBeginDt]
				NULL,                                                     -- [MedCovDt]
				NULL,                                                   -- [Reserved46]
				NULL,                                             -- [MedicalOptionsID]
				NULL,                                     -- [MedicalOptionEmployerKey]
				NULL,                                    -- [MedicaleeCoverageLevelsID]
				NULL,                                          -- [MedicalPDCCRecordID]
				NULL,                                              -- [DentalOptionsID]
				NULL,                                      -- [DentalOptionEmployerKey]
				NULL,                                     -- [DentaleeCoverageLevelsID]
				NULL,                                           -- [DentalPDCCRecordID]
				NULL,                                         -- [FSAOptionEmployerKey]
				NULL,                                                    -- [ErrorFlag]
				'T'                                                   -- [ActionFlag]
		FROM 	Persons45 AS P
				INNER JOIN camEmployersLocation AS CEL 			ON 	CEL.EmployersID = P.EmployersID
																AND	CEL.EmployersLocationID = P.EmployersLocationID
				INNER JOIN Dependents45 AS D 					ON 	D.PersonsID = P.PersonsID
				INNER JOIN PersonDependentCobraCoverage45 PDCC 	ON 	PDCC.EmployersID = P.EmployersID
																AND	PDCC.PersonsID = P.PersonsID
																AND PDCC.DependentsID = D.DependentsID
																AND	PDCC.eeEventsID IN (11, 12) -- Divorce / Legal Seperation
				INNER JOIN PersonCoverage45 AS PC				ON 	PC.EmployersID = P.EmployersID
																AND	PC.PersonsID = P.PersonsID
																AND PC.PersonsID = PDCC.PersonsID
																AND	PC.ProductsID = PDCC.ProductsID
																AND PC.OptionsID = PDCC.OptionsID
				INNER JOIN DependentCoverage45 AS DC 			ON 	DC.DependentsID = D.DependentsID
																AND DC.PersonsCoverageID = PC.PersonsCoverageID
																AND	DC.CoverageBeginDate != PDCC.CoverageEndDate
				INNER JOIN camProducts AS PROD					ON 	PROD.EmployersID = PDCC.EmployersID
																AND	PROD.ProductsID = PDCC.ProductsID
																AND	PROD.EmployerKey IN ('1', '2', '19')	--(Medical/Vision/Dental/FSA)
				INNER JOIN camOptions AS OPT					ON 	OPT.EmployersID = PDCC.EmployersID
																AND	OPT.ProductsID = PDCC.ProductsID
																AND OPT.OptionsID = PDCC.OptionsID
																AND	OPT.OptOutFlag = 0
				INNER JOIN cameeEvents AS EVNT					ON 	EVNT.eeEventsID = DC.eeEventID
				INNER JOIN cameeDependentRelation AS DR			ON 	DR.[eeDependentRelationID] = D.[eeDependentRelationID]
																AND	DR.RelationType IN (2, 3)	--Spouse / Domestic Partner
		WHERE 	P.mapJobsID = @intJobsID
		AND		P.DeathDate IS NULL
	)
		
IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 3
		GOTO 	ERRORHANDLER
	END


/************************************************************
-- Insert new DEPENDENT Data for NOT Divorce / Seperation
************************************************************/
INSERT	INTO DataOutCeridianCOBRAParticipant(
		[mapEmployersID],
		[mapJobsID],
		[mapFileLoadLogID],
		--[RecordID],
		[PersonsID],
		[PersonsMapperID],
		[DependentsMapperID],
		[MapperID],
		[DependentsID],
		[RecordSource],
		[RecType],
		[AcctNum],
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
		[Reserved19],
		[Marital],
		[CountryCode],
		[RevisionFlag],
		[QECode],
		[QEDate],
		[BenTermDt],
		[PaidThru],
		[EmplNum],
		[EventType],
		[Reserved29],
		[FSAAmount],
		[Reserved31],
		[HireDate],
		[MedCar],
		[MedOpt],
		[MedFamStat],
		[DentCar],
		[DentOpt],
		[DentFamStat],
		[Filler39],
		[EmployeeLastName],
		[EmployeeFirstName],
		[EmployeeMiddleInitial],
		[Reserved43],
		[WaitBeginDt],
		[MedCovDt],
		[Reserved46],
		[MedicalOptionsID],
		[MedicalOptionEmployerKey],
		[MedicaleeCoverageLevelsID],
		[MedicalPDCCRecordID],
		[DentalOptionsID],
		[DentalOptionEmployerKey],
		[DentaleeCoverageLevelsID],
		[DentalPDCCRecordID],
		[FSAOptionEmployerKey],
		[ErrorFlag],
		[ActionFlag]
	)
	(
	SELECT 		DISTINCT
				P.[mapEmployersID],                                               -- [mapEmployersID]
				P.[mapJobsID],                                                    -- [mapJobsID]
				P.[mapFileLoadLogID],                                             -- [mapFileLoadLogID]
				--[RecordID],                                                     -- [RecordID]
				P.[PersonsID],                                                    -- [PersonsID]
				P.[MapperID],                                              -- [PersonsMapperID]
				D.[MapperID],                                           -- [DependentsMapperID]
				D.[MapperID],                                                     -- [MapperID]
				D.DependentsID,                                                 -- [DependentsID]
				'P',                                                 -- [RecordSource]
				NULL,                                                      -- [RecType]
				NULL,                                                      -- [AcctNum]
				NULL,                                                      -- [DivCode]
				NULL,                                                     -- [UnitCode]
				D.LastName,                                                        -- [LName]
				D.FirstName,                                                        -- [FName]
				D.MiddleName,                                                           -- [MI]
				Address = CASE D.SameAddressAsPerson
								WHEN 1 THEN P.Address
								WHEN 0 THEN D.Address
							END,                                                      -- [Street1]
				Address2 = CASE D.SameAddressAsPerson
								WHEN 1 THEN P.Address2
								WHEN 0 THEN D.Address2
							END,                                                      -- [Street2]
				City = CASE D.SameAddressAsPerson
								WHEN 1 THEN P.City
								WHEN 0 THEN D.City
							END,                                                         -- [City]
				State = CASE D.SameAddressAsPerson
								WHEN 1 THEN P.State
								WHEN 0 THEN D.State
							END,                                                        -- [State]
				ZIP = CASE D.SameAddressAsPerson
								WHEN 1 THEN P.Zip
								WHEN 0 THEN D.Zip
							END,                                                        -- [Zip]
				HomePhone = CASE D.SameAddressAsPerson
								WHEN 1 THEN P.HomePhone
								WHEN 0 THEN D.HomePhone
							END,                                                        -- [Phone]
				D.eeGenderID,                                                       -- [Gender]
				D.SSN,                                                          -- [SSN]
				D.DateOfBirth,                                                          -- [DOB]
				D.SSN,                                                         -- [ESSN]
				-- '0',                                                         -- [Relt]
				D.[eeDependentRelationID],                                                         -- [Relt]
				NULL,                                                   -- [Reserved19]
				D.eeMaritalStatusID,                                                      -- [Marital]
				NULL,                                                  -- [CountryCode]
				NULL,                                                 -- [RevisionFlag]
				NULL, --PDCC.eeEventsID,                                                       -- [QECode]
				NULL, --PDCC.EventDate,                                                       -- [QEDate]
				NULL, --PDCC.CoverageEndDate,                                                    -- [BenTermDt]
				NULL,                                                     -- [PaidThru]
				NULL,                                                      -- [EmplNum]
				NULL, --PDCC.eeEventsID,                                                    -- [EventType]
				NULL,                                                   -- [Reserved29]
				@cFSAGoalAmt,                                                    -- [FSAAmount]
				NULL,                                                   -- [Reserved31]
				P.HireDate,                                                     -- [HireDate]
				NULL,                                                       -- [MedCar]
				NULL,                                                       -- [MedOpt]
				NULL,                                                   -- [MedFamStat]
				NULL,                                                      -- [DentCar]
				NULL,                                                      -- [DentOpt]
				NULL,                                                  -- [DentFamStat]
				NULL,                                                     -- [Filler39]
				P.LastName,                                             -- [EmployeeLastName]
				P.FirstName,                                            -- [EmployeeFirstName]
				P.MiddleName,                                        -- [EmployeeMiddleInitial]
				NULL,                                                   -- [Reserved43]
				P.HireDate,                                                  -- [WaitBeginDt]
				NULL,                                                     -- [MedCovDt]
				NULL,                                                   -- [Reserved46]
				NULL,                                             -- [MedicalOptionsID]
				NULL,                                     -- [MedicalOptionEmployerKey]
				NULL,                                    -- [MedicaleeCoverageLevelsID]
				NULL,                                          -- [MedicalPDCCRecordID]
				NULL,                                              -- [DentalOptionsID]
				NULL,                                      -- [DentalOptionEmployerKey]
				NULL,                                     -- [DentaleeCoverageLevelsID]
				NULL,                                           -- [DentalPDCCRecordID]
				NULL,                                         -- [FSAOptionEmployerKey]
				NULL,                                                    -- [ErrorFlag]
				'T'                                                   -- [ActionFlag]
		FROM 	Persons45 AS P
				INNER JOIN camEmployersLocation AS CEL 			ON 	CEL.EmployersID = P.EmployersID
																AND	CEL.EmployersLocationID = P.EmployersLocationID
				INNER JOIN Dependents45 AS D 					ON 	D.PersonsID = P.PersonsID
																AND	D.PersonsID NOT IN
																		(
																			SELECT	PersonsID
																			FROM	PersonDependentCobraCoverage45
																			WHERE	PersonsID = P.PersonsID
																			AND		DependentsID IS NULL
																		)
				INNER JOIN PersonDependentCobraCoverage45 PDCC 	ON 	PDCC.EmployersID = P.EmployersID
																AND	PDCC.PersonsID = P.PersonsID
																AND PDCC.DependentsID = D.DependentsID
																AND	PDCC.eeEventsID NOT IN (11, 12) -- Divorce / Legal Seperation
				INNER JOIN PersonCoverage45 AS PC				ON 	PC.EmployersID = P.EmployersID
																AND	PC.PersonsID = P.PersonsID
																AND PC.PersonsID = PDCC.PersonsID
																AND	PC.ProductsID = PDCC.ProductsID
																AND PC.OptionsID = PDCC.OptionsID
				INNER JOIN DependentCoverage45 AS DC 			ON 	DC.DependentsID = D.DependentsID
																AND DC.PersonsCoverageID = PC.PersonsCoverageID
																AND	DC.CoverageBeginDate != PDCC.CoverageEndDate
				INNER JOIN camProducts AS PROD					ON 	PROD.EmployersID = PDCC.EmployersID
																AND	PROD.ProductsID = PDCC.ProductsID
																AND	PROD.EmployerKey IN ('1', '2', '19')	--(Medical/Vision/Dental/FSA)
				INNER JOIN camOptions AS OPT					ON 	OPT.EmployersID = PDCC.EmployersID
																AND	OPT.ProductsID = PDCC.ProductsID
																AND OPT.OptionsID = PDCC.OptionsID
																AND	OPT.OptOutFlag = 0
				INNER JOIN cameeEvents AS EVNT					ON 	EVNT.eeEventsID = DC.eeEventID
				INNER JOIN cameeDependentRelation AS DR			ON 	DR.[eeDependentRelationID] = D.[eeDependentRelationID]
		WHERE 	P.mapJobsID = @intJobsID
	)
		
IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 13
		GOTO 	ERRORHANDLER
	END


/************************************************************
-- Insert new DEPENDENT Data for termed?
************************************************************/
INSERT	INTO DataOutCeridianCOBRAParticipant(
		[mapEmployersID],
		[mapJobsID],
		[mapFileLoadLogID],
		--[RecordID],
		[PersonsID],
		[PersonsMapperID],
		[DependentsMapperID],
		[MapperID],
		[DependentsID],
		[RecordSource],
		[RecType],
		[AcctNum],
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
		[Reserved19],
		[Marital],
		[CountryCode],
		[RevisionFlag],
		[QECode],
		[QEDate],
		[BenTermDt],
		[PaidThru],
		[EmplNum],
		[EventType],
		[Reserved29],
		[FSAAmount],
		[Reserved31],
		[HireDate],
		[MedCar],
		[MedOpt],
		[MedFamStat],
		[DentCar],
		[DentOpt],
		[DentFamStat],
		[Filler39],
		[EmployeeLastName],
		[EmployeeFirstName],
		[EmployeeMiddleInitial],
		[Reserved43],
		[WaitBeginDt],
		[MedCovDt],
		[Reserved46],
		[MedicalOptionsID],
		[MedicalOptionEmployerKey],
		[MedicaleeCoverageLevelsID],
		[MedicalPDCCRecordID],
		[DentalOptionsID],
		[DentalOptionEmployerKey],
		[DentaleeCoverageLevelsID],
		[DentalPDCCRecordID],
		[FSAOptionEmployerKey],
		[ErrorFlag],
		[ActionFlag]
	)
	(
	SELECT 		DISTINCT
				P.[mapEmployersID],                                               -- [mapEmployersID]
				P.[mapJobsID],                                                    -- [mapJobsID]
				P.[mapFileLoadLogID],                                             -- [mapFileLoadLogID]
				--[RecordID],                                                     -- [RecordID]
				P.[PersonsID],                                                    -- [PersonsID]
				P.[MapperID],                                              -- [PersonsMapperID]
				D.[MapperID],                                           -- [DependentsMapperID]
				D.[MapperID],                                                     -- [MapperID]
				D.DependentsID,                                                 -- [DependentsID]
				'P',                                                 -- [RecordSource]
				NULL,                                                      -- [RecType]
				NULL,                                                      -- [AcctNum]
				NULL,                                                      -- [DivCode]
				NULL,                                                     -- [UnitCode]
				D.LastName,                                                        -- [LName]
				D.FirstName,                                                        -- [FName]
				D.MiddleName,                                                           -- [MI]
				Address = CASE D.SameAddressAsPerson
								WHEN 1 THEN P.Address
								WHEN 0 THEN D.Address
							END,                                                      -- [Street1]
				Address2 = CASE D.SameAddressAsPerson
								WHEN 1 THEN P.Address2
								WHEN 0 THEN D.Address2
							END,                                                      -- [Street2]
				City = CASE D.SameAddressAsPerson
								WHEN 1 THEN P.City
								WHEN 0 THEN D.City
							END,                                                         -- [City]
				State = CASE D.SameAddressAsPerson
								WHEN 1 THEN P.State
								WHEN 0 THEN D.State
							END,                                                        -- [State]
				ZIP = CASE D.SameAddressAsPerson
								WHEN 1 THEN P.Zip
								WHEN 0 THEN D.Zip
							END,                                                        -- [Zip]
				HomePhone = CASE D.SameAddressAsPerson
								WHEN 1 THEN P.HomePhone
								WHEN 0 THEN D.HomePhone
							END,                                                        -- [Phone]
				D.eeGenderID,                                                       -- [Gender]
				D.SSN,                                                          -- [SSN]
				D.DateOfBirth,                                                          -- [DOB]
				D.SSN,                                                         -- [ESSN]
				-- '0',                                                         -- [Relt]
				D.eeDependentRelationID,                                                         -- [Relt]
				NULL,                                                   -- [Reserved19]
				D.eeMaritalStatusID,                                                      -- [Marital]
				NULL,                                                  -- [CountryCode]
				NULL,                                                 -- [RevisionFlag]
				NULL, --PDCC.eeEventsID,                                                       -- [QECode]
				NULL, --PDCC.EventDate,                                                       -- [QEDate]
				NULL, --PDCC.CoverageEndDate,                                                    -- [BenTermDt]
				NULL,                                                     -- [PaidThru]
				NULL,                                                      -- [EmplNum]
				NULL, --PDCC.eeEventsID,                                                    -- [EventType]
				NULL,                                                   -- [Reserved29]
				@cFSAGoalAmt,                                                    -- [FSAAmount]
				NULL,                                                   -- [Reserved31]
				P.HireDate,                                                     -- [HireDate]
				NULL,                                                       -- [MedCar]
				NULL,                                                       -- [MedOpt]
				NULL,                                                   -- [MedFamStat]
				NULL,                                                      -- [DentCar]
				NULL,                                                      -- [DentOpt]
				NULL,                                                  -- [DentFamStat]
				NULL,                                                     -- [Filler39]
				P.LastName,                                             -- [EmployeeLastName]
				P.FirstName,                                            -- [EmployeeFirstName]
				P.MiddleName,                                        -- [EmployeeMiddleInitial]
				NULL,                                                   -- [Reserved43]
				P.HireDate,                                                  -- [WaitBeginDt]
				NULL,                                                     -- [MedCovDt]
				NULL,                                                   -- [Reserved46]
				NULL,                                             -- [MedicalOptionsID]
				NULL,                                     -- [MedicalOptionEmployerKey]
				NULL,                                    -- [MedicaleeCoverageLevelsID]
				NULL,                                          -- [MedicalPDCCRecordID]
				NULL,                                              -- [DentalOptionsID]
				NULL,                                      -- [DentalOptionEmployerKey]
				NULL,                                     -- [DentaleeCoverageLevelsID]
				NULL,                                           -- [DentalPDCCRecordID]
				NULL,                                         -- [FSAOptionEmployerKey]
				NULL,                                                    -- [ErrorFlag]
				'T'                                                   -- [ActionFlag]
		FROM 	Persons45 AS P
				INNER JOIN camEmployersLocation AS CEL 			ON 	CEL.EmployersID = P.EmployersID
																AND	CEL.EmployersLocationID = P.EmployersLocationID
				INNER JOIN Dependents45 AS D 					ON 	D.PersonsID = P.PersonsID
																AND	D.DependentsID NOT IN
																	(
																	SELECT	DependentsID
																	FROM	DataOutCeridianCOBRAParticipant AS DO
																	WHERE	mapJobsID = @intJobsID
																	AND		DependentsID IS NOT NULL
																	)
																AND	D.PersonsID NOT IN
																	(
																	SELECT	PersonsID
																	FROM	PersonDependentCobraCoverage45
																	WHERE	PersonsID = D.PersonsID
																	AND		DependentsID IS NULL
																	)
				INNER JOIN PersonDependentCobraCoverage45 PDCC 	ON 	PDCC.EmployersID = P.EmployersID
																AND	PDCC.PersonsID = P.PersonsID
				INNER JOIN PersonCoverage45 AS PC				ON 	PC.EmployersID = P.EmployersID
																AND	PC.PersonsID = P.PersonsID
																AND PC.PersonsID = PDCC.PersonsID
																AND	PC.ProductsID = PDCC.ProductsID
																AND PC.OptionsID = PDCC.OptionsID
				INNER JOIN DependentCoverage45 AS DC 			ON 	DC.DependentsID = D.DependentsID
																AND DC.PersonsCoverageID = PC.PersonsCoverageID
																AND	PDCC.eeEventsID = DC.eeEventID	--CCR Added More Join to force strict on same event
																AND	PDCC.EventDate = DC.EventDate
																AND	DC.CoverageBeginDate != PDCC.CoverageEndDate
				INNER JOIN camProducts AS PROD					ON 	PROD.EmployersID = P.EmployersID
																AND	PROD.ProductsID = PDCC.ProductsID
																AND	PROD.EmployerKey IN ('1', '2', '19')	--(Medical/Vision/Dental/FSA)
				INNER JOIN camOptions AS OPT					ON 	OPT.EmployersID = P.EmployersID
																AND	OPT.ProductsID = PDCC.ProductsID
																AND OPT.OptionsID = PDCC.OptionsID
																AND	OPT.OptOutFlag = 0
				INNER JOIN cameeEvents AS EVNT					ON 	EVNT.eeEventsID = DC.eeEventID
				INNER JOIN cameeDependentRelation AS DR			ON 	DR.eeDependentRelationID = D.eeDependentRelationID
		WHERE 	P.mapJobsID = @intJobsID
		-- TD #1182 - Corrected bug in pulling unaffected dependents - we only want terminations
		AND		PDCC.eeEventsID Not In (11,12,16,37)
		)
		
IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 4
		GOTO 	ERRORHANDLER
	END


INSERT	INTO DataOutCeridianCOBRADependent(
		[mapEmployersID],
		[mapJobsID],
		[mapFileLoadLogID],
		--[RecordID],
		[PersonsID],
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
		[Filler20],
		[WaitBeginDt],
		[MedCovDt],
		[Reserved26],
		[Filler28],
		[ErrorFlag],
		[ActionFlag]
	)
	(
	SELECT	DISTINCT
			D.[mapEmployersID],                                               -- [mapEmployersID]
			D.[mapJobsID],                                                    -- [mapJobsID]
			D.[mapFileLoadLogID],                                             -- [mapFileLoadLogID]
			--[RecordID],                                                     -- [RecordID]
			P.[PersonsID],                                                    -- [PersonsID]
			P.[MapperID],                                              -- [PersonsMapperID]
			D.[MapperID],                                           -- [DependentsMapperID]
			D.[MapperID],                                                     -- [MapperID]
			D.[DependentsID],                                                 -- [DependentsID]
			NULL,                                                      -- [RecType]
			P.[SSN],                                                      -- [PartSSN]
			D.[SSN],                                                          -- [SSN]
			D.[LastName],                                                        -- [LName]
			D.[FirstName],                                                        -- [FName]
			D.[MiddleName],                                                           -- [MI]
			Address = CASE D.SameAddressAsPerson
							WHEN 1 THEN P.Address
							WHEN 0 THEN D.Address
						END,                                                      -- [Street1]
			Address2 = CASE D.SameAddressAsPerson
							WHEN 1 THEN P.Address2
							WHEN 0 THEN D.Address2
						END,                                                      -- [Street2]
			City = CASE D.SameAddressAsPerson
							WHEN 1 THEN P.City
							WHEN 0 THEN D.City
						END,                                                         -- [City]
			State = CASE D.SameAddressAsPerson
							WHEN 1 THEN P.State
							WHEN 0 THEN D.State
						END,                                                        -- [State]
			ZIP = CASE D.SameAddressAsPerson
							WHEN 1 THEN P.Zip
							WHEN 0 THEN D.Zip
						END,                                                        -- [Zip]
			D.eeDependentRelationID,                                                         -- [Relt]
			D.eeGenderID,                                                       -- [Gender]
			NULL,                                                   -- [Reserved14]
			D.DateOfBirth,                                                          -- [DOB]
			NULL,                                                  -- [CountryCode]
			NULL,                                                   -- [Reserved17]
			NULL,                                                       -- [MedCov]
			NULL,                                                      -- [DentCov]
			NULL,                                                     -- [Filler20]
			NULL,                                                  -- [WaitBeginDt]
			NULL,                                                     -- [MedCovDt]
			NULL,                                                   -- [Reserved26]
			NULL,                                                     -- [Filler28]
			NULL,                                                    -- [ErrorFlag]
			'T'                                                   -- [ActionFlag]
	FROM 	Persons45 P 
			INNER JOIN Dependents45 D 						ON 	P.PersonsID = D.PersonsID
															AND	D.PersonsID IN
																	(
																		SELECT	PersonsID
																		FROM	PersonDependentCobraCoverage45
																		WHERE	PersonsID = P.PersonsID
																		AND		DependentsID IS NULL
																	)
															AND	D.DependentsID NOT IN 
																	(
																		SELECT	DependentsID
																		FROM	DataOutCeridianCOBRAParticipant
																		WHERE	mapJobsID = @intJobsID
																		AND		DependentsID IS NOT NULL
																	)
															AND	D.DependentsID NOT IN 
																	(
																		SELECT	DependentsID
																		FROM	DataOutCeridianCOBRADependent
																		WHERE	mapJobsID = @intJobsID
																		AND		DependentsID IS NOT NULL
																	)
			INNER JOIN PersonDependentCobraCoverage45  PDCC ON 	P.EmployersID = PDCC.EmployersID
															AND	P.PersonsID = PDCC.PersonsID
															AND D.DependentsID = PDCC.DependentsID
			INNER JOIN PersonCoverage45 PC 					ON 	PC.EmployersID = P.EmployersID
															AND	P.PersonsID = PC.PersonsID
															AND PDCC.PersonsID = PC.PersonsID
															AND	PDCC.ProductsID = PC.ProductsID
															AND	PDCC.OptionsID = PC.OptionsID
			INNER JOIN DependentCoverage45 DC 				ON 	D.DependentsID = DC.DependentsID 
															AND PC.PersonsCoverageID = DC.PersonsCoverageID
															-- RWC
															--AND	PDCC.eeEventsID = DC.eeEventID	--CCR Added More Join to force strict on same event
															--AND	PDCC.EventDate = DC.EventDate
															AND	DC.CoverageBeginDate != PDCC.CoverageEndDate
			INNER JOIN camProducts PROD 					ON 	PROD.EmployersID = PDCC.EmployersID
															AND	PDCC.ProductsID = PROD.ProductsID
															AND	PROD.EmployerKey IN ('1', '2', '19')	--(Medical/Vision/Dental/FSA)
			INNER JOIN camOptions OPT 						ON 	OPT.EmployersID = PDCC.EmployersID
															AND	PDCC.OptionsID = OPT.OptionsID
															AND PDCC.ProductsID = OPT.ProductsID
															AND	OPT.OptOutFlag = 0
	WHERE 	P.[mapJobsID] = @intJobsID
	)


INSERT	INTO DataOutCeridianCOBRADependent(
		[mapEmployersID],
		[mapJobsID],
		[mapFileLoadLogID],
		--[RecordID],
		[PersonsID],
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
		[Filler20],
		[WaitBeginDt],
		[MedCovDt],
		[Reserved26],
		[Filler28],
		[ErrorFlag],
		[ActionFlag]
	)
	(
	SELECT	DISTINCT
			D.[mapEmployersID],                                               -- [mapEmployersID]
			D.[mapJobsID],                                                    -- [mapJobsID]
			D.[mapFileLoadLogID],                                             -- [mapFileLoadLogID]
			--[RecordID],                                                     -- [RecordID]
			P.[PersonsID],                                                    -- [PersonsID]
			P.[MapperID],                                              -- [PersonsMapperID]
			D.[MapperID],                                           -- [DependentsMapperID]
			D.[MapperID],                                                     -- [MapperID]
			D.[DependentsID],                                                 -- [DependentsID]
			NULL,                                                      -- [RecType]
			P.[SSN],                                                      -- [PartSSN]
			D.[SSN],                                                          -- [SSN]
			D.[LastName],                                                        -- [LName]
			D.[FirstName],                                                        -- [FName]
			D.[MiddleName],                                                           -- [MI]
			Address = CASE D.SameAddressAsPerson
							WHEN 1 THEN P.Address
							WHEN 0 THEN D.Address
						END,                                                      -- [Street1]
			Address2 = CASE D.SameAddressAsPerson
							WHEN 1 THEN P.Address2
							WHEN 0 THEN D.Address2
						END,                                                      -- [Street2]
			City = CASE D.SameAddressAsPerson
							WHEN 1 THEN P.City
							WHEN 0 THEN D.City
						END,                                                         -- [City]
			State = CASE D.SameAddressAsPerson
							WHEN 1 THEN P.State
							WHEN 0 THEN D.State
						END,                                                        -- [State]
			ZIP = CASE D.SameAddressAsPerson
							WHEN 1 THEN P.Zip
							WHEN 0 THEN D.Zip
						END,                                                        -- [Zip]
			D.eeDependentRelationID,                                                         -- [Relt]
			D.eeGenderID,                                                       -- [Gender]
			NULL,                                                   -- [Reserved14]
			D.DateOfBirth,                                                          -- [DOB]
			NULL,                                                  -- [CountryCode]
			NULL,                                                   -- [Reserved17]
			NULL,                                               -- [MedCov]
			NULL,                                                      -- [DentCov]
			NULL,                                                     -- [Filler20]
			NULL,                                                  -- [WaitBeginDt]
			NULL,                                                     -- [MedCovDt]
			NULL,                                                   -- [Reserved26]
			NULL,                                                     -- [Filler28]
			NULL,                                                    -- [ErrorFlag]
			'T'                                                   -- [ActionFlag]
	FROM 	Persons45 P 
			INNER JOIN Dependents45 D 						ON 	P.PersonsID = D.PersonsID
															AND	D.PersonsID IN
																(
																	SELECT	PersonsID
																	FROM	PersonDependentCobraCoverage45
																	WHERE	PersonsID = P.PersonsID
																	AND		DependentsID IS NULL
																)
															AND	D.DependentsID NOT IN 
																(
																	SELECT	DependentsID
																	FROM	DataOutCeridianCOBRADependent
																	WHERE	mapJobsID = @intJobsID
																	AND		DependentsID IS NOT NULL
																)
			INNER JOIN PersonDependentCobraCoverage45  PDCC ON 	P.EmployersID = PDCC.EmployersID
															AND	P.PersonsID = PDCC.PersonsID
			INNER JOIN PersonCoverage45 PC 					ON 	PC.EmployersID = P.EmployersID
															AND	P.PersonsID = PC.PersonsID
															AND PDCC.PersonsID = PC.PersonsID
															AND	PDCC.ProductsID = PC.ProductsID
															AND	PDCC.OptionsID = PC.OptionsID
			INNER JOIN DependentCoverage45 DC 				ON 	D.DependentsID = DC.DependentsID 
															AND PC.PersonsCoverageID = DC.PersonsCoverageID
															-- RWC
															--AND	PDCC.eeEventsID = DC.eeEventID	--CCR Added More Join to force strict on same event
															--AND	PDCC.EventDate = DC.EventDate
															AND DC.CoverageBeginDate != PDCC.CoverageEndDate
			INNER JOIN camProducts PROD 					ON 	PROD.EmployersID = PDCC.EmployersID
															AND	PDCC.ProductsID = PROD.ProductsID
															AND	PROD.EmployerKey IN ('1', '2', '19')	--(Medical/Vision/Dental/FSA)
			INNER JOIN camOptions OPT 						ON 	OPT.EmployersID = PDCC.EmployersID
															AND	PDCC.OptionsID = OPT.OptionsID
															AND PDCC.ProductsID = OPT.ProductsID
															AND	OPT.OptOutFlag = 0
	WHERE 	P.[mapJobsID] = @intJobsID
	AND		P.TerminationDate IS NOT NULL
	)


/************************************************************
************************************************************
************************************************************
			New Hires
************************************************************
************************************************************
************************************************************/


/************************************************************
-- Insert new PERSON Data for NEW HIRE
************************************************************/
INSERT	INTO DataOutCeridianCOBRAParticipant(
		[mapEmployersID],
		[mapJobsID],
		[mapFileLoadLogID],
		--[RecordID],
		[PersonsID],
		[PersonsMapperID],
		[DependentsMapperID],
		[MapperID],
		[DependentsID],
		[RecordSource],
		[RecType],
		[AcctNum],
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
		[Reserved19],
		[Marital],
		[CountryCode],
		[RevisionFlag],
		[QECode],
		[QEDate],
		[BenTermDt],
		[PaidThru],
		[EmplNum],
		[EventType],
		[Reserved29],
		[FSAAmount],
		[Reserved31],
		[HireDate],
		[MedCar],
		[MedOpt],
		[MedFamStat],
		[DentCar],
		[DentOpt],
		[DentFamStat],
		[Filler39],
		[EmployeeLastName],
		[EmployeeFirstName],
		[EmployeeMiddleInitial],
		[Reserved43],
		[WaitBeginDt],
		[MedCovDt],
		[Reserved46],
		[MedicalOptionsID],
		[MedicalOptionEmployerKey],
		[MedicaleeCoverageLevelsID],
		[MedicalPDCCRecordID],
		[DentalOptionsID],
		[DentalOptionEmployerKey],
		[DentaleeCoverageLevelsID],
		[DentalPDCCRecordID],
		[FSAOptionEmployerKey],
		[ErrorFlag],
		[ActionFlag]
	)
	(
	SELECT 		DISTINCT
				P.[mapEmployersID],                                               -- [mapEmployersID]
				P.[mapJobsID],                                                    -- [mapJobsID]
				P.[mapFileLoadLogID],                                             -- [mapFileLoadLogID]
				--[RecordID],                                                     -- [RecordID]
				P.[PersonsID],                                                    -- [PersonsID]
				P.[MapperID],                                              -- [PersonsMapperID]
				NULL,                                           -- [DependentsMapperID]
				P.[MapperID],                                                     -- [MapperID]
				NULL,                                                 -- [DependentsID]
				'P',                                                 -- [RecordSource]
				NULL,                                                      -- [RecType]
				NULL,                                                      -- [AcctNum]
				NULL,                                                      -- [DivCode]
				NULL,                                                     -- [UnitCode]
				P.LastName,                                                        -- [LName]
				P.FirstName,                                                        -- [FName]
				P.MiddleName,                                                           -- [MI]
				P.Address,                                                      -- [Street1]
				P.Address2,                                                      -- [Street2]
				P.City,                                                         -- [City]
				P.State,                                                        -- [State]
				P.Zip,                                                          -- [Zip]
				P.HomePhone,                                                        -- [Phone]
				P.eeGenderID,                                                       -- [Gender]
				P.SSN,                                                          -- [SSN]
				P.DateOfBirth,                                                          -- [DOB]
				P.SSN,                                                         -- [ESSN]
				'0',                                                         -- [Relt]
				NULL,                                                   -- [Reserved19]
				P.eeMaritalStatusID,                                                      -- [Marital]
				NULL,                                                  -- [CountryCode]
				NULL,                                                 -- [RevisionFlag]
				NULL, --PDCC.eeEventsID,                                                       -- [QECode]
				NULL, --PDCC.EventDate,                                                       -- [QEDate]
				NULL, --PDCC.CoverageEndDate,                                                    -- [BenTermDt]
				NULL,                                                     -- [PaidThru]
				NULL,                                                      -- [EmplNum]
				NULL, --PDCC.eeEventsID,                                                    -- [EventType]
				NULL,                                                   -- [Reserved29]
				@cFSAGoalAmt,                                                    -- [FSAAmount]
				NULL,                                                   -- [Reserved31]
				P.HireDate,                                                     -- [HireDate]
				NULL,                                                       -- [MedCar]
				NULL,                                                       -- [MedOpt]
				NULL,                                                   -- [MedFamStat]
				NULL,                                                      -- [DentCar]
				NULL,                                                      -- [DentOpt]
				NULL,                                                  -- [DentFamStat]
				NULL,                                                     -- [Filler39]
				P.LastName,                                             -- [EmployeeLastName]
				P.FirstName,                                            -- [EmployeeFirstName]
				P.MiddleName,                                        -- [EmployeeMiddleInitial]
				NULL,                                                   -- [Reserved43]
				P.HireDate,                                                  -- [WaitBeginDt]
				NULL,                                                     -- [MedCovDt]
				NULL,                                                   -- [Reserved46]
				NULL,                                             -- [MedicalOptionsID]
				NULL,                                     -- [MedicalOptionEmployerKey]
				NULL,                                    -- [MedicaleeCoverageLevelsID]
				NULL,                                          -- [MedicalPDCCRecordID]
				NULL,                                              -- [DentalOptionsID]
				NULL,                                      -- [DentalOptionEmployerKey]
				NULL,                                     -- [DentaleeCoverageLevelsID]
				NULL,                                           -- [DentalPDCCRecordID]
				NULL,                                         -- [FSAOptionEmployerKey]
				NULL,                                                    -- [ErrorFlag]
				'N'                                                   -- [ActionFlag]
		FROM 	Persons45 AS P
				INNER JOIN PersonCoverage45 AS PC						ON 	PC.EmployersID = P.EmployersID
																		AND	PC.PersonsID = P.PersonsID
																		AND	PC.CoverageEndDate IS NULL
																		AND	PC.eeEventID = 1
				INNER JOIN camProducts AS PROD							ON 	PROD.EmployersID = PC.EmployersID
																		AND	PROD.ProductsID = PC.ProductsID
																		AND	PROD.EmployerKey IN ('1', '2', '19')	--(Medical/Vision/Dental/FSA)
				INNER JOIN camOptions AS OPT							ON 	OPT.EmployersID = PC.EmployersID
																		AND	OPT.ProductsID = PC.ProductsID
																		AND OPT.OptionsID = PC.OptionsID
																		AND	OPT.OptOutFlag = 0
				LEFT JOIN ArchiveDataOutCeridianCOBRAParticipant AS ADO ON 	P.MapperID = ADO.MapperID
																		AND ADO.ActionFlag = 'N'
		WHERE 	P.mapJobsID = @intJobsID
		AND		P.PersonsID NOT IN 
				(
					SELECT	PersonsID
					FROM	DataOutCeridianCOBRAParticipant
					WHERE	mapJobsID = @intJobsID
					AND		DependentsID IS NULL
				)
		AND		ADO.MapperID IS NULL
	)


--New Hire Dependents
INSERT	INTO DataOutCeridianCOBRADependent(
		[mapEmployersID],
		[mapJobsID],
		[mapFileLoadLogID],
		--[RecordID],
		[PersonsID],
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
		[Filler20],
		[WaitBeginDt],
		[MedCovDt],
		[Reserved26],
		[Filler28],
		[ErrorFlag],
		[ActionFlag]
	)
	(
	SELECT	DISTINCT
			D.[mapEmployersID],                                               -- [mapEmployersID]
			D.[mapJobsID],                                                    -- [mapJobsID]
			D.[mapFileLoadLogID],                                             -- [mapFileLoadLogID]
			--[RecordID],                                                     -- [RecordID]
			P.[PersonsID],                                                    -- [PersonsID]
			P.[MapperID], -- [PersonsMapperID]
			D.[MapperID],                                           -- [DependentsMapperID]
			D.[MapperID],                                                     -- [MapperID]
			D.[DependentsID],                                                 -- [DependentsID]
			NULL,                                                      -- [RecType]
			P.[SSN],                                                      -- [PartSSN]
			D.[SSN],                                                          -- [SSN]
			D.[LastName],                                                        -- [LName]
			D.[FirstName],                                                        -- [FName]
			D.[MiddleName],                                                           -- [MI]
			Address = CASE D.SameAddressAsPerson
							WHEN 1 THEN P.Address
							WHEN 0 THEN D.Address
						END,                                                      -- [Street1]
			Address2 = CASE D.SameAddressAsPerson
							WHEN 1 THEN P.Address2
							WHEN 0 THEN D.Address2
						END,                                                      -- [Street2]
			City = CASE D.SameAddressAsPerson
							WHEN 1 THEN P.City
							WHEN 0 THEN D.City
						END,                                                         -- [City]
			State = CASE D.SameAddressAsPerson
							WHEN 1 THEN P.State
							WHEN 0 THEN D.State
						END,                                                        -- [State]
			ZIP = CASE D.SameAddressAsPerson
							WHEN 1 THEN P.Zip
							WHEN 0 THEN D.Zip
						END,                                                        -- [Zip]
			D.eeDependentRelationID,                                                         -- [Relt]
			D.eeGenderID,                                                       -- [Gender]
			NULL,                                                   -- [Reserved14]
			D.DateOfBirth,                                                          -- [DOB]
			NULL,                                                  -- [CountryCode]
			NULL,                                                   -- [Reserved17]
			NULL,                                                       -- [MedCov]
			NULL,                                                      -- [DentCov]
			NULL,                                                     -- [Filler20]
			NULL,                                                  -- [WaitBeginDt]
			NULL,                                                     -- [MedCovDt]
			NULL,                                                   -- [Reserved26]
			NULL,                                                     -- [Filler28]
			NULL,                                                    -- [ErrorFlag]
			'N'                                                   -- [ActionFlag]
	FROM 	Persons45 AS P
			INNER JOIN PersonCoverage45 AS PC					ON 	PC.EmployersID = P.EmployersID
																AND	PC.PersonsID = P.PersonsID
			INNER JOIN Dependents45 AS D						ON 	P.PersonsID = D.PersonsID
																AND	D.DependentsID NOT IN 
																	(
																		SELECT	DependentsID
																		FROM	DataOutCeridianCOBRADependent
																		WHERE	mapJobsID = @intJobsID
																		AND		DependentsID IS NOT NULL
																	)
																AND	D.DependentsID NOT IN 
																	(
																		SELECT	DependentsID
																		FROM	DataOutCeridianCOBRAParticipant
																		WHERE	mapJobsID = @intJobsID
																		AND		DependentsID IS NOT NULL
																	)
			INNER JOIN DependentCoverage45 AS DC				ON 	D.DependentsID = DC.DependentsID
																AND PC.PersonsCoverageID = DC.PersonsCoverageID
																AND	DC.CoverageEndDate IS NULL
																AND	DC.eeEventID = 1
			INNER JOIN camProducts AS PROD						ON 	PROD.EmployersID = PC.EmployersID
																AND	PROD.ProductsID = PC.ProductsID
																AND	PROD.EmployerKey IN ('1', '2', '19')	--(Medical/Vision/Dental/FSA)
			INNER JOIN camOptions AS OPT						ON 	OPT.EmployersID = PC.EmployersID
																AND	OPT.ProductsID = PC.ProductsID
																AND OPT.OptionsID = PC.OptionsID
																AND	OPT.OptOutFlag = 0
			LEFT JOIN ArchiveDataOutCeridianCOBRADependent ADO 	ON 	D.MapperID = ADO.MapperID
																AND ADO.ActionFlag = 'N'
	WHERE 	P.mapJobsID = @intJobsID
	AND		ADO.MapperID IS NULL
	)

		
IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 12
		GOTO 	ERRORHANDLER
	END


/************************************************************
-- Update Medical/Vision information for Employee
************************************************************/
UPDATE	DO
SET		[QECode] = PDCC.eeEventsID,
		[QEDate] = PDCC.EventDate,
		[BenTermDt] = PDCC.CoverageEndDate,
		[EventType] = PDCC.[eeEventsID]
FROM 	DataOutCeridianCOBRAParticipant AS DO
		INNER JOIN PersonDependentCobraCoverage45 PDCC	ON 	PDCC.PersonsID = DO.PersonsID
														AND	PDCC.DependentsID IS NULL
WHERE 	DO.mapJobsID = @intJobsID
AND		DO.DependentsID IS NULL
AND		DO.QECode IS NULL
AND		DO.ActionFlag = 'T'


UPDATE	DO
SET		[QECode] = PDCC.eeEventsID,
		[QEDate] = PDCC.EventDate,
		[BenTermDt] = PDCC.CoverageEndDate,
		[EventType] = PDCC.[eeEventsID]
FROM 	DataOutCeridianCOBRAParticipant AS DO
		INNER JOIN PersonDependentCobraCoverage45 PDCC	ON 	PDCC.PersonsID = DO.PersonsID
														AND PDCC.DependentsID = DO.DependentsID
WHERE 	DO.mapJobsID = @intJobsID
AND		PDCC.DependentsID IS NOT NULL
AND		DO.DependentsID IS NOT NULL
AND		DO.QECode IS NULL
AND		DO.ActionFlag = 'T'


UPDATE	DO
SET		[MedCar] = OPT.EmployerKey,
		[MedOpt] = OPT.EmployerKey,
		[MedFamStat] = PC.eeCoverageLevelsID,
		[MedicalOptionsID] = PC.OptionsID,
		[MedicalOptionEmployerKey] = OPT.EmployerKey,
		[MedicaleeCoverageLevelsID] = PC.eeCoverageLevelsID,
		[MedicalPDCCRecordID] = PDCC.TableRecordID,
		[MedCovDt] = PC.CoverageBeginDate
FROM 	DataOutCeridianCOBRAParticipant AS DO
		INNER JOIN PersonCoverage45 AS PC				ON 	PC.PersonsID = DO.PersonsID
		INNER JOIN camProducts AS PROD					ON 	PROD.ProductsID = PC.ProductsID
														AND	PROD.EmployerKey = '1'
		INNER JOIN camOptions AS OPT					ON 	OPT.ProductsID = PC.ProductsID
														AND OPT.OptionsID = PC.OptionsID
														AND	OPT.OptOutFlag = 0
		LEFT JOIN PersonDependentCobraCoverage45 PDCC	ON 	PC.PersonsID = PDCC.PersonsID
														AND PC.ProductsID = PDCC.ProductsID
														-- RWC 
														AND	PDCC.[PersonsID] = DO.[PersonsID]
														AND ISNULL(PDCC.[DependentsID],'') = ISNULL(DO.[DependentsID],'')
WHERE 	DO.mapJobsID = @intJobsID


UPDATE	DO
SET		[DentCar] = OPT.EmployerKey,
		[DentOpt] = OPT.EmployerKey,
		[DentFamStat] = PC.eeCoverageLevelsID,
		[DentalOptionsID] = PC.OptionsID,
		[DentalOptionEmployerKey] = OPT.EmployerKey,
		[DentaleeCoverageLevelsID] = PC.eeCoverageLevelsID,
		[DentalPDCCRecordID] = PDCC.TableRecordID
FROM 	DataOutCeridianCOBRAParticipant AS DO
		INNER JOIN PersonCoverage45 AS PC				ON 	PC.PersonsID = DO.PersonsID
		INNER JOIN camProducts AS PROD					ON 	PROD.ProductsID = PC.ProductsID
														AND	PROD.EmployerKey = '2'
		INNER JOIN camOptions AS OPT					ON 	OPT.ProductsID = PC.ProductsID
														AND OPT.OptionsID = PC.OptionsID
														AND	OPT.OptOutFlag = 0
		LEFT JOIN PersonDependentCobraCoverage45 PDCC	ON 	PC.PersonsID = PDCC.PersonsID
														AND PC.ProductsID = PDCC.ProductsID
														-- RWC 
														AND	PDCC.[PersonsID] = DO.[PersonsID]
														AND ISNULL(PDCC.[DependentsID],'') = ISNULL(DO.[DependentsID],'')
WHERE 	DO.mapJobsID = @intJobsID


UPDATE	DO
SET		[FSAAmount] = (PC.GoalAmount / 12)
FROM 	DataOutCeridianCOBRAParticipant AS DO
		INNER JOIN PersonCoverage45 AS PC				ON 	PC.PersonsID = DO.PersonsID
		INNER JOIN camProducts AS PROD					ON 	PROD.ProductsID = PC.ProductsID
														AND	PROD.EmployerKey = '19'
		INNER JOIN camOptions AS OPT					ON 	OPT.ProductsID = PC.ProductsID
														AND OPT.OptionsID = PC.OptionsID
														AND	OPT.OptOutFlag = 0
WHERE 	DO.mapJobsID = @intJobsID


UPDATE	DO
SET		[QECode] = PC.eeEventID,
		[QEDate] = PC.EventDate,
		[EventType] = PC.[eeEventID]
FROM 	DataOutCeridianCOBRAParticipant AS DO
		INNER JOIN PersonCoverage45 AS PC				ON 	PC.PersonsID = DO.PersonsID
		INNER JOIN camProducts AS PROD					ON 	PROD.ProductsID = PC.ProductsID
														AND	PROD.EmployerKey IN ('1','2','19')
		INNER JOIN camOptions AS OPT					ON 	OPT.ProductsID = PC.ProductsID
														AND OPT.OptionsID = PC.OptionsID
														AND	OPT.OptOutFlag = 0
WHERE 	DO.mapJobsID = @intJobsID
AND		DO.DependentsID IS NULL
AND		DO.ActionFlag = 'N'

-- RWC - Updated DependentCoverage to DependentCoverage45
UPDATE	DO
SET		[QECode] = DC.eeEventID,
		[QEDate] = DC.EventDate,
		[EventType] = DC.[eeEventID]
FROM 	DataOutCeridianCOBRAParticipant AS DO
		INNER JOIN PersonCoverage45 AS PC				ON 	PC.PersonsID = DO.PersonsID
		INNER JOIN DependentCoverage45 DC					ON 	PC.PersonsCoverageID = DC.PersonsCoverageID
														AND DO.DependentsID = DC.DependentsID
		INNER JOIN camProducts AS PROD					ON 	PROD.ProductsID = PC.ProductsID
														AND	PROD.EmployerKey IN ('1','2','19')
		INNER JOIN camOptions AS OPT					ON 	OPT.ProductsID = PC.ProductsID
														AND OPT.OptionsID = PC.OptionsID
														AND	OPT.OptOutFlag = 0
WHERE 	DO.mapJobsID = @intJobsID
AND		DO.DependentsID IS NOT NULL
AND		DO.QECode IS NULL


/***
Update the Dep Cov Records
***/
-- RWC - Updated DependentCoverage to DependentCoverage45
UPDATE	DO
SET		[MedCov] = OPT.EmployerKey,
		[MedicalPDCCRecordID] = PDCC.TableRecordID		
FROM 	DataOutCeridianCOBRADependent AS DO
		INNER JOIN PersonCoverage45 AS PC				ON 	PC.PersonsID = DO.PersonsID
		INNER JOIN DependentCoverage45 DC					ON 	PC.PersonsCoverageID = DC.PersonsCoverageID
														AND DO.DependentsID = DC.DependentsID
		INNER JOIN camProducts AS PROD					ON 	PROD.ProductsID = PC.ProductsID
														AND	PROD.EmployerKey IN ('1')
		INNER JOIN camOptions AS OPT					ON 	OPT.ProductsID = PC.ProductsID
														AND OPT.OptionsID = PC.OptionsID
														AND	OPT.OptOutFlag = 0
		LEFT JOIN PersonDependentCobraCoverage45 PDCC	ON 	PC.PersonsID = PDCC.PersonsID
														AND DO.DependentsID = PDCC.DependentsID
														AND PC.ProductsID = PDCC.ProductsID
WHERE 	DO.mapJobsID = @intJobsID
AND		DO.DependentsID IS NOT NULL

-- RWC - Updated DependentCoverage to DependentCoverage45
UPDATE	DO
SET		[DentCov] = OPT.EmployerKey,
		[DentalPDCCRecordID] = PDCC.TableRecordID
FROM 	DataOutCeridianCOBRADependent AS DO
		INNER JOIN PersonCoverage45 AS PC				ON 	PC.PersonsID = DO.PersonsID
		INNER JOIN DependentCoverage45 DC					ON 	PC.PersonsCoverageID = DC.PersonsCoverageID
														AND DO.DependentsID = DC.DependentsID
		INNER JOIN camProducts AS PROD					ON 	PROD.ProductsID = PC.ProductsID
														AND	PROD.EmployerKey IN ('2')
		INNER JOIN camOptions AS OPT					ON 	OPT.ProductsID = PC.ProductsID
														AND OPT.OptionsID = PC.OptionsID
														AND	OPT.OptOutFlag = 0
		LEFT JOIN PersonDependentCobraCoverage45 PDCC	ON 	PC.PersonsID = PDCC.PersonsID
														AND DO.DependentsID = PDCC.DependentsID
														AND PC.ProductsID = PDCC.ProductsID
WHERE 	DO.mapJobsID = @intJobsID
AND		DO.DependentsID IS NOT NULL
		

/*********************************************************************************
	TD #1182
	Update MedCovDt
*********************************************************************************/
UPDATE	DO
SET		DO.[MedCovDt] = DC.[CoverageBeginDate]
FROM 	DataOutCeridianCOBRADependent AS DO
		INNER JOIN PersonCoverage45 AS PC				ON 	PC.PersonsID = DO.PersonsID
		INNER JOIN DependentCoverage45 DC				ON 	PC.PersonsCoverageID = DC.PersonsCoverageID
														AND DO.DependentsID = DC.DependentsID
		INNER JOIN camProducts AS PROD					ON 	PROD.ProductsID = PC.ProductsID
														AND	PROD.EmployerKey IN ('1')
		INNER JOIN camOptions AS OPT					ON 	OPT.ProductsID = PC.ProductsID
														AND OPT.OptionsID = PC.OptionsID
														AND	OPT.OptOutFlag = 0
WHERE	DO.[mapJobsID] = @intJobsID

/*********************************************************************************
	TD #1182
	Update WaitBeginDt (Medical only)
*********************************************************************************/
UPDATE	DO
SET		DO.[WaitBeginDt] = CASE WHEN PC.[CoverageBeginDate] = DC.[CoverageBeginDate] THEN P.[HireDate]
								ELSE DC.[CoverageBeginDate]
							END
FROM 	DataOutCeridianCOBRADependent AS DO
		INNER JOIN Persons45	AS P					ON 	P.[mapJobsID] = DO.[mapJobsID]
														AND P.[PersonsID] = DO.[PersonsID]
		INNER JOIN PersonCoverage45 AS PC				ON 	PC.[mapJobsID] = DO.[mapJobsID]
														AND PC.[PersonsID] = DO.[PersonsID]
		INNER JOIN DependentCoverage45 DC				ON 	PC.PersonsCoverageID = DC.PersonsCoverageID
														AND DO.DependentsID = DC.DependentsID
		INNER JOIN camProducts AS PROD					ON 	PROD.ProductsID = PC.ProductsID
														AND	PROD.EmployerKey IN ('1')
		INNER JOIN camOptions AS OPT					ON 	OPT.ProductsID = PC.ProductsID
														AND OPT.OptionsID = PC.OptionsID
														AND	OPT.OptOutFlag = 0
WHERE	DO.[mapJobsID] = @intJobsID

/*********************************************************************************
Header and Trailer
*********************************************************************************/
--Get the Date Of the Last Success
SELECT 	@dteBeginDate = ISNULL(MAX(CompletedDateTime),GetDate())	
FROM 	mapFileLoadLog
WHERE 	mapJobsID = @intJobsID 
AND 	LoadSuccess = 1


INSERT	INTO DataOutCeridianCOBRAHeader
		(
		[mapEmployersID],
		[mapJobsID],
		[mapFileLoadLogID],
		--[RecordID],
		[PersonsID],
		[PersonsMapperID],
		[DependentsMapperID],
		[MapperID],
		[RecType],
		[CoName],
		[AcctNum],
		[RptBegDat],
		[RptEndDat],
		[CreateDt],
		[DataType],
		[Database],
		[Reserved9],
		[CobraServFromType],
		[Reserved11],
		[ErrorFlag],
		[ActionFlag]
		)
VALUES
		(
		@intEmployersID,                                               -- [mapEmployersID]
		@intJobsID,                                                    -- [mapJobsID]
		@intFileLoadLogID,                                             -- [mapFileLoadLogID]
		--[RecordID],                                                     -- [RecordID]
		NULL,                                                    -- [PersonsID]
		NULL,                                              -- [PersonsMapperID]
		NULL,                                           -- [DependentsMapperID]
		NULL,                                                     -- [MapperID]
		NULL,                                                      -- [RecType]
		NULL,                                                       -- [CoName]
		NULL,                                                      -- [AcctNum]
		@dteBeginDate,                                                    -- [RptBegDat]
		GetDate(),                                                    -- [RptEndDat]
		GetDate(),                                                     -- [CreateDt]
		NULL,                                                     -- [DataType]
		NULL,                                                     -- [Database]
		NULL,                                                    -- [Reserved9]
		NULL,                                            -- [CobraServFromType]
		NULL,                                                   -- [Reserved11]
		NULL,                                                    -- [ErrorFlag]
		NULL                                                   -- [ActionFlag]
		)


--Trailer
INSERT	INTO DataOutCeridianCOBRATrailer
		(
		[mapEmployersID],
		[mapJobsID],
		[mapFileLoadLogID],
		--[RecordID],
		[PersonsID],
		[PersonsMapperID],
		[DependentsMapperID],
		[MapperID],
		[RecType],
		[CoName],
		[AcctNum],
		[RptBegDat],
		[RptEndDat],
		[CreateDt],
		[TotRecords],
		[TotPartic],
		[TotDepend],
		[Reserved10],
		[ErrorFlag],
		[ActionFlag]
		)
VALUES
		(
		@intEmployersID,                                               -- [mapEmployersID]
		@intJobsID,                                                    -- [mapJobsID]
		@intFileLoadLogID,                                             -- [mapFileLoadLogID]
		--[RecordID],                                                     -- [RecordID]
		NULL,                                                    -- [PersonsID]
		NULL,                                              -- [PersonsMapperID]
		NULL,                                           -- [DependentsMapperID]
		NULL,                                                     -- [MapperID]
		NULL,                                                      -- [RecType]
		NULL,                                                       -- [CoName]
		NULL,                                                      -- [AcctNum]
		@dteBeginDate,                                                    -- [RptBegDat]
		GetDate(),                                                    -- [RptEndDat]
		GetDate(),                                                     -- [CreateDt]
		NULL,                                                   -- [TotRecords]
		NULL,                                                    -- [TotPartic]
		NULL,                                                    -- [TotDepend]
		NULL,                                                   -- [Reserved10]
		NULL,                                                    -- [ErrorFlag]
		NULL                                                   -- [ActionFlag]
		)


IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 5
		GOTO 	ERRORHANDLER
	END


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
			WHEN 8 THEN 'Error There was a Problem Update Dependent FSA information for Employee.'
			WHEN 9 THEN 'Error There was a Problem Update Medical/Vision information for Dependent.'
			WHEN 10 THEN 'Error There was a Problem Update Dental information for Dependent.'
			WHEN 11 THEN 'Error There was a Problem Update Medical FSA information for Dependent.'
			WHEN 12 THEN 'Error There was a Problem Update Dependent FSA information for Dependent.'
			WHEN 13 THEN 'Error There was a Problem Update RecordNumber to RecordID.'
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
