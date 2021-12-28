CREATE PROCEDURE stage.sp_get_SI_ReportParms_ATPPER      
(      
 @intSiReportAuditLogID int      
)      
      
AS      
      
/*************************************************************************      
Purpose : Returns Parameters for an ATPPER SI Report      
Inputs : mapSiReportAuditLogID      
Returns :       
Created : 03/13/2013      
History :       
      
*************************************************************************/      
DECLARE @varMessage varchar(255)      
DECLARE @varSPName varchar(50)      
      
BEGIN TRY      
      
/*************************************************************************      
 Get Parameters      
*************************************************************************/      
SELECT       
  CASE WHEN FinalIndicator = 'Y' THEN 'Standard Benefit Percentage Report - Final' ELSE 'Standard Benefit Percentage Report - Trial' END as ReportName              
 ,RTRIM(RR.PolicyNumber) as PolicyNumber      
 ,RTRIM(RR.PolicyName) as PolicyName      
 ,RC.Takeovers as Takeover      
 ,CONVERT(VARCHAR, RR.ReportPeriodBeginDate, 101) as ReportBeginDate      
 ,CONVERT(VARCHAR, RR.ReportPeriodEndDate, 101) as ReportEndDate      
 ,RC.GroupByClaimStatus      
 ,CONVERT(VARCHAR, RC.BASRunDate, 101) as BASRunDate      
 ,RC.BASReportID      
 ,RC.PayGroupFilter      
 ,RC.ReportLocationFilter      
 ,RC.PegChoiceFilter      
 ,RC.DivisionFilter      
 ,RC.ReportGroupFilter      
 ,ISNULL(STUFF(( SELECT ', ' + N.DisplayName      
    FROM mapSiOptionNoteCode N      
    INNER JOIN (SELECT items as NoteCode FROM Split(RC.NoteCodeFilter,',')) NoteCodes      
     ON N.NoteCode = NoteCodes.NoteCode       
    ORDER BY N.NoteCode      
    FOR XML PATH(''), type).value('.','varchar(max)'), 1, 1, ''), '') as NoteCodes      
FROM mapSiReportAuditLog AL      
 INNER JOIN mapSiReportConfig RC      
  ON AL.mapSiReportConfigID = RC.mapSiReportConfigID      
 INNER JOIN ociReportRequest RR      
  ON RC.BASReportID = RR.ReportID      
  AND RC.BASRunDate = RR.RunDate      
WHERE AL.mapSiReportAuditLogID = @intSiReportAuditLogID      
      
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
