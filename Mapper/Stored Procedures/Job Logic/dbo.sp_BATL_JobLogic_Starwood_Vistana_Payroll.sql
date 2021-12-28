
--EXEC sp_BATL_JobLogic_Starwood_Vistana_Payroll_2 22082,4494,3,1,1,1,1                      

CREATE PROCEDURE [STAGE].[sp_BATL_JobLogic_Starwood_Vistana_Payroll]                        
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
Purpose : This Proc will run job-specific logic for the Starwood Vistana Payroll (Job# 4494)                       
                        
Inputs  :   @intClientID                        
   @intJobID                        
   @intSystemID                        
   @intJobRunLogID                        
   @intTestMode                        
   @intAuditMode                      
   @intTrackChanges                      
Returns :   None                        
                        
Authors : J Buckley March 2016 this is a copy of sp_BATL_JobLogic_Starwood_Payroll                      
                        
History:   J Buckley   04/12/2016 modified to calculate end period to prior Saturday from current date.
					then begin period 6 days before that for the prior Sunday.                  
                        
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
DECLARE @dteEndDate DATETIME					--- JBuckley 4/2016
                      
/*                        
 DECLARE @intClientID  int                        
 DECLARE @intJobID   int                        
 DECLARE @intJobRunLogID  int                        
 DECLARE @intTestMode  int                        
 DECLARE @intAuditMode  int                        
 DECLARE @intTrackChanges int                        
                        
 SET  @intClientID  = 22082                       
 SET  @intJobID    = 4494                      
 SET  @intJobRunLogID  = -1                        
 SET  @intTestMode   = 1                        
 SET  @intAuditMode  = 0                        
 SET  @intTrackChanges = 0                        
*/                        
                        
BEGIN TRY                      
                        
SET @varStoredProc = 'sp_TCS_JobLogic_Starwood_Vistana_P01_Payroll'                         
                      
                       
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
  --- This code aloows the job to be run any day of the week and it will calculate the period to be saturday to the prior sunday
  	IF DATEPART(dw, GETDATE()) = 7									---JBuckley 4/2016
  	Begin
  		Set @dteEndDate = CONVERT(varchar(10), GetDate(), 110)				
  	END
  	Else
  	Begin
  		Set @dteEndDate = Convert(varchar(10),DATEADD(day,-DATEPART(dw, GETDATE()), getdate()), 110)	
  	End
END                        
ELSE                        
BEGIN                        
 SET @dteCurrentDate = CONVERT(varchar(10), @vcRegValue, 110)
 SET @dteEndDate = @dteCurrentDate				--- JBuckley 04/2016
END                        
                        
SET @vcRegValue = NULL                        
                        

                      
EXEC sp_mapGetDBRegValue @intClientID,                   
       @intJobID,                   
       'CustomJobBeginDate',                  
       @vcRegValue OUTPUT                  

IF (@vcRegValue IS NULL OR ISDATE(@vcRegValue) = 0)                  
BEGIN                  
---SET @dteBeginDate =   DATEADD(Day,-6,@dteCurrentDate)   		--- JBuckley 04/2016 commented out                   
	SET @dteBeginDate = DATEADD(Day,-6,@dteEndDate)
END                  
ELSE                  
BEGIN                  
 SET @dteBeginDate = CONVERT(varchar(10), @vcRegValue, 101)                   
END                  
                  
SET @vcRegValue = NULL    
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg                         
                        
                    
                      
/******************************************************************                        
  Header Record Mapping                        
*******************************************************************/                        
Set @varLogMsg = 'Header Record Mapping'                         
                      
                      
                       
                      
INSERT INTO DataIOGeneric           
(                      
 mapJobID,                      
 mapJobRunLogID,                      
 mapDirectionFlag,                      
 mapSystemID,                      
 mapClientID,                      
 mapRecordType,                      
 mapActionCode,                      
 mapErrorCode,              
 KeyField1,                      
 KeyField2,                      
 KeyField3,                      
 Field1,                      
 Field2,                      
 Field3,                      
 Field4                      
)                      
SELECT DISTINCT                        
 @intJobID,               -- mapJobID                        
 @intJobRunLogID,             -- mapJobRunLogID                        
 0,                 -- mapDirectionFlag                        
 @intSystemID,              -- mapSystemID                        
 @intClientID,              -- mapClientID                        
 'H',                -- mapRecordType                        
 NULL,    -- mapActionCode                        
 NULL,                -- mapErrorCode                        
 'H',                -- KeyField1                        
 'H',                -- KeyField2                        
 'H',                -- KeyField3                      
 'H',                -- RecordType                      
 REPLACE(CONVERT(varchar(10), @dteCurrentDate, 110),'-',''),    -- Create Date                      
 REPLACE(CONVERT(varchar(10), @dteBeginDate, 110),'-',''),   -- ATP Begin Date                      
 ---REPLACE(CONVERT(varchar(10), @dteCurrentDate, 110),'-','')    -- ATP End Date  ---JBuckley 04/2016 commented out
 REPLACE(CONVERT(varchar(10), @dteEndDate, 110),'-','')    -- ATP End Date  ---JBuckley 04/2016
                     
                      
Exec sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg                         
                      
/******************************************************************                        
  Detail Record Mapping                        
*******************************************************************/                        
                         
SET @varLogMsg = 'Detail Record Mapping';                      
                        
                
--First create a CTE and store the Weekly payment amounts                      
                      
WITH WeeklyAmounts(MemberID,ClaimID,ClaimPaymentID,PaymentPeriodBeginDate,PaymentPeriodEndDate,GrossWeeklyBenefit,WeeklyOffSet) AS                       
(                      
SELECT                  
CP.MemberID,                    
 CP.ClaimID,                        
 CP.ClaimPaymentID,                 
 REPLACE(CONVERT(varchar(10), CP.PaymentPeriodBeginDate, 110),'-',''),                           
 REPLACE(CONVERT(varchar(10), CP.PaymentPeriodEndDate, 110),'-',''),                         
 CASE   --GrossWeeklyBenefit                                          
 WHEN COMPRef.ComponentCategoryCode='BEN' AND COMPRef.ComponentCode<>'MIN' AND CP.PaymentPeriodBeginDate BETWEEN COMP.BeginDate and COMP.EndDate  THEN                       
   COMP.ComponentAmount                      
 END,                                
 CASE --WeeklyOffSet                      
 WHEN COMPRef.ComponentCategoryCode='OFF' AND CP.PaymentPeriodBeginDate BETWEEN COMP.BeginDate and COMP.EndDate  THEN                       
  COMP.ComponentAmount                      
 END                               
 FROM DataIOComponentPayee COMP                          
 INNER JOIN  DataIOClaimPayment CP                      
  ON  COMP.ClaimID = CP.ClaimID  AND COMP.mapJobID = CP.mapJobID                         
  INNER JOIN basComponentRefTable COMPRef                          
  ON COMP.ComponentCode = COMPRef.ComponentCode AND COMP.mapJobID = COMPRef .mapJobID                       
 WHERE                      
  COMP.mapJobID = @intJobID                       
                      
                       
),                 
        
                
--Create a CTE and store the payment amounts                      
                      
PaymentAmounts(ClaimID,ClaimPaymentID,GrossBenefitForPeriod,PeriodOffSet) AS                       
(                      
SELECT  DISTINCT                    
 PAY.ClaimID,                        
 PAY.ClaimPaymentID,                              
 CASE --GrossBenefitForPeriod                               
 WHEN CPD.ComponentCode IN ('BB','PBB','RBB','MIN') OR COMPRef.ComponentCategoryCode='BEN' OR COMPRef.BasicBenefitIndicatorCode='Y' THEN                      
  CPD.ComponentAmount                      
 END,                      
 CASE --PeriodOffSet                      
 WHEN COMPRef.ComponentCategoryCode='OFF' OR COMPRef.ComponentCategoryCode='RED' THEN                      
  CPD.ComponentAmount                      
 END                      
                  
 FROM WeeklyAmounts PAY                
INNER JOIN                
  DataIOClaimPaymentDetail CPD                      
  ON  CPD.ClaimPaymentID  = PAY.ClaimPaymentID And CPD.ClaimID  = PAY.ClaimID                 
 INNER JOIN basComponentRefTable COMPRef                          
  ON CPD.ComponentCode = COMPRef.ComponentCode AND CPD.mapJobID = COMPRef.mapJobID                     
 WHERE                      
CPD.mapJobID = @intJobID                       
                      
                       
)                      
                    
                
                      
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
 Field11,                      
 Field12,                      
 Field13,                      
 Field14,                      
 Field15,                      
 Field16                      
)                        
SELECT DISTINCT                      
 @intJobID,                                -- mapJobID                        
 @intJobRunLogID,                              -- mapJobRunLogID                        
 0,                                  -- mapDirectionFlag                        
 @intSystemID,                               -- mapSystemID                        
 @intClientID,                               -- mapClientID                        
 'D',                                 -- mapRecordType                        
 CP.ClaimID,                               -- KeyField1                        
 CP.ClaimPaymentID,                               -- KeyField2                        
 ISNULL(ELIG.EmployeeID,'000000000'),                             -- KeyField3                      
 'D',           -- Field1                      
 REPLACE(MEM.SSN,'-',''),            -- Field2                      
 SUBSTRING('000000000' + ISNULL(ELIG.EmployeeID,'000000000'),LEN('000000000' + ISNULL(ELIG.EmployeeID,'000000000'))-8,9),               -- Field3                      
 LEFT(R8.BillingPropertyIdentifier,1),                              -- Field4                      
 RIGHT(IA.DivisionID,3),                             -- Field5                      
 REPLACE(CONVERT(varchar(10), CI.DisabilityBeginDate, 110),'-',''),                  -- Field6                      
 REPLACE(CONVERT(varchar(10), ISNULL(DATEADD(DAY,1,STD.UserEliminationPeriodEndDate),DATEADD(DAY,1,STD.PlanEliminationPeriodEndDate)), 110),'-',''), -- Field7                      
 REPLACE(CONVERT(varchar(10), CI.DisabilityCertifyEndDate, 110),'-',''),                -- Field8                      
 REPLACE(CONVERT(varchar(10), CP.PaymentPeriodBeginDate, 110),'-',''),                 -- Field9                      
 REPLACE(CONVERT(varchar(10), CP.PaymentPeriodEndDate, 110),'-',''),                 -- Field10                     
(SELECT STR(SUM(ISNULL(GrossWeeklyBenefit,0)),11,2) FROM WeeklyAmounts WHERE ClaimPaymentID = CP.ClaimPaymentID),   
(SELECT STR(SUM(ISNULL(ABS(WeeklyOffset),0)),11,2) FROM WeeklyAmounts WHERE ClaimPaymentID = CP.ClaimPaymentID),      
(SELECT STR(SUM(ISNULL(GrossWeeklyBenefit,0)-ABS(ISNULL(WeeklyOffset,0))),11,2) FROM WeeklyAmounts WHERE ClaimPaymentID = CP.ClaimPaymentID),                 -- Field13                      
(SELECT STR(SUM(ISNULL(PAY.GrossBenefitForPeriod,0)),11,2) FROM PaymentAmounts PAY WHERE ClaimPaymentID = CP.ClaimPaymentID),                          -- Field14                      
(SELECT STR(SUM(ISNULL(ABS(PAY.PeriodOffset),0)),11,2) FROM PaymentAmounts PAY WHERE ClaimPaymentID = CP.ClaimPaymentID),                
(SELECT STR(SUM(ISNULL(PAY.GrossBenefitForPeriod,0)-ABS(ISNULL(PAY.PeriodOffSet,0))),11,2) FROM PaymentAmounts PAY WHERE ClaimPaymentID = CP.ClaimPaymentID)                                               
                  
 FROM                 
 DataIOClaimPayment CP                 
 LEFT JOIN DataIOMember MEM                      
  ON  CP.MemberID = MEM.MemberID AND MEM.mapJobID =@intJobID                
 INNER JOIN  DataIOClaimantInfo CI                        
  ON  CP.ClaimID = CI.ClaimID  AND CI.mapJobID=@intJobID                        
 INNER JOIN DataIOIndividualAgreement IA                          
  ON CP.ClaimID = IA.ClaimID   AND IA.mapJobID =@intJobID                       
 INNER JOIN  DataIOSTDClaimCoverage STD                        
  ON  CP.ClaimID = STD.ClaimID  AND STD.mapJobID =@intJobID                
 LEFT JOIN DataIOTCSDemo ELIG                    
   ON  REPLACE(MEM.SSN,'-','') = ELIG.EmployeeTaxPayerId  AND MEM.mapJobID = ELIG.mapJobID                       
 LEFT JOIN dwMapRecord8 R8                    
   ON  R8.EmployeeIdentifier = ELIG.EmployeeId  AND R8.mapJobID = ELIG.mapJobID                  
WHERE CP.mapJobId=@intJobID  
                      
SET @nDetailRecordCount=@@ROWCOUNT                      
                      
EXEC sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg                         
                        
                      
                      
                      
                      
/******************************************************************                        
  Trailer Record Mapping                        
*******************************************************************/                        
Set @varLogMsg = 'Trailer Record Mapping'                         
                      
                      
INSERT INTO DataIOGeneric (                      
 mapJobID,                      
 mapJobRunLogID,                      
 mapDirectionFlag,                      
 mapSystemID,                      
 mapClientID,                      
 mapRecordType,                      
 mapActionCode,                      
 mapErrorCode,                      
 KeyField1,                      
 KeyField2,                      
 KeyField3,                      
 Field1,                      
 Field2)                      
SELECT DISTINCT                        
 @intJobID,          -- mapJobID                        
 @intJobRunLogID,        -- mapJobRunLogID                        
 0,            -- mapDirectionFlag                        
 @intSystemID,         -- mapSystemID                        
 @intClientID,         -- mapClientID                        
 'T',           -- mapRecordType                        
 NULL,           -- mapActionCode                        
 NULL,           -- mapErrorCode                        
 'T',           -- KeyField1                        
 'T',           -- KeyField2       
 'T',           -- KeyField3                      
 'T',           -- RecordType                      
 REPLACE(STR(@nDetailRecordCount, 5), ' ', '0') -- Number of Records                      
                      
                      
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
End
