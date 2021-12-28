
--EXEC sp_BATL_JobLogic_Starwood_Marrpay_Payroll 22025,4851,3,1,1,1,1                      

CREATE PROCEDURE [STAGE].[sp_BATL_JobLogic_Starwood_Marrpay_Payroll]                        
      (                          
       @intClientID    as int,                           
       @intJobID      as int,                        
       @intSystemID  as int,                        
       @intJobRunLogID  as int,                        
       @intTestMode    as int,                          
       @intAuditMode    as int,                          
       @intTrackChanges as int                          
      )                          
                        
                        
                      
AS                        
BEGIN                      
                        
/******************************************************************                        
Purpose : This Proc will run job-specific logic for the Starwood Marrpay Payroll (Job# 4851)                       
                        
Inputs  :   @intClientID                        
   @intJobID                        
   @intSystemID                        
   @intJobRunLogID                        
   @intTestMode                        
   @intAuditMode                      
   @intTrackChanges                      
Returns :   None                        
                        
Authors : G FINN 12-Jan-2011                      
                        
History:   
	11/29/2016    Scott Powell    QC 206963, New SP, initial clone of sp_BATL_JobLogic_Starwood_Payroll. 
	03/30/2017    Scott Powell    QC 206963, add list of divisions to exclude from processing.                      
                        
Notes:                          
                        
*******************************************************************/                        
                        
DECLARE @varMessage VARCHAR(255)                        
DECLARE @varSPName VARCHAR(50)                        
                        
DECLARE @varStoredProc VARCHAR(200)                        
DECLARE @varLogMsg  VARCHAR(500)                        
DECLARE @nDetailRecordCount INT                        
DECLARE @vcRegValue VARCHAR(255)                    
                     
DECLARE @dteCurrentDate DATETIME                      
DECLARE @dteBeginDate DATETIME                      
                      
/*                        
 DECLARE @intClientID  int                        
 DECLARE @intJobID   int                        
 DECLARE @intJobRunLogID  int                        
 DECLARE @intTestMode  int                        
 DECLARE @intAuditMode  int                        
 DECLARE @intTrackChanges int                        
                        
 SET  @intClientID  = 22025                       
 SET  @intJobID    = 4851                      
 SET  @intJobRunLogID  = -1                        
 SET  @intTestMode   = 1                        
 SET  @intAuditMode  = 0                        
 SET  @intTrackChanges = 0                        
*/                        
                        
BEGIN TRY                      
                        
SET @varStoredProc = 'sp_BATL_JobLogic_Starwood_Marrpay_Payroll'                         
                      
                       
/******************************************************************                        
  Set Run Date                        
*******************************************************************/                         
SET @varLogMsg = 'Set Run Date'                         
                        
EXEC sp_mapGetDBRegValue @intClientID,                         
       @intJobID,                         
       'JobRunDate',                        
       @vcRegValue OUTPUT                        
                               
IF (@vcRegValue IS NULL OR ISDATE(@vcRegValue) = 0)                        
BEGIN                        
 SET @dteCurrentDate = CONVERT(varchar(10), GetDate(), 110)                        
END                        
ELSE                        
BEGIN                        
 SET @dteCurrentDate = CONVERT(varchar(10), @vcRegValue, 110)                         
END                        
                        
SET @vcRegValue = NULL                        
                        

                      
EXEC sp_mapGetDBRegValue @intClientID,                   
       @intJobID,                   
       'CustomJobBeginDate',                  
       @vcRegValue OUTPUT                  

IF (@vcRegValue IS NULL OR ISDATE(@vcRegValue) = 0)                  
BEGIN                  
SET @dteBeginDate =   DATEADD(Day,-6,@dteCurrentDate)                      
END                  
ELSE                  
BEGIN                  
 SET @dteBeginDate = CONVERT(varchar(10), @vcRegValue, 101)                   
END                  
                  
SET @vcRegValue = NULL    
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg                         
                        
                      
/******************************************************************                        
  Detail Record Mapping                        
*******************************************************************/                        
                         
SET @varLogMsg = 'Detail Record Mapping';                      
                        
                

 IF OBJECT_ID('tempdb..#WeeklyAmounts') IS NOT NULL
        DROP TABLE #WeeklyAmounts;    
  
 IF OBJECT_ID('tempdb..#WeeklyPaymentAmounts') IS NOT NULL
        DROP TABLE #WeeklyPaymentAmounts;    

 Create table #WeeklyAmounts
(
	MemberID			int,
	ClaimID				int,
	ClaimPaymentID		int,
	PaymentPeriodBeginDate	varchar(10),
	PaymentPeriodEndDate	varchar(10),
	GrossWeeklyBenefit	decimal(15,2),
) 

Create table #WeeklyPaymentAmounts
(
	MemberID			int,
	ClaimID				int,
	ClaimPaymentID		int,
	GrossWeeklyBenefit	decimal(15,2)
)

IF OBJECT_ID('tempdb..#WeeklyAmountsSummary') IS NOT NULL
        DROP TABLE #WeeklyAmountsSummary;   
		
IF OBJECT_ID('tempdb..#WeeklyPaymentAmountsSummary') IS NOT NULL
        DROP TABLE #WeeklyPaymentAmountsSummary;   

Create table #WeeklyAmountsSummary
(
	MemberID			int,
	ClaimID				int,
	ClaimPaymentID		int,
	PaymentPeriodBeginDate	varchar(10),
	PaymentPeriodEndDate	varchar(10),
	GrossWeeklyBenefit	decimal(15,2),
)

Create table #WeeklyPaymentAmountsSummary
(
	MemberID			int,
	ClaimID				int,
	ClaimPaymentID		int,
	GrossWeeklyBenefit	decimal(15,2)
) 
 

INSERT INTO #WeeklyAmounts
SELECT                  
	CP.MemberID,                    
	CP.ClaimID,                        
	CP.ClaimPaymentID,                 
	REPLACE(CONVERT(varchar(10), CP.PaymentPeriodBeginDate, 110),'-',''),                           
	REPLACE(CONVERT(varchar(10), CP.PaymentPeriodEndDate, 110),'-',''),                         
	CASE   --GrossWeeklyBenefit                                          
		WHEN COMPRef.ComponentCode in ('BB','RBB','PBB','MIN','PER') AND CP.PaymentPeriodBeginDate BETWEEN COMP.BeginDate and COMP.EndDate  THEN  
			COMP.ComponentAmount
		Else 0                
	END                                 
FROM DataIOComponentPayee COMP                          
	INNER JOIN  DataIOClaimPayment CP                      
	ON  COMP.ClaimID = CP.ClaimID  AND COMP.mapJobID = CP.mapJobID                         
	INNER JOIN basComponentRefTable COMPRef                          
	ON COMP.ComponentCode = COMPRef.ComponentCode AND COMP.mapJobID = COMPRef .mapJobID                       
WHERE                      
  COMP.mapJobID = @intJobID              


INSERT INTO #WeeklyAmountsSummary
SELECT
	MemberID,
	ClaimID,
	ClaimPaymentID,
	PaymentPeriodBeginDate,
	PaymentPeriodEndDate,
	SUM(ISNULL(GrossWeeklyBenefit,0)) as GrossWeeklyBenefit
FROM #WeeklyAmounts
GROUP BY	MemberID,
			ClaimID,
			ClaimPaymentID,
			PaymentPeriodBeginDate,
			PaymentPeriodEndDate


INSERT INTO #WeeklyPaymentAmounts
SELECT DISTINCT
 CPD.MemberID,
 PAY.ClaimID,                        
 PAY.ClaimPaymentID,                              
 CASE --GrossBenefitForPeriod                               
 WHEN CPD.ComponentCode IN ('BB','PBB','RBB','MIN','PER') OR COMPRef.ComponentCategoryCode='BEN' OR COMPRef.BasicBenefitIndicatorCode='Y' THEN                      
  CPD.ComponentAmount  
 Else 0                    
 END                      
FROM #WeeklyAmounts PAY                
INNER JOIN                
  DataIOClaimPaymentDetail CPD                      
  ON  CPD.ClaimPaymentID  = PAY.ClaimPaymentID And CPD.ClaimID  = PAY.ClaimID                 
 INNER JOIN basComponentRefTable COMPRef                          
  ON CPD.ComponentCode = COMPRef.ComponentCode AND CPD.mapJobID = COMPRef.mapJobID                     
 WHERE                      
CPD.mapJobID = @intJobID                          


INSERT INTO #WeeklyPaymentAmountsSummary
SELECT
	MemberID,
	ClaimID,
	ClaimPaymentID,
	SUM(ISNULL(GrossWeeklyBenefit,0)) as GrossWeeklyBenefit
FROM #WeeklyPaymentAmounts
GROUP BY	MemberID,
			ClaimID,
			ClaimPaymentID

                      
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
 Field2,                      
 Field3,                      
 Field4,                      
 Field5,                      
 Field6,                      
 Field7,                      
 Field8,                      
 Field9,                      
 Field10,                      
 Field11                      
)                        
SELECT DISTINCT                      
 @intJobID,                          -- mapJobID                        
 @intJobRunLogID,                    -- mapJobRunLogID                        
 0,                                  -- mapDirectionFlag                        
 @intSystemID,                       -- mapSystemID                        
 @intClientID,                       -- mapClientID                        
 'D',                                -- mapRecordType                        
 CP.ClaimID,                         -- KeyField1                        
 CP.ClaimPaymentID,                  -- KeyField2                        
 ISNULL(ELIG.EmployeeID,'000000000'),-- KeyField3    
 '530',                              -- Field1 Transaction code
 '001',                              -- Field2 Batch Number 
 'STW',                              -- Field3 Source Code
 replicate(' ',7),                   -- Field4 Filler (7 spaces)
 convert(varchar(1),'0') + REPLACE(MEM.SSN,'-',''),        -- Field5 SSN (need leading zeroes - length of 10??) 
 replicate(' ',51),                  -- Field6 Filler (51 spaces)
 '57',                               -- Field7 Misc Addl Code 
 replicate(' ',3),                   -- Field8 Hours (not using now, 3 spaces) 
-- RIGHT(replicate('0',6) + Replace(Convert(varchar(7),WAS.GrossWeeklyBenefit),'.',''),6),       -- Field9 Gross Payment Amount 
 RIGHT(replicate('0',6) + Replace(Convert(varchar(7),WPAS.GrossWeeklyBenefit),'.',''),6),       -- Field9 Gross Payment Amount 
 --SUBSTRING('000000000' + ISNULL(ELIG.EmployeeID,'000000000'),LEN('000000000' + ISNULL(ELIG.EmployeeID,'000000000'))-8,9),  -- Field10  Employee ID
 replicate(' ',11),                  -- Field 10 Employee id (spaces for now) 
 replicate(' ',41)                   -- Field11 Filler (41 spaces)                       
                 
 FROM                 
 DataIOClaimPayment CP                 
 LEFT JOIN DataIOMember MEM                      
  ON  CP.MemberID = MEM.MemberID AND MEM.mapJobID =@intJobID                
 INNER JOIN  DataIOClaimantInfo CI                        
  ON  CP.ClaimID = CI.ClaimID  AND CI.mapJobID=@intJobID                        
 INNER JOIN DataIOIndividualAgreement IA                          
--  ON CP.ClaimID = IA.ClaimID   AND IA.mapJobID =@intJobID AND IA.DivisionID <> '0008'                     
  ON CP.ClaimID = IA.ClaimID   AND IA.mapJobID =@intJobID
  -- lsh 12/12/17 - TASK0207972 -- commented out following line.
  --AND IA.DivisionID not in ('0003','0026','0043','0142','0177','0188','0246','0321','0438','0531','0581','0622','0657','0676','0812','0981','0985','0989')                     
 INNER JOIN  DataIOSTDClaimCoverage STD                        
  ON  CP.ClaimID = STD.ClaimID  AND STD.mapJobID =@intJobID                
 LEFT JOIN DataIOTCSDemo ELIG                    
   ON  REPLACE(MEM.SSN,'-','') = ELIG.EmployeeTaxPayerId  AND MEM.mapJobID = ELIG.mapJobID                       
 LEFT JOIN dwMapRecord8 R8                    
   ON  R8.EmployeeIdentifier = ELIG.EmployeeId  AND R8.mapJobID = ELIG.mapJobID 
 LEFT JOIN #WeeklyAmountsSummary WAS	
   ON CP.ClaimID =  WAS.ClaimID and CP.ClaimPaymentID = WAS.ClaimPaymentID
 LEFT JOIN #WeeklyPaymentAmountsSummary WPAS	
   ON CP.ClaimID =  WPAS.ClaimID and CP.ClaimPaymentID = WPAS.ClaimPaymentID
                 
WHERE CP.mapJobId=@intJobID  
                      
SET @nDetailRecordCount=@@ROWCOUNT                      
                      
EXEC sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg                         
                        
                        
END TRY                      
                        
                      
                      
BEGIN CATCH                       
                      
	--Get the SP Name
	Select @varSPName = OBJECT_NAME(@@PROCID)
                      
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
END
