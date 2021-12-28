CREATE PROCEDURE stage.sp_TCS_JobLogic_Tenet_P01_LTDPayroll 
(                
 @intClientID  as int,                
 @intJobID   as int,                
 @intSystemID  as int,                
 @intJobRunLogID  as int,                
 @intTestMode  as int,                
 @intAuditMode  as int,                
 @intTrackChanges as int                
)                
AS              
              
/******************************************************************                
Purpose : This Proc will run job-specific logic for the Tenet P01  Payroll File                
                
Inputs  : @intClientID                
   @intJobID                
   @intSystemID                
   @intJobRunLogID                
   @intTestMode                
   @intAuditMode                
   @intTrackChanges                
                
Returns :   None                
                
Authors : G FINN 17-Jan-2011                
                
History: Jeremy Gannaway   10/07/2013                
    -Replaced CTEs with Temp Tables to improve performance      
        
    Seamus Cunningham: Aug-28-2014 --QC:195293       
    - updated code to stop duplicates being created in temp table NonPayablePeriods     
      
    Seamus Cunningham: Aug-28-2014 --QC:196010       
    - added logic to handle setting JobRunDate in the Job Registery     
    - Note: When setting JobRunDate the BAS – DataLoaderConfig - BASPeriodEndOffset needs to be set also.                
     
Notes:                
    
--EXEC DBA.StageToDbo                 
*******************************************************************/                
                
DECLARE @varMessage VARCHAR(255)                
DECLARE @varSPName VARCHAR(100)                
                
DECLARE @varLogMsg  VARCHAR(500)                
               
--------------------------------------------------------------------------------------------      
--QC:196010               
Declare @RunDate   DateTime        
DECLARE @vcRegValue   varchar(255)      
--------------------------------------------------------------------------------------------             
           
DECLARE @dteCurrentDate DATETIME                
DECLARE @dtePayrollBeginDate DATETIME                
DECLARE @dtePayrollEndDate DATETIME                
                
/*                
 DECLARE @intClientID  int                
 DECLARE @intJobID   int                
 DECLARE @intSystemID int                
 DECLARE @intJobRunLogID  int                
 DECLARE @intTestMode  int                
 DECLARE @intAuditMode  int                
 DECLARE @intTrackChanges int                
                
 SET  @intClientID  = 22027                
 SET  @intJobID    = 1472                
 SET  @intSystemID  = 3                
 SET  @intJobRunLogID  = -1                
 SET  @intTestMode   = 1                
 SET  @intAuditMode  = 0                
 SET  @intTrackChanges = 1                
*/                
                
BEGIN TRY                
                
SET DATEFORMAT MDY                
                
SET @varSPName = 'sp_TCS_JobLogic_Tenet_P01_LTDPayroll'                
      
--------------------------------------------------------------------------------------------       
--QC:196010 - added logic to handle setting JobRunDate in the Job Registery          
/******************************************************************        
 Set Prior Weekly Pay Period Dates -> Previous Friday - Thurday      
*******************************************************************/         
Set @varLogMsg = 'Get Pay Period Dates.'         
        
Exec sp_mapGetDBRegValue @intClientID,         
      @intJobID,         
      'JobRunDate',        
      @vcRegValue OUTPUT        
               
If (@vcRegValue Is Null or IsDate(@vcRegValue) = 0)        
 Begin        
  -- End Date set to Previous Thursday      
   SET @dtePayrollEndDate = dbo.mapGetBusinessDate(10,101)          
  SET @dtePayrollBeginDate = DATEADD(day,-6,@dtePayrollEndDate)                  
  SET @dtePayrollEndDate = @dtePayrollEndDate + '23:59:59.000'      
 End        
Else        
 Begin        
  Set @runDate = Convert (DateTime, @vcRegValue)      
        
  -- End Date set to Previous Thursday      
  SET @dtePayrollEndDate = CONVERT(      
  VARCHAR(10),      
  (Select CASE       
   WHEN DATEPART(dw,@RunDate) >=6 THEN              
    DATEADD(day,5-DATEPART(dw,@RunDate),@RunDate)              
   ELSE              
    DATEADD(day,5-DATEPART(dw,@RunDate)-7,@RunDate)      
   END),      
  101)       
           
  SET @dtePayrollBeginDate = DATEADD(day,-6,@dtePayrollEndDate)                  
  SET @dtePayrollEndDate = @dtePayrollEndDate + '23:59:59.000'      
 End        
        
Set @vcRegValue = Null        
      
Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg         
SET @varLogMsg = 'BeginDate: ' + CONVERT(VARCHAR, @dtePayrollBeginDate, 20)      
Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg         
SET @varLogMsg = 'EndDate: ' + CONVERT(VARCHAR, @dtePayrollEndDate, 20)      
Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg         
--------------------------------------------------------------------------------------------                   
               
/******************************************************************                
  Detail Record Mapping                
*******************************************************************/                
                
SET @varLogMsg = 'Detail Record Mapping';                
                
--Create temp tables to store data                
SELECT DISTINCT                
 LTD.ClaimID,                
 REPLACE(MEM.SSN,'-','') as SSN,                
 ISNULL(DATEADD(DAY,1,LTD.UserEliminationPeriodEndDate),DATEADD(DAY,1,LTD.PlanEliminationPeriodEndDate)) as BenefitBeginDate,                
 CASE                 
  WHEN (MAX(CP.PaymentPeriodEndDate) > @dtePayrollEndDate) OR MAX(CP.PaymentPeriodEndDate) IS NULL OR CS.ClaimStatusEventCode='OP' THEN '00000000'                 
  ELSE REPLACE(CONVERT(varchar(10), MAX(CP.PaymentPeriodEndDate), 110),'-','')                 
 END as BenefitEndDate,                
 RTRIM(MEM.NameLast) + ', ' + RTRIM(MEM.NameFirst) + ' ' + RTRIM(MEM.NameMiddle) as EmployeeName                
INTO #LTDClaims                
FROM DataIOLTDClaimCoverage LTD                
 INNER JOIN DataIOClaimStatus CS                
  ON LTD.ClaimID = CS.ClaimID                
  AND LTD.mapJobID = CS.mapJobID                
 LEFT JOIN DataIOClaimPayment CP                
  ON LTD.ClaimID = CP.ClaimID                
  AND LTD.mapJobID = CP.mapJobID                
 INNER JOIN DataIOMember MEM                
  ON LTD.MemberID = MEM.MemberID                 
  AND LTD.mapJobID = MEM.mapJobID                
WHERE LTD.mapJobID = @intJobID                 
 AND LTD.mapErrorCode IS NULL                
GROUP BY LTD.ClaimID,MEM.SSN, LTD.UserEliminationPeriodEndDate, LTD.PlanEliminationPeriodEndDate, MEM.NameLast, MEM.NameFirst, MEM.NameMiddle, CS.ClaimStatusEventCode, CS.ClaimStatusTypeCode                
                
--------------------------------------------------------------------            
-- #NonPayablePeriods   QC:195293   
-- updated code to stop duplicates being created in temp table NonPayablePeriods      
--------------------------------------------------------------------            
  -- Step1:             
  -- Select Data From DataIOClaimPaymentDetail             
  -- to use in #NonPayablePeriods            
  --------------------------------------------------------------------            
  SELECT DISTINCT              
 CPD.ClaimId,              
  CPD.BeginDate,              
  CPD.EndDate             
  Into #Temp            
  FROM DataIOClaimPaymentDetail CPD              
  INNER JOIN #LTDClaims LTD               
  ON LTD.ClaimId = CPD.ClaimID              
  WHERE CPD.mapJobID = @intJobID               
  AND CPD.BeginDate <=@dtePayrollEndDate  
  --------------------------------------------------------------------            
  -- Step2:             
  -- ADD RowNumber and TotalNumberRows            
  -- Store results INTO #NonPayablePeriods             
  --------------------------------------------------------------------            
  Select ClaimId,BeginDate,EndDate,            
  ROW_NUMBER() OVER (PARTITION BY ClaimId order by BeginDate ASC) AS RowNumber,            
  (SELECT COUNT(ClaimID) FROM #Temp WHERE ClaimID=TMP.ClaimID) AS TotalNumberRows              
  INTO #NonPayablePeriods             
  From #Temp TMP Order by BeginDate, ClaimID            
            
  DROP TABLE #Temp             
/*******************************************************************/            
              
--Insert the Data into the DATAIOGeneric Table                
INSERT INTO  DataIOGeneric                
(                
 mapJobID,                
 mapJobRunLogID,                
 mapDirectionFlag,                
 mapSystemID,                
 mapClientID,                
 mapRecordType,                
 KeyField1,                
 KeyField2,                
 KeyField3,                
 Field1,                
 Field3,                
 Field4,                
 Field5                
)                
SELECT DISTINCT                
 @intJobID,     -- mapJobID                
 @intJobRunLogID,   -- mapJobRunLogID                
 0,       -- mapDirectionFlag                
 @intSystemID,    -- mapSystemID                
 @intClientID,    -- mapClientID                
 'D',      -- mapRecordType                
 LTD.SSN,     -- KeyField1                
 LTD.ClaimId,    -- KeyField2                
 LTD.BenefitBeginDate,  -- KeyField3                
 LTD.SSN,     -- Field1                
 LTD.EmployeeName,   -- Field3                
 REPLACE(CONVERT(varchar(10), LTD.BenefitBeginDate, 110),'-',''), -- Field4                
 LTD.BenefitEndDate   -- Field5                
FROM                
 #LTDClaims LTD                
WHERE                
 NOT Exists (SELECT TOP 1 * FROM #NonPayablePeriods NPP WHERE  NPP.ClaimID = LTD.ClaimID)                
                
UNION                
                
SELECT DISTINCT                
 @intJobID,     -- mapJobID                
 @intJobRunLogID,   -- mapJobRunLogID                
 0,       -- mapDirectionFlag                
 @intSystemID,    -- mapSystemID                
 @intClientID,    -- mapClientID                
 'D',      -- mapRecordType                
 LTD.SSN,     -- KeyField1                
 LTD.ClaimID,    -- KeyField2                
 LTD.BenefitBeginDate,  -- KeyField3                
 LTD.SSN,     -- Field1                
 LTD.EmployeeName,   -- Field3                
 REPLACE(CONVERT(varchar(10), LTD.BenefitBeginDate, 110),'-',''),   -- Field4                
 REPLACE(CONVERT(varchar(10), DATEADD(day,-1,NPP.BeginDate), 110),'-','') -- Field5                
                
FROM                
 #NonPayablePeriods NPP                
INNER JOIN                
 #LTDClaims LTD                
ON                
 LTD.ClaimId = NPP.ClaimID                
WHERE                
 NPP.RowNumber=1                
          
UNION                
                
SELECT DISTINCT                
 @intJobID,     -- mapJobID                
 @intJobRunLogID,   -- mapJobRunLogID                
 0,       -- mapDirectionFlag                
 @intSystemID,    -- mapSystemID                
 @intClientID,    -- mapClientID                
 'D',      -- mapRecordType    
 LTD.SSN,     -- KeyField1                
 LTD.ClaimID,    -- KeyField2                
 DATEADD(day,1,NPP.EndDate),-- KeyField3                
 LTD.SSN,     -- Field1                
 LTD.EmployeeName,   -- Field3                
 REPLACE(CONVERT(varchar(10), DATEADD(day,1,NPP.EndDate), 110),'-',''),  -- Field4                
 LTD.BenefitEndDate   -- Field5                
                    
FROM                
 #NonPayablePeriods NPP                
INNER JOIN                
 #LTDClaims LTD                
ON         
 LTD.ClaimId = NPP.ClaimID                
WHERE                
 NPP.RowNumber=NPP.TotalNumberRows  AND DATEADD(day,1,NPP.EndDate) <=@dtePayrollEndDate                
                
UNION                
                
SELECT DISTINCT                
 @intJobID,     -- mapJobID                
 @intJobRunLogID,   -- mapJobRunLogID                
 0,       -- mapDirectionFlag                
 @intSystemID,    -- mapSystemID                
 @intClientID,    -- mapClientID                
 'D',      -- mapRecordType                
 LTD.SSN,     -- KeyField1                
 LTD.ClaimID,    -- KeyField2                
(SELECT  DATEADD(day,1,EndDate) FROM #NonPayablePeriods WHERE RowNumber = NPP.RowNumber-1 AND ClaimID = NPP.ClaimID), -- KeyField3                
 LTD.SSN,     -- Field1                
 LTD.EmployeeName,   -- Field3                
 (SELECT  REPLACE(CONVERT(varchar(10), DATEADD(day,1,EndDate), 110),'-','') FROM #NonPayablePeriods WHERE RowNumber = NPP.RowNumber-1 AND ClaimID = NPP.ClaimID), -- Field4                
 REPLACE(CONVERT(varchar(10), DATEADD(day,-1,NPP.BeginDate), 110),'-','') -- Field4                
                
FROM                
 #NonPayablePeriods NPP                
INNER JOIN                
 #LTDClaims LTD                
ON                
 LTD.ClaimId = NPP.ClaimID                
WHERE                
 NPP.RowNumber <>1  AND DATEADD(day,1,(SELECT  DATEADD(day,1,EndDate) FROM #NonPayablePeriods WHERE RowNumber = NPP.RowNumber-1 AND ClaimID = NPP.ClaimID)) <=@dtePayrollEndDate                
                
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg                
                
DROP TABLE #LTDClaims                
DROP TABLE #NonPayablePeriods                
                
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
   EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, 'Error', @varMessage, 0 ,0                
                
   RAISERROR(@varMessage, 16, 1)                
                
END CATCH 

go
dba.stagetodbo
go
