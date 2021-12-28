CREATE PROCEDURE stage.sp_DATAOUT_BAFF_Standard_55
										(	
										@intEmployersID 	as int, 
										@intJobsID 			as int,
										@intFileLoadLogID	as int
										)

AS

/******************************************************************
Purpose :   This will Populate The Standard BAFF Tables

Inputs  :   EmployersID	@mapEmployersId 
			JobID		@mapJobsId 
		
Returns :   None

Authors :	Hung Bui			Created		03/20/2003
			Hung Bui			Modified	04/01/2003
											Added logic for PersonsLevelCoverage table
			Thuy Bui			Modified	10/22/2003
											Added logic for DependentCoverageProductOption table
			Thuy Bui			11/03/2004	Add code for BCP AssignmentDate
			Thuy Bui			06/14/2005	5.5
			Richard Collins		08/04/2005	Modified
											Added check to only update mismatched OptionsID between EC and DC for 
											Current Year pulls per TD #4550				
											
			Thuy Bui			08/31/2005	Removed logic for DependentCoverageProductOption table for now
											NEED TO IMPLEMENT FIX!!!!! after meeting w/ EDI team
											
			Thuy Bui			09/01/2005	Per a conversation w/ Yogesh, we also need to look at DataChangeDate in the
											logic for DependentCoverageProductOption
			
			Jason Carden		10/06/2005  Per TD#100
											Added code in DataOutBAFFEmployees: LEFT(P.[City], 30)
											
			Richard W Collins	11/29/2005	Per TD #576
											Added further condition on DCPO logic which overrides Dependent OptionsID for CY file
											DCPO.DataChangeDate must be > DC.CoverageEndDate
											
			Richard W Collins	12/08/2005	Changed name from sp_DATAOUT_BAFF_Standard to sp_DATAOUT_BAFF_Standard_55 for BAFF naming consistency
			
			Richard W Collins	07/26/2007	Added mapDataProcessorMonitor Debugging 
			
			Richard W Collins	10/29/2007	Updated to seperate LEFT JOINS which add data into BAFF Employees
											from the Persons, InfoField, Salary, OrgField, OrgDate tables into distinct Updates
											
			Richard W Collins	01/16/2007	TD #2775 - Remove DependentCoverageProductOption table and use ProductsID / OptionsID
											from Campus instead.
											
			Richard W Collins	05/21/2008	TD #2820 (BAEDI) and ITG #80144
											Updated COB Assignment logic to allow records for those EE without Dependents
											(Medicare - Mohawk)													
											
*******************************************************************/


DECLARE	@intError		int
DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)

DECLARE	@varBATaxID			varchar(255)
DECLARE	@varBAFFDateTime	varchar(255)
DECLARE	@varBAFFVersion		varchar(255)

DECLARE	@varBHS				varchar(255)
DECLARE @intNextYearMode	int
DECLARE @varLogMsg			varchar(255)
DECLARE @intLogLoadID		int
DECLARE @varStoredProc		varchar(200)

SET @varStoredProc = 'sp_DATAOUT_BAFF_Standard_55'



SELECT	@intNextYearMode = MJP.[NextYearMode]
FROM	mapJobsPrefs MJP
WHERE	MJP.[mapJobsID] = @intJobsID

/*
	DECLARE @intEmployersID 	int
	DECLARE @intJobsID			int
	DECLARE	@intFileLoadLogID	int
	
	SET @intEmployersID 		= xxx
	SET @intJobsID 				= xxx
	SET	@intFileLoadLogID		= -1
*/

SET NOCOUNT ON

SET @varStoredProc = 'sp_DATAOUT_BAFF_Standard_55'

SET @intLogLoadID = @intFileLoadLogID

SET @varLogMsg = 'Delete the BAFF Tables'

exec sp_Delete_BAFF_DATAOUT_Tables 	@intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		

--Get the BenefitAmerica Tax ID
exec 	sp_get_mapDefault 			'BenefitAmericaTaxID', 	@varBATaxID OUTPUT
exec 	sp_get_mapDefault			'BAFF_55_Version', 		@varBAFFVersion OUTPUT

SET @varLogMsg = 'sp_get_BAFF_Header_DateTime ' 
exec 	sp_get_BAFF_Header_DateTime @varBAFFDateTime OUTPUT
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		


/************************************************************
-- Insert new HEADER Data for DataOutBAFFHeader
************************************************************/
SET @varLogMsg = 'Insert new HEADER Data for DataOutBAFFHeader' 

INSERT INTO DataOutBAFFHeader
	(
		[mapEmployersID],
		[mapJobsID],
		[mapFileLoadLogID],
		--[RecordID],
		[PersonsID],
		[PersonsMapperID],
		[DependentsMapperID],
		[RecordType],
		[SenderID],
		[ReceiverID],
		[ControlID],
		[FileCreationDateTime],
		[DataAsOfDate],
		[VersionNumber],
		[ErrorFlag],
		[ActionFlag] 
	)
	(
		SELECT
				@intEmployersID,
				@intJobsID,
				@intFileLoadLogID,
				--[RecordID],
				NULL,
				NULL,
				NULL,
				'HD',
				@varBATaxID,
				E.FEDID,
				@intFileLoadLogID,
				@varBAFFDateTime,
				@varBAFFDateTime,
				@varBAFFVersion,
				NULL,
				NULL 
		FROM	camEmployers45 E
		WHERE	EmployerKey = CAST(@intEmployersID as varchar)
	)
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		

/*********************************************************		
--See if we should update the SenderID with YearAndServer
*********************************************************/
SET @varLogMsg = 'BAFFHeaderSender - update the SenderID with YearAndServer' 

exec	sp_mapGetDBRegValue @intEmployersID, @intJobsID, 'BAFFHeaderSender', @varBHS OUTPUT
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		

IF ISNULL(@varBHS, '') = '1'
	exec sp_Utl_UpdateHeaderWithYearAndServer	@intEmployersID, @intJobsID


SET @varLogMsg = 'Insert Data for DataOutBAFFEmployees'
/************************************************************
-- Insert new PERSON Data 
************************************************************/
INSERT INTO DataOutBAFFEmployees
	(
		[mapEmployersID],
		[mapJobsID],
		[mapFileLoadLogID],
		--[RecordID],
		[PersonsID],
		[PersonsMapperID],
		[DependentsMapperID],
		[MapperID],
		[RecordType],
		[LocationName],
		[SalutationID],
		[FirstName],
		[MiddleName],
		[LastName],
		[Gender],
		[SSN],
		[DateOfBirth],
		[MaritalStatusID],
		[JobTitle],
		[Address],
		[Address2],
		[City],
		[State],
		[ZipCode],
		[ZipCodeExtension],
		[HomePhone],
		[WorkPhone],
		[CellularPhone],
		[Fax],
		[Email],
		[ClassID],
		[PersonStatusID],
		[PayCycleID],
		[HireDate],
		[AdjustedHireDate],
		[TerminationDate],
		[RetirementDate],
		[LOADate],
		[DeathDate],
		[ClassDate],
		[EmployerKey],
--		[OrgField1],
--		[OrgField2],
--		[OrgField3],
--		[OrgField4],
--		[OrgField5],
--		[OrgField6],
--		[OrgField7],
--		[OrgField8],
--		[OrgField9],
--		[Salary1Value],
--		[Salary2Value],
--		[Salary3Value],
--		[OrgDate1],
--		[OrgDate2],
--		[OrgDate3],
--		[OrgDate4],
--		[OrgDate5],
		[COBRAFlag],
		[County],
		[Country],
		[HCEFlag],
		[TerminationReason],
		[HandicapStatus],
		[AddressChangeDate],
		[LOAReason],
		[LOAReturnDate],
		[MedicareABeginDate],
		[MedicareAEndDate],
		[MedicareBBeginDate],
		[MedicareBEndDate],
		[MedicareNumber],
		[MedicareReason],
	--	[InfoField1],
	--	[InfoField2],
	--	[InfoField3],
	--	[InfoField4],
	--	[InfoField5],
	--	[InfoField6],
	--	[InfoField7],
	--	[InfoField8],
		[IVRPin],
		[LocationChangeDate],
		[LTDDate],
		[LTDReturnDate],
		[OverrideEligibilityFlag],
		[OverrideZip],
		[OverrideState],
		[DataChangeDate],
		[InitialUserName],
		[InitialPassword],
		[NameSuffix],
		[BirthState],
		[Department],
		[OccupationCode],
		[HoursWorkedPerWeek],
		[PayCheckFreq],
	--	[Salary4Value],
	--	[Salary5Value],
--		[Salary6Value],
--		[Salary7Value],
		[ErrorFlag],
		[ActionFlag] 
	)
	(
		SELECT 	
				@intEmployersID,									--[mapEmployersID],
				@intJobsID,											--[mapJobsID],
				@intFileLoadLogID,									--[mapFileLoadLogID],
				-- [RecordID],										--[RecordID],
				P.[PersonsID],										--[PersonsID],
				P.[MapperID],										--[PersonsMapperID],
				NULL,												--[DependentsMapperID],
				P.[MapperID],										--[MapperID],
				'EM',												--[RecordType],
				CEL.[EmployerKey],									--[LocationName],
				CAST(P.[eeSalutationID] AS VARCHAR),				--[SalutationID],
				P.[FirstName],										--[FirstName],
				P.[MiddleName],										--[MiddleName],
				P.[LastName],										--[LastName],
				CAST(P.[eeGenderID] AS VARCHAR),					--[Gender],
				P.[SSN],											--[SSN],
				P.[DateOfBirth],									--[DateOfBirth],
				CAST(P.[eeMaritalStatusID] AS VARCHAR),				--[MaritalStatusID],
				P.[Title],											--[JobTitle],
				P.[Address],										--[Address],
				P.[Address2],										--[Address2],
				LEFT(P.[City], 30),											--[City],
				P.[State],											--[State],
				ZipCode = 											--[ZipCode],
					CASE LEN(P.[Zip])								
						WHEN 5 THEN P.[Zip]							
						ELSE LEFT(P.[Zip], 5)						
					END,											
				ZipCodeExtension = 									--[ZipCodeExtension],
					CASE LEN(P.[Zip])								
						WHEN 10 THEN RIGHT(P.[Zip], 4)				
						ELSE Null									
					END,											
				P.[HomePhone],										--[HomePhone],
				P.[WorkPhone],										--[WorkPhone],
				P.[CellularPhone],									--[CellularPhone],	 
				P.[Fax],											--[Fax],
				P.[Email],											--[Email],
				CAST(P.[eeClassID] AS VARCHAR),						--[ClassID],
				CAST(P.[eePersonStatusID] AS VARCHAR),				--[PersonStatusID],
				CAST(P.[PayCycleID] AS VARCHAR),					--[PayCycleID],
				P.[HireDate],										--[HireDate],
				P.[AdjustedHireDate],								--[AdjustedHireDate],
				P.[TerminationDate],								--[TerminationDate],
				P.[RetirementDate],									--[RetirementDate],
				P.[LeaveOfAbsenceDate],								--[LOADate],
				P.[DeathDate],										--[DeathDate],
				P.[ClassDate],										--[ClassDate],
				P.[EmployerKey],									--[EmployerKey],
		--		CAST(POV.[OrgField1ID] AS VARCHAR),					--[OrgField1],
		--		CAST(POV.[OrgField2ID] AS VARCHAR),					--[OrgField2],
		--		CAST(POV.[OrgField3ID] AS VARCHAR),					--[OrgField3],
		--		CAST(POV.[OrgField4ID] AS VARCHAR),					--[OrgField4],
		--		CAST(POV.[OrgField5ID] AS VARCHAR),					--[OrgField5],
		--		CAST(POV.[OrgField6ID] AS VARCHAR),					--[OrgField6],
		--		CAST(POV.[OrgField7ID] AS VARCHAR),					--[OrgField7],
	--			CAST(POV.[OrgField8ID] AS VARCHAR),					--[OrgField8],
	--			CAST(POV.[OrgField9ID] AS VARCHAR),					--[OrgField9],
		--		CONVERT(VARCHAR, CAST(PSV.[Salary1Value] AS MONEY),0),--[Salary1Value],
		--		CONVERT(VARCHAR, CAST(PSV.[Salary2Value] AS MONEY),0),--[Salary2Value],
		--		CONVERT(VARCHAR, CAST(PSV.[Salary3Value] AS MONEY),0),--[Salary3Value],
		--		POD.[OrgDate1],										--[OrgDate1],
		--		POD.[OrgDate2],										--[OrgDate2],
		--		POD.[OrgDate3],										--[OrgDate3],
		--		POD.[OrgDate4],										--[OrgDate4],
		--		POD.[OrgDate5],										--[OrgDate5],
				NULL,												--[COBRAFlag],
				P.[County],											--[County],
				P.[Country],										--[Country],
				P.[HCEFlag],										--[HCEFlag],
				P.[TerminationReason],								--[TerminationReason],
				P.[HandiCapStatus],									--[HandicapStatus],
				P.[AddressChangeDate],								--[AddressChangeDate],
				P.[LeaveofAbsenceReason],							--[LOAReason],
				P.[LeaveofAbsenceReturnDate],						--[LOAReturnDate],
				P.[MedicareABeginDate],								--[MedicareABeginDate],
				P.[MedicareAEndDate],								--[MedicareAEndDate],
				P.[MedicareBBeginDate],								--[MedicareBBeginDate],
				P.[MedicareBEndDate],								--[MedicareBEndDate],
				P.[MedicareNumber],									--[MedicareNumber],
				P.[MedicareReason],									--[MedicareReason],
			--	PIV.[InfoField1],										--[InfoField1],
			--	PIV.[InfoField2],										--[InfoField2],
			--	PIV.[InfoField3],										--[InfoField3],
			--	PIV.[InfoField4],										--[InfoField4],
			--	PIV.[InfoField5],										--[InfoField5],
			--	PIV.[InfoField6],										--[InfoField6],
			--	PIV.[InfoField7],										--[InfoField7],
			--	PIV.[InfoField8],										--[InfoField8],
				P.[IVRPin],											--[IVRPin],
				P.[LocationChangeDate],								--[LocationChangeDate],
				P.[LTDDate],										--[LTDDate],
				P.[LTDReturnDate],									--[LTDReturnDate],
				P.[OverrideEligibilityFlag],						--[OverrideEligibilityFlag],
				P.[OverrideZip],									--[OverrideZip],
				P.[OverrideState],									--[OverrideState],
				P.[DataChangeDate],									--[DataChangeDate],
				NULL, --P.[InitialUserName],						--[InitialUserName],
				NULL, --P.[InitialPassword],						--[InitialPassword],
				P.[NameSuffix],								--[NameSuffix],
				P.[BirthState],								--[BirthState],
				P.[Department],								--[Department],
				P.[OccupationCode],								--[OccupationCode],
				P.[HoursWorkedPerWeek],								--[HoursWorkedPerWeek],
				P.[PayCheckFreq],								--[PayCheckFreq],
			--	CONVERT(VARCHAR, CAST(PSV.[Salary4Value] AS MONEY),0),	--[Salary4Value],
			--	CONVERT(VARCHAR, CAST(PSV.[Salary5Value] AS MONEY),0),	--[Salary5Value],
		--		CONVERT(VARCHAR, CAST(PSV.[Salary6Value] AS MONEY),0),	--[Salary6Value],
		--		CONVERT(VARCHAR, CAST(PSV.[Salary7Value] AS MONEY),0),	--[Salary7Value],
				NULL,								--[ErrorFlag],
				NULL 								--[ActionFlag] 
		FROM 	Persons50 P
				INNER JOIN camEmployersLocation AS CEL 	ON 	CEL.EmployersID 			= 	P.EmployersID
														AND	CEL.EmployersLocationID 	= 	P.EmployersLocationID
				
		WHERE 	P.mapJobsID = @intJobsID
	)
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		



/************************************************************
	Update PersonInfoValue
************************************************************/
SET @varLogMsg = 'Update Data for DataOutBAFFEmployees - InfoFields 1-8'

UPDATE	DO
SET		[InfoField1] = PIV.[InfoField1],
		[InfoField2] = PIV.[InfoField2],
		[InfoField3] = PIV.[InfoField3],
		[InfoField4] = PIV.[InfoField4],
		[InfoField5] = PIV.[InfoField5],
		[InfoField6] = PIV.[InfoField6],
		[InfoField7] = PIV.[InfoField7],
		[InfoField8] = PIV.[InfoField8]
FROM	DataOutBAFFEmployees DO
		INNER JOIN Persons50 P
			ON	P.[mapJobsID] = DO.[mapJobsID]
			AND P.[PersonsID] = DO.[PersonsID]
		INNER JOIN PersonInfoValue50 PIV
			ON 	PIV.[mapJobsID] 	= 	P.[mapJobsID]
			AND	PIV.[EmployersID] 	=	P.[EmployersID]
			AND	PIV.[PersonsID] 	= 	P.[PersonsID]
WHERE	DO.[mapJobsID] = @intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		


/************************************************************
	Update PersonOrgDateValue
************************************************************/
SET @varLogMsg = 'Update Data for DataOutBAFFEmployees - PersonOrgDateValues 1-5'

UPDATE	DO
SET		[OrgDate1] = POD.[OrgDate1],
		[OrgDate2] = POD.[OrgDate2],
		[OrgDate3] = POD.[OrgDate3],
		[OrgDate4] = POD.[OrgDate4],
		[OrgDate5] = POD.[OrgDate5]
FROM	DataOutBAFFEmployees DO
		INNER JOIN Persons50 P
			ON	P.[mapJobsID] 		= 	DO.[mapJobsID]
			AND P.[PersonsID] 		= 	DO.[PersonsID]
INNER JOIN PersonOrgDateValue50 POD 
			ON 	POD.[mapJobsID] 	= 	P.[mapJobsID]
			AND	POD.[EmployersID]	= 	P.[EmployersID]
			AND	POD.[PersonsID]		= 	P.[PersonsID]
WHERE	DO.[mapJobsID] = @intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		



/************************************************************
	Update PersonOrgValue
************************************************************/
SET @varLogMsg = 'Update Data for DataOutBAFFEmployees - PersonOrgValues 1-8'

UPDATE	DO
SET		[OrgField1] = CAST(POV.[OrgField1ID] AS VARCHAR),
		[OrgField2] = CAST(POV.[OrgField2ID] AS VARCHAR),
		[OrgField3] = CAST(POV.[OrgField3ID] AS VARCHAR),
		[OrgField4] = CAST(POV.[OrgField4ID] AS VARCHAR),
		[OrgField5] = CAST(POV.[OrgField5ID] AS VARCHAR),
		[OrgField6] = CAST(POV.[OrgField6ID] AS VARCHAR),
		[OrgField7] = CAST(POV.[OrgField7ID] AS VARCHAR),
		[OrgField8] = CAST(POV.[OrgField8ID] AS VARCHAR)
FROM	DataOutBAFFEmployees DO
		INNER JOIN Persons50 P
			ON	P.[mapJobsID] 		= 	DO.[mapJobsID]
			AND P.[PersonsID] 		= 	DO.[PersonsID]
		INNER JOIN PersonOrgValue50 POV 		
			ON 	POV.[mapJobsID]		= 	P.[mapJobsID]
			AND	POV.[EmployersID]	= 	P.[EmployersID]
			AND	POV.[PersonsID]		= 	P.[PersonsID]
WHERE	DO.[mapJobsID] = @intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		


/************************************************************
	Update PersonSalaryValue50
************************************************************/
SET @varLogMsg = 'Update Data for DataOutBAFFEmployees - PersonSalaryValue 1-7'

UPDATE	DO
SET		[Salary1Value] = CONVERT(VARCHAR, CAST(PSV.[Salary1Value] AS MONEY),0),
		[Salary2Value] = CONVERT(VARCHAR, CAST(PSV.[Salary2Value] AS MONEY),0),
		[Salary3Value] = CONVERT(VARCHAR, CAST(PSV.[Salary3Value] AS MONEY),0),
		[Salary4Value] = CONVERT(VARCHAR, CAST(PSV.[Salary4Value] AS MONEY),0),
		[Salary5Value] = CONVERT(VARCHAR, CAST(PSV.[Salary5Value] AS MONEY),0),
		[Salary6Value] = CONVERT(VARCHAR, CAST(PSV.[Salary6Value] AS MONEY),0),
		[Salary7Value] = CONVERT(VARCHAR, CAST(PSV.[Salary7Value] AS MONEY),0)
FROM	DataOutBAFFEmployees DO
		INNER JOIN Persons50 P
			ON	P.[mapJobsID] 		= 	DO.[mapJobsID]
			AND P.[PersonsID] 		= 	DO.[PersonsID]
		INNER JOIN PersonSalaryValue50 PSV 	
			ON 	PSV.[mapJobsID]		= 	P.[mapJobsID]
			AND	PSV.[EmployersID]	= 	P.[EmployersID]
			AND	PSV.[PersonsID]		= 	P.[PersonsID]
WHERE	DO.[mapJobsID] = @intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		


/************************************************************
		Insert the PERSON Data into  -- DataOutBAFFEmployeeAdditionalInformation --
************************************************************/
SET @varLogMsg = 'Insert DataOutBAFFEmployeeAdditionalInformation' 

INSERT	INTO DataOutBAFFEmployeeAdditionalInformation(
		[mapEmployersID],
		[mapJobsID],
		[mapFileLoadLogID],
		--[RecordID],
		[PersonsID],
		[PersonsMapperID],
		[DependentsMapperID],
		[MapperID],
		[RecordType],
		[SSN],
		[EthnicCode],
		[CitizenshipStatus],
		[HealthRelatedCode],
		[Height],
		[Weight],
		[SameMailingAddressFlag],
		[MailingAddress],
		[MailingAddress1],
		[MailingCity],
		[MailingState],
		[MailingZip],
		[MailingZipExt],
		[MailingCounty],
		[MailingCountry],
		[EmployerKey],
		[DataChangeDate],
		[ErrorFlag],
		[ActionFlag]
		)
		(
		SELECT 
				@intEmployersID,                                               	-- [mapEmployersID]
				@intJobsID,                                                    	-- [mapJobsID]
				@intFileLoadLogID,                                             	-- [mapFileLoadLogID]
				--RecordID,                                                     -- [RecordID]
				PA.[PersonsID],                                                 -- [PersonsID]
				P.[MapperID],                                              		-- [PersonsMapperID]
				Null,                                           				-- [DependentsMapperID]
				P.[MapperID],                                                  	-- [MapperID]
				'EA',                                                			-- [RecordType]
				P.[SSN],                                                       	-- [SSN]
				PA.[EthnicCode],                                                -- [EthnicCode]
				PA.[CitizenshipStatus],                                         -- [CitizenshipStatus]
				PA.[HealthRelatedCode],                                         -- [HealthRelatedCode]
				PA.[Height],                                                    -- [Height]
				PA.[Weight],                                                    -- [Weight]
				PA.[SameMailingAddressFlag],                                    -- [SameMailingAddressFlag]
				PA.[MailingAddress],                                            -- [MailingAddress]
				PA.[MailingAddress1],                                           -- [MailingAddress1]
				PA.[MailingCity],                                               -- [MailingCity]
				PA.[MailingState],                                              -- [MailingState]
				[MailingZip] = 													-- [MailingZip],
					CASE LEN(PA.[MailingZip])								
						WHEN 5 THEN PA.[MailingZip]							
						ELSE LEFT(PA.[MailingZip], 5)						
					END,											
				[MailingZipExt] = 												--[MailingZipExt],
					CASE LEN(PA.[MailingZip])								
						WHEN 10 THEN RIGHT(PA.[MailingZip], 4)				
						ELSE Null									
					END,											
				PA.[MailingCounty],                                             -- [MailingCounty]
				PA.[MailingCountry],                                            -- [MailingCountry]
				P.[EmployerKey],                                               	-- [EmployerKey]
				PA.[DataChangeDate],                                            -- [DataChangeDate]
				NULL,                                                           -- [ErrorFlag]
				NULL                                                            -- [ActionFlag]
		FROM 	Persons50 AS P
				INNER JOIN PersonAdditionalInfo50 AS PA	ON 	PA.mapJobsID 	= 	P.mapJobsID
														AND	PA.EmployersID 	= 	P.EmployersID
														AND	PA.[PersonsID] 	= 	P.[PersonsID]
		WHERE 	P.[mapJobsID] = @intJobsID
		)
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		

/************************************************************
		Insert new SALARYILLUSTRATION Data 
************************************************************/
SET @varLogMsg = 'Insert DataOutBAFFSalaryIllustration' 

INSERT INTO DataOutBAFFSalaryIllustration
	(
		[mapEmployersID],
		[mapJobsID],
		[mapFileLoadLogID],
		--[RecordID],
		[PersonsID],
		[PersonsMapperID],
		[DependentsMapperID],
		[MapperID],
		[RecordType],
		[SSN],
		[WithHoldingStateCode],
		[StateMaritalStatusID],
		[GrossAnnualPay],
		[LocalTaxPercent],
		[LocalTaxDollarAmount],
		[FederalExemptions],
		[StateExemptions],
		[OtherDeductions],
		[BenefitBankAmount],
		[FICAMedicareFlag],
		[FederalMaritalStatusID],
		[GrossPayPerPayPeriod],
		[StateExceptions],
		[StateExceptions1],
		[StateExceptions2],
		[StateExceptions3],
		[EmployerKey],
		[DataChangeDate],
		[ErrorFlag],
		[ActionFlag] 
	)
	(
		SELECT	
				@intEmployersID,		--[mapEmployersID],
				@intJobsID,				--[mapJobsID],
				@intFileLoadLogID,		--[mapFileLoadLogID],
				--[RecordID],			--[RecordID],
				PSI.[PersonsID],		--[PersonsID],
				P.[MapperID],			--[PersonsMapperID],
				NULL,					--[DependentsMapperID],
				P.[MapperID],			--[MapperID],
				'SI',					--[RecordType],
				P.[SSN],				--[SSN],
				PSI.[WithHoldingStateCode],	--[WithHoldingStateCode],
				PSI.[StateMaritalStatusID], --[StateMaritalStatusID],
				PSI.[GrossAnnualPay],	--[GrossAnnualPay],
				PSI.[LocalTaxPercent],	--[LocalTaxPercent],
				PSI.[LocalTaxDollarAmount],	--[LocalTaxDollarAmount],
				PSI.[FederalExemptions],	--[FederalExemptions],
				PSI.[StateExemptions],	--[StateExemptions],
				PSI.[OtherDeductions],	--[OtherDeductions],
				PSI.[BenefitBankAmount],
				PSI.[FICAMedicareFlag],	--[FICAMedicareFlag],
				PSI.[FederalMaritalStatusID],	--[FederalMaritalStatusID],
				PSI.[GrossPayPeriodSalary],		--[GrossPayPerPayPeriod],
				PSI.[StateExceptions],	--[StateExceptions],
				PSI.[StateExceptions1],	--[StateExceptions1],
				PSI.[StateExceptions2],	--[StateExceptions2],
				PSI.[StateExceptions3],	--[StateExceptions3],
				PSI.[EmployerKey],		--[EmployerKey],
				PSI.[DataChangeDate],	--[DataChangeDate],
				NULL,					--[ErrorFlag],
				NULL					--[ActionFlag] 
		FROM 	Persons50 P
				INNER JOIN PersonSalaryIllustration50 AS PSI 	ON 	PSI.mapJobsID 		= 	P.mapJobsID
																AND	PSI.EmployersID 	= 	P.EmployersID
																AND	PSI.PersonsID 		= 	P.PersonsID
		WHERE 	PSI.mapJobsID = @intJobsID
	)
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		

/************************************************************
		Insert new PERSON COB COVERAGE Data for DataOutBAFFCOBCoverage
************************************************************/
SET @varLogMsg = 'Insert DataOutBAFFCOBCoverage' 

INSERT INTO DataOutBAFFCOBCoverage
		(
		[mapEmployersID],
		[mapJobsID],
		[mapFileLoadLogID],
		--[RecordID],
		[PersonsID],
		[PersonsMapperID],
		[DependentsMapperID],
		[MapperID],
		[RecordType],
		[SSN],
		[PHLastName],
		[PHFirstName],
		[PHMiddleName],
		[PHSSN],
		[OICompanyName],
		[OIInsuranceTypeID],
		[OIPlanName],
		[OIPolicyNumber],
		[OIRefQualifierID],
		[OICoverageLevel],
		[OIEffectiveDate],
		[OITerminationDate],
		[OtherEmpProdInsurance],
		[ResponsiblePayerSequenceID],
		[EmployerKey],
		[DataChangeDate],
		[EmployeeGUID],
		[COB_ID],
		[ErrorFlag],
		[ActionFlag] 
		)
		(
		SELECT	
				@intEmployersID,		--[mapEmployersID],
				@intJobsID,				--[mapJobsID],
				@intFileLoadLogID,		--[mapFileLoadLogID],
				--[RecordID],			--[RecordID],
				COB.[PersonsID],		--[PersonsID],
				P.[MapperID],			--[PersonsMapperID],
				NULL,					--[DependentsMapperID],
				P.[MapperID],			--[MapperID],
				'CB',					--[RecordType],
				P.[SSN],				--[SSN],
				COB.[PHLastName],		--[PHLastName],
				COB.[PHFirstName],					--[PHFirstName],
				COB.[PHMiddleName],					--[PHMiddleName],
				COB.[PHSSN],						--[PHSSN],
				COB.[OICompanyName],				--[OICompanyName],
				COB.[OIInsuranceType],				--[OIInsuranceTypeID],
				COB.[OIPlanName],					--[OIPlanName],
				COB.[OIPolicyNumber],				--[OIPolicyNumber],
				COB.[OIRefQualifierID],				--[OIRefQualifierID],
				COB.[OICoverageLevel],				--[OICoverageLevel],
				COB.[OIEffectiveDate],				--[OIEffectiveDate],
				COB.[OITerminationDate],			--[OITerminationDate],
				COB.[OtherEmpProdInsurance],		--[OtherEmpProdInsurance],
				COB.[ResponsiblePayerSequence],		--[ResponsiblePayerSequenceID],
				COB.[EmployerKey],					--[EmployerKey],
				COB.[DataChangeDate],				--[DataChangeDate],
				P.[MapperID],						--[EmployeeGUID],
				COB.[PersonCOBCoverageID],			--[COB_ID],
				NULL,					--[ErrorFlag],
				NULL					--[ActionFlag] 
		FROM 	Persons50 P
				INNER JOIN PersonCOBCoverage50 AS COB 	ON 	COB.mapJobsID 		= 	P.mapJobsID
														AND	COB.EmployersID 	= 	P.EmployersID
														AND	COB.PersonsID 		= 	P.PersonsID
		WHERE 	P.[mapJobsID] = @intJobsID
		)
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		

/************************************************************
		Insert the PERSON Data into  -- DataOutBAFFCOBCoverageAssignment --
		
		TD #2820 
			Removed requirement for Dependents record
************************************************************/
SET @varLogMsg = 'Insert DataOutBAFFCOBCoverageAssignment' 

INSERT	INTO DataOutBAFFCOBCoverageAssignment(
		[mapEmployersID],
		[mapJobsID],
		[mapFileLoadLogID],
		--[RecordID],
		[PersonsID],
		[PersonsMapperID],
		[DependentsMapperID],
		[MapperID],
		[RecordType],
		[SSN],
		[DependentID],
		[COB_ID],
		[CoverageBeginDate],
		[CoverageEndDate],
		[EmployerKey],
		[ErrorFlag],
		[ActionFlag]
		)
		(
		SELECT 	@intEmployersID,                                               	-- [mapEmployersID]
				@intJobsID,                                                    	-- [mapJobsID]
				@intFileLoadLogID,                                             	-- [mapFileLoadLogID]
				--RecordID,                                                     -- [RecordID]
				P.[PersonsID],                                         -- [PersonsID]
				P.[MapperID],                                              		-- [PersonsMapperID]
				D.[MapperID],                                         			-- [DependentsMapperID]
				D.[MapperID],                                                   -- [MapperID]
				'CA',                                                 			-- [RecordType]
				P.[SSN],                                                        -- [SSN]
				DCOB.[DependentsID],                                            -- [DependentID]
				COB.[PersonCOBCoverageID],                                      -- [COB_ID]
				DCOB.[CoverageBeginDate],                                       -- [CoverageBeginDate]
				DCOB.[CoverageEndDate],                                         -- [CoverageEndDate]
				DCOB.[EmployerKey],                                             -- [EmployerKey]
				NULL,                                                           -- [ErrorFlag]
				NULL                                                            -- [ActionFlag]
		FROM 	Persons50 P
		/*
				TD #2820
				INNER JOIN Dependents50 AS D				ON 	D.mapJobsID 				= 	P.mapJobsID
															AND	D.EmployersID 				= 	P.EmployersID
															AND	D.[PersonsID] 				= 	P.[PersonsID]
		*/
				INNER JOIN PersonCOBCoverage50 AS COB		ON 	COB.mapJobsID 				= 	P.mapJobsID
															AND	COB.EmployersID 			= 	P.EmployersID
															AND	COB.[PersonsID] 			= 	P.[PersonsID]
				INNER JOIN DependentCOBCoverage50 AS DCOB	ON 	DCOB.[mapJobsID] 			= 	COB.[mapJobsID]
															AND	DCOB.[PersonCOBCoverageID] 	= 	COB.[PersonCOBCoverageID]
				-- TD #2820															
				LEFT JOIN Dependents50 AS D					ON 	D.mapJobsID 				= 	P.mapJobsID
															AND	D.EmployersID 				= 	P.EmployersID
															AND	D.[PersonsID] 				= 	P.[PersonsID]																																													
		WHERE 	P.[mapJobsID] = @intJobsID
		)
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR				

/************************************************************
		Insert the PERSON Data into  -- DataOutBAFFNextYearSalaries --
************************************************************/
SET @varLogMsg = 'Insert DataOutBAFFNextYearSalaries' 

INSERT	INTO DataOutBAFFNextYearSalaries(
		[mapEmployersID],
		[mapJobsID],
		[mapFileLoadLogID],
		--[RecordID],
		[PersonsID],
		[PersonsMapperID],
		[DependentsMapperID],
		[MapperID],
		[RecordType],
		[SSN],
		[PayCycleID],
		[Salary1Value],
		[Salary2Value],
		[Salary3Value],
		[Salary4Value],
		[Salary5Value],
		[Salary6Value],
		[Salary7Value],
		[ErrorFlag],
		[ActionFlag]
		)
		(
		SELECT 	@intEmployersID,                                               	-- [mapEmployersID]
				@intJobsID,                                                    	-- [mapJobsID]
				@intFileLoadLogID,                                             	-- [mapFileLoadLogID]
				--RecordID,                                                     -- [RecordID]
				P.[PersonsID],                                                 	-- [PersonsID]
				P.[MapperID],                                            		-- [PersonsMapperID]
				Null,                                         					-- [DependentsMapperID]
				P.[MapperID],                                                   -- [MapperID]
				'NS',                                                 			-- [RecordType]
				P.[SSN],                                                        -- [SSN]
				NYS.[PayCycleID],                                               -- [PayCycleID]
				NYS.[Salary1Value],                                             -- [Salary1Value]
				NYS.[Salary2Value],                                             -- [Salary2Value]
				NYS.[Salary3Value],                                             -- [Salary3Value]
				NYS.[Salary4Value],                                             -- [Salary4Value]
				NYS.[Salary5Value],                                             -- [Salary5Value]
				NYS.[Salary6Value],                                             -- [Salary6Value]
				NYS.[Salary7Value],                                             -- [Salary7Value]
				NULL,                                                           -- [ErrorFlag]
				NULL                                                            -- [ActionFlag]
		FROM 	Persons50 P
				INNER JOIN NextYearSalaries50 AS NYS	ON 	NYS.[mapJobsID] 	= 	P.[mapJobsID]
														AND	NYS.[EmployersID] 	= 	P.[EmployersID]
														AND	NYS.[PersonsID] 	= 	P.[PersonsID]
		WHERE 	P.[mapJobsID] = @intJobsID
		)
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		

/************************************************************
		Insert new PERSONCOVERAGE Data
************************************************************/
SET @varLogMsg = 'Insert DataOutBAFFEmployeeCoverage' 

INSERT INTO DataOutBAFFEmployeeCoverage
	(
		[mapEmployersID],
		[mapJobsID],
		[mapFileLoadLogID],
		--[RecordID],
		[PersonsID],
		[PersonsMapperID],
		[DependentsMapperID],
		[MapperID],
		[RecordType],
		[SSN],
		[ProductsID],
		[OptionsID],
		[HasCOB],
		[CoverageLevelsID],
		[CoverageBeginDate],
		[CoverageChangeDate],
		[CoverageEndDate],
		[COBRABeginDate],
		[COBRAEndDate],
		[COBRAPaidThruDate],
		[EventDate],
		[PCPName1],
		[PCPName2],
		[PayPeriodCost],
		[GoalAmount],
		[MonthlyCost],
		[MonthlyPremium],
		[Volume],
		[EmployerKey],
		[ElectionTypeName],
		[EventName],
		[CoverageCobraFlag],
		[DataChangeDate],
		[ProductStartDate],
		[CarrierStartDate],
		[CarrierTerminationDate],
		[ProdOptCovTerminationDate],
		[CoverageCostChangeDate],
		[PayPeriodCostPosttax],
		[MonthlyCostPosttax],
		[TaxFlag],
		[ConfirmationFlag],
		[ConfirmationDateTime],
		[PseudoSSN],
		[EmployeeGUID],
		[EstPCP1Patient],
		[EstPCP2Patient],
		[AssignmentDate],
		[BillingCode],
		[PriorMonthCoverage],
		[TerminationAssignmentDate],
		[OriginalVolume],
		[VolumeAge],
		[Credits],
		[PaidThroughDate],
		[ErrorFlag],
		[ActionFlag] 
	)
	(
		SELECT	
				@intEmployersID,														--[mapEmployersID],
				@intJobsID,																--[mapJobsID],
				@intFileLoadLogID,														--[mapFileLoadLogID],
				-- PC.[RecordID],														--[RecordID],
				PC.[PersonsID],															--[PersonsID],
				P.[MapperID],															--[PersonsMapperID],
				NULL,																	--[DependentsMapperID],
				P.[MapperID],															--[MapperID],
				'EC',																	--[RecordType],
				P.[SSN],																--[SSN],
				PC.[ProductsID],														--[ProductsID],
				PC.[OptionsID],															--[OptionsID],
				NULL,																	--[HasCOB],
				CAST(PC.[eeCoverageLevelsID] AS VARCHAR),								--[CoverageLevelsID],
				PC.[CoverageBeginDate],													--[CoverageBeginDate],
				PC.[CoverageChangeDate],												--[CoverageChangeDate],
				PC.[CoverageEndDate],													--[CoverageEndDate],
				NULL,														--[COBRABeginDate],
				NULL,															--[COBRAEndDate],
				NULL,														--[COBRAPaidThruDate],
				PC.[EventDate],															--[EventDate],
				PC.[PCPName1],															--[PCPName1],
				PC.[PCPName2],															--[PCPName2],
				CONVERT(VARCHAR, CAST(ISNULL(PC.[PayPeriodCostPre],0.0) AS MONEY),0),		--[PayPeriodCost],
				CONVERT(VARCHAR, CAST(ISNULL(PC.[GoalAmount],0.0) AS MONEY),0),			--[GoalAmount],
				CONVERT(VARCHAR, CAST(ISNULL(PC.[MonthlyCostPre],0.0) AS MONEY),0),		--[MonthlyCost],
				CONVERT(VARCHAR, CAST(ISNULL(PC.[MonthlyPremium],0.0) AS MONEY),0),		--[MonthlyPremium],
				CONVERT(VARCHAR, CAST(ISNULL(PC.[Volume],0.0) AS MONEY),0),				--[Volume],
				PC.[EmployerKey],														--[EmployerKey],
				CET.[ElectionName],														--[ElectionTypeName],
				CEvnt.[EventName],														--[EventName],
				0,  --This needs to be updated by a later process						--[CoverageCobraFlag],
				PC.[DataChangeDate],													--[DataChangeDate],
				PC.[ProductStartDate],													--[ProductStartDate],
				PC.[CarrierStartDate],													--[CarrierStartDate],
				PC.[CarrierTerminationDate],											--[CarrierTerminationDate],
				PC.[ProdOptCovTerminationDate],											--[ProdOptCovTerminationDate],
				PC.[CoverageCostChangeDate],											--[CoverageCostChangeDate],
				CONVERT(VARCHAR, CAST(ISNULL(PC.[PayPeriodCostPost],0.0) AS MONEY),0),	--[PayPeriodCostPosttax],
				CONVERT(VARCHAR, CAST(ISNULL(PC.[MonthlyCostPost],0.0) AS MONEY),0),	--[MonthlyCostPosttax],
				PC.[TaxFlag],				   											--[TaxFlag],
				PC.[ConfirmationFlag],		   											--[ConfirmationFlag],
				PC.[ConfirmationDateTime],	   											--[ConfirmationDateTime],
				PC.[PseudoSSN],			   												--[PseudoSSN],
				P.[MapperID],															--[EmployeeGUID],
				PC.[EstPCP1Patient],													--[EstPCP1Patient],
				PC.[EstPCP2Patient],													--[EstPCP2Patient],
				PC.[AssignmentDate],													--[AssignmentDate],
				PC.[BillingCode],														--[BillingCode],
				PC.[PriorCoverageMonth],												--[PriorMonthCoverage],
				PC.[TerminationAssignmentDate],											--[TerminationAssignmentDate],
				PC.[OriginalVolume],                                               -- [OriginalVolume]
				PC.[VolumeAge],                                                    -- [VolumeAge]
				PC.[Credits],                                                      -- [Credits]
				PC.[PaidThroughDate],                                              -- [PaidThroughDate]
				NULL,																	--[ErrorFlag],
				NULL																	--[ActionFlag] 
		FROM	PersonCoverage66 AS PC																		
				INNER JOIN Persons50 AS P 			ON 	P.mapJobsID 			= 	PC.mapJobsID
													AND P.[EmployersID] 		= 	PC.[EmployersID]
													AND P.PersonsID 			= 	PC.PersonsID												
				LEFT JOIN cameeElectionType AS CET 	ON 	CET.eeElectionTypeID 	= 	PC.eeElectionTypeID		
				LEFT JOIN cameeEvents AS CEvnt 		ON 	CEvnt.eeEventsID 		= 	PC.eeEventID						
		WHERE 	PC.[mapJobsID] = @intJobsID
	)
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		

/************************************************************
		Update PERSONCOVERAGE Data, OptionComponent1 .. 9
************************************************************/
SET @varLogMsg = 'Update PERSONCOVERAGE Data, OptionComponent1' 

UPDATE	BPC
SET		[OptionComponent1] = OL.[EmployerKey]
FROM	DataOutBAFFEmployeeCoverage AS BPC
		INNER JOIN PersonCoverage66 AS PC			ON 	PC.[mapJobsID] 			= 	BPC.[mapJobsID]
													AND	PC.[PersonsID] 			= 	BPC.[PersonsID]
													AND PC.[ProductsID] 		= 	BPC.[ProductsID]
													AND PC.[OptionsID] 			= 	BPC.[OptionsID]
		INNER JOIN PersonsLevelCoverage50 AS PLC	ON 	PLC.[mapJobsID] 		= 	PC.[mapJobsID]
													AND PLC.[PersonsCoverageID] = 	PC.[PersonsCoverageID]
		INNER JOIN camOptionsLevels AS OL			ON 	OL.[OptionsLevelsID] 	= 	PLC.[OptionsLevelsID]
													AND OL.[LevelFlag] 			= 	PLC.[LevelFlag]
													AND OL.[ProductsID] 		= 	PC.[ProductsID]
													AND OL.[OptionsID] 			= 	PC.[OptionsID]
WHERE 	BPC.[mapJobsID] = @intJobsID
AND		PLC.[LevelFlag] = 1
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		

SET @varLogMsg = 'Update PERSONCOVERAGE Data, OptionComponent2' 

UPDATE	BPC
SET		[OptionComponent2] = OL.[EmployerKey]
FROM	DataOutBAFFEmployeeCoverage AS BPC
		INNER JOIN PersonCoverage66 AS PC			ON 	PC.[mapJobsID] 			= 	BPC.[mapJobsID]
													AND	PC.[PersonsID] 			= 	BPC.[PersonsID]
													AND PC.[ProductsID] 		= 	BPC.[ProductsID]
													AND PC.[OptionsID] 			= 	BPC.[OptionsID]
		INNER JOIN PersonsLevelCoverage50 AS PLC	ON 	PLC.[mapJobsID] 		= 	PC.[mapJobsID]
													AND PLC.[PersonsCoverageID] = 	PC.[PersonsCoverageID]
		INNER JOIN camOptionsLevels AS OL			ON 	OL.[OptionsLevelsID] 	= 	PLC.[OptionsLevelsID]
													AND OL.[LevelFlag] 			= 	PLC.[LevelFlag]
													AND OL.[ProductsID] 		= 	PC.[ProductsID]
													AND OL.[OptionsID] 			= 	PC.[OptionsID]
WHERE 	BPC.[mapJobsID] = @intJobsID
AND		PLC.[LevelFlag] = 2
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		
	
	
SET @varLogMsg = 'Update PERSONCOVERAGE Data, OptionComponent3' 

UPDATE	BPC
SET		[OptionComponent3] = OL.[EmployerKey]
FROM	DataOutBAFFEmployeeCoverage AS BPC
		INNER JOIN PersonCoverage66 AS PC			ON 	PC.[mapJobsID] 			= 	BPC.[mapJobsID]
													AND	PC.[PersonsID] 			= 	BPC.[PersonsID]
													AND PC.[ProductsID] 		= 	BPC.[ProductsID]
													AND PC.[OptionsID] 			= 	BPC.[OptionsID]
		INNER JOIN PersonsLevelCoverage50 AS PLC	ON 	PLC.[mapJobsID] 		= 	PC.[mapJobsID]
													AND PLC.[PersonsCoverageID] = 	PC.[PersonsCoverageID]
		INNER JOIN camOptionsLevels AS OL			ON 	OL.[OptionsLevelsID] 	= 	PLC.[OptionsLevelsID]
													AND OL.[LevelFlag] 			= 	PLC.[LevelFlag]
													AND OL.[ProductsID] 		= 	PC.[ProductsID]
													AND OL.[OptionsID] 			= 	PC.[OptionsID]
WHERE 	BPC.[mapJobsID] = @intJobsID
AND		PLC.[LevelFlag] = 3
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		
	

SET @varLogMsg = 'Update PERSONCOVERAGE Data, OptionComponent4' 

UPDATE	BPC
SET		[OptionComponent4] = OL.[EmployerKey]
FROM	DataOutBAFFEmployeeCoverage AS BPC
		INNER JOIN PersonCoverage66 AS PC			ON 	PC.[mapJobsID] 			= 	BPC.[mapJobsID]
													AND	PC.[PersonsID] 			= 	BPC.[PersonsID]
													AND PC.[ProductsID] 		= 	BPC.[ProductsID]
													AND PC.[OptionsID] 			= 	BPC.[OptionsID]
		INNER JOIN PersonsLevelCoverage50 AS PLC	ON 	PLC.[mapJobsID] 		= 	PC.[mapJobsID]
													AND PLC.[PersonsCoverageID] = 	PC.[PersonsCoverageID]
		INNER JOIN camOptionsLevels AS OL			ON 	OL.[OptionsLevelsID] 	= 	PLC.[OptionsLevelsID]
													AND OL.[LevelFlag] 			= 	PLC.[LevelFlag]
													AND OL.[ProductsID] 		= 	PC.[ProductsID]
													AND OL.[OptionsID] 			= 	PC.[OptionsID]
WHERE 	BPC.[mapJobsID] = @intJobsID
AND		PLC.[LevelFlag] = 4
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		
	

SET @varLogMsg = 'Update PERSONCOVERAGE Data, OptionComponent5' 

UPDATE	BPC
SET		[OptionComponent5] = OL.[EmployerKey]
FROM	DataOutBAFFEmployeeCoverage AS BPC
		INNER JOIN PersonCoverage66 AS PC			ON 	PC.[mapJobsID] 			= 	BPC.[mapJobsID]
													AND	PC.[PersonsID] 			= 	BPC.[PersonsID]
													AND PC.[ProductsID] 		= 	BPC.[ProductsID]
													AND PC.[OptionsID] 			= 	BPC.[OptionsID]
		INNER JOIN PersonsLevelCoverage50 AS PLC	ON 	PLC.[mapJobsID] 		= 	PC.[mapJobsID]
													AND PLC.[PersonsCoverageID] = 	PC.[PersonsCoverageID]
		INNER JOIN camOptionsLevels AS OL			ON 	OL.[OptionsLevelsID] 	= 	PLC.[OptionsLevelsID]
													AND OL.[LevelFlag] 			= 	PLC.[LevelFlag]
													AND OL.[ProductsID] 		= 	PC.[ProductsID]
													AND OL.[OptionsID] 			= 	PC.[OptionsID]
WHERE 	BPC.[mapJobsID] = @intJobsID
AND		PLC.[LevelFlag] = 5
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		
	

SET @varLogMsg = 'Update PERSONCOVERAGE Data, OptionComponent6' 

UPDATE	BPC
SET		[OptionComponent6] = OL.[EmployerKey]
FROM	DataOutBAFFEmployeeCoverage AS BPC
		INNER JOIN PersonCoverage66 AS PC			ON 	PC.[mapJobsID] 			= 	BPC.[mapJobsID]
													AND	PC.[PersonsID] 			= 	BPC.[PersonsID]
													AND PC.[ProductsID] 		= 	BPC.[ProductsID]
													AND PC.[OptionsID] 			= 	BPC.[OptionsID]
		INNER JOIN PersonsLevelCoverage50 AS PLC	ON 	PLC.[mapJobsID] 		= 	PC.[mapJobsID]
													AND PLC.[PersonsCoverageID] = 	PC.[PersonsCoverageID]
		INNER JOIN camOptionsLevels AS OL			ON 	OL.[OptionsLevelsID] 	= 	PLC.[OptionsLevelsID]
													AND OL.[LevelFlag] 			= 	PLC.[LevelFlag]
													AND OL.[ProductsID] 		= 	PC.[ProductsID]
													AND OL.[OptionsID] 			= 	PC.[OptionsID]
WHERE 	BPC.[mapJobsID] = @intJobsID
AND		PLC.[LevelFlag] = 6
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		
	
SET @varLogMsg = 'Update PERSONCOVERAGE Data, OptionComponent7' 

UPDATE	BPC
SET		[OptionComponent7] = OL.[EmployerKey]
FROM	DataOutBAFFEmployeeCoverage AS BPC
		INNER JOIN PersonCoverage66 AS PC			ON 	PC.[mapJobsID] 			= 	BPC.[mapJobsID]
													AND	PC.[PersonsID] 			= 	BPC.[PersonsID]
													AND PC.[ProductsID] 		= 	BPC.[ProductsID]
													AND PC.[OptionsID] 			= 	BPC.[OptionsID]
		INNER JOIN PersonsLevelCoverage50 AS PLC	ON 	PLC.[mapJobsID] 		= 	PC.[mapJobsID]
													AND PLC.[PersonsCoverageID] = 	PC.[PersonsCoverageID]
		INNER JOIN camOptionsLevels AS OL			ON 	OL.[OptionsLevelsID] 	= 	PLC.[OptionsLevelsID]
													AND OL.[LevelFlag] 			= 	PLC.[LevelFlag]
													AND OL.[ProductsID] 		= 	PC.[ProductsID]
													AND OL.[OptionsID] 			= 	PC.[OptionsID]
WHERE 	BPC.[mapJobsID] = @intJobsID
AND		PLC.[LevelFlag] = 7
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		
	

SET @varLogMsg = 'Update PERSONCOVERAGE Data, OptionComponent8' 

UPDATE	BPC
SET		[OptionComponent8] = OL.[EmployerKey]
FROM	DataOutBAFFEmployeeCoverage AS BPC
		INNER JOIN PersonCoverage66 AS PC			ON 	PC.[mapJobsID] 			= 	BPC.[mapJobsID]
													AND	PC.[PersonsID] 			= 	BPC.[PersonsID]
													AND PC.[ProductsID] 		= 	BPC.[ProductsID]
													AND PC.[OptionsID] 			= 	BPC.[OptionsID]
		INNER JOIN PersonsLevelCoverage50 AS PLC	ON 	PLC.[mapJobsID] 		= 	PC.[mapJobsID]
													AND PLC.[PersonsCoverageID] = 	PC.[PersonsCoverageID]
		INNER JOIN camOptionsLevels AS OL			ON 	OL.[OptionsLevelsID] 	= 	PLC.[OptionsLevelsID]
													AND OL.[LevelFlag] 			= 	PLC.[LevelFlag]
													AND OL.[ProductsID] 		= 	PC.[ProductsID]
													AND OL.[OptionsID] 			= 	PC.[OptionsID]
WHERE 	BPC.[mapJobsID] = @intJobsID
AND		PLC.[LevelFlag] = 8
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		
	

SET @varLogMsg = 'Update PERSONCOVERAGE Data, OptionComponent9' 

UPDATE	BPC
SET		[OptionComponent9] = OL.[EmployerKey]
FROM	DataOutBAFFEmployeeCoverage AS BPC
		INNER JOIN PersonCoverage66 AS PC			ON 	PC.[mapJobsID] 			= 	BPC.[mapJobsID]
													AND	PC.[PersonsID] 			= 	BPC.[PersonsID]
													AND PC.[ProductsID] 		= 	BPC.[ProductsID]
													AND PC.[OptionsID] 			= 	BPC.[OptionsID]
		INNER JOIN PersonsLevelCoverage50 AS PLC	ON 	PLC.[mapJobsID] 		= 	PC.[mapJobsID]
													AND PLC.[PersonsCoverageID] = 	PC.[PersonsCoverageID]
		INNER JOIN camOptionsLevels AS OL			ON 	OL.[OptionsLevelsID] 	= 	PLC.[OptionsLevelsID]
													AND OL.[LevelFlag] 			= 	PLC.[LevelFlag]
													AND OL.[ProductsID] 		= 	PC.[ProductsID]
													AND OL.[OptionsID] 			= 	PC.[OptionsID]
WHERE 	BPC.[mapJobsID] = @intJobsID
AND		PLC.[LevelFlag] = 9
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		

/************************************************************
		Insert new DataOutBAFFEmployeePendingCoverage Data 
************************************************************/
SET @varLogMsg = 'Insert DataOutBAFFEmployeePendingCoverage' 

INSERT 	INTO DataOutBAFFEmployeePendingCoverage
		(
		[mapEmployersID],
		[mapJobsID],
		[mapFileLoadLogID],
		--[RecordID],
		[PersonsID],
		[PersonsMapperID],
		[DependentsMapperID],
		[MapperID],
		[RecordType],
		[SSN],
		[ProductsID],
		[OptionsID],
		[HasCOB],
		[CoverageLevelsID],
		[CoverageBeginDate],
		[CoverageChangeDate],
		[CoverageEndDate],
		[COBRABeginDate],
		[COBRAEndDate],
		[COBRAPaidThruDate],
		[EventDate],
		[PCPName1],
		[PCPName2],
		[PayPeriodCost],
		[GoalAmount],
		[MonthlyCost],
		[MonthlyPremium],
		[Volume],
		[EmployerKey],
		[ElectionTypeName],
		[EventName],
		[CoverageCobraFlag],
		[DataChangeDate],
		[ProductStartDate],
		[CarrierStartDate],
		[CarrierTerminationDate],
		[ProdOptCovTerminationDate],
		[CoverageCostChangeDate],
		[PayPeriodCostPosttax],
		[MonthlyCostPosttax],
		[TaxFlag],
		[ConfirmationFlag],
		[ConfirmationDateTime],
		[PseudoSSN],
		[EmployeeGUID],
		[EstPCP1Patient],
		[EstPCP2Patient],
		[AssignmentDate],
		[BillingCode],
		[PriorMonthCoverage],
		[TerminationAssignmentDate],
		[OriginalVolume],
		[VolumeAge],
		[ErrorFlag],
		[ActionFlag] 
		)
		(
		SELECT	
				@intEmployersID,														--[mapEmployersID],
				@intJobsID,																--[mapJobsID],
				@intFileLoadLogID,														--[mapFileLoadLogID],
				-- PC.[RecordID],														--[RecordID],
				PC.[PersonsID],															--[PersonsID],
				P.[MapperID],															--[PersonsMapperID],
				NULL,																	--[DependentsMapperID],
				P.[MapperID],															--[MapperID],
				'CP',																	--[RecordType],
				P.[SSN],																--[SSN],
				PC.[ProductsID],														--[ProductsID],
				PC.[OptionsID],															--[OptionsID],
				NULL,											--[HasCOB],
				CAST(PC.[eeCoverageLevelsID] AS VARCHAR),								--[CoverageLevelsID],
				PC.[CoverageBeginDate],													--[CoverageBeginDate],
				PC.[CoverageChangeDate],												--[CoverageChangeDate],
				PC.[CoverageEndDate],													--[CoverageEndDate],
				NULL,														--[COBRABeginDate],
				NULL,															--[COBRAEndDate],
				NULL,														--[COBRAPaidThruDate],
				PC.[EventDate],															--[EventDate],
				PC.[PCPName1],															--[PCPName1],
				PC.[PCPName2],															--[PCPName2],
				CONVERT(VARCHAR, CAST(ISNULL(PC.[PayPeriodCostPre],0.0) AS MONEY),0),		--[PayPeriodCost],
				CONVERT(VARCHAR, CAST(ISNULL(PC.[GoalAmount],0.0) AS MONEY),0),			--[GoalAmount],
				CONVERT(VARCHAR, CAST(ISNULL(PC.[MonthlyCostPre],0.0) AS MONEY),0),		--[MonthlyCost],
				CONVERT(VARCHAR, CAST(ISNULL(PC.[MonthlyPremium],0.0) AS MONEY),0),		--[MonthlyPremium],
				CONVERT(VARCHAR, CAST(ISNULL(PC.[Volume],0.0) AS MONEY),0),				--[Volume],
				PC.[EmployerKey],														--[EmployerKey],
				CET.[ElectionName],														--[ElectionTypeName],
				CEvnt.[EventName],														--[EventName],
				0,  --This needs to be updated by a later process						--[CoverageCobraFlag],
				PC.[DataChangeDate],													--[DataChangeDate],
				PC.[ProductStartDate],													--[ProductStartDate],
				PC.[CarrierStartDate],													--[CarrierStartDate],
				PC.[CarrierTerminationDate],											--[CarrierTerminationDate],
				PC.[ProdOptCovTerminationDate],											--[ProdOptCovTerminationDate],
				PC.[CoverageCostChangeDate],											--[CoverageCostChangeDate],
				CONVERT(VARCHAR, CAST(ISNULL(PC.[PayPeriodCostPost],0.0) AS MONEY),0),	--[PayPeriodCostPosttax],
				CONVERT(VARCHAR, CAST(ISNULL(PC.[MonthlyCostPost],0.0) AS MONEY),0),	--[MonthlyCostPosttax],
				PC.[TaxFlag],				   											--[TaxFlag],
				PC.[ConfirmationFlag],		   											--[ConfirmationFlag],
				PC.[ConfirmationDateTime],	   											--[ConfirmationDateTime],
				PC.[PseudoSSN],			   												--[PseudoSSN],
				P.[MapperID],															--[EmployeeGUID],
				PC.[EstPCP1Patient],													--[EstPCP1Patient],
				PC.[EstPCP2Patient],													--[EstPCP2Patient],
				PC.[AssignmentDate],													--[AssignmentDate],
				PC.[BillingCode],														--[BillingCode],
				PC.[PriorCoverageMonth],												--[PriorMonthCoverage],
				PC.[TerminationAssignmentDate],											--[TerminationAssignmentDate],
				PC.[OriginalVolume],                                               -- [OriginalVolume]
				PC.[VolumeAge],                                                    -- [VolumeAge]
				NULL,																	--[ErrorFlag],
				NULL																	--[ActionFlag] 
		FROM	PendingPersCoverage66 AS PC
				INNER JOIN Persons50 AS P 			ON 	P.mapJobsID 			= 	PC.mapJobsID
													AND P.EmployersID			=	PC.EmployersID
													AND P.PersonsID 			= 	PC.PersonsID
				LEFT JOIN cameeElectionType AS CET 	ON 	CET.eeElectionTypeID 	= 	PC.eeElectionTypeID
				LEFT JOIN cameeEvents AS CEvnt 		ON 	CEvnt.eeEventsID 		= 	PC.eeEventID
		WHERE 	PC.mapJobsID = @intJobsID
		)
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR			

/************************************************************
		Insert new DEPENDENTS Data for DataOutPLICH01HRDependents
************************************************************/
SET @varLogMsg = 'Insert DataOutBAFFDependents' 

INSERT INTO DataOutBAFFDependents
	(
		[mapEmployersID],
		[mapJobsID],
		[mapFileLoadLogID],
		--[RecordID],
		[PersonsID],
		[PersonsMapperID],
		[DependentsMapperID],
		[MapperID],
		[RecordType],
		[EmployeeSSN],
		[DependentsID],
		[DependentOrder],
		[IsBeneficiary],
		[FirstName],
		[MiddleName],
		[LastName],
		[Gender],
		[DependentSSN],
		[DateOfBirth],
		[MaritalStatusID],
		[JobTitle],
		[Email],
		[SameAddressAsEmployee],
		[Address],
		[Address2],
		[City],
		[State],
		[ZipCode],
		[ZipCodeExtension],
		[HomePhone],
		[WorkPhone],
		[DependentRelationID],
		[DependentStatusID],
		[EmployerKey],
		[COBRAFlag],
		[County],
		[Country],
		[MedicareABeginDate],
		[MedicareAEndDate],
		[MedicareBBeginDate],
		[MedicareBEndDate],
		[MedicareNumber],
		[MedicareReason],
		[SchoolName],
		[DataChangeDate],
		[NameSuffix],
		[SalutationID],
		[EmployeeGUID],
		[DependentGUID],
		[DeathDate],
		[ErrorFlag],
		[ActionFlag] 
	)
	(
		SELECT	
				@intEmployersID,							--[mapEmployersID],
				@intJobsID,									--[mapJobsID],
				@intFileLoadLogID,							--[mapFileLoadLogID],
				-- [RecordID],								--[RecordID],
				D.[PersonsID],								--[PersonsID],
				P.[MapperID],								--[PersonsMapperID],
				D.[MapperID],								--[DependentsMapperID],
				D.[MapperID],								--[MapperID],
				'DE',										--[RecordType],
				P.[SSN],									--[EmployeeSSN],
				D.[DependentsID],							--[DependentsID],
				CAST(D.[DependentOrder] AS VARCHAR),		--[DependentOrder],
				CAST(D.[IsBeneficiary] AS VARCHAR),			--[IsBeneficiary],
				D.[FirstName],								--[FirstName],
				D.[MiddleName],								--[MiddleName],
				D.[LastName],								--[LastName],
				CAST(D.[eeGenderID] AS VARCHAR),			--[Gender],
				D.[SSN],									--[DependentSSN],
				D.[DateOfBirth],							--[DateOfBirth],
				CAST(D.[eeMaritalStatusID] AS VARCHAR),		--[MaritalStatusID],
				D.[Title],									--[JobTitle],
				D.[Email],									--[Email],
				CAST(D.[SameAddressAsPerson] AS VARCHAR),	--[SameAddressAsEmployee],
				D.[Address],								--[Address],
				D.[Address2],								--[Address2],
				D.[City],									--[City],
				D.[State],									--[State],
				ZipCode = 									--[ZipCode],
					CASE LEN(D.[Zip])						
						WHEN 5 THEN D.[Zip]					
						ELSE LEFT(D.[Zip], 5)				
					END,									
				ZipCodeExtension = 							--[ZipCodeExtension],
					CASE LEN(D.[Zip])						
						WHEN 10 THEN RIGHT(D.[Zip], 4)			
						ELSE Null										
					END,												
				D.[HomePhone],								--[HomePhone],	
				D.[WorkPhone],								--[WorkPhone],					 
				CAST(D.[eeDependentRelationID] AS VARCHAR),	--[DependentRelationID],			 
				CAST(D.[eeDependentStatusID] AS VARCHAR),	--[DependentStatusID],				
				D.[EmployerKey],							--[EmployerKey],					 
				NULL,										--[COBRAFlag],						
				D.[County],									--[County],						 
				D.[Country], --'US',						--[Country],						 
				D.[MedicareABeginDate],						--[MedicareABeginDate],			 
				D.[MedicareAEndDate],						--[MedicareAEndDate],				 
				D.[MedicareBBeginDate],						--[MedicareBBeginDate],			 
				D.[MedicareBEndDate],						--[MedicareBEndDate],				 
				D.[MedicareNumber],							--[MedicareNumber],				 
				D.[MedicareReason],							--[MedicareReason],						
				DA.[SchoolName],							--[SchoolName],							
				D.[DataChangeDate],							--[DataChangeDate],				 
				D.[NameSuffix],								--[NameSuffix],
				D.[eeSalutationID],							--[SalutationID],
				P.[MapperID],								--[EmployeeGUID],
				D.[MapperID],								--[DependentGUID],
				D.[DeathDate],								--[DeathDate],
				NULL,										--[ErrorFlag],					 
				NULL		 								--[ActionFlag] 					 
		FROM	Dependents50 AS D
				INNER JOIN Persons50 AS P 					ON 	P.mapJobsID 		= 	D.mapJobsID
															AND P.EmployersID		=	D.EmployersID
															AND P.PersonsID 		= 	D.PersonsID
				LEFT JOIN DependentsAdditionalInfo50 AS DA	ON 	DA.mapJobsID 		= 	D.mapJobsID
															AND DA.[DependentsID] 	= 	D.[DependentsID]
		WHERE 	D.mapJobsID = @intJobsID
		)
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		

/************************************************************
		Insert new DEPENDENTS ADDITIONAL INFO Data 
************************************************************/
SET @varLogMsg = 'Insert DataOutBAFFDependentAdditionalInfo' 

INSERT INTO DataOutBAFFDependentAdditionalInfo
		(
		[mapEmployersID],
		[mapJobsID],
		[mapFileLoadLogID],
		--[RecordID],
		[PersonsID],
		[PersonsMapperID],
		[DependentsMapperID],
		[MapperID],
		[RecordType],
		[DependentsID],
		[BirthState],
		[GrossAnnualPay],
		[HoursWorkedPerWeek],
		[JobTitle],
		[HireDate],
		[EmpName],
		[EmpAddress],
		[EmpAddress2],
		[EmpCity],
		[EmpState],
		[EmpZip],
		[EmpZipCodeExtension],
		[CurrentlyWorking],
		[OccupationCode],
		[EmployerKey],
		[DataChangeDate],
		[EmployeeGUID],
		[DependentGUID],
		[EmpPhone],
		[EmpFTIN],
		[HealthRelatedCode],
		[Height],
		[Weight],
		[SameMailingAddressFlag],
		[MailAddress],
		[MailAddress1],
		[MailCity],
		[MailState],
		[MailZip],
		[MailZipExt],
		[MailCounty],
		[MailCountry],
		[SchoolName],
		[SchoolAddress],
		[SchoolAddress1],
		[SchoolCity],
		[SchoolState],
		[SchoolZip],
		[SchoolZipExt],
		[SchoolPhone],
		[CustodialFlag],
		[ResponsiblePersonCode],
		[CustodialFirstName],
		[CustodialLastName],
		[CustodialAddress],
		[CustodialAddress1],
		[CustodialCity],
		[CustodialState],
		[CustodialZip],
		[CustodialZipExt],
		[CustodialPhone],
		[NamePrefix],
		[ErrorFlag],
		[ActionFlag] 
		)
		(
		SELECT	
				@intEmployersID,							--[mapEmployersID],
				@intJobsID,									--[mapJobsID],
				@intFileLoadLogID,							--[mapFileLoadLogID],
				-- [RecordID],								--[RecordID],
				D.[PersonsID],								--[PersonsID],
				P.[MapperID],								--[PersonsMapperID],
				D.[MapperID],								--[DependentsMapperID],
				D.[MapperID],								--[MapperID],
				'DA',										--[RecordType],
				DA.[DependentsID],			   				--[DependentsID],
				DA.[BirthState],			   				--[BirthState],
				DA.[GrossAnnualPay],		   					--[GrossAnualPay],
				DA.[HoursWorkedPerWeek],	   				--[HoursWorkedPerWeek],
				DA.[JobTitle],				   				--[JobTitle],
				DA.[HireDate],				   				--[HireDate],
				DA.[EmpName],				   				--[EmpName],
				DA.[EmpAddress],			   				--[EmpAddress],
				DA.[EmpAddress1],			   				--[EmpAddress2],
				DA.[EmpCity],				   				--[EmpCity],
				DA.[EmpState],				   				--[EmpState],
				ZipCode = 									--[EmpZip],
					CASE LEN(DA.[EmpZip])						
						WHEN 5 THEN DA.[EmpZip]					
						ELSE LEFT(DA.[EmpZip], 5)				
					END,									
				ZipCodeExtension = 							--[EmpZipCodeExtension],
					CASE LEN(DA.[EmpZip])						
						WHEN 10 THEN RIGHT(DA.[EmpZip], 4)			
						ELSE Null										
					END,												
				DA.[CurrentlyWorking],		   				--[CurrentlyWorking],
				DA.[OccupationCode],		   				--[OccupationCode],
				DA.[EmployerKey],			   				--[EmployerKey],
				DA.[DataChangeDate],		   				--[DataChangeDate],
				P.[MapperID],                                                 	-- [EmployeeGUID]
				D.[MapperID],                                              		-- [DependentGUID]
				DA.[EmpPhone],                                                  -- [EmpPhone]
				DA.[EmpFTID],                                                   -- [EmpFTIN]
				DA.[HealthRelatedCode],                                         -- [HealthRelatedCode]
				DA.[Height],                                                    -- [Height]
				DA.[Weight],                                                    -- [Weight]
				DA.[SameMailingAddressFlag],                                    -- [SameMailingAddressFlag]
				DA.[MailAddress],                                               -- [MailAddress]
				DA.[MailAddress1],                                              -- [MailAddress1]
				DA.[MailCity],                                                  -- [MailCity]
				DA.[MailState],                                                 -- [MailState]
				MailZip = 														-- [MailZip],
					CASE LEN(DA.[MailZip])						
						WHEN 5 THEN DA.[MailZip]					
						ELSE LEFT(DA.[MailZip], 5)				
					END,									
				MailZipExt = 													-- [MailZipExt],
					CASE LEN(DA.[MailZip])						
						WHEN 10 THEN RIGHT(DA.[MailZip], 4)			
						ELSE Null										
					END,												
				DA.[MailCounty],                                                -- [MailCounty]
				DA.[MailCountry],                                               -- [MailCountry]
				DA.[SchoolName],                                                -- [SchoolName]
				DA.[SchoolAddress],                                             -- [SchoolAddress]
				DA.[SchoolAddress1],                                            -- [SchoolAddress1]
				DA.[SchoolCity],                                                -- [SchoolCity]
				DA.[SchoolState],                                               -- [SchoolState]
				SchoolZip = 													-- [SchoolZip],
					CASE LEN(DA.[SchoolZip])						
						WHEN 5 THEN DA.[SchoolZip]					
						ELSE LEFT(DA.[SchoolZip], 5)				
					END,									
				SchoolZipExt = 													-- [SchoolZipExt],
					CASE LEN(DA.[SchoolZip])						
						WHEN 10 THEN RIGHT(DA.[SchoolZip], 4)			
						ELSE Null										
					END,												
				DA.[SchoolPhone],                                               -- [SchoolPhone]
				DA.[CustodialFlag],                                             -- [CustodialFlag]
				DA.[ResponsiblePersonCode],                                     -- [ResponsiblePersonCode]
				DA.[CustodialFirstName],                                        -- [CustodialFirstName]
				DA.[CustodialLastName],                                         -- [CustodialLastName]
				DA.[CustodialAddress],                                          -- [CustodialAddress]
				DA.[CustodialAddress1],                                         -- [CustodialAddress1]
				DA.[CustodialCity],                                             -- [CustodialCity]
				DA.[CustodialState],                                            -- [CustodialState]
				CustodialZip = 													-- [CustodialZip],
					CASE LEN(DA.[CustodialZip])						
						WHEN 5 THEN DA.[CustodialZip]					
						ELSE LEFT(DA.[CustodialZip], 5)				
					END,									
				CustodialZipExt = 												-- [CustodialZipExt],
					CASE LEN(DA.[CustodialZip])						
						WHEN 10 THEN RIGHT(DA.[CustodialZip], 4)			
						ELSE Null										
					END,												
				DA.[CustodialPhone],                                    -- [CustodialPhone]
				DA.[NamePrefix],                                                 -- [NamePrefix]
				NULL,										--[ErrorFlag],					 
				NULL		 								--[ActionFlag] 					 
		FROM	Dependents50 AS D
				INNER JOIN DependentsAdditionalInfo50 DA 	ON 	DA.[mapJobsID]		=	D.[mapJobsID]
															AND	DA.[EmployersID]	=	D.[EmployersID]
															AND DA.DependentsID 	= 	D.DependentsID
				INNER JOIN Persons50 AS P 					ON 	P.mapJobsID 		= 	D.mapJobsID
															AND	P.[EmployersID]		=	D.[EmployersID]
															AND P.PersonsID 		= 	D.PersonsID
		WHERE 	DA.mapJobsID = @intJobsID
		)
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		

/************************************************************
		Insert new DEPENDENTCOVERAGE Data for DEPENDENTCOVERAGE
************************************************************/
SET @varLogMsg = 'Insert DataOutBAFFDependentCoverage' 

INSERT INTO DataOutBAFFDependentCoverage
		(
		[mapEmployersID],
		[mapJobsID],
		[mapFileLoadLogID],
		--[RecordID],
		[PersonsID],
		[PersonsMapperID],
		[DependentsMapperID],
		[MapperID],
		[RecordType],
		[ProductsID],
		[OptionsID],
		[DependentsID],
		[HasCOB],
		[CoverageBeginDate],
		[CoverageChangeDate],
		[CoverageEndDate],
		[COBRABeginDate],
		[COBRAEndDate],
		[COBRAPaidThruDate],
		[PCPName1],
		[PCPName2],
		[EmployerKey],
		[ElectionTypeName],
		[EventName],
		[EventDate],
		[CoverageCOBRAFlag],
		[OverageFlag],
		[DataChangeDate],
		[PseudoSSN],
		[ProductStartDate],
		[EmployeeGUID],
		[DependentGUID],
		[EstPCP1Patient],
		[EstPCP2Patient],
		[AssignmentDate],
		[PriorMonthCoverage],
		[TerminationAssignmentDate],
		[eeCoverageLevelsID],
		[CarrierStartDate],
		[CarrierTerminationDate],
		[ProdOptCovTerminationDate],		
		[ErrorFlag],
		[ActionFlag] 
		)
		(	
		SELECT	
				@intEmployersID,				--[mapEmployersID],
				@intJobsID,						--[mapJobsID],
				@intFileLoadLogID,				--[mapFileLoadLogID],
				-- [RecordID],					--[RecordID],
				PC.[PersonsID],					--[PersonsID],
				P.[MapperID],					--[PersonsMapperID],
				D.[MapperID],					--[DependentsMapperID],
				D.[MapperID],					--[MapperID],
				'DC',							--[RecordType],
				-- TD #2775
				--PC.[ProductsID],				--[ProductsID],
				--PC.[OptionsID],					--[OptionsID],
				DC.[ProductsID],				--[ProductsID],
				DC.[OptionsID],					--[OptionsID],
				-- TD #2775
				DC.[DependentsID],				--[DependentsID],
				NULL,							--[HasCOB],
				DC.[CoverageBeginDate],			--[CoverageBeginDate],
				DC.[CoverageChangeDate],		--[CoverageChangeDate],
				DC.[CoverageEndDate],			--[CoverageEndDate],
				NULL,							--[COBRABeginDate],
				NULL,							--[COBRAEndDate],
				NULL,							--[COBRAPaidThruDate],
				DC.[PCPName1],					--[PCPName1],
				DC.[PCPName2],					--[PCPName2],
				DC.[EmployerKey],				--[EmployerKey],
				CET.[ElectionName],				--[ElectionTypeName],
				CEvnt.[EventName],				--[EventName],
				DC.[EventDate],					--[EventDate],
				0,	--We will update this later	--[CoverageCOBRAFlag],
				DC.[OverageCoverageFlag],		--[OverageFlag],
				DC.[DataChangeDate],			--[DataChangeDate],
				DC.[PseudoSSN],					--[PseudoSSN],
				DC.[ProductStartDate],			--[ProductStartDate]
				P.[MapperID],															--[EmployeeGUID],
				D.[MapperID],															--[DependentGUID],
				DC.[EstPCP1Patient],													--[EstPCP1Patient],
				DC.[EstPCP2Patient],													--[EstPCP2Patient],
				DC.[AssignmentDate],													--[AssignmentDate],
				DC.[PriorCoverageMonth],												--[PriorMonthCoverage],
				DC.[TerminationAssignmentDate],											--[TerminationAssignmentDate],
				-- TD #2775
				DC.[eeCoverageLevelsID],
				DC.[CarrierStartDate],
				DC.[CarrierTerminationDate],
				DC.[ProdOptCovTerminationDate],
				-- TD #2775
				NULL,							--[ErrorFlag],
				NULL							--[ActionFlag] 
		FROM	-- TD #2775
				--DependentCoverage50 DC
				DependentCoverageCampus AS DC
				-- TD #2775
				INNER JOIN PersonCoverage66 AS PC 	ON 	PC.mapJobsID 			= 	DC.mapJobsID
													AND	PC.[EmployersID]		=	DC.[EmployersID]
													AND PC.PersonsCoverageID 	= 	DC.PersonsCoverageID
				INNER JOIN Persons50 AS P 			ON 	P.mapJobsID 			= 	PC.mapJobsID
													AND	P.[EmployersID]			=	PC.[EmployersID]
													AND P.PersonsID 			= 	PC.PersonsID
				INNER JOIN Dependents50 AS D 		ON 	D.mapJobsID 			= 	DC.mapJobsID
													AND	D.DependentsID 			= 	DC.DependentsID
													AND	D.[EmployersID]			=	DC.[EmployersID]
													AND D.PersonsID 			= 	P.PersonsID
				LEFT JOIN cameeElectionType AS CET 	ON 	CET.eeElectionTypeID 	= 	DC.eeElectionTypeID
				LEFT JOIN cameeEvents AS CEvnt 		ON 	CEvnt.eeEventsID 		= 	DC.eeEventID
		WHERE 	DC.mapJobsID = @intJobsID
	)
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		

/************************************************************
		Update OptionsID for DC
		-- Removed for TD #2775
************************************************************/
/*
IF (@intNextYearMode = 0)
	BEGIN
		SET @varLogMsg = 'Update OptionsID for DC' 
		
		UPDATE	DC
		SET  	[OptionsID] = DCPO.[OptionsID]
		FROM    DataOutBAFFDependentCoverage AS DC
				INNER JOIN DependentCoverageProductOptionCampus AS DCPO		ON 	DCPO.[mapJobsID] 	= 	DC.[mapJobsID]
																			AND DCPO.[DependentsID] = 	DC.[DependentsID]
																			AND DCPO.[ProductsID] 	= 	DC.[ProductsID]
																			AND DCPO.[OptionsID] 	!= 	DC.[OptionsID]
																			AND CAST(DCPO.[DataChangeDate] AS datetime) 	> 	CAST(DC.[DataChangeDate] AS datetime)
																			-- Added on 11/29/05 per TD #576
																			AND	CAST(DCPO.[DataChangeDate] AS datetime)		> 	CAST(DC.[CoverageChangeDate] as datetime)
		WHERE	DC.[mapJobsID] = @intJobsID
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		
	END

*/
/************************************************************
		Insert new BENEFICIARYCOVERAGEPERCENTS Data for BENEFICIARYCOVERAGEPERCENTS
************************************************************/
SET @varLogMsg = 'Insert DataOutBAFFBeneficiaryCoveragePercents' 

INSERT INTO DataOutBAFFBeneficiaryCoveragePercents
	(
	[mapEmployersID],
	[mapJobsID],
	[mapFileLoadLogID],
	--[RecordID],
	[PersonsID],
	[PersonsMapperID],
	[DependentsMapperID],
	[MapperID],
	[RecordType],
	[DependentsID],
	[ProductsID],
	[OptionsID],
	[PrimaryFlag],
	[Percentage],
	[DataChangeDate],
	[AssignmentDate],
	[ErrorFlag],
	[ActionFlag] 
	)
	(
		SELECT	
				BCP.[mapEmployersID],					--[mapEmployersID],
				BCP.[mapJobsID],						--[mapJobsID],
				BCP.[mapFileLoadLogID],					--[mapFileLoadLogID],
				-- [RecordID],							--[RecordID],
				PC.[PersonsID],							--[PersonsID],
				P.[MapperID],							--[PersonsMapperID],
				D.[MapperID],							--[DependentsMapperID],
				D.[MapperID],							--[MapperID],
				'BP',									--[RecordType],
				BCP.[DependentsID],						--[DependentsID],
				PC.[ProductsID],						--[ProductsID],
				PC.[OptionsID],							--[OptionsID],
				CAST(BCP.[IsPrimary] AS VARCHAR),		--[PrimaryFlag],
				CAST(BCP.[Percentage] AS VARCHAR),		--[Percentage],
				BCP.[DataChangeDate],					--[DataChangeDate],
				-- TNB 20041103 CODECHANGE, ADDED
				BCP.[AssignmentDate],					--[AssignmentDate],
				NULL,									--[ErrorFlag],
				NULL									--[ActionFlag] 
		FROM	BeneficiaryCoveragePercents50 AS BCP
				INNER JOIN PersonCoverage66 AS PC 	ON 	PC.mapJobsID 		= 	BCP.mapJobsID
													AND	PC.[EmployersID]	=	BCP.[EmployersID]
													AND PC.ProductsID 		= 	BCP.ProductsID
				INNER JOIN Persons50 AS P 			ON 	P.mapJobsID 		= 	PC.mapJobsID
													AND	P.[EmployersID]		=	PC.[EmployersID]
													AND P.PersonsID 		= 	PC.PersonsID
				INNER JOIN Dependents50 AS D 		ON 	BCP.mapJobsID 		= 	D.mapJobsID
													AND	BCP.DependentsID 	= 	D.DependentsID
													AND	BCP.[EmployersID]	=	D.[EmployersID]
													AND P.PersonsID 		= 	D.PersonsID	
		WHERE 	BCP.mapEmployersID = @intEmployersID
		AND		BCP.mapJobsID = @intJobsID
	)
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		

/************************************************************
-- Update the PersonCoverage Record with the COBRA information
************************************************************/
--Create a Temp Table to hold the PersonID and MaxTableRecordID
SET @varLogMsg = 'CREATE TABLE #tmpPDCC' 

CREATE TABLE #tmpPDCC
	(
		[PersonsID] int,
		[DependentsID] int,
		[ProductsID] int,
		[OptionsID] int,
		[TableRecordID] int
	)
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		

--Insert Unique records into the Database
SET @varLogMsg = 'Insert Into #tmpPDCC' 

INSERT INTO #tmpPDCC
SELECT	[PersonsID], 
		[DependentsID],
		[ProductsID],
		[OptionsID],
		MAX([TableRecordID])
FROM	PersonDependentCobraCoverage45
GROUP BY
		[PersonsID],
		[DependentsID],
		[ProductsID],
		[OptionsID]

	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		
	
/*************
Persons
*************/
SET @varLogMsg = 'Update CoverageCobraFlag - Persons' 

UPDATE	DOEC
SET		[CoverageCobraFlag] = 
			CASE 
				WHEN PDCC.SendStatusFlag = 0 THEN 1
				WHEN PDCC.SendStatusFlag = 1 THEN 2
			END
FROM	PersonDependentCobraCoverage45 AS PDCC
		INNER JOIN #tmpPDCC T ON PDCC.TableRecordID = T.TableRecordID
		INNER JOIN DataOutBAFFEmployeeCoverage AS DOEC 	ON 	PDCC.mapJobsID 		= 	DOEC.mapJobsID
														AND	PDCC.PersonsID 		= 	DOEC.PersonsID
														AND PDCC.ProductsID 	= 	CAST(DOEC.ProductsID as varchar)
														AND	PDCC.OptionsID 		= 	CAST(DOEC.OptionsID as varchar)
WHERE	PDCC.mapJobsID = @intJobsID
AND		T.DependentsID IS NULL
AND		DOEC.CoverageEndDate IS NULL

	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		
/*************
Dependents
*************/
SET @varLogMsg = 'Update CoverageCobraFlag - Dependents' 

UPDATE	DODC
SET		[CoverageCobraFlag] = 
			CASE 
				WHEN PDCC.SendStatusFlag = 0 THEN 1
				WHEN PDCC.SendStatusFlag = 1 THEN 2
			END
FROM	PersonDependentCobraCoverage45 AS PDCC
		INNER JOIN #tmpPDCC T 							ON 	PDCC.TableRecordID 	= 	T.TableRecordID
		INNER JOIN Dependents50 D 						ON 	PDCC.mapJobsID 		= 	D.mapJobsID
														AND PDCC.DependentsID 	= 	D.DependentsID
														AND T.DependentsID 		= 	D.DependentsID
		INNER JOIN DataOutBAFFDependentCoverage AS DODC ON 	PDCC.mapJobsID 		= 	DODC.mapJobsID
														AND	PDCC.PersonsID 		= 	DODC.PersonsID
														AND PDCC.ProductsID 	= 	CAST(DODC.ProductsID as varchar)
														AND	PDCC.OptionsID 		= 	CAST(DODC.OptionsID as varchar)
														AND D.MapperID 			= 	DODC.DependentsMapperID
WHERE	PDCC.mapJobsID = @intJobsID
AND		T.DependentsID IS NOT NULL
AND		DODC.CoverageEndDate IS NULL

	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		
/*************
Dependents with no Coverage in PDCC Table
*************/
SET @varLogMsg = 'Update CoverageCobraFlag - No Coverage' 

UPDATE	DODC
SET		[CoverageCobraFlag] = 
			CASE 
				WHEN PDCC.SendStatusFlag = 0 THEN 1
				WHEN PDCC.SendStatusFlag = 1 THEN 2
			END
FROM	PersonDependentCobraCoverage45 AS PDCC
		INNER JOIN #tmpPDCC T 							ON 	PDCC.TableRecordID 	= 	T.TableRecordID
		INNER JOIN Dependents50 D 						ON 	PDCC.mapJobsID 		= 	D.mapJobsID
														AND PDCC.PersonsID 		= 	D.PersonsID
														AND T.PersonsID 		= 	D.PersonsID
		INNER JOIN DataOutBAFFDependentCoverage AS DODC ON 	PDCC.mapJobsID 		= 	DODC.mapJobsID
														AND	PDCC.PersonsID 		= 	DODC.PersonsID
														AND PDCC.ProductsID 	= 	CAST(DODC.ProductsID as varchar)
														AND	PDCC.OptionsID 		= 	CAST(DODC.OptionsID as varchar)
														AND D.MapperID 			= 	DODC.DependentsMapperID
		INNER JOIN cameeEvents AS CEvnt 				ON 	CEvnt.EventName 	= 	DODC.EventName
WHERE	PDCC.mapJobsID = @intJobsID
AND		T.DependentsID IS NULL
AND		DODC.CoverageCobraFlag = '0'
AND		CEvnt.eeEventsID = PDCC.eeEventsID
AND		DATEDIFF(d,CAST(DODC.EventDate as datetime), PDCC.EventDate) = 0
AND		DODC.CoverageEndDate IS NULL

	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		
	
	
DROP TABLE #tmpPDCC


/************************************************************
		Insert new DataOutBAFFOrgField Data 
************************************************************/
SET @varLogMsg = 'Insert new DataOutBAFFOrgField Data - sp_DATAOUT_BAFF_Standard_OrgFields ' 

exec sp_DATAOUT_BAFF_Standard_OrgFields	@intEmployersID, @intJobsID, @intFileLoadLogID, 1,9

	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		
	
	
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
			WHEN 1 THEN 'Error There was a Problem performing the DataOut BAFF 5.5 Extract'
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
