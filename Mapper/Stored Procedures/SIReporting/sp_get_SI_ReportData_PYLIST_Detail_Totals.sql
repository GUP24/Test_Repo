CREATE PROCEDURE [STAGE].[sp_get_SI_ReportData_PYLIST_Detail_Totals]  
(                              
 @intSiReportAuditLogID int                              
)                              
                              
AS                              
                              
/*************************************************************************                              
Purpose : Returns Data for an PYLIST Detail Totals Report                              
Inputs : mapSiReportAuditLogID                              
Returns :                               
Created : 03/15/2013                              
History :                               
                              
*************************************************************************/                              
DECLARE @varMessage varchar(255)                              
DECLARE @varSPName varchar(50)                              
                              
DECLARE @intSiReportConfigID  int                              
DECLARE @intBASReportID    int                              
DECLARE @dtBASRunDate    date                              
DECLARE @varPayGroupFilter   varchar(200)                              
DECLARE @varPegChoiceFilter   varchar(200)                              
DECLARE @varDivisionFilter   varchar(200)                              
DECLARE @varReportGroupFilter  varchar(200)                              
DECLARE @varReportLocationFilter varchar(200)                              
DECLARE @varNoteCodeFilter   varchar(100)                     
DECLARE @varTakeovers    varchar(20)                             
                              
DECLARE @bitAllPayGroups   bit                              
DECLARE @bitAllDivisions   bit                              
DECLARE @bitAllPegChoices   bit                              
DECLARE @bitAllReportGroups   bit                              
DECLARE @bitAllReportLocations  bit                              
                              
DECLARE @varNoFilterDisplay   varchar(3) = 'All'                              
                              
BEGIN TRY                              
                              
/*************************************************************************                              
 Get mapSiReportConfigID and Filters                              
*************************************************************************/                              
SELECT                               
  @intSiReportConfigID  = AL.mapSiReportConfigID                              
 ,@varPayGroupFilter   = RC.PayGroupFilter                               
 ,@varDivisionFilter   = RC.DivisionFilter                              
 ,@varPegChoiceFilter  = RC.PegChoiceFilter                              
 ,@varReportGroupFilter  = RC.ReportGroupFilter                              
 ,@varReportLocationFilter = RC.ReportLocationFilter                              
 ,@varNoteCodeFilter   = RC.NoteCodeFilter                              
 ,@intBASReportID   = RC.BASReportID                              
 ,@dtBASRunDate    = RC.BASRunDate                      
 ,@varTakeovers    = RC.Takeovers                              
FROM mapSiReportAuditLog AL                              
 INNER JOIN mapSiReportConfig RC                              
  ON AL.mapSiReportConfigID = RC.mapSiReportConfigID                              
WHERE AL.mapSiReportAuditLogID = @intSiReportAuditLogID                              
                     
                     
/*************************************************************************                      
 Handle Filters With Dashes                      
*************************************************************************/                      
EXEC sp_transform_SI_Report_Filters @varPayGroupFilter, @varPayGroupFilter output       
EXEC sp_transform_SI_Report_Filters @varDivisionFilter, @varDivisionFilter output                       
                     
                         
/*************************************************************************                              
 Set Filter Variables                              
*************************************************************************/                              
SET @bitAllPayGroups  = CASE WHEN @varPayGroupFilter  = 'All' THEN 1 ELSE 0 END                              
SET @bitAllDivisions  = CASE WHEN @varDivisionFilter  = 'All' THEN 1 ELSE 0 END                              
SET @bitAllPegChoices  = CASE WHEN @varPegChoiceFilter  = 'All' THEN 1 ELSE 0 END               
SET @bitAllReportGroups  = CASE WHEN @varReportGroupFilter = 'All' THEN 1 ELSE 0 END                              
SET @bitAllReportLocations = CASE WHEN @varReportLocationFilter= 'All' THEN 1 ELSE 0 END                              
                              
SET @varPayGroupFilter  = CASE WHEN @varPayGroupFilter  = '' THEN @varNoFilterDisplay ELSE @varPayGroupFilter  END                              
SET @varDivisionFilter  = CASE WHEN @varDivisionFilter  = '' THEN @varNoFilterDisplay ELSE @varDivisionFilter  END                            
SET @varPegChoiceFilter  = CASE WHEN @varPegChoiceFilter  = '' THEN @varNoFilterDisplay ELSE @varPegChoiceFilter  END                              
SET @varReportGroupFilter = CASE WHEN @varReportGroupFilter = '' THEN @varNoFilterDisplay ELSE @varReportGroupFilter END                              
SET @varReportLocationFilter= CASE WHEN @varReportLocationFilter= '' THEN @varNoFilterDisplay ELSE @varReportLocationFilter END                              
                       
SET @varTakeovers = CASE                       
 WHEN @varTakeovers = 'Include' THEN 'Y,N'                      
 WHEN @varTakeovers = 'Exclude' THEN 'N'                      
 WHEN @varTakeovers = 'Only' THEN 'Y'                      
END                      
             
             
 CREATE TABLE #TempTable            
 (            
 ClaimID INT,            
 ComponentDescription VARCHAR(255),            
 GroupName VARCHAR(255),            
 ThirdPartyPayments DECIMAL (25,2),            
 CheckTotals DECIMAL (25,2),            
 EFTTotals DECIMAL (25,2),            
 ReportOrder SMALLINT            
 )            
                     
INSERT INTO #TempTable            
 SELECT                
 CS.ClaimID                 
 ,'Gross Benefit For Period:'  AS "ComponentDescription"            
 ,'Gross Benefit For Period:'  AS "GroupName"              
 ,SUM(CASE WHEN PS.PayeeType='TRD' THEN PS.GrossBenefitCoveragePeriod ELSE 0 END) AS "ThirdPartyPayments"                 
 ,SUM(CASE WHEN PS.PayeeType!='TRD' AND PS.PaymentMethod<>'EFT' THEN PS.GrossBenefitCoveragePeriod ELSE 0 END) AS "CheckTotals"                 
 ,SUM(CASE WHEN PS.PayeeType!='TRD' AND PS.PaymentMethod='EFT' THEN PS.GrossBenefitCoveragePeriod ELSE 0 END) AS "EFTTotals"                 
 ,2  as "ReportOrder"            
FROM mapSiReportConfig RC                              
 INNER JOIN ociClaimSummary CS                              
  ON RC.BASReportID = CS.ReportID                              
  AND RC.BASRunDate = CS.RunDate                     
INNER JOIN ociPaymentSummary PS                            
  ON CS.ClaimID= PS.ClaimID                       
  AND CS.ReportID = PS.ReportID                              
  AND CS.RunDate = PS.RunDate             
WHERE           
RC.mapSiReportConfigID = @intSiReportConfigID                      
GROUP BY             
CS.ClaimID,             
CS.ProductDescription              
            
      
      
UNION            
                     
SELECT                
 CS.ClaimID               
,RTRIM(PD.ComponentDescription) + CASE WHEN LEN(PD.JurisdictionCode)>0 THEN ' - ' ELSE '' END  +  LTRIM(RTRIM(PD.JurisdictionCode))                
  AS "ComponentDescription"             
 ,'OffSets:'  AS "GroupName"                 
 ,NULL AS "ThirdPartyPayments"                 
 ,ISNULL(SUM(CASE WHEN PS.PayeeType!='TRD' AND PS.PaymentMethod<>'EFT' THEN PD.ComponentAmount ELSE 0 END),0) AS "CheckTotals"                
 ,ISNULL(SUM(CASE WHEN PS.PayeeType!='TRD' AND PS.PaymentMethod='EFT' THEN PD.ComponentAmount ELSE 0 END),0) AS "EFTTotals"                 
 ,4 AS "ReportOrder"                 
               
FROM mapSiReportConfig RC                              
 INNER JOIN ociClaimSummary CS                              
  ON RC.BASReportID = CS.ReportID                              
  AND RC.BASRunDate = CS.RunDate                     
INNER JOIN ociPaymentSummary PS                            
  ON CS.ClaimID= PS.ClaimID                       
  AND CS.ReportID = PS.ReportID                              
  AND CS.RunDate = PS.RunDate                     
LEFT JOIN ociPaymentDetail PD                      
ON PD.ClaimID=PS.ClaimID                       
AND PD.PaymentID = PS.PaymentID                    
AND PD.ReportID=PS.ReportID                            
AND PD.RunDate = PS.RunDate                        
AND PD.ComponentType ='OFF'              
WHERE           
RC.mapSiReportConfigID = @intSiReportConfigID                  
GROUP BY            
CS.ClaimID             
,PD.ComponentType                       
,PD.ComponentDescription                   
,PD.JurisdictionCode                
      
UNION            
                     
SELECT                
  CS.ClaimID               
 ,'Gross Benefit:' AS "ComponentDescription"             
 ,'Gross Benefit:'  AS "GroupName"                 
 ,NULL AS "ThirdPartyPayments"                 
 ,SUM(CASE WHEN PS.PayeeType!='TRD' AND PS.PaymentMethod<>'EFT' THEN PD.ComponentAmount ELSE 0 END) AS "CheckTotals"                
 ,SUM(CASE WHEN PS.PayeeType!='TRD' AND PS.PaymentMethod='EFT' THEN PD.ComponentAmount ELSE 0 END) AS "EFTTotals"                 
 ,1 AS "ReportOrder"                 
               
FROM mapSiReportConfig RC                              
 INNER JOIN ociClaimSummary CS                              
  ON RC.BASReportID = CS.ReportID                              
  AND RC.BASRunDate = CS.RunDate                     
INNER JOIN ociPaymentSummary PS                            
  ON CS.ClaimID= PS.ClaimID                       
  AND CS.ReportID = PS.ReportID                              
  AND CS.RunDate = PS.RunDate                     
LEFT JOIN ociPaymentDetail PD                      
ON PD.ClaimID=PS.ClaimID                       
AND PD.PaymentID = PS.PaymentID                    
AND PD.ReportID=PS.ReportID                            
AND PD.RunDate = PS.RunDate                        
AND PD.ComponentType = 'BEN'              
WHERE           
RC.mapSiReportConfigID = @intSiReportConfigID                  
GROUP BY            
CS.ClaimID             
,PD.ComponentType                       
,PD.ComponentDescription                   
,PD.JurisdictionCode                
                 
      
            
UNION            
                     
SELECT                
  CS.ClaimID               
 ,RTRIM(PD.ComponentDescription) + CASE WHEN LEN(PD.JurisdictionCode)>0 THEN ' - ' ELSE '' END  +  LTRIM(RTRIM(PD.JurisdictionCode))             
  AS "ComponentDescription"             
 ,'Deductions:' AS "GroupName"                 
 ,NULL AS "ThirdPartyPayments"                 
 ,SUM(CASE WHEN PS.PayeeType!='TRD' AND PS.PaymentMethod<>'EFT' THEN PD.ComponentAmount ELSE 0 END) AS "CheckTotals"                
 ,SUM(CASE WHEN PS.PayeeType!='TRD' AND PS.PaymentMethod='EFT' THEN PD.ComponentAmount ELSE 0 END) AS "EFTTotals"                 
 ,7 AS "ReportOrder"   
               
FROM mapSiReportConfig RC                              
 INNER JOIN ociClaimSummary CS                              
  ON RC.BASReportID = CS.ReportID                              
  AND RC.BASRunDate = CS.RunDate                     
INNER JOIN ociPaymentSummary PS                            
  ON CS.ClaimID= PS.ClaimID                       
  AND CS.ReportID = PS.ReportID                              
  AND CS.RunDate = PS.RunDate                     
LEFT JOIN ociPaymentDetail PD                      
ON PD.ClaimID=PS.ClaimID                       
AND PD.PaymentID = PS.PaymentID          
AND PD.ReportID=PS.ReportID                            
AND PD.RunDate = PS.RunDate                        
AND PD.ComponentType ='DST'              
WHERE           
RC.mapSiReportConfigID = @intSiReportConfigID                  
GROUP BY            
CS.ClaimID             
,PD.ComponentType                       
,PD.ComponentDescription                   
,PD.JurisdictionCode                
                 
UNION                         
              
SELECT                
CS.ClaimID                 
,'Gross Benefit For Period:'              
,'Gross Benefit For Period:' AS "GroupName"              
,SUM(CASE WHEN PS.PayeeType='TRD' THEN PS.GrossBenefitCoveragePeriod ELSE 0 END) AS "ThirdPartyPayments"                 
,SUM(CASE WHEN PS.PayeeType!='TRD' AND PS.PaymentMethod<>'EFT' THEN PS.GrossBenefitCoveragePeriod ELSE 0 END) AS "CheckTotals"                 
,SUM(CASE WHEN PS.PayeeType!='TRD' AND PS.PaymentMethod='EFT' THEN PS.GrossBenefitCoveragePeriod ELSE 0 END) AS "EFTTotals"                 
,2                
FROM mapSiReportConfig RC                              
INNER JOIN ociClaimSummary CS                              
ON RC.BASReportID = CS.ReportID                              
AND RC.BASRunDate = CS.RunDate                     
INNER JOIN ociPaymentSummary PS                            
ON CS.ClaimID= PS.ClaimID                       
AND CS.ReportID = PS.ReportID                              
AND CS.RunDate = PS.RunDate             
WHERE           
RC.mapSiReportConfigID = @intSiReportConfigID                      
GROUP BY             
CS.ClaimID             
,CS.ProductDescription                
                 
             
                               
UNION                
                 
SELECT            
CS.ClaimID                        
,'Net Payable:'                
,'Net Payable:'   AS "GroupName"            
,SUM(CASE WHEN PS.PayeeType='TRD' THEN PS.NetPayableAmount ELSE 0 END) AS "ThirdPartyPayments"                 
,SUM(CASE WHEN PS.PayeeType!='TRD' AND PS.PaymentMethod<>'EFT' THEN PS.NetPayableAmount ELSE 0 END) AS "CheckTotals"                 
,SUM(CASE WHEN PS.PayeeType!='TRD' AND PS.PaymentMethod='EFT' THEN PS.NetPayableAmount ELSE 0 END) AS "EFTTotals"                 
,5                
FROM mapSiReportConfig RC                              
INNER JOIN ociClaimSummary CS                              
ON RC.BASReportID = CS.ReportID                              
AND RC.BASRunDate = CS.RunDate                     
INNER JOIN ociPaymentSummary PS                            
ON CS.ClaimID= PS.ClaimID                       
AND CS.ReportID = PS.ReportID                              
AND CS.RunDate = PS.RunDate             
WHERE           
RC.mapSiReportConfigID = @intSiReportConfigID                      
GROUP BY            
CS.ClaimID                   
,CS.ProductDescription                             
                             
 UNION                
                 
SELECT             
CS.ClaimID            
,'Payment Amount:'               
,'Payment Amount:'    AS 'GroupName'             
,SUM(CASE WHEN PS.PayeeType='TRD' THEN PS.PaymentAmount ELSE 0 END) AS "ThirdPartyPayments"                 
,SUM(CASE WHEN PS.PayeeType!='TRD' AND PS.PaymentMethod<>'EFT' THEN PS.PaymentAmount ELSE 0 END) AS "CheckTotals"                 
,SUM(CASE WHEN PS.PayeeType!='TRD' AND PS.PaymentMethod='EFT' THEN PS.PaymentAmount ELSE 0 END) AS "EFTTotals"                 
,8                
FROM mapSiReportConfig RC                              
INNER JOIN ociClaimSummary CS                              
ON RC.BASReportID = CS.ReportID      
AND RC.BASRunDate = CS.RunDate                     
INNER JOIN ociPaymentSummary PS          
ON CS.ClaimID= PS.ClaimID                       
AND CS.ReportID = PS.ReportID                              
AND CS.RunDate = PS.RunDate             
WHERE           
RC.mapSiReportConfigID = @intSiReportConfigID                      
GROUP BY                
CS.ClaimID                   
,CS.ProductDescription                             
                             
                                       
SELECT                
  Filters.PayGroupFilter                          
 ,Filters.DivisionFilter                          
 ,Filters.PegChoiceFilter                          
 ,Filters.ReportGroupFilter                          
 ,Filters.ReportLocationFilter                  
 ,tmp.ThirdPartyPayments AS "ThirdPartyPayments"            
 ,tmp.CheckTotals  AS "CheckTotals"            
 ,tmp.EFTTotals  AS "EFTTotals"            
 ,tmp.ThirdPartyPayments + tmp.CheckTotals + tmp.EFTTotals as "ClientTotals"            
 ,tmp.ComponentDescription            
 ,tmp.reportorder as "ReportOrder"            
 ,tmp.GroupName             
 ,CASE WHEN tmp.GroupName IN ('Deductions:','OffSets:') THEN 1 ELSE 0 END AS "DisplayGroup"          
 ,RTRIM(CS.PayGroupDescription) as PayGroupDescription                 
 ,RTRIM(CS.DivisionName) as DivisionName                            
 ,RTRIM(CS.EligibilityDescription) as EligibilityDescription                         
 ,RTRIM(CS.ReportGroup) as ReportGroup                            
 ,RTRIM(CS.ReportLocation) as ReportLocation                            
 ,RTRIM(CS.ProductDescription) as ProductDescription                     
 ,CS.ClaimID            
FROM mapSiReportConfig RC                            
 INNER JOIN ociClaimSummary CS                            
  ON RC.BASReportID = CS.ReportID                            
  AND RC.BASRunDate = CS.RunDate               
 INNER JOIN #TempTable tmp ON CS.ClaimID=tmp.ClaimID               
 INNER JOIN                              
 (                              
  SELECT * FROM                               
  (                              
   SELECT items as PayGroupFilter                               
   FROM SPLIT((SELECT @varPayGroupFilter WHERE @bitAllPayGroups = 0), ',')                              
   UNION                              
   SELECT DISTINCT PayGroup                              
   FROM ociClaimSummary                              
   WHERE ReportID = @intBASReportID                              
    AND RunDate = @dtBASRunDate                              
    AND @bitAllPayGroups = 1                              
  ) PayGroup                              
                                
  CROSS JOIN                              
                                
  (                              
   SELECT items as DivisionFilter                               
   FROM SPLIT((SELECT @varDivisionFilter WHERE @bitAllDivisions = 0), ',')                              
   UNION                              
   SELECT DISTINCT DivisionNumber                              
   FROM ociClaimSummary                              
   WHERE ReportID = @intBASReportID                              
    AND RunDate = @dtBASRunDate                              
    AND @bitAllDivisions = 1                              
  ) Division                              
                                
  CROSS JOIN                              
                                
  (                              
   SELECT items as PegChoiceFilter                               
   FROM SPLIT((SELECT @varPegChoiceFilter WHERE @bitAllPegChoices = 0), ',')                              
   UNION                              
   SELECT DISTINCT ProductEligibilityGroup + ' ' + Choice                              
   FROM ociClaimSummary                              
   WHERE ReportID = @intBASReportID                              
    AND RunDate = @dtBASRunDate                              
    AND @bitAllPegChoices = 1                        
  ) PegChoice                              
                                
  CROSS JOIN                              
                                
  (                              
   SELECT items as ReportGroupFilter                               
   FROM SPLIT((SELECT @varReportGroupFilter WHERE @bitAllReportGroups = 0), ',')                              
   UNION                              
   SELECT DISTINCT ReportGroupCode                              
   FROM ociClaimSummary                              
   WHERE ReportID = @intBASReportID                
    AND RunDate = @dtBASRunDate                              
    AND @bitAllReportGroups = 1                              
  ) ReportGroup                              
                                
  CROSS JOIN                              
                                
  (                              
   SELECT items as ReportLocationFilter                               
   FROM SPLIT((SELECT @varReportLocationFilter WHERE @bitAllReportLocations = 0), ',')                              
   UNION                              
   SELECT DISTINCT ReportLocationCode                              
   FROM ociClaimSummary                              
   WHERE ReportID = @intBASReportID                              
    AND RunDate = @dtBASRunDate                              
    AND @bitAllReportLocations = 1                              
  ) ReportLocation                
 ) Filters                              
  ON  (cs.PayGroup         = Filters.PayGroupFilter  OR Filters.PayGroupFilter  = @varNoFilterDisplay)                           
  AND (cs.DivisionNumber        = Filters.DivisionFilter  OR Filters.DivisionFilter  = @varNoFilterDisplay)                              
  AND (cs.ProductEligibilityGroup + ' ' + cs.Choice = Filters.PegChoiceFilter  OR Filters.PegChoiceFilter  = @varNoFilterDisplay)                              
  AND (cs.ReportGroupCode        = Filters.ReportGroupFilter  OR Filters.ReportGroupFilter = @varNoFilterDisplay)                              
  AND (cs.ReportLocationCode       = Filters.ReportLocationFilter OR Filters.ReportLocationFilter = @varNoFilterDisplay)                         
WHERE           
RC.mapSiReportConfigID = @intSiReportConfigID              
            
               
            
END TRY                              
                    
                    
BEGIN CATCH                              
                              
 --Get the SP Name                              
 SELECT @varSPName = OBJECT_NAME(@@PROCID)                              
                               
 -- Store the Error Message in the var                              
 SELECT @varMessage = 'Error Number is:' + + Cast(ERROR_NUMBER()  as varchar) + ';Error Message is: ' + ERROR_MESSAGE() + ';Error At Line:' + Cast(ERROR_LINE()  as varchar)                              
                               
 --This will Raise the Error with the SP Name :: Error Message Set Above                              
 SET @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')                              
                              
 RAISERROR(@varMessage, 16, 1)                              
                              
END CATCH; 

go
dba.stagetodbo
go
