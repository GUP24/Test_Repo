CREATE PROCEDURE stage.sp_get_SI_Report_Log
(
	@dtBasRunDate DATE
)

AS

/*************************************************************************
Purpose :	Returns Log data for a specific BAS Run Date
Inputs	:	
Returns	:	
Created	:	03/06/2013
History	:	

*************************************************************************/
DECLARE	@varMessage	varchar(255)
DECLARE	@varSPName	varchar(50)

BEGIN TRY

/*************************************************************************
 Return Log File Details
*************************************************************************/

SELECT REPLICATE(' ', 25) + '**********************BEGIN LOG FILE HERE**********************' as ColumnOutput
UNION ALL
SELECT REPLACE(txt, '$Counter$', CONVERT(VARCHAR, ROW_NUMBER() OVER (Order by mapSiReportAuditLogID))) as ColumnOutput
FROM
(
	SELECT 

		AL.mapSiReportAuditLogID,
		CONVERT(VARCHAR(20), ExecutionEndTime, 101)+ ' '+CONVERT(VARCHAR(20), ExecutionEndTime, 108)+ ' ' +RIGHT(CONVERT(VARCHAR(30), ExecutionEndTime, 109), 2) + 
		'   Create report for: ' +
		RR.FirstName + ' ' +
		RR.LastName + ' with report id of ' +
		CONVERT(VARCHAR, RC.BASReportID) + ' (Serial#=' +
		CONVERT(VARCHAR, AL.mapSiReportAuditLogID) + ') (Email) (Policy#=' +
		RC.Policy + ') (Counter=$Counter$) (Claims Office=' +
		RC.ClaimsOffice + ')' as txt
		
	FROM mapSiReportAuditLog AL
		INNER JOIN mapSiReportConfig RC
			ON AL.mapSiReportConfigID = RC.mapSiReportConfigID
		INNER JOIN mapSiReportRecipient RR
			ON RC.mapSiReportRecipientID = RR.mapSiReportRecipientID
	WHERE AL.BASRunDate = @dtBasRunDate

	UNION

	SELECT 

		AL.mapSiReportAuditLogID,
		CONVERT(VARCHAR(20), ExecutionEndTime, 101)+ ' '+CONVERT(VARCHAR(20), ExecutionEndTime, 108)+ ' ' +RIGHT(CONVERT(VARCHAR(30), ExecutionEndTime, 109), 2) + 
		'   Create report for: ' +
		RR.FirstName + ' ' +
		RR.LastName + ' with report id of ' +
		CONVERT(VARCHAR, RC.BASReportID) + ' (Serial#=' +
		CONVERT(VARCHAR, AL.mapSiReportAuditLogID) + ') (Email) (Policy#=' +
		RC.Policy + ') (Counter=$Counter$) (Claims Office=' +
		RC.ClaimsOffice + ')' as txt
		
	FROM mapSiReportAuditLog AL
		INNER JOIN mapSiReportConfigHistory RC
			ON AL.mapSiReportConfigID = RC.mapSiReportConfigID
		INNER JOIN mapSiReportRecipient RR
			ON RC.mapSiReportRecipientID = RR.mapSiReportRecipientID
	WHERE AL.BASRunDate = @dtBasRunDate
		AND RC.ActionFlag = 'D'
) x
ORDER BY ColumnOutput
	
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
