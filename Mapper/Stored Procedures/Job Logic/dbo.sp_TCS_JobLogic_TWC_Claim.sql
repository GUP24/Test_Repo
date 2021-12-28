CREATE PROCEDURE stage.sp_TCS_JobLogic_TWC_Claim                                                                                  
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
Purpose : This Proc will run logic for TWC Claim File  (Job Id: 2701)                                                                              
                                                                                       
                                                                                      
                                                                                            
Returns :   None                                                                                          
                                                                                          
Authors : G Finn   05/11/2011                         
                                                               
History:  Y Roze	27 Feb 2013                                                     
added COMP10-COMP14 in the #Claims tbl - fields[66-81]
added PAY11-PAY14 in the #Payments tbl - fields[51-66]                                    
*******************************************************************/                                                                                          
                                                                                          
DECLARE @intError    INT                                                                                          
DECLARE @varMessage    VARCHAR(255)                                                                                          
DECLARE @varSPName    VARCHAR(50)                                                  
DECLARE @varStoredProc VARCHAR(200)                         
DECLARE @varLogMsg    VARCHAR(500)                                                                   
DECLARE @vcRegValue    VARCHAR(255)                                              
                                                                          
                                                               
DECLARE @dteRunDate DATETIME                                                                  
DECLARE @iClaimRowCount    INT                    
                        
/*                                                                                          
DECLARE @intClientID  int                                                                                          
DECLARE @intJobID   int                                                                                          
DECLARE @intJobRunLogID  int                                                                                          
DECLARE @intTestMode  int                                                                                          
DECLARE @intAuditMode  int                                                                                          
DECLARE @intTrackChanges int                                                                 
DECLARE @intSystemID  int                                            
                                                                                          
SET  @intClientID  = 22026                                                                            
SET  @intJobID    = 2701                                          
SET  @intJobRunLogID  = 999                                                                                      
SET  @intTestMode   = 1                                                                                   
SET  @intAuditMode  = 0                                                                                          
SET  @intTrackChanges = 1                                                                                     
SEt  @intSystemID  = 3                                                                
                                                                                          
exec sp_TCS_JobLogic_TWC_Claim                                                             
@intClientID    ,                                                                                             
       @intJobID      ,                                                                                          
       @intSystemID  ,                                                                                          
       @intJobRunLogID  ,                                                                                          
       @intTestMode    ,                                                                                            
       @intAuditMode    ,                                                                                            
       @intTrackChanges                                                                 
*/                                                                                          
                                                                                          
                                                                 
SET @varStoredProc = 'sp_TCS_JobLogic_TWC_Claim'                                                                                           
                                                                                          
                                                                               
                                                            
BEGIN TRY                                                               
                                                                                
 /******************************************************************                              
  Set Run Date                                                     
*******************************************************************/                                                                  
SET @varLogMsg = 'Set Run Date'                                  
                                                                                                      
EXEC sp_mapGetDBRegValue      @intClientID,                                                                                                             
                             @intJobID,                                                                                                             
       'JobRunDate',                                                                                                            
                              @vcRegValue OUTPUT                                      
                                                                                             
IF (@vcRegValue IS NULL OR ISDATE(@vcRegValue) = 0)                                                                                                            
BEGIN                              
      SET @dteRunDate = GetDate()                                                                                 
END                                                                                                   
ELSE                                                                                                            
BEGIN                                                                                                            
      SET @dteRunDate = CONVERT(datetime, @vcRegValue)                                                                                                            
END                                    
                                                                                                      
                                                                                        
                                                                                
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg                                                                                  
                                                   
                                                                              
                                                                                     
                                                                                            
                                                                                 
/*****************************************************************************************************                                                                                            
First add the Header Record                                                                                  
******************************************************************************************************/                          
                
SET @varLogMsg = 'Add the Header Record '                   
                            
INSERT INTO DataIOGenericBAS                                                                                     
  (                                                          
   [mapJobID]                                                                                          
  ,[mapJobRunLogID]                                                                                          
  ,[mapDirectionFlag]                                                                                          
  ,[mapSystemID]                                                                                          
  ,[mapClientID]                                                                                          
  ,[mapRecordType]                                                                  
,[KeyField1]                                                                                          
  ,[KeyField2]                                                                               
  ,[KeyField3]                                                 
  ,[Field1]                                    
  ,[Field2]                                                                                          
  ,[Field3]                                                   
  ,[Field4]                                                                                  
                                                                                    
)           
SELECT DISTINCT             
   @intJobID                                                                                                 
  ,@intJobRunLogID                                                                                          
  ,0                
  ,@intSystemID                                                                                                 
  ,@intClientID                                                                                                 
  ,'H'                                                                      
  ,'H'                           
  ,'H'                           
  ,'H'                       
  ,'H'                                                                            
 ,REPLACE(CONVERT(VARCHAR(20),GETDATE(),101),'/','')                                    
, '04012004'                    
 ,REPLACE(CONVERT(VARCHAR(20),GETDATE(),101),'/','')                            
                
                
                                                                                
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg                    
                
                                                                                       
/*****************************************************************************************************************************                                                         
Create a Temp Table and store the Claim Info                
                                                                                         
*****************************************************************************************************************************/                                                                                            
                                                                              
SET @varLogMsg = 'Create Temp Table and store the Component details For each Claim';                                                                                          
                                                                       
                                                          
                                                                                       
SELECT DISTINCT                                                                                                                
 C.ClaimID,                         
 C.MemberID,                                              
 RTRIM(PAYEE.ComponentCode) AS 'ComponentCode' ,                            
 PAYEE.ComponentAmount ,                        
 REPLACE(CONVERT(VARCHAR(20),PAYEE.BeginDate,101),'/','') as 'BeginDate',                 
 REPLACE(CONVERT(VARCHAR(20),PAYEE.EndDate,101),'/','') as 'EndDate',                      
 ROW_NUMBER() OVER(PARTITION BY C.ClaimID ORDER BY PAYEE.BeginDate) as 'RowNumber'                
 INTO #Claims                                                                                                      
FROM                                                         
DataIOClaim C                                                                                                                                 
INNER JOIN DataIOComponentPayee PAYEE ON PAYEE.mapJobID =C.mapJobID AND C.ClaimID =PAYEE.ClaimID     
WHERE                                                                                                                                                  
 C.mapJobID = @intJobID                             
                                 
                                                                                
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg                    
      
                
                
  /*****************************************************************************************************************************                                                         
Create a Temp Table and store the Payment Info                
                                                                                         
*****************************************************************************************************************************/                                                                                            
                                                                     
SET @varLogMsg = 'Create Temp Table and store the Component details For each Payment';                                                                              
                                                                       
                                                          
                                                                                       
SELECT DISTINCT                                                                   
 CP.ClaimID,                 
 CP.ClaimPaymentID,                         
 CP.MemberID,                             
 RTRIM(CPD.ComponentCode) AS 'ComponentCode' ,                            
 CPD.ComponentAmount ,                        
 REPLACE(CONVERT(VARCHAR(20),CPD.BeginDate,101),'/','') as 'BeginDate',                 
 REPLACE(CONVERT(VARCHAR(20),CPD.EndDate,101),'/','') as 'EndDate',     
  CPD.EndDate as 'EndDateNoFormat',                  
 ROW_NUMBER() OVER(PARTITION BY CP.ClaimPaymentID ORDER BY CPD.BeginDate) as 'RowNumber'                
 INTO #Payments                                                                                                     
FROM                                                         
DataIOClaimPayment CP                                                                                                                                 
INNER JOIN DataIOClaimPaymentDetail CPD ON CPD.mapJobID =CP.mapJobID AND CPD.ClaimID =CP.ClaimID AND CPD.ClaimPaymentID =CP.ClaimPaymentID                             
              
WHERE                                                                                                                                                  
 CP.mapJobID = @intJobID                                                                   
                                 
                                                                                
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg                    
              
                
                                                                                        
/*****************************************************************************************************************************                                                         
      Add the Claim Records                
                                                                                         
*****************************************************************************************************************************/                                                                                            
SET @varLogMsg = 'Add the Claim Records';                                                                      
                                                                              
INSERT INTO DataIOGenericBAS                                                                                 
  (                                                     
 [mapJobID]                                                                                          
 ,[mapJobRunLogID]                                                                                          
 ,[mapDirectionFlag]                                                                                          
 ,[mapSystemID]                                                                                          
 ,[mapClientID]                                                                  
 ,[mapRecordType]                          
 ,[KeyField1]                                                                                          
 ,[KeyField2]                                                                                        
 ,[KeyField3]                                                 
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
 ,[Field34]                
 ,[Field35]                
 ,[Field36]                
 ,[Field37]                
 ,[Field38]                
 ,[Field39]                
 ,[Field40]                
 ,[Field41]                
 ,[Field42]                
 ,[Field43]                
 ,[Field44]              
 ,[Field45]                
 ,[Field46]                
 ,[Field47]                
 ,[Field48]                
 ,[Field49]                
 ,[Field50]                
 ,[Field51]                
 ,[Field52]                
 ,[Field53]                
 ,[Field54]                
 ,[Field55]                
 ,[Field56]                
 ,[Field57]                
 ,[Field58]                
 ,[Field59]                
 ,[Field60]                
 ,[Field61]                
 ,[Field62]                
 ,[Field63]      
 ,[Field64]     
 ,[Field65]
 ,[Field66]
 ,[Field67]
 ,[Field68]
 ,[Field69]
 ,[Field70]
 ,[Field71]
 ,[Field72]
 ,[Field73]
 ,[Field74]
 ,[Field75]
 ,[Field76]
 ,[Field77]
 ,[Field78]
 ,[Field79]
 ,[Field80]
 ,[Field81]                
                                                                                      
)                           
SELECT DISTINCT                                                                                   
@intJobID                                                                                                 
,@intJobRunLogID                                                                                          
,0                                                                                              
,@intSystemID                                                                                                 
,@intClientID                                                                                                 
,'CL'                                                                                
,CL.ClaimID                                                                                          
,CL.ClaimID                            
,CL.ClaimID                                                                                  
,CL.ClaimID                                                  
,RTRIM(ME.NameLast)                        
,RTRIM(ME.NameMiddle)                        
,RTRIM(ME.NameFirst)                        
,RTRIM(EEINF.EmployeeID )                       
,ME.SSN                        
,RTRIM(ME.Address1)                      
,RTRIM(ME.Address2)                      ,RTRIM(ME.City)                        
,RTRIM(ME.[State])                        
,RTRIM(ME.Zip)                        
,REPLACE(CONVERT(VARCHAR(20),CL.ClaimReceiveDate ,101),'/','')                                   
,REPLACE(CONVERT(VARCHAR(20),ME.BirthDate    ,101),'/','')                          
,REPLACE(CONVERT(VARCHAR(20),ICI.EmployeeHireDate    ,101),'/','')                          
,ME.GenderCode         
,REPLACE(CONVERT(VARCHAR(20),CI.LastWorkDate    ,101),'/','')         
,REPLACE(CONVERT(VARCHAR(20),ISNULL(ISNULL(STD.UserEliminationPeriodEndDate,STD.PlanEliminationPeriodEndDate),
(SELECT MAX(EndDateNoFormat) FROM #Payments WHERE ClaimID=CL.ClaimID AND ComponentCode='EP'))    ,101),'/','')                   
,REPLACE(CONVERT(VARCHAR(20),CI.DisabilityBeginDate,101),'/','')                        
,CI.PrimaryDiagnosisCode                    
,IA.DivisionID                      
,M.OCICurrentStatus                    
,M.OCIStatusReason                    
,REPLACE(CONVERT(VARCHAR(20),CS.RowCreateDate,101),'/','')                            
,ADR.SecondaryJurisdictionCode    --Work State                    
,REPLACE(CONVERT(VARCHAR(20),CI.DisabilityCertifyEndDate   ,101),'/','')                       
,COMP1.ComponentCode                   
,COMP1.ComponentAmount                  
,COMP1.BeginDate                
,COMP1.EndDate                   
,COMP2.ComponentCode                  
,COMP2.ComponentAmount                  
,COMP2.BeginDate                   
,COMP2.EndDate                  
,COMP3.ComponentCode                  
,COMP3.ComponentAmount                  
,COMP3.BeginDate                   
,COMP3.EndDate                  
,COMP4.ComponentCode                  
,COMP4.ComponentAmount                  
,COMP4.BeginDate                   
,COMP4.EndDate                  
,COMP5.ComponentCode                  
,COMP5.ComponentAmount                  
,COMP5.BeginDate                   
,COMP5.EndDate                  
,COMP6.ComponentCode                  
,COMP6.ComponentAmount                  
,COMP6.BeginDate                   
,COMP6.EndDate                  
,COMP7.ComponentCode                  
,COMP7.ComponentAmount                  
,COMP7.BeginDate                   
,COMP7.EndDate                  
,COMP8.ComponentCode                  
,COMP8.ComponentAmount                  
,COMP8.BeginDate                   
,COMP8.EndDate                 
,COMP9.ComponentCode                  
,COMP9.ComponentAmount                  
,COMP9.BeginDate                   
,COMP9.EndDate                 
,COMP10.ComponentCode                  
,COMP10.ComponentAmount                  
,COMP10.BeginDate                   
,COMP10.EndDate      
,COMP11.ComponentCode                  
,COMP11.ComponentAmount                  
,COMP11.BeginDate                   
,COMP11.EndDate  
,COMP12.ComponentCode                  
,COMP12.ComponentAmount                  
,COMP12.BeginDate                   
,COMP12.EndDate  
,COMP13.ComponentCode                  
,COMP13.ComponentAmount                  
,COMP13.BeginDate                   
,COMP13.EndDate  
,COMP14.ComponentCode                  
,COMP14.ComponentAmount                  
,COMP14.BeginDate                   
,COMP14.EndDate              
                
FROM                                                           
DataIOClaim CL                                                     
LEFT JOIN DataIOMember ME ON ME.MemberID=CL.MemberID AND ME.mapJobID=@intJobID                     
LEFT JOIN DataIOIndividualAgreement IA ON CL.ClaimID = IA.ClaimID AND IA.mapJobID   =@intJobID            
LEFT JOIN DataIOClaimantInfo CI ON CL.ClaimID=CI.ClaimID AND CI.mapJobID=@intJobID         
LEFT JOIN DataIOInsuredClaimInfo ICI ON CL.ClaimID=ICI.ClaimID AND ICI.mapJobID=@intJobID                          
LEFT JOIN DataIOSTDClaimCoverage STD ON CL.ClaimID=STD.ClaimID AND STD.mapJobID=@intJobID     
LEFT JOIN DataIOClaimStatus CS ON CL.ClaimID=CS.ClaimID AND CS.mapJobID=@intJobID AND CS.BeginRowDate =(SELECT MAX(BeginRowDate) FROM DataIOClaimStatus WHERE ClaimId=CS.ClaimID AND mapJobId =   CS.mapJobID)                         
LEFT JOIN carOCIBASClaimStatusMapping M                                                                                        
 ON M.BASEventCode = CS.ClaimStatusEventCode                                                                                        
 AND M.BASTypeCode = CS.ClaimStatusTypeCode                                                                                        
 AND M.BASReasonCode = CS.ClaimStatusReasonCode          
LEFT JOIN FMLEmployeeTaxPayer TX ON TX.mapJobID= @intJobID AND TX.TaxPayerID = REPLACE(ME.SSN,'-','')    AND TX.TaxPayerIDType='SSN'           
AND TX.UpdateDate = (SELECT MAX(UpdateDate) FROM FMLEmployeeTaxPayer WHERE mapJobID= @intJobID AND TaxPayerID =  TX.TaxPayerID  AND TaxPayerIDType='SSN' )          
LEFT JOIN FMLEmployeeAddress ADR ON ADR.mapJobID= @intJobID AND ADR.PartyID = TX.PartyID   AND ADR.AddressType='Work Address'           
AND BeginDate = (SELECT MAX(BeginDate) FROM  FMLEmployeeAddress WHERE  mapJobID= @intJobID AND PartyID = ADR.PartyID   AND AddressType='Work Address')              
LEFT JOIN FMLEmployeeEmploymentInfo EEINF ON EEINF.mapJobID= @intJobID AND EEINF.PartyID = TX.PartyID           
AND EEINF.UpdateDate = (SELECT MAX(UpdateDate) FROM FMLEmployeeEmploymentInfo WHERE mapJobID= @intJobID AND PartyID = EEINF.PartyID )          
LEFT JOIN #Claims COMP1 ON CL.ClaimID = COMP1.ClaimID AND COMP1.RowNumber=1                  
LEFT JOIN #Claims COMP2 ON CL.ClaimID = COMP2.ClaimID AND COMP2.RowNumber=2                    
LEFT JOIN #Claims COMP3 ON CL.ClaimID = COMP3.ClaimID AND COMP3.RowNumber=3                    
LEFT JOIN #Claims COMP4 ON CL.ClaimID = COMP4.ClaimID AND COMP4.RowNumber=4                    
LEFT JOIN #Claims COMP5 ON CL.ClaimID = COMP5.ClaimID AND COMP5.RowNumber=5                    
LEFT JOIN #Claims COMP6 ON CL.ClaimID = COMP6.ClaimID AND COMP6.RowNumber=6                    
LEFT JOIN #Claims COMP7 ON CL.ClaimID = COMP7.ClaimID AND COMP7.RowNumber=7                    
LEFT JOIN #Claims COMP8 ON CL.ClaimID = COMP8.ClaimID AND COMP8.RowNumber=8                    
LEFT JOIN #Claims COMP9 ON CL.ClaimID = COMP9.ClaimID AND COMP9.RowNumber=9                    
LEFT JOIN #Claims COMP10 ON CL.ClaimID = COMP10.ClaimID AND COMP10.RowNumber=10
LEFT JOIN #Claims COMP11 ON CL.ClaimID = COMP11.ClaimID AND COMP11.RowNumber=11
LEFT JOIN #Claims COMP12 ON CL.ClaimID = COMP12.ClaimID AND COMP12.RowNumber=12
LEFT JOIN #Claims COMP13 ON CL.ClaimID = COMP13.ClaimID AND COMP13.RowNumber=13
LEFT JOIN #Claims COMP14 ON CL.ClaimID = COMP14.ClaimID AND COMP14.RowNumber=14                         
WHERE CL.mapJobID =   @intJobID                  
          
                                                         
SET @iClaimRowCount=@@ROWCOUNT                
                                          
                                                                           
EXEC sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg                                                                                       
                                                                      
                                                                                
SET @varLogMsg = 'Add the Payment History Records';                   
                  
INSERT INTO DataIOGenericBAS                                                                                 
  (                                                          
 [mapJobID]                                                                                          
 ,[mapJobRunLogID]                                                                                          
 ,[mapDirectionFlag]                                                                                          
 ,[mapSystemID]                                                                                          
 ,[mapClientID]                                                                                          
 ,[mapRecordType]                                                                     
 ,[KeyField1]                                                                                          
 ,[KeyField2]                                                                                        
 ,[KeyField3]                                                 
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
 ,[Field34]                
 ,[Field35]                
 ,[Field36]                
 ,[Field37]                
 ,[Field38]                
 ,[Field39]                
 ,[Field40]                
 ,[Field41]                
 ,[Field42]                
 ,[Field43]                
 ,[Field44]                
 ,[Field45]                
 ,[Field46]                
 ,[Field47]                
 ,[Field48]                
 ,[Field49]                
 ,[Field50]                
 ,[Field51]
 ,[Field52]
 ,[Field53]
 ,[Field54]
 ,[Field55]
 ,[Field56]
 ,[Field57]
 ,[Field58]
 ,[Field59]
 ,[Field60]
 ,[Field61]
 ,[Field62]
 ,[Field63]
 ,[Field64]
 ,[Field65]
 ,[Field66]                
                                                 )                                                             
SELECT DISTINCT                                                                                   
@intJobID                                                                                                 
,@intJobRunLogID                                                                             
,0                                                                                              
,@intSystemID                                                                                                 
,@intClientID                                                                                                 
,'PY'                                                                                
,CP.ClaimID                                                                                          
,CP.ClaimPaymentID                            
,CP.ClaimPaymentID                                                                            
,CP.ClaimID                                                  
,M.OCICurrentStatus                         
,RTRIM(EEINF.EmployeeID)                        
,REPLACE(CONVERT(VARCHAR(20),CS.RowCreateDate ,101),'/','')                   
,ME.SSN                        
,REPLACE(CONVERT(VARCHAR(20),CPS.BatchCycleDate  ,101),'/','')                 
,REPLACE(CONVERT(VARCHAR(20),CP.PaymentPeriodBeginDate    ,101),'/','')                    
,REPLACE(CONVERT(VARCHAR(20),CP.PaymentPeriodEndDate  ,101),'/','')                      
,(SELECT SUM(ComponentAmount) FROM DataIOClaimPaymentDetail WHERE ClaimPaymentID=CP.ClaimPaymentID AND ComponentCode IN ('BB','PBB','RBB','MIN') AND mapJobID=@intJobID)                        
,CP.ClaimPaymentAmount                     
,PAY1.ComponentCode                   
,PAY1.ComponentAmount                  
,PAY1.BeginDate                
,PAY1.EndDate                   
,PAY2.ComponentCode                  
,PAY2.ComponentAmount                  
,PAY2.BeginDate                   
,PAY2.EndDate                  
,PAY3.ComponentCode                  
,PAY3.ComponentAmount                  
,PAY3.BeginDate                   
,PAY3.EndDate                  
,PAY4.ComponentCode                  
,PAY4.ComponentAmount                  
,PAY4.BeginDate                   
,PAY4.EndDate                  
,PAY5.ComponentCode                  
,PAY5.ComponentAmount                  
,PAY5.BeginDate                   
,PAY5.EndDate                  
,PAY6.ComponentCode                  
,PAY6.ComponentAmount                  
,PAY6.BeginDate                   
,PAY6.EndDate                  
,PAY7.ComponentCode                  
,PAY7.ComponentAmount                  
,PAY7.BeginDate                   
,PAY7.EndDate                  
,PAY8.ComponentCode                  
,PAY8.ComponentAmount                  
,PAY8.BeginDate                   
,PAY8.EndDate                 
,PAY9.ComponentCode                  
,PAY9.ComponentAmount                  
,PAY9.BeginDate                   
,PAY9.EndDate                 
,PAY10.ComponentCode                  
,PAY10.ComponentAmount         
,PAY10.BeginDate                   
,PAY10.EndDate                    
,PAY11.ComponentCode                  
,PAY11.ComponentAmount                  
,PAY11.BeginDate                   
,PAY11.EndDate  
,PAY12.ComponentCode                  
,PAY12.ComponentAmount                  
,PAY12.BeginDate                   
,PAY12.EndDate  
,PAY13.ComponentCode                  
,PAY13.ComponentAmount                  
,PAY13.BeginDate                   
,PAY13.EndDate  
,PAY14.ComponentCode                  
,PAY14.ComponentAmount                  
,PAY14.BeginDate                   
,PAY14.EndDate  
                
FROM                      
DataIOClaimPayment CP                                        
LEFT JOIN DataIOMember ME ON ME.MemberID=CP.MemberID AND ME.mapJobID=@intJobID                                        
LEFT JOIN DataIOClaimPaymentStatus CPS ON CP.ClaimPaymentID = CPS.ClaimPaymentID and CPS.mapJobID = @intJobID  AND CPS.BeginRowDate =(SELECT MAX(BeginRowDate) FROM DataIOClaimPaymentStatus WHERE ClaimPaymentId=CPS.ClaimPaymentId AND mapJobId =   CPS.mapJobID)                                               
LEFT JOIN DataIOClaimStatus CS ON CP.ClaimID=CS.ClaimID AND CS.mapJobID=@intJobID AND CS.BeginRowDate =(SELECT MAX(BeginRowDate) FROM DataIOClaimStatus WHERE ClaimId=CS.ClaimID AND mapJobId =   CS.mapJobID)                         
LEFT JOIN carOCIBASClaimStatusMapping M                                                                                        
 ON M.BASEventCode = CS.ClaimStatusEventCode                                                                                       AND M.BASTypeCode = CS.ClaimStatusTypeCode                                                                                 
  
       
 AND M.BASReasonCode = CS.ClaimStatusReasonCode           
LEFT JOIN FMLEmployeeTaxPayer TX ON TX.mapJobID= @intJobID AND TX.TaxPayerID = REPLACE(ME.SSN,'-','')    AND TX.TaxPayerIDType='SSN'           
AND TX.UpdateDate = (SELECT MAX(UpdateDate) FROM FMLEmployeeTaxPayer WHERE mapJobID= @intJobID AND TaxPayerID =  TX.TaxPayerID  AND TaxPayerIDType='SSN' )          
LEFT JOIN FMLEmployeeEmploymentInfo EEINF ON EEINF.mapJobID= @intJobID AND EEINF.PartyID = TX.PartyID           
AND EEINF.UpdateDate = (SELECT MAX(UpdateDate) FROM FMLEmployeeEmploymentInfo WHERE mapJobID= @intJobID AND PartyID = EEINF.PartyID )                                                    
LEFT JOIN #Payments PAY1 ON CP.ClaimPaymentID = PAY1.ClaimPaymentID AND PAY1.RowNumber=1                                          
LEFT JOIN #Payments PAY2 ON CP.ClaimPaymentID = PAY2.ClaimPaymentID AND PAY2.RowNumber=2                    
LEFT JOIN #Payments PAY3 ON CP.ClaimPaymentID = PAY3.ClaimPaymentID AND PAY3.RowNumber=3                    
LEFT JOIN #Payments PAY4 ON CP.ClaimPaymentID = PAY4.ClaimPaymentID AND PAY4.RowNumber=4                    
LEFT JOIN #Payments PAY5 ON CP.ClaimPaymentID = PAY5.ClaimPaymentID AND PAY5.RowNumber=5                    
LEFT JOIN #Payments PAY6 ON CP.ClaimPaymentID = PAY6.ClaimPaymentID AND PAY6.RowNumber=6                    
LEFT JOIN #Payments PAY7 ON CP.ClaimPaymentID = PAY7.ClaimPaymentID AND PAY7.RowNumber=7                    
LEFT JOIN #Payments PAY8 ON CP.ClaimPaymentID = PAY8.ClaimPaymentID AND PAY8.RowNumber=8                    
LEFT JOIN #Payments PAY9 ON CP.ClaimPaymentID = PAY9.ClaimPaymentID AND PAY9.RowNumber=9                    
LEFT JOIN #Payments PAY10 ON CP.ClaimPaymentID = PAY10.ClaimPaymentID AND PAY10.RowNumber=10
LEFT JOIN #Payments PAY11 ON CP.ClaimPaymentID = PAY11.ClaimPaymentID AND PAY11.RowNumber=11                      
LEFT JOIN #Payments PAY12 ON CP.ClaimPaymentID = PAY12.ClaimPaymentID AND PAY12.RowNumber=12                      
LEFT JOIN #Payments PAY13 ON CP.ClaimPaymentID = PAY13.ClaimPaymentID AND PAY13.RowNumber=13                      
LEFT JOIN #Payments PAY14 ON CP.ClaimPaymentID = PAY14.ClaimPaymentID AND PAY14.RowNumber=14                    
WHERE CP.mapJobID = @intJobID                   
                 
          
                
                
                
                
EXEC sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg                      
                
                
DROP TABLE #Claims              
 DROP TABLE #Payments                              
                                                                                       
/*****************************************************************************************************                                                                                            
Add the Trailer Record For The Claims File                                                                               
******************************************************************************************************/                          
                
                
SET @varLogMsg = 'Add the Trailer Record For The Claims File';                 
                            
INSERT INTO DataIOGenericBAS                  
  (                                                          
   [mapJobID]                                                                                          
  ,[mapJobRunLogID]                                                                                          
  ,[mapDirectionFlag]                                                                                          
  ,[mapSystemID]                                                                                          
  ,[mapClientID]                                                                            
  ,[mapRecordType]                                                                  
  ,[KeyField1]                                                                                          
  ,[KeyField2]                                                                                        
  ,[KeyField3]                                           
  ,[Field1]                                                                                          
  ,[Field2]                                                                                     
                                                                             
                                                                                    
)                               
SELECT DISTINCT                                                                                   
   @intJobID                                                                                                 
  ,@intJobRunLogID                                                                                          
  ,0                                                                                              
  ,@intSystemID                                                                                                 
  ,@intClientID                                                                                                 
  ,'TCL'                                                                                              
  ,'TCL'                           
  ,'T'                           
  ,'T'                          
  ,'T'                           
  ,ISNULL(@iClaimRowCount,0)                  
                                                  
                 
 EXEC sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg                                       
                                        
                
                
/*****************************************************************************************************                                                                                            
Add the Trailer Record For The Payments File                                                                               
******************************************************************************************************/                          
                
                
SET @varLogMsg = 'Add the Trailer Record For The Payments File';                 
                         
                            
INSERT INTO DataIOGenericBAS                                                                                 
  (                                                          
   [mapJobID]                                                                                          
  ,[mapJobRunLogID]                                                                                          
  ,[mapDirectionFlag]                                                                                          
  ,[mapSystemID]                   
  ,[mapClientID]                                                                                          
  ,[mapRecordType]                                                                  
  ,[KeyField1]                                                                                          
  ,[KeyField2]                                           
  ,[KeyField3]                                           
  ,[Field1]                                                                                          
  ,[Field2]                                                                                          
  ,[Field3]                    
  ,[Field4]                    
  ,[Field5]                    
  ,[Field6]                                                                              
                                                                                    
)                               
SELECT DISTINCT                                                                                   
   @intJobID                                                                                                 
  ,@intJobRunLogID           
  ,0                                                                                              
  ,@intSystemID                                                                                                 
  ,@intClientID                                                                                                 
  ,'TPY'                                                                                           
  ,'TPY'                           
  ,'T'                  
  ,'T'                          
 ,ISNULL((SELECT COUNT(*) FROM DataIOGenericBAS WHERE mapJobID = @intJobID AND mapRecordType='PY'),0) + 2          
  ,(SELECT SUM(ISNULL(CAST(Field10 AS DECIMAL(12,2)),0)) FROM DataIOGenericBAS WHERE mapJobID = @intJobID AND mapRecordType='PY')                
  ,'04012004'                
  ,REPLACE(CONVERT(VARCHAR(20),GETDATE(),101),'/','')                 
  ,NULL                
  ,'T'                  
                                                  
                                                                           
 EXEC sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg                                       
                                        
                                        
                                        
                                                    
                                                                                          
END TRY                                                                                    
                                                          
BEGIN CATCH                                                        
      
       --Get the SP name                                                                                          
   SELECT @varSPName = object_name(@@procid)                                                                                          
                                                                                    
   -- Store the Error Message in the var                                                                                        
   SELECT @varMessage = 'Error Number is:' + + Cast(ERROR_NUMBER()  as varchar) + ';Error Message is: ' + ERROR_MESSAGE() + ';Error At Line:' + Cast(ERROR_LINE()  as varchar)                                                                                
  
    
      
        
          
                                                                               --This will Raise the Error with the SP Name :: Error Message Set Above                                                                                          
   SET @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')                                                                                          
                                                                                  
   /*************************************************************************                                                 
    Log Error and Conclude Job Logging to mapDataProcessorMonitor                                        
   *************************************************************************/                                                                                         
   EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, 'Error', @varMessage, 0 ,0                               
                                                                                             
                                              
   RAISERROR(@varMessage, 16, 1)                                                                                          
                                                                                          
   END CATCH;                                                                                          
                                                                                  
                   
                                                       
 RETURN 


go
dba.stagetodbo
go
