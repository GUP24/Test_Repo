CREATE PROCEDURE stage.sp_JobLogic_TCS_CocaCola 
 ( 
  @intClientID    as int, 
  @intJobID      as int, 
  @intSystemID  as int, 
  @intLogLoadID    as int, 
  @intTestMode    as int, 
  @intAuditMode    as int 
 ) 
 
AS 
 
/****************************************************************** 
Purpose : Insert Input data to DataIO tables 
   Update ADP HoursWorkedInPast12Months 
 
Inputs  :   ClientID 
   JobID 
   LoadLogID 
   TestMode 
   AuditMode 
   TrackChanges 
 
Returns :   None 
 
Authors : Patrick Killalea   04/18/2012 
 
History : Jay Buckley 5/1/2014
		added code for new VEB file.
		  Jay Buckley 5/20/14
		  modified to remove header, if present, from VEB file.
 
Notes : 
 
*******************************************************************/ 
 
DECLARE @intError    int 
DECLARE @varMessage    varchar(255) 
DECLARE @varSPName    varchar(50) 
 
DECLARE @varStoredProc   varchar(200) 
DECLARE @varLogMsg    varchar(200) 
 
BEGIN TRY 
SET @varStoredProc = 'sp_JobLogic_TCS_CocaCola' 
 
 
BEGIN 
 
 
SET NOCOUNT ON 
 
/**************************************** 
Job Logic - Data insert 
****************************************/ 
INSERT INTO DataOutTCSDemo 
  ([mapEmployersID], 
 [mapJobsID], 
 [mapFileLoadLogID], 
 [RecordType], 
 [CustomerNumber], 
 [EmployeeID], 
 [EmployeeIDType], 
 [EmployeeFirstName], 
 [EmployeeMiddleName], 
 [EmployeeLastName], 
 [StreetAddress1], 
 [StreetAddress2], 
 [StreetAddress3], 
 [City], 
 [ResidenceStateProvince], 
 [PostalCode], 
 [CountryCode], 
 [WorkStateProvince], 
 [DateofBirth], 
 [Gender], 
 [MaritalStatus], 
 [Occupation], 
 [HireDate], 
 [EmploymentTerminationDate], 
 [EmploymentStatus], 
 [WeeklyScheduledWorkHours], 
 [DateofLastSalaryChange], 
 [AccommodatesRestrictions], 
 [SickPayHours], 
 [EmployeeTaxpayerID], 
 [OriginalHireDate] 
)(SELECT 
 @intClientID,
 @intJobID, 
 -1, 
 [DIDemo].[RecordType], 
 [DIDemo].[CustomerNumber], 
 [DIDemo].[EmployeeID], 
 [DIDemo].[EmployeeIDType], 
 Upper (DIDemo.EmployeeFirstName), 
 Upper (DIDemo.EmployeeMiddleName), 
 Upper (DIDemo.EmployeeLastName), 
 DIDemo.StreetAddress1, 
 DIDemo.StreetAddress2, 
 '', 
 [DIDemo].[City], 
 [DIDemo].[ResidenceStateProvince], 
 [DIDemo].[PostalCode], 
 [DIDemo].[CountryCode], 
 [DIDemo].[WorkStateProvince], 
 [DIDemo].[DateofBirth], 
 [DIDemo].[Gender], 
 [DIDemo].[MaritalStatus], 
 [DIDemo].[Occupation], 
 [DIDemo].[HireDate], 
 [DIDemo].[EmploymentTerminationDate], 
 [DIDemo].[EmploymentStatus], 
 [DIDemo].[WeeklyScheduledWorkHours], 
 [DIDemo].[DateofLastSalaryChange], 
 [DIDemo].[AccommodatesRestrictions], 
 [DIDemo].[SickPayHours], 
 [DIDemo].[EmployeeTaxpayerID], 
 [DIDemo].[OriginalHireDate] 
FROM DataInTCSDemo DIDemo 
WHERE DIDemo.[mapJobsID] = @intJobID) 
 
INSERT INTO DataOutTCSCoverage 
  ([mapEmployersID], 
 [mapJobsID], 
 [mapFileLoadLogID], 
 [RecordType], 
 [CustomerNumber], 
 [EmployeeID], 
 [Product], 
 [Policy], 
 [Division], 
 [PolicyEligibilityGroupClass], 
 [Choice], 
 [EffectiveDateofEmployeeCoverage], 
 [CoverageTerminationDate], 
 [Earnings], 
 [EarningsPeriod], 
 [EmployeePostTaxContribution] 
)(SELECT 
 @intClientID, 
 @intJobID, 
 -1, 
 [DICovg].[RecordType], 
 [DICovg].[CustomerNumber], 
 [DICovg].[EmployeeID], 
 [DICovg].[Product], 
 [DICovg].[Policy], 
 [DICovg].[Division], 
 [DICovg].[PolicyEligibilityGroupClass], 
 [DICovg].[Choice], 
 [DICovg].[EffectiveDateofEmployeeCoverage], 
 [DICovg].[CoverageTerminationDate], 
 [DICovg].[Earnings], 
 [DICovg].[EarningsPeriod], 
 [DICovg].[EmployeePostTaxContribution] 
FROM DataInTCSCoverage DICovg 
WHERE DICovg.[mapJobsID] = @intJobID) 
 
INSERT INTO DataOutTCSFMLA1 
  ([mapEmployersID], 
 [mapJobsID], 
 [mapFileLoadLogID], 
 [RecordType], 
 [CustomerNumber], 
 [EmployeeID], 
 [EmployeeHomePhone], 
 [EmployeeWorkPhone], 
 [EmployeeWorkPhoneExtension], 
 [EmployeeHomeEmail], 
 [EmployeeWorkEmail], 
 [EmployeeWorkMailStreetAddress1], 
 [EmployeeWorkMailStreetAddress2] 
)(SELECT 
 @intClientID, 
 @intJobID, 
 -1, 
 [DIFMLA1].[RecordType], 
 [DIFMLA1].[CustomerNumber], 
 [DIFMLA1].[EmployeeID], 
 [DIFMLA1].[EmployeeHomePhone], 
 [DIFMLA1].[EmployeeWorkPhone], 
 [DIFMLA1].[EmployeeWorkPhoneExtension], 
 [DIFMLA1].[EmployeeHomeEmail], 
 [DIFMLA1].[EmployeeWorkEmail], 
 [DIFMLA1].[EmployeeWorkMailStreetAddress1], 
 [DIFMLA1].[EmployeeWorkMailStreetAddress2] 
FROM DataInTCSFMLA1 DIFMLA1 
WHERE DIFMLA1.[mapJobsID] = @intJobID) 
 
INSERT INTO DataOutTCSFMLA2 
  ([mapEmployersID], 
 [mapJobsID], 
 [mapFileLoadLogID], 
 [RecordType], 
 [CustomerNumber], 
 [EmployeeID], 
 [EmployeeWorkMailStreetAddress3], 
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
)(SELECT 
 @intClientID, 
 @intJobID, 
 -1, 
 [DIFMLA2].[RecordType], 
 [DIFMLA2].[CustomerNumber], 
 [DIFMLA2].[EmployeeID], 
 [DIFMLA2].[EmployeeWorkMailStreetAddress3], 
 [DIFMLA2].[EmployeeWorkCity], 
 [DIFMLA2].[EmployeeWorkPostalCode], 
 [DIFMLA2].[ManagerFirstName], 
 [DIFMLA2].[ManagerMiddleName], 
 [DIFMLA2].[ManagerLastName], 
 [DIFMLA2].[ManagerEmail], 
 [DIFMLA2].[ManagerPhone], 
 RIGHT('000000' + Hoursworkedinpast12months,6), 
 [DIFMLA2].[SalaryorHourlyWageIndicator], 
 [DIFMLA2].[WorkOnSunday], 
 [DIFMLA2].[WorkOnMonday], 
 [DIFMLA2].[WorkOnTuesday], 
 [DIFMLA2].[WorkOnWednesday], 
 [DIFMLA2].[WorkOnThursday], 
 [DIFMLA2].[WorkOnFriday], 
 [DIFMLA2].[WorkOnSaturday], 
 [DIFMLA2].[DoDaysOffChangeDuringLeave], 
 [DIFMLA2].[EmployeeJobTitle], 
 [DIFMLA2].[OfficeName], 
 [DIFMLA2].[ReportingGroup], 
 [DIFMLA2].[KeyEmployee] 
FROM DataInTCSFMLA2 DIFMLA2 
WHERE DIFMLA2.[mapJobsID] = @intJobID) 
 
/***************************************** 
Update ADP HoursWorkedInPast12Months 
*****************************************/ 
 
SET @varLogMsg = 'Update ADP HoursWorkedInPast12Months' 
 
UPDATE DataOutTCSFMLA2 
SET HoursWorkedInPast12Months = RIGHT('000000' + replace(ADP.Field3,'.',''),6) 
FROM DataOutTCSFMLA2 FML 
INNER JOIN DataOutTCSDemo DEMO 
ON DEMO.EmployeeID = FML.EmployeeID AND DEMO.mapJobsID = FML.mapJobsID 
INNER JOIN DataINGeneric ADP 
ON DEMO.EmployeeTaxpayerID = REPLACE(ADP.Field1,'-','') AND DEMO.mapJobsID = ADP.mapJobsID 
WHERE DEMO.mapJobsID = @intJobID 
 
EXEC sp_dp_LogDataProcessorState @intJobID, @intLogLoadID, 0, @varStoredProc, @varLogMsg
 
/****************************************
Delete VEB file header record
****************************************/

SET @varLogMsg = 'Delete VEB header record' 

Delete DataInGenericXL
	Where mapJobsID = @intJobID
		and Field1 = 'Employee ID'
		
/****************************************
Create VEB Demo records
****************************************/

SET @varLogMsg = 'Create VEB Demo records' 

INSERT INTO DataOutTCSDemo 
  ([mapEmployersID], 
 [mapJobsID], 
 [mapFileLoadLogID], 
 [RecordType], 
 [CustomerNumber], 
 [EmployeeID], 
 [EmployeeIDType], 
 [EmployeeFirstName], 
 [EmployeeMiddleName], 
 [EmployeeLastName], 
 [StreetAddress1], 
 [StreetAddress2], 
 [StreetAddress3], 
 [City], 
 [ResidenceStateProvince], 
 [PostalCode], 
 [CountryCode], 
 [WorkStateProvince], 
 [DateofBirth], 
 [Gender], 
 [MaritalStatus], 
 [Occupation], 
 [HireDate], 
 [EmploymentTerminationDate], 
 [EmploymentStatus], 
 [WeeklyScheduledWorkHours], 
 [DateofLastSalaryChange], 
 [AccommodatesRestrictions], 
 [SickPayHours], 
 [EmployeeTaxpayerID], 
 [OriginalHireDate] 
)(SELECT 
 @intClientID, 
 @intJobID, 
 -1, 
 '02', 
 '330949261', 
 ISNULL(SUBSTRING(VEBdata.Field1,1,20),SUBSTRING(Replace(VEBData.Field2,'-',''),1,20)),
 CASE 
   when VEBData.Field1 IS NULL then 'SSN  ' else 'EEID '	--- EEID Type
   end,
 SUBSTRING(Upper (VEBData.Field3),1,15),			--- First Name
 '',								--- Middle Name
 SUBSTRING(Upper (VEBData.Field4),1,25),			--- Last Name
 SUBSTRING(VEBData.Field5,1,40),				--- Street Addr 1
 SUBSTRING(VEBdata.Field6,1,40),				--- Street Addr 2
 '',								--- Street Addr 3
 SUBSTRING(VEBData.Field7,1,30),				--- City
 SUBSTRING(VEBData.Field8,1,5),					--- Residence ST
 RIGHT('00000' + SUBSTRING(VEBData.Field9,1,5),5),		--- Postal Code
 SUBSTRING(VEBData.Field10,1,2),				--- Country Code
 SUBSTRING(VEBData.Field11,1,5),				--- Work ST
 Case								--- EE DOB
 	When Substring(VEBData.Field12,2,1) = '/' 
 		and Substring(VEBData.Field12,5,1) = '/'
 			then '0' + VEBData.Field12
 	When Substring(VEBData.Field12,2,1) = '/' 
 		and Substring(VEBData.Field12,4,1) = '/'
 			then '0' +Substring(VEBData.Field12,1,2) + '0' + Substring(VEBData.Field12,3,6)
 	When Substring(VEBData.Field12,3,1) = '/' 
 		and Substring(VEBData.Field12,5,1) = '/'
 			then Substring(VEBData.Field12,1,3) + '0' + Substring(VEBData.Field12,4,6)
 	Else
 		Substring(VEBData.Field12,1,10)
 End,
 '',								--- Gender
 CASE VEBData.Field13						--- Marital Status
 	When 'SINGLE' then 'SGL'
 		else SUBSTRING(VEBData.Field13,1,3)
 	End, 
 '',
  Case								--- EE Hire DT
	When Substring(VEBData.Field15,2,1) = '/' 
		and Substring(VEBData.Field15,5,1) = '/'
			then '0' + VEBData.Field15
	When Substring(VEBData.Field15,2,1) = '/' 
		and Substring(VEBData.Field15,4,1) = '/'
			then '0' +Substring(VEBData.Field15,1,2) + '0' + Substring(VEBData.Field15,3,6)
	When Substring(VEBData.Field15,3,1) = '/' 
		and Substring(VEBData.Field15,5,1) = '/'
			then Substring(VEBData.Field15,1,3) + '0' + Substring(VEBData.Field15,4,6)
	Else
  		Substring(VEBData.Field15,1,10) 
  END,
 Case								--- EE Term DT
  	When Substring(VEBData.Field17,2,1) = '/' 
   		and Substring(VEBData.Field17,5,1) = '/'
   			then '0' + VEBData.Field17
   	When Substring(VEBData.Field17,2,1) = '/' 
   		and Substring(VEBData.Field17,4,1) = '/'
   			then '0' +Substring(VEBData.Field17,1,2) + '0' + Substring(VEBData.Field17,3,6)
   	When Substring(VEBData.Field17,3,1) = '/' 
   		and Substring(VEBData.Field17,5,1) = '/'
   			then Substring(VEBData.Field17,1,3) + '0' + Substring(VEBData.Field17,4,6)
   	Else
   		Substring(VEBData.Field17,1,10)
 End,
 'ACT',								--- EE Status 
 '03000',							--- Weekly Scheduled Work Hours
 ISNULL(Case								--- Last Salary Change DT
   	When Substring(VEBData.Field21,2,1) = '/' 
    		and Substring(VEBData.Field21,5,1) = '/'
    			then '0' + VEBData.Field21
    	When Substring(VEBData.Field21,2,1) = '/' 
    		and Substring(VEBData.Field21,4,1) = '/'
    			then '0' +Substring(VEBData.Field21,1,2) + '0' + Substring(VEBData.Field21,3,6)
    	When Substring(VEBData.Field21,3,1) = '/' 
    		and Substring(VEBData.Field21,5,1) = '/'
    			then Substring(VEBData.Field21,1,3) + '0' + Substring(VEBData.Field21,4,6)
    	Else
    		Substring(VEBData.Field21,1,10)
  End,'01/01/' + Substring(CONVERT(VARCHAR(50), GETDATE(),121),1,4)),
 'Y',								--- Accomodates Restrictions
 '000000',							--- Sick Pay Hours
 SUBSTRING(Replace(VEBData.Field2,'-',''),1,9),			--- SSN
 Case								--- EE Orig Hire
   	When Substring(VEBData.Field15,2,1) = '/' 
    		and Substring(VEBData.Field15,5,1) = '/'
    			then '0' + VEBData.Field15
    	When Substring(VEBData.Field15,2,1) = '/' 
    		and Substring(VEBData.Field15,4,1) = '/'
    			then '0' +Substring(VEBData.Field15,1,2) + '0' + Substring(VEBData.Field15,3,6)
    	When Substring(VEBData.Field15,3,1) = '/' 
    		and Substring(VEBData.Field15,5,1) = '/'
    			then Substring(VEBData.Field15,1,3) + '0' + Substring(VEBData.Field15,4,6)
    	Else
    		Substring(VEBData.Field15,1,10)
 End
FROM DataInGenericXL VEBdata
WHERE VEBData.[mapJobsID] = @intJobID)

EXEC sp_dp_LogDataProcessorState @intJobID, @intLogLoadID, 0, @varStoredProc, @varLogMsg


/****************************************
Create VEB STD Coverage records
****************************************/

SET @varLogMsg = 'Create VEB STD Coverage records' 

INSERT INTO DataOutTCSCoverage 
	([mapEmployersID], 
	 [mapJobsID], 
	 [mapFileLoadLogID], 
	 [RecordType], 
	 [CustomerNumber], 
	 [EmployeeID], 
	 [Product], 
	 [Policy], 
	 [Division], 
	 [PolicyEligibilityGroupClass], 
	 [Choice], 
	 [EffectiveDateofEmployeeCoverage], 
	 [CoverageTerminationDate], 
	 [Earnings], 
	 [EarningsPeriod], 
	 [EmployeePostTaxContribution] 
	)(SELECT 
	@intClientID, 
	@intJobID, 
	-1, 
	'03',
	'330949261',
	ISNULL(SUBSTRING(VEBdata.Field1,1,20),SUBSTRING(Replace(VEBData.Field2,'-',''),1,20)),
	'0469',							--- Product Code
	'00206395',						--- Policy
	'0108',							--- Division
	'007',							--- Policy Eligibility Group
	'01',							--- Choice
	ISNULL(Case						--- Coverage Eff DT
		When Substring(VEBData.Field18,2,1) = '/' 
			and Substring(VEBData.Field18,5,1) = '/'
				then '0' + VEBData.Field18
	    	When Substring(VEBData.Field18,2,1) = '/' 
	    		and Substring(VEBData.Field18,4,1) = '/'
	    			then '0' +Substring(VEBData.Field18,1,2) + '0' + Substring(VEBData.Field18,3,6)
	    	When Substring(VEBData.Field18,3,1) = '/' 
	    		and Substring(VEBData.Field18,5,1) = '/'
	    			then Substring(VEBData.Field18,1,3) + '0' + Substring(VEBData.Field18,4,6)
	    	Else
	    		Substring(VEBData.Field18,1,10) End, '01/01/2014'),
	Case							--- Coverage Trm DT
		When Substring(VEBData.Field19,2,1) = '/' 
			and Substring(VEBData.Field19,5,1) = '/'
				then '0' + VEBData.Field19
		When Substring(VEBData.Field19,2,1) = '/' 
		    	and Substring(VEBData.Field19,4,1) = '/'
		    		then '0' +Substring(VEBData.Field19,1,2) + '0' + Substring(VEBData.Field19,3,6)
		When Substring(VEBData.Field19,3,1) = '/' 
		    	and Substring(VEBData.Field19,5,1) = '/'
		    		then Substring(VEBData.Field19,1,3) + '0' + Substring(VEBData.Field19,4,6)
		Else
			Substring(VEBData.Field19,1,10) End,
	ISNULL(REPLACE(STR(REPLACE(CONVERT(DECIMAL(10,2),ROUND(CONVERT(DECIMAL(12,4), 
		CONVERT(MONEY,VEBData.Field25, 2))/52,2,1)),'.',''),8), ' ', '0'),'00000000'),     --Earnings 
	'WK ',
	'000000'	 
	FROM DataInGenericXL VEBdata
	WHERE VEBData.[mapJobsID] = @intJobID)
	
EXEC sp_dp_LogDataProcessorState @intJobID, @intLogLoadID, 0, @varStoredProc, @varLogMsg


/****************************************
Create VEB LTD Coverage records
****************************************/

SET @varLogMsg = 'Create VEB LTD Coverage records' 

INSERT INTO DataOutTCSCoverage 
	([mapEmployersID], 
	 [mapJobsID], 
	 [mapFileLoadLogID], 
	 [RecordType], 
	 [CustomerNumber], 
	 [EmployeeID], 
	 [Product], 
	 [Policy], 
	 [Division], 
	 [PolicyEligibilityGroupClass], 
	 [Choice], 
	 [EffectiveDateofEmployeeCoverage], 
	 [CoverageTerminationDate], 
	 [Earnings], 
	 [EarningsPeriod], 
	 [EmployeePostTaxContribution] 
	)(SELECT 
	@intClientID, 
	@intJobID, 
	-1, 
	'03',
	'330949261',
	ISNULL(SUBSTRING(VEBdata.Field1,1,20),SUBSTRING(Replace(VEBData.Field2,'-',''),1,20)),
	'0015',							--- Product Code
	'00138143',						--- Policy
	Case 							--- Division
		When VEBData.Field33 is NULL
			and VEBData.Field27 = 'Hourly' Then '0150'
		When VEBData.Field33 is NULL
			and VEBData.Field27 = 'Salary' Then '0160'
		When Substring(VEBData.Field33,1,3) = '60%'
			and VEBData.Field27 = 'Hourly' Then '0151'
		When Substring(VEBData.Field33,1,3) = '60%'
			and VEBData.Field27 = 'Salary' Then '0161'
		When Substring(VEBData.Field33,1,3) = '70%'
			and VEBData.Field27 = 'Salary' Then '0162'
		Else '0999'
	End,
	'003',							--- Policy Eligibility Group
	Case 							--- Choice
		When VEBData.Field33 is NULL Then '01'
		When Substring(VEBData.Field33,1,3) = '60%' Then '02'
		When Substring(VEBData.Field33,1,3) = '70%' Then '03'
		Else '99'
	End,
	ISNULL(Case						--- Coverage Eff DT
		When Substring(VEBData.Field18,2,1) = '/' 
			and Substring(VEBData.Field18,5,1) = '/'
				then '0' + VEBData.Field18
	    	When Substring(VEBData.Field18,2,1) = '/' 
	    		and Substring(VEBData.Field18,4,1) = '/'
	    			then '0' +Substring(VEBData.Field18,1,2) + '0' + Substring(VEBData.Field18,3,6)
	    	When Substring(VEBData.Field18,3,1) = '/' 
	    		and Substring(VEBData.Field18,5,1) = '/'
	    			then Substring(VEBData.Field18,1,3) + '0' + Substring(VEBData.Field18,4,6)
	    	Else
	    		Substring(VEBData.Field18,1,10) End, '01/01/2014'),
	Case							--- Coverage Trm DT
		When Substring(VEBData.Field19,2,1) = '/' 
			and Substring(VEBData.Field19,5,1) = '/'
				then '0' + VEBData.Field19
		When Substring(VEBData.Field19,2,1) = '/' 
		    	and Substring(VEBData.Field19,4,1) = '/'
		    		then '0' +Substring(VEBData.Field19,1,2) + '0' + Substring(VEBData.Field19,3,6)
		When Substring(VEBData.Field19,3,1) = '/' 
		    	and Substring(VEBData.Field19,5,1) = '/'
		    		then Substring(VEBData.Field19,1,3) + '0' + Substring(VEBData.Field19,4,6)
		Else
			Substring(VEBData.Field19,1,10) End,
	ISNULL(REPLACE(STR(REPLACE(CONVERT(DECIMAL(10,2),ROUND(CONVERT(DECIMAL(12,4), 
		CONVERT(MONEY,VEBData.Field25, 2))/12,2,1)),'.',''),8), ' ', '0'),'00000000'),     --Earnings 
	'MO ',
	Case 							--- Choice
		When VEBData.Field33 is NULL Then '000000'
		When Substring(VEBData.Field33,1,3) = '60%' Then '032500'
		When Substring(VEBData.Field33,1,3) = '70%' Then '055000'
		Else '999999'
	End
	FROM DataInGenericXL VEBdata
	WHERE VEBData.[mapJobsID] = @intJobID)
	
EXEC sp_dp_LogDataProcessorState @intJobID, @intLogLoadID, 0, @varStoredProc, @varLogMsg

/****************************************
Create VEB FMLA1 records
****************************************/

SET @varLogMsg = 'Create VEB FMLA1 records' 

INSERT INTO DataOutTCSFMLA1 
  ([mapEmployersID], 
 [mapJobsID], 
 [mapFileLoadLogID], 
 [RecordType], 
 [CustomerNumber], 
 [EmployeeID], 
 [EmployeeHomePhone], 
 [EmployeeWorkPhone], 
 [EmployeeWorkPhoneExtension], 
 [EmployeeHomeEmail], 
 [EmployeeWorkEmail], 
 [EmployeeWorkMailStreetAddress1], 
 [EmployeeWorkMailStreetAddress2] 
)(SELECT 
 @intClientID, 
 @intJobID, 
 -1, 
 '05',
 '330949261',
 ISNULL(SUBSTRING(VEBdata.Field1,1,20),SUBSTRING(Replace(VEBData.Field2,'-',''),1,20)),
 ISNULL(Replace(Replace(Substring(VEBData.Field23,1,12),'-',''),'.',''),'9999999999'),
 '',
 '',
 '',
 '',
 '',
 ''
FROM DataInGenericXL VEBdata
WHERE VEBData.[mapJobsID] = @intJobID)
	
EXEC sp_dp_LogDataProcessorState @intJobID, @intLogLoadID, 0, @varStoredProc, @varLogMsg

/****************************************
Create VEB FMLA2 records
****************************************/

SET @varLogMsg = 'Create VEB FMLA2 records' 

INSERT INTO DataOutTCSFMLA2 
([mapEmployersID], 
 [mapJobsID], 
 [mapFileLoadLogID], 
 [RecordType], 
 [CustomerNumber], 
 [EmployeeID], 
 [EmployeeWorkMailStreetAddress3], 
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
)(SELECT 
 @intClientID, 
 @intJobID, 
 -1, 
 '06',
 '330949261',
 ISNULL(SUBSTRING(VEBdata.Field1,1,20),SUBSTRING(Replace(VEBData.Field2,'-',''),1,20)),
 '',
 '',
 '',
 Substring(VEBData.Field34,1,CHARINDEX(' ',VEBData.Field34)), 
 '',
 Substring(VEBData.Field34,CHARINDEX(' ',VEBData.Field34) + 1,LEN(VEBData.Field34) - CHARINDEX(' ',VEBData.Field34)),
 VEBData.Field35,
 '',
 '125000',
 Substring(VEBData.Field27,1,1),
 'N',
 'N',
 'N',
 'N',
 'N',
 'N',
 'N',
 'Y',
 '',
 'VEB',
 Case
 	When VEBData.Field27 = 'Salary' Then '006140'
 		Else '006141'
 End,
 'N'
FROM DataInGenericXL VEBdata
WHERE VEBData.[mapJobsID] = @intJobID)
	
EXEC sp_dp_LogDataProcessorState @intJobID, @intLogLoadID, 0, @varStoredProc, @varLogMsg

/****************************************
Create Header record
****************************************/

SET @varLogMsg = 'Create Header record' 

INSERT INTO DataOutTCSHeader 
  ([mapEmployersID], 
 [mapJobsID], 
 [mapFileLoadLogID], 
 [RecordType], 
 [ProcessDateTime], 
 [CustomerNumber], 
 [CustomerName], 
 [EnrollmentType] 
)(SELECT 
 @intClientID, 
 @intJobID, 
 -1, 
 [DIHead].[RecordType], 
 REPLACE(REPLACE(CONVERT(VARCHAR(50), GETDATE() ,121) ,' ','-'),':','.') + '000', 
 [DIHead].[CustomerNumber], 
 [DIHead].[CustomerName], 
 [DIHead].[EnrollmentType] 
FROM DataInTCSHeader DIHead 
WHERE DIHead.[mapJobsID] = @intJobID) 

EXEC sp_dp_LogDataProcessorState @intJobID, @intLogLoadID, 0, @varStoredProc, @varLogMsg

/****************************************
Create Trailer record
****************************************/

SET @varLogMsg = 'Create Trailer record' 
 
INSERT INTO DataOutTCSTrailer 
  ([mapEmployersID], 
 [mapJobsID], 
 [mapFileLoadLogID], 
 [RecordType], 
 [CustomerNumber], 
 [TotalIndividualBasicDataRecords], 
 [TotalCoverageRecords], 
 [TotalPaymentDeductionRecords], 
 [TotalFMLA1DataRecords], 
 [TotalFMLA2DataRecords] 
) 
(SELECT 
 @intClientID, 
 @intJobID, 
 -1, 
 '99', 
 '330949261', 
 (Select REPLACE(STR(SUM(Cast(TotalIndividualBasicDataRecords as INT)), 9), ' ', '0')), 
 (Select REPLACE(STR(SUM(Cast(TotalCoverageRecords as INT)), 10), ' ', '0')), 
 (Select REPLACE(STR(SUM(Cast(TotalPaymentDeductionRecords as INT)), 9), ' ', '0')), 
 (Select REPLACE(STR(SUM(Cast(TotalFMLA1DataRecords as INT)), 9), ' ', '0')), 
 (Select REPLACE(STR(SUM(Cast(TotalFMLA2DataRecords as INT)), 9), ' ', '0')) 
FROM DataInTCSTrailer DITrail 
WHERE DITrail.[mapJobsID] = @intJobID) 

EXEC sp_dp_LogDataProcessorState @intJobID, @intLogLoadID, 0, @varStoredProc, @varLogMsg

/***************************************************************************** 
 Update Trailer Record Counts 
******************************************************************************/ 
 
SET @varLogMsg = 'Update Trailer Record Counts' 
EXEC sp_TCS_Update_TrailerCounts @intClientID, @intJobID, @intLogLoadID 
EXEC sp_dp_LogDataProcessorState @intJobID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR 

/***************************************************************************************/
        End 
 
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
   EXEC sp_dp_LogDataProcessorState @intJobID, @intLogLoadID, 0, 'Error', @varMessage, 0 ,0 
 
 
   RAISERROR(@varMessage, 16, 1) 
 
 END CATCH; 

go
dba.stagetodbo
go
