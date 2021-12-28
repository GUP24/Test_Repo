CREATE PROCEDURE stage.sp_TCS_JobLogic_Capital_Source_T01 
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
Purpose :	This Proc will run job-specific logic for Capital Source          
          
Inputs  :	EmployersID          
			JobID          
			LoadLogID          
			TestMode          
           
Returns :   None          
          
Authors :	Jeremy Gannaway   QC#95598  07/27/2010          
          
History:    Jeremy Gannaway
			-Added a call to sp_br_StateToAbbreviation for the 
			 WorkStateProvince in the DataOutTCSDemo table.
          
Notes:            
          
Sample:          
          
DECLARE @intEmployersID  int          
DECLARE @intJobsID   int          
DECLARE @intLogLoadID  int          
DECLARE @intTestMode  int          
          
SET  @intEmployersID  = 20002          
SET  @intJobsID    = 1401          
SET  @intLogLoadID   = -1          
SET  @intTestMode   = 1          
          
EXEC  [dbo].[sp_TCS_JobLogic_Capital_Source_T01]   @intEmployersID,           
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

SET NOCOUNT ON          
          
SET @varStoredProc = 'sp_TCS_JobLogic_Capital_Source_T01'    
SET @customerNumber = '330949248'
SET @customerName = 'CapitalSource Finance LLC and its affiliates'      

/*****************************************************************************          
 TCS Mapping - Convert State To Abbreviation       
******************************************************************************/           
SET @varLogMsg = 'TCS Mapping - Convert State To Abbreviation'   

EXEC sp_br_StateToAbbreviation @intJobsID, @intEmployersID, 'DataOutTCSDemo', 'ResidenceStateProvince'
EXEC sp_br_StateToAbbreviation @intJobsID, @intEmployersID, 'DataOutTCSDemo', 'WorkStateProvince'
EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR 		     

/*****************************************************************************          
 TCS Mapping - STD Coverage Record Mapping         
******************************************************************************/           
SET @varLogMsg = 'TCS Mapping - STD Coverage Record Mapping'   

INSERT INTO DataOutTCSCoverage
(
	mapEmployersID,
	mapJobsID,
	RecordType,
	CustomerNumber,
	EmployeeID,
	Product,
	Policy,
	Division,
	PolicyEligibilityGroupClass,
	Choice,
	EffectiveDateofEmployeeCoverage,
	CoverageTerminationDate,
	Earnings,
	EarningsPeriod,
	EmployeePostTaxContribution		
)
SELECT DISTINCT
	@intEmployersID,										--mapEmployersID
	@intJobsID,												--mapJobsID
	'03',													--RecordType
	@customerNumber,										--CustomerNumber
	DI.Field1,												--EmployeeID
	'0469',													--Product
	'00205130',												--Policy
	'0001',													--Division
	CASE													--PolicyEligibilityGroupClass
		WHEN RIGHT(DI.Field24, 2) = 'CA' 
			OR RIGHT(DI.Field24, 2) = 'NY' 
			OR RIGHT(DI.Field24, 2) = 'NJ' 
			THEN '001'
		ELSE '002'
	END,													
	'01',													--Choice
	CONVERT(varchar(10),CONVERT(datetime, Field36), 101),	--EffectiveDateofEmployeeCoverage
	CONVERT(varchar(10),CONVERT(datetime, Field37), 101),	--CoverageTerminationDate
	REPLACE(STR(REPLACE(CONVERT(DECIMAL(10,2),ROUND(CONVERT(DECIMAL(12,4), CONVERT(MONEY,DI.Field35, 2))*24/52,2,1)),'.',''),8), ' ', '0'),					--Earnings
	'WK ',													--EarningsPeriod
	'000000'												--EmployeePostTaxContribution
FROM DataInGeneric DI
WHERE DI.mapEmployersID = @intEmployersID
	AND DI.mapJobsID = @intJobsID
	AND DI.Field36 IS NOT NULL

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR 		      

/*****************************************************************************          
 TCS Mapping - LTD Coverage Record Mapping         
******************************************************************************/           
SET @varLogMsg = 'TCS Mapping - LTD Coverage Record Mapping'   

INSERT INTO DataOutTCSCoverage
(
	mapEmployersID,
	mapJobsID,
	RecordType,
	CustomerNumber,
	EmployeeID,
	Product,
	Policy,
	Division,
	PolicyEligibilityGroupClass,
	Choice,
	EffectiveDateofEmployeeCoverage,
	CoverageTerminationDate,
	Earnings,
	EarningsPeriod,
	EmployeePostTaxContribution		
)
SELECT DISTINCT
	@intEmployersID,										--mapEmployersID
	@intJobsID,												--mapJobsID
	'03',													--RecordType
	@customerNumber,										--CustomerNumber
	DI.Field1,												--EmployeeID
	'0038',													--Product
	'00205129',												--Policy
	CASE													--Division
		WHEN ISNUMERIC(DI.Field26) = 1 THEN '0001'
		ELSE '0015'
	END,
	'001',													--PolicyEligibilityGroupClass
	'01',													--Choice
	CONVERT(varchar(10),CONVERT(datetime, Field38), 101),	--EffectiveDateofEmployeeCoverage		
	CONVERT(varchar(10),CONVERT(datetime, Field39), 101),	--CoverageTerminationDate
	REPLACE(STR(REPLACE(CONVERT(DECIMAL(10,2),ROUND(CONVERT(DECIMAL(12,4), CONVERT(MONEY, DI.Field35, 2))*2,2,1)),'.',''),8), ' ', '0'),							--Earnings
	'MO ',													--EarningsPeriod
	'000000'												--EmployeePostTaxContribution
FROM DataInGeneric DI
WHERE DI.mapEmployersID = @intEmployersID
	AND DI.mapJobsID = @intJobsID
	AND DI.Field38 IS NOT NULL
	
EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR 		

/*****************************************************************************          
 TCS Mapping - FMLA2 Record Mapping         
******************************************************************************/           
SET @varLogMsg = 'TCS Mapping - FMLA2 Record Mapping'   

UPDATE DOFMLA2
SET ReportingGroup = '00' + DOCov.Division	
FROM DataOutTCSFMLA2 DOFMLA2
	INNER JOIN DataInGeneric DI
		ON DI.Field1 = DOFMLA2.EmployeeID
		AND DI.mapJobsID = DOFMLA2.mapJobsID
	INNER JOIN DataOutTCSCoverage DOCov
		ON DI.Field1 = DOCov.EmployeeID
	INNER JOIN DataOutTCSDemo DODemo
		ON DI.Field1 = DODemo.EmployeeID
WHERE DOFMLA2.mapEmployersID = @intEmployersID
	AND DOFMLA2.mapJobsID = @intJobsID
	AND DOCov.Division = '0015'


UPDATE DOFMLA2
	SET ReportingGroup = '00' + DOCov.Division		
FROM DataOutTCSFMLA2 DOFMLA2
	INNER JOIN DataInGeneric DI
		ON DI.Field1 = DOFMLA2.EmployeeID
		AND DI.mapJobsID = DOFMLA2.mapJobsID
	INNER JOIN DataOutTCSCoverage DOCov
		ON DI.Field1 = DOCov.EmployeeID
	INNER JOIN DataOutTCSDemo DODemo
		ON DI.Field1 = DODemo.EmployeeID
WHERE DOFMLA2.mapEmployersID = @intEmployersID
	AND DOFMLA2.mapJobsID = @intJobsID
	AND DOCov.Division = '0001'
	AND DOFMLA2.ReportingGroup IS NULL

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR 	

/*****************************************************************************          
 Remove NULL records        
******************************************************************************/           
SET @varLogMsg = 'Remove NULL Records'   

DELETE FROM DataOutTCSDemo
WHERE (EmployeeID IS NULL)
	AND (EmployeeFirstName IS NULL)
	AND (EmployeeMiddleName IS NULL)
	AND (EmployeeLastName IS NULL)	
	AND( mapJobsID = @intJobsID )
	
DELETE FROM DataOutTCSCoverage
WHERE (CustomerNumber IS NULL) 	
	AND ( mapJobsID = @intJobsID )
	
DELETE FROM DataOutTCSDeduction
WHERE (CustomerNumber IS NULL) 	
	AND ( mapJobsID = @intJobsID )
	
DELETE FROM DataOutTCSFMLA1
WHERE (EmployeeID IS NULL)
	AND (EmployeeWorkEmail IS NULL)
	AND ( mapJobsID = @intJobsID )
	
DELETE FROM DataOutTCSFMLA2
WHERE (EmployeeID IS NULL)
	AND (ReportingGroup IS NULL)
	AND ( mapJobsID = @intJobsID )

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR

/*****************************************************************************          
 Update Trailer Record Counts
******************************************************************************/      
     
SET @varLogMsg = 'Update Trailer Record Counts'   
EXEC sp_TCS_Update_TrailerCounts @intEmployersID, @intJobsID, @intLogLoadID 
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
