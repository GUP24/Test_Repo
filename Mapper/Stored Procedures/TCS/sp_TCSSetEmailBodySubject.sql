create procedure [dbo].[sp_TCSSetEmailBodySubject]
(
 @intClientID as int,
 @intJobID as int
)
As

/*
Purpose:  This proc will set the email parameters for the PreEdit Report.
Returns:    None
Authors:  G FINN 09/17/2012
History:
Notes:

DECLARE @intClientID int
DECLARE @intJobID int

SET @intClientID = 60000
SET @intJobID = 2235
*/

BEGIN TRY


DECLARE @EmailBody VARCHAR(MAX)
DECLARE @EmailSubject VARCHAR(100)
DECLARE @TCSCustomerNumber VARCHAR(20)
DECLARE @TCSCustomerName VARCHAR(100)
DECLARE @FileName VARCHAR(500)
DECLARE @ArchiveFileName VARCHAR(500)
DECLARE @TCSExtractDate VARCHAR(100)
DECLARE @TCSAuditLogID VARCHAR(50)
DECLARE @vcRegValue VARCHAR(255)
DECLARE @varMessage VARCHAR(255)
DECLARE @varSPName VARCHAR(255)

DECLARE @Status VARCHAR(50)
DECLARE @PreEditResult INT
DECLARE @TotalNumberEmployees INT
DECLARE @EmployeesPassed INT
DECLARE @NumberErrors INT


DECLARE @TCSDefaultEmailNotification VARCHAR(1000)
DECLARE @TCSCustomerEmailToInternal VARCHAR(1000)
DECLARE @TCSCustomerEmailToExternal VARCHAR(1000)
DECLARE @bSendEmailWhenNoError BIT

DECLARE @strDisplayName VARCHAR(255)

SELECT  @strDisplayName = msa.[DisplayName]
 FROM mapJobs mj
   INNER JOIN mapServerAddresses msa
    ON msa.mapServerAddressesID = mj.SourceServerAddressID
 WHERE mj.[mapJobsID] = @intJobID




EXEC sp_mapGetDBRegValue @intClientID,
       @intJobID,
       'TCSAuditLogID',
       @vcRegValue OUTPUT
SET  @TCSAuditLogID = @vcRegValue

SET @NumberErrors = ISNULL((SELECT COUNT(*) FROM mapTCSErrorLog WHERE mapAuditLogID=@TCSAuditLogID) ,0)

/**************** SET FILE CREATOR FIELDS *******************************/

SELECT @TCSCustomerNumber = ISNULL(TCSCustomerNumber,''), @TCSCustomerName = ISNULL(LEFT(TCSCustomerName,5),'') FROM mapTCSAuditLog WHERE mapAuditLogID= @TCSAuditLogID
SET @FileName = CONVERT(VARCHAR(8) ,GETDATE(),112) + @TCSCustomerName + ' TCSPreEdit ' + ISNULL(@TCSCustomerNumber, 'Unknown') + ' ' + @TCSAuditLogID 
UPDATE mapFileCreator SET [FileName] = @FileName WHERE mapJobsId = @intJobID 
 
DECLARE @ErrorList TABLE ( Severity VARCHAR(10))
INSERT INTO @ErrorList
SELECT DISTINCT
CASE
 WHEN SEVERITY=1 THEN 'FATAL'
 WHEN SEVERITY=2 THEN 'BYPASS'
 WHEN SEVERITY=3 THEN 'WARNING'
END
FROM mapTCSErrorLog WHERE mapAuditLogID = @TCSAuditLogID

IF (@NumberErrors>0)
BEGIN
	UPDATE mapFileCreator 
	SET ActiveFileCreatorStep = 
	CASE 
	WHEN EXISTS (SELECT Severity from @ErrorList WHERE Severity = mapFileCreator.ExcelSheetName) THEN 1 ELSE 0 
	END
	WHERE mapJobsId = @intJobID
	
	UPDATE mapTCSAuditLog SET PreEditReport = (SELECT TOP 1 FileDirectory + [FileName] + FileNameSuffix FROM mapFileCreator WHERE mapJobsId = 2235) WHERE mapAuditLogID = @TCSAuditLogID
END
ELSE
BEGIN
	UPDATE mapFileCreator 
	SET ActiveFileCreatorStep = 1
	WHERE mapJobsId = @intJobID
END 
 
/*******************************END*******************************************/ 
 
 
 /********************SET EMAIL RECIPIENTS AND REPORT PASSWORD************/
 
DELETE FROM mapJobsEmailTo WHERE mapJobsID =  @intJobID 
 
EXEC sp_mapGetDBRegValue @intClientID,@intJobID,'TCSDefaultEmailNotification',@vcRegValue OUTPUT
SET  @TCSDefaultEmailNotification = @vcRegValue 
SET @bSendEmailWhenNoError = (SELECT ISNULL(SendEmailWhenNoError,0) FROM mapTCSCustomerConfig WHERE CustomerNumber = @TCSCustomerNumber)

IF (@bSendEmailWhenNoError=1 AND @NumberErrors=0) OR (@NumberErrors>0)
BEGIN
	IF (@strDisplayName LIKE '%PROD%')
	BEGIN
	SET @TCSCustomerEmailToInternal = (SELECT InternalEmailAddress FROM mapTCSCustomerConfig WHERE CustomerNumber = @TCSCustomerNumber)
	SET @TCSCustomerEmailToExternal= (SELECT ExternalEmailAddress FROM mapTCSCustomerConfig WHERE CustomerNumber = @TCSCustomerNumber AND SendExtEmails=1)
	END
	INSERT INTO mapJobsEmailTo (mapJobsID,eeEmailTypesID,EmailAddress,Active)
	SELECT DISTINCT @intJobID,CASE WHEN ISNULL(@NumberErrors,0) = 0 THEN 1 ELSE 6 END,*,1 FROM dbo.[Split] (@TCSDefaultEmailNotification,';')
	UNION
	SELECT DISTINCT @intJobID,CASE WHEN ISNULL(@NumberErrors,0) = 0 THEN 1 ELSE 6 END,*,1 FROM dbo.[Split] (@TCSCustomerEmailToInternal,';')
	UNION
	SELECT DISTINCT @intJobID,CASE WHEN ISNULL(@NumberErrors,0) = 0 THEN 1 ELSE 6 END,*,1 FROM dbo.[Split] (@TCSCustomerEmailToExternal,';')
END
 

IF (@NumberErrors>0 AND @strDisplayName NOT LIKE '%PROD%')
	BEGIN
		UPDATE mapJobsZip SET Active=1,[PassWord] = CONVERT(VARCHAR(8) ,GETDATE(),112) + @TCSCustomerName WHERE mapJobID = @intJobID
			
	END
ELSE
	BEGIN
		UPDATE mapJobsZip SET Active=0,[PassWord] = '' WHERE mapJobID = @intJobID
	END


 
 
 
/*****************************END*********************************************/ 
 
 
/********************SET EMAIL BODY AND SUBJECT******************************/
 

SELECT
 @PreEditResult =  TCSAUDIT.PreEditResult,
 @Status = CASE WHEN TCSAUDIT.PreEditResult=1 THEN 'SUCCESS. File WILL Load' + CASE WHEN @NumberErrors>0 THEN ' WITH EXCEPTIONS' ELSE '' END ELSE 'FATAL Error. File will NOT Load' END,
 @TCSCustomerNumber = TCSAUDIT.TCSCustomerNumber,
 @TCSCustomerName = CUS.CustomerName,
 @TCSExtractDate = TCSAUDIT.ExtractDate,
 @ArchiveFileName = TCSAUDIT.ArchiveFileName,
 @TotalNumberEmployees = TCSAUDIT.TotalNumberEmployees,
 @EmployeesPassed   =CASE WHEN TCSAUDIT.PreEditResult=1 THEN TCSAUDIT.NumberEmployeesByPassed  ELSE  TCSAUDIT.TotalNumberEmployees END
FROM mapTCSAuditLog  TCSAUDIT
LEFT JOIN mapTCSCustomerConfig CUS ON CUS.CustomerNumber =TCSAUDIT.TCSCustomerNumber
WHERE TCSAUDIT.mapAuditLogID=@TCSAuditLogID


SET @EmailSubject = ISNULL(@TCSCustomerName,'Unknown Customer') + ' ' + ISNULL(@Status,'FAIL')




SET @EmailBody='<html><body style=''font-size:9.0pt;font-family:Verdana;''>'
SET @EmailBody=@EmailBody + '<b><p align=center style=''text-align:center''><span style=''font-size:13.0pt;''>TELEPHONIC ELIGIBILITY FILE FEED</span>'
SET @EmailBody=@EmailBody + '<br><span style=''font-size:13.0pt;''>TCS Pre-Edit Report</span>'

If (@NumberErrors>0)
BEGIN
SET @EmailBody=@EmailBody + '<br><span style=''font-size:11.0pt;''>(see attached– may be multiple tabs)</span>'
END

SET @EmailBody=@EmailBody + '</b><table border=1  style=''background:#EEECE1;border-collapse:collapse;border:none;font-size:10.0pt;font-family:Verdana;''>'
SET @EmailBody=@EmailBody + '<tr><td style=''border:none''> <p><b>Customer Name:   </b></p> </td>'
SET @EmailBody=@EmailBody + '<td style=''border:none''><p>'
SET @EmailBody=@EmailBody + ISNULL(@TCSCustomerName,'Unknown')
SET @EmailBody=@EmailBody + '</p></tr>'
SET @EmailBody=@EmailBody + '<tr><td style=''border:none''> <p><b>Customer Number:  </b></p></td>'
SET @EmailBody=@EmailBody + '<td style=''border:none''><p>'
SET @EmailBody=@EmailBody + ISNULL(@TCSCustomerNumber,'UnKnown')
SET @EmailBody=@EmailBody + '</p></tr>'
SET @EmailBody=@EmailBody + '<tr><td style=''border:none''><p><b>Customer Extract Date:   </b></p>'
SET @EmailBody=@EmailBody + '</td><td style=''border:none''><p>'
SET @EmailBody=@EmailBody + ISNULL(@TCSExtractDate,'Unknown')
SET @EmailBody=@EmailBody + '</p></tr></p>'

IF (@strDisplayName NOT LIKE '%PROD%')
BEGIN
SET @EmailBody=@EmailBody + '<tr><td style=''border:none''><p><b>Total Number Employees:   </b></p>'
SET @EmailBody=@EmailBody + '</td><td style=''border:none''><p>'
SET @EmailBody=@EmailBody + CAST(ISNULL(@TotalNumberEmployees,0) AS VARCHAR)
SET @EmailBody=@EmailBody + '</p></tr>'
SET @EmailBody=@EmailBody + '<tr><td style=''border:none''><p><b>Employees ByPassed:   </b></p>'
SET @EmailBody=@EmailBody + '</td><td style=''border:none''><p>'
SET @EmailBody=@EmailBody + CAST(ISNULL(@EmployeesPassed,0) AS VARCHAR)
SET @EmailBody=@EmailBody + '</p></tr>'
SET @EmailBody=@EmailBody + '<tr><td style=''border:none''><p><b>Source File:  </b></p>'
SET @EmailBody=@EmailBody + '</td><td style=''border:none''><p>'
SET @EmailBody=@EmailBody + ISNULL(@ArchiveFileName,'')
SET @EmailBody=@EmailBody + '</p></tr>'
END

SET @EmailBody=@EmailBody + '<tr><td style=''border:none''> <p><b>Status:   </b></p>'

IF (@PreEditResult=1)
BEGIN
SET @EmailBody=@EmailBody + '</td><td style=''border:none;color:Green;''><p><b>'
END
ELSE
BEGIN
SET @EmailBody=@EmailBody + '</td><td style=''border:none;color:red;''><p><b>'
END


SET @EmailBody=@EmailBody + @Status
SET @EmailBody=@EmailBody + '</b></p></tr></TABLE>'

/* Display Summary */

SET @EmailBody=@EmailBody + '<p><b>RECORD SUMMARY:</b></p>'
SET @EmailBody=@EmailBody + '<table border=1 style=''width:45%;border-collapse:collapse;border:none;font-size:9.0pt;font-family:Verdana;''>'
SET @EmailBody=@EmailBody + '<tr><td style=''width:20%;border-top:solid windowtext 1.0pt;border-left:none;border-bottom:none;border-right:none;background:#8DB3E2;''>'
SET @EmailBody=@EmailBody + '<p><b>Record Type  </b></p></td>'
SET @EmailBody=@EmailBody + '<td style=''width:15%;border-left:none;border-top:solid windowtext 1.0pt;border-bottom:none;border-right:none;background:#8DB3E2;''><p align=center><b>Records Received  </b></p></td>'
SET @EmailBody=@EmailBody + '<td style=''width:15%;border-left:none;border-top:solid windowtext 1.0pt;border-right:none;border-bottom:none;background:#8DB3E2;''><p align=center><b>Records ByPassed   </b></p></td></tr>'



DECLARE @SummaryRecordType VARCHAR(50)
DECLARE @RecordsRead VARCHAR(50)
DECLARE @RecordsByPassed VARCHAR(50)

 /* Use a cursor to get the list of Summary Records*/

DECLARE csrSummaryList CURSOR FAST_FORWARD FOR
SELECT
CFG.mapRecordType + ' - ' + CFG.RecordName AS 'RecordType',
SUMM.PreEditReadRecords,
SUMM.PreEditReadRecords-SUMM.PreEditWrittenRecords AS 'NumberByPassed'
FROM
mapFileValidationConfig CFG
LEFT JOIN mapTCSSummaryLog SUMM ON SUMM.mapRecordType=CFG.mapRecordType and SUMM.mapAuditLogID=@TCSAuditLogID
WHERE
CFG.mapRecordType IN ('02','03','04','05','06')


OPEN csrSummaryList    --populate the cursor
FETCH NEXT FROM csrSummaryList into @SummaryRecordType,@RecordsRead,@RecordsByPassed     --return row from result set
WHILE @@FETCH_STATUS=0
BEGIN

SET @EmailBody=@EmailBody + '<tr><td style=''border:none;''>' +ISNULL(@SummaryRecordType,'')
SET @EmailBody=@EmailBody  + '</td><td style=''border:none;''><p align=center> ' +  ISNULL(@RecordsRead,'0')
SET @EmailBody=@EmailBody  + '</p></td><td style=''border:none;''><p align=center> ' + ISNULL(@RecordsByPassed,'0') + '</p></td></tr>'


FETCH NEXT FROM csrSummaryList into @SummaryRecordType,@RecordsRead,@RecordsByPassed
 END
 CLOSE  csrSummaryList
 DEALLOCATE csrSummaryList

 SET @EmailBody=@EmailBody + '<tr><td style=''border:none;border-bottom:solid windowtext 1.0pt''></td><td style=''border:none;border-bottom:solid windowtext 1.0pt''></td><td style=''border:none;border-bottom:solid windowtext 1.0pt''></td></tr>'











 SET @EmailBody=@EmailBody + '</table>'



/* Display a Summary of Errors */
IF (@NumberErrors>0)
BEGIN
SET @EmailBody=@EmailBody + '<p><b>ERROR SUMMARY:</b></p>'

SET @EmailBody=@EmailBody + '<table border=1 style=''width:80%;border-collapse:collapse;border:none;font-size:9.0pt;font-family:Verdana;''>'
SET @EmailBody=@EmailBody + '<tr><td style=''width:10%;border-top:solid windowtext 1.0pt;border-left:none;border-bottom:none;border-right:none;background:#8DB3E2;''>'
SET @EmailBody=@EmailBody + '<p><b>Severity  </b></p></td>'
SET @EmailBody=@EmailBody + '<td style=''width:15%;border-left:none;border-top:solid windowtext 1.0pt;border-bottom:none;border-right:none;background:#8DB3E2;''><p><b>Record Type </b></p></td>'
SET @EmailBody=@EmailBody + '<td style=''width:70%;border-left:none;border-top:solid windowtext 1.0pt;border-right:none;border-bottom:none;background:#8DB3E2;''><p><b>Description  </b></p></td>'
SET @EmailBody=@EmailBody + '<td style=''width:5%;border-left:none;border-top:solid windowtext 1.0pt;border-right:none;border-bottom:none;background:#8DB3E2;''><p align=center><b>Count  </b></p></td></tr>'


DECLARE @Severity VARCHAR(10)
DECLARE @RecordType VARCHAR(20)
DECLARE @ErrDescription VARCHAR(500)
DECLARE @Count INT
DECLARE @ByPassExists BIT=0

/* Do the cursor to get the list of errors */
DECLARE csrErrorList CURSOR FAST_FORWARD FOR
SELECT
CASE (ERR.Severity) WHEN 1 THEN 'FATAL' WHEN 2 THEN 'ByPass' WHEN 3 THEN 'Warning' END,
(ERR.ErrorDescription) + '  ' ,
ISNULL(CFG.MapRecordType + ' - ' + CFG.RecordName + ' ' ,'UnKnown ') AS 'RecordType',
COUNT(*)
FROM mapTCSErrorLog ERR
LEFT JOIN mapTCSValidationConfig CFG ON CFG.mapRecordType = ERR.mapRecordType
WHERE ERR.mapAuditLogID=@TCSAuditLogID
GROUP BY ERR.SEVERITY, ERR.ERRORDESCRIPTION,CFG.RecordName,CFG.MapRecordType
ORDER BY ERR.Severity,CFG.RecordName ,ERR.ErrorDescription,CFG.MapRecordType

 OPEN csrErrorList    --populate the cursor
 FETCH NEXT FROM csrErrorList into @Severity,@ErrDescription,@RecordType,@Count     --return row from result set
 WHILE @@FETCH_STATUS=0
 BEGIN

 If (@Severity='Fatal')
 BEGIN
 SET @EmailBody=@EmailBody + '<b><tr><td style=''border:none;color:red;''>' + @Severity
 SET @EmailBody=@EmailBody +  '</td><td style=''border:none;color:red;''>' + UPPER(@RecordType)
 SET @EmailBody=@EmailBody +  '</td><td style=''border:none;color:red;''>' +  UPPER(@ErrDescription)
 SET @EmailBody=@EmailBody + + '</td><td style=''border:none;color:red;''><p align=center>' + CAST(ISNULL(@Count,0) AS VARCHAR) + '</p></td></tr></b>'
 END
 ELSE
 BEGIN
 SET @EmailBody=@EmailBody + '<tr><td style=''border:none;''>' + @Severity
 SET @EmailBody=@EmailBody + '</td><td style=''border:none;''>' + @RecordType
 SET @EmailBody=@EmailBody + '</td><td style=''border:none;''>' +  @ErrDescription
 SET @EmailBody=@EmailBody +  '</td><td style=''border:none;''><p align=center>' + CAST(ISNULL(@Count,0) AS VARCHAR) + '</p></td></tr>'
 END

 IF (@Severity='ByPass')  SET @ByPassExists=1


FETCH NEXT FROM csrErrorList into @Severity,@ErrDescription,@RecordType,@Count
 END
 CLOSE  csrErrorList
 DEALLOCATE csrErrorList

SET @EmailBody=@EmailBody + '<tr><td style=''border:none;border-bottom:solid windowtext 1.0pt''> </td>'
SET @EmailBody=@EmailBody + '<td style=''border:none;border-bottom:solid windowtext 1.0pt''></td>'
SET @EmailBody=@EmailBody + '<td style=''border:none;border-bottom:solid windowtext 1.0pt''></td>'
SET @EmailBody=@EmailBody + '<td style=''border:none;border-bottom:solid windowtext 1.0pt''></td></tr>'
SET @EmailBody=@EmailBody + '</table>'


IF (@ByPassExists=1) SET @EmailBody=@EmailBody +'<b> ** ByPass: ALL Records for the EEID will be bypassed</b>'
END


SET @EmailBody=@EmailBody + '</body></html>'


 UPDATE mapJobsEmailBody
 SET Content = @EmailBody
 WHERE emailBodyID IN (SELECT emailBodyID FROM mapJobsEmailBodySubjectToMappings WHERE mapJobsId=@intJobID)


 UPDATE mapJobsEmailSubject
 SET Content = @EmailSubject
 WHERE emailSubjectID IN (SELECT emailSubjectID FROM mapJobsEmailBodySubjectToMappings WHERE mapJobsId=@intJobID)


/*****************************END*********************************************/ 

END TRY

BEGIN CATCH
 --Get the SP Name
 SELECT @varSPName = OBJECT_NAME(@@PROCID)
 -- Store the Error Message in the var
 SELECT @varMessage = 'Error Number is' + + Cast(ERROR_NUMBER()  as varchar) + ';Error Message is ' +
 ERROR_MESSAGE() + ';Error At Line' + Cast(ERROR_LINE()  as varchar)
 --This will Raise the Error with the SP Name  Error Message Set Above
 SET @varMessage = @varSPName + '  ' + ISNULL(@varMessage,'')
 RAISERROR(@varMessage, 16, 1)
END CATCH

go
dba.stagetodbo
go
