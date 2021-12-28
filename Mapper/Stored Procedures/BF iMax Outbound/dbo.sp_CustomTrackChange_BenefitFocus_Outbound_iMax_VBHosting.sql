CREATE PROCEDURE stage.sp_CustomTrackChange_BenefitFocus_Outbound_iMax_VBHosting                            
(                            
 @intClientID  as int,                            
 @intJobID   as int,                            
 @intJobRunLogID  as int,                            
 @intTestMode  as int,                            
 @intAuditMode  as int,                            
 @intTrackChanges as int                            
)                            
                            
AS                            
                            
/******************************************************************                            
Purpose : Performs custom track change logic for the iMax VB Hosting XML feed                            
                            
Returns :                             
                            
Authors : P Killalea       07/20/2015                            
                               
Notes:                            
                          
--EXEC DBA.STAGETODBO                          
                            
*******************************************************************/                            
                            
DECLARE @varLogMsg   varchar(500)                            
DECLARE @vcRegValue   varchar(255)                            
DECLARE @varSPName   varchar(200)                            
DECLARE @varMessage   varchar(200)                            
                            
DECLARE @variMaxFileVersion varchar(10)                            
DECLARE @variMaxReceiverID varchar(20)                            
DECLARE @variMaxSenderID varchar(20)                            
DECLARE @variMaxUsageInd varchar(20)                            
                            
DECLARE @intDirectionFlag int = 0                            
DECLARE @intSystemID  int = 0                            
DECLARE @intSenderID  int = 1                            
                            
/*                            
 DECLARE @intClientID  int                            
 DECLARE @intJobID   int                            
 DECLARE @intJobRunLogID int                            
 DECLARE @intTestMode  int                            
 DECLARE @intAuditMode  int                            
 DECLARE @intTrackChanges int                            
                            
 SET  @intClientID  = 30000                            
 SET  @intJobID   = 3128                            
 SET  @intJobRunLogID = -1                            
 SET  @intTestMode  = 0                            
 SET  @intAuditMode  = 0                            
 SET  @intTrackChanges = 1                            
*/                            
                            
BEGIN TRY                            
SET @varSPName = 'sp_CustomTrackChange_BenefitFocus_Outbound_iMax_VBHosting'                            
                            
/******************************************************************                              
   Get Registry Values                            
*******************************************************************/                              
SET @varLogMsg = 'Get Registry Values'                            
                            
EXEC sp_mapGetDBRegValue @intClientID,                               
       @intJobID,                               
       'iMax_FileVersion',                              
       @vcRegValue OUTPUT                             
                            
SET @variMaxFileVersion = @vcRegValue                            
                            
EXEC sp_mapGetDBRegValue @intClientID,                               
       @intJobID,                               
       'iMax_ReceiverID',                              
       @vcRegValue OUTPUT                             
                            
SET @variMaxReceiverID = @vcRegValue                            
                            
EXEC sp_mapGetDBRegValue @intClientID,         
       @intJobID,                               
       'iMax_SenderID',                              
       @vcRegValue OUTPUT                                                       
SET @variMaxSenderID = @vcRegValue                            
                            
EXEC sp_mapGetDBRegValue @intClientID,               
       @intJobID,                               
       'iMax_UsageInd',                              
       @vcRegValue OUTPUT                             
                            
SET @variMaxUsageInd = @vcRegValue                            
                            
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg                                              
                          
/******************************************************************                            
  Populate DataIOiMaxSponsor                            
*******************************************************************/                            
SET @varLogMsg = 'Populate DataIOiMaxSponsor'                            
                            
INSERT INTO DataIOiMaxSponsor (                            
  [mapJobID]                            
 ,[mapJobRunLogID]                            
 ,[mapDirectionFlag]                            
 ,[mapSystemID]                            
 ,[mapClientID]                            
 ,[mapRecordType]                            
 ,[mapActionCode]                       
 ,[mapErrorCode]                            
                           
 ,[SenderId]                            
 ,[SponsorId]                            
 ,[Name]                            
 ,[GroupIdentifier]                            
)                            
SELECT DISTINCT                            
  @intJobID      -- [mapJobID]                            
 ,@intJobRunLogID    -- [mapJobRunLogID]                            
 ,@intDirectionFlag    -- [mapDirectionFlag]                            
 ,@intSystemID     -- [mapSystemID]                            
 ,@intClientID     -- [mapClientID]                            
 ,CL.GroupID       -- [mapRecordType]                            
 ,NULL       -- [mapActionCode]                            
 ,NULL       -- [mapErrorCode]                            
                            
 ,@intSenderID                            
 ,NULL                            
 ,CL.ClientName                            
 ,CL.GroupID                            
FROM ETS_EOI EOI                                
 INNER JOIN CARiMaxEOIClientList CL                              
 ON EOI.PolicyNumber = CL.Policy                           
 AND EOI.mapJobID = CL.mapJobID                          
WHERE EOI.mapJobID = @intJobID                             
                            
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg                            
                            
/******************************************************************                            
  Populate DataIOiMaxContract                            
*******************************************************************/                            
SET @varLogMsg = 'Populate DataIOiMaxContract'                            
                            
INSERT INTO DataIOiMaxContract (                            
  [mapJobID]                            
 ,[mapJobRunLogID]                            
 ,[mapDirectionFlag]                            
 ,[mapSystemID]                            
 ,[mapClientID]                            
 ,[mapRecordType]                            
 ,[mapActionCode]                            
 ,[mapErrorCode]                            
                            
 ,[SponsorId]                            
 ,[ContractId]                            
 ,[SubscriberID]                            
)                            
SELECT DISTINCT                            
  @intJobID      -- [mapJobID]                            
 ,@intJobRunLogID    -- [mapJobRunLogID]                            
 ,@intDirectionFlag    -- [mapDirectionFlag]                            
 ,@intSystemID     -- [mapSystemID]                            
 ,@intClientID     -- [mapClientID]                            
 ,CL.GroupID       -- [mapRecordType]                            
 ,NULL       -- [mapActionCode]                            
 ,'12'       -- [mapErrorCode]                            
                            
 ,NULL                            
 ,REPLACE(TAX.TaxPayerId,'-','')                            
 ,REPLACE(TAX.TaxPayerId,'-','')                            
FROM ETS_Taxpayer TAX          
INNER JOIN ESOEmployeeCoverage ESO                                              
 ON REPLACE(TAX.TaxPayerId,'-','') = REPLACE(ESO.SSN,'-','')                                     
 AND TAX.mapJobID = ESO.mapJobID                            
INNER JOIN CARiMaxEOIClientList CL                              
 ON ESO.PolicyIdentifier = CL.Policy          
 AND ESO.mapJobID = CL.mapJobID                          
                           
WHERE TAX.mapJobID = @intJobID                          
                            
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg                            
                            
/******************************************************************               
  Populate DataIOiMaxMember                            
*******************************************************************/                            
SET @varLogMsg = 'Populate DataIOiMaxMember'                            
                            
INSERT INTO DataIOiMaxMember (                            
  [mapJobID]                            
 ,[mapJobRunLogID]                            
 ,[mapDirectionFlag]                  
 ,[mapSystemID]                            
 ,[mapClientID]                            
 ,[mapRecordType]                            
 ,[mapActionCode]                            
 ,[mapErrorCode]                            
                             
 ,MemberId                            
 ,ContractID                           
 ,FirstName                            
 ,MiddleName                            
 ,LastName                             
 ,SSN                            
 ,BirthDate                         
)                
SELECT DISTINCT                            
  @intJobID      -- [mapJobID]                            
 ,@intJobRunLogID    -- [mapJobRunLogID]                            
 ,@intDirectionFlag    -- [mapDirectionFlag]                            
 ,@intSystemID     -- [mapSystemID]                            
 ,@intClientID     -- [mapClientID]                            
 ,NULL       -- [mapRecordType]                            
 ,NULL       -- [mapActionCode]                            
 ,'12'       -- [mapErrorCode]                            
                            
 ,REPLACE(TAX.TaxPayerId,'-','')                            
 ,REPLACE(TAX.TaxPayerId,'-','')                            
 ,RTRIM(IND.FirstName)                            
 ,CASE WHEN IND.MiddleName  = '' THEN NULL ELSE RTRIM(IND.MiddleName) END                            
 ,RTRIM(IND.LastName)                             
 ,RTRIM(REPLACE(TAX.TaxPayerId,'-',''))                  
 ,CONVERT(VARCHAR(10),ESO.BirthDate,20)                
                
FROM ETS_Taxpayer TAX                                  
INNER JOIN ETS_Individual IND                                
 ON TAX.StakeHolderID = IND.StakeHolderID                                
 AND TAX.mapJobID = IND.mapJobID                             
INNER JOIN ETS_EOIPRODUCT PROD                                     
 ON TAX.StakeHolderID = PROD.StakeHolderID                                      
 AND TAX.mapJobID = PROD.mapJobID                   
LEFT JOIN ESOEmployeeCoverage ESO                                              
 ON REPLACE(TAX.TaxPayerId,'-','') = REPLACE(ESO.SSN,'-','')                                     
 AND TAX.mapJobID = ESO.mapJobID                                        
WHERE TAX.mapJobID = @intJobID                            
                            
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg                            
                            
/******************************************************************                            
  Populate DataIOiMaxBenefit                            
*******************************************************************/                            
SET @varLogMsg = 'Populate DataIOiMaxBenefit'                            
                          
INSERT INTO DataIOiMaxBenefit (                            
  [mapJobID]                            
 ,[mapJobRunLogID]                            
 ,[mapDirectionFlag]                            
 ,[mapSystemID]                            
 ,[mapClientID]                            
 ,[mapRecordType]               
 ,[mapActionCode]                            
 ,[mapErrorCode]                            
                          
 ,MemberId                        
 ,BenefitType                            
 ,ProductID                            
 ,CoverageLevel                          
 ,CoverageAmount                            
 ,CoverageEffectiveDate                            
 ,CoverageEndDate                            
)                            
SELECT DISTINCT                            
  @intJobID      -- [mapJobID]                            
 ,@intJobRunLogID    -- [mapJobRunLogID]                            
 ,@intDirectionFlag    -- [mapDirectionFlag]                            
 ,@intSystemID     -- [mapSystemID]                            
 ,@intClientID     -- [mapClientID]                            
 ,NULL       -- [mapRecordType]                            
 ,CASE                         
 WHEN [REL].[RelationshipType] = 'EE' THEN '1'                              
 WHEN [REL].[RelationshipType] = 'SP' THEN '2'                             
 WHEN [REL].[RelationshipType] = 'CH' THEN '3'                              
  END         -- [mapActionCode]                            
 ,NULL       -- [mapErrorCode]      
     
 ,REPLACE(TX.TaxPayerId,'-','')     
 ,CAR.BenefitType                             
 ,CAR.MercerProductID                                    
 ,CASE WHEN EOIPRODSTATUS.StatusCode = 'D'                                   
   THEN 'DECLINED'    
   WHEN CAR.BenefitType IN ('VOLLTD','VOLSTD') THEN 'APPROVED'                                   
   ELSE ''                                   
  END    
 ,CASE               
 WHEN EOIPRODSTATUS.StatusCode = 'D' THEN NULL      
 WHEN ISNULL(EOIPROD.TotalVolumeAmount,0) < 1 THEN NULL    
 ELSE EOIPROD.TotalVolumeAmount+'00'                            
 END    
,CONVERT(VARCHAR(10),ESO.EffectiveCoverageDate,20)    
,CASE WHEN EOIPRODSTATUS.StatusCode = 'D'                                
   THEN ''                     
    WHEN EOIPRODSTATUS.CreateDate < ESO.EffectiveCoverageDate                                 
   THEN ''                                                   
   ELSE CONVERT(VARCHAR(10),EOIPRODSTATUS.CreateDate,20)                                    
  END    
    
FROM ETS_EOI EOI          
INNER JOIN ETS_EOIPRODUCT EOIPROD           
 ON EOI.RequestID=EOIPROD.RequestID           
 AND EOI.mapJobID = EOIPROD.mapJobID          
INNER JOIN ETS_EOIPRODUCTSTATUS EOIPRODSTATUS           
 ON EOIPROD.RequestID=EOIPRODSTATUS.RequestID           
 AND EOIPROD.StakeHolderID=EOIPRODSTATUS.StakeHolderID           
 AND EOIPROD.ProductCode=EOIPRODSTATUS.ProductCode           
 AND EOIPROD.mapJobID = EOIPRODSTATUS.mapJobID          
INNER JOIN ETS_PRODUCTGROUP PRODGRP           
 ON EOIPRODSTATUS.ProductCode=PRODGRP.ProductCode           
 AND PRODGRP.mapJobID = EOIPRODSTATUS.mapJobID          
INNER JOIN ETS_IndividualRelationship REL           
 ON EOIPRODSTATUS.StakeholderID=REL.DependantStakeholderID           
 AND REL.mapJobID = EOIPRODSTATUS.mapJobID          
INNER JOIN ETS_Individual IND           
 ON REL.mapJobID = IND.mapJobID            
 AND REL.DependantStakeholderID=IND.StakeholderID           
 AND REL.RelationshipType='EE'          
INNER JOIN ETS_TaxPayer TX           
 ON REL.mapJobID = TX.mapJobID           
 AND REL.DependantStakeholderID=TX.StakeholderID           
 AND REL.RelationshipType='EE'    
INNER JOIN ESOEmployeeCoverage ESO                                              
 ON REPLACE(TX.TaxPayerId,'-','') = REPLACE(ESO.SSN,'-','')                                     
 AND TX.mapJobID = ESO.mapJobID       
INNER JOIN mapJobVBiMaxOutbound CAR                                     
 ON REL.RelationshipType = CAR.Relation                                     
 AND EOIPRODSTATUS.ProductCode = CAR.UnumProductCode                                     
 AND TX.mapJobID = CAR.mapJobID  
 AND CAR.Active = 1      
        
WHERE EOI.mapJobID = @intJobID      
 AND EOIPRODSTATUS.StatusCode IN ('A','D')    
    
--Get Dependants     
UNION    
        
SELECT DISTINCT    
    
  @intJobID      -- [mapJobID]                            
 ,@intJobRunLogID    -- [mapJobRunLogID]                            
 ,@intDirectionFlag    -- [mapDirectionFlag]                            
 ,@intSystemID     -- [mapSystemID]                            
 ,@intClientID     -- [mapClientID]                            
 ,NULL       -- [mapRecordType]     
     
 ,CASE                         
 WHEN [REL].[RelationshipType] = 'EE' THEN '1'                              
 WHEN [REL].[RelationshipType] = 'SP' THEN '2'                             
 WHEN [REL].[RelationshipType] = 'CH' THEN '3'                              
  END         -- [mapActionCode]                            
 ,NULL       -- [mapErrorCode]      
 ,REPLACE(TX.TaxPayerId,'-','')     
 ,CAR.BenefitType                             
 ,CAR.MercerProductID                                    
 ,CASE WHEN EOIPRODSTATUS.StatusCode = 'D'                                   
   THEN 'DECLINED'   
 WHEN CAR.BenefitType IN ('VOLLTD','VOLSTD') THEN 'APPROVED'                                           
   ELSE ''                                   
  END    
 ,CASE               
 WHEN EOIPRODSTATUS.StatusCode = 'D' THEN NULL    
 WHEN ISNULL(EOIPROD.TotalVolumeAmount,0) < 1 THEN NULL    
 ELSE EOIPROD.TotalVolumeAmount+'00'                            
 END     
,CONVERT(VARCHAR(10),ESO.EffectiveCoverageDate,20)    
,CASE WHEN EOIPRODSTATUS.StatusCode = 'D'                                
   THEN ''                     
    WHEN EOIPRODSTATUS.CreateDate < ESO.EffectiveCoverageDate                                 
   THEN ''                                                   
   ELSE CONVERT(VARCHAR(10),EOIPRODSTATUS.CreateDate,20)                                    
  END    
    
FROM ETS_EOI EOI          
INNER JOIN ETS_EOIPRODUCT EOIPROD           
 ON EOI.RequestID=EOIPROD.RequestID           
 AND EOI.mapJobID = EOIPROD.mapJobID          
INNER JOIN ETS_EOIPRODUCTSTATUS EOIPRODSTATUS           
 ON EOIPROD.RequestID=EOIPRODSTATUS.RequestID           
 AND EOIPROD.StakeHolderID=EOIPRODSTATUS.StakeHolderID           
 AND EOIPROD.ProductCode=EOIPRODSTATUS.ProductCode           
 AND EOIPROD.mapJobID = EOIPRODSTATUS.mapJobID          
INNER JOIN ETS_PRODUCTGROUP PRODGRP           
 ON EOIPRODSTATUS.ProductCode=PRODGRP.ProductCode           
 AND PRODGRP.mapJobID = EOIPRODSTATUS.mapJobID          
INNER JOIN ETS_IndividualRelationship REL           
 ON EOIPRODSTATUS.StakeholderID=REL.DependantStakeholderID           
 AND REL.mapJobID = EOIPRODSTATUS.mapJobID          
INNER JOIN ETS_Individual IND           
 ON REL.mapJobID = IND.mapJobID            
 AND REL.EmployeeStakeholderID=IND.StakeholderID           
 AND REL.RelationshipType<>'EE'          
INNER JOIN ETS_TaxPayer TX           
 ON REL.mapJobID = TX.mapJobID           
 AND REL.EmployeeStakeholderID=TX.StakeholderID           
 AND REL.RelationshipType<>'EE'       
INNER JOIN ESOEmployeeCoverage ESO                                              
 ON REPLACE(TX.TaxPayerId,'-','') = REPLACE(ESO.SSN,'-','')                     
 AND TX.mapJobID = ESO.mapJobID       
INNER JOIN mapJobVBiMaxOutbound CAR                                     
 ON REL.RelationshipType = CAR.Relation                                     
 AND EOIPRODSTATUS.ProductCode = CAR.UnumProductCode                                     
 AND TX.mapJobID = CAR.mapJobID  
 AND CAR.Active = 1      
    
WHERE EOI.mapJobID = @intJobID      
 AND EOIPRODSTATUS.StatusCode IN ('A','D')         
     
                          
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg                            
                          
/******************************************************************                            
  Only include people with a benefit                          
*******************************************************************/                            
SET @varLogMsg = 'Only include people with a benefit'           
                          
UPDATE ME                          
SET mapErrorCode = null                          
FROM DataIOiMaxMember ME                          
INNER JOIN DataIOiMaxBenefit BF                          
ON ME.MemberId = BF.MemberId                          
AND ME.mapJobID = BF.mapJobID                          
WHERE ME.mapJobID = @intJobID                           
                          
UPDATE CON                         
SET mapErrorCode = null                          
FROM DataIOiMaxContract CON                
INNER JOIN DataIOiMaxBenefit BF                          
ON CON.SubscriberID = BF.MemberId                          
AND CON.mapJobID = BF.mapJobID                        
WHERE CON.mapJobID = @intJobID                           
                          
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg                             
                            
/******************************************************************                            
  Populate DataIOiMaxFileMetaData                            
*******************************************************************/                            
SET @varLogMsg = 'Populate DataIOiMaxFileMetaData'                            
                            
INSERT INTO DataIOiMaxFileMetaData (                            
  [mapJobID]                            
 ,[mapJobRunLogID]                            
 ,[mapDirectionFlag]                            
 ,[mapSystemID]                            
 ,[mapClientID]                            
 ,[mapRecordType]                            
 ,[mapActionCode]                            
 ,[mapErrorCode]                            
                            
 ,FileVersion                            
 ,SponsorCount                            
 ,ContractCount                            
 ,SenderID                            
 ,SentDate                            
 ,SentTime                            
 ,ReceiverID                            
 ,SponsorCarrierID                            
 ,UsageInd                            
)                            
SELECT DISTINCT                            
@intJobID      -- [mapJobID]                            
 ,@intJobRunLogID    -- [mapJobRunLogID]                            
 ,@intDirectionFlag    -- [mapDirectionFlag]                            
 ,@intSystemID     -- [mapSystemID]                            
 ,@intClientID     -- [mapClientID]                            
 ,NULL       -- [mapRecordType]                         
 ,NULL       -- [mapActionCode]                            
 ,NULL       -- [mapErrorCode]                            
                             
 ,@variMaxFileVersion                            
 ,(SELECT COUNT (DISTINCT mapRecordType) FROM DataIOiMaxSponsor WHERE mapJobID = @intJobID AND mapErrorCode IS NULL)                            
 ,(SELECT COUNT(*) FROM DataIOiMaxContract WHERE mapJobID = @intJobID AND mapErrorCode IS NULL)                            
 ,@variMaxSenderID                            
 ,CONVERT(VARCHAR, GETDATE(), 112)                            
 ,CONVERT(VARCHAR, GETDATE(), 108)                            
 ,@variMaxReceiverID                            
 ,'UNUM'                            
 ,@variMaxUsageInd                            
                            
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg                            
                            
/******************************************************************                            
  Populate DataIOiMaxSender                            
*******************************************************************/                            
SET @varLogMsg = 'Populate DataIOiMaxSender'                            
                            
IF ((SELECT COUNT(*) FROM DataIOiMaxSponsor WHERE mapJobID = @intJobID AND mapErrorCode IS NULL) > 0)                            
BEGIN                            
 INSERT INTO DataIOiMaxSender (                            
   [mapJobID]                            
  ,[mapJobRunLogID]                            
  ,[mapDirectionFlag]                            
  ,[mapSystemID]                            
  ,[mapClientID]                            
  ,[mapRecordType]                            
  ,[mapActionCode]                           
  ,[mapErrorCode]                            
                            
  ,[SenderId]                            
  ,[InsurerName]                            
 )                            
 SELECT                            
   @intJobID      -- [mapJobID]                            
  ,@intJobRunLogID    -- [mapJobRunLogID]                            
  ,@intDirectionFlag    -- [mapDirectionFlag]                            
  ,@intSystemID     -- [mapSystemID]                            
  ,@intClientID     -- [mapClientID]                            
  ,NULL       -- [mapRecordType]                            
  ,NULL       -- [mapActionCode]                            
  ,NULL       -- [mapErrorCode]                            
                            
  ,@intSenderID                            
  ,'UNUM'                            
END                            
                            
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg                            
                            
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
END CATCH; 

go
dba.stagetodbo
go
