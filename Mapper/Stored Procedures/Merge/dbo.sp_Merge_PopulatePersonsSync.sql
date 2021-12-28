CREATE PROCEDURE stage.sp_Merge_PopulatePersonsSync
								(
								@intEmployersID	as int, 
								@intJobsID 		as int,
								@intLogLoadID	as int
								)


AS


/******************************************************************
Purpose :   This stored procedure populate the PersonsSync table
			from Persons66 table. PersonsSync will be used to mass
			merge demographic info into campus.
			

Inputs  :   @intEmployersID
			@intJobsID
		
Returns :   None

Authors	:	Gopala								04/21/2009		TD #3458

History:	Gopala								08/20/2009		TD #3541
			Modified to update PersonsSync with InitialUserName instead of UserName.

*******************************************************************/

DECLARE	@intError		int
DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)

DECLARE	@varErrorSPName		varchar(100)
DECLARE @varLogMsg				varchar(200)

DECLARE @varStoredProc			varchar(200)
SET @varStoredProc = 'sp_Merge_PopulatePersonsSync'

/******************************************************************
	Insert records into PersonsSync
******************************************************************/

SET @varLogMsg = 'Insert into PersonsSync'

INSERT 	INTO PersonsSync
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
		[AuditLogonID],
		[ChangeFlag]
		)
SELECT	
		DISTINCT
		[mapEmployersID],
		[mapJobsID],
		[mapFileLoadLogID],
		[CampusPersonsID],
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
		[InitialUserName],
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
		[AuditLogonID],
		[ChangeFlag]
FROM	Persons50 AS P	
WHERE	P.mapJobsID = @intJobsID
AND		(P.ChangeFlag IN ('I', 'U'))
--AND		((P.ChangeFlag = 'S') OR P.ChangeFlag IS NULL)

IF @@ERROR != 0 
	BEGIN
		SET @intError = 1

		GOTO ERRORHANDLER
	END
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Insert into PersonsSync', 1, -1, @@ERROR


/******************************************************************
	Insert new MapperIDs for Inserted records
******************************************************************/
/*
SET @varLogMsg = 'Update MapperID in PersonsSync'

UPDATE PS
SET MapperID = NEWID()
FROM	PersonsSync AS PS	
WHERE	PS.mapJobsID = @intJobsID
AND		(PS.ChangeFlag IN ('I'))

IF @@ERROR != 0 
	BEGIN
		SET @intError = 1

		GOTO ERRORHANDLER
	END
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Insert into PersonsSync', 1, -1, @@ERROR
*/

RETURN

ERRORHANDLER:
	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 THEN 'Error There was a Problem populating PersonsSync'
			END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
