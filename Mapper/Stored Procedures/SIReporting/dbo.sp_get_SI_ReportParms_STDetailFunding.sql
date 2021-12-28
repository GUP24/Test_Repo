Create Procedure stage.sp_get_SI_ReportParms_STDetailFunding (  
	@intSiReportAuditLogID int)  

As Begin

/*************************************************************************  
Purpose : Returns Parameters for an STDetail Funding SI Report  
Inputs  : mapSiReportAuditLogID  
Returns :   
Created : 02/25/2013  
History :   
  
*************************************************************************/  
Declare @varMessage VarChar(255)
Declare @varSPName VarChar(50)

Begin Try

/*************************************************************************
 Get Parameters
*************************************************************************/
Select
	Case When FinalIndicator = 'Y' Then 'Final Paylist' Else 'Trial Paylist' End +
	Case When RC.ReportType = 'PYLAST' Then ' Last' Else '' End +
	' - Funding	Summary' as ReportName,		
	RTrim (RR.PolicyNumber) as PolicyNumber,
	RTrim (RR.PolicyName) as PolicyName,
	RC.Takeovers as Takeover,
	Convert (VarChar, RR.ReportPeriodBeginDate, 101) as ReportBeginDate,
	Convert (VarChar, RR.ReportPeriodEndDate, 101) as ReportEndDate,
	RC.GroupByClaimStatus,
	Convert (VarChar, RC.BASRunDate, 101) As BASRunDate,
	Convert (VarChar, RR.CheckDate, 101) As CheckDate,
	RC.PayGroupFilter,
	RC.ReportLocationFilter,
	RC.PegChoiceFilter,
	RC.DivisionFilter,
	RC.ReportGroupFilter,
	IsNull (Stuff ((Select ', ' + N.DisplayName  
					From mapSiOptionNoteCode N  
					Inner Join (Select items as NoteCode From Split(RC.NoteCodeFilter,',')) NoteCodes  
						On N.NoteCode = NoteCodes.NoteCode   
					Order By N.NoteCode  
					For XML Path (''), type).value('.','varchar(max)'), 1, 1, ''), '') as NoteCodes,  
	RC.BASReportID
From mapSiReportAuditLog AL  
Inner Join mapSiReportConfig RC  
	On	AL.mapSiReportConfigID = RC.mapSiReportConfigID  
Inner Join ociReportRequest RR  
	On	RC.BASReportID = RR.ReportID  
	And RC.BASRunDate = RR.RunDate  
Where AL.mapSiReportAuditLogID = @intSiReportAuditLogID  

End Try

Begin Catch
  
	--Get the SP Name  
	SELECT @varSPName = OBJECT_NAME(@@PROCID)  

	-- Store the Error Message in the var  
	SELECT @varMessage = 'Error Number is:' + + Cast(ERROR_NUMBER()  as VarChar) + ';Error Message is: ' + ERROR_MESSAGE() + ';Error At Line:' + Cast(ERROR_LINE()  as VarChar)  

	--This will Raise the Error with the SP Name :: Error Message Set Above  
	SET @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')  

	RAISERROR(@varMessage, 16, 1)  
  
End Catch
 
End

go
dba.stagetodbo
go
