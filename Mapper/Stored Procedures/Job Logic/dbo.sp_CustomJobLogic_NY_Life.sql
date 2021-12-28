Create Procedure [stage].[sp_CustomJobLogic_NY_Life]                                                                                                                                        
      (                                                                                                                                            
       @intClientID    as int,                                                                                                                                             
       @intJobID      as int,                                                                                                                                          
       @intSystemID  as int,                                                                                                                                          
       @intJobRunLogID  as int,                                                                                                                                          
       @intTestMode    as int,                                                                                                                                    
       @intAuditMode    as int,                                                                                                                                            
       @intTrackChanges as int                                                                                                                                            
      )                                                                                                                                    
                                                                                                                                          
As                                                                             
                                                                                            
/******************************************************************                                                                                            
Purpose :                                                                 
This Procedure will run job specific logic for New York Life                                                           
                                                                                          
Inputs : ClientID                                
   JobID                                
   TestMode                                
   AuditMode                                
   TrackChanges                                
                                 
Returns : None                                                                                         
                                                                                            
Authors : Patrick Killalea 19/August/2011                                                                                          
                                                                                            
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
DECLARE @iRowCount INT                                             
                                     
                                     
DECLARE @vcRegValue VARCHAR(255)                                                              
                      
DECLARE @dteRunDate DATETIME                                       
DECLARE @dtePayrollEndDate DATETIME                         
                                                                                 
/*                                                                          
 DECLARE @intClientID  int                                                                                            
 DECLARE @intJobID   int                                                                                            
 DECLARE @intJobRunLogID  int                                                                                            
 DECLARE @intTestMode  int                                                                                            
 DECLARE @intAuditMode  int                                                                                            
 DECLARE @intTrackChanges int                                                                                            
                                                 
 SET  @intClientID  = 22034                                                                                           
 SET  @intJobID    = 1634                                                                                        
 SET  @intJobRunLogID  = -1                                                                   
 SET  @intTestMode   = 0                                                                                         
 SET  @intAuditMode = 0                                                                                            
 SET  @intTrackChanges = 1                                                                               
*/                                                                                            
                                                                                  
SET @varStoredProc = 'sp_CustomJobLogic_NY_Life'                                                
                                                                                       
SET DATEFORMAT MDY                                                         
                                                                                      
Begin Try                               
                              
                              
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
 SET @dteRunDate = CONVERT (VARCHAR(10),getdate(),101)                                                           
END                                                  
ELSE                                                            
BEGIN                                                         
 SET @dteRunDate = CONVERT(datetime, @vcRegValue)                                                
END                                 
                              
                                                                                          
SET @dtePayrollEndDate = DATEADD(day,-1,@dteRunDate)                                                                                                
SET @dtePayrollEndDate = @dtePayrollEndDate + '23:59:59.000'                          
                                                                                    
                            
/******************************************************************                                                                                            
       Header                                                                                                                                         
*******************************************************************/                                                               
                                    
Set @varLogMsg = 'Header Record Mapping'                               
                                                                        
INSERT INTO DataIOGeneric                                            
  ([mapDataChangeDate],                                             
 [mapJobID],                                             
 [mapJobRunLogID],                                             
 [mapDirectionFlag],                                             
 [mapSystemID],                                             
 [mapClientID],                                             
 [mapRecordType],                                             
 [KeyField1],                                             
 [KeyField2],                                             
 [KeyField3],                                             
[Field1],                                             
 [Field2],                                             
 [Field3]                                            
)(SELECT TOP 1                                              
 getDate(),                                             
 @intJobID,                                             
 @intJobRunLogID,                                             
 '0',                                             
 @intSystemID,                                             
 @intClientID,                                             
 'H',                                             
 'H',                                             
 'H',                                             
 'H',                                              
 'H',                                             
 REPLACE(CONVERT(char(10),getdate(),101),'/',''),                                             
 'UNUM'                               
)                              
                              
Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))                                
                                
Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg                                 
                                
                                  
                                            
/******************************************************************                    
       Detail                                                                                                                                         
*******************************************************************/                                                   
Set @varLogMsg = 'Detail Record Mapping'                               
                                            
--Add in ZG records where claim is open                              
                              
INSERT INTO DataIOGeneric                                 
  ([mapDataChangeDate],                                             
 [mapJobID],                  
 [mapJobRunLogID],                                             
 [mapDirectionFlag],                                             
 [mapSystemID],                                             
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
 [Field9]                                        
)(SELECT DISTINCT                       
 getDate(),                                             
 @intJobID,                                             
 @intJobRunLogID,                                             
 '0',                                             
 @intSystemID,                                             
 @intClientID,                                             
 'D',                                    
 [ME].[MemberID],                                             
 [CL].[ClaimID],                                             
 'ZG',                                                            
 'D',                                             
 '000000000',                                             
 TCSInd.EmployeeID,                                             
 [ME].[NameLast],                                      
 [ME].[NameFirst],                                             
 'ZG',                                             
 CASE                                                     
 WHEN (CI.PrimaryDiagnosisCode  between '630' and '676'                                                
   OR CI.PrimaryDiagnosisCode IN ('V22','V23','V24','V25','V26','V27'))                                                       
   THEN '02'                                                    
    WHEN STDClaim.ClaimId IS NOT NULL                               
   THEN '01'                                   
   ELSE '03'                                       
  END,                                 
  REPLACE(CONVERT(char(10),CI.DisabilityBeginDate ,101),'/',''),                                               
 '12319999'                                    
                                           
FROM DataIOClaim CL                                            
INNER JOIN dataioclaimantinfo CI                                            
ON CL.ClaimID = CI.ClaimID                                                
AND CL.mapJobID = CI.mapJobID                                            
INNER JOIN DataIOComponentPayee CPO_PYE                                                  
ON CL.ClaimID = CPO_PYE.ClaimID                                              
AND CL.mapJobID = CPO_PYE.mapJobID                                   
AND CPO_PYE.BeginDate < CI.DisabilityCertifyEndDate                                            
AND CPO_PYE.AdviceToPayServiceBenefitPercent != 0                                        
AND CPO_PYE.ComponentCode = 'Bb'                                              
INNER JOIN DataIOMember ME                                            
ON CL.MemberID = ME.MemberID                                             
AND CL.mapJobID = ME.mapJobID                             
INNER JOIN DataIOClaimStatus CS                                            
ON CL.ClaimID = CS.ClaimID                                                
AND CL.mapJobID = CS.mapJobID                                 
AND CS.BeginRowDate =(SELECT MAX(BeginRowDate) FROM DataIOClaimStatus WHERE ClaimId=CL.ClaimID AND mapJobId =   CL.mapJobID and RowCreateDate <=@dtePayrollEndDate)                                         
INNER JOIN DataIOTCSDemo TCSInd                                                                
   ON  REPLACE(ME.SSN,'-','') = TCSInd.EmployeeTaxPayerID                                                                                                                         
   AND ME.mapJobID = TCSInd.mapJobID                                            
INNER JOIN carOCIBASClaimStatusMapping M                                        
  ON M.BASEventCode = CS.ClaimStatusEventCode                               
  AND M.BASTypeCode = CS.ClaimStatusTypeCode                                        
  AND M.BASReasonCode = CS.ClaimStatusReasonCode                                     
                
LEFT JOIN DataIOFMLEventSTDClaim STDClaim ON  CL.mapJobId = STDClaim.mapJobId AND CL.ClaimId=STDClaim.ClaimId                                          
WHERE CS.ClaimStatusEventCode != 'Nt'                                            
AND CS.ClaimStatusTypeCode != 'Rlrev'                                            
AND EXISTS(SELECT * FROM DataIOClaimStatus WHERE ClaimStatusTypeCode = 'Payinp' AND mapJobID = @intJobID AND ClaimID = CL.ClaimID AND RowCreateDate <=@dtePayrollEndDate)                                 
                                        
AND CL.mapJobID = @intJobID                                    
                                    
--UNION-----------------------------------                              
--Add in ZH records where claim is closed                              
------------------------------------------                              
UNION                                    
                                    
SELECT DISTINCT                                             
 getDate(),                                             
 @intJobID,                                             
 @intJobRunLogID,                                             
 '0',                                             
 @intSystemID,                                             
 @intClientID,                                             
 'D',                                             
 [ME].[MemberID],                                             
 [CL].[ClaimID],                                             
 'ZH',                                            
 'D',                                             
 '000000000',                                             
 TCSInd.EmployeeID,                                             
 [ME].[NameLast],                                             
 [ME].[NameFirst],                                             
 'ZH',                                             
                                   
 CASE                               
 WHEN (CI.PrimaryDiagnosisCode  between '630' and '676'                                                
   OR CI.PrimaryDiagnosisCode  between '760' and '779'                                           
         OR CI.PrimaryDiagnosisCode IN ('V22','V23','V24','V25','V26','V27')                                                    
   )                                                     
   THEN '04'                                                    
   ELSE '01'                                                    
 END,                                     
 CASE         
 WHEN CPO_PYE.EndDate < CI.DisabilityCertifyEndDate                                         
   THEN REPLACE(CONVERT(char(10),DATEADD(DAY,1,CPO_PYE.EndDate),101),'/','')                                                         
   ELSE REPLACE(CONVERT(char(10),DATEADD(DAY,1,CI.DisabilityCertifyEndDate),101),'/','')                                                    
 END,                       
 '12319999'                                    
                                           
FROM DataIOClaim CL                                            
INNER JOIN dataioclaimantinfo CI                                            
ON CL.ClaimID = CI.ClaimID                                                
AND CL.mapJobID = CI.mapJobID                                            
LEFT JOIN DataIOComponentPayee CPO_PYE                                        
ON CL.ClaimID = CPO_PYE.ClaimID                                              
AND CL.mapJobID = CPO_PYE.mapJobID                                     
AND CPO_PYE.BeginDate < CI.DisabilityCertifyEndDate                                            
AND CPO_PYE.AdviceToPayServiceBenefitPercent != 0                                            
AND CPO_PYE.ComponentCode = 'Bb'                                  
AND CPO_PYE.EndDate =(SELECT MAX(EndDate) FROM DataIOComponentPayee WHERE ClaimId=CL.ClaimID AND mapJobId =   CL.mapJobID)                                            
INNER JOIN DataIOMember ME                                            
ON CL.MemberID = ME.MemberID                                             
AND CL.mapJobID = ME.mapJobID                                            
INNER JOIN DataIOClaimStatus CS                                            
ON CL.ClaimID = CS.ClaimID                                                
AND CL.mapJobID = CS.mapJobID                                  
AND CS.BeginRowDate =(SELECT MAX(BeginRowDate) FROM DataIOClaimStatus WHERE ClaimId=CL.ClaimID AND mapJobId =   CL.mapJobID  AND RowCreateDate <=  @dtePayrollEndDate  )                                         
INNER JOIN DataIOTCSDemo TCSInd                                                                
   ON  REPLACE(ME.SSN,'-','') = TCSInd.EmployeeTaxPayerID                                                                                                                            
   AND ME.mapJobID = TCSInd.mapJobID                                            
  INNER JOIN carOCIBASClaimStatusMapping M                                        
  ON M.BASEventCode = CS.ClaimStatusEventCode                                        
  AND M.BASTypeCode = CS.ClaimStatusTypeCode                                        
  AND M.BASReasonCode = CS.ClaimStatusReasonCode                                          
                                 
WHERE CS.ClaimStatusEventCode != 'Nt'                                            
AND CS.ClaimStatusTypeCode != 'Rlrev'                                            
AND EXISTS(SELECT * FROM DataIOClaimStatus WHERE ClaimStatusTypeCode = 'Payinp' AND mapJobID = @intJobID AND ClaimID = CL.ClaimID)                                            
                                   
AND M.OCICurrentStatus = 'Closed'                                      
AND CS.ClaimStatusEffectiveDate > CI.DisabilityCertifyEndDate     AND CS.ClaimStatusEffectiveDate<=   @dtePayrollEndDate                          
AND CL.mapJobID = @intJobID                                  
)                               
                              
Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))                                
                                
Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg                                 
                              
                    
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
                                                                                          
                                                          
End CATCH 