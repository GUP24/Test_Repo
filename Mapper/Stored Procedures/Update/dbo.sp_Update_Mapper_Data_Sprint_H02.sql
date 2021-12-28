CREATE PROCEDURE stage.sp_Update_Mapper_Data_Sprint_H02 
 ( 
  @intEmployersID  as int, 
  @intJobsID    as int 
 ) 
 
AS 
 
/****************************************************************** 
Purpose : This Proc will 
 
Inputs  :   EmployersID 
   JobID 
 
Returns :   None 
 
Authors : Thuy Bui  05/25/2006 Created 
 
History: Gopala   04/09/2007 Modified TD #2021 
       Change class date = Hire date (instead of max(getdate(), hiredate) 
       for class ID change since class ID is not relevent at this time. 
 
   Gopala   11/19/2009 Modified TD #3586 
       Modified query to not compare salary1value in PersonsSalaryValue50 
       since this field is frozen in fieldrelations. This will speed up the sync process 
       preventing unnecessary empty cycles. 
 
   Gopala   01/19/2010 Modified TD #3731 
       Added logic to insert Person66 table. Modified JOIN to make it more efficient. 
 
   Anthony   06/11/2010 Modified QC #92402 
       Updated Field 26 of the Interface - Hire Date 

	Jeremy 07/22/2010 Modified QC #94656
		Added logic to add Initial User Name
		Added logic to ensure the "Term records exceed specified limit" worked correctly.
		
	Jeremy 08/06/2010 Modified QC #95939
		Removed changes from TD# 3586 since we are now needing to use salary1value field.
 
Notes:  For the initial load we will exclude EmployeeStatusCode = 'L' 
   ClassID = '03' is for NexTel employee 
 
Sample: 
 
exec  sp_Update_Mapper_Data_Sprint_H02 42, 906 
*******************************************************************/ 
 
SET NOCOUNT ON 
 
DECLARE @intError  int 
DECLARE @varMessage  varchar(255) 
DECLARE @varSPName  varchar(50) 
 
 
DECLARE @intTotalEmp int 
DECLARE @intTotalTrmEmp int 
 
DECLARE @varMaxTermPct varchar(255) 
 
DECLARE @varLogMsg  varchar(200) 
 
/* 
 DECLARE @intEmployersID  int 
 DECLARE @intJobsID   int 
 
 SET @intEmployersID   = 42 
 SET @intJobsID     = 906 
*/ 
 
SET @varLogMsg = 'Terminated Employees' 
 
/************************************************************ 
  Campus will compare the records in the file with what 
  is in the Campus Database and if the employee is not 
  in the file, but in Campus and status is active, then 
  Campus will set the termination date to the file process 
  date and the employee status code to ‘01’.  If more than 
  5% of the Sprint/Nextel population shows they are being 
  terminated by this file, the entire file will error out 
  until we receive confirmation from Sprint/Nextel that the 
  file is correct. 
************************************************************/ 
INSERT INTO Persons50 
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
  ( 
  SELECT  DISTINCT 
    @intEmployersID,                                               -- [mapEmployersID] 
    @intJobsID,                                                    -- [mapJobsID] 
    P.[mapFileLoadLogID],                                           -- [mapFileLoadLogID] 
    P.[PersonsID],                          -- [PersonsID] 
    P.[PersonsID],                                              -- [CampusPersonsID] 
    P.[EmployersID],                                                -- [EmployersID] 
    P.[EmployersLocationID],                                        -- [EmployersLocationID] 
    P.[MapperID],                                                   -- [MapperID] 
   P.[eeSalutationID],                                             -- [eeSalutationID] 
    P.[FirstName],                                                  -- [FirstName] 
    P.[MiddleName],                                                 -- [MiddleName] 
    P.[LastName],                                                   -- [LastName] 
    P.[NameSuffix],                                                 -- [NameSuffix] 
    P.[eeGenderID],                                                 -- [eeGenderID] 
    P.[SSN],                                                        -- [SSN] 
    P.[TaxID],                                                      -- [TaxID] 
    P.[DateOfBirth],                                                -- [DateOfBirth] 
    P.[BirthState],                                                 -- [BirthState] 
    P.[eeMaritalStatusID],                                          -- [eeMaritalStatusID] 
    P.[Title],                                                      -- [Title] 
    P.[Department],                                -- [Department] 
    P.[Address],                                                    -- [Address] 
    P.[Address2],                                                   -- [Address2] 
    P.[City],                                                       -- [City] 
    P.[State],                                                      -- [State] 
    P.[Zip],                                                        -- [Zip] 
    P.[County],                                                     -- [County] 
    P.[Country],                                                    -- [Country] 
    P.[HomePhone],                                                  -- [HomePhone] 
    P.[WorkPhone],                                                  -- [WorkPhone] 
    P.[CellularPhone],                                              -- [CellularPhone] 
    P.[Fax],                                                        -- [Fax] 
    P.[Email],                                                      -- [Email] 
    P.[OccupationCode],                         -- [OccupationCode] 
    P.[OverrideEligibilityFlag],                                    -- [OverrideEligibilityFlag] 
    P.[OverrideZip],                                                -- [OverrideZip] 
    P.[OverrideState],                                              -- [OverrideState] 
    P.[HandiCapStatus],        -- [HandiCapStatus] 
    P.[eeClassID],                                                  -- [eeClassID] 
    P.[PreviouseeClassID],                                          -- [PreviouseeClassID] 
    1,                                                  -- [eePersonStatusID] 
    P.[PayCycleID],                                                 -- [PayCycleID] 
    P.[HoursWorkedPerWeek],                                         -- [HoursWorkedPerWeek] 
    P.[PayCheckFreq],                                               -- [PayCheckFreq] 
    P.[HireDate],                                                   -- [HireDate] 
    P.[LocationChangeDate],                  -- [LocationChangeDate] 
    P.[AddressChangeDate],                                          -- [AddressChangeDate] 
    P.[AdjustedHireDate],                                           -- [AdjustedHireDate] 
    CONVERT(varchar, GETDATE(), 101),        -- [TerminationDate] 
    P.[LastTerminationDate],                                        -- [LastTerminationDate] 
    P.[RetirementDate],                                             -- [RetirementDate] 
    P.[LeaveofAbsenceDate],                                         -- [LeaveofAbsenceDate] 
    P.[LeaveofAbsenceReturnDate],                                   -- [LeaveofAbsenceReturnDate] 
    P.[LTDDate],                                                    -- [LTDDate] 
    P.[LTDReturnDate],                                              -- [LTDReturnDate] 
    P.[DeathDate],                                                  -- [DeathDate] 
    P.[ClassDate],                                                  -- [ClassDate] 
    P.[UserName],                                                   -- [UserName] 
    P.[LogonID],                                                    -- [LogonID] 
    P.[EmployerKey],                                                -- [EmployerKey] 
    P.[LeaveOfAbsenceReason],                                       -- [LeaveOfAbsenceReason] 
    P.[TerminationReason],                                          -- [TerminationReason] 
    P.[MedicareABeginDate],                                         -- [MedicareABeginDate] 
    P.[MedicareAEndDate],                       -- [MedicareAEndDate] 
    P.[MedicareBBegindate],                                         -- [MedicareBBegindate] 
    P.[MedicareBEndDate],                                           -- [MedicareBEndDate] 
    P.[MedicareNumber],                                             -- [MedicareNumber] 
    P.[MedicareReason],                                             -- [MedicareReason] 
    P.[HCEFlag],                                                    -- [HCEFlag] 
    P.[SSNFlag],                                                    -- [SSNFlag] 
    P.[IVRPin],                                                     -- [IVRPin] 
    P.[DataChangeDate],                                             -- [DataChangeDate] 
    P.[AuditLogonID],                                               -- [AuditLogonID] 
    'T'                                                    -- [ChangeFlag] 
--#3731 
  FROM Persons50 AS PM 
    RIGHT JOIN PersonsCampus AS P    ON  P.[mapJobsID]   = PM.[mapJobsID] 
               AND P.[SSN]     =  PM.[SSN] 
    INNER JOIN camClasses AS C     ON C.[EmployersID]   = P.[EmployersID] 
               AND C.[eeClassID]   = P.[eeClassID] 
               -- NextTel Employee uses EmployerKey = '03' 
               AND C.[EmployerKey]   = '03' 
  WHERE P.[mapJobsID] = @intJobsID 
  AND  PM.[SSN] IS NULL 
  AND  P.[eePersonStatusID] != 1 
  ) 
 
IF @@ERROR != 0 
 BEGIN 
  SET  @intError = 99 
  GOTO  ERRORHANDLER 
 END 
 
 
SET @varLogMsg = 'Delete Term records from Persons50 if it is already existed in the BAFFInEmployees table.' 
 
/****************************************************************** 
  Delete Term records from Persons50 if it is already existed 
  in the BAFFInEmployees table 
*******************************************************************/ 
-- DELETE P 
UPDATE P 
SET  [ChangeFlag] = 'P' 
FROM Persons50 AS P 
  INNER JOIN BAFFInEmployees AS B ON  B.[mapJobsID] = P.[mapJobsID] 
          AND B.[SSN]   =  P.[SSN] 
WHERE P.[mapJobsID] = @intJobsID 
AND  P.[ChangeFlag] = 'T' 
AND  P.[eePersonStatusID] = 1 
 
 
IF @@ERROR != 0 
 BEGIN 
  SET  @intError = 99 
  GOTO  ERRORHANDLER 
 END 
 
 
/****************************************************************** 
 QC #3731 - Insert into Persons66 from Persons50 table 
 sp_get_MapperPersonsInfo does an inner join in the sync object 
 so the data needs to be in both tables. 
*******************************************************************/ 
SET @varLogMsg = 'Add Terminated Record to Person66' 
 
INSERT INTO Persons66 
SELECT *, '' 
FROM Persons50 P 
WHERE P.[mapJobsID] = @intJobsID 
AND  P.[ChangeFlag] = 'T' 
AND  P.[eePersonStatusID] = 1 
 
IF @@ERROR != 0 
 BEGIN 
  SET  @intError = 99 
  GOTO  ERRORHANDLER 
 END 
 
 
 
SET @varLogMsg = 'Add Terminated Record to BAFFInEmployees' 
 
/************************************************************ 
  Add term record to BAFFInEmployees 
************************************************************/ 
INSERT INTO BAFFInEmployees( 
  [mapEmployersID], 
  [mapJobsID], 
  [mapFileLoadLogID], 
  --[RecordID], 
  [PersonsID], 
  [PersonsMapperID], 
  [DependentsMapperID], 
  [RecordType], 
  [EmployersLocationName], 
  [SalutationID], 
  [FirstName], 
  [MiddleName], 
  [LastName], 
  [GenderID], 
  [SSN], 
  [DateOfBirth], 
  [MaritalStatusID], 
  [Title], 
  [Address], 
  [Address2], 
  [City], 
  [State], 
  [Zip], 
  [ZipExt], 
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
  [LeaveofAbsenceDate], 
  [DeathDate], 
  [ClassDate], 
  [EmployerKey], 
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
  [County], 
  [Country], 
  [HCEFlag], 
  [TerminationReason], 
  [HandicapStatus], 
  [AddressChangeDate], 
  [LeaveOfAbsenceReason], 
  [LeaveOfAbsenceReturnDate], 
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
  )      ( 
  SELECT  DISTINCT 
    @intEmployersID,                                                -- [mapEmployersID] 
    @intJobsID,                                                     -- [mapJobsID] 
    P.[mapFileLoadLogID],                                         -- [mapFileLoadLogID] 
    --RecordID,                                                     -- [RecordID] 
    P.[PersonsID],                                                  -- [PersonsID] 
    P.[MapperID],                                              -- [PersonsMapperID] 
    Null,                                              -- [DependentsMapperID] 
    'EM',                                                    -- [RecordType] 
    Null,               -- [EmployersLocationName] 
    P.[eeSalutationID],               -- [SalutationID] 
    P.[FirstName],                                                  -- [FirstName] 
    P.[MiddleName],                                                 -- [MiddleName] 
    P.[LastName],                                                   -- [LastName] 
    P.[eeGenderID],                                                 -- [GenderID] 
    P.[SSN],                                                        -- [SSN] 
    P.[DateOfBirth],                                                -- [DateOfBirth] 
    P.[eeMaritalStatusID],                                          -- [MaritalStatusID] 
    P.[Title],                                                      -- [Title] 
    P.[Address],                                                    -- [Address] 
    P.[Address2],     -- [Address2] 
    P.[City],                                                       -- [City] 
    P.[State],                                                      -- [State] 
    CASE 
     WHEN LEN(LTRIM(RTRIM(P.[Zip]))) >= 9 THEN LEFT(LTRIM(RTRIM(P.[Zip])), 5) 
    END,   -- [Zip] 
    CASE 
     WHEN LEN(LTRIM(RTRIM(P.[Zip]))) >= 9 THEN RIGHT(LTRIM(RTRIM(P.[Zip])), 4) 
    END,                                                        -- [ZipExt] 
    P.[HomePhone],                                                  -- [HomePhone] 
    P.[WorkPhone],                                                  -- [WorkPhone] 
    P.[CellularPhone],                                              -- [CellularPhone] 
    P.[Fax],                                                        -- [Fax] 
    P.[Email],                                                      -- [Email] 
    P.[eeClassID],                                                  -- [ClassID] 
    P.[eePersonStatusID],                                           -- [PersonStatusID] 
    P.[PayCycleID],                                                 -- [PayCycleID] 
    P.[HireDate],                                                   -- [HireDate] 
    P.[AdjustedHireDate],                                           -- [AdjustedHireDate] 
    P.[TerminationDate],                        -- [TerminationDate] 
    P.[RetirementDate],                                             -- [RetirementDate] 
    P.[LeaveofAbsenceDate],                                         -- [LeaveofAbsenceDate] 
    P.[DeathDate],                                                  -- [DeathDate] 
    P.[ClassDate],                                                  -- [ClassDate] 
    P.[EmployerKey],                                                -- [EmployerKey] 
    Null,               -- [OrgField1ID] 
    Null,               -- [OrgField2ID] 
   Null,               -- [OrgField3ID] 
    Null,               -- [OrgField4ID] 
    Null,               -- [OrgField5ID] 
    Null,               -- [OrgField6ID] 
    Null,               -- [OrgField7ID] 
    Null,               -- [OrgField8ID] 
    Null,               -- [OrgField9ID] 
    Null,               -- [Salary1Value] 
    Null,               -- [Salary2Value] 
    Null,               -- [Salary3Value] 
    Null,               -- [OrgDate1] 
    Null,               -- [OrgDate2] 
    Null,               -- [OrgDate3] 
    Null,               -- [OrgDate4] 
    Null,               -- [OrgDate5] 
    Null,                                                     -- [COBRAFlag] 
    P.[County],                                                     -- [County] 
    P.[Country],                                                    -- [Country] 
    P.[HCEFlag],                                                    -- [HCEFlag] 
    P.[TerminationReason],                                          -- [TerminationReason] 
    P.[HandicapStatus],                                             -- [HandicapStatus] 
    P.[AddressChangeDate],                                          -- [AddressChangeDate] 
    P.[LeaveOfAbsenceReason],                                       -- [LeaveOfAbsenceReason] 
    P.[LeaveOfAbsenceReturnDate],                                   -- [LeaveOfAbsenceReturnDate] 
    P.[MedicareABeginDate],                                         -- [MedicareABeginDate] 
    P.[MedicareAEndDate],                                           -- [MedicareAEndDate] 
    P.[MedicareBBeginDate],                                         -- [MedicareBBeginDate] 
    P.[MedicareBEndDate],                                           -- [MedicareBEndDate] 
    P.[MedicareNumber],                                             -- [MedicareNumber] 
    P.[MedicareReason],                                             -- [MedicareReason] 
    NULL,               -- [InfoField1] 
    NULL,               -- [InfoField2] 
    NULL,               -- [InfoField3] 
    NULL,               -- [InfoField4] 
    NULL,               -- [InfoField5] 
    NULL,               -- [InfoField6] 
    NULL,               -- [InfoField7] 
    NULL,             -- [InfoField8] 
    P.[IVRPin],                                                     -- [IVRPin] 
    P.[LocationChangeDate],                                         -- [LocationChangeDate] 
    P.[LTDDate],          -- [LTDDate] 
    P.[LTDReturnDate],                                              -- [LTDReturnDate] 
    P.[OverrideEligibilityFlag],                                    -- [OverrideEligibilityFlag] 
    P.[OverrideZip],                                                -- [OverrideZip] 
    P.[OverrideState],                                              -- [OverrideState] 
    P.[DataChangeDate],                                             -- [DataChangeDate] 
    NULL,                                                -- [InitialUserName] 
    NULL,                -- [InitialPassword] 
    P.[NameSuffix],                                                 -- [NameSuffix] 
    P.[BirthState],                                                 -- [BirthState] 
    P.[Department],                                                 -- [Department] 
    P.[OccupationCode],                                             -- [OccupationCode] 
P.[HoursWorkedPerWeek],                                         -- [HoursWorkedPerWeek] 
    P.[PayCheckFreq],                                               -- [PayCheckFreq] 
    Null,               -- [Salary4Value] 
    Null,               -- [Salary5Value] 
    Null,               -- [Salary6Value] 
    Null,               -- [Salary7Value] 
    NULL,                                                           -- [ErrorFlag] 
    P.[ChangeFlag]                                                  -- [ActionFlag] 
  FROM  Persons50 P 
  WHERE P.[mapJobsID] = @intJobsID 
  AND  P.[ChangeFlag] = 'T' 
  ) 
 
 
IF @@ERROR != 0 
 BEGIN 
  SET  @intError = 99 
  GOTO  ERRORHANDLER 
 END 
 
 
SET @varLogMsg = 'Add Terminated Record to ArchiveBAFFInEmployees' 
 
/************************************************************ 
  Add term record to ArchiveBAFFInEmployees 
************************************************************/ 
INSERT INTO ArchiveBAFFInEmployees 
SELECT  * 
FROM  BAFFInEmployees E 
WHERE E.[mapJobsID] = @intJobsID 
AND  E.[ActionFlag] = 'T' 
 
 
IF @@ERROR != 0 
 BEGIN 
  SET  @intError = 99 
  GOTO  ERRORHANDLER 
 END 
 
 
/****************************************************************** 
  Does Number of Term records exceed specified limit? 
*******************************************************************/ 
SELECT @intTotalTrmEmp = COUNT(*) 
FROM Persons50 AS P 
WHERE P.[mapJobsID] = @intJobsID 
AND  P.[ChangeFlag] = 'T' 
 
    SELECT @intTotalEmp = COUNT(*) 
FROM BAFFInEmployees AS B 
WHERE B.[mapJobsID] = @intJobsID 
 
 
EXEC sp_mapGetDBRegValue @intEmployersID, @intJobsID, 'Max_Term_Percent', @varMaxTermPct OUTPUT 
 
 
IF CAST((@intTotalTrmEmp*1.0 / @intTotalEmp*1.0) * 100 AS int) >= CAST(@varMaxTermPct AS int) 
 BEGIN 
  SET @varLogMsg = 'Number of Term records exceed specified limit of ' + @varMaxTermPct + ' Percent.' 
 
  SET @intError = 99 
 
  GOTO ERRORHANDLER 
 END 
 
 
SET @varLogMsg = 'Set HireDate, AddressChangeDate, ClassDate, & LocationChangeDate for non NH & Rehire.' 
 
/****************************************************************** 
  Campus Hire Date, Campus Address Change Date, Campus Class Date 
  and Campus Location Change Date will be set to Sprint 355 Byte 
  Eligibility Date (position 161-168) for new hires and rehires. 
  Campus Adjusted Hire Date will be set to Sprint/Nextel 355 Byte 
  Employment Date (position 85-92). 
*******************************************************************/ 
UPDATE PM 
SET  [AddressChangeDate]  = CONVERT(varchar, PC.[AddressChangeDate], 101), 
  [ClassDate]    = CONVERT(varchar, PC.[ClassDate], 101), 
  [LocationChangeDate] = CONVERT(varchar, PC.[LocationChangeDate], 101) 
  -- [HireDate]     =  CONVERT(varchar, PC.[HireDate], 101)   -- Removed Per QC 92402 (TAB) 
FROM Persons50 AS PM 
  INNER JOIN PersonsCampus AS PC ON  PC.[mapJobsID]   = PM.[mapJobsID] 
          AND PC.[PersonsID]    =  ISNULL(PM.[CampusPersonsID], 0) 
          AND PC.[eePersonStatusID] = PM.[eePersonStatusID] 
WHERE PM.[mapJobsID] = @intJobsID 
 
 
IF @@ERROR != 0 
 BEGIN 
  SET @intError = 99 
 
  GOTO ERRORHANDLER 
 END 
 
 
SET @varLogMsg = 'ClassDate for eeClassID changed.' 
 
/****************************************************************** 
  Campus will compare the Class id and address in the file with 
  what is in the Campus Database and if different, Campus will 
  set Class Change Date and/or Address change date to the greater 
  of the Campus Hire date or file date. 
*******************************************************************/ 
 
--TD #2021 
UPDATE PM 
--SET  [ClassDate] = CONVERT(varchar, [dbo].[mapMaxDate](PC.[HireDate], GETDATE()), 101) 
SET  [ClassDate] = CONVERT(varchar, PC.[HireDate], 101) 
 
FROM Persons50 AS PM 
  INNER JOIN PersonsCampus AS PC ON  PC.[mapJobsID] = PM.[mapJobsID] 
          AND PC.[PersonsID]  =  ISNULL(PM.[CampusPersonsID], 0) 
          AND PC.[eeClassID]  !=  PM.[eeClassID] 
WHERE PM.[mapJobsID] = @intJobsID 
 
 
IF @@ERROR != 0 
 BEGIN 
  SET @intError = 99 
 
  GOTO ERRORHANDLER 
END 
 
 
SET @varLogMsg = 'AddressChangeDate for Zip changed.' 
 
UPDATE PM 
SET  [AddressChangeDate] = CONVERT(varchar, [dbo].[mapMaxDate](PC.[HireDate], GETDATE()), 101) 
FROM Persons50 AS PM 
  INNER JOIN PersonsCampus AS PC ON  PC.[mapJobsID] = PM.[mapJobsID] 
          AND PC.[PersonsID]  =  ISNULL(PM.[CampusPersonsID], 0) 
          AND PC.[Zip]   !=  PM.[Zip] 
WHERE PM.[mapJobsID] = @intJobsID 
 
 
IF @@ERROR != 0 
 BEGIN 
  SET @intError = 99 
 
  GOTO ERRORHANDLER 
 END 
 
 
SET @varLogMsg = 'Employee terminated in Campus.' 
 
/****************************************************************** 
  If the employee is present in the file and has a ‘Terminated’ 
  status in Campus then update the employee status from 
  ‘Terminated’ to ‘Active’.  Update Campus’ Adjust Hire Date 
  to the file’s Employment Date (position 85-92). Update 
  Campus’ Termination Date to null.  Update this based on 
  transfer logic as applicable. 
*******************************************************************/ 
UPDATE PM 
SET  [AdjustedHireDate]  =  LEFT(DI.[Employmentdate], 2) + '/' + 
        SUBSTRING(DI.[Employmentdate], 3, 2) + '/' + 
        RIGHT(DI.[Employmentdate], 4), 
  [TerminationDate] = NULL 
FROM Persons50 AS PM 
  INNER JOIN PersonsCampus AS PC    ON  PC.[mapJobsID]   = PM.[mapJobsID] 
             AND PC.[PersonsID]    =  ISNULL(PM.[CampusPersonsID], 0) 
             AND PC.[eePersonStatusID]  =  1 
  INNER JOIN DataInSprintH02Employee AS DI ON DI.[mapJobsID]   = PM.[mapJobsID] 
             AND DI.[EmployeeSSN]  = REPLACE(PM.[SSN], '-', '') 
WHERE PM.[mapJobsID] = @intJobsID 
AND  PM.[eePersonStatusID] != 1 
 
 
IF @@ERROR != 0 
 BEGIN 
  SET @intError = 99 
 
  GOTO ERRORHANDLER 
 END 
 
 
SET @varLogMsg = 'Set ClassDate of non change ClassID records.' 
 
/****************************************************************** 
  Set ClassDate of non change ClassID records to Campus value 
  Do not touch the new hires and rehires 
*******************************************************************/ 
UPDATE PM 
SET  [ClassDate]  =  CONVERT(varchar, PC.[ClassDate], 101) 
FROM Persons50 AS PM 
  INNER JOIN PersonsCampus AS PC ON  PC.[mapJobsID]   = PM.[mapJobsID] 
          AND PC.[PersonsID]    =  ISNULL(PM.[CampusPersonsID], 0) 
          AND PC.[eeClassID]    =  PM.[eeClassID] 
          AND PC.[eePersonStatusID] =  PM.[eePersonStatusID] 
WHERE PM.[mapJobsID] = @intJobsID 
 
 
IF @@ERROR != 0 
 BEGIN 
  SET @intError = 99 
 
  GOTO ERRORHANDLER 
 END 
 
 
SET @varLogMsg = 'Set AddressChangeDate of non change address records.' 
 
/****************************************************************** 
  Set AddressChangeDate of non change address records to Campus value 
  Do not touch the new hires and rehires 
*******************************************************************/ 
UPDATE PM 
SET  [AddressChangeDate] = CONVERT(varchar, PC.[AddressChangeDate], 101) 
FROM Persons50 AS PM 
  INNER JOIN PersonsCampus AS PC ON  PC.[mapJobsID]   = PM.[mapJobsID] 
          AND PC.[PersonsID]    =  ISNULL(PM.[CampusPersonsID], 0) 
          AND PC.[Zip]     =  PM.[Zip] 
          AND PC.[eePersonStatusID]  =  PM.[eePersonStatusID] 
WHERE PM.[mapJobsID] = @intJobsID 
 
 
IF @@ERROR != 0 
 BEGIN 
  SET @intError = 99 
 
  GOTO ERRORHANDLER 
 END 
 
 
SET @varLogMsg = 'Set InfoField8 of non NH & Rehire records.' 
 
/****************************************************************** 
  Info Field 8 logic: 
  Infofield8 will always be updated for new hires, rehires 
  and/or when there is a change from the current Campus value 
  for that field. If infofield8 changes then the employee will 
  be assigned a new user name for their log on to Campus. 
*******************************************************************/ 
UPDATE PMI 
SET  [InfoField8] = PCI.[InfoField8] 
FROM Persons50 AS PM 
  INNER JOIN PersonsCampus AS PC   ON  PC.[mapJobsID] = PM.[mapJobsID] 
            AND PC.[PersonsID] =  ISNULL(PM.[CampusPersonsID], 0) 
            AND PC.[eePersonStatusID] = PM.[eePersonStatusID] 
  INNER JOIN PersonInfoValue50 AS PMI  ON  PMI.[mapJobsID] = PM.[mapJobsID] 
            AND PMI.[PersonsID] =  PM.[PersonsID] 
  INNER JOIN PersonInfoValueCampus AS PCI ON  PCI.[mapJobsID] = PC.[mapJobsID] 
            AND PCI.[PersonsID] =  PC.[PersonsID] 
            AND PCI.[PersonsID] =  ISNULL(PMI.[CampusPersonsID], 0) 
            AND ISNULL(PCI.[InfoField8], '') = ISNULL(PMI.[InfoField8], '') 
WHERE PM.[mapJobsID] = @intJobsID 
 
 
IF @@ERROR != 0 
 BEGIN 
  SET @intError = 99 
 
  GOTO ERRORHANDLER 
 END 
 
 
SET @varLogMsg = 'Set AddressChangeDate of non change address records.' 
 
/****************************************************************** 
  Set TerminationDate of non change termination status records to Campus value 
  Do not touch the new hires and rehires 
*******************************************************************/ 
UPDATE PM 
SET  [TerminationDate] = CONVERT(varchar, PC.[TerminationDate], 101) 
FROM Persons50 AS PM 
  INNER JOIN PersonsCampus AS PC ON  PC.[mapJobsID]   = PM.[mapJobsID] 
          AND PC.[PersonsID]    =  ISNULL(PM.[CampusPersonsID], 0) 
          AND PC.[eePersonStatusID]  =  PM.[eePersonStatusID] 
WHERE PM.[mapJobsID] = @intJobsID 
AND  PM.[eePersonStatusID] = 1 
 
IF @@ERROR != 0 
 BEGIN 
  SET @intError = 99 
 
  GOTO ERRORHANDLER 
 END 
 
 
SET @varLogMsg = 'Set ChangeFlag for Persons50.' 
 
/****************************************************************** 
  Persons50 
*******************************************************************/ 
UPDATE PM 
SET  [ChangeFlag] = 'P' 
FROM Persons50 AS PM 
  INNER JOIN PersonsCampus AS PC ON PC.[mapJobsID] = PM.[mapJobsID] 
          AND ISNULL(PC.[PersonsID], 0) = ISNULL(PM.[CampusPersonsID], 0) 
          AND  ( 
             PM.[FirstName]       =  PC.[FirstName] AND 
             ISNULL(PM.[MiddleName], '')   =  ISNULL(PC.[MiddleName], '') AND 
             PM.[LastName]      =  PC.[LastName] AND 
             PM.[SSN]       =  PC.[SSN] AND 
             PM.[DateOfBirth]     =  PC.[DateOfBirth] AND 
             PM.[Address]      =  PC.[Address] AND 
             ISNULL(PM.[Address2], '')    =  ISNULL(PC.[Address2], '') AND 
             PM.[City]       =  PC.[City] AND 
             PM.[State]       =  PC.[State] AND 
             PM.[Zip]       =  PC.[Zip] AND 
             ISNULL(PM.[Email], '')     =  ISNULL(PC.[Email], '') AND 
             PM.[eeClassID]      =  PC.[eeClassID] AND 
             PM.[HireDate]      =  PC.[HireDate] AND 
             ISNULL(PM.[AdjustedHireDate], '')  =  ISNULL(PC.[AdjustedHireDate], '') AND 
             PM.[ClassDate]      =  PC.[ClassDate] AND 
             ISNULL(PM.[AddressChangeDate], '')  =  ISNULL(PC.[AddressChangeDate], '') AND 
             ISNULL(PM.[Department], '')   =  ISNULL(PC.[Department], '') AND 
             ISNULL(PM.[eePersonStatusID], 0)  =  ISNULL(PC.[eePersonStatusID], 0) AND 
             ISNULL(PM.[TerminationDate], '')  =  ISNULL(PC.[TerminationDate], '') AND
             ISNULL(PM.[HomePhone],'') = ISNULL(PC.[HomePhone],'') AND						--Added QC#95939
             ISNULL(PM.[Title],'') = ISNULL(PC.[Title],'')									--Added QC#95939
            ) 
WHERE PM.[mapJobsID] = @intJobsID 
AND  PM.[CampusPersonsID] IS NOT NULL 
 
 
IF @@ERROR != 0 
 BEGIN 
  SET @intError = 99 
 
  GOTO ERRORHANDLER 
 END 
 
 
SET @varLogMsg = 'Set ChangeFlag for PersonInfoValue50.' 
 
/****************************************************************** 
  PersonInfoValue50 
*******************************************************************/ 
UPDATE PM 
SET  [ChangeFlag] = 'P' 
FROM PersonInfoValue50 AS PM 
  INNER JOIN PersonInfoValueCampus AS PC ON  PC.[mapJobsID] = PM.[mapJobsID] 
            AND ISNULL(PC.[PersonsID], 0) = ISNULL(PM.[CampusPersonsID], 0) 
WHERE PM.[mapJobsID] = @intJobsID 
AND  PM.[CampusPersonsID] IS NOT NULL 
AND  ( 
   ISNULL(PM.[InfoField1], '') = ISNULL(PC.[InfoField1], '') AND 
   ISNULL(PM.[InfoField2], '') = ISNULL(PC.[InfoField2], '') AND 
   ISNULL(PM.[InfoField3], '') = ISNULL(PC.[InfoField3], '') AND 
   ISNULL(PM.[InfoField4], '') = ISNULL(PC.[InfoField4], '') AND 
   ISNULL(PM.[InfoField5], '') = ISNULL(PC.[InfoField5], '') AND 
   ISNULL(PM.[InfoField6], '') = ISNULL(PC.[InfoField6], '') AND 
   ISNULL(PM.[InfoField7], '') = ISNULL(PC.[InfoField7], '') AND 
   ISNULL(PM.[InfoField8], '') = ISNULL(PC.[InfoField8], '') 
  ) 
 
 
IF @@ERROR != 0 
 BEGIN 
  SET @intError = 99 
 
  GOTO ERRORHANDLER 
 END 
 
 
SET @varLogMsg = 'Set ChangeFlag for PersonOrgDateValue50.' 
 
/****************************************************************** 
  PersonOrgDateValue50 
*******************************************************************/ 
UPDATE PM 
SET  [ChangeFlag] = 'P' 
FROM PersonOrgDateValue50 AS PM 
  INNER JOIN PersonOrgDateValueCampus AS PC ON  PC.[mapJobsID] = PM.[mapJobsID] 
             AND ISNULL(PC.[PersonsID], 0) = ISNULL(PM.[CampusPersonsID], 0) 
             AND ( 
               ISNULL(PM.[OrgDate1], '') = ISNULL(PC.[OrgDate1], '') AND 
               ISNULL(PM.[OrgDate2], '') = ISNULL(PC.[OrgDate2], '') AND 
               ISNULL(PM.[OrgDate3], '') = ISNULL(PC.[OrgDate3], '') AND 
               ISNULL(PM.[OrgDate4], '') = ISNULL(PC.[OrgDate4], '') AND 
               ISNULL(PM.[OrgDate5], '') = ISNULL(PC.[OrgDate5], '') 
              ) 
WHERE PM.[mapJobsID] = @intJobsID 
AND  PM.[CampusPersonsID] IS NOT NULL 
 
 
IF @@ERROR != 0 
 BEGIN 
  SET @intError = 99 
 
  GOTO ERRORHANDLER 
 END 
 
 
SET @varLogMsg = 'Set ChangeFlag for PersonSalaryValue50.' 
 
/****************************************************************** 
  PersonSalaryValue50 
*******************************************************************/ 
UPDATE PM 
SET  [ChangeFlag] = 'P' 
FROM PersonSalaryValue50 AS PM 
  INNER JOIN PersonSalaryValueCampus AS PC ON  PC.[mapJobsID] = PM.[mapJobsID] 
             AND ISNULL(PC.[PersonsID], 0) = ISNULL(PM.[CampusPersonsID], 0) 
             AND ( 
--TD #3586 11/19/2009          ISNULL(PM.[Salary1Value], 0) = ISNULL(PC.[Salary1Value], 0) AND 
			   ISNULL(PM.[Salary1Value], 0) = ISNULL(PC.[Salary1Value], 0) AND  --QC#95939 added back in 
               ISNULL(PM.[Salary2Value], 0) = ISNULL(PC.[Salary2Value], 0) AND 
               ISNULL(PM.[Salary3Value], 0) = ISNULL(PC.[Salary3Value], 0) AND 
               ISNULL(PM.[Salary4Value], 0) = ISNULL(PC.[Salary4Value], 0) AND 
               ISNULL(PM.[Salary5Value], 0) = ISNULL(PC.[Salary5Value], 0) AND 
               ISNULL(PM.[Salary6Value], 0) = ISNULL(PC.[Salary6Value], 0) AND 
               ISNULL(PM.[Salary7Value], 0) = ISNULL(PC.[Salary7Value], 0) 
              ) 
WHERE PM.[mapJobsID] = @intJobsID 
AND  PM.[CampusPersonsID] IS NOT NULL 
 
 
IF @@ERROR != 0 
 BEGIN 
  SET @intError = 99 
 
  GOTO ERRORHANDLER 
 END 
 
 
SET @varLogMsg = 'Set ChangeFlag for PersonAdditionalInfo50.' 
 
/****************************************************************** 
  PersonAdditionalInfo50 
*******************************************************************/ 
UPDATE PM 
SET  [ChangeFlag] = 'P' 
FROM PersonAdditionalInfo50 AS PM 
  INNER JOIN PersonAdditionalInfoCampus AS PC ON  PC.[mapJobsID] = PM.[mapJobsID] 
             AND ISNULL(PC.[PersonsID], 0) = ISNULL(PM.[CampusPersonsID], 0) 
             AND ( 
               ISNULL(PM.[EthnicCode], '')    =  ISNULL(PC.[EthnicCode], '') AND 
               ISNULL(PM.[CitizenshipStatus], '')  =  ISNULL(PC.[CitizenshipStatus], '') AND 
               ISNULL(PM.[HealthRelatedCode], '')  =  ISNULL(PC.[HealthRelatedCode], '') AND 
               ISNULL(PM.[Height], 0)     =  ISNULL(PC.[Height], 0) AND 
               ISNULL(PM.[Weight], 0)     =  ISNULL(PC.[Weight], 0) AND 
               ISNULL(PM.[SameMailingAddressFlag], 0) =  ISNULL(PC.[SameMailingAddressFlag], 0) AND 
               ISNULL(PM.[MailingAddress], '')   =  ISNULL(PC.[MailingAddress], '') AND 
               ISNULL(PM.[MailingAddress1], '')  =  ISNULL(PC.[MailingAddress1], '') AND 
          ISNULL(PM.[MailingCity], '')   =  ISNULL(PC.[MailingCity], '') AND 
               ISNULL(PM.[MailingState], '')   =  ISNULL(PC.[MailingState], '') AND 
               ISNULL(PM.[MailingZip], '')    =  ISNULL(PC.[MailingZip], '') AND 
               ISNULL(PM.[MailingCounty], '')   =  ISNULL(PC.[MailingCounty], '') AND 
               ISNULL(PM.[MailingCountry], '')   =  ISNULL(PC.[MailingCountry], '') 
              ) 
WHERE PM.[mapJobsID] = @intJobsID 
AND  PM.[CampusPersonsID] IS NOT NULL 
 
 
IF @@ERROR != 0 
 BEGIN 
  SET @intError = 99 
 
  GOTO ERRORHANDLER 
 END 
 
 
SET @varLogMsg = 'Set ChangeFlag for PersonOrgValue50.' 
 
/****************************************************************** 
  PersonOrgValue50 
*******************************************************************/ 
UPDATE PM 
SET  [ChangeFlag] = 'P' 
FROM PersonOrgValue50 AS PM 
  INNER JOIN PersonOrgValueCampus AS PC ON  PC.[mapJobsID] = PM.[mapJobsID] 
            AND ISNULL(PC.[PersonsID], 0) = ISNULL(PM.[CampusPersonsID], 0) 
            AND ( 
              ISNULL(PM.[OrgField1ID], 0) = ISNULL(PC.[OrgField1ID], 0) AND 
              ISNULL(PM.[OrgField2ID], 0) = ISNULL(PC.[OrgField2ID], 0) AND 
              ISNULL(PM.[OrgField3ID], 0) = ISNULL(PC.[OrgField3ID], 0) AND 
              ISNULL(PM.[OrgField4ID], 0) = ISNULL(PC.[OrgField4ID], 0) AND 
              ISNULL(PM.[OrgField5ID], 0) = ISNULL(PC.[OrgField5ID], 0) AND 
              ISNULL(PM.[OrgField6ID], 0) = ISNULL(PC.[OrgField6ID], 0) AND 
              ISNULL(PM.[OrgField7ID], 0) = ISNULL(PC.[OrgField7ID], 0) AND 
              ISNULL(PM.[OrgField8ID], 0) = ISNULL(PC.[OrgField8ID], 0) AND 
              ISNULL(PM.[OrgField9ID], 0) = ISNULL(PC.[OrgField9ID], 0) 
             ) 
WHERE PM.[mapJobsID] = @intJobsID 
AND  PM.[CampusPersonsID] IS NOT NULL 
 
 
IF @@ERROR != 0 
 BEGIN 
  SET @intError = 99 
 
  GOTO ERRORHANDLER 
 END 
 
 
SET @varLogMsg = 'Set ChangeFlag of Term record to "S".' 
 
/****************************************************************** 
  Set ChangeFlag of Term record to 'S', 
  otherwise sp_get_MapperPersonsInfo will not process it 
*******************************************************************/ 
UPDATE P 
SET  [ChangeFlag] = 'S' 
FROM Persons50 AS P 
WHERE P.[mapJobsID] = @intJobsID 
AND  ISNULL(P.[ChangeFlag], '') = 'T' 
 
 
IF @@ERROR != 0 
 BEGIN 
  SET  @intError = 99 
  GOTO  ERRORHANDLER 
 END 
 
/****************************************************************** 
  Set InitialUserName 
*******************************************************************/ 
UPDATE P 
SET InitialUserName = P.UserName 
FROM Persons50 P 
WHERE P.UserName IS NOT NULL AND P.InitialUserName IS NULL 
 
 
RETURN 
 
 
ERRORHANDLER: 
 --Get the SP Name 
SELECT @varSPName = OBJECT_NAME(@@PROCID)


 
 -- Store the ERROR Message in the var 
SELECT @varMessage = 
  CASE 
   WHEN @intError = 99 THEN 'Error at ' + @varLogMsg 
   ELSE 'General Error at #' + Cast(@@ERROR as varchar) 
  END 
 
 --This will Raise the ERROR with the SP Name :: ERROR Message Set Above 
 SET @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'') 
 RAISERROR(@varMessage, 16, 1) 
 
 RETURN 

go
dba.stagetodbo
go
