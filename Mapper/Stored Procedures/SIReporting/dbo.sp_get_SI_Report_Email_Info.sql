CREATE PROCEDURE stage.sp_get_SI_Report_Email_Info
(
	@intJobID int,
	@intJobsQueueID int
)

AS

/*************************************************************************
Purpose :	Returns the email info for SI Reports
Inputs	:	mapJobsID, mapJobsQueueID
Returns	:	
Created	:	03/01/2013
History	:	

Jeremy Gannaway		06/29/2013
 -Added AND RTRIM(RR.EmailAddress) <> '' to the where clause to prevent
  returning info for blank email addresses

Karthikeyan Govindhasamy 07/19/2018 (Séamus Cunningham) 
- Added Union to include UNUM DL's in the emails 

*************************************************************************/
DECLARE	@varMessage			varchar(255)
DECLARE	@varSPName			varchar(50)
DECLARE @varParameterValue	varchar(500)

BEGIN TRY

EXEC sp_get_mapQueueParameterValue @intJobsQueueID, 'intSiReportAuditLogID', 1, @varParameterValue output

SELECT RR.EmailAddress, AL.FilePath, E.EmailFrom, E.Subject, E.Body
FROM mapSiReportAuditLog AL	
	INNER JOIN mapSiReportConfig RC
		ON AL.mapSiReportConfigID = RC.mapSiReportConfigID
	INNER JOIN mapSiReportRecipient RR
		ON RC.mapSiReportRecipientID = RR.mapSiReportRecipientID
	CROSS APPLY (SELECT F.EmailAddress as EmailFrom, S.Content as Subject, B.Content as Body
				 FROM mapJobsEmailBodySubjectToMappings M
					LEFT JOIN mapJobsEmailSubject S
						ON M.emailSubjectID = S.emailSubjectID
					LEFT JOIN mapJobsEmailBody B
						ON M.emailBodyID = B.emailBodyID
					LEFT JOIN mapJobsEmailFrom F
						ON M.emailFromID = F.emailFromID
				 WHERE M.mapJobsId = @intJobID
					AND m.eeEmailTypesID = 10) e
WHERE AL.mapSiReportAuditLogID = @varParameterValue
	AND RTRIM(RR.EmailAddress) <> ''

UNION

SELECT RC1.EmailAddress, AL.FilePath, E.EmailFrom, E.Subject, E.Body
FROM mapSiReportAuditLog AL	
	INNER JOIN mapSiReportConfig RC
		ON AL.mapSiReportConfigID = RC.mapSiReportConfigID
	INNER JOIN mapSiReportRecipient RR
		ON RC.mapSiReportRecipientID = RR.mapSiReportRecipientID
	CROSS APPLY (SELECT F.EmailAddress as EmailFrom, S.Content as Subject, B.Content as Body
				 FROM mapJobsEmailBodySubjectToMappings M
					LEFT JOIN mapJobsEmailSubject S
						ON M.emailSubjectID = S.emailSubjectID
					LEFT JOIN mapJobsEmailBody B
						ON M.emailBodyID = B.emailBodyID
					LEFT JOIN mapJobsEmailFrom F
						ON M.emailFromID = F.emailFromID
				 WHERE M.mapJobsId = @intJobID
					AND m.eeEmailTypesID = 10) e
	INNER JOIN mapSiReportRecipient RC1
		ON RC1.UserID in ('DL_NCGMWSR','DL_NCGNESR','DL_NCGWSR','DL_NCGSSR')
WHERE AL.mapSiReportAuditLogID = @varParameterValue
	AND RTRIM(RC1.EmailAddress) <> ''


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
