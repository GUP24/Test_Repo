CREATE PROCEDURE stage.sp_TCS_JobLogic_BD_T01          
(            
	@intEmployersID   as int,             
	@intJobsID      as int,            
	@intLogLoadID    as int,            
	@intTestMode    as int,
	@intAuditMode  as int,          
	@intTrackChanges as int          
)            
          
AS          
          
/******************************************************************          
Purpose :	This Proc will run job-specific logic for BD          
          
Inputs  :	EmployersID          
			JobID          
			LoadLogID          
			TestMode          
           
Returns :   None          
          
Authors :	Jeremy Gannaway		QC#95598				08/11/2010          
          
History:    Jeremy Gannaway		QC#95600				11/09/2010
			-Added report groups 000019 & 000035		11/10/2010
			-Added report group  000001					12/06/2010
			
			Jeremy Gannaway		QC#124585
			-Added report groups 000002, 000004, 000005, 
								 000014, 000018, 000039, 
								 000041, 000050, 000051
			
			Jeremy Gannaway		QC#135501				08/23/2011
			-Added report group 000044
			
			Jeremy Gannaway		QC#138836				09/22/2011
			-Added report group 000049
          
Notes:            
          
Sample:          
          
DECLARE @intEmployersID  int          
DECLARE @intJobsID   int          
DECLARE @intLogLoadID  int          
DECLARE @intTestMode  int          
          
SET  @intEmployersID  = 20006          
SET  @intJobsID    = 1409          
SET  @intLogLoadID   = -1          
SET  @intTestMode   = 1          
          
EXEC  [dbo].[sp_TCS_JobLogic_BD_T01]	@intEmployersID,           
										@intJobsID,          
										@intLogLoadID,          
										@intTestMode       
*******************************************************************/          
          
DECLARE @intError    int          
DECLARE @varMessage    varchar(255)          
DECLARE @varSPName    varchar(50)          
DECLARE @varStoredProc   varchar(200)          
DECLARE @varLogMsg    varchar(200)          

DECLARE @customerNumber varchar(25)          
DECLARE @customerName varchar(100)

DECLARE @intFMLADeleted int
DECLARE @intDemoDeleted int

SET NOCOUNT ON          
          
SET @varStoredProc = 'sp_TCS_JobLogic_BD_T01'    
EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR 

/*****************************************************************************          
 Populate DataOutTCSxxx Tables       
******************************************************************************/ 
SET @varLogMsg = 'Populate DataOutTCSxxx Tables' 

INSERT INTO DataOutTCSDemo
	(mapEmployersID, mapJobsID, mapFileLoadLogID, RecordType, 
	CustomerNumber, EmployeeID, EmployeeIDType, EmployeeFirstName, EmployeeMiddleName, EmployeeLastName, StreetAddress1, StreetAddress2, StreetAddress3, 
	City, ResidenceStateProvince, PostalCode, CountryCode, WorkStateProvince, DateofBirth, Gender, MaritalStatus, Occupation, HireDate, EmploymentTerminationDate, 
	EmploymentStatus, WeeklyScheduledWorkHours, DateofLastSalaryChange, AccommodatesRestrictions, SickPayHours, EmployeeTaxpayerID, OriginalHireDate)
SELECT mapEmployersID, mapJobsID, mapFileLoadLogID, RecordType, 
	CustomerNumber, EmployeeID, EmployeeIDType, EmployeeFirstName, EmployeeMiddleName, EmployeeLastName, StreetAddress1, StreetAddress2, StreetAddress3, 
	City, ResidenceStateProvince, PostalCode, CountryCode, WorkStateProvince, DateofBirth, Gender, MaritalStatus, Occupation, HireDate, EmploymentTerminationDate, 
	EmploymentStatus, WeeklyScheduledWorkHours, DateofLastSalaryChange, AccommodatesRestrictions, SickPayHours, EmployeeTaxpayerID, OriginalHireDate
FROM DataInTCSDemo AS DI
WHERE DI.mapJobsID = @intJobsID
	AND DI.mapEmployersID = @intEmployersID
	
INSERT INTO DataOutTCSCoverage
	(mapEmployersID, mapJobsID, mapFileLoadLogID, RecordType, CustomerNumber, EmployeeID, Product, Policy, Division, PolicyEligibilityGroupClass, Choice, 
	EffectiveDateofEmployeeCoverage, CoverageTerminationDate, Earnings, EarningsPeriod, EmployeePostTaxContribution)
SELECT mapEmployersID, mapJobsID, mapFileLoadLogID, RecordType, CustomerNumber, EmployeeID, Product, Policy, Division, PolicyEligibilityGroupClass, Choice, 
	EffectiveDateofEmployeeCoverage, CoverageTerminationDate, Earnings, EarningsPeriod, EmployeePostTaxContribution
FROM DataInTCSCoverage AS DI
WHERE DI.mapJobsID = @intJobsID
	AND DI.mapEmployersID = @intEmployersID

INSERT INTO DataOutTCSDeduction
	(mapEmployersID, mapJobsID, mapFileLoadLogID, RecordType, CustomerNumber, EmployeeID, DeductionType1, DeductionAmount1, DeductionPeriod1, 
	DeductionType2, DeductionAmount2, DeductionPeriod2, DeductionType3, DeductionAmount3, DeductionPeriod3, DeductionType4, DeductionAmount4, 
	DeductionPeriod4, DeductionType5, DeductionAmount5, DeductionPeriod5, DeductionType6, DeductionAmount6, DeductionPeriod6, DeductionType7, 
	DeductionAmount7, DeductionPeriod7, DeductionType8, DeductionAmount8, DeductionPeriod8)
SELECT mapEmployersID, mapJobsID, mapFileLoadLogID, RecordType, CustomerNumber, EmployeeID, DeductionType1, DeductionAmount1, DeductionPeriod1, 
	DeductionType2, DeductionAmount2, DeductionPeriod2, DeductionType3, DeductionAmount3, DeductionPeriod3, DeductionType4, DeductionAmount4, 
	DeductionPeriod4, DeductionType5, DeductionAmount5, DeductionPeriod5, DeductionType6, DeductionAmount6, DeductionPeriod6, DeductionType7, 
	DeductionAmount7, DeductionPeriod7, DeductionType8, DeductionAmount8, DeductionPeriod8
FROM DataInTCSDeduction AS DI
WHERE DI.mapJobsID = @intJobsID
	AND DI.mapEmployersID = @intEmployersID

INSERT INTO DataOutTCSFMLA1
	(mapEmployersID, mapJobsID, mapFileLoadLogID, RecordType, CustomerNumber, EmployeeID, EmployeeHomePhone, EmployeeWorkPhone, 
	EmployeeWorkPhoneExtension, EmployeeHomeEmail, EmployeeWorkEmail, EmployeeWorkMailStreetAddress1, EmployeeWorkMailStreetAddress2)
SELECT mapEmployersID, mapJobsID, mapFileLoadLogID, RecordType, CustomerNumber, EmployeeID, EmployeeHomePhone, EmployeeWorkPhone, 
	EmployeeWorkPhoneExtension, EmployeeHomeEmail, EmployeeWorkEmail, EmployeeWorkMailStreetAddress1, EmployeeWorkMailStreetAddress2
FROM DataInTCSFMLA1 AS DI
WHERE DI.mapJobsID = @intJobsID
	AND DI.mapEmployersID = @intEmployersID

INSERT INTO DataOutTCSFMLA2
	(mapEmployersID, mapJobsID, mapFileLoadLogID, RecordType, CustomerNumber, EmployeeID, EmployeeWorkMailStreetAddress3, EmployeeWorkCity, 
	EmployeeWorkPostalCode, ManagerFirstName, ManagerMiddleName, ManagerLastName, ManagerEmail, ManagerPhone, HoursWorkedInPast12Months, 
	SalaryorHourlyWageIndicator, WorkOnSunday, WorkOnMonday, WorkOnTuesday, WorkOnWednesday, WorkOnThursday, WorkOnFriday, WorkOnSaturday, 
	DoDaysOffChangeDuringLeave, EmployeeJobTitle, OfficeName, ReportingGroup, KeyEmployee)
SELECT mapEmployersID, mapJobsID, mapFileLoadLogID, RecordType, CustomerNumber, EmployeeID, EmployeeWorkMailStreetAddress3, EmployeeWorkCity, 
	EmployeeWorkPostalCode, ManagerFirstName, ManagerMiddleName, ManagerLastName, ManagerEmail, ManagerPhone, HoursWorkedInPast12Months, 
	SalaryorHourlyWageIndicator, WorkOnSunday, WorkOnMonday, WorkOnTuesday, WorkOnWednesday, WorkOnThursday, WorkOnFriday, WorkOnSaturday, 
	DoDaysOffChangeDuringLeave, EmployeeJobTitle, OfficeName, ReportingGroup, KeyEmployee
FROM DataInTCSFMLA2 AS DI
WHERE DI.mapJobsID = @intJobsID
	AND DI.mapEmployersID = @intEmployersID

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
/*****************************************************************************          
 Remove NULL records        
******************************************************************************/           
SET @varLogMsg = 'Remove NULL Records'   

DELETE FROM DataOutTCSDemo
WHERE (CustomerNumber IS NULL)
	AND( mapJobsID = @intJobsID )
	
DELETE FROM DataOutTCSCoverage
WHERE (CustomerNumber IS NULL) 	
	AND ( mapJobsID = @intJobsID )
	
DELETE FROM DataOutTCSDeduction
WHERE (CustomerNumber IS NULL) 	
	AND ( mapJobsID = @intJobsID )
	
DELETE FROM DataOutTCSFMLA1
WHERE (CustomerNumber IS NULL) 	
	AND ( mapJobsID = @intJobsID )
	
DELETE FROM DataOutTCSFMLA2
WHERE (CustomerNumber IS NULL) 	
	AND ( mapJobsID = @intJobsID )

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR

/*****************************************************************************          
 Mark the Individual Records that could be deleted      
******************************************************************************/           

SET @varLogMsg = 'Mark the Individual Records that will be deleted'   

UPDATE DEMO
SET ErrorFlag = 99
FROM DataOutTCSDemo DEMO
	INNER JOIN DataOutTCSFMLA2 DOF2
		ON DEMO.mapJobsID = DOF2.mapJobsID		
		AND DEMO.EmployeeID = DOF2.EmployeeID
WHERE DOF2.mapEmployersID = @intEmployersID
	AND DOF2.mapJobsID = @intJobsID
	AND DOF2.ReportingGroup NOT IN ('000008','000010','000016','000002',
									'000004','000005','000014','000018',
									'000039','000041','000050','000051',
									'000044','000049')
	
EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR 	

/*****************************************************************************          
 Mark FMLA1 Records that shouldn't be included       
******************************************************************************/           

SET @varLogMsg = 'Mark FMLA1 Records that should not be included'   

UPDATE DOF1
SET ErrorFlag = 99
FROM DataOutTCSFMLA1 DOF1
	INNER JOIN DataOutTCSFMLA2 DOF2
		ON DOF1.mapJobsID = DOF2.mapJobsID
		AND DOF1.EmployeeID = DOF2.EmployeeID		
WHERE DOF1.mapEmployersID = @intEmployersID
	AND DOF1.mapJobsID = @intJobsID
	AND DOF2.ReportingGroup NOT IN ('000008','000010','000016','000019',
									'000035','000002','000004','000005',
									'000014','000018','000039','000041',
									'000050','000051','000044','000049')	
	
UPDATE DOF1
SET ErrorFlag = NULL
FROM DataOutTCSFMLA1 DOF1
	INNER JOIN DataOutTCSFMLA2 DOF2
		ON DOF1.mapJobsID = DOF2.mapJobsID
		AND DOF1.EmployeeID = DOF2.EmployeeID
WHERE DOF1.mapEmployersID = @intEmployersID
	AND DOF1.mapJobsID = @intJobsID
	AND DOF1.EmployeeID IN
		(SELECT DISTINCT EmployeeID
		 FROM DataOutTCSCoverage COV
		 WHERE COV.Policy IN ('00107666')
			AND COV.Division IN ('0001'))
	AND DOF2.ReportingGroup IN ('000001')
	
EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR 	

/*****************************************************************************          
 Mark FMLA2 Records that shouldn't be included         
******************************************************************************/   

SET @varLogMsg = 'Mark FMLA2 Records that should not be included'   

UPDATE DOF2
SET ErrorFlag = 99
FROM DataOutTCSFMLA2 DOF2	
WHERE DOF2.mapEmployersID = @intEmployersID
	AND DOF2.mapJobsID = @intJobsID
	AND DOF2.ReportingGroup NOT IN ('000008','000010','000016','000019',
									'000035','000002','000004','000005',
									'000014','000018','000039','000041',
									'000050','000051','000044','000049')
	
UPDATE DOF2
SET ErrorFlag = NULL
FROM DataOutTCSFMLA2 DOF2	
WHERE DOF2.mapEmployersID = @intEmployersID
	AND DOF2.mapJobsID = @intJobsID
	AND DOF2.ErrorFlag IS NULL
	AND DOF2.EmployeeID IN
		(SELECT DISTINCT EmployeeID
		 FROM DataOutTCSCoverage COV
		 WHERE COV.Policy IN ('00107666')
			AND COV.Division IN ('0001'))
	AND DOF2.ReportingGroup IN ('000001')

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR 	

/*****************************************************************************          
 Mark the Individual Records that still have Coverage Records    
******************************************************************************/           

SET @varLogMsg = 'Mark the Individual Records that still have Coverage Records'   

UPDATE DEMO
SET ErrorFlag = NULL
FROM DataOutTCSDemo DEMO
	INNER JOIN DataOutTCSCoverage COV
		ON DEMO.mapJobsID = COV.mapJobsID		
		AND DEMO.EmployeeID = COV.EmployeeID
WHERE DEMO.mapEmployersID = @intEmployersID
	AND DEMO.mapJobsID = @intJobsID
	AND DEMO.ErrorFlag = 99	
	
EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR 	

/*****************************************************************************          
 Get the number of FMLA Records that will be deleted       
******************************************************************************/           

SET @varLogMsg = 'Get the number of FMLA Records that will be deleted '   

SELECT @intFMLADeleted = COUNT(*)
FROM DataOutTCSFMLA2 DOF2	
WHERE DOF2.mapEmployersID = @intEmployersID
	AND DOF2.mapJobsID = @intJobsID
	AND DOF2.ErrorFlag = 99
	
EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR 	

/*****************************************************************************          
 Get the number of Demo Records that will be deleted       
******************************************************************************/           

SET @varLogMsg = 'Get the number of Demo Records that will be deleted '   

SELECT @intDemoDeleted = COUNT(*)
FROM DataOutTCSDemo DEMO	
WHERE DEMO.mapEmployersID = @intEmployersID
	AND DEMO.mapJobsID = @intJobsID
	AND DEMO.ErrorFlag = 99
	
EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR 
          
/*****************************************************************************          
 Modify Trailer Record - Change Trailer Record Counts        
******************************************************************************/   

SET @varLogMsg = 'Modify Trailer Record - Change Trailer Record Counts'   

UPDATE DOTR
SET TotalFMLA1DataRecords = REPLACE(STR((Convert(int,TotalFMLA1DataRecords) - @intFMLADeleted ), 9), ' ', '0'),
	TotalFMLA2DataRecords = REPLACE(STR((Convert(int,TotalFMLA2DataRecords) - @intFMLADeleted ), 9), ' ', '0'),
	TotalIndividualBasicDataRecords = REPLACE(STR((Convert(int,TotalIndividualBasicDataRecords) - @intDemoDeleted ), 9), ' ', '0')
FROM DataOutTCSTrailer DOTR
	WHERE DOTR.mapEmployersID = @intEmployersID
		AND DOTR.mapJobsID = @intJobsID
		

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR 

         
RETURN          
          
          
ERRORHANDLER:          
 --Get the SP Name          
SELECT @varSPName = OBJECT_NAME(@@PROCID)


          
 -- Store the Error Message in the var          
 SELECT @varMessage =           
  CASE @intError          
   WHEN 10 THEN 'Error at ' + @varLogMsg          
   ELSE 'General Error at #' + Cast(@intError as varchar)          
  END          
          
 --This will Raise the Error with the SP Name :: Error Message Set Above          
 SET @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')          
           
 /*************************************************************************          
  Log Error and Conclude Job Logging to mapDataProcessorMonitor          
 *************************************************************************/          
 EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, 'Error', @varMessage, 0 ,0          
           
           
 RAISERROR(@varMessage, 16, 1)          
          
 RETURN 

go
dba.stagetodbo
go
