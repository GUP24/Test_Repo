CREATE PROCEDURE stage.sp_TCS_JobLogic_PresenceHealth 
      ( 
       @intEmployersID    as int, 
       @intJobsID      as int, 
       @intLogLoadID  as int, 
       @intTestMode    as int, 
       @intAuditMode    as int, 
       @intTrackChanges as int 
      ) 
 
 
 
 
 
AS 
 
/****************************************************************** 
Purpose : This Proc will run job-specific logic for Presence Health 
 
 
Returns :   None 
 
Authors : P Killalea 12/20/2012 
 
History:  P Killalea 1/17/2013 
   Modified all Coverage records to default their CoverageEffectiveDate to 1/1/2013 if less than this date 
   Modified FMLA1 records to use '9999999999' whenever their HomePhoneNumber was '0000000000' 
 
   g finn - Bug FIX For Determining File Type
 
Notes: 
 
Example: EXECUTE [sp_TCS_JobLogic_PresenceHealth]   @intEmployersID ,@intJobsID  ,3  ,-1  ,0  ,0  ,1 
*******************************************************************/ 
 
DECLARE @intError    int 
DECLARE @varMessage    varchar(255) 
DECLARE @varSPName    varchar(50) 
 
DECLARE @varStoredProc   varchar(200) 
DECLARE @varLogMsg    varchar(500) 
 
 
DECLARE @vcRegValue VARCHAR(255) 
 
 
/* 
 DECLARE @intEmployersID  int 
 DECLARE @intJobsID   int 
 DECLARE @intLogLoadID  int 
 DECLARE @intTestMode  int 
 DECLARE @intAuditMode  int 
 DECLARE @intTrackChanges int 
 
 SET  @intEmployersID  = @intEmployersID 
 SET  @intJobsID    = @intJobsID 
 SET  @intLogLoadID  = -1 
 SET  @intTestMode   = 1 
 SET  @intAuditMode  = 0 
 SET  @intTrackChanges = 0 
*/ 
 
BEGIN TRY 
 
 Set @varSPName = 'sp_TCS_JobLogic_PresenceHealth' 
 
 
 
/****************************************************************** 
  Update Field50 with FileType 
*******************************************************************/ 
 
SET @varLogMsg = 'Update Field50 with FileType' 
 
Update DI 
 
SET 
DI.Field50 = CASE 
    WHEN LL.[FileName] LIKE '%Resurrection%' THEN 'Resurrection' 
    WHEN LL.[FileName] LIKE '%Provenaunum%'  THEN 'Provena' 
    WHEN LL.[FileName] LIKE '%Disability%'  THEN 'UnumDisability' 
 END 
FROM DataInGeneric DI 
INNER JOIN mapFileLoadLog LL ON LL.mapFileLoadLogID = DI.MAPFILELOADLOGID 
WHERE DI.mapJobsID = @intJobsID 
 
 
EXEC sp_dp_LogDataProcessorState @intJobsID,@intLogLoadID,0,@varStoredProc,@varLogMsg 
 
 
/****************************************************************** 
  Insert into DataOutTCSHeader 
*******************************************************************/ 
 
SET @varLogMsg = 'Insert into DataOutTCSHeader' 
 
INSERT INTO DataOutTCSHeader 
(mapEmployersID 
,mapJobsID 
,RecordType 
,ProcessDateTime 
,CustomerNumber 
,CustomerName 
,EnrollmentType 
,Filler6) 
 
(SELECT DISTINCT 
@intEmployersID, --Client 
@intJobsID, --JobID 
'01', --RecordType 
REPLACE(REPLACE(CONVERT(VARCHAR(50), GETDATE() ,121) ,' ','-'),':','.') + '000', 
'330949246', --Customer Number 
'Presence Health', --CustomerName 
'1', --EnrollmentType 
NULL --Filler 
) 
 
EXEC sp_dp_LogDataProcessorState @intJobsID,@intLogLoadID,0,@varStoredProc,@varLogMsg 
 
 
/****************************************************************** 
  Insert into DataOutTCSDemo with Resurection data 
*******************************************************************/ 
 
SET @varLogMsg = 'Insert into DataOutTCSDemo with Resurection data' 
 
INSERT INTO DataOutTCSDemo 
(mapEmployersID 
,mapJobsID 
,RecordType 
,CustomerNumber 
,EmployeeID 
,EmployeeIDType 
,EmployeeFirstName 
,EmployeeMiddleName 
,EmployeeLastName 
,StreetAddress1 
,StreetAddress2 
,StreetAddress3 
,City 
,ResidenceStateProvince 
,PostalCode 
,CountryCode 
,WorkStateProvince 
,DateofBirth 
,Gender 
,MaritalStatus 
,Occupation 
,HireDate 
,EmploymentTerminationDate 
,EmploymentStatus 
,WeeklyScheduledWorkHours 
,DateofLastSalaryChange 
,AccommodatesRestrictions 
,SickPayHours 
,EmployeeTaxpayerID 
,OriginalHireDate 
,Filler29) 
 
(SELECT DISTINCT 
@intEmployersID, --Client 
@intJobsID, --JobID 
'02', --RecordType 
'330949246', --Customer Number 
Field1, --EEID 
'EEID', --EE ID Type 
Field3, --First Name 
Field4, --Middle Name 
Field5, --Last Name 
Field6, --Address1 
Field7, --Address2 
NULL, --Address3 
Field8, --City 
Field9, --State 
REPLACE(Field10,'-',''), --Post Code 
'US', --Country Code 
Field12, --Work State 
Field13, --Date of Birth 
Field14, --Gender 
CASE Field15 
 
 WHEN 'S' THEN 'SGL' 
 WHEN 'M' THEN 'MAR' 
 WHEN 'D' THEN 'DIV' 
 WHEN 'W' THEN 'WID' 
 ELSE 'UNK' 
END, --Marital Status 
Field16, --Occupation 
Field17, --Hire Date 
Field18, --Employment Termination Date 
Field19, --Employement Status 
RIGHT('00000'+REPLACE(CAST(Field20 AS DECIMAL(5,2)),'.',''),5), --Weekly Work Hours 
Field21, --Date of last Salary Change 
'Y', --Accomodates Restrictions 
'000000', --Sick Pay Hours 
Field2, --Employee Tax Payer ID (SSN) 
Field22, --Original Hire Date 
NULL --Filler 
 
FROM DATAInGeneric where Field50 = 'Resurrection'   AND mapJobsID=@intJobsID 
) 
 
EXEC sp_dp_LogDataProcessorState @intJobsID,@intLogLoadID,0,@varStoredProc,@varLogMsg 
 
 
/****************************************************************** 
  Insert into DataOutTCSDemo with Provena data 
*******************************************************************/ 
 
SET @varLogMsg = 'Insert into DataOutTCSDemo with Provena data' 
 
INSERT INTO DataOutTCSDemo 
(mapEmployersID 
,mapJobsID 
,RecordType 
,CustomerNumber 
,EmployeeID 
,EmployeeIDType 
,EmployeeFirstName 
,EmployeeMiddleName 
,EmployeeLastName 
,StreetAddress1 
,StreetAddress2 
,StreetAddress3 
,City 
,ResidenceStateProvince 
,PostalCode 
,CountryCode 
,WorkStateProvince 
,DateofBirth 
,Gender 
,MaritalStatus 
,Occupation 
,HireDate 
,EmploymentTerminationDate 
,EmploymentStatus 
,WeeklyScheduledWorkHours 
,DateofLastSalaryChange 
,AccommodatesRestrictions 
,SickPayHours 
,EmployeeTaxpayerID 
,OriginalHireDate 
,Filler29) 
 
(SELECT DISTINCT 
@intEmployersID, --Client 
@intJobsID, --JobID 
'02', --RecordType 
'330949246', --Customer Number 
Field2, --EEID 
'EEID', --EE ID Type 
Field4, --First Name 
Field5, --Middle Name 
Field6, --Last Name 
Field7, --Address1 
Field8, --Address2 
NULL, --Address3 
Field9, --City 
Field10, --State 
REPLACE(Field11,'-',''), --Post Code 
'US', --Country Code 
Field12, --Work State 
CONVERT(VARCHAR(20),CAST(Field13 AS DATETIME) ,101), --Date of Birth 
Field14, --Gender 
CASE Field15 
 
 WHEN 'S' THEN 'SGL' 
 WHEN 'M' THEN 'MAR' 
 WHEN 'D' THEN 'DIV' 
 WHEN 'W' THEN 'WID' 
 ELSE 'UNK' 
END, --Marital Status 
Field16, --Occupation 
CONVERT(VARCHAR(20),CAST(Field17 AS DATETIME) ,101), --Hire Date 
CONVERT(VARCHAR(20),CAST(Field18 AS DATETIME) ,101), --Employment Termination Date 
'ACT', --Employement Status 
RIGHT('00000'+REPLACE(CAST(Field19 AS DECIMAL(5,2)),'.',''),5), --Weekly Work Hours 
CONVERT(VARCHAR(20),CAST(Field20 AS DATETIME) ,101), --Date of last Salary Change 
'Y', --Accomodates Restrictions 
RIGHT('000000'+REPLACE(CAST(Field31 AS DECIMAL(6,2)),'.',''),6), --Sick Pay Hours 
Field3, --Employee Tax Payer ID (SSN) 
CONVERT(VARCHAR(20),CAST(Field29 AS DATETIME) ,101), --Original Hire Date 
NULL --Filler 
 
FROM DATAInGeneric where Field50 = 'Provena'   AND mapJobsID=@intJobsID  AND Field1 = '330949246' 
) 

EXEC sp_dp_LogDataProcessorState @intJobsID,@intLogLoadID,0,@varStoredProc,@varLogMsg 
 
 
 
/*********************************************************************** 
  Insert into DataOutTCSCoverage with Resurection data - STD  First then LTD 
************************************************************************/ 
 
SET @varLogMsg = 'Insert into DataOutTCSCoverage with Resurection data' 
 
INSERT INTO DataOutTCSCoverage 
(mapEmployersID 
,mapJobsID 
,RecordType 
,CustomerNumber 
,EmployeeID 
,Product 
,Policy 
,Division 
,PolicyEligibilityGroupClass 
,Choice 
,EffectiveDateofEmployeeCoverage 
,CoverageTerminationDate 
,Earnings 
,EarningsPeriod 
,EmployeePostTaxContribution 
) 
 
( 
 
/* STD Division Record  */ 
 
 
SELECT DISTINCT 
@intEmployersID, 
@intJobsID, 
'03', 
'330949246', 
Field1, 
'0469', --Product 
'00211162', --Policy 
RIGHT('0000' + Field28,4), --Division 
Field29 , --PolicyEligibilityGroupClass 
'01', --Choice 
CASE  --EffectiveDateofEmployeeCoverage 
WHEN CAST(Field30 AS DATETIME) < CAST('1/1/2013' AS DATETIME) THEN CONVERT(VARCHAR(20),CAST('1/1/2013' AS DATETIME) ,101) ELSE CONVERT(VARCHAR(20),CAST(Field30 AS DATETIME) ,101) END, 
CONVERT(VARCHAR(20),CAST(Field31 AS DATETIME) ,101), --Coverage Termination Date 
RIGHT('00000000' + LTRIM(STR((CAST(REPLACE(Field36,',','') AS DECIMAL(9,2))/52)*100)),8), --Earnings 
'WK', --EarningsPeriod 
'000000' --EmployeePostTaxContribution 
 
FROM DATAInGeneric 
WHERE 
Field50 = 'Resurrection' 
AND (Field28 IS NOT NULL) 
AND mapJobsID = @intJobsID 
 
UNION 
 
 
/* STD Voluntary Division Records  */ 
 
SELECT DISTINCT 
@intEmployersID, 
@intJobsID, 
'03', 
'330949246', 
Field1, 
'0031', --Product 
'00211163', --Policy 
RIGHT('0000' + Field32,4) , --Division 
Field33, --PolicyEligibilityGroupClass 
'01', --Choice 
CASE --EffectiveDateofEmployeeCoverage 
WHEN CAST(Field34 AS DATETIME) < CAST('1/1/2013' AS DATETIME) THEN CONVERT(VARCHAR(20),CAST('1/1/2013' AS DATETIME) ,101) ELSE CONVERT(VARCHAR(20),CAST(Field34 AS DATETIME) ,101) END, 
CONVERT(VARCHAR(20),CAST(Field35 AS DATETIME) ,101) , --Coverage Termination Date 
RIGHT('00000000' + LTRIM(STR((CAST(REPLACE(Field36,',','') AS DECIMAL(9,2))/52)*100)),8), --Earnings 
'WK', --EarningsPeriod 
'100000'  --EmployeePostTaxContribution 
 
FROM DATAInGeneric 
WHERE 
Field50 = 'Resurrection' 
AND Field32 IS NOT NULL AND Field33 IN ('001','002','003') 
AND mapJobsID = @intJobsID 
 
 
 
UNION 
 
 
/* STD Voluntary Division Records  */ 
 
SELECT DISTINCT 
@intEmployersID, 
@intJobsID, 
'03', 
'330949246', 
Field1, 
'0469', --Product 
'00211162', --Policy 
RIGHT('0000' + Field32,4) , --Division 
Field33, --PolicyEligibilityGroupClass 
'01', --Choice 
CASE --EffectiveDateofEmployeeCoverage 
WHEN CAST(Field34 AS DATETIME) < CAST('1/1/2013' AS DATETIME) THEN CONVERT(VARCHAR(20),CAST('1/1/2013' AS DATETIME) ,101) ELSE CONVERT(VARCHAR(20),CAST(Field34 AS DATETIME) ,101) END, 
CONVERT(VARCHAR(20),CAST(Field35 AS DATETIME) ,101) , --Coverage Termination Date 
RIGHT('00000000' + LTRIM(STR((CAST(REPLACE(Field36,',','') AS DECIMAL(9,2))/52)*100)),8), --Earnings 
'WK', --EarningsPeriod 
'000000'  --EmployeePostTaxContribution 
 
FROM DATAInGeneric 
WHERE 
Field50 = 'Resurrection' 
AND Field32 IS NOT NULL 
AND Field33 IN ('001','003') 
AND mapJobsID = @intJobsID 
 
 
UNION 
 
 
/* LTD Division Record  */ 
 
 
SELECT DISTINCT 
@intEmployersID, 
@intJobsID, 
'03', 
'330949246', 
Field1, 
'0015', --Product 
'00211164', --Policy 
RIGHT('0000' + Field23,4), --Division 
Field24, --PolicyEligibilityGroupClass 
Field25, --Choice 
CASE WHEN CAST(Field26 AS DATETIME) < CAST('1/1/2013' AS DATETIME) THEN CONVERT(VARCHAR(20),CAST('1/1/2013' AS DATETIME) ,101) ELSE CONVERT(VARCHAR(20),CAST(Field26 AS DATETIME) ,101) END, --EffectiveDateofEmployeeCoverage 

 
 
 
 
CONVERT(VARCHAR(20),CAST(Field27 AS DATETIME) ,101), --CoverageTerminationDate 
RIGHT('00000000' + LTRIM(STR((CAST(REPLACE(Field36,',','') AS DECIMAL(9,2))/12)*100)),8), --Earnings 
'MO', --EarningsPeriod 
Field38 --EmployeePostTaxContribution 
 
FROM DATAInGeneric 
 
WHERE 
Field50 = 'Resurrection'  AND Field23 IS NOT NULL AND mapJobsID = @intJobsID 
 
) 
 
 
/*********************************************************************** 
  Insert into DataOutTCSCoverage with Provena data - STD  First then LTD 
************************************************************************/ 
 
SET @varLogMsg = 'Insert into DataOutTCSCoverage with Provena data' 
 
INSERT INTO DataOutTCSCoverage 
(mapEmployersID 
,mapJobsID 
,RecordType 
,CustomerNumber 
,EmployeeID 
,Product 
,Policy 
,Division 
,PolicyEligibilityGroupClass 
,Choice 
,EffectiveDateofEmployeeCoverage 
,CoverageTerminationDate 
,Earnings 
,EarningsPeriod 
,EmployeePostTaxContribution 
) 
 
( 
-- 0469 Policy 
SELECT DISTINCT 
@intEmployersID, 
@intJobsID, 
'03', 
'330949246', 
Prov.Field2, 
'0469', --Product 
'00211162', --Policy 
RIGHT('0000' + WORK.Field35,4), --Division 
CASE  --PolicyEligibilityGroupClass 
 WHEN WORK.Field36='FT' THEN '001' 
 WHEN WORK.Field36='PNO' THEN '003' 
END, 
'01', --Choice 
CASE WHEN CAST(WORK.Field33 AS DATETIME) < CAST('1/1/2013' AS DATETIME) THEN CONVERT(VARCHAR(20),CAST('1/1/2013' AS DATETIME) ,101) ELSE CONVERT(VARCHAR(20),CAST(WORK.Field33 AS DATETIME) ,101) END, --EffectiveDateofEmployeeCoverage 

 
 
 
 
 
 
 
CONVERT(VARCHAR(20),CAST(WORK.Field38 AS DATETIME) ,101), 
RIGHT('00000000' + LTRIM(STR((CAST(REPLACE(WORK.Field24,',','') AS DECIMAL(9,2))/52)*100)),8), --Earnings 
'WK', --EarningsPeriod 
'000000' --EmployeePostTaxContribution 
 
 
FROM DATAInGeneric PROV 
INNER JOIN  DATAInGeneric WORK ON WORK.Field1=PROV.Field3 
WHERE 
PROV.Field50 = 'Provena' 
AND 
PROV.mapJobsID = @intJobsID 
AND 
WORK.Field50 = 'UnumDisability' 
AND 
((WORK.Field37='01') OR  (WORK.Field37='02' AND  WORK.Field36 IN ('FT','PNO'))) 
AND 
WORK.mapJobsID = @intJobsID 
AND 
PROV.Field1 = '330949246' 
 
 
 
 
UNION 
 
 
SELECT DISTINCT 
@intEmployersID, 
@intJobsID, 
'03', 
'330949246', 
Prov.Field2, 
'0031', --Product 
'00211163' , --Policy 
RIGHT('0000' + WORK.Field35,4), --Division 
CASE      --PolicyEligibilityGroupClass 
WHEN WORK.Field36='FT' THEN '001' 
WHEN WORK.Field36='PT' THEN '002' 
WHEN WORK.Field36='PNO' THEN '003' 
END, 
'01', --Choice 
CASE WHEN CAST(WORK.Field33 AS DATETIME) < CAST('1/1/2013' AS DATETIME) THEN CONVERT(VARCHAR(20),CAST('1/1/2013' AS DATETIME) ,101) ELSE CONVERT(VARCHAR(20),CAST(WORK.Field33 AS DATETIME) ,101) END, --EffectiveDateofEmployeeCoverage 

 
 
 
 
 
 
 
CONVERT(VARCHAR(20),CAST(WORK.Field38 AS DATETIME) ,101), 
RIGHT('00000000' + LTRIM(STR((CAST(REPLACE(WORK.Field24,',','') AS DECIMAL(9,2))/52)*100)),8), --Earnings 
'WK', --EarningsPeriod 
'100000' --EmployeePostTaxContribution 
 
 
FROM DATAInGeneric PROV 
INNER JOIN  DATAInGeneric WORK ON WORK.Field1=PROV.Field3 
WHERE 
PROV.Field50 = 'Provena'  AND PROV.mapJobsID = @intJobsID 
AND 
WORK.Field50 = 'UnumDisability' AND WORK.Field37 ='02' AND WORK.mapJobsID = @intJobsID   AND PROV.Field1 = '330949246' 
 
 
 
 
UNION 
 
 
 
SELECT DISTINCT 
@intEmployersID, 
@intJobsID, 
'03', 
'330949246', 
Prov.Field2, 
'0015', --Product 
'00211164', --Policy 
RIGHT('0000' + WORK.Field29,4), --Division 
CASE --PolicyEligibilityGroupClass 
WHEN WORK.Field30='FT' THEN '001' 
WHEN WORK.Field30='PT' THEN '002' 
WHEN WORK.Field30='PNO' THEN '003' 
END, 
WORK.Field31, --Choice 
CASE WHEN CAST(WORK.Field27 AS DATETIME) < CAST('1/1/2013' AS DATETIME) THEN CONVERT(VARCHAR(20),CAST('1/1/2013' AS DATETIME) ,101) ELSE CONVERT(VARCHAR(20),CAST(WORK.Field27 AS DATETIME) ,101)END, --EffectiveDateofEmployeeCoverage 
 
 
 
 
 
 
 
CONVERT(VARCHAR(20),CAST(WORK.Field32 AS DATETIME) ,101), --CoverageTerminationDate 
RIGHT('00000000' + LTRIM(STR((CAST(REPLACE(WORK.Field24,',','') AS DECIMAL(9,2))/12)*100)),8), --Earnings 
'MO', --EarningsPeriod 
WORK.Field26 --EmployeePostTaxContribution 
 
 
FROM DATAInGeneric PROV 
INNER JOIN  DATAInGeneric WORK ON WORK.Field1=PROV.Field3 
WHERE 
PROV.Field50 = 'Provena'  AND PROV.mapJobsID = @intJobsID 
AND 
WORK.Field50 = 'UnumDisability' AND WORK.Field29 IS NOT NULL AND WORK.mapJobsID = @intJobsID  AND PROV.Field1 = '330949246' 
 
 
) 
 
 
/****************************************************************** 
  Insert into DataOutTCSFMLA1 with Resurection data 
*******************************************************************/ 
 
SET @varLogMsg = 'Insert into DataOutTCSFMLA1 with Resurection data' 
 
INSERT INTO DataOutTCSFMLA1 
(mapEmployersID 
,mapJobsID 
,RecordType 
,CustomerNumber 
,EmployeeID 
,EmployeeHomePhone 
,EmployeeWorkPhone 
,EmployeeWorkPhoneExtension 
,EmployeeHomeEmail 
,EmployeeWorkEmail 
,EmployeeWorkMailStreetAddress1 
,EmployeeWorkMailStreetAddress2 
,Filler11) 
 
(SELECT DISTINCT 
@intEmployersID, --mapEmployersID 
@intJobsID, --mapJobsID 
'05', --RecordType 
'330949246', --CustomerNumber 
Field1, --EmployeeID 
CASE WHEN Field40 = '0000000000' THEN '9999999999' WHEN (LEN(Field40) =10 AND ISNUMERIC(Field40)=1) THEN Field40 ELSE '9999999999' END, --EmployeeHomePhone 
Field41, --EmployeeWorkPhone 
NULL, --EmployeeWorkPhoneExtension 
NULL, --EmployeeHomeEmail 
NULL, --EmployeeWorkEmail 
NULL, --EmployeeWorkMailStreetAddress1 
NULL, --EmployeeWorkMailStreetAddress2 
NULL --Filler11 
 
FROM DATAInGeneric where Field50 = 'Resurrection'  AND mapJobsID = @intJobsID 
) 
 
EXEC sp_dp_LogDataProcessorState @intJobsID,@intLogLoadID,0,@varStoredProc,@varLogMsg 
 
 
 
 
 
 
 /****************************************************************** 
  Insert into DataOutTCSFMLA1  - Data From Provena 
*******************************************************************/ 
 
SET @varLogMsg = 'Insert into DataOutTCSFMLA1 with Provena data' 
 
INSERT INTO DataOutTCSFMLA1 
( 
 [mapEmployersID], 
 [mapJobsID], 
 [mapFileLoadLogID], 
 [RecordType], 
 [CustomerNumber], 
 [EmployeeID], 
 [EmployeeHomePhone], 
 [EmployeeWorkPhone], 
 [EmployeeHomeEmail] 
 
) 
( 
SELECT 
 @intEmployersID, 
 @intJobsID, 
 @intLogLoadID, 
 '05', 
 Field1, 
 Field2, 
CASE WHEN Field21 = '0000000000' THEN '9999999999' WHEN (LEN(Field21) =10 AND ISNUMERIC(Field21)=1) THEN Field21 ELSE '9999999999' END, --EmployeeHomePhone 
 '9999999999', 
 Field30 
 
FROM DataInGeneric  WHERE Field50 = 'Provena' AND mapJobsID = @intJobsID   AND Field1 = '330949246' 
 
) 
 
EXEC sp_dp_LogDataProcessorState @intJobsID,@intLogLoadID,0,@varStoredProc,@varLogMsg 
 
 
 
 
/****************************************************************** 
  Insert into DataOutTCSFMLA2 with Resurection data 
*******************************************************************/ 
 
SET @varLogMsg = 'Insert into DataOutTCSFMLA2 with Resurection data' 
 
INSERT INTO DataOutTCSFMLA2 
(mapEmployersID 
,mapJobsID 
,RecordType 
,CustomerNumber 
,EmployeeID 
,EmployeeWorkMailStreetAddress3 
,EmployeeWorkCity 
,EmployeeWorkPostalCode 
,ManagerFirstName 
,ManagerMiddleName 
,ManagerLastName 
,ManagerEmail 
,ManagerPhone 
,HoursWorkedInPast12Months 
,SalaryorHourlyWageIndicator 
,WorkOnSunday 
,WorkOnMonday 
,WorkOnTuesday 
,WorkOnWednesday 
,WorkOnThursday 
,WorkOnFriday 
,WorkOnSaturday 
,DoDaysOffChangeDuringLeave 
,EmployeeJobTitle 
,OfficeName 
,ReportingGroup 
,KeyEmployee 
,Filler26) 
 
(SELECT DISTINCT 
@intEmployersID, --mapEmployersID 
@intJobsID, --mapJobsID 
'06', --RecordType 
'330949246', --CustomerNumber 
Field1, --EmployeeID 
NULL, --EmployeeWorkMailStreetAddress3 
NULL, --EmployeeWorkCity 
NULL, --EmployeeWorkPostalCode 
NULL, --ManagerFirstName 
NULL, --ManagerMiddleName 
NULL, --ManagerLastName 
NULL, --ManagerEmail 
'9999999999', --ManagerPhone 
'125000', --HoursWorkedInPast12Months 
CASE Field43 
 WHEN 'H' THEN 'H' 
 WHEN 'S' THEN 'S' 
 ELSE 'H' 
END, --SalaryorHourlyWageIndicator 
'N', --WorkOnSunday 
'N', --WorkOnMonday 
'N', --WorkOnTuesday 
'N', --WorkOnWednesday 
'N', --WorkOnThursday 
'N', --WorkOnFriday 
'N', --WorkOnSaturday 
'Y', --DoDaysOffChangeDuringLeave 
Field16, --EmployeeJobTitle 
'Presence Health', --OfficeName 
ISNULL(RIGHT('000000'+Field45,6),'099999'), --ReportingGroup 
NULL, --KeyEmployee 
NULL --Filler26 
 
FROM DATAInGeneric where Field50 = 'Resurrection' AND mapJobsID = @intJobsID 
) 
 
EXEC sp_dp_LogDataProcessorState @intJobsID,@intLogLoadID,0,@varStoredProc,@varLogMsg 
 
 
 
 
/****************************************************************** 
  Insert into DataOutTCSFMLA2  - Data From Provena 
*******************************************************************/ 
 
SET @varLogMsg = 'Insert into DataOutTCSFMLA2 with Provena data' 
 
INSERT INTO DataOutTCSFMLA2 
  ( 
 [mapEmployersID], 
 [mapJobsID], 
 [mapFileLoadLogID], 
 [RecordType], 
 [CustomerNumber], 
 [EmployeeID], 
 [EmployeeWorkCity], 
 [EmployeeWorkPostalCode], 
 [ManagerFirstName], 
 [ManagerMiddleName], 
 [ManagerLastName], 
 [ManagerEmail], 
 [ManagerPhone], 
 [HoursWorkedInPast12Months], 
 [SalaryorHourlyWageIndicator], 
 [WorkOnSunday], 
 [WorkOnMonday], 
 [WorkOnTuesday], 
 [WorkOnWednesday], 
 [WorkOnThursday], 
 [WorkOnFriday], 
 [WorkOnSaturday], 
 [DoDaysOffChangeDuringLeave], 
 [EmployeeJobTitle], 
 [OfficeName], 
 [ReportingGroup], 
 [KeyEmployee] 
) 
( 
SELECT 
 @intEmployersID, 
 @intJobsID, 
 @intLogLoadID, 
 '06', 
 Field1, 
 Field2, 
 NULL, 
 NULL, 
 Field22, 
 Field23, 
 Field24, 
 Field25, 
 '9999999999', 
RIGHT('000000'+REPLACE(ROUND(CAST(Field26 AS DECIMAL(12,2)),0),'.',''),6), --Hours Worked in the Past 12 months 
 Field27, 
 'N', 
 'N', 
 'N', 
 'N', 
 'N', 
 'N', 
 'N', 
 'Y', 
 Field16, 
 'Presence Health', 
 RIGHT('000000'+Field28,6), 
 NULL 
 
FROM DataInGeneric  WHERE Field50 = 'Provena' AND mapJobsID = @intJobsID AND Field1 = '330949246' 
 
 
) 
 
EXEC sp_dp_LogDataProcessorState @intJobsID,@intLogLoadID,0,@varStoredProc,@varLogMsg 
 
 
 
 
 
 
/****************************************************************** 
  Insert into DataOutTCSTrailer 
*******************************************************************/ 
 
 
SET @varLogMsg = 'Insert into DataOutTCSTrailer' 
 
INSERT INTO DataOutTCSTrailer 
( 
 mapEmployersID, 
 mapJobsID, 
 mapFileLoadLogID, 
 RecordType, 
 CustomerNumber 
) 
VALUES 
( 
 @intEmployersID, 
 @intJobsID, 
 @intLogLoadID, 
 '99', 
'330949246' 
) 
 
 
EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR 
 
 
/***************************************************************************** 
 Update Trailer Record Counts 
******************************************************************************/ 
 
SET @varLogMsg = 'Update Trailer Record Counts' 
 
EXEC sp_TCS_Update_TrailerCounts @intEmployersID, @intJobsID, @intLogLoadID 
 
EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR 
 
 
END TRY 
 
BEGIN CATCH 
 --Get the SP Name 
   SELECT @varSPName = OBJECT_NAME(@@PROCID) 
 
   -- Store the Error Message in the var 
   SELECT @varMessage = 'Error Number is:' + + Cast(ERROR_NUMBER()  as varchar) + ';Error Message is: ' + ERROR_MESSAGE() + ';Error At Line:' + Cast(ERROR_LINE()  as varchar) 

 
 
 
 
 
 
 
 
 
 
 
 
   --This will Raise the Error with the SP Name :: Error Message Set Above 
   SET @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'') 
 
   /************************************************************************* 
    Log Error and Conclude Job Logging to mapDataProcessorMonitor 
   *************************************************************************/ 
   EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, 'Error', @varMessage, 0 ,0 
 
 
   RAISERROR(@varMessage, 16, 1) 
 
   END CATCH; 

go
dba.stagetodbo
go
