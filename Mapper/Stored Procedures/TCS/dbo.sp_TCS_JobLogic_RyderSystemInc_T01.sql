CREATE PROCEDURE stage.sp_TCS_JobLogic_RyderSystemInc_T01          
(            
	@intEmployersID   as int,             
	@intJobsID      as int,            
	@intLogLoadID    as int,            
	@intTestMode    as int,
	@intAuditMode  as int,          
	@intTrackChanges as int          
)            
          
AS          
          
/**************************************************************************
Purpose :	This Proc will run job-specific logic for Ryder System Inc
          
Inputs  :	EmployersID           
			JobID          
			LoadLogID          
			TestMode          
           
Returns :   None          
          
Authors :	Sean Macklin	QC#98921   09/21/2010          
          
History:	Sean Macklin	12-Jan-2011		Modify Choice mapping for STD to Option Code field from data rather than
											converting based on Company Code.
			Sean Macklin	19-Jan-2011		Modify Earnings for STD to be based on Annual Base Pay.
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
          
EXEC  [dbo].sp_TCS_JobLogic_RyderSystemInc_T01		  @intEmployersID,           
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
          
SET @varStoredProc = 'sp_TCS_JobLogic_RyderSystemInc_T01'    
SET @customerNumber = '330348932'
SET @customerName = 'Ryder System Inc'      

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
	DI.Field3,												--EmployeeID
	'0469',													--Product
	'00' + DI.Field21,										--Policy  (ReportingStructureCode)
	'0' + DI.Field34,										--Division (CompanyCode)
	DI.Field32,												--PolicyEligibilityGroupClass (EligibilityCodeBenefitGroup)
/*
	Case
		When DI.Field34 In ('012','027','029','040','059','060','069','070','112','127','129','133','140','159','160','169','170') Then '01'
		When DI.Field34 In ('212','227','229','233','240','259','260','269','270')Then '02'
		Else '01'
	End,
*/
	DI.Field20,													--Choice
	Left (Field16,2) + '/' + SubString (Field16,3,2) + '/' + Right (Field16,4),	--EffectiveDateofEmployeeCoverage
	Left (Field17,2) + '/' + SubString (Field17,3,2) + '/' + Right (Field17,4),	--CoverageTerminationDate
	REPLACE(STR(REPLACE(CONVERT(DECIMAL(10,2),ROUND(CONVERT(DECIMAL(12,4), CONVERT(MONEY,DI.Field35, 2))/52,2,1)),'.',''),8), ' ', '0'),					--Earnings
	'WK ',													--EarningsPeriod
	'000000'												--EmployeePostTaxContribution
FROM DataInGeneric DI
WHERE DI.mapEmployersID = @intEmployersID
	AND DI.mapJobsID = @intJobsID
	AND DI.Field21 In ('586052','586055')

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
	DI.Field3,												--EmployeeID
	Case DI.Field21
		When '586051' Then '0015'
		When '586054' Then '0038'
	End,													--Product
	'00' + DI.Field21,										--Policy
	'0' + DI.Field34,										--Division
	DI.Field32,												--PolicyEligibilityGroupClass													
	Case
		When DI.Field19 = '520'			Then '01'
		When DI.Field20 In ('5B','H4')	Then '02'
		When DI.Field20 In ('6B','H5')	Then '03'
		When DI.Field20 In ('5M','H6')	Then '04'
		Else '01'
	End,													--Choice
	Left (Field16,2) + '/' + SubString (Field16,3,2) + '/' + Right (Field16,4),	--EffectiveDateofEmployeeCoverage
	Left (Field17,2) + '/' + SubString (Field17,3,2) + '/' + Right (Field17,4),	--CoverageTerminationDate
	REPLACE(STR(REPLACE(CONVERT(DECIMAL(10,2),ROUND(CONVERT(DECIMAL(12,4), CONVERT(MONEY,DI.Field36, 2))/12,2,1)),'.',''),8), ' ', '0'),					--Earnings
	'MO ',													--EarningsPeriod
	Case
		When DI.Field19 = '520'				Then '000000'
		When DI.Field20 In ('5B','6B','5M')	Then '050000'
		When DI.Field20 In ('H4','H5','H6')	Then '100000'
	End														--EmployeePostTaxContribution
FROM DataInGeneric DI
WHERE DI.mapEmployersID = @intEmployersID
	AND DI.mapJobsID = @intJobsID
	AND DI.Field21 In ('586051','586054')
	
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
