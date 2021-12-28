CREATE PROCEDURE stage.sp_get_SI_ReportData_ATPPER 
(                                  
 @intSiReportAuditLogID int                                  
)                                  
                                  
AS                                  
                                  
/*************************************************************************                                  
Purpose : Returns Data for an ATPPER Report                                  
Inputs : mapSiReportAuditLogID                                  
Returns :                                   
Created : 03/11/2013                                  
History :         
  
	G Finn				07/02/2013			QC# 179697
	-Modified Sort Order
	
	Jeremy Gannaway		07/19/2013			QC# 180209
	-Changed @varPayGroupFilter and @varDivisionFilter to be varchar(max)

			Larry Huse 11/13/15 - QC 204717 - Replaces notes with ociClaimDiagnosis and ClaimDiagnosisDescriptions text.
                                  
*************************************************************************/                                  
DECLARE @varMessage varchar(255)                                  
DECLARE @varSPName varchar(50)                                  
                                  
DECLARE @intSiReportConfigID  int                                  
DECLARE @intBASReportID    int                                  
DECLARE @dtBASRunDate    date                                  
DECLARE @varPayGroupFilter   varchar(max)                                  
DECLARE @varPegChoiceFilter   varchar(200)                                  
DECLARE @varDivisionFilter   varchar(max)                                  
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
                           

/* lsh 11/16/15 - QC 204717 - Put notes information into temporary table, so that we can substitute the
07 NoteCode of ICD code & descriptions with the values from the ClaimDiagnosis tables */

create table #Notes
(
	ReportID int ,
	RunDate date ,
	ClaimID VarChar (64),
	NoteCode nvarchar(2) ,
	NoteDescription nvarchar(35)
)

insert into #Notes
SELECT N.ReportID ,
	N.RunDate ,
	N.ClaimID ,
	N.NoteCode ,
	N.NoteDescription 
FROM mapSiReportConfig RC
	INNER JOIN ociClaimSummary CS
		ON RC.BASReportID = CS.ReportID
		AND RC.BASRunDate = CS.RunDate
	inner join ociNote N
		on CS.ClaimID = N.ClaimID
			and CS.RunDate = N.RunDate
			and CS.ReportID = N.ReportID
where isnull(N.NoteCode,'-1') != '07'
and RC.mapSiReportConfigID = @intSiReportConfigID

insert into #Notes
select CS.ReportID ,
	CS.RunDate ,
	CS.ClaimID ,
	'07' , -- NoteCode
	left(RTRIM(CD.PrimaryDiagnosisCode) + convert(varchar(5),'-') + CDD.DiagnosisCodeDescription,35) as NoteDescription 
FROM mapSiReportConfig RC
	INNER JOIN ociClaimSummary CS
		ON RC.BASReportID = CS.ReportID
		AND RC.BASRunDate = CS.RunDate
	  inner join ociClaimDiagnosis CD
		on CS.ClaimID = CD.SourceClaimID
	  inner join carICDDiagnosisCodeDescriptions CDD
		on CD.PrimaryDiagnosisCode = CDD.DiagnosisCode
			and CD.PrimaryDiagnosisTypeID = CDD.DiagnosisTypeID
WHERE RC.mapSiReportConfigID = @intSiReportConfigID

                
/*************************************************************************                                  
 Get Report Data and Filters                                  
*************************************************************************/                                  
SELECT                    
PDCounts.TotalNumberBenefits,                               
DENSE_RANK() OVER (PARTITION BY CS.ClaimID           
    ORDER BY Filters.PayGroupFilter ,Filters.DivisionFilter,Filters.PegChoiceFilter , Filters.ReportGroupFilter, Filters.ReportLocationFilter,PD.ComponentCode,PD.ComponentBeginDate  ASC ,PD.ComponentEndDate  ASC               
) AS 'BenefitNumber',                    
                    
  Filters.PayGroupFilter                                  
 ,Filters.DivisionFilter                                  
 ,Filters.PegChoiceFilter                                  
 ,RTRIM(Filters.ReportGroupFilter) as ReportGroupFilter    
 ,RTRIM(Filters.ReportLocationFilter) as ReportLocationFilter                                
 ,RTRIM(CS.LastName) + ', ' + RTRIM(CS.FirstName) + RTRIM(CS.NewClaimIndicator) as "Claimant Name"                            
 ,CASE RC.SSNDisplay                                  
  WHEN 'Full' THEN RTRIM(TaxID)                                   
  WHEN 'Partial' THEN RIGHT(RTRIM(TaxID), 4)                                  
  ELSE ''                                  
  END as "Tax ID"              
 ,TaxID AS FullTaxID                                 
 ,CS.EmployeeID as "Employee ID"                         
 ,ISNULL(CONVERT(VARCHAR,HireDate, 101), '') as "Hire Date"                          
 ,ISNULL(CONVERT(VARCHAR, LastWorkDate, 101), '') + RTRIM(LastWorkDateIndicator) as "Last Work Date"                      
 ,ISNULL(CONVERT(VARCHAR, DisabilityDate, 101), '') + RTRIM(DisabilityDateIndicator) as "Disability Date"                      
 ,ISNULL(CONVERT(VARCHAR, CertifiedThruDate, 101), '') + RTRIM(CertifiedThruDateIndicator) as "Certified Thru Date"                      
 ,ISNULL(CONVERT(VARCHAR, EstimatedReturnToWorkDate, 101), '') + RTRIM(EstimatedReturnToWorkDateIndicator) as "Estimated RTW Date"                      
 ,PD.ComponentDescription as "BenefitType"                        
 ,PD.ComponentBeginDate   as "BenefitStartDate"                   
 ,PD.ComponentEndDate     as "BenefitEndDate"            
 ,PD.BenefitPercentage                      
 ,CS.ClaimID                      
 ,RTRIM(CS.ClaimStatus) as ClaimStatus                  
 ,RTRIM(CS.PayGroupDescription) as PayGroupDescription                  
 ,RTRIM(CS.DivisionName) as DivisionName                  
 ,RTRIM(CS.EligibilityDescription) as EligibilityDescription                  
 ,RTRIM(CS.ReportGroup) as ReportGroup                  
 ,RTRIM(CS.ReportLocation) as ReportLocation                  
 ,RTRIM(CS.ProductDescription) as ProductDescription                  
                 
 INTO #TempTable                
                 
FROM mapSiReportConfig RC                                  
 INNER JOIN ociClaimSummary CS                                  
  ON RC.BASReportID = CS.ReportID                                  
  AND RC.BASRunDate = CS.RunDate                         
LEFT JOIN ociPaymentDetail PD                          
ON PD.ClaimID=CS.ClaimID                      
AND PD.ReportID=CS.ReportID                                
AND PD.RunDate = CS.RunDate                            
AND PD.ComponentCode IN ('BB','PBB','RBB','RHBB')                     
LEFT JOIN (SELECT ClaimId, Count(*) as TotalNumberBenefits FROM ociPaymentDetail WHERE ReportID=@intBASReportID                              
AND RunDate = @dtBASRunDate AND ComponentCode IN ('BB','PBB','RBB','RHBB') GROUP BY ClaimID) PDCounts                
ON PDCounts.ClaimID=CS.ClaimID                 
                 
                              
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
                
                
                
SELECT                 
tmp.* ,                 
ROW_NUMBER() OVER (PARTITION BY tmp.ClaimID,tmp.BenefitType,tmp.BenefitStartDate   ,tmp.BenefitEndDate                       
ORDER BY tmp.PayGroupFilter ,tmp.DivisionFilter,tmp.PegChoiceFilter , tmp.ReportGroupFilter, tmp.ReportLocationFilter,                
NT.NoteCode,NT.NoteDescription  ) AS 'BenefitRank',           
NT.NoteCode,             
NT.NoteDescription                
                
FROM #TempTable tmp                
left join (                
  SELECT ClaimId,                
      NoteCode,                
      NoteDescription ,                
      DENSE_RANK() OVER (PARTITION BY ClaimId ORDER BY NoteCode ASC, NoteDescription) AS 'NoteID'                  
  FROM #Notes                 
  WHERE                 
  NoteCode IN (SELECT * FROM Split(@varNoteCodeFilter,',')) AND                 
  ReportID=@intBASReportID AND                 
  RunDate = @dtBASRunDate        
  ) NT                     
  ON tmp.ClaimID= NT.ClaimID                  
  AND                 
  (                
  (tmp.BenefitNumber < tmp.TotalNumberBenefits AND nt.NoteID=tmp.BenefitNumber)                
  OR  (tmp.BenefitNumber = tmp.TotalNumberBenefits AND nt.NoteID>=tmp.BenefitNumber)                   
    OR  (tmp.TotalNumberBenefits is null AND nt.NoteID>=tmp.BenefitNumber)                      
  )                
ORDER BY TMP.[Claimant Name], ISNULL(NT.NoteCode,'10'),  NT.NoteDescription                
                
                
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
