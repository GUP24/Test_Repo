Create Procedure stage.sp_TCS_JobLogic_BCBSTN_Payroll_Quarterly                                                                            
      (                                                                                
       @intClientID    as int,                                                                                 
       @intJobID      as int,                                                                              
       @intSystemID  as int,                                                                              
       @intJobRunLogID  as int,                                                                              
       @intTestMode    as int,                                                                                
       @intAuditMode    as int,                                                                                
       @intTrackChanges as int                                                                                
      )                                                                                
                                                                              
As Begin                                                                            
                                                                              
/******************************************************************                                                                              
Purpose : This Proc will run job-specific logic for BCBSTN_Payroll_Quarterly                                                                          
                                                                              
Inputs  : ClientID, JobID, TestMode, AuditMode, TrackChanges                                                                              
                                                                                
Returns : None                                                                              
                                                                              
Authors : Patrick Killalea 10/May/2011                                                                            
                                                                              
History:                                                                               
                                                                              
Notes:                                                                                
                                                                              
*******************************************************************/                                                                              
                                                                              
 Declare @intError int                                                                            
 Declare @varMessage varchar(255)                                                                              
 Declare @varSPName varchar(50)                                                                              
                                                                               
 Declare @varStoredProc varchar(200)                                                                              
 Declare @varLogMsg  varchar(500)                                                                              
 Declare @varDWGroupID varchar(20)                                                                              
 Declare @key   varchar(30)                                                                              
 Declare @DetailRecords int               
        
 /*                                                                              
 Declare @intClientID  int                    
  Declare @intJobID   int                            
  Declare @intJobRunLogID  int                                      
  Declare @intTestMode  int                                           
  Declare @intAuditMode  int                                             
  Declare @intTrackChanges int                                             
                                                                               
  Set @intClientID  = 20033                                                                              
  Set  @intJobID  = 1583                                                                             
  Set  @intJobRunLogID  = -1                                                                     
  Set  @intTestMode   = 1                                                                                
  Set  @intAuditMode  = 0                                                                              
  Set  @intTrackChanges = 0                                                                              
 */                                                                              
                                                                         
                                                                               
 Set @varStoredProc = 'sp_TCS_JobLogic_BCBSTN_Payroll_Quarterly';                                                                          
                                                                  
                                                
/******************************************************************            
  Create a CTE and store the payment amounts           
*******************************************************************/             
          
WITH PaymentAmounts(ClaimID,ClaimPaymentID,StatusCode,grossamt,                                                                  
  offsetamt,sstax,medtax,lienamt,garnish,childs,alimony,deducts, BasicBenefitIndicatorCode) AS                                            
(                                                                            
SELECT                                                                            
 CP.ClaimID,                                           
 CP.ClaimPaymentID,                                                                                    
 PS.ClaimPaymentStatusCode ,                                                                              
 CASE --GrossWeeklyBenefit   Field14                             
 WHEN COMPRef.ComponentCategoryCode='BEN' AND PS.ClaimPaymentStatusCode IN ('Rcom','Scom')                            
 THEN (CPD.ComponentAmount * -1)                                                                                          
 WHEN COMPRef.ComponentCategoryCode='BEN'                              
 THEN CPD.ComponentAmount                                                                   
 END,                                                                          
                                                                           
 CASE --WeeklyOffSet   Field15                                                                
 WHEN COMPRef.ComponentCategoryCode IN ('OFF','RED') AND PS.ClaimPaymentStatusCode IN ('Rcom','Scom')                            
 THEN (CPD.ComponentAmount * -1)                             
 WHEN COMPRef.ComponentCategoryCode IN ('OFF','RED')                             
 THEN CPD.ComponentAmount                                                                                     
 END,                                                               
                                                                          
 CASE --SstaxWeekly   Field17                                                                          
  WHEN (CPD.ComponentCode='Sstx' OR CPD.ComponentCode='Msstx') AND PS.ClaimPaymentStatusCode IN ('Rcom','Scom')                            
  THEN (CPD.ComponentAmount * -1)                      
  WHEN (CPD.ComponentCode='Sstx' OR CPD.ComponentCode='Msstx')                             
  THEN CPD.ComponentAmount                                
 END,                                                                          
                                                  
 CASE --MedtaxWeekly   Field18                                                              
  WHEN (CPD.ComponentCode='Mdtx' OR CPD.ComponentCode='Mmdtx') AND PS.ClaimPaymentStatusCode IN ('Rcom','Scom')                            
  THEN (CPD.ComponentAmount * -1)                          
  WHEN (CPD.ComponentCode='Mdtx' OR CPD.ComponentCode='Mmdtx')                             
  THEN CPD.ComponentAmount                                                            
 END,                                                                          
                   
 CASE --LienAmtWeekly   Field20                                                                                  
  WHEN (CPD.ComponentCode='Lien' OR CPD.ComponentCode='Liendd') AND PS.ClaimPaymentStatusCode IN ('Rcom','Scom')                            
  THEN (CPD.ComponentAmount * -1)                          
  WHEN (CPD.ComponentCode='Lien' OR CPD.ComponentCode='Liendd')                             
  THEN CPD.ComponentAmount                                                                                   
 END,                                                                              
                                                                          
 CASE --GarnishWeekly  Field21                                                                          
  WHEN CPD.ComponentCode='Garn' AND PS.ClaimPaymentStatusCode IN ('Rcom','Scom')                            
  THEN (CPD.ComponentAmount * -1)                           
  WHEN CPD.ComponentCode='Garn'                            
  THEN CPD.ComponentAmount                                                                               
 END,                                                                          
                                                                           
 CASE --ChildsWeekly   Field22                                                          
  WHEN (CPD.ComponentCode='Chls' OR CPD.ComponentCode='Chlsdd') AND PS.ClaimPaymentStatusCode IN ('Rcom','Scom')                            
  THEN (CPD.ComponentAmount * -1)                          
  WHEN (CPD.ComponentCode='Chls' OR CPD.ComponentCode='Chlsdd')                             
  THEN CPD.ComponentAmount                                                                                  
 END,                                                                             
                                                                           
 CASE --AlimonyWeekly   Field23                                                                          
  WHEN (CPD.ComponentCode='Alim' OR CPD.ComponentCode='Alimdd') AND PS.ClaimPaymentStatusCode IN ('Rcom','Scom')                            
  THEN (CPD.ComponentAmount * -1)                             
  WHEN (CPD.ComponentCode='Alim' OR CPD.ComponentCode='Alimdd')                             
  THEN CPD.ComponentAmount                                                                                
 END,                                                                      
                                                                       
 CASE --Deducts                                                                                             
  WHEN COMPRef.ComponentTypeCode='DST' AND PS.ClaimPaymentStatusCode IN ('Rcom','Scom')                            
  THEN (CPD.ComponentAmount * -1)                            
  WHEN COMPRef.ComponentTypeCode='DST'                              
  THEN CPD.ComponentAmount                                                                                  
 END,                  
                             
  COMPRef.BasicBenefitIndicatorCode                                             
                   
 FROM DataIOClaimPayment CP                                                                          
 INNER JOIN  DataIOClaimPaymentDetail CPD                                                                            
  ON  CP.ClaimPaymentID  = CPD.ClaimPaymentID  AND CP.mapJobID = CPD.mapJobID                                                                             
 INNER JOIN basComponentRefTable COMPRef                                                           
  ON CPD.ComponentCode = COMPRef.ComponentCode AND CPD.mapJobID = COMPRef .mapJobID                                                                        
 Inner Join DataIOClaimPaymentStatus PS                                    
   On  CP.ClaimID = PS.ClaimID                                                         
    and CP.ClaimPaymentID = PS.ClaimPaymentID                                                        
    and CP.mapJobID = PS.mapJobID                                                                      
 WHERE                                                                            
  CP.mapJobID = @intJobID                               
                                    
)          
          
                                                                         
/******************************************************************            
  Insert into DataIOGeneric Table            
*******************************************************************/             
          
          
Insert Into DataIOGeneric (                                                                            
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
  Field16,                                                                            
  Field17,                                                                            
  Field18,                                        
  Field19,                                                                          
  Field20,                                                                            
  Field21,                                                                
  Field22,                                                                            
  Field23,                                                                            
  Field24,                                                                            
  Field25,                                               
  Field26,                                                                            
  Field27,                                                                            
  Field28,                                                           
  Field29,                                                                   
  Field30,                                                                            
  Field31,                                                                            
  Field32,                                                                            
  Field33,                            
  Field34,                                                                            
  Field35,                                                                            
  Field36,                                                                            
  Field37,                                                     
  Field38,                                                                          
  Field39,                                                        
  Field40,                                                                            
  Field41)                                                                              
                                                                        
(Select Distinct                                             
@intJobID,    -- mapJobID                                                                              
@intJobRunLogID,   -- mapJobRunLogID                                                               
'0',      -- mapDirectionFlag                                  
@intSystemID,    -- mapSystemID                                                                   
@intClientID,    -- mapClientID                                                                              
'Detail',     -- mapRecordType                                                                              
NULL,      -- mapActionCode                                          
NULL,      -- mapErrorCode                                                                              
CL.SubscriberID,   -- KeyField1                                                                      
CL.ClaimID,    -- KeyField2                                                                              
CP.ClaimPaymentDisplayID,   -- KeyField3                                                                            
REPLACE(ME.SSN,'-',''), -- Field1                                                                            
TCSInd.EmployeeID,   -- Field2                                                                          
ME.NameFirst,    -- Field3                                            
ME.NameMiddle,   -- Field4                                                                          
ME.NameLast,    -- Field5                                                                       
CASE  -- Field6                                     
 WHEN CL.ClaimantCustomerID != CP.PayeeCustomerID                                    
 AND NOT EXISTS (Select TOP 1 * FROM PaymentAmounts WHERE BasicBenefitIndicatorCode='Y'                                   
 AND ClaimPaymentID=CP.ClaimPaymentID)                                  
 THEN CASE                                  
  WHEN CS.CustomerTypeCode = 'Org'                                     
  THEN LTRIM(RTRIM(NM.OrgFirstName)) + ' ' +LTRIM(RTRIM(NM.OrgSecondName))                                     
  ELSE LTRIM(RTRIM(ME.NameLast))+ ' ' + LTRIM(RTRIM(ME.NameFirst)) + ' ' + LTRIM(RTRIM(ME.NameMiddle))                                    
 END                                  
 ELSE                                  
NULL                                    
END,                                                                               
Replace (Convert (Char(10), CI.DisabilityBeginDate,111),'/','-'), -- Field7                                                                            
CASE WHEN STD.InvalidReasonCode != 'I'   -- Field8                                                                          
THEN ISNULL(Replace(Convert(Char(10),DATEADD(DAY,1,STD.UserEliminationPeriodEndDate),111),'/','-'),Replace(Convert(Char(10),DATEADD(DAY,1,STD.PlanEliminationPeriodEndDate),111),'/','-'))                                                                    
  
   
ELSE NULL                                                                       
END,                                                                         
Replace (Convert (Char(10), CI.DisabilityCertifyEndDate,111),'/','-'), -- Field9                                                                         
RIGHT(REPLICATE('0',10) + CAST(CP.ClaimPaymentDisplayID AS VARCHAR(10)),10),  -- Field10                                                                        
Replace (Convert (Char(10), PS.BatchCycleDate,111),'/','-'),  -- Field11                                  
'STD',      -- Field12                                                               
IA.PolicyID,     -- Field13                                                                             
(Select ISNULL(SUM(grossamt),'0.00')FROM PaymentAmounts WHERE ClaimPaymentID=CP.ClaimPaymentID AND StatusCode = PS.ClaimPaymentStatusCode),               
(Select ISNULL(SUM(offsetamt),'0.00')FROM PaymentAmounts WHERE ClaimPaymentID=CP.ClaimPaymentID  AND StatusCode = PS.ClaimPaymentStatusCode),                     
(Select ISNULL(SUM(grossamt),'0.00')+ISNULL(SUM(offsetamt),'0.00')FROM PaymentAmounts WHERE ClaimPaymentID=CP.ClaimPaymentID AND StatusCode = PS.ClaimPaymentStatusCode),                                                                        
(Select ISNULL(SUM(sstax),'0.00')FROM PaymentAmounts WHERE ClaimPaymentID=CP.ClaimPaymentID AND StatusCode = PS.ClaimPaymentStatusCode),                                                                               
(Select ISNULL(SUM(medtax),'0.00')FROM PaymentAmounts WHERE ClaimPaymentID=CP.ClaimPaymentID AND StatusCode = PS.ClaimPaymentStatusCode),                                                                                              
(Select ISNULL(SUM(deducts),'0.00')-ISNULL(SUM(alimony),'0.00')-ISNULL(SUM(childs),'0.00')-ISNULL(SUM(garnish),'0.00')-ISNULL(SUM(lienamt),'0.00')-ISNULL(SUM(sstax),'0.00')-ISNULL(SUM(medtax),'0.00')FROM PaymentAmounts WHERE ClaimPaymentID=CP.ClaimPaymentID AND StatusCode = PS.ClaimPaymentStatusCode),                
(Select ISNULL(SUM(lienamt),'0.00')FROM PaymentAmounts WHERE ClaimPaymentID=CP.ClaimPaymentID AND StatusCode = PS.ClaimPaymentStatusCode),                                                                                 
(Select ISNULL(SUM(garnish),'0.00')FROM PaymentAmounts WHERE ClaimPaymentID=CP.ClaimPaymentID AND StatusCode = PS.ClaimPaymentStatusCode),                                                                           
(Select ISNULL(SUM(childs),'0.00')FROM PaymentAmounts WHERE ClaimPaymentID=CP.ClaimPaymentID AND StatusCode = PS.ClaimPaymentStatusCode),                                                                           
(Select ISNULL(SUM(alimony),'0.00')FROM PaymentAmounts WHERE ClaimPaymentID=CP.ClaimPaymentID AND StatusCode = PS.ClaimPaymentStatusCode),                                                                                          
(Select ISNULL(SUM(deducts),'0.00')+ISNULL(SUM(grossamt),'0.00')+ISNULL(SUM(offsetamt),'0.00')FROM PaymentAmounts WHERE ClaimPaymentID=CP.ClaimPaymentID AND StatusCode = PS.ClaimPaymentStatusCode),                                               
Replace (Convert (Char(10), CP.PaymentPeriodBeginDate,111),'/','-'), -- Field25                                                                      
Replace (Convert (Char(10), CP.PaymentPeriodEndDate,111),'/','-'), -- Field26                                                                           
R8.TaxLocationDescriptionText,     -- Field27                                                                          
R8.PlanCode,      -- Field28                                                                          
R8.GradeCode,       -- Field29                                                                  
R8.PhoneNumberText,     -- Field30                                                          
Replace (Convert (Char(10), R8.ProfessionalExperienceDate,111),'/','-'),    -- Field31                                                                          
Replace (Convert (Char(10), R8.LastIncreaseDate,111),'/','-'),  -- Field32                                                                          
R8.DivisionIdentifier,    -- Field33                         
R8.DivisionName,  -- Field34                                                                          
R8.DepartmentCode,     -- Field35                                                                          
R8.DepartmentDescriptionText,  -- Field36                                                                          
R8.DepartmentLocationText,  -- Field37                                                                          
R8.ManagerIdentifier,   -- Field38                                        
R8.ManagerName,   -- Field39                                                                          
R8.ManagerPhoneNumberText,  -- Field40                                                                
R8.ManagerElectronicAddressText   -- Field41                                                                  
                                                                      
                                                                    
                                                
 From DataIOClaim CL                                                                            
 Inner Join DataIOClaimPayment CP                                                                       
 ON CL.ClaimID = CP.ClaimID                                                                              
     AND CL.mapJobID = CP.mapJobID                                                                                                             
 Inner Join DataIOMember ME                                                         
   On  ME.SubscriberID = CL.SubscriberID                                                     
    and ME.mapJobID = CL.mapJobID                                                                       
 Inner Join DataIOClaimantInfo CI                                                                              
   On  CL.ClaimID = CI.ClaimID                                                                                           
    and CL.mapJobID = CI.mapJobID                                                                           
 Inner Join DataIOIndividualAgreement IA                                                                          
   On  CL.ClaimID = IA.ClaimID                                                                                           
    and CL.mapJobID = IA.mapJobID                                                                      
 Inner Join DataIOClaimPaymentStatus PS                         
   On  CP.ClaimID = PS.ClaimID                                                         
    and CP.ClaimPaymentID = PS.ClaimPaymentID                                                        
    and CP.mapJobID = PS.mapJobID                               
 Inner Join DataIOSTDClaimCoverage STD                                                                              
   On  CL.ClaimID = STD.ClaimID                                                                                           
    and CL.mapJobID = STD.mapJobID                                                                
INNER JOIN DataIOTCSDemo TCSInd           
   ON  REPLACE(ME.SSN,'-','') = TCSInd.EmployeeTaxPayerID                                                                                          
   AND ME.mapJobID = TCSInd.mapJobID                                                            
 INNER JOIN dwMapRecord8 R8                                                                    
   On  TCSInd.EmployeeId= R8.EmployeeIdentifier                                                        
   and TCSInd.mapJobID = R8.mapJobID                                        
 INNER JOIN DataIOCustomer CS                                    
   On CP.PayeeCustomerID = CS.CustomerID                                      
   AND CL.mapJobID = CS.mapJobID                                                                 
 LEFT JOIN DataIOOrgName NM                                   
   On CP.PayeeCustomerID  = NM.CustomerID                                                               
   AND CL.mapJobID = NM.mapJobID                                      
                                                                
Where CL.mapJobID = @intJobID                                                                  
                                      
)           
          
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg                                                    
                                                                          
--                                                                            
-- If @@ERROR != 0                                                                            
--  Begin                                                                            
--   Set @intError = 1                                                                                
--   Goto ERRORHANDLER                                                                                
--  End                                                                            
--                                                                            
-- Exec sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg                                                                               
--                                                                                
 Return                                                                            
                                                                              
ErrorHandler:                                                                              
 --Get the SP name                                                                             
 Select @varSPName = object_name(@@procid)                                                                              
                                  
 -- Store the Error Message in the var                                                           
 Select @varMessage = Case @intError                                                                              
       When 1 Then 'Error: There was a problem with ' + @varLogMsg + '.'                                                                            
       Else 'General Error at ' + Cast(@intError as varchar)                                                                              
      End                               
                           
 --This will Raise the Error with the SP Name :: Error Message Set Above                                                                              
 Set @varMessage = @varSPName + ' :: ' + IsNull(@varMessage,'')                                                                              
                                                                               
 /*************************************************************************                                                               
 Log Error and Conclude Job Logging to mapDataProcessorMonitor                                                                              
 *************************************************************************/                                                                              
 Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, 'Error', @varMessage, 0, 0                                                                              
                                                                               
                                                
 RaisError (@varMessage, 16, 1)                                                                              
                                                                              
 Return                                                                            
End 

go
dba.stagetodbo
go
