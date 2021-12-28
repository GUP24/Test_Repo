create procedure stage.sp_DATAOUT_BorderFoods_H02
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

Authors :	Christopher Richards	Created		7/18/2002
*******************************************************************/

DECLARE	@intError		int
DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)

DECLARE	@varBATaxID			varchar(255)
DECLARE	@varBAFFDateTime	varchar(255)
DECLARE	@varBAFFVersion		varchar(255)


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
		[NameSuffix],
		[BirthState],
		[Department],
		[OccupationCode],
		[HoursWorkedPerWeek],
		[PayCheckFreq],
		[Salary4Value],
		[Salary5Value],
		[Salary6Value],
		[Salary7Value],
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
				CAST(POV.[OrgField1ID] AS VARCHAR),					--[OrgField1],
				CAST(POV.[OrgField2ID] AS VARCHAR),					--[OrgField2],
				CAST(POV.[OrgField3ID] AS VARCHAR),					--[OrgField3],
				CAST(POV.[OrgField4ID] AS VARCHAR),					--[OrgField4],
				CAST(POV.[OrgField5ID] AS VARCHAR),					--[OrgField5],
				CAST(POV.[OrgField6ID] AS VARCHAR),					--[OrgField6],
				CAST(POV.[OrgField7ID] AS VARCHAR),					--[OrgField7],
				CAST(POV.[OrgField8ID] AS VARCHAR),					--[OrgField8],
				CAST(POV.[OrgField9ID] AS VARCHAR),					--[OrgField9],
				CONVERT(VARCHAR, CAST(PSV.[Salary1Value] AS MONEY),0),--[Salary1Value],
				CONVERT(VARCHAR, CAST(PSV.[Salary2Value] AS MONEY),0),--[Salary2Value],
				CONVERT(VARCHAR, CAST(PSV.[Salary3Value] AS MONEY),0),--[Salary3Value],
				POD.[OrgDate1],										--[OrgDate1],
				POD.[OrgDate2],										--[OrgDate2],
				POD.[OrgDate3],										--[OrgDate3],
				POD.[OrgDate4],										--[OrgDate4],
				POD.[OrgDate5],										--[OrgDate5],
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
				PIV.[InfoField1],										--[InfoField1],
				PIV.[InfoField2],										--[InfoField2],
				PIV.[InfoField3],										--[InfoField3],
				PIV.[InfoField4],										--[InfoField4],
				PIV.[InfoField5],										--[InfoField5],
				PIV.[InfoField6],										--[InfoField6],
				PIV.[InfoField7],										--[InfoField7],
				PIV.[InfoField8],										--[InfoField8],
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
				CONVERT(VARCHAR, CAST(PSV.[Salary4Value] AS MONEY),0),	--[Salary4Value],
				CONVERT(VARCHAR, CAST(PSV.[Salary5Value] AS MONEY),0),	--[Salary5Value],
				CONVERT(VARCHAR, CAST(PSV.[Salary6Value] AS MONEY),0),	--[Salary6Value],
				CONVERT(VARCHAR, CAST(PSV.[Salary7Value] AS MONEY),0),	--[Salary7Value],
				NULL,								--[ErrorFlag],
				NULL 								--[ActionFlag] 
		FROM 	Persons45 P
				--INNER JOIN camEmployers45 AS CE ON P.EmployersID = CE.EmployersID
				INNER JOIN camEmployersLocation AS CEL ON CEL.EmployersLocationID = P.EmployersLocationID
				LEFT JOIN PersonInfoValue45 PIV ON P.PersonsID = PIV.PersonsID
				LEFT JOIN PersonOrgDateValue45 POD ON P.PersonsID = POD.PersonsID
				LEFT JOIN PersonOrgValue45 POV ON P.PersonsID = POV.PersonsID
				LEFT JOIN PersonSalaryValue45 PSV ON P.PersonsID = PSV.PersonsID
		WHERE 	P.mapJobsID = @intJobsID
		--AND		CE.EmployerKey = CAST(P.mapEmployersID AS VARCHAR)
	)
		

--Update the Employee Table
UPDATE	DO
SET		DataChangeDate = PIV.DataChangeDate
FROM	DataOutBAFFEmployees DO
		INNER JOIN PersonInfoValue45 PIV ON DO.PersonsID = PIV.PersonsID 
WHERE	DO.mapJobsID = @intJobsID
AND		PIV.DataChangeDate > CAST(DO.DataChangeDate as smalldatetime)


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
			WHEN 1 THEN 'Error There was a Problem performing the DataOut BAFF 4.5 Extract'
			END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
