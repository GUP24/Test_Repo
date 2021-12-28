        
        
        
        
        
      --EXEC DBA.STAGETODBO                                    
CREATE PROCEDURE [stage].[sp_BATL_JobLogic_OSI_STD_Payroll_rt]                  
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
                          
/******************************************************************                          
Purpose : This Proc will run logic for OSI STD Payroll (Job Id: 1582)              
                       
                      
                            
Returns :   None                          
                          
Authors : G Finn   05/11/2011                        
                          
History:                           
                          
Notes:                            
                          
*******************************************************************/                          
                          
DECLARE @intError    int                          
DECLARE @varMessage    varchar(255)                          
DECLARE @varSPName    varchar(50)                          
                          
DECLARE @varStoredProc   varchar(200)                          
DECLARE @varLogMsg    varchar(500)                          
DECLARE @vcRegValue    varchar(255)                           
DECLARE @intPayFrequency  int                          
DECLARE @dtPayStart    datetime                          
DECLARE @dtPayEnd    datetime                          
DECLARE @runDate    datetime                          
DECLARE @historicFile   bit                          
/*                          
DECLARE @intClientID  int                          
DECLARE @intJobID   int                          
DECLARE @intJobRunLogID  int                          
DECLARE @intTestMode  int                          
DECLARE @intAuditMode  int                          
DECLARE @intTrackChanges int                          
DECLARE @intSystemID  int                          
                          
SET  @intClientID  = 20027                          
SET  @intJobID    = 1582                        
SET  @intJobRunLogID  = -1                          
SET  @intTestMode   = 1                          
SET  @intAuditMode  = 0                          
SET  @intTrackChanges = 0                          
SEt  @intSystemID  = 3                          
                          
exec sp_BATL_JobLogic_OSI_STD_Payroll                      
       @intClientID    ,                             
       @intJobID      ,                          
       @intSystemID  ,                          
       @intJobRunLogID  ,                          
       @intTestMode    ,                            
       @intAuditMode    ,                            
       @intTrackChanges                             
*/                          
                          
                          
SET @varStoredProc = 'sp_TCS_JobLogic_OSI_STD_Payroll'                           
                          
               
               
               
               
                   
                  
/******************************************************************                          
First create a CTE and store the payment amounts                                   
*******************************************************************/                          
                           
SET @varLogMsg = 'Create a CTE and store the payment amounts';              
               
  --AND               
--(             
--C.ComponentCode IN ('Bb','Rbb','Pbb','Ep','NPP','Slcnt')              
--OR            
--REF.ComponentCategoryCode='Ben'            
--OR            
--REF.BasicBenefitIndicatorCode='Y'            
--)       
WITH PaymentAmounts(RecordID,ClaimID,ClaimPaymentID,ClaimPaymentBeginDate,ClaimPaymentEndDate,EmployeeID,SubscriberID,EarningsCode,FromDate,StartDate,ToDate,ComponentCode,ComponentCategoryCode,BasicBenefitIndicatorCode,PEG,Earnings,ClaimRecieveDate,Division,DisabilityBeginDate,DisabilityEndDate,FullTimeRTWDate,PartTimeRTWDate,SecondaryJurisdictionCode,CustomerCareRep,PAYBENAMT,OFFSETCODE,OFFSETAMT,OFFSET15AMT,OFFSTAMT,OFFPART,WeeklyBenefitSalary) AS                                              (                                                          
  
                        
SELECT          
 CPD.mapRecordId,                                                                                
 CP.ClaimID,                                                 
 CP.ClaimPaymentID,        
 CP.PaymentPeriodBeginDate,        
 CP.PaymentPeriodEndDate,           
 TCSInd.EmployeeID,         
 ME.SubscriberID,                                                                                      
 CASE (CPD.ComponentCode)         
 WHEN 'NPP' THEN 'NPP'         
 WHEN 'EP' THEN 'ELM'        
 WHEN 'SLCNT' THEN '15D'        
 ELSE ISNULL(PEG.Code,'UST')         
 END,         
 CASE WHEN CPD.ComponentCode= 'Slcnt' THEN  CPD.BeginDate               
 ELSE ISNULL((SELECT TOP 1 DATEADD(DAY,1,ENDDATE) FROM DataIOClaimPaymentDetail WHERE ClaimPaymentID = CP.ClaimPaymentID AND ComponentCode='Slcnt'), CPD.BeginDate )          -- FROM Date                        
 END,        
  CPD.BeginDate ,      
 CPD.EndDate,                
 CPD.ComponentCode,   
 COMPRef.ComponentCategoryCode,
 COMPREF.BasicBenefitIndicatorCode,     
 ELIGCOV.PolicyEligibilityGroupClass,          
 REPLACE(ELIGCOV.Earnings,'.','') ,             
 C.ClaimReceiveDate ,          
 IA.DivisionID ,             
 CLI.DisabilityBeginDate,        
 CLI.DisabilityCertifyEndDate,         
 CLI.FulltimeRTWDate ,         
 CLI.ParttimeRTWDate ,        
 CASE WHEN (LEN(CPD.SecondaryJurisdictionCode) >0 ) THEN 'U' + CPD.SecondaryJurisdictionCode END,        
  LTRIM(RTRIM(CustCare.NameLast)) + ',' + LTRIM(RTRIM(CustCare.NameFirst)) ,       
 CASE --PAYBENAMT                             
 WHEN COMPRef.ComponentCategoryCode='BEN' THEN CPD.ComponentAmount                                                                         
 END,          
                                                                               
 CASE --OFFSETCODE                                                                
 WHEN COMPRef.ComponentCategoryCode IN ('OFF','RED') AND CPD.ComponentCode NOT IN ('SLCNT','ERETSD','ERSD','ESTSD','SD','PER')                            
THEN CPD.ComponentCode                                                                                           
 END,                                                                                     
 CASE --OFFSETAMT                                                                    
 WHEN COMPRef.ComponentCategoryCode IN ('OFF','RED') AND CPD.ComponentCode NOT IN ('SLCNT','ERETSD','ERSD','ESTSD','SD','PER')                            
 THEN CPD.ComponentAmount                                                                                           
 END,                                                                     
                                                                               
 CASE --OFFSET15AMT                                                                         
   WHEN CPD.ComponentCode ='SLCNT'              
                              
  THEN CPD.ComponentAmount                                                                                          
 END,              
                                                                        
                                                                                 
 CASE --OFFSTAMT                                                       
  WHEN CPD.ComponentCode IN ('ERETSD','ERSD','ESTSD','SD')              
                               
  THEN CPD.ComponentAmount                                                                                            
 END,                          
                                                 
CASE --OFFPART                                                                         
   WHEN CPD.ComponentCode ='PER'              
                              
  THEN CPD.ComponentAmount                           
 END ,        
 ISNULL((SELECT SUM(ComponentAmount)        
 FROM DataIOComponentPayee COMP          
 INNER JOIN basComponentRefTable COMPRef2                            
 ON COMP.ComponentCode = COMPRef2.ComponentCode AND COMP.mapJobID = COMPRef2.mapJobID AND COMPRef.ComponentCategoryCode='BEN'          
 WHERE COMP.ClaimID=C.ClaimID AND COMP.BeginDate <= CPD.BeginDate  AND COMP.EndDate >= CPD.EndDate AND COMP.mapJobID = CPD.mapJobID)        
 ,(SELECT SUM(ComponentAmount)        
 FROM DataIOComponentPayeeHst COMP          
 INNER JOIN basComponentRefTable COMPRef2                            
 ON COMP.ComponentCode = COMPRef2.ComponentCode AND COMP.mapJobID = COMPRef2.mapJobID AND COMPRef.ComponentCategoryCode='BEN'          
 WHERE COMP.ClaimID=C.ClaimID AND COMP.BeginDate <= CPD.BeginDate  AND COMP.EndDate >= CPD.EndDate AND COMP.mapJobID = CPD.mapJobID))             
                                                  
                                                                                  
 FROM DataIOClaimPayment CP            
 INNER JOIN DataIOClaim C                    
 ON C.ClaimID=CP.ClaimID AND C.mapJobID = CP.mapJobID                                                                                   
 INNER JOIN  DataIOClaimPaymentDetail CPD                                                                                  
  ON  CP.ClaimPaymentID  = CPD.ClaimPaymentID  AND CP.mapJobID = CPD.mapJobID                                                                                   
 INNER JOIN basComponentRefTable COMPRef                                                                                      
  ON CPD.ComponentCode = COMPRef.ComponentCode AND CPD.mapJobID = COMPRef .mapJobID            
INNER JOIN DataIOMember ME                          
  ON CP.SubscriberID = ME.SubscriberID                          
  AND CP.mapJobID = ME.mapJobID                          
INNER JOIN DataIOClaimantInfo CLI                          
  ON CP.SubscriberID = CLI.SubscriberID                          
  AND CP.ClaimID = CLI.ClaimID                          
  AND CP.mapJobID = CLI.mapJobID                  
INNER JOIN DataIOTCSDemo TCSInd                                    
  ON  REPLACE(ME.SSN,'-','') = TCSInd.EmployeeTaxPayerID                                                                                                
     AND ME.mapJobID = TCSInd.mapJobID                           
INNER JOIN DataIOIndividualAgreement IA                      
 ON CP.ClaimID = IA.ClaimID AND CP.mapJobID = IA.mapJobID                   
INNER JOIN DataIOTCSCoverage   ELIGCOV              
 ON TCSInd.EmployeeID = ELIGCOV.EmployeeID                    
 AND IA.mapJobID = ELIGCOV.mapJobID                  
  AND IA.PolicyID = ELIGCOV.Policy                                                                                
 LEFT JOIN carOSIPayrollPEGMapping PEG                                                               
 ON ELIGCOV.PolicyEligibilityGroupClass = PEG.PEG AND ELIGCOV.mapJobID = PEG.mapJobsID AND DATEDIFF(week,CLI.DisabilityBeginDate,CPD.BeginDate) < PEG.Weeks        
 LEFT JOIN DataIOMember CustCare                      
  ON C.UserID = CustCare.LoginUserName AND C.mapJobID=CustCare.mapJobID        
          
 WHERE                                                                                  
  CP.mapJobID = @intJobID                                                                  
                                          
)                                                                   
                   
               
                          
INSERT INTO DataIOGeneric_3                        
  ([mapJobID]                          
  ,[mapJobRunLogID]                          
  ,[mapDirectionFlag]                          
  ,[mapSystemID]                          
  ,[mapClientID]                          
  ,[mapRecordType]                          
  ,[mapActionCode]                          
  ,[mapErrorCode]                          
                            
  ,[KeyField1]                          
  ,[KeyField2]                          ,[KeyField3]                          
 ,[Field1]                          
  ,[Field2]                          
  ,[Field3]                          
  ,[Field4]                          
  ,[Field5]                          
  ,[Field6]                          
  ,[Field7]                          
  ,[Field8]                          
  ,[Field9]                          
  ,[Field10]                          
  ,[Field11]                          
  ,[Field12]                  
  ,[Field13]                          
  ,[Field14]                 
  ,[Field15]                          
  ,[Field16]                          
  ,[Field17]                          
  ,[Field18]                          
  ,[Field19]                          
  ,[Field20]                          
  ,[Field21]                          
  ,[Field22]                          
  ,[Field23]                          
  ,[Field24]                          
  ,[Field25]                          
  ,[Field26]                          
  ,[Field27]                          
  ,[Field28]                  
  ,[Field29]                          
  ,[Field30]                          
  ,[Field31]                          
  ,[Field32]                              
  ,[Field33]                                    
)                           
SELECT DISTINCT                   
   @intJobID           -- [mapJobID]                          
  ,@intJobRunLogID          -- [mapJobRunLogID]                   
  ,0             -- [mapDirectionFlag]                          
  ,@intSystemID           -- [mapSystemID]                          
  ,@intClientID           -- [mapClientID]                          
  ,'D'             -- [mapRecordType]                          
  ,NULL             -- [mapActionCode]                          
  ,NULL             -- [mapErrorCode]                          
  ,PAY.SubscriberID          -- [KeyField1]                          
  ,PAY.ClaimID           -- [KeyField2]                          
  ,PAY.ClaimPaymentID         -- [KeyField3]                          
  ,PAY.EmployeeID         -- EmployeeID                     
  ,PAY.EarningsCode             -- EarningsCode                       
  ,NULL             -- Hours                         
  ,CASE (PAY.EarningsCode) WHEN 'NPP' THEN STR(0,9) WHEN '15D' THEN STR(0,9) WHEN 'ELM' THEN STR(0,9) ELSE (Select STR(REPLACE(ISNULL(SUM(PAYBENAMT),0)+ISNULL(SUM(OFFSETAMT),0)+ISNULL(SUM(OFFSET15AMT),0)+ISNULL(SUM(OFFSTAMT),0)+ISNULL(SUM(OFFPART),0),'.',''),9)FROM PaymentAmounts
 WHERE ClaimPaymentID=PAY.ClaimPaymentID) END          -- Gross Pay Amount                           
  ,NULL             -- Filler                      
  ,NULL             -- Acount Code                       
  ,REPLACE(CONVERT(VARCHAR(10),PAY.FromDate,101),'/','')                 
   ,REPLACE(CONVERT(VARCHAR(10),PAY.ToDate,101),'/','')                       
  ,CASE (PAY.EarningsCode) WHEN '15D' THEN (Select STR(REPLACE(ISNULL(SUM(OFFSET15AMT),0),'.',''),9) FROM PaymentAmounts WHERE ClaimPaymentID=PAY.ClaimPaymentID) ELSE STR(0,9) END          -- Gross Pay Amount                           
  ,RIGHT('0000' + CAST(ABS(DateDiff(dd,  DATEADD(DAY,-1,PAY.DisabilityBeginDate),PAY.ToDate))- (SELECT ISNULL(SUM(DATEDIFF(DAY,StartDate,ToDate)),0) FROM PAYMENTAMOUNTS WHERE ClaimPaymentID=PAY.ClaimPaymentID AND ComponentCode='NPP')  AS VARCHAR(4)) ,4)  
    -- Claim Duration Days                             
  ,REPLACE(CONVERT(VARCHAR(10),PAY.DisabilityEndDate,101),'/','')          -- Medical Approved Through Date                     
  ,REPLACE(CONVERT(VARCHAR(10),PAY.FullTimeRTWDate,101),'/','')        -- Estimated Return to Work Date          
  ,CASE WHEN EXISTS (SELECT mapRecordID from DataIOFMLEventSTDClaim WHERE mapjobid=@intJobID AND ClaimId=PAY.ClaimID) THEN 'Y' ELSE 'N' END                 -- FMLA Claim                  
  ,PAY.ClaimID      -- STD Claim Number                  
  ,PAY.PEG     -- STD PEG                  
  ,PAY.Division          -- Claim Division                  
  ,STR(ISNULL(PAY.Earnings ,0),9)         -- OSI Weekly Salary                  
  ,STR(REPLACE(ISNULL(PAY.WeeklyBenefitSalary,0),'.',''),9)       
    ,RIGHT('0000' + CAST((DATEDIFF(dd, PAY.FromDate, PAY.ToDate) + 1)   -(DATEDIFF(wk, PAY.FromDate, PAY.ToDate) * 2)   -(CASE WHEN DATENAME(dw, PAY.FromDate) = 'Sunday' THEN 1 ELSE 0 END)   -(CASE WHEN DATENAME(dw, PAY.toDate) = 'Saturday' THEN 1 ELSE 0
 END ) AS VARCHAR) ,4)        -- Days Paid this Cycle                 
  ,PAY.SecondaryJurisdictionCode             -- State Plan OffSet Code                  
  ,CASE (PAY.EarningsCode) WHEN 'NPP' THEN STR(0,9) ELSE (Select STR(REPLACE(ISNULL(SUM(OFFSTAMT),0),'.',''),9) FROM PaymentAmounts WHERE ClaimPaymentID=PAY.ClaimPaymentID) END               -- State Plan OffSet Amount                  
  ,CASE WHEN EXISTS (SELECT TOP 1 * FROM PaymentAmounts WHERE ClaimPaymentID<>PAY.ClaimPaymentID AND EmployeeId = PAY.EmployeeID AND ClaimPaymentEndDate > PAY.ClaimPaymentBeginDate)  THEN 'Y' ELSE 'N' END       -- Adjustment to Previous Persiod           
  
    
       
  ,(SELECT CASE WHEN ISNULL(SUM(OFFPART),0) = 0 THEN 'N' ELSE 'Y' END FROM PaymentAmounts WHERE ClaimPaymentID=PAY.ClaimPaymentID)                  -- Part Time Return to Work                  
  ,CASE (PAY.EarningsCode) WHEN 'NPP' THEN STR(0,9) ELSE (Select STR(REPLACE(ISNULL(SUM(OFFPART),0),'.',''),9) FROM PaymentAmounts WHERE ClaimPaymentID=PAY.ClaimPaymentID) END                 -- Part Time Return to Work OffSet Amount                  
  ,REPLACE(CONVERT(VARCHAR(10),PAY.DisabilityBeginDate ,101),'/','')              -- 1st Date of Disability                  
  ,REPLACE(CONVERT(VARCHAR(10),PAY.ClaimRecieveDate  ,101),'/','')               -- Date Claim was initially called in                  
  ,NULL          -- Date medical was last updated                  
  ,PAY.CustomerCareRep      -- Customer Care Representative                  
  ,CASE (PAY.EarningsCode) WHEN 'NPP' THEN NULL ELSE (SELECT OFFSETCODE FROM (SELECT OFFSETCODE,ROW_NUMBER() OVER(ORDER BY RecordID) AS 'RowNumber'  FROM PaymentAmounts WHERE ClaimPaymentID=PAY.ClaimPaymentID AND OFFSETCODE IS NOT NULL) as OrderList WHERE
 OrderList.RowNumber=1) END   -- OffSet1 Code                     
  ,CASE (PAY.EarningsCode) WHEN 'NPP' THEN STR(0,9) ELSE (SELECT STR(REPLACE(ISNULL(SUM(OFFSETAMT),0),'.',''),9) FROM (SELECT OFFSETAMT,ROW_NUMBER() OVER(ORDER BY RecordID) AS 'RowNumber'  FROM PaymentAmounts WHERE ClaimPaymentID=PAY.ClaimPaymentID AND OFFSETAMT IS NOT NULL) as OrderList WHERE OrderList.RowNumber=1) END   -- OffSet1 Code                     
  ,CASE (PAY.EarningsCode) WHEN 'NPP' THEN NULL ELSE (SELECT OFFSETCODE FROM (SELECT OFFSETCODE,ROW_NUMBER() OVER(ORDER BY RecordID) AS 'RowNumber'  FROM PaymentAmounts WHERE ClaimPaymentID=PAY.ClaimPaymentID AND OFFSETCODE IS NOT NULL) as OrderList WHERE
 OrderList.RowNumber=2) END   -- OffSet2 Code                     
  ,CASE (PAY.EarningsCode) WHEN 'NPP' THEN STR(0,9) ELSE(SELECT STR(REPLACE(ISNULL(SUM(OFFSETAMT),0),'.',''),9) FROM (SELECT OFFSETAMT,ROW_NUMBER() OVER(ORDER BY RecordID) AS 'RowNumber'  FROM PaymentAmounts WHERE ClaimPaymentID=PAY.ClaimPaymentID AND OFFSETAMT IS NOT NULL) as OrderList WHERE OrderList.RowNumber=2) END   -- OffSet2 Code                     
  ,CASE WHEN (SELECT ISNULL(SUM(OFFPART),0) FROM PaymentAmounts WHERE ClaimPaymentID=PAY.ClaimPaymentID)  =0 THEN NULL ELSE REPLACE(CONVERT(VARCHAR(10),PAY.PartTimeRTWDate,101),'/','')  END      -- Part Time Return to Work Date                  
                  
FROM PaymentAmounts PAY 
WHERE      
              
PAY.ComponentCode <> ('Min')                      
AND            
(             
PAY.ComponentCode IN ('Bb','Rbb','Pbb','Ep','NPP','Slcnt')              
OR            
PAY.ComponentCategoryCode='Ben'            
OR            
PAY.BasicBenefitIndicatorCode='Y'            
)               
        
                   
                            
EXEC sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg                       
                  
                  
           
                    
                            
                          
                  
                  
RETURN                          
                          
ERRORHANDLER:                          
 --Get the SP Name from the SysObjects Table                          
 SELECT @varSPName = Name                     
 FROM SysObjects                          
 WHERE ID = @@PROCID                          
                     
 -- Store the Error Message in the var                          
 SELECT @varMessage =                           
  CASE @intError                          
   WHEN 1 THEN 'Error: There was a problem with ' + @varLogMsg + '.'                          
   ELSE 'General Error at ' + Cast(@intError as varchar)                          
  END                          
                          
 --This will Raise the Error with the SP Name :: Error Message Set Above                          
 SET @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')                          
                           
 /*************************************************************************                          
  Log Error and Conclude Job Logging to mapDataProcessorMonitor         
 *************************************************************************/                          
 EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, 'Error', @varMessage, 0, 0                          
                           
                           
 RAISERROR(@varMessage, 16, 1)                          
                          
 RETURN         
        
go
dba.stagetodbo
go
