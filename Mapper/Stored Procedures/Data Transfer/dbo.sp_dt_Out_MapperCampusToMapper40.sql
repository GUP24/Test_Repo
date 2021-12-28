CREATE PROCEDURE stage.sp_dt_Out_MapperCampusToMapper40
									(	
									@intEmployersID 					int,
			     					@intJobsID 							int,
			     					@intPersons 						int = 0,
			     					@intPersonCoverage 					int = 0,
			     					@intDependents 						int = 0,
			     					@intDependentCoverage 				int = 0,
			     					@intBeneficiaryCoveragePercents 	int = 0,
			     					@intPendingPersonCoverage 			int = 0,
			     					@intPersonDependentCobraCoverage	int = 0
			     					)


AS


/******************************************************************
Purpose :   This will move All the data from the PersonsCampus to Persons,
			PersonCoverageCampus to PersonCoverage, DependentCampus
			to Dependent, DependentCoverageCampus to DependentCoverage
			It will
			1.  Deletes the Table that is going to be loaded
			2.  Load the Info from the Campus Tables based on EmployersID
		
Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Christopher Richards		5/9/2002

History:	Hung Bui					04/02/2003
										5.0
										
			Richard W Collins			08/23/2005
			Added Error Handling and Replaced TRUNC. with DELETE FROM

Notes:		
				
*******************************************************************/

set nocount on

DECLARE	@intError			int
DECLARE	@varMessage			varchar(255)
DECLARE	@varSPName			varchar(50)


/*Delete the old records first */
DELETE FROM Persons40
DELETE FROM PersonCoverage40
DELETE FROM Dependents40
DELETE FROM DependentCoverage40
DELETE FROM BeneficiaryCoveragePercents40
DELETE FROM PendingPersCoverage40
DELETE FROM PersonDependentCobraCoverage40

IF @@ERROR != 0 
	BEGIN
		SET @intError = 1

		GOTO ERRORHANDLER
	END
	
IF @intPersons = 1
	BEGIN
	INSERT INTO Persons40
			(
			[mapEmployersID],
			[mapJobsID],
			[mapFileLoadLogID],
			[PersonsID],
			[CampusPersonsID],
			[EmployersID],
			[EmployersLocationID],
			[MapperID],
			[eeSalutationID],
			[FirstName],
			[MiddleName],
			[LastName],
			[eeGenderID],
			[SSN],
			[TaxID],
			[DateOfBirth],
			[eeMaritalStatusID],
			[Title],
			[Address],
			[Address2],
			[City],
			[State],
			[Zip],
			[County],
			[Country],
			[HomePhone],
			[WorkPhone],
			[CellularPhone],
			[Fax],
			[Email],
			[OverrideEligibilityFlag],
			[OverrideZip],
			[OverrideState],
			[HandiCapStatus],
			[eeClassID],
			[PreviouseeClassID],
			[eePersonStatusID],
			[PayCycleID],
			[HireDate],
			[LocationChangeDate],
			[AddressChangeDate],
			[AdjustedHireDate],
			[TerminationDate],
			[LastTerminationDate],
			[RetirementDate],
			[LeaveofAbsenceDate],
			[LeaveofAbsenceReturnDate],
			[LTDDate],
			[LTDReturnDate],
			[DeathDate],
			[ClassDate],
			[UserName],
			[LogonID],
			[EmployerKey],
			[LeaveOfAbsenceReason],
			[TerminationReason],
			[MedicareABeginDate],
			[MedicareAEndDate],
			[MedicareBBegindate],
			[MedicareBEndDate],
			[MedicareNumber],
			[MedicareReason],
			[HCEFlag],
			[SSNFlag],
			[OrgField1ID],
			[OrgField2ID],
			[OrgField3ID],
			[OrgField4ID],
			[OrgField5ID],
			[OrgField6ID],
			[OrgField7ID],
			[OrgField8ID],
			[OrgField9ID],
			[Salary1Value],
			[Salary2Value],
			[Salary3Value],
			[OrgDate1],
			[OrgDate2],
			[OrgDate3],
			[OrgDate4],
			[OrgDate5],
			[COBRAFlag],
			[IVRPin],
			[InfoField1],
			[InfoField2],
			[InfoField3],
			[InfoField4],
			[InfoField5],
			[InfoField6],
			[InfoField7],
			[InfoField8],
			[DataChangeDate],
			[AuditLogonID],
			[ChangeFlag]
			)
	SELECT  
			P.[mapEmployersID],
			P.[mapJobsID],
			P.[mapFileLoadLogID],
			P.[PersonsID],
			P.[CampusPersonsID],
			P.[EmployersID],
			P.[EmployersLocationID],
			P.[MapperID],
			P.[eeSalutationID],
			P.[FirstName],
			P.[MiddleName],
			P.[LastName],
			P.[eeGenderID],
			P.[SSN],
			P.[TaxID],
			P.[DateOfBirth],
			P.[eeMaritalStatusID],
			P.[Title],
			P.[Address],
			P.[Address2],
			P.[City],
			P.[State],
			P.[Zip],
			P.[County],
			P.[Country],
			P.[HomePhone],
			P.[WorkPhone],
			P.[CellularPhone],
			P.[Fax],
			P.[Email],
			P.[OverrideEligibilityFlag],
			P.[OverrideZip],
			P.[OverrideState],
			P.[HandiCapStatus],
			P.[eeClassID],
			P.[PreviouseeClassID],
			P.[eePersonStatusID],
			P.[PayCycleID],
			P.[HireDate],
			P.[LocationChangeDate],
			P.[AddressChangeDate],
			P.[AdjustedHireDate],
			P.[TerminationDate],
			P.[LastTerminationDate],
			P.[RetirementDate],
			P.[LeaveofAbsenceDate],
			P.[LeaveofAbsenceReturnDate],
			P.[LTDDate],
			P.[LTDReturnDate],
			P.[DeathDate],
			P.[ClassDate],
			P.[UserName],
			P.[LogonID],
			P.[EmployerKey],
			P.[LeaveOfAbsenceReason],
			P.[TerminationReason],
			P.[MedicareABeginDate],
			P.[MedicareAEndDate],
			P.[MedicareBBegindate],
			P.[MedicareBEndDate],
			P.[MedicareNumber],
			P.[MedicareReason],
			P.[HCEFlag],
			P.[SSNFlag],
			POV.[OrgField1ID],
			POV.[OrgField2ID],
			POV.[OrgField3ID],
			POV.[OrgField4ID],
			POV.[OrgField5ID],
			POV.[OrgField6ID],
			POV.[OrgField7ID],
			POV.[OrgField8ID],
			POV.[OrgField9ID],
			PSV.[Salary1Value],
			PSV.[Salary2Value],
			PSV.[Salary3Value],
			POD.[OrgDate1],
			POD.[OrgDate2],
			POD.[OrgDate3],
			POD.[OrgDate4],
			POD.[OrgDate5],
			0,					--[COBRAFlag],
			P.[IVRPin],
			PIV.[InfoField1],
			PIV.[InfoField2],
			PIV.[InfoField3],
			PIV.[InfoField4],
			PIV.[InfoField5],
			PIV.[InfoField6],
			PIV.[InfoField7],
			PIV.[InfoField8],
			P.[DataChangeDate],
			P.[AuditLogonID],
			P.[ChangeFlag]
	FROM 	PersonsCampus P
			LEFT JOIN PersonOrgValueCampus POV ON P.PersonsID = POV.PersonsID
			LEFT JOIN PersonSalaryValueCampus PSV ON P.PersonsID = PSV.PersonsID
			LEFT JOIN PersonOrgDateValueCampus POD ON P.PersonsID = POD.PersonsID
			LEFT JOIN PersonInfoValueCampus PIV ON P.PersonsID = PIV.PersonsID
	WHERE 	P.mapEmployersid = @intEmployersid
	
	--Get the DataChangeDate From OrgFieldValues
	UPDATE	P
	SET		DataChangeDate = POV.DataChangeDate
	FROM	Persons P
			INNER JOIN PersonOrgValueCampus POV ON P.PersonsID = POV.PersonsID
	WHERE	POV.mapEmployersID = @intEmployersID
	AND		POV.DataChangeDate > P.DataChangeDate
	
	--Get the DataChangeDate From SalaryValues
	UPDATE	P
	SET		DataChangeDate = PSV.DataChangeDate
	FROM	Persons P
			INNER JOIN PersonSalaryValueCampus PSV ON P.PersonsID = PSV.PersonsID
	WHERE	PSV.mapEmployersID = @intEmployersID
	AND		PSV.DataChangeDate > P.DataChangeDate
	
	--Get the DataChangeDate From OrgDateValues
	UPDATE	P
	SET		DataChangeDate = POD.DataChangeDate
	FROM	Persons P
			INNER JOIN PersonOrgDateValueCampus POD ON P.PersonsID = POD.PersonsID
	WHERE	POD.mapEmployersID = @intEmployersID
	AND		POD.DataChangeDate > P.DataChangeDate
	
	
	--Get the DataChangeDate From InfoValues
	UPDATE	P
	SET		DataChangeDate = PIV.DataChangeDate
	FROM	Persons P
			INNER JOIN PersonInfoValueCampus PIV ON P.PersonsID = PIV.PersonsID
	WHERE	PIV.mapEmployersID = @intEmployersID
	AND		PIV.DataChangeDate > P.DataChangeDate

	END

IF @intPersonCoverage = 1
	BEGIN
	INSERT INTO PersonCoverage40
			(
			[mapEmployersID],
			[mapJobsID],
			[mapFileLoadLogID],
			[PersonsCoverageID],
			[CampusPersonsCoverageID],
			[PersonsID],
			[CampusPersonsID],
			[ProductsID],
			[OptionsID],
			[EmployersID],
			[HasCOB],
			[eeCoverageLevelsID],
			[CoverageBeginDate],
			[CoverageChangeDate],
			[CoverageEndDate],
			[ProductStartDate],
			[CarrierStartDate],
			[CarrierTerminationDate],
			[ProdOptCovTerminationDate],
			[CoverageCostChangeDate],
			[COBRABegin],
			[COBRAEnd],
			[COBRAPaidThru],
			[eeElectionTypeID],
			[eeEventID],
			[EventDate],
			[PCPName1],
			[PCPName2],
			[PayPeriodCost],
			[GoalAmount],
			[MonthlyCost],
			[MonthlyPremium],
			[Volume],
			[EmployerKey],
			[Rate],
			[DataChangeDate],
			[AuditLogonID],
			[ChangeFlag]
			)
	SELECT 
			[mapEmployersID],
			[mapJobsID],
			[mapFileLoadLogID],
			[PersonsCoverageID],
			[CampusPersonsCoverageID],
			[PersonsID],
			[CampusPersonsID],
			[ProductsID],
			[OptionsID],
			[EmployersID],
			0,							--[HasCOB],
			[eeCoverageLevelsID],
			[CoverageBeginDate],
			[CoverageChangeDate],
			[CoverageEndDate],
			[ProductStartDate],
			[CarrierStartDate],
			[CarrierTerminationDate],
			[ProdOptCovTerminationDate],
			[CoverageCostChangeDate],
			NULL,						--[COBRABegin],
			NULL,						--[COBRAEnd],
			NULL,						--[COBRAPaidThru],
			[eeElectionTypeID],
			[eeEventID],
			[EventDate],
			[PCPName1],
			[PCPName2],
			[PayPeriodCost] = CASE TaxFlag
									WHEN 0 THEN PayPeriodCostPost
									WHEN 1 THEN PayPeriodCostPre
									WHEN 2 THEN PayPeriodCostPost
									WHEN 3 THEN	PayPeriodCostPost + PayPeriodCostPre
									END,
			[GoalAmount],
			[MonthlyCost]  = CASE TaxFlag
									WHEN 0 THEN MonthlyCostPost
									WHEN 1 THEN MonthlyCostPre
									WHEN 2 THEN MonthlyCostPost
									WHEN 3 THEN	MonthlyCostPost + MonthlyCostPre
									END,
			[MonthlyPremium],
			[Volume],
			[EmployerKey],
			[Rate],
			[DataChangeDate],
			[AuditLogonID],
			[ChangeFlag]
	FROM 	PersonCoverageCampus
	WHERE 	mapEmployersid = @intEmployersid
	END
	
IF @intDependents = 1
	BEGIN
	INSERT INTO Dependents40
			(
			[mapEmployersID],
			[mapJobsID],
			[mapFileLoadLogID],
			[DependentsID],
			[CampusDependentsID],
			[PersonsID],
			[CampusPersonsID],
			[MapperID],
			[DependentOrder],
			[IsBeneficiary],
			[FirstName],
			[MiddleName],
			[LastName],
			[eeGenderID],
			[SSN],
			[TaxID],
			[DateOfBirth],
			[eeMaritalStatusID],
			[Title],
			[Email],
			[SameAddressAsPerson],
			[Address],
			[Address2],
			[City],
			[State],
			[Zip],
			[County],
			[Country],
			[HomePhone],
			[WorkPhone],
			[SchoolName],
			[MedicareABeginDate],
			[MedicareAEndDate],
			[MedicareBBeginDate],
			[MedicareBEndDate],
			[MedicareNumber],
			[MedicareReason],
			[eeDependentRelationID],
			[eeDependentStatusID],
			[EmployerKey],
			[COBRAFlag],
			[DataChangeDate],
			[AuditLogonID],
			[ChangeFlag]
			)
	SELECT 
			D.[mapEmployersID],
			D.[mapJobsID],
			D.[mapFileLoadLogID],
			D.[DependentsID],
			D.[CampusDependentsID],
			D.[PersonsID],
			D.[CampusPersonsID],
			D.[MapperID],
			D.[DependentOrder],
			D.[IsBeneficiary],
			D.[FirstName],
			D.[MiddleName],
			D.[LastName],
			D.[eeGenderID],
			D.[SSN],
			D.[TaxID],
			D.[DateOfBirth],
			D.[eeMaritalStatusID],
			D.[Title],
			D.[Email],
			D.[SameAddressAsPerson],
			D.[Address],
			D.[Address2],
			D.[City],
			D.[State],
			D.[Zip],
			D.[County],
			D.[Country],
			D.[HomePhone],
			D.[WorkPhone],
			DA.[SchoolName],
			D.[MedicareABeginDate],
			D.[MedicareAEndDate],
			D.[MedicareBBeginDate],
			D.[MedicareBEndDate],
			D.[MedicareNumber],
			D.[MedicareReason],
			D.[eeDependentRelationID],
			D.[eeDependentStatusID],
			D.[EmployerKey],
			0,						--[COBRAFlag],
			D.[DataChangeDate],
			D.[AuditLogonID],
			D.[ChangeFlag]
	FROM 	DependentsCampus AS D
			LEFT JOIN DependentsAdditionalInfoCampus AS DA
				ON DA.[DependentsID] = D.[DependentsID]
	WHERE 	D.[mapEmployersid] = @intEmployersid
	END
	
IF @intDependentCoverage = 1
	BEGIN
	INSERT INTO DependentCoverage40
			(
			[mapEmployersID],
			[mapJobsID],
			[mapFileLoadLogID],
			[DependentCoveragesID],
			[CampusDependentCoveragesID],
			[DependentsID],
			[CampusDependentsID],
			[PersonsCoverageID],
			[CampusPersonsCoverageID],
			[HasCOB],
			[CoverageBeginDate],
			[CoverageChangeDate],
			[CoverageEndDate],
			[COBRABegin],
			[COBRAEnd],
			[COBRAPaidThru],
			[eeElectionTypeID],
			[eeEventID],
			[EventDate],
			[PCPName1],
			[PCPName2],
			[OverageCoverageFlag],
			[EmployerKey],			[DataChangeDate],
			[AuditLogonID],
			[ChangeFlag]
			)
	SELECT 
			[mapEmployersID],
			[mapJobsID],
			[mapFileLoadLogID],
			[DependentCoveragesID],
			[CampusDependentCoveragesID],
			[DependentsID],
			[CampusDependentsID],
			[PersonsCoverageID],
			[CampusPersonsCoverageID],
			0,							--[HasCOB],
			[CoverageBeginDate],
			[CoverageChangeDate],
			[CoverageEndDate],
			NULL,						--[COBRABegin],
			NULL,						--[COBRAEnd],
			NULL,						--[COBRAPaidThru],
			[eeElectionTypeID],
			[eeEventID],
			[EventDate],
			[PCPName1],
			[PCPName2],
			[OverageCoverageFlag],
			[EmployerKey],
			[DataChangeDate],
			[AuditLogonID],
			[ChangeFlag]
	FROM 	DependentCoverageCampus
	WHERE 	mapEmployersid = @intEmployersid
	END
	

IF @intBeneficiaryCoveragePercents = 1
	BEGIN
	INSERT INTO BeneficiaryCoveragePercents40
			(
			[mapEmployersID],
			[mapJobsID],
			[mapFileLoadLogID],
			[DependentsID],
			[CampusDependentsID],
			[PersonsCoverageID],
			[CampusPersonsCoverageID],
			[IsPrimary],
			[Percentage],
			[EmployerKey],
			[DataChangeDate],
			[AuditLogonID],
			[ChangeFlag]
			)
	SELECT 
			BP.[mapEmployersID],
			BP.[mapJobsID],
			BP.[mapFileLoadLogID],
			BP.[DependentsID],
			BP.[CampusDependentsID],
			PC.[PersonsCoverageID],
			NULL,					--[CampusPersonsCoverageID],
			BP.[IsPrimary],
			BP.[Percentage],
			BP.[EmployerKey],
			BP.[DataChangeDate],
			BP.[AuditLogonID],
			BP.[ChangeFlag]
	FROM 	BeneficiaryCoveragePercentsCampus BP
			INNER JOIN PersonCoverageCampus PC ON BP.PersonsID = PC.PersonsID
											AND BP.ProductsID = PC.ProductsID
	WHERE 	BP.mapEmployersid = @intEmployersid
	END


IF @intPendingPersonCoverage = 1
	BEGIN
	INSERT INTO PendingPersCoverage40
			(
			[mapEmployersID],
			[mapJobsID],
			[mapFileLoadLogID],
			[PendingPersRecordID],
			[PersonsCoverageID],
			[CampusPersonsCoverageID],
			[PersonsID],
			[CampusPersonsID],
			[ProductsID],
			[OptionsID],
			[EmployersID],
			[HasCOB],
			[eeCoverageLevelsID],
			[CoverageBeginDate],
			[CoverageChangeDate],
			[CoverageEndDate],
			[ProductStartDate],
			[CarrierStartDate],
			[CarrierTerminationDate],
			[ProdOptCovTerminationDate],
			[CoverageCostChangeDate],
			[COBRABegin],
			[COBRAEnd],
			[COBRAPaidThru],
			[eeElectionTypeID],
			[eeEventID],
			[EventDate],
			[PCPName1],
			[PCPName2],
			[PayPeriodCost],
			[GoalAmount],
			[MonthlyCost],
			[MonthlyPremium],
			[Volume],
			[EmployerKey],
			[eeApprovalFlagID],
			[ApprovedBy],
			[ApprovalDate],
			[RejectionReason],
			[ProofDocument],
			[ProofSubmissionDate],
			[ProofRequiredDate],
			[Rate],
			[ProcessFlag],
			[AppPersonRecordID],
			[DataChangeDate],
			[AuditLogonID],
			[ChangeFlag]
			)
	SELECT 
			[mapEmployersID],
			[mapJobsID],
			[mapFileLoadLogID],
			[PendingPersRecordID],
			[PersonsCoverageID],
			[CampusPersonsCoverageID],
			[PersonsID],
			[CampusPersonsID],
			[ProductsID],
			[OptionsID],
			[EmployersID],
			0,						--[HasCOB],
			[eeCoverageLevelsID],
			[CoverageBeginDate],
			[CoverageChangeDate],
			[CoverageEndDate],
			[ProductStartDate],
			[CarrierStartDate],
			[CarrierTerminationDate],
			[ProdOptCovTerminationDate],
			[CoverageCostChangeDate],
			NULL,					--[COBRABegin],
			NULL,					--[COBRAEnd],
			NULL,					--[COBRAPaidThru],
			[eeElectionTypeID],
			[eeEventID],
			[EventDate],
			[PCPName1],
			[PCPName2],
			[PayPeriodCost] = CASE TaxFlag
									WHEN 0 THEN PayPeriodCostPost
									WHEN 1 THEN PayPeriodCostPre
									WHEN 2 THEN PayPeriodCostPost
									WHEN 3 THEN	PayPeriodCostPost + PayPeriodCostPre
									END,
			[GoalAmount],
			[MonthlyCost]  = CASE TaxFlag
									WHEN 0 THEN MonthlyCostPost
									WHEN 1 THEN MonthlyCostPre
									WHEN 2 THEN MonthlyCostPost
									WHEN 3 THEN	MonthlyCostPost + MonthlyCostPre
									END,
			[MonthlyPremium],
			[Volume],
			[EmployerKey],
			[eeApprovalFlagID],
			[ApprovedBy],
			[ApprovalDate],
			[RejectionReason],
			[ProofDocument],
			[ProofSubmissionDate],
			[ProofRequiredDate],
			[Rate],
			[ProcessFlag],
			[AppPersonRecordID],
			[DataChangeDate],
			[AuditLogonID],
			[ChangeFlag]
	FROM 	PendingPersCoverageCampus
	WHERE 	mapEmployersid = @intEmployersid
	END


IF @intPersonDependentCobraCoverage = 1
	BEGIN
	INSERT INTO PersonDependentCobraCoverage40
			(
			[mapEmployersID],
			[mapJobsID],
			[mapFileLoadLogID],
			[TableRecordID],
			[PersonsID],
			[CampusPersonsID],
			[DependentsID],
			[CampusDependentsID],
			[EmployersID],
			[ProductsID],
			[OptionsID],
			[eeCoverageLevelsID],
			[CoverageEnddate],
			[eeEventsID],
			[Eventdate],
			[SendStatusFlag],
			[RecordStatusFlag],
			[SendToCobraDate],
			[DataChangeDate],
			[AuditLogonID] 
			)
	SELECT 
			[mapEmployersID],
			[mapJobsID],
			[mapFileLoadLogID],
			[TableRecordID],
			[PersonsID],
			[CampusPersonsID],
			[DependentsID],
			[CampusDependentsID],
			[EmployersID],
			[ProductsID],
			[OptionsID],
			[eeCoverageLevelsID],
			[CoverageEnddate],
			[eeEventsID],
			[Eventdate],
			[SendStatusFlag],
			[RecordStatusFlag],
			[SendToCobraDate],
			[DataChangeDate],
			[AuditLogonID] 
	FROM 	PersonDependentCobraCoverageCampus
	WHERE 	mapEmployersid = @intEmployersid
	END



IF @@ERROR != 0 
	BEGIN
		SET @intError = 2

		GOTO ERRORHANDLER
	END


RETURN


ERRORHANDLER:
	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 THEN 'Error There was a Problem Deleting records'
			WHEN 2 THEN 'Error There was a Problem Inserting Records'
			END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
