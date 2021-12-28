create procedure stage.sp_DATAIN_Bombardier_H01_Demo(	@intEmployersID 	as int,
														@intJobsID 			as int,
														@intLogLoadID		as int)

/******************************************************************
Purpose :   This will Populate The DataInBombardierH01Demo table

Inputs  :   EmployersID	@mapEmployersId 
			JobID		@mapJobsId 
		
Returns :   None

Authors :	Thuy Bui		Created		??/??/????
			Thuy Bui		Modified	12/08/2003
										Map ClassID 0006
			Thuy Bui		Modified	01/16/2004
										If person status = D, then map to 1 (Termination).
			Thuy Bui		Modified	02/17/2004
										Modified
										Map OrgField6ID 43B to 60 (Bi-Weekly pay cycle id)
										
			Richard Collins	Modified	08/24/2005
										Replaced TRUNC. With DELETE FROM per TD #4018
										
*******************************************************************/

AS

SET NOCOUNT ON

DECLARE	@intError			int

DECLARE	@varMessage			varchar(255)
DECLARE	@varSPName			varchar(50)


/************************************************************
		Archive the data from DataInBombardierH01Demo
************************************************************/
DELETE FROM ArchiveDataInBombardierH01Demo WHERE [mapJobsID] = @intJobsID

INSERT	INTO ArchiveDataInBombardierH01Demo
SELECT	*
FROM	DataInBombardierH01Demo


/************************************************************
		Clean up data in DataInBombardierH01Demo
************************************************************/
DELETE	
FROM	[DataInBombardierH01Demo]
WHERE	[RecordType] IS NULL

UPDATE	DI
SET		[HireDate] = NULL
FROM	[DataInBombardierH01Demo] AS DI
WHERE	LEN(LTRIM(RTRIM([HireDate]))) = 0

UPDATE	DI
SET		[AdjustedHireDate] = NULL
FROM	[DataInBombardierH01Demo] AS DI
WHERE	LEN(LTRIM(RTRIM([AdjustedHireDate]))) = 0

UPDATE	DI
SET		[TerminationDate] = NULL
FROM	[DataInBombardierH01Demo] AS DI
WHERE	LEN(LTRIM(RTRIM([TerminationDate]))) = 0

UPDATE	DI
SET		[LeaveofAbsenceDate] = NULL
FROM	[DataInBombardierH01Demo] AS DI
WHERE	LEN(LTRIM(RTRIM([LeaveofAbsenceDate]))) = 0

UPDATE	DI
SET		[LeaveOfAbsenceReturnDate] = NULL
FROM	[DataInBombardierH01Demo] AS DI
WHERE	LEN(LTRIM(RTRIM([LeaveOfAbsenceReturnDate]))) = 0

UPDATE	DI
SET		[HomePhone] = NULL
FROM	[DataInBombardierH01Demo] AS DI
WHERE	LEN(LTRIM(RTRIM([HomePhone]))) = 0

UPDATE	DI
SET		[ClassID] = NULL
FROM	[DataInBombardierH01Demo] AS DI
WHERE	LEN(LTRIM(RTRIM([ClassID]))) = 0


/************************************************************
		Delete	Employee Data from BAFFInEmployees
************************************************************/
DELETE	
FROM	BAFFInEmployees
WHERE	mapJobsID = @intJobsID


/************************************************************
--Insert new Employee Data for BAFFInEmployees
************************************************************/
INSERT	INTO BAFFInEmployees(
		[mapEmployersID],
		[mapJobsID],
		[mapFileLoadLogID],
		-- [RecordID],
		-- [PersonsID],
		-- [PersonsMapperID],
		-- [DependentsMapperID],
		[RecordType],
		[EmployersLocationName],
		[SalutationID],
		[FirstName],
		-- [MiddleName],
		[LastName],
		[GenderID],
		[SSN],
		[DateOfBirth],
		[MaritalStatusID],
		-- [Title],
		[Address],
		[Address2],
		[City],
		[State],
		[Zip],
		[ZipExt],
		[HomePhone],
		-- [WorkPhone],
		-- [CellularPhone],
		-- [Fax],
		-- [Email],
		[ClassID],
		[PersonStatusID],
		[PayCycleID],
		[HireDate],
		[AdjustedHireDate],
		[TerminationDate],
		-- [RetirementDate],
		[LeaveofAbsenceDate],
		-- [DeathDate],
		-- [ClassDate],
		[EmployerKey],
		[OrgField1ID],
		[OrgField2ID],
		[OrgField3ID],
		[OrgField4ID],
		[OrgField5ID],
		[OrgField6ID],
		-- [OrgField7ID],
		-- [OrgField8ID],
		-- [OrgField9ID],
		[Salary1Value],
		-- [Salary2Value],
		-- [Salary3Value],
		-- [OrgDate1],
		-- [OrgDate2],
		-- [OrgDate3],
		-- [OrgDate4],
		-- [OrgDate5],
		-- [COBRAFlag],
		-- [County],
		-- [Country],
		-- [HCEFlag],
		-- [TerminationReason],
		-- [HandicapStatus],
		-- [AddressChangeDate],
		-- [LeaveOfAbsenceReason],
		[LeaveOfAbsenceReturnDate],
		-- [MedicareABeginDate],
		-- [MedicareAEndDate],
		-- [MedicareBBeginDate],
		-- [MedicareBEndDate],
		-- [MedicareNumber],
		-- [MedicareReason],
		-- [InfoField1],
		-- [InfoField2],
		-- [InfoField3],
		-- [InfoField4],
		-- [InfoField5],
		-- [InfoField6],
		-- [InfoField7],
		-- [InfoField8],
		-- [IVRPin],
		-- [LocationChangeDate],
		-- [LTDDate],
		-- [LTDReturnDate],
		[OverrideEligibilityFlag],
		-- [OverrideZip],
		-- [OverrideState],
		-- [DataChangeDate],
		-- [InitialUserName],
		-- [InitialPassword],
		-- [NameSuffix],
		[BirthState],
		-- [Department],
		-- [OccupationCode],
		[HoursWorkedPerWeek],
		[PayCheckFreq]
		-- [Salary4Value],
		-- [Salary5Value],
		-- [Salary6Value],
		-- [Salary7Value],
		-- [ErrorFlag],
		-- [ActionFlag]
		)
		(
		SELECT
				@intEmployersID,                                              	-- [mapEmployersID]
				@intJobsID,                                                 	-- [mapJobsID]
				@intLogLoadID,                                          		-- [mapFileLoadLogID]
				-- [RecordID],                                                    -- [RecordID]
				-- DI.[PersonsID],                                                 -- [PersonsID]
				-- DI.[PersonsMapperID],                                           -- [PersonsMapperID]
				-- DI.[DependentsMapperID],                                        -- [DependentsMapperID]
				DI.[RecordType],                                                -- [RecordType]
				[EmployersLocationName] =
					CASE
						WHEN DI.[EmployersLocationName] = '01' THEN '1'
						WHEN DI.[EmployersLocationName] = '02' THEN '2'
						WHEN DI.[EmployersLocationName] = '03' THEN '3'
						ELSE DI.[EmployersLocationName]
					END,                                     					-- [EmployersLocationName]
				'0',                                              				-- [SalutationID]
				DI.[FirstName],                                                 -- [FirstName]
				-- DI.[MiddleName],                                                -- [MiddleName]
				DI.[LastName],                                                  -- [LastName]
				[GenderID] =
					CASE 
						WHEN DI.[GenderID] = 'M' THEN '1'
						WHEN DI.[GenderID] = 'F' THEN '2'
						ELSE '0'
					END,                                                  		-- [GenderID]
				DI.[SSN],                                                       -- [SSN]
				DI.[DateOfBirth],                                               -- [DateOfBirth]
				[MaritalStatusID] = 
					CASE
						WHEN DI.[MaritalStatusID] = 'S' THEN '1'
						WHEN DI.[MaritalStatusID] = 'M' THEN '2'
						WHEN DI.[MaritalStatusID] = 'D' THEN '3'
						ELSE '0'
					END,                                           				-- [MaritalStatusID]
				-- DI.[Title],                                                     -- [Title]
				DI.[Address],                                                   -- [Address]
				DI.[Address2],                                                  -- [Address2]
				DI.[City],                                                      -- [City]
				DI.[State],                                                     -- [State]
				[Zip] =
					CASE
						WHEN LEN(LTRIM(RTRIM(DI.[ZipZipExt]))) > 5 THEN LEFT(DI.[ZipZipExt], 5)
						ELSE DI.[ZipZipExt]
					END,                                                       -- [Zip]
				[ZipExt] =
					CASE
						WHEN LEN(LTRIM(RTRIM(DI.[ZipZipExt]))) > 5 THEN RIGHT(DI.[ZipZipExt], 4)
						ELSE Null
					END,                                                       -- [ZipExt]
				DI.[HomePhone],                                                 -- [HomePhone]
				-- DI.[WorkPhone],                                                 -- [WorkPhone]
				-- DI.[CellularPhone],                                             -- [CellularPhone]
				-- DI.[Fax],                                                       -- [Fax]
				-- DI.[Email],                                                     -- [Email]
				[ClassID] =
					CASE
						WHEN DI.[ClassID] = '001' THEN '1'
						WHEN DI.[ClassID] = '002' THEN '2'
						WHEN DI.[ClassID] = '004' THEN '3'
						WHEN DI.[ClassID] = '005' THEN '5'
						WHEN DI.[ClassID] = '006' THEN '6'
						ELSE DI.[ClassID]
					END,                                                   		-- [ClassID]
				[PersonStatusID] =
					CASE
--						WHEN DI.[PersonStatusID] = 'T' THEN '1'
						WHEN DI.[PersonStatusID] IN ('D', 'T') THEN '1'
						WHEN DI.[PersonStatusID] = 'L' THEN '4'
						WHEN DI.[PersonStatusID] = 'A' THEN '14'
						ELSE DI.[PersonStatusID]
					END,                                            			-- [PersonStatusID]
				[PayCycleID] =
					CASE
						-- WHEN DI.[OrgField6ID] = '43B' THEN '50'
						WHEN DI.[OrgField6ID] IN ('43B', 'RQV', '1RF', 'MSB', 'MSD') THEN '60'
						WHEN DI.[OrgField6ID] = 'RZL' THEN '61'
						ELSE '99'
					END,                                                		-- [PayCycleID]
				DI.[HireDate],                                                  -- [HireDate]
				DI.[AdjustedHireDate],                                          -- [AdjustedHireDate]
				DI.[TerminationDate],                                           -- [TerminationDate]
				-- DI.[RetirementDate],                                            -- [RetirementDate]
				DI.[LeaveofAbsenceDate],                                        -- [LeaveofAbsenceDate]
				-- DI.[DeathDate],                                                 -- [DeathDate]
				-- DI.[ClassDate],                                                 -- [ClassDate]
				DI.[EmployerKey],                                               -- [EmployerKey]
				'N',                                               				-- [OrgField1ID]
				'N',                                               				-- [OrgField2ID]
				'N',                                               				-- [OrgField3ID]
				'N',                                               				-- [OrgField4ID]
				'N',                                               				-- [OrgField5ID]
				DI.[OrgField6ID],                                               -- [OrgField6ID]
				-- DI.[OrgField7ID],                                               -- [OrgField7ID]
				-- DI.[OrgField8ID],                                               -- [OrgField8ID]
				-- DI.[OrgField9ID],                                               -- [OrgField9ID]
				DI.[Salary1Value],                                              -- [Salary1Value]
				-- DI.[Salary2Value],                                              -- [Salary2Value]
				-- DI.[Salary3Value],                                              -- [Salary3Value]
				-- DI.[OrgDate1],                                                  -- [OrgDate1]
				-- DI.[OrgDate2],                                                  -- [OrgDate2]
				-- DI.[OrgDate3],                                                  -- [OrgDate3]
				-- DI.[OrgDate4],                                                  -- [OrgDate4]
				-- DI.[OrgDate5],                                                  -- [OrgDate5]
				-- DI.[COBRAFlag],                                                 -- [COBRAFlag]
				-- DI.[County],                                                    -- [County]
				-- DI.[Country],                                                   -- [Country]
				-- DI.[HCEFlag],                                                   -- [HCEFlag]
				-- DI.[TerminationReason],                                         -- [TerminationReason]
				-- DI.[HandicapStatus],                                            -- [HandicapStatus]
				-- DI.[AddressChangeDate],                                         -- [AddressChangeDate]
				-- DI.[LeaveOfAbsenceReason],                                      -- [LeaveOfAbsenceReason]
				DI.[LeaveOfAbsenceReturnDate],                                  	-- [LeaveOfAbsenceReturnDate]
				-- DI.[MedicareABeginDate],                                        -- [MedicareABeginDate]
				-- DI.[MedicareAEndDate],                                          -- [MedicareAEndDate]
				-- DI.[MedicareBBeginDate],                                        -- [MedicareBBeginDate]
				-- DI.[MedicareBEndDate],                                          -- [MedicareBEndDate]
				-- DI.[MedicareNumber],                                            -- [MedicareNumber]
				-- DI.[MedicareReason],                                            -- [MedicareReason]
				-- DI.[InfoField1],                                                -- [InfoField1]
				-- DI.[InfoField2],                                                -- [InfoField2]
				-- DI.[InfoField3],                                                -- [InfoField3]
				-- DI.[InfoField4],                                                -- [InfoField4]
				-- DI.[InfoField5],                                                -- [InfoField5]
				-- DI.[InfoField6],                                                -- [InfoField6]
				-- DI.[InfoField7],                                                -- [InfoField7]
				-- DI.[InfoField8],                                                -- [InfoField8]
				-- DI.[IVRPin],                                                    -- [IVRPin]
				-- DI.[LocationChangeDate],                                        -- [LocationChangeDate]
				-- DI.[LTDDate],                                                   -- [LTDDate]
				-- DI.[LTDReturnDate],                                             -- [LTDReturnDate]
				'0',                                   								-- [OverrideEligibilityFlag]
				-- DI.[OverrideZip],                                           	-- [OverrideZip]
				-- DI.[OverrideState],                                             -- [OverrideState]
				-- DI.[DataChangeDate],                                            -- [DataChangeDate]
				-- DI.[InitialUserName],                                           -- [InitialUserName]
				-- DI.[InitialPassword],                                           -- [InitialPassword]
				-- DI.[NameSuffix],                                                -- [NameSuffix]
				'xx',                                                			-- [BirthState]
				-- DI.[Department],                                                -- [Department]
				-- DI.[OccupationCode],                                            -- [OccupationCode]
				'0',                                        					-- [HoursWorkedPerWeek]
				[PayCheckFreq] =
					CASE
						WHEN UPPER(DI.[PayCheckFreq]) = 'SEMIMONTHLY' THEN '24'
						WHEN UPPER(DI.[PayCheckFreq]) = 'BIWEEKLY' THEN '26'
						WHEN UPPER(DI.[PayCheckFreq]) = 'BI-WEEKLY' THEN '26'
						ELSE DI.[PayCheckFreq]
					END															-- [PayCheckFreq]
				-- DI.[Salary4Value],                                           -- [Salary4Value]
				-- DI.[Salary5Value],                                           -- [Salary5Value]
				-- DI.[Salary6Value],                                           -- [Salary6Value]
				-- DI.[Salary7Value],                                           -- [Salary7Value]
				-- DI.[ErrorFlag],                                              -- [ErrorFlag]
				-- DI.[ActionFlag]                                              -- [ActionFlag]
		FROM	[DataInBombardierH01Demo] AS DI
		WHERE	[mapJobsID] = @intJobsID
	)
		

IF @@ERROR != 0 
	BEGIN
		SET @intError = 1

		GOTO ERRORHANDLER
	END

RETURN

ERRORHANDLER:
	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 THEN 'Error There was a Problem Truncating the BAFF Tables'
			WHEN 2 THEN 'Error There was a Problem Deleting the specified Employer in the BAFF Tables'
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
