CREATE PROCEDURE stage.sp_TCS_JobLogic_Resurrection_T01 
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
Purpose :	This Proc will run job-specific logic for Resurrection          
          
Inputs  :	EmployersID          
			JobID          
			LoadLogID          
			TestMode          
           
Returns :   None          
          
Authors :	Jeremy Gannaway		QC#98237	08/19/2010          
          
History:    Jeremy Gannaway	    QC#148954	12/20/2011
			-Removed Mapping for FMLA1 (moved to DM)
				-Work Mail Street Address for FMLA1
			-Removed Mapping for FMLA2 (moved to DM)
				-EmployeeWorkCity
				-EmployeeWorkPostalCode
				-ManagerEmail
			-Updated OfficeName Mapping
          
Notes:            
          
Sample:          
          
DECLARE @intEmployersID  int          
DECLARE @intJobsID   int          
DECLARE @intLogLoadID  int          
DECLARE @intTestMode  int          
          
SET  @intEmployersID  = 20007          
SET  @intJobsID    = 1410          
SET  @intLogLoadID   = -1          
SET  @intTestMode   = 1          
          
EXEC  [dbo].[sp_TCS_JobLogic_Resurrection_T01]   @intEmployersID,           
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
          
SET @varStoredProc = 'sp_TCS_JobLogic_Resurrection_T01'    
SET @customerNumber = '330949246'
SET @customerName = 'RESURRECTION HEALTH'      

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
	'0031',													--Product
	'00206368',												--Policy
	DI.Field43,												--Division
	'001',													--PolicyEligibilityGroupClass													
	'01',													--Choice
	CONVERT(varchar,CONVERT(datetime, DI.Field27), 101),	--EffectiveDateofEmployeeCoverage
	CONVERT(varchar,CONVERT(datetime, DI.Field28), 101),	--CoverageTerminationDate
	REPLACE(STR(REPLACE(CONVERT(DECIMAL(10,2),ROUND(CONVERT(DECIMAL(12,4), CONVERT(Decimal(12,4),REPLACE(DI.Field29,',','')))/52,2,1)),'.',''),8), ' ', '0'),			--Earnings
	'WK ',													--EarningsPeriod
	'000000'												--EmployeePostTaxContribution
FROM DataInGeneric DI
WHERE DI.mapEmployersID = @intEmployersID
	AND DI.mapJobsID = @intJobsID
	AND DI.Field43 <> '0100'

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
	CASE													--Product
		WHEN DI.Field25 = '001' OR DI.Field25 = '003' THEN '0038'	
		WHEN DI.Field25 = '002' THEN '0015'
		ELSE NULL
	END,
	'00503404',												--Policy
	DI.Field24,												--Division		
	DI.Field25,												--PolicyEligibilityGroupClass
	DI.Field26,												--Choice
	CONVERT(varchar,CONVERT(datetime, DI.Field27), 101),	--EffectiveDateofEmployeeCoverage		
	CONVERT(varchar,CONVERT(datetime, DI.Field28), 101),	--CoverageTerminationDate
	REPLACE(STR(REPLACE(CONVERT(DECIMAL(10,2),ROUND(CONVERT(DECIMAL(12,4), CONVERT(Decimal(12,4),REPLACE(DI.Field29,',','')))/12,2,1)),'.',''),8), ' ', '0'),			--Earnings
	'MO ',													--EarningsPeriod
	CASE													--EmployeePostTaxContribution
		WHEN DI.Field25 = '002' AND DI.Field26 = '02' THEN '049000'
		ELSE '000000'
	END
FROM DataInGeneric DI
WHERE DI.mapEmployersID = @intEmployersID
	AND DI.mapJobsID = @intJobsID
	AND DI.Field24 IS NOT NULL								--LTD Division is not blank  
	AND DI.Field25 IS NOT NULL								--PEG is not blank
	AND DI.Field26 IS NOT NULL								--Choice is not blank  
	AND NOT (DI.Field25 = '001' AND DI.Field26 = '02')		--Peg can't be 001 when choice is 02  
	
EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR 		

/*****************************************************************************          
 TCS Mapping - OfficeName Mapping         
******************************************************************************/           
SET @varLogMsg = 'TCS Mapping - OfficeName Mapping'   

UPDATE DOFMLA2
SET OfficeName = CASE
	WHEN DI.Field25='001' AND DI.Field38 ='0060' THEN UPPER('Resurrection Medical Group')
	WHEN DI.Field25='002' AND DI.Field38 ='0060' THEN UPPER('Resurrection Medical Group')
	WHEN DI.Field25='001' AND DI.Field38 ='0062' THEN UPPER('Resurrection Medical Group Physicians')
	WHEN DI.Field25='001' AND DI.Field38 ='0100' THEN UPPER('RHC Officers')
	WHEN DI.Field25='002' AND DI.Field38 ='0100' THEN UPPER('RHC Officers')
	WHEN DI.Field25='001' AND DI.Field38 ='0111' THEN UPPER('Home Health Care')
	WHEN DI.Field25='002' AND DI.Field38 ='0111' THEN UPPER('Home Health Care')
	WHEN DI.Field25='001' AND DI.Field38 ='0200' THEN UPPER('Resurrection Medical Center')
	WHEN DI.Field25='002' AND DI.Field38 ='0200' THEN UPPER('Resurrection Medical Center')
	WHEN DI.Field25='001' AND DI.Field38 ='0201' THEN UPPER('Resurrection Medical Center Physicians')
	WHEN DI.Field25='001' AND DI.Field38 ='0220' THEN UPPER('Holy Family')
	WHEN DI.Field25='002' AND DI.Field38 ='0220' THEN UPPER('Holy Family')
	WHEN DI.Field25='002' AND DI.Field38 ='0222' THEN UPPER('Holy Family Physicians')
	WHEN DI.Field25='001' AND DI.Field38 ='0300' THEN UPPER('Our Lady of Resurrection Hospital')
	WHEN DI.Field25='002' AND DI.Field38 ='0300' THEN UPPER('Our Lady of Resurrection Hospital')
	WHEN DI.Field25='001' AND DI.Field38 ='0301' THEN UPPER('Our Lady of Resurrection Hospital Physicians')
	WHEN DI.Field25='001' AND DI.Field38 ='0310' THEN UPPER('St. Francis Hospital')
	WHEN DI.Field25='002' AND DI.Field38 ='0310' THEN UPPER('St. Francis Hospital')
	WHEN DI.Field25='001' AND DI.Field38 ='0312' THEN UPPER('St. Francis Hospital Physicians')
	WHEN DI.Field25='001' AND DI.Field38 ='0400' THEN UPPER('Senior Services')
	WHEN DI.Field25='002' AND DI.Field38 ='0400' THEN UPPER('Senior Services')
	WHEN DI.Field25='001' AND DI.Field38 ='0410' THEN UPPER('West Lake - NO LONGER SENDING ACTIVE EES')
	WHEN DI.Field25='002' AND DI.Field38 ='0410' THEN UPPER('West Lake - NO LONGER SENDING ACTIVE EES')
	WHEN DI.Field25='001' AND DI.Field38 ='0412' THEN UPPER('West Lake Physicians - NO LONGER SENDING ACTIVE EES')
	WHEN DI.Field25='001' AND DI.Field38 ='0520' THEN UPPER('St. Joseph Hospital')
	WHEN DI.Field25='002' AND DI.Field38 ='0520' THEN UPPER('St. Joseph Hospital')
	WHEN DI.Field25='001' AND DI.Field38 ='0522' THEN UPPER('St. Joseph Hospital Physcicians')
	WHEN DI.Field25='001' AND DI.Field38 ='0600' THEN UPPER('Resurrection Behavioral Health (RBH)')
	WHEN DI.Field25='002' AND DI.Field38 ='0600' THEN UPPER('Resurrection Behavioral Health (RBH)')
	WHEN DI.Field25='001' AND DI.Field38 ='0602' THEN UPPER('Resurrection Behavioral Health (RBH) Physicians')
	WHEN DI.Field25='001' AND DI.Field38 ='0700' THEN UPPER('St. Elizabeth Hospital')
	WHEN DI.Field25='002' AND DI.Field38 ='0700' THEN UPPER('St. Elizabeth Hospital')
	WHEN DI.Field25='001' AND DI.Field38 ='0702' THEN UPPER('St. Elizabeth Hospital Physicians')
	WHEN DI.Field25='001' AND DI.Field38 ='0800' THEN UPPER('St. Mary Hospital')
	WHEN DI.Field25='002' AND DI.Field38 ='0800' THEN UPPER('St. Mary Hospital')
	WHEN DI.Field25='001' AND DI.Field38 ='0802' THEN UPPER('St. Mary Hospital Physicians')
	WHEN DI.Field25='001' AND DI.Field38 ='0850' THEN UPPER('West Suburban')
	WHEN DI.Field25='002' AND DI.Field38 ='0850' THEN UPPER('West Suburban')
	WHEN DI.Field25='001' AND DI.Field38 ='0852' THEN UPPER('West Suburban Physicians - NO LONGER SENDING ACTIVE EES')
	WHEN DI.Field25='003' AND DI.Field38 ='0852' THEN UPPER('West Suburban Physicians - NO LONGER SENDING ACTIVE EES')
	WHEN DI.Field25='001' AND DI.Field38 ='0170' THEN UPPER('Resurrection Ambulatory Care Services (RACS)')
	WHEN DI.Field25='002' AND DI.Field38 ='0172' THEN UPPER('Resurrection Ambulatory Care Services (RACS) Physicians')
	ELSE 'NONE'
END
FROM DataOutTCSFMLA2 DOFMLA2
	INNER JOIN DataInGeneric DI
		ON DOFMLA2.EmployeeID = DI.Field1
WHERE DOFMLA2.mapEmployersID = @intEmployersID
	AND DOFMLA2.mapJobsID = @intJobsID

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
