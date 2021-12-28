          
          
            
            
                                              
                                       
    --EXEC DBA.STAGETODBO                          
                            
                                                                                                                                       
Create Procedure [stage].[sp_logic_nylife_2966]                                                                                                                                                                                          
      (                                                                                                                                                                                              
        @map_client_id INT,                                     
        @map_job_id  INT                  
       ,@map_queue_id  INT =0                  
       ,@debug  BIT  =0                                                                                                                                                                                               
      )                                                                                                                                                                                      
                                                                                                                                                                                            
As                                                                                                                               
                                                                                                                                              
/******************************************************            
Procedure         : Master_Logic            
             
Purpose           : This SP will execute the customer logic steps for Job 2966.            
            
Input parameters  : @client_id,@map_job_id ,@map_queue_id, @debug              
             
Output parameters : None            
            
Return code       : None            
            
Dependencies      : None            
            
Revision history  :            
            
Date       Author    Reference   Change Description            
03/01/13 G FINN   QC#  Initial version            
            
*******************************************************/                                              
                                               
                                                                                              
                            
DECLARE @error_number     int                            
DECLARE @log_message     varchar(2000)              
DECLARE @error_message     varchar(2000)                           
DECLARE @sp_name   VARCHAR(100)                              
                           
DECLARE @param_list  varchar(200)             
DECLARE @reg_value  varchar(200)              
            
                                                          
                                                                                       
                                                                                                              
                                                                        
DECLARE @run_date DATE        
DECLARE @reporting_period_end DATE                                        
                                                                         
                                                                                                                                   
/*                                                                                                                            
 DECLARE @map_client_id  int                                                                                                                                              
 DECLARE @map_job_id   int                                        
 DECLARE @map_queue_id  int                                                                                       
 DECLARE @debug  bit                    
                      
                                                                                                   
 SET  @map_client_id  = 22034                                                                                                                                             
 SET  @map_job_id    = 2966                                                                                                                                          
 SET  @map_queue_id  = -1                
 SET  @debug   = 0                     
                                                                                                                   
*/                                                                                                                                     
                                                                                                                        
SELECT @sp_name = Name FROM SysObjects WHERE ID = @@PROCID                              
                            
                            
BEGIN TRY                            
                                                                                               
                                                                     
                                                                                
                                                                  
/******************************************************************                                                            
  Set Run Date                                                                                                                        
*******************************************************************/                                                                                                           
SET @log_message = 'Set Run Date'                                                                                                                
                                                             
EXEC sp_mapGetDBRegValue @map_client_id,                                                                                                               
       @map_job_id,                                                                                   
       'JobRunDate',                                                                               
       @reg_value OUTPUT                                                                                                              
                                                        
IF (@reg_value IS NULL OR ISDATE(@reg_value) = 0)                                                                                                              
BEGIN                                                                                                              
 SET @run_date = CONVERT (VARCHAR(10),getdate(),101)                                                                                                             
END                                                                                                    
ELSE                                                                                                              
BEGIN                                                                                                           
 SET @run_date = CONVERT(datetime, @reg_value)                                                                                                  
END               
                                                                                
SET @reg_value = NULL                
        
SET @reporting_period_end = DATEADD(DAY,-1,@run_date)        
        
              
SET @log_message = @log_message + Cast(@run_date as varchar)               
              
EXEC sp_dp_LogDataProcessorState @map_job_id, @map_queue_id, 0, @sp_name, @log_Message                                
                              
                            
                            
                            
                                                    
/******************************************************************                                                            
  Insert data to @TierList                                                                          
*******************************************************************/                                                                                                       
SET @log_message = 'Insert data to @TierList'                                                                           
                                                                                                                                      
DECLARE @TierList TABLE                             
(                            
ClaimID INT,                                               
BeginDate DATETIME,                              
EndDate DATETIME,                             
AdviceToPayServiceBenefitPercent DECIMAL(12,2),                            
PercentageDesc INT,                            
BeginDateRank INT,                             
EndDateRank INT                            
)                     
                            
INSERT INTO @TierList                                                          
                                                        
SELECT                                                         
 CPO.ClaimId,                                         CPO.BeginDate,                                                     
 CPO.EndDate,                                                        
 CPO.AdviceToPayServiceBenefitPercent,                                     
 DENSE_RANK() OVER (PARTITION BY CPO.ClaimId order by CPO.AdviceToPayServiceBenefitPercent DESC) AS PercentageDesc  ,                                                         
 ROW_NUMBER() OVER (PARTITION BY CPO.ClaimId,CPO.AdviceToPayServiceBenefitPercent order by CPO.AdviceToPayServiceBenefitPercent DESC, BeginDate ASC) AS BeginDateRank ,                                                    
 ROW_NUMBER() OVER (PARTITION BY CPO.ClaimId,CPO.AdviceToPayServiceBenefitPercent order by CPO.AdviceToPayServiceBenefitPercent DESC, EndDate DESC) AS EndDateRank                                                 
FROM                                               
 (                                                          
   SELECT                             
  PYE.ClaimId,PYE.BeginDate,PYE.EndDate,ROUND(100/(STD.PlanEarningsAmount/PYE.ComponentAmount),0)/100 AS AdviceToPayServiceBenefitPercent                                                          
   FROM                             
  transf_cra_stdfml_comp_payee PYE                                               
   LEFT JOIN                             
  transf_cra_stdfml_claim STD ON STD.ClaimId = PYE.ClaimId AND STD.mapJobId=PYE.mapJobID                                              
   WHERE                             
  PYE.componentcode in ('Bb') and PYE.mapjobid=@map_job_id                                               
                              
   UNION                                                          
                              
  SELECT                             
  PYE.ClaimId,PYE.BeginDate,PYE.EndDate,ROUND(100/(STD.PlanEarningsAmount/PYE.ComponentAmount),0)/100 AS AdviceToPayServiceBenefitPercent                                                          
   FROM                             
  transf_cra_stdfml_comp_payee_hst PYE                                               
   LEFT JOIN                             
  transf_cra_stdfml_claim STD ON STD.ClaimId = PYE.ClaimId AND STD.mapJobId=PYE.mapJobID                                              
   WHERE                             
  PYE.componentcode in ('Bb') and PYE.mapjobid=@map_job_id                                                 
  )  AS CPO                                        
                            
EXEC sp_dp_LogDataProcessorState @map_job_id, @map_queue_id, 0, @sp_name, @log_Message                
                               
/******************************************************************                                                            
  Insert data to @STDClaims                                                                                                   
*******************************************************************/                                                                                                           
SET @log_message = 'Insert data to @STDClaims'                                                                           
                                                                                                                                      
DECLARE @STDClaims TABLE                                                                              
(                                                  
MemberID VARCHAR(20),                                                  
EmployeeID VARCHAR(20),                                                 
FirstName VARCHAR (255),                                                 
LastName VARCHAR (255),                                                
ClaimID VARCHAR(50),                          
PayGroup VARCHAR(10),                              
ElimEndDate DATETIME,                                 
BenefitBeginDate DATETIME,                                                  
DisabilityBeginDate DATETIME,                                                   
ClaimStatusEventCode VARCHAR(10),                            
ClaimStatusTypeCode VARCHAR(10)  ,                          
ClaimStatusReasonCode VARCHAR(10) ,                                          
MaternityClaim BIT,                              
FMLEventID INT,                          
IsApproved BIT,                  
OCICurrentStatus VARCHAR(20),        
ApprovedThroughDate DATE                                       
)                                                  
                                                  
INSERT INTO @STDClaims                                                  
SELECT DISTINCT                              
 [ME].[MemberID],                                                   
 IsNull ([TCSInd].[EmployeeID], ICI.EmployeeID),  
 [ME].[NameFirst],                                                     
 [ME].[NameLast],                                                           
 [CL].[ClaimID],                           
 [CL].[PayGroupID],                            
 [CL].[EliminationPeriodEndDate]  ,                                     
 [CL].[BenefitBeginDate],                                          
 [CL].[DisabilityBeginDate],                                                                                               
 [CL].[CurrentClaimStatusEventCode],                                                                          
 [CL].[CurrentClaimStatusTypeCode],                          
 [CL].[CurrentClaimStatusReasonCode],                                   
 CASE                                                                                                      
 WHEN (CL.PrimaryDiagnosisCode  between '630' and '676'                                  
   OR CL.PrimaryDiagnosisCode IN ('V22','V23','V24','V25','V26','V27'))                                                                                                         
   THEN 1 ELSE 0 END                                                    
 ,                                           
 [STDClaim].[EventID],                          
CL.[IsApproved],                  
CL.OCICurrentStatus,        
CL.DisabilityCertifyEndDate                                                           
                                                            
FROM transf_cra_stdfml_claim CL                                                                                              
                             
INNER JOIN transf_cra_stdfml_member ME                                                                                              
ON CL.MemberID = ME.MemberID                                                                                               
AND CL.mapJobID = ME.mapJobID                                                                               
LEFT JOIN transf_cra_stdfml_tcs_demo TCSInd                                                                                           
   ON  REPLACE(ME.SSN,'-','') = TCSInd.EmployeeTaxPayerID                                                                                              
   AND ME.mapJobID = TCSInd.mapJobID                               
LEFT JOIN transf_cra_stdfml_event_claim  STDClaim ON  CL.mapJobId = STDClaim.mapJobId AND CL.ClaimId=STDClaim.ClaimId             
Left Join basInsuredClaimInfo ICI  
 On ICI.mapJobID = CL.mapJobID  
 And ICI.ClaimID = CL.ClaimID  
WHERE CL.mapJobID = @map_job_id                                    
                                                   
EXEC sp_dp_LogDataProcessorState @map_job_id, @map_queue_id, 0, @sp_name, @log_Message                                       
                              
                              
/******************************************************************                                                            
  Insert data to @Components                          
*******************************************************************/                                                                                                           
SET @log_message = 'Insert data to @Components'                                  
                                
                 
DECLARE @Components TABLE                                             
(                                                  
ClaimID VARCHAR(20),                                                  
ComponentCode VARCHAR(10),                                                 
BeginDate DATETIME,                                                 
AdvicetoPayServicePercent DECIMAL (7,0)                                           
)                                          
                                          
                                                  
INSERT INTO @Components                                                  
SELECT DISTINCT                                        
ClaimID,                                          
ComponentCode,                                          
BeginDate,                                          
CAST(AdvicetoPayServiceBenefitPercent AS DECIMAL (7,0))                                                  
FROM transf_cra_stdfml_comp_payee                                           
WHERE mapJobID = @map_job_id                                          
AND ComponentCode in ('RBB','EP')                                          
                              
EXEC sp_dp_LogDataProcessorState @map_job_id, @map_queue_id, 0, @sp_name, @log_Message                                      
                              
                              
/******************************************************************                                                            
  Insert data to @FMLEvents                                                                                                                       
*******************************************************************/                                                                                                           
SET @log_message = 'Insert data to @FMLEvents'                                   
                              
                                               
                                                   
DECLARE @FMLEvents TABLE             
(                                                 
                                                 
EmployeeID VARCHAR(20),                                                 
LastName VARCHAR (255),                                                
FirstName VARCHAR (255),                                                 
EventID INT,                                                  
EventStartDate DATE,                                                  
EventStatus VARCHAR(10),                         
ConfirmedRTWDate DATE,                              
RTWDate DATE,                                                
ReasonForLeaveID INT,                                                  
ReasonForLeaveDescription VARCHAR(100)  ,                                                
STDClaimID INT                                                
)                                                  
                                                
INSERT INTO @FMLEvents                                      
SELECT  DISTINCT                                                
 IsNull ([TCSInd].[EmployeeID], ICI.EmployeeID),  
EM.[LastName],                                                     
EM.[FirstName],                                                         
LV.EventID,                                                  
EV.BeginDate,                                                  
EV.OpenLeaveIndicatorCode,            
CASE WHEN EV.RTWDateTypeCode='C' THEN EV.RTWDate END,                                                  
EV.RTWDate,                          
REAS.ID,                                                  
REAS.ShortDescription  ,                                                
CL.ClaimID                                                
FROM                                                   
transf_cra_stdfml_leave LV                                                  
INNER JOIN                                                      
transf_cra_stdfml_event EV                                   
ON LV.EventID = EV.EventID AND   LV.mapJobID = EV.mapJobID                                                  
INNER JOIN transf_cra_stdfml_leave_rsn REAS ON EV.ReasonForLeaveID = REAS.ID AND EV.mapJobID = REAS.mapJobID                                                  
INNER JOIN transf_cra_stdfml_employee EM  ON EM.PartyID = EV.EmployeePartyID AND EM.mapJobID = @map_job_id                                     
LEFT JOIN transf_cra_stdfml_tcs_demo TCSInd                                                                                                                  
ON  REPLACE(EM.TaxPayerID,'-','') = TCSInd.EmployeeTaxPayerID AND TCSInd.mapJobID=@map_job_id                                
LEFT JOIN @STDClaims CL ON EV.EventID = CL.FMLEventID                                                       
Left Join basInsuredClaimInfo ICI  
 On ICI.mapJobID = LV.mapJobID  
 And ICI.ClaimID = CL.ClaimID  
WHERE                                                   
LV.mapJobID=@map_job_id                                                   
AND                                                  
LV.PeriodTypeCode='FULL'                                                  
AND                                                   
LV.CurrentStatus='Approved'                                                  
            
EXEC sp_dp_LogDataProcessorState @map_job_id, @map_queue_id, 0, @sp_name, @log_Message                
                              
/******************************************************************                                                            
  Insert data to @Actions                                                                                                                       
*******************************************************************/                                                                                                           
SET @log_message = 'Insert data to @Actions'                            
                                                  
DECLARE @Actions TABLE                                                                              
(                                                 
ClaimOrEventID  int,                     
ActionType CHAR(2),                                                
ReasonForAction VARCHAR(50),                                                
BeginDate DATETIME,                        
EmployeeID VARCHAR(20),                         
FirstName VARCHAR(30) ,                          
LastName VARCHAR(30)                                               
)                                                  
                                                  
                       
INSERT INTO @Actions                                                                                 
(                                      
ClaimOrEventID,                                
ActionType,                                              
ReasonForAction,                                    
BeginDate,                        
EmployeeID,                         
FirstName,                        
LastName                                                                         
)                                                  
                                                                                        
                                                
/******************************************************************                                                                                                                        
 CLAIMS -  Elimination Period Records   < 2013                                                                                      
*******************************************************************/                     
           
(                         
                        
SELECT DISTINCT                                                                       
 [CL].[ClaimID],                                                  
 CASE WHEN CL.PayGroup='001' THEN 'ZG' ELSE 'ZI' END,                                                                                                                
 CASE WHEN CL.PayGroup='001' THEN '01' ELSE '10' END,                                                                                             
 DATEADD(DAY,-6,CL.ElimEndDate),                    
 CL.EmployeeID,                         
 CL.FirstName,                        
 CL.LastName                                 
FROM @STDClaims CL                                                
WHERE CL.DisabilityBeginDate < '01/01/2013'                         
AND        
CL.[DisabilityBeginDate]  < CL.BenefitBeginDate        
                        
/******************************************************************                                                                                                                        
 CLAIMS -  Elimination Period Records   >= 2013                                                                                      
*******************************************************************/                          
                        
UNION                        
                                                 
SELECT DISTINCT                         
 [CL].[ClaimID],                                                  
 CASE WHEN CL.PayGroup='001' THEN 'ZG' ELSE 'ZI' END,                                                                                                                
 CASE WHEN CL.PayGroup='001' THEN '05' ELSE '10' END,                                                                                             
 DATEADD(DAY,-6,CL.ElimEndDate),                        
 CL.EmployeeID,                         
 CL.FirstName,                        
 CL.LastName                                                 
FROM @STDClaims CL                                               
WHERE CL.DisabilityBeginDate >= '01/01/2013'                         
AND        
CL.[DisabilityBeginDate]  < CL.BenefitBeginDate       
                    
                          
                          
                         
                          
/******************************************************************                                                                                                                        
  CLAIMS - Open Not Approved Paid Claim Actions                                                                          
*******************************************************************/                                                 
UNION                          
                                               
SELECT DISTINCT                                            
 CL.ClaimID,         
 'ZI',                                                                                                                          
 '09',                                       
 CL.BenefitBeginDate,                        
 CL.EmployeeID,                         
 CL.FirstName,                        
 CL.LastName                                                                      
FROM @STDClaims CL                          
WHERE                                                 
CL.OCICurrentStatus='Open' AND                           
CL.IsApproved=0  AND                         
CL.PayGroup='001' AND                        
CL.MaternityClaim=0               
                        
                        
UNION                        
                        
/******************************************************************                                                                                                                        
   CLAIMS - Closed Claims with no FML RTW Date                                                                          
*******************************************************************/                           
                        
                        
SELECT DISTINCT                                            
  CL.ClaimID,                                                                    
 'ZI',                                                                                              
 '09',                                       
 CL.BenefitBeginDate,                        
 CL.EmployeeID,                         
 CL.FirstName,                        
 CL.LastName                                                                      
FROM @STDClaims CL                          
LEFT JOIN  @FMLEvents FML ON CL.FMLEventID=FML.EventID                           
WHERE                                                 
CL.OCICurrentStatus='Closed' AND                      
FML.ConfirmedRTWDate IS NULL AND                        
CL.MaternityClaim=0                        
                        
                          
                          
                         
                                          
/***********************************************************************************                                                                                       
CLAIMS - Open Approved Claims < 2013                                                               
************************************************************************************/                                                 
                              
UNION                            
                                                 
SELECT DISTINCT                                                                       
 [CL].[ClaimID],                                                                            
 'ZG',                                                                                                            
 CASE                                                                                                   
 WHEN (CL.FMLEventID IS NOT NULL AND CL.MaternityClaim = 0) THEN '01'                                        
 WHEN CL.MaternityClaim = 1 THEN '02'                                              
 WHEN (CL.FMLEventID IS NULL AND CL.MaternityClaim = 0) THEN '03'                                                                              
 END ,                          
 CL.BenefitBeginDate,                        
 CL.EmployeeID,                         
 CL.FirstName,                        
 CL.LastName                                                                
FROM @STDClaims CL                              
WHERE                              
--CL.ClaimStatusEventCode='Op' AND                            
CL.DisabilityBeginDate < '01/01/2013' AND                          
CL.IsApproved=1                          
                          
                                                     
                                        
/***********************************************************************************                                                                                                     
CLAIMS - Open Approved Claims >= 2013 (Non Maternity)                                                              
************************************************************************************/                                                 
UNION                                        
                                               
SELECT DISTINCT                                                                       
 [CL].[ClaimID],                                                                  
 'ZG',                                                                                                                 
 CASE                                  
 WHEN (CL.FMLEventID IS NOT NULL) THEN '06'           
 WHEN (CL.FMLEventID IS NULL) THEN '08'                                                                              
 END ,                                    
 CMP.BeginDate,                        
 CL.EmployeeID ,                        
 CL.FirstName,                        
 CL.LastName                                                                
FROM @STDClaims CL INNER JOIN @TierList CMP ON CL.ClaimID = CMP.ClaimID                                          
WHERE                                                 
--CL.ClaimStatusEventCode='Op' AND                           
CL.DisabilityBeginDate > '12/31/2012' AND                           
CMP.AdviceToPayServiceBenefitPercent = '1.00' AND                           
CL.IsApproved=1 AND        
CMP.BeginDate <= CL.ApprovedThroughDate  AND        
CMP.BeginDate <= @reporting_period_end AND      
CL.MaternityClaim = 0                               
                           
                           
                           
                           
                                        
/***********************************************************************************                                                                                                                       
CLAIMS - Open Approved Claims >= 2013 (Maternity)                                                              
************************************************************************************/                                                 
UNION                                        
                                               
SELECT DISTINCT                                                                       
 [CL].[ClaimID],                                                                  
 'ZG',                                                                                                                 
 '07',                                    
 CMP.BeginDate,                        
 CL.EmployeeID ,                        
 CL.FirstName,                        
 CL.LastName                                                                
FROM @STDClaims CL INNER JOIN @TierList CMP ON CL.ClaimID = CMP.ClaimID                                          
WHERE                                                 
--CL.ClaimStatusEventCode='Op' AND                           
CL.DisabilityBeginDate > '12/31/2012' AND                           
CMP.AdviceToPayServiceBenefitPercent = '1.00' AND                           
CL.IsApproved=1 AND        
CMP.BeginDate <= CL.ApprovedThroughDate  AND        
CMP.BeginDate <= @reporting_period_end AND      
CL.MaternityClaim = 1                                     
                           
                           
                           
                           
                                        
/***********************************************************************************                                                                                                                       
CLAIMS - Open Approved Claims >= 2013                                                               
************************************************************************************/                                                    
UNION                             
                                       
SELECT DISTINCT                        
 [CL].[ClaimID],                                                                        
 'ZG',                  
 CASE                                                                                                   
 WHEN (CL.FMLEventID IS NOT NULL AND CL.MaternityClaim = 0) THEN '09'                                        
 WHEN CL.MaternityClaim = 1 THEN '10'                                              
 WHEN (CL.FMLEventID IS NULL AND CL.MaternityClaim = 0) THEN '11'                                                                              
 END ,                                    
 CMP.BeginDate,                        
 CL.EmployeeID ,                         
 CL.FirstName,                        
 CL.LastName                                                                       
FROM @STDClaims CL INNER JOIN @TierList CMP ON CL.ClaimID = CMP.ClaimID                           
WHERE                                                 
--CL.ClaimStatusEventCode='Op' AND                           
CL.DisabilityBeginDate > '12/31/2012' AND                           
CMP.AdviceToPayServiceBenefitPercent = '0.75' AND                           
CL.IsApproved=1 AND        
CMP.BeginDate <= CL.ApprovedThroughDate AND        
CMP.BeginDate <= @reporting_period_end                      
                                         
                            
                                                
/***********************************************************************************                                                                                                                       
FML - Open FML Actions which are Paid For a period of time                                                              
************************************************************************************/                                                       
UNION                                                
                                                
SELECT DISTINCT                                                                       
 FML.EventID,                                         
 'ZG',                                                                                                           
 CASE WHEN (FML.EventStartDate <'01/01/2013') THEN '01' ELSE  RSN.ZGCode END,                                    
 FML.EventStartDate,                        
 FML.EmployeeID ,                         
 FML.FirstName,                        
 FML.LastName                                                           
FROM @FMLEvents FML                 
INNER JOIN CARNYLifeReasonCodes RSN ON FML.ReasonForLeaveDescription = RSN.Description  AND RSN.ZGCode IS NOT NULL                                                 
 WHERE        
 FML.EventStartDate <= @reporting_period_end                                                 
                  
                                                
/******************************************************************                                                                                                        
FML - FML Only Actions (i.e. no Claims and Unpaid)                                                                          
*******************************************************************/                                                 
                                                
UNION                                              
                                                
SELECT DISTINCT                           
 FML.EventID,                                                                                     
 'ZI',                                              
 RSN.ZICode,                                    
 CASE                
 WHEN (FML.ReasonForLeaveDescription='NEWBORN/PATERNITY') THEN DATEADD(WEEK,1,FML.EventStartDate)                
 WHEN (FML.ReasonForLeaveDescription='ADOPTION') THEN DATEADD(WEEK,4,FML.EventStartDate)                
 WHEN (FML.ReasonForLeaveDescription='Corp Leave - Surggot') THEN DATEADD(WEEK,4,FML.EventStartDate)                
 ELSE FML.EventStartDate                
 END,                        
 FML.EmployeeID,                         
 FML.FirstName,                        
 FML.LastName                                    
FROM @FMLEvents FML                                
                              
INNER JOIN CARNYLifeReasonCodes RSN ON FML.ReasonForLeaveDescription = RSN.Description                          
WHERE                        
FML.EventStartDate <= DATEADD(DAY,-5,GETDATE())                        
AND FML.STDClaimID IS NULL        
AND        
(         
(FML.ReasonForLeaveDescription='NEWBORN/PATERNITY' AND DATEADD(WEEK,1,FML.EventStartDate) <=@reporting_period_end)        
 OR        
(FML.ReasonForLeaveDescription='ADOPTION' AND DATEADD(WEEK,4,FML.EventStartDate) <=@reporting_period_end)        
OR        
(FML.ReasonForLeaveDescription='Corp Leave - Surggot' AND  DATEADD(WEEK,4,FML.EventStartDate)    <=@reporting_period_end)        
OR        
(FML.ReasonForLeaveDescription NOT IN ('Corp Leave - Surggot','ADOPTION','NEWBORN/PATERNITY' ) AND  FML.EventStartDate    <=@reporting_period_end)        
        
)        
                                  
                        
                  
                                             
                          
/******************************************************************                                                                                                                        
FML - Closed FML Only Actions (i.e. no Claims and Unpaid)                                                                          
*******************************************************************/                                                 
                                                                             
                                            
UNION                                              
                                                
SELECT DISTINCT                                                              
 FML.EventID,                                                                               
 'ZJ',                                              
 RSN.ZJCode,                                    
 FML.ConfirmedRTWDate,                        
 FML.EmployeeID ,                         
 FML.FirstName,                        
 FML.LastName                                                                                      
                                                 
FROM @FMLEvents   FML                                
INNER JOIN CARNYLifeReasonCodes RSN ON FML.ReasonForLeaveDescription = RSN.Description                                             
WHERE                                                 
FML.ConfirmedRTWDate IS NOT NULL                                               
AND FML.STDClaimID IS NULL                
                           
                      
)        
                      
    
                      
/******************************************************************                                                                                                                        
CLAIMS - Closed and where the last action was ZI                                                                                                            
*******************************************************************/                                                  
                                            
                    
                    
INSERT INTO @Actions                                                      
(                                      
ClaimOrEventID,                                
ActionType,                                              
ReasonForAction,                                    
BeginDate,                        
EmployeeID,                         
FirstName,                        
LastName                                           
)                         
                    
(                    
                                      
                                                
SELECT DISTINCT                               
 FML.STDClaimID,                                                                               
 'ZJ',                                              
 RSN.ZJCode,                                    
 FML.ConfirmedRTWDate,                        
 FML.EmployeeID ,                         
 FML.FirstName,                        
 FML.LastName                                                                                                           
                                                 
FROM @STDClaims   CL                        
INNER JOIN  @FMLEvents FML ON CL.FMLEventID=FML.EventID                              
INNER JOIN CARNYLifeReasonCodes RSN ON FML.ReasonForLeaveDescription = RSN.Description                      
INNER JOIN (SELECT ClaimOrEventID, ActionType,BeginDate, ROW_NUMBER() OVER (PARTITION BY ClaimOrEventID ORDER BY BeginDate DESC) AS "ActionOrder"  FROM @Actions) ACT ON ACT.ClaimOrEventID=CL.ClaimID                                                  
WHERE                                                 
FML.ConfirmedRTWDate IS NOT NULL AND                                                
CL.OCICurrentStatus='Closed'  AND                    
ACT.ActionOrder=1 AND                    
ACT.ActionType='ZI' AND                           
CL.MaternityClaim=0                     
                    
                    
                            
/******************************************************************                                                                                                                        
CLAIMS - Closed and where the last action was ZG                                                                                                            
*******************************************************************/                                                   
                                                
UNION                                                
                                  
SELECT DISTINCT                                                                       
 [CL].[ClaimID],                                                                        
 'ZH',                                              
 '01',                                    
 FML.ConfirmedRTWDate ,                        
 CL.EmployeeID,                         
 FML.FirstName,                        
 FML.LastName                                                                                                                
                                          
FROM @STDClaims   CL                        
INNER JOIN  @FMLEvents FML ON CL.FMLEventID=FML.EventID                              
INNER JOIN (SELECT ClaimOrEventID, ActionType,BeginDate, ROW_NUMBER() OVER (PARTITION BY ClaimOrEventID ORDER BY BeginDate DESC) AS "ActionOrder"  FROM @Actions) ACT ON ACT.ClaimOrEventID=CL.ClaimID                            
LEFT JOIN  @Components Comp ON CL.ClaimId=Comp.ClaimID AND Comp.ComponentCode='RBB'                                                
WHERE                     
CL.OCICurrentStatus='Closed'  AND                    
ACT.ActionOrder=1 AND                    
ACT.ActionType='ZG'                     
AND                                                
(                    
CL.MaternityClaim=0 AND                           
FML.ConfirmedRTWDate IS NOT NULL                                    
)                                                
OR                                    
(                                          
Comp.ClaimID IS NOT NULL  AND                                    
FML.EventID IS NOT NULL AND                                           
CL.MaternityClaim=0 AND                           
FML.RTWDate IS NOT NULL                             
)                                                
                                                
)                    
                  
                  
                                               
                                                  
/******************************************************************                        
FML - Closed FML Actions which are Paid For a period of time and now closed                                                                                  
*******************************************************************/                                                 
UNION                                                
                                                 
SELECT DISTINCT                             
 FML.EventID,                                                                                            
 'ZH',                                                                                                           
 RSN.ZHCode,                               
 FML.ConfirmedRTWDate,                        
 FML.EmployeeID,                         
 FML.FirstName,                        
 FML.LastName                                                                  
 FROM @FMLEvents FML                  
 INNER JOIN (SELECT ClaimOrEventID, ActionType,BeginDate, ROW_NUMBER() OVER (PARTITION BY ClaimOrEventID ORDER BY BeginDate DESC) AS "ActionOrder"  FROM @Actions) ACT ON ACT.ClaimOrEventID=FML.EventID                       
 INNER JOIN CARNYLifeReasonCodes RSN ON FML.ReasonForLeaveDescription = RSN.Description  AND RSN.ZHCode IS NOT NULL                               
WHERE                  
ACT.ActionOrder=1 AND                    
ACT.ActionType='ZG'  AND                                    
FML.ConfirmedRTWDate IS NOT NULL                         
                
                            
                                                 
EXEC sp_dp_LogDataProcessorState @map_job_id, @map_queue_id, 0, @sp_name, @log_Message                            
                              
/******************************************************************                                                                    
  Header Insert                                           
*******************************************************************/                                 
SET @log_message = 'Create Header'                               
                                
INSERT INTO out_cra_stdfml_generic                                
([mapDataChangeDate],                                 
 [mapJobID],                                 
 [mapQueueID],             
 [mapClientID],                                 
 [mapRecordType],                                  
 [KeyField1],                                 
 [KeyField2],                                 
 [KeyField3],                                 
 [Field1],                                 
 [Field2],                                 
 [Field3],                                 
 [Field4]                                
)                                 
                                   
(SELECT                          
GetDate()                                 
,@map_job_id                                 
,@map_queue_id             
,@map_client_id                                 
,'H'                                
,'H' --KEYFIELD1                                       
,'H' --KEYFIELD2                                    
,'H' --KEYFIELD3                                    
,'H' --FIELD1                                    
,REPLACE(CONVERT(VARCHAR(20),GETDATE(),101),'/','')  --FIELD2                                    
,'UNUM' --FIELD3                                    
,NULL --FIELD4                                    
                                       
)                                  
EXEC sp_dp_LogDataProcessorState @map_job_id, @map_queue_id, 0, @sp_name, @log_Message                                   
                                 
/******************************************************************                                                                       
  Detail Insert                                                                
*******************************************************************/                                 
SET @log_message = 'Detail Insert'                               
                                
INSERT INTO out_cra_stdfml_generic                               
([mapDataChangeDate],          
 [mapJobID],                                 
 [mapQueueID],             
 [mapClientID],                                 
 [mapRecordType],                                 
 [KeyField1],                                 
 [KeyField2],              
 [KeyField3],                                 
 [Field1],                                 
 [Field2],                                 
 [Field3],                                 
 [Field4],                                 
 [Field5],                                 
 [Field6],                                 
 [Field7],                                 
 [Field8],                                
 [Field9],                                
[Field10]                                 
)                                     
(SELECT DISTINCT                                     
GetDate()                                 
,@map_job_id                                 
,@map_queue_id                                 
                 
,@map_client_id                                 
,'D'                                
,ACT.ClaimOrEventID --KEYFIELD1                                       
,ACT.ActionType --KEYFIELD2                                    
,ACT.ReasonForAction --KEYFIELD3                        
,'D' --FIELD1                                    
,'000000000' --FIELD2                                    
,ACT.EmployeeID --FIELD3                                    
,ACT.LastName --FIELD4                                    
,ACT.FirstName --FIELD5                                  
,ACT.ActionType --FIELD6                                
,RIGHT('00' + ACT.ReasonForAction,2) --FIELD7                                   
,Max (REPLACE(CONVERT(VARCHAR(20),ACT.BeginDate,101),'/','')) --FIELD8                                
,'12319999' --FIELD9                                    
,Max (ACT.BeginDate)
FROM @Actions ACT                                           
Group By
ACT.ClaimOrEventID --KEYFIELD1                                       
,ACT.ActionType --KEYFIELD2                                    
,ACT.ReasonForAction --KEYFIELD3                        
,ACT.EmployeeID --FIELD3                                    
,ACT.LastName --FIELD4                                    
,ACT.FirstName --FIELD5                                  
,ACT.ActionType --FIELD6                                
,RIGHT('00' + ACT.ReasonForAction,2) --FIELD7                                   
)                       
                              
EXEC sp_dp_LogDataProcessorState @map_job_id, @map_queue_id, 0, @sp_name, @log_Message                                
                                                           
END TRY                                                                                                                                                                                      
                                                          
BEGIN CATCH                       
                                                                                                                                  
     -- Store the Error Message in the var                                                      
   SELECT @error_message=@sp_name + ':Error Message is: ' + ERROR_MESSAGE() + ';Error At Line:' + Cast(ERROR_LINE()  as varchar)                                                      
                                                         
                                                         
   /*************************************************************************                                                      
    Log Error and Conclude Job Logging to mapDataProcessorMonitor                                                      
   *************************************************************************/                                              
   EXEC sp_dp_LogDataProcessorState @map_job_id, @map_queue_id, 0, 'Error', @error_message, 0 ,0                                                      
                                                         
                                        
   RAISERROR(@error_message, 16, 1)                  
                                                                                                                                                       
                                                                                                                                            
                                                                                         
END CATCH
go
dba.stagetodbo
go
