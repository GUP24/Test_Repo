CREATE PROCEDURE stage.sp_get_SI_ReportParms_PYLIST_Detail            
(            
 @intSiReportAuditLogID int            
)            
            
AS            
            
/*************************************************************************            
Purpose : Returns Parameters for a PYLIST Detail Report           
Inputs : mapSiReportAuditLogID            
Returns :             
Created : 03/19/2013            
History :             
            
*************************************************************************/            
DECLARE @varMessage varchar(255)            
DECLARE @varSPName varchar(50)            
            
BEGIN TRY            
            
/*************************************************************************            
 Get Parameters            
*************************************************************************/     
  
          
SELECT             
  CASE WHEN FinalIndicator = 'Y' THEN 'Final Paylist' ELSE 'Trial Paylist' END +   
  CASE WHEN RC.ReportType = 'PYLAST' Then ' Last' Else '' End + ' - Detail By Employee' as ReportName    
 ,CASE WHEN FinalIndicator = 'Y' THEN 'Final Paylist' ELSE 'Trial Paylist' END +   
  CASE WHEN RC.ReportType = 'PYLAST' Then ' Last' Else '' End + ' - Totals' as TotalsReportName    
 ,CASE WHEN FinalIndicator = 'Y' THEN 'Final Paylist' ELSE 'Trial Paylist' END +   
  CASE WHEN RC.ReportType = 'PYLAST' Then ' Last' Else '' End + ' - Overpayment' as OverPaymentsReportName            
 ,RTRIM(RR.PolicyNumber) as PolicyNumber            
 ,RTRIM(RR.PolicyName) as PolicyName            
 ,RC.Takeovers as Takeover            
 ,CONVERT(VARCHAR, RR.ReportPeriodBeginDate, 101) as ReportBeginDate            
 ,CONVERT(VARCHAR, RR.ReportPeriodEndDate, 101) as ReportEndDate            
 ,CONVERT(VARCHAR, RC.BASRunDate, 101) as BASRunDate            
 ,RC.BASReportID            
 ,RR.CheckDate AS PaymentDate        
 ,RC.PayGroupFilter          
 ,RC.ReportLocationFilter          
 ,RC.PegChoiceFilter          
 ,RC.DivisionFilter          
 ,RC.ReportGroupFilter           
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
