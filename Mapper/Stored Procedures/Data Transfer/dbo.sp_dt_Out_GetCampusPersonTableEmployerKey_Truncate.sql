SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.sp_dt_Out_GetCampusPersonTableEmployerKey_Truncate    Script Date: 4/5/2002 10:25:37 AM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_dt_Out_GetCampusPersonTableEmployerKey_Truncate]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_dt_Out_GetCampusPersonTableEmployerKey_Truncate]
GO

CREATE procedure [dbo].[sp_dt_Out_GetCampusPersonTableEmployerKey_Truncate](
								@intEmployersId 	int,
			     				@intJobsId 			int,
			     				@intFileLoadLogID 	int,
								@intPrintSQLOnly int = 0)
			     

/******************************************************************
Purpose :   This will move the information from Campus to this database
			It will
			1.  Deletes the Table that is going to be loaded
			2.  Load the Info from the Campus based on EmployersID

Inputs  :   EmployersId		@mapEmployersId 
			JobID			@mapJobsId 
			The Current LoadLogID	@mapFileLoadLogID 
			Include Test Locations	@intIncludeTestLocations
						0 = No Test Locations
						1 = Include Test Locations and normal Locations
						2 = Only Include Test Locations
		
Returns :   None

Authors :	Christopher Richards	Created
			Christopher Richards 	4.5 Compatible 		7/18/2002
			Hung Bui				5.0 Compatible 		03/25/2003
			
			Richard W Collins		Modified			08/23/2005
			Replaced TRUNC. with DELETE FROM and added Debug Print Parameter
*******************************************************************/

AS

set nocount on

DECLARE @intErrNo 		int
DECLARE @varSql		 	varchar(8000)	/* Store SQL string to execute */
DECLARE	@varLSPrefix	varchar(255)
DECLARE @intTestMode			int
DECLARE @intNextYearMode		int
DECLARE @intTrackChanges		int


/* Get the Job Prefs */
exec sp_get_Job_Prefs	@intEmployersID, 
						@intJobsID,
						@intTestMode 		OUTPUT,
						@intNextYearMode	OUTPUT,
						@intTrackChanges	OUTPUT


/* Get the Linked Server Information from mapJobs and mapServerAddresses*/
exec sp_Util_AddLinkedServer_WithReturn @intEmployersID,
										@intJobsID,
										@varLSPrefix OUTPUT
										
										

/*Delete the old records first */
DELETE FROM PersonsCampus 
DELETE FROM PersonCOBCoverageCampus
DELETE FROM PersonInfoValueCampus
DELETE FROM PersonOrgDateValueCampus
DELETE FROM PersonOrgValueCampus
DELETE FROM PersonSalaryIllustrationCampus
DELETE FROM PersonSalaryValueCampus
DELETE FROM PersonAdditionalInfoCampus


/*****************************************************************************
******************************************************************************
******************************************************************************
** Insert the Persons Records from the Campus into the Clone (This Database) *
******************************************************************************
******************************************************************************
*****************************************************************************/
SELECT @varSql = 'INSERT INTO dbo.PersonsCampus
				(
				[mapEmployersID],
				[mapJobsID],
				[mapFileLoadLogID],
				[PersonsID],
				[EmployersID],
				[EmployersLocationID],
				[MapperID],
				[eeSalutationID],
				[FirstName],
				[MiddleName],
				[LastName],
				[NameSuffix],
				[eeGenderID],
				[SSN],
				[TaxID],
				[DateOfBirth],
				[BirthState],
				[eeMaritalStatusID],
				[Title],
				[Department],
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
				[OccupationCode],
				[OverrideEligibilityFlag],
				[OverrideZip],
				[OverrideState],
				[HandiCapStatus],
				[eeClassID],
				[PreviouseeClassID],
				[eePersonStatusID],
				[PayCycleID],
				[HoursWorkedPerWeek],
				[PayCheckFreq],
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
				[IVRPin],
				[DataChangeDate],
				[AuditLogonID] 
				)
	SELECT ' + 
				CONVERT(varchar, @intEmployersID) + ',' + 
				CONVERT(varchar, @intJobsID) + ',' + 
				CONVERT(varchar, @intFileLoadLogID) + ',
				P.[PersonsID],
				P.[EmployersID],
				P.[EmployersLocationID],
				P.[MapperID],
				P.[eeSalutationID],
				LTRIM(RTRIM(P.[FirstName])),
				LTRIM(RTRIM(P.[MiddleName])),
				LTRIM(RTRIM(P.[LastName])),
				LTRIM(RTRIM(P.[NameSuffix])),
				P.[eeGenderID],
				LTRIM(RTRIM(P.[SSN])),
				P.[TaxID],
				P.[DateOfBirth],
				P.[BirthState],
				P.[eeMaritalStatusID],
				LTRIM(RTRIM(P.[Title])),
				LTRIM(RTRIM(P.[Department])),
				LTRIM(RTRIM(P.[Address])),
				LTRIM(RTRIM(P.[Address2])),
				LTRIM(RTRIM(P.[City])),
				LTRIM(RTRIM(P.[State])),
				LTRIM(RTRIM(P.[Zip])),
				LTRIM(RTRIM(P.[County])),
				LTRIM(RTRIM(P.[Country])),
				LTRIM(RTRIM(P.[HomePhone])),
				LTRIM(RTRIM(P.[WorkPhone])),
				LTRIM(RTRIM(P.[CellularPhone])),
				LTRIM(RTRIM(P.[Fax])),
				LTRIM(RTRIM(P.[Email])),
				P.[OccupationCode],
				P.[OverrideEligibilityFlag],
				P.[OverrideZip],
				P.[OverrideState],
				P.[HandiCapStatus],
				P.[eeClassID],
				P.[PreviouseeClassID],
				P.[eePersonStatusID],
				P.[PayCycleID],
				P.[HoursWorkedPerWeek],
				P.[PayCheckFreq],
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
				P.[IVRPin],
				P.[DataChangeDate],
				P.[AuditLogonID] 
				'
	SELECT @varSql = @varSql + ' 
		FROM ' + @varLSPrefix + '[Persons] P 
				INNER JOIN ' + @varLSPrefix + '[EmployersLocation] EL 
												ON P.EmployersLocationID = EL.EmployersLocationID
				INNER JOIN ' + @varLSPrefix + '[Employers] E
												ON EL.EmployersID = E.EmployersID
		WHERE 	E.EmployerKey = ''' + CONVERT(varchar, @intEmployersID) + '''
		AND		EL.LocationFlag = 0'
		

	If (@intPrintSQLOnly = 1)
		PRINT (@varSql)
	ELSE
		EXEC (@varSql)

    	IF @@ERROR <> 0 
      		BEGIN
         		SELECT @intErrNo  = 0
		         GOTO ERRHANDLER
      	END


/*****************************************************************************
******************************************************************************
******************************************************************************
** Insert the PersonAdditionalInfoCampus Records from the Campus into the Clone (This Database) *
******************************************************************************
******************************************************************************
*****************************************************************************/
SELECT @varSql = 'INSERT INTO dbo.PersonAdditionalInfoCampus
				(
				[mapEmployersID],
				[mapJobsID],
				[mapFileLoadLogID],
				[PersonsID],
				[CampusPersonsID],
				[EmployersID],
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
				[MailingCounty],
				[MailingCountry],
				[DataChangeDate],
				[AuditLogonID],
				[ChangeFlag]
				)
	SELECT ' + 
				CONVERT(varchar, @intEmployersID) + ',' + 
				CONVERT(varchar, @intJobsID) + ',' + 
				CONVERT(varchar, @intFileLoadLogID) + ',
				P.[PersonsID],                                                  -- [PersonsID]
				Null,                                              				-- [CampusPersonsID]
				P.[EmployersID],                                                -- [EmployersID]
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
				PA.[MailingZip],                                                -- [MailingZip]
				PA.[MailingCounty],                                             -- [MailingCounty]
				PA.[MailingCountry],                                            -- [MailingCountry]
				PA.[DataChangeDate],                                            -- [DataChangeDate]
				PA.[AuditLogonID],                                              -- [AuditLogonID]
				Null		                                                    -- [ChangeFlag]
				'
	SELECT @varSql = @varSql + ' 
		FROM 	' + @varLSPrefix + '[Persons] P 
				INNER JOIN ' + @varLSPrefix + '[EmployersLocation] EL ON P.EmployersLocationID = EL.EmployersLocationID
				INNER JOIN ' + @varLSPrefix + '[Employers] E ON EL.EmployersID = E.EmployersID
				INNER JOIN ' + @varLSPrefix + '[PersonAdditionalInfo] PA ON PA.[PersonsID] = P.[PersonsID]

		WHERE 	E.EmployerKey = ''' + CONVERT(varchar, @intEmployersID) + '''
		AND		EL.LocationFlag = 0'
		

	If (@intPrintSQLOnly = 1)
		PRINT (@varSql)
	ELSE
		EXEC (@varSql)

    	IF @@ERROR <> 0 
      		BEGIN
         		SELECT @intErrNo  = 0
		         GOTO ERRHANDLER
      	END


/*****************************************************************************
******************************************************************************
******************************************************************************
** Insert the Persons COB Records from Campus into the Clone (This Database) *
******************************************************************************
******************************************************************************
*****************************************************************************/
SELECT @varSql = 'INSERT INTO dbo.PersonCOBCoverageCampus
				(
				[mapEmployersID],
				[mapJobsID],
				[mapFileLoadLogID],
				[PersonCOBCoverageID],
				[PersonsID],
				[EmployersID],
				[PHLastName],
				[PHFirstName],
				[PHMiddleName],
				[PHSSN],
				[OICompanyName],
				[OIInsuranceType],
				[OIPlanName],
				[OIPolicyNumber],
				[OIRefQualifierID],
				[OICoverageLevel],
				[OIEffectiveDate],
				[OITerminationDate],
				[OtherEmpProdInsurance],
				[ResponsiblePayerSequence],
				[EmployerKey],
				[DataChangeDate],
				[AuditLogonID] 
				)
	SELECT ' + 
				CONVERT(varchar, @intEmployersID) + ',' + 
				CONVERT(varchar, @intJobsID) + ',' + 
				CONVERT(varchar, @intFileLoadLogID) + ',
				COB.[PersonCOBCoverageID],
				COB.[PersonsID],
				COB.[EmployersID],
				COB.[PHLastName],
				COB.[PHFirstName],
				COB.[PHMiddleName],
				COB.[PHSSN],
				COB.[OICompanyName],
				COB.[OIInsuranceType],
				COB.[OIPlanName],
				COB.[OIPolicyNumber],
				COB.[OIRefQualifierID],
				COB.[OICoverageLevel],
				COB.[OIEffectiveDate],
				COB.[OITerminationDate],
				COB.[OtherEmpProdInsurance],
				COB.[ResponsiblePayerSequence],
				COB.[EmployerKey],
				COB.[DataChangeDate],
				COB.[AuditLogonID] 
				'
	SELECT @varSql = @varSql + ' 
		FROM ' + @varLSPrefix + '[Persons] P 
				INNER JOIN ' + @varLSPrefix + '[PersonCOBCoverage] COB ON P.PersonsID = COB.PersonsID
				INNER JOIN ' + @varLSPrefix + '[EmployersLocation] EL ON P.EmployersLocationID = EL.EmployersLocationID
				INNER JOIN ' + @varLSPrefix + '[Employers] E ON EL.EmployersID = E.EmployersID
		WHERE 	E.EmployerKey = ''' + CONVERT(varchar, @intEmployersID) + '''
		AND		EL.LocationFlag = 0'
		
	If (@intPrintSQLOnly = 1)
		PRINT (@varSql)
	ELSE
		EXEC (@varSql)

    	IF @@ERROR <> 0 
      		BEGIN
         		SELECT @intErrNo  = 0
		         GOTO ERRHANDLER
      	END


/*****************************************************************************
******************************************************************************
******************************************************************************
** Insert the Persons INFO Records from Campus into the Clone (This Database) *
******************************************************************************
******************************************************************************
*****************************************************************************/
SELECT @varSql = 'INSERT INTO dbo.PersonInfoValueCampus
				(
				[mapEmployersID],
				[mapJobsID],
				[mapFileLoadLogID],
				[PersonsID],
				[EmployersID],
				[InfoField1],
				[InfoField2],
				[InfoField3],
				[InfoField4],
				[InfoField5],
				[InfoField6],
				[InfoField7],
				[InfoField8],
				[EmployerKey],
				[DataChangeDate],
				[AuditLogonID] 
				)
	SELECT ' + 
				CONVERT(varchar, @intEmployersID) + ',' + 
				CONVERT(varchar, @intJobsID) + ',' + 
				CONVERT(varchar, @intFileLoadLogID) + ',
				PIV.[PersonsID],
				PIV.[EmployersID],
				PIV.[InfoField1],
				PIV.[InfoField2],
				PIV.[InfoField3],
				PIV.[InfoField4],
				PIV.[InfoField5],
				PIV.[InfoField6],
				PIV.[InfoField7],
				PIV.[InfoField8],
				PIV.[EmployerKey],
				PIV.[DataChangeDate],
				PIV.[AuditLogonID] 
				'
	SELECT @varSql = @varSql + ' 
		FROM ' + @varLSPrefix + '[Persons] P 
				INNER JOIN ' + @varLSPrefix + '[PersonInfoValue] PIV ON P.PersonsID = PIV.PersonsID
				INNER JOIN ' + @varLSPrefix + '[EmployersLocation] EL ON P.EmployersLocationID = EL.EmployersLocationID
				INNER JOIN ' + @varLSPrefix + '[Employers] E ON EL.EmployersID = E.EmployersID
		WHERE 	E.EmployerKey = ''' + CONVERT(varchar, @intEmployersID) + '''
		AND		EL.LocationFlag = 0'
		
	If (@intPrintSQLOnly = 1)
		PRINT (@varSql)
	ELSE
		EXEC (@varSql)

    	IF @@ERROR <> 0 
      		BEGIN
         		SELECT @intErrNo  = 0
		         GOTO ERRHANDLER
      	END



/*****************************************************************************
******************************************************************************
******************************************************************************
** Insert the Persons OrgDate Records from Campus into the Clone (This Database) *
******************************************************************************
******************************************************************************
*****************************************************************************/
SELECT @varSql = 'INSERT INTO dbo.PersonOrgDateValueCampus
				(
				[mapEmployersID],
				[mapJobsID],
				[mapFileLoadLogID],
				[PersonsID],
				[EmployersID],
				[OrgDate1],
				[OrgDate2],
				[OrgDate3],
				[OrgDate4],
				[OrgDate5],
				[EmployerKey],
				[DataChangeDate],
				[AuditLogonID] 
				)
	SELECT ' + 
				CONVERT(varchar, @intEmployersID) + ',' + 
				CONVERT(varchar, @intJobsID) + ',' + 
				CONVERT(varchar, @intFileLoadLogID) + ',
				POD.[PersonsID],
				POD.[EmployersID],
				POD.[OrgDate1],
				POD.[OrgDate2],
				POD.[OrgDate3],
				POD.[OrgDate4],
				POD.[OrgDate5],
				POD.[EmployerKey],
				POD.[DataChangeDate],
				POD.[AuditLogonID] 
				'
	SELECT @varSql = @varSql + ' 
		FROM ' + @varLSPrefix + '[Persons] P 
				INNER JOIN ' + @varLSPrefix + '[PersonOrgDateValue] POD ON P.PersonsID = POD.PersonsID
				INNER JOIN ' + @varLSPrefix + '[EmployersLocation] EL ON P.EmployersLocationID = EL.EmployersLocationID
				INNER JOIN ' + @varLSPrefix + '[Employers] E ON EL.EmployersID = E.EmployersID
		WHERE 	E.EmployerKey = ''' + CONVERT(varchar, @intEmployersID) + '''
		AND		EL.LocationFlag = 0'
		

	If (@intPrintSQLOnly = 1)
		PRINT (@varSql)
	ELSE
		EXEC (@varSql)

    	IF @@ERROR <> 0 
      		BEGIN
         		SELECT @intErrNo  = 0
		         GOTO ERRHANDLER
      	END


/*****************************************************************************
******************************************************************************
******************************************************************************
** Insert the Persons OrgValue Records from Campus into the Clone (This Database) *
******************************************************************************
******************************************************************************
*****************************************************************************/
SELECT @varSql = 'INSERT INTO dbo.PersonOrgValueCampus
				(
				[mapEmployersID],
				[mapJobsID],
				[mapFileLoadLogID],
				[PersonsID],
				[EmployersID],
				[OrgField1ID],
				[OrgField2ID],
				[OrgField3ID],
				[OrgField4ID],
				[OrgField5ID],
				[OrgField6ID],
				[OrgField7ID],
				[OrgField8ID],
				[OrgField9ID],
				[EmployerKey],
				[DataChangeDate],
				[AuditLogonID] 
				)
	SELECT ' + 
				CONVERT(varchar, @intEmployersID) + ',' + 
				CONVERT(varchar, @intJobsID) + ',' + 
				CONVERT(varchar, @intFileLoadLogID) + ',
				POV.[PersonsID],
				POV.[EmployersID],
				POV.[OrgField1ID],
				POV.[OrgField2ID],
				POV.[OrgField3ID],
				POV.[OrgField4ID],
				POV.[OrgField5ID],
				POV.[OrgField6ID],
				POV.[OrgField7ID],
				POV.[OrgField8ID],
				POV.[OrgField9ID],
				POV.[EmployerKey],
				POV.[DataChangeDate],
				POV.[AuditLogonID] 
				'
	SELECT @varSql = @varSql + ' 
		FROM ' + @varLSPrefix + '[Persons] P 
				INNER JOIN ' + @varLSPrefix + '[PersonOrgValue] POV ON P.PersonsID = POV.PersonsID
				INNER JOIN ' + @varLSPrefix + '[EmployersLocation] EL ON P.EmployersLocationID = EL.EmployersLocationID
				INNER JOIN ' + @varLSPrefix + '[Employers] E ON EL.EmployersID = E.EmployersID
		WHERE 	E.EmployerKey = ''' + CONVERT(varchar, @intEmployersID) + '''
		AND		EL.LocationFlag = 0'
		
	If (@intPrintSQLOnly = 1)
		PRINT (@varSql)
	ELSE
		EXEC (@varSql)

    	IF @@ERROR <> 0 
      		BEGIN
         		SELECT @intErrNo  = 0
		         GOTO ERRHANDLER
      	END


/*****************************************************************************
******************************************************************************
******************************************************************************
** Insert the Persons Salary Illustration Records from Campus into the Clone (This Database) *
******************************************************************************
******************************************************************************
*****************************************************************************/
SELECT @varSql = 'INSERT INTO dbo.PersonSalaryIllustrationCampus
				(
				[mapEmployersID],
				[mapJobsID],
				[mapFileLoadLogID],
				[PersonsID],
				[EmployersID],
				[WithHoldingStateCode],
				[StateMaritalStatusID],
				[GrossAnnualPay],
				[LocalTaxPercent],
				[LocalTaxDollarAmount],
				[FederalExemptions],
				[StateExemptions],
				[OtherDeductions],
				[BenefitBankAmount],
				[FicaMedicareFlag],
				[FederalMaritalStatusID],
				[GrossPayPeriodSalary],
				[StateExceptions],
				[StateExceptions1],
				[StateExceptions2],
				[StateExceptions3],
				[EmployerKey],
				[DataChangeDate],
				[AuditLogonID] 
				)
	SELECT ' + 
				CONVERT(varchar, @intEmployersID) + ',' + 
				CONVERT(varchar, @intJobsID) + ',' + 
				CONVERT(varchar, @intFileLoadLogID) + ',
				PSI.[PersonsID],
				PSI.[EmployersID],
				PSI.[WithHoldingStateCode],
				PSI.[StateMaritalStatusID],
				PSI.[GrossAnnualPay],
				PSI.[LocalTaxPercent],
				PSI.[LocalTaxDollarAmount],
				PSI.[FederalExemptions],
				PSI.[StateExemptions],
				PSI.[OtherDeductions],
				PSI.[BenefitBankAmount],
				PSI.[FicaMedicareFlag],
				PSI.[FederalMaritalStatusID],
				PSI.[GrossPayPeriodSalary],
				PSI.[StateExceptions],
				PSI.[StateExceptions1],
				PSI.[StateExceptions2],
				PSI.[StateExceptions3],
				PSI.[EmployerKey],
				PSI.[DataChangeDate],
				PSI.[AuditLogonID] 
				'
	SELECT @varSql = @varSql + ' 
		FROM ' + @varLSPrefix + '[Persons] P 
				INNER JOIN ' + @varLSPrefix + '[PersonSalaryIllustration] PSI ON P.PersonsID = PSI.PersonsID
				INNER JOIN ' + @varLSPrefix + '[EmployersLocation] EL ON P.EmployersLocationID = EL.EmployersLocationID
				INNER JOIN ' + @varLSPrefix + '[Employers] E ON EL.EmployersID = E.EmployersID
		WHERE 	E.EmployerKey = ''' + CONVERT(varchar, @intEmployersID) + '''
		AND		EL.LocationFlag = 0'
		

	If (@intPrintSQLOnly = 1)
		PRINT (@varSql)
	ELSE
		EXEC (@varSql)

    	IF @@ERROR <> 0 
      		BEGIN
         		SELECT @intErrNo  = 0
		         GOTO ERRHANDLER
      	END


/*****************************************************************************
******************************************************************************
******************************************************************************
** Insert the Persons Salary Value Records from Campus into the Clone (This Database) *
******************************************************************************
******************************************************************************
*****************************************************************************/
SELECT @varSql = 'INSERT INTO dbo.PersonSalaryValueCampus
				(
				[mapEmployersID],
				[mapJobsID],
				[mapFileLoadLogID],
				[PersonsID],
				[EmployersID],
				[Salary1Value],
				[Salary2Value],
				[Salary3Value],
				[Salary4Value],
				[Salary5Value],
				[Salary6Value],
				[Salary7Value],
				[EmployerKey],
				[DataChangeDate],
				[AuditLogonID] 
				)
	SELECT ' + 
				CONVERT(varchar, @intEmployersID) + ',' + 
				CONVERT(varchar, @intJobsID) + ',' + 
				CONVERT(varchar, @intFileLoadLogID) + ',
				PSV.[PersonsID],
				PSV.[EmployersID],
				PSV.[Salary1Value],
				PSV.[Salary2Value],
				PSV.[Salary3Value],
				PSV.[Salary4Value],
				PSV.[Salary5Value],
				PSV.[Salary6Value],
				PSV.[Salary7Value],
				PSV.[EmployerKey],
				PSV.[DataChangeDate],
				PSV.[AuditLogonID] 
				'
	SELECT @varSql = @varSql + ' 
		FROM ' + @varLSPrefix + '[Persons] P 
				INNER JOIN ' + @varLSPrefix + '[PersonSalaryValue] PSV ON P.PersonsID = PSV.PersonsID
				INNER JOIN ' + @varLSPrefix + '[EmployersLocation] EL ON P.EmployersLocationID = EL.EmployersLocationID
				INNER JOIN ' + @varLSPrefix + '[Employers] E ON EL.EmployersID = E.EmployersID
		WHERE 	E.EmployerKey = ''' + CONVERT(varchar, @intEmployersID) + '''
		AND		EL.LocationFlag = 0'
		

	If (@intPrintSQLOnly = 1)
		PRINT (@varSql)
	ELSE
		EXEC (@varSql)

    	IF @@ERROR <> 0 
      		BEGIN
         		SELECT @intErrNo  = 0
		         GOTO ERRHANDLER
      	END

IF	@intNextYearMode = 1
	BEGIN
		SELECT @varSql = 
			'UPDATE PC
			SET		PayCycleID = NYS.PayCycleID
			FROM 	PersonsCampus PC
					INNER JOIN ' + @varLSPrefix + '[Persons] P ON PC.PersonsID = P.PersonsID
					INNER JOIN ' + @varLSPrefix + '[NextYearSalaries] NYS ON P.PersonsID = NYS.PersonsID'

		--Print (@varSQL)
		EXEC(@varSql)			

		SELECT @varSql = 
			'UPDATE PSVC
			SET		[Salary1Value] = NYS.[Salary1Value],
					[Salary2Value] = NYS.[Salary2Value],
					[Salary3Value] = NYS.[Salary3Value],
					[Salary4Value] = NYS.[Salary4Value],
					[Salary5Value] = NYS.[Salary5Value],
					[Salary6Value] = NYS.[Salary6Value],
					[Salary7Value] = NYS.[Salary7Value]
			FROM 	PersonSalaryValueCampus PSVC
					INNER JOIN ' + @varLSPrefix + '[Persons] P ON PSVC.PersonsID = P.PersonsID
					INNER JOIN ' + @varLSPrefix + '[NextYearSalaries] NYS ON P.PersonsID = NYS.PersonsID'

		If (@intPrintSQLOnly = 1)
			PRINT (@varSql)
		ELSE
			EXEC (@varSql)			
	END
	
	

	/***
	Make any corrections
	***/
	UPDATE	DO
	SET		SSN 				= CASE WHEN LEN(LTRIM(RTRIM(SSN))) = 0 THEN NULL
									ELSE SSN
									END,
			HomePhone 			= CASE WHEN LEN(LTRIM(RTRIM(HomePhone))) = 0 THEN NULL
									ELSE HomePhone
									END,
			WorkPhone 			= CASE WHEN LEN(LTRIM(RTRIM(WorkPhone))) = 0 THEN NULL
									ELSE WorkPhone
									END,
			CellularPhone		= CASE WHEN LEN(LTRIM(RTRIM(CellularPhone))) = 0 THEN NULL
									ELSE CellularPhone
									END,
			Fax					= CASE WHEN LEN(LTRIM(RTRIM(Fax))) = 0 THEN NULL
									ELSE Fax
									END
	FROM	PersonsCampus DO
	WHERE	mapJobsID = @intJobsID


ERRHANDLER:
   	IF @intErrNo = 0
		BEGIN		
		     RAISERROR('New records could not be inserted into PERSONSCAMPUS table.', 16, 1)
   		END


GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

