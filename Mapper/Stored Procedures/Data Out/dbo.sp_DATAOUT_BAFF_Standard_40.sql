create procedure stage.sp_DATAOUT_BAFF_Standard_40
										(	
										@intEmployersID 	as int, 
										@intJobsID 			as int,
										@intFileLoadLogID	as int
										)

AS

/******************************************************************
Purpose :   This will Populate The Standard BAFF Tables

Inputs  :   	EmployersID	@mapEmployersId 
		JobID		@mapJobsId 
		
Returns :   	None

Authors :	Christopher Richards	Created

			Thuy Bui			10/28/2003	Modified
											Added logic for DependentCoverageProductOption table\
											
			Richard Collins		08/04/2005	Modified
											Added check to only update mismatched OptionsID between EC and DC for 
											Current Year pulls per TD #4550
											
			Thuy Bui			08/31/2005	Removed logic for DependentCoverageProductOption table for now
											NEED TO IMPLEMENT FIX!!!!! after meeting w/ EDI team
											
			Thuy Bui			09/01/2005	Per a conversation w/ Yogesh, we also need to look at DataChangeDate in the
											logic for DependentCoverageProductOption
											
			Richard W Collins	11/29/2005	Per TD #576
											Added further condition on DCPO logic which overrides Dependent OptionsID for CY file
											DCPO.DataChangeDate must be > DC.CoverageEndDate
*******************************************************************/

DECLARE	@intError		int
DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)

DECLARE	@varBATaxID			varchar(255)
DECLARE	@varBAFFDateTime	varchar(255)
DECLARE	@varBAFFVersion		varchar(255)

DECLARE @intNextYearMode	int

SELECT	@intNextYearMode = MJP.[NextYearMode]
FROM	mapJobsPrefs MJP
WHERE	MJP.[mapJobsID] = @intJobsID


/*
	DECLARE @intEmployersID 	int
	DECLARE @intJobsID			int
	DECLARE	@intFileLoadLogID	int
	SET @intEmployersID 		= 59
	SET @intJobsID 				= 218
	SET	@intFileLoadLogID		= -1
*/

SET NOCOUNT ON

--Delete the BAFF Tables
exec sp_Delete_BAFF_DATAOUT_Tables @intJobsID

--Get the BenefitAmerica Tax ID
exec 	sp_get_mapDefault 			'BenefitAmericaTaxID', 	@varBATaxID OUTPUT
exec 	sp_get_mapDefault			'BAFF_40_Version', 		@varBAFFVersion OUTPUT

exec 	sp_get_BAFF_Header_DateTime @varBAFFDateTime OUTPUT


/************************************************************
-- Insert new HEADER Data for DataOutBAFFHeader
************************************************************/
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
		FROM	camEmployers E
		WHERE	EmployerKey = CAST(@intEmployersID as varchar)
	)
		


/************************************************************
-- Insert new PERSON Data for DataOutPLICH01HREmployees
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
		[OrgField1],
		[OrgField2],
		[OrgField3],
		[OrgField4],
		[OrgField5],
		[OrgField6],
		[OrgField7],
		[OrgField8],
		[OrgField9],
		[Salary1Value],
		[Salary2Value],
		[Salary3Value],
		[OrgDate1],
		[OrgDate2],
		[OrgDate3],
		[OrgDate4],
		[OrgDate5],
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
		[InfoField1],
		[InfoField2],
		[InfoField3],
		[InfoField4],
		[InfoField5],
		[InfoField6],
		[InfoField7],
		[InfoField8],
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
				P.[City],											--[City],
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
				CAST(P.[OrgField1ID] AS VARCHAR),					--[OrgField1],
				CAST(P.[OrgField2ID] AS VARCHAR),					--[OrgField2],
				CAST(P.[OrgField3ID] AS VARCHAR),					--[OrgField3],
				CAST(P.[OrgField4ID] AS VARCHAR),					--[OrgField4],
				CAST(P.[OrgField5ID] AS VARCHAR),					--[OrgField5],
				CAST(P.[OrgField6ID] AS VARCHAR),					--[OrgField6],
				CAST(P.[OrgField7ID] AS VARCHAR),					--[OrgField7],
				CAST(P.[OrgField8ID] AS VARCHAR),					--[OrgField8],
				CAST(P.[OrgField9ID] AS VARCHAR),					--[OrgField9],
				CONVERT(VARCHAR, CAST(P.[Salary1Value] AS MONEY),0),--[Salary1Value],
				CONVERT(VARCHAR, CAST(P.[Salary2Value] AS MONEY),0),--[Salary2Value],
				CONVERT(VARCHAR, CAST(P.[Salary3Value] AS MONEY),0),--[Salary3Value],
				P.[OrgDate1],										--[OrgDate1],
				P.[OrgDate2],										--[OrgDate2],
				P.[OrgDate3],										--[OrgDate3],
				P.[OrgDate4],										--[OrgDate4],
				P.[OrgDate5],										--[OrgDate5],
				CAST(P.[COBRAFlag] AS VARCHAR),						--[COBRAFlag],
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
				P.[InfoField1],										--[InfoField1],
				P.[InfoField2],										--[InfoField2],
				P.[InfoField3],										--[InfoField3],
				P.[InfoField4],										--[InfoField4],
				P.[InfoField5],										--[InfoField5],
				P.[InfoField6],										--[InfoField6],
				P.[InfoField7],										--[InfoField7],
				P.[InfoField8],										--[InfoField8],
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
				NULL,												--[ErrorFlag],
				NULL												--[ActionFlag]
		FROM 	Persons40 P
				INNER JOIN camEmployers AS CE ON P.EmployersID = CE.EmployersID
				INNER JOIN camEmployersLocation AS CEL ON CEL.EmployersID = CE.EmployersID
												AND CEL.EmployersLocationID = P.EmployersLocationID
		WHERE 	P.mapEmployersID = @intEmployersID
		AND		P.mapJobsID = @intJobsID
		AND		CE.EmployerKey = CAST(P.mapEmployersID AS VARCHAR)
	)
		

/************************************************************
-- Insert new PERSONCOVERAGE Data for DataOutPNMH01HREmployeeCoverage
************************************************************/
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
				CAST(PC.[HasCOB] AS VARCHAR),											--[HasCOB],
				CAST(PC.[eeCoverageLevelsID] AS VARCHAR),								--[CoverageLevelsID],
				PC.[CoverageBeginDate],													--[CoverageBeginDate],
				PC.[CoverageChangeDate],												--[CoverageChangeDate],
				PC.[CoverageEndDate],													--[CoverageEndDate],
				PC.[COBRABegin],														--[COBRABeginDate],
				PC.[COBRAEnd],															--[COBRAEndDate],
				PC.[COBRAPaidThru],														--[COBRAPaidThruDate],
				PC.[EventDate],															--[EventDate],
				PC.[PCPName1],															--[PCPName1],
				PC.[PCPName2],															--[PCPName2],
				CONVERT(VARCHAR, CAST(ISNULL(PC.[PayPeriodCost],0.0) AS MONEY),0),		--[PayPeriodCost],
				CONVERT(VARCHAR, CAST(ISNULL(PC.[GoalAmount],0.0) AS MONEY),0),			--[GoalAmount],
				CONVERT(VARCHAR, CAST(ISNULL(PC.[MonthlyCost],0.0) AS MONEY),0),		--[MonthlyCost],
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
				NULL,																	--[ErrorFlag],
				NULL																	--[ActionFlag] 
		FROM	PersonCoverage40 AS PC																		
				INNER JOIN Persons40 AS P ON P.mapEmployersID = PC.mapEmployersID							
							AND P.mapJobsID = PC.mapJobsID												
							AND P.PersonsID = PC.PersonsID												
				INNER JOIN camEmployers AS CE ON CE.EmployersID = P.EmployersID
				INNER JOIN camEmployersLocation AS CEL ON CEL.EmployersID = CE.EmployersID				
							AND CEL.EmployersLocationID = P.EmployersLocationID							
				INNER JOIN cameeElectionType AS CET ON CET.eeElectionTypeID = PC.eeElectionTypeID		
				INNER JOIN cameeEvents AS CEvnt ON CEvnt.eeEventsID = PC.eeEventID						
		WHERE 	PC.mapEmployersID = @intEmployersID															
		AND		PC.mapJobsID = @intJobsID
		AND		CE.EmployerKey = CAST(P.mapEmployersID AS VARCHAR)
	)
		


/************************************************************
-- Insert new PERSONCOVERAGE Data for DataOutBAFF11EmployeePendingCoverage(
************************************************************/
INSERT INTO DataOutBAFFEmployeePendingCoverage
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
				CAST(PC.[HasCOB] AS VARCHAR),											--[HasCOB],
				CAST(PC.[eeCoverageLevelsID] AS VARCHAR),								--[CoverageLevelsID],
				PC.[CoverageBeginDate],													--[CoverageBeginDate],
				PC.[CoverageChangeDate],												--[CoverageChangeDate],
				PC.[CoverageEndDate],													--[CoverageEndDate],
				PC.[COBRABegin],														--[COBRABeginDate],
				PC.[COBRAEnd],															--[COBRAEndDate],
				PC.[COBRAPaidThru],														--[COBRAPaidThruDate],
				PC.[EventDate],															--[EventDate],
				PC.[PCPName1],															--[PCPName1],
				PC.[PCPName2],															--[PCPName2],
				CONVERT(VARCHAR, CAST(ISNULL(PC.[PayPeriodCost],0.0) AS MONEY),0),		--[PayPeriodCost],
				CONVERT(VARCHAR, CAST(ISNULL(PC.[GoalAmount],0.0) AS MONEY),0),			--[GoalAmount],
				CONVERT(VARCHAR, CAST(ISNULL(PC.[MonthlyCost],0.0) AS MONEY),0),		--[MonthlyCost],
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
				NULL,																	--[ErrorFlag],
				NULL																	--[ActionFlag] 
		FROM	PendingPersCoverage40 AS PC
				INNER JOIN Persons40 AS P ON P.mapEmployersID = PC.mapEmployersID
							AND P.mapJobsID = PC.mapJobsID
							AND P.PersonsID = PC.PersonsID
				INNER JOIN camEmployers AS CE ON CE.EmployersID = P.EmployersID
				INNER JOIN camEmployersLocation AS CEL ON CEL.EmployersID = CE.EmployersID
							AND CEL.EmployersLocationID = P.EmployersLocationID
				INNER JOIN cameeElectionType AS CET ON CET.eeElectionTypeID = PC.eeElectionTypeID
				INNER JOIN cameeEvents AS CEvnt ON CEvnt.eeEventsID = PC.eeEventID
		WHERE 	PC.mapEmployersID = @intEmployersID
		AND		PC.mapJobsID = @intJobsID
		AND		CE.EmployerKey = CAST(P.mapEmployersID AS VARCHAR)
	)
	

/************************************************************
-- Insert new DEPENDENTS Data for DataOutPLICH01HRDependents
************************************************************/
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
				CAST(D.[COBRAFlag] AS VARCHAR),				--[COBRAFlag],						
				D.[County],									--[County],						   
				D.[Country], --'US',						--[Country],						   
				D.[MedicareABeginDate],						--[MedicareABeginDate],			   
				D.[MedicareAEndDate],						--[MedicareAEndDate],				   
				D.[MedicareBBeginDate],						--[MedicareBBeginDate],			   
				D.[MedicareBEndDate],						--[MedicareBEndDate],				   
				D.[MedicareNumber],							--[MedicareNumber],				   
				D.[MedicareReason],							--[MedicareReason],						
				D.[SchoolName],								--[SchoolName],							
				D.[DataChangeDate],							--[DataChangeDate],				   
				NULL,										--[ErrorFlag],					   
				NULL		 								--[ActionFlag] 					   
		FROM	Dependents40 AS D
				INNER JOIN Persons40 AS P ON P.mapEmployersID = D.mapEmployersID
							AND P.mapJobsID = D.mapJobsID
							AND P.PersonsID = D.PersonsID
				INNER JOIN camEmployers AS CE ON CE.EmployersID = P.EmployersID
				INNER JOIN camEmployersLocation AS CEL ON CEL.EmployersID = CE.EmployersID
							AND CEL.EmployersLocationID = P.EmployersLocationID
		WHERE 	D.mapEmployersID = @intEmployersID
		AND		D.mapJobsID = @intJobsID
		AND		CE.EmployerKey = CAST(P.mapEmployersID AS VARCHAR)
	)


/************************************************************
-- Insert new DEPENDENTCOVERAGE Data for DataOutPNMH01HRDependentCoverage
************************************************************/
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
				PC.[ProductsID],				--[ProductsID],
				PC.[OptionsID],					--[OptionsID],
				DC.[DependentsID],				--[DependentsID],
				CAST(DC.[HasCOB] AS VARCHAR),	--[HasCOB],
				DC.[CoverageBeginDate],			--[CoverageBeginDate],
				DC.[CoverageChangeDate],		--[CoverageChangeDate],
				DC.[CoverageEndDate],			--[CoverageEndDate],
				DC.[COBRABegin],				--[COBRABeginDate],
				DC.[COBRAEnd],					--[COBRAEndDate],
				DC.[COBRAPaidThru],				--[COBRAPaidThruDate],
				DC.[PCPName1],					--[PCPName1],
				DC.[PCPName2],					--[PCPName2],
				DC.[EmployerKey],				--[EmployerKey],
				CET.[ElectionName],				--[ElectionTypeName],
				CEvnt.[EventName],				--[EventName],
				DC.[EventDate],					--[EventDate],
				0,	--We will update this later	--[CoverageCOBRAFlag],
				DC.[OverageCoverageFlag],		--[OverageFlag],
				DC.[DataChangeDate],			--[DataChangeDate],
				NULL,							--[ErrorFlag],
				NULL							--[ActionFlag] 
		FROM	DependentCoverage40 AS DC
				INNER JOIN PersonCoverage40 AS PC ON PC.mapEmployersID = DC.mapEmployersID
							AND PC.mapJobsID = DC.mapJobsID
							AND PC.PersonsCoverageID = DC.PersonsCoverageID
				INNER JOIN Persons40 AS P ON P.mapEmployersID = PC.mapEmployersID
							AND P.mapJobsID = PC.mapJobsID
							AND P.PersonsID = PC.PersonsID
				INNER JOIN Dependents40 AS D ON D.DependentsID = DC.DependentsID
											AND D.PersonsID = P.PersonsID
				INNER JOIN camEmployers AS CE ON CE.EmployersID = P.EmployersID
				INNER JOIN camEmployersLocation AS CEL ON CEL.EmployersID = CE.EmployersID
							AND CEL.EmployersLocationID = P.EmployersLocationID
				INNER JOIN cameeElectionType AS CET ON CET.eeElectionTypeID = DC.eeElectionTypeID
				INNER JOIN cameeEvents AS CEvnt ON CEvnt.eeEventsID = DC.eeEventID
		WHERE 	DC.mapEmployersID = @intEmployersID
		AND		DC.mapJobsID = @intJobsID
		AND		CE.EmployerKey = CAST(P.mapEmployersID AS VARCHAR)
	)

/************************************************************
		Update OptionsID for DC
************************************************************/
IF (@intNextYearMode = 0)
	BEGIN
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
	END


/************************************************************
-- Insert new BENEFICIARYCOVERAGEPERCENTS Data for DataOutPLICH01HRBeneficiaryCoveragePercents
************************************************************/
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
				NULL,									--[ErrorFlag],
				NULL									--[ActionFlag] 
		FROM	BeneficiaryCoveragePercents40 AS BCP
					INNER JOIN PersonCoverage40 AS PC ON PC.mapEmployersID = BCP.mapEmployersID
								AND PC.mapJobsID = BCP.mapJobsID
								AND PC.PersonsCoverageID = BCP.PersonsCoverageID
					INNER JOIN Persons40 AS P ON P.mapEmployersID = PC.mapEmployersID
								AND P.mapJobsID = PC.mapJobsID
								AND P.PersonsID = PC.PersonsID
					INNER JOIN Dependents40 AS D ON BCP.DependentsID = D.DependentsID
								AND P.PersonsID = D.PersonsID	
					INNER JOIN camEmployers AS CE ON CE.EmployersID = P.EmployersID
					INNER JOIN camEmployersLocation AS CEL ON CEL.EmployersID = CE.EmployersID
								AND CEL.EmployersLocationID = P.EmployersLocationID
		WHERE 	BCP.mapEmployersID = @intEmployersID
		AND		BCP.mapJobsID = @intJobsID
		AND		CE.EmployerKey = CAST(P.mapEmployersID AS VARCHAR)
	)


/************************************************************
-- Update the PersonCoverage Record with the COBRA information
************************************************************/
--Create a Temp Table to hold the PersonID and MaxTableRecordID
CREATE TABLE #tmpPDCC
	(
		[PersonsID] int,
		[DependentsID] int,
		[ProductsID] int,
		[OptionsID] int,
		[TableRecordID] int
	)

--Insert Unique records into the Database
INSERT INTO #tmpPDCC
SELECT	[PersonsID], 
		[DependentsID],
		[ProductsID],
		[OptionsID],
		MAX([TableRecordID])
FROM	PersonDependentCobraCoverage40
GROUP BY
		[PersonsID],
		[DependentsID],
		[ProductsID],
		[OptionsID]


/*************
Persons
*************/
UPDATE	DOEC
SET		[CoverageCobraFlag] = CASE 
								WHEN PDCC.SendStatusFlag = 0 THEN 1
								WHEN PDCC.SendStatusFlag = 1 THEN 2
								END
FROM	PersonDependentCobraCoverage40 AS PDCC
		INNER JOIN #tmpPDCC T ON PDCC.TableRecordID = T.TableRecordID
		INNER JOIN DataOutBAFFEmployeeCoverage AS DOEC ON PDCC.mapEmployersID = DOEC.mapEmployersID
											AND PDCC.mapJobsID = DOEC.mapJobsID
											AND	PDCC.PersonsID = DOEC.PersonsID
											AND PDCC.ProductsID = CAST(DOEC.ProductsID as varchar)
											AND	PDCC.OptionsID = CAST(DOEC.OptionsID as varchar)
WHERE	PDCC.mapEmployersID = @intEmployersID
AND		PDCC.mapJobsID = @intJobsID
AND		T.DependentsID IS NULL
AND		DOEC.CoverageEndDate IS NULL

/*************
Dependents
*************/
UPDATE	DODC
SET		[CoverageCobraFlag] = CASE 
								WHEN PDCC.SendStatusFlag = 0 THEN 1
								WHEN PDCC.SendStatusFlag = 1 THEN 2
								END
FROM	PersonDependentCobraCoverage40 AS PDCC
		INNER JOIN #tmpPDCC T ON PDCC.TableRecordID = T.TableRecordID
		INNER JOIN Dependents40 D ON PDCC.DependentsID = D.DependentsID
								AND T.DependentsID = D.DependentsID
		INNER JOIN DataOutBAFFDependentCoverage AS DODC ON PDCC.mapEmployersID = DODC.mapEmployersID
											AND DODC.mapJobsID = DODC.mapJobsID
											AND	PDCC.PersonsID = DODC.PersonsID
											AND PDCC.ProductsID = CAST(DODC.ProductsID as varchar)
											AND	PDCC.OptionsID = CAST(DODC.OptionsID as varchar)
											AND D.MapperID = DODC.DependentsMapperID
WHERE	PDCC.mapEmployersID = @intEmployersID
AND		PDCC.mapJobsID = @intJobsID
AND		T.DependentsID IS NOT NULL
AND		DODC.CoverageEndDate IS NULL

/*************
Dependents with no Coverage in PDCC Table
*************/
UPDATE	DODC
SET		[CoverageCobraFlag] = CASE 
								WHEN PDCC.SendStatusFlag = 0 THEN 1
								WHEN PDCC.SendStatusFlag = 1 THEN 2
								END
FROM	PersonDependentCobraCoverage40 AS PDCC
		INNER JOIN #tmpPDCC T ON PDCC.TableRecordID = T.TableRecordID
		INNER JOIN Dependents40 D ON PDCC.PersonsID = D.PersonsID
								AND T.PersonsID = D.PersonsID
		INNER JOIN DataOutBAFFDependentCoverage AS DODC ON PDCC.mapEmployersID = DODC.mapEmployersID
											AND DODC.mapJobsID = DODC.mapJobsID
											AND	PDCC.PersonsID = DODC.PersonsID
											AND PDCC.ProductsID = CAST(DODC.ProductsID as varchar)
											AND	PDCC.OptionsID = CAST(DODC.OptionsID as varchar)
											AND D.MapperID = DODC.DependentsMapperID
		INNER JOIN cameeEvents AS CEvnt ON CEvnt.EventName = DODC.EventName
WHERE	PDCC.mapEmployersID = @intEmployersID
AND		PDCC.mapJobsID = @intJobsID
AND		T.DependentsID IS NULL
AND		DODC.CoverageCobraFlag = '0'
AND		CEvnt.eeEventsID = PDCC.eeEventsID
AND		DATEDIFF(d,CAST(DODC.EventDate as datetime), PDCC.EventDate) = 0
AND		DODC.CoverageEndDate IS NULL

DROP TABLE #tmpPDCC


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
			WHEN 1 THEN 'Error There was a Problem performing the DataOut BAFF 4.0 Extract'
			END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
