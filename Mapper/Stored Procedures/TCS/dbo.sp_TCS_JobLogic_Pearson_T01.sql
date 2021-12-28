CREATE PROCEDURE stage.sp_TCS_JobLogic_Pearson_T01          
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
Purpose :	This Proc will run job-specific logic for Pearson          
          
Inputs  :	EmployersID          
			JobID          
			LoadLogID          
			TestMode          
           
Returns :   None          
          
Authors :	Jeremy Gannaway   QC#97059  08/07/2010          
          
History:           
          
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
          
EXEC  [dbo].[sp_TCS_JobLogic_Pearson_T01]	@intEmployersID,           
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
          
SET @varStoredProc = 'sp_TCS_JobLogic_Pearson_T01'    
SET @customerNumber = '330949189'
SET @customerName = 'Pearson Inc.'      

/*****************************************************************************          
 TCS Mapping - SISTD Coverage Record Mapping         
******************************************************************************/           
SET @varLogMsg = 'TCS Mapping - SISTD Coverage Record Mapping'   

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
	REPLACE(STR(DI.Field23,8),' ', '0'),					--Policy
	DI.Field26,												--Division
	DI.Field29,												--PolicyEligibilityGroupClass
	DI.Field32,												--Choice
	CONVERT(varchar(10), CONVERT(datetime, DI.Field35), 101), --EffectiveDateofEmployeeCoverage		
	CONVERT(varchar(10), CONVERT(datetime, DI.Field19), 101), --CoverageTerminationDate
	REPLACE(STR(REPLACE(CONVERT(DECIMAL(10,2),CONVERT(DECIMAL(10,2), DI.Field41)/52),'.',''),8), ' ', '0'),		--Earnings
	'WK ',													--EarningsPeriod
	REPLACE(STR(REPLACE(CONVERT(decimal(6, 3), DI.Field38),'.',''),6),' ', '0')	--EmployeePostTaxContribution
FROM DataInGeneric DI
WHERE DI.mapEmployersID = @intEmployersID
	AND DI.mapJobsID = @intJobsID
	AND DI.Field23 IS NOT NULL

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR 		      

/*****************************************************************************          
 TCS Mapping - NY Coverage Record Mapping         
******************************************************************************/           
SET @varLogMsg = 'TCS Mapping - NY Coverage Record Mapping'   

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
	'0008',													--Product
	REPLACE(STR(DI.Field25,8),' ', '0'),					--Policy
	DI.Field28,												--Division
	DI.Field31,												--PolicyEligibilityGroupClass
	DI.Field34,												--Choice
	CONVERT(varchar(10), CONVERT(datetime, DI.Field37), 101),	--EffectiveDateofEmployeeCoverage		
	CONVERT(varchar(10), CONVERT(datetime, DI.Field19), 101),	--CoverageTerminationDate
	REPLACE(STR(REPLACE(CONVERT(DECIMAL(10,2),CONVERT(DECIMAL(10,2), DI.Field41)/52),'.',''),8), ' ', '0'),		--Earnings
	'WK ',													--EarningsPeriod
	REPLACE(STR(REPLACE(CONVERT(decimal(6, 3), DI.Field40),'.',''),6),' ', '0')	--EmployeePostTaxContribution
FROM DataInGeneric DI
WHERE DI.mapEmployersID = @intEmployersID
	AND DI.mapJobsID = @intJobsID
	AND DI.Field25 = '457915'

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR 

/*****************************************************************************          
 TCS Mapping - NJ Coverage Record Mapping         
******************************************************************************/           
SET @varLogMsg = 'TCS Mapping - NJ Coverage Record Mapping'   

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
	'0043',													--Product
	REPLACE(STR(DI.Field25,8),' ', '0'),					--Policy
	DI.Field28,												--Division
	DI.Field31,												--PolicyEligibilityGroupClass
	DI.Field34,												--Choice
	CONVERT(varchar(10), CONVERT(datetime, DI.Field37), 101),	--EffectiveDateofEmployeeCoverage		
	CONVERT(varchar(10), CONVERT(datetime, DI.Field19), 101),	--CoverageTerminationDate
	REPLACE(STR(REPLACE(CONVERT(DECIMAL(10,2),CONVERT(DECIMAL(10,2), DI.Field41)/52),'.',''),8), ' ', '0'),		--Earnings
	'WK ',													--EarningsPeriod
	REPLACE(STR(REPLACE(CONVERT(decimal(6, 3), DI.Field40),'.',''),6),' ', '0')	--EmployeePostTaxContribution
FROM DataInGeneric DI
WHERE DI.mapEmployersID = @intEmployersID
	AND DI.mapJobsID = @intJobsID
	AND DI.Field25 = '104939'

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
	'0015',													--Product
	REPLACE(STR(DI.Field24,8),' ', '0'),					--Policy
	DI.Field27,												--Division
	DI.Field30,												--PolicyEligibilityGroupClass
	DI.Field33,												--Choice
	CONVERT(varchar(10), CONVERT(datetime, DI.Field36), 101),	--EffectiveDateofEmployeeCoverage		
	CONVERT(varchar(10), CONVERT(datetime, DI.Field19), 101),	--CoverageTerminationDate
	REPLACE(STR(REPLACE(CONVERT(DECIMAL(10,2),CONVERT(DECIMAL(10,2), DI.Field41)/12),'.',''),8), ' ', '0'),		--Earnings
	'MO ',													--EarningsPeriod
	REPLACE(STR(REPLACE(CONVERT(decimal(6, 3), DI.Field39),'.',''),6),' ', '0')	--EmployeePostTaxContribution
FROM DataInGeneric DI
WHERE DI.mapEmployersID = @intEmployersID
	AND DI.mapJobsID = @intJobsID
	AND DI.Field24 IS NOT NULL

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
	AND( mapJobsID = @intJobsID )
	
DELETE FROM DataOutTCSDeduction
WHERE (CustomerNumber IS NULL) 	
	AND( mapJobsID = @intJobsID )
	
DELETE FROM DataOutTCSFMLA1
WHERE (CustomerNumber IS NULL) 	
	AND( mapJobsID = @intJobsID )
	
DELETE FROM DataOutTCSFMLA2
WHERE (CustomerNumber IS NULL) 	
	AND( mapJobsID = @intJobsID )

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
