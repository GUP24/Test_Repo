CREATE PROCEDURE [STAGE].[sp_get_SI_ReportData_PYLIST_Detail_OverPayments]                  
(                  
 @intSiReportAuditLogID int                  
)                  
                  
AS                  
                  
/*************************************************************************                  
Purpose : Returns Data for a PYLIST Detail Report (OverPayments)                 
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
           
                  
/*************************************************************************                  
 Get Report Data and Filters                  
*************************************************************************/                  
    
SELECT DISTINCT             
  Filters.PayGroupFilter                  
 ,Filters.DivisionFilter                  
 ,Filters.PegChoiceFilter                  
 ,Filters.ReportGroupFilter                  
 ,Filters.ReportLocationFilter            
 ,RTRIM(CS.LastName) + ', ' + RTRIM(CS.FirstName) AS "ClaimantName"            
 ,CASE RC.SSNDisplay                  
  WHEN 'Full' THEN RTRIM(TaxID)                   
  WHEN 'Partial' THEN RIGHT(RTRIM(TaxID), 4)                  
  ELSE ''                  
  END as "TaxID"     
 ,TaxID as "FullTaxID"                
 ,CS.EmployeeID as "Employee ID"                  
 ,PS.PreviousOverpaymentAmount as "PreviousOverpaymentBalance"     
 ,PS.OverpaymentRecoveryAmount  as "CurrentRecoveryAmount"
 ,PS.RepaymentAmount as "CurrentRepaymentAmount"       
 ,PS.OverpaymentBalance as "CurrentOverpaymentBalance"
 ,PS.PaymentID      
 ,CS.ClaimID              
 ,RTRIM(CS.PayGroupDescription) as PayGroupDescription                    
 ,RTRIM(CS.DivisionName) as DivisionName                    
 ,RTRIM(CS.EligibilityDescription) as EligibilityDescription                 
 ,RTRIM(CS.ReportGroup) as ReportGroup                    
 ,RTRIM(CS.ReportLocation) as ReportLocation                    
 ,RTRIM(CS.ProductDescription) as ProductDescription             
        
FROM mapSiReportConfig RC                  
 INNER JOIN ociClaimSummary CS                  
  ON RC.BASReportID = CS.ReportID                  
  AND RC.BASRunDate = CS.RunDate         
INNER JOIN ociPaymentSummary PS                
  ON CS.ClaimID= PS.ClaimID           
  AND CS.ReportID = PS.ReportID                  
  AND CS.RunDate = PS.RunDate         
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
  ON  (CS.PayGroup         = Filters.PayGroupFilter  OR Filters.PayGroupFilter  = @varNoFilterDisplay)        
  AND (CS.DivisionNumber        = Filters.DivisionFilter  OR Filters.DivisionFilter  = @varNoFilterDisplay)                  
  AND (CS.ProductEligibilityGroup + ' ' + CS.Choice = Filters.PegChoiceFilter  OR Filters.PegChoiceFilter  = @varNoFilterDisplay)                  
  AND (CS.ReportGroupCode        = Filters.ReportGroupFilter  OR Filters.ReportGroupFilter = @varNoFilterDisplay)                  
  AND (CS.ReportLocationCode       = Filters.ReportLocationFilter OR Filters.ReportLocationFilter = @varNoFilterDisplay)                  
WHERE RC.mapSiReportConfigID = @intSiReportConfigID                  
AND CS.TakeoverIndicator IN (SELECT * FROM Split(@varTakeovers,','))            
AND
(PS.PreviousOverpaymentAmount  >0
OR
PS.OverpaymentRecoveryAmount  >0
OR
PS.RepaymentAmount  >0
OR
PS.OverpaymentBalance  >0    
)


        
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
