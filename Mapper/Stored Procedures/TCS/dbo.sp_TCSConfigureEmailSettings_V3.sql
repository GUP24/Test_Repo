create procedure stage.sp_TCSConfigureEmailSettings_V3  
/*                                                                                                                                      
Purpose:  This proc will set the email parameters for the PreEdit Report.                                                                                                                                 
Returns:    None                                                                                                                                      
Authors:  G FINN 09/17/2012                                                                                                                                   
History:                                                                                
                                                                              
Larry Huse 6/11/20 - EVE Rewrite - Added @TCSPreEditEmailFileFormatID to use a registry key instead of
									hard-coding file formats id. 
									
Jay Buckley 3/9/2021 - get the Customer Number from the file name when the TCSCustomerNumber
						in mapTCSAuditLog is NULL
                                                                                                         
This code has now had all the comments removed prior to 6/2020. V2 code has all coments prior to this clean up.
The changes here include everything for the EVE rewrite. Where the rules/e3ditting was brought back into Mapper.


Notes:                                                                                                                                      
                                                                                                                                      
DECLARE @intClientID int                                                                                                                                      
DECLARE @intJobID int                                                                                                                                      
                                                                                                                                      
SET @intClientID = 60000                                                                                                                                      
SET @intJobID = 2235                                                                                                                                      
*/                                                                                                                                  
                                                                                                                                  
(                                                                                                                                      
 @intClientID as int,                                                                                                                                      
 @intJobID as int                                                                                                                                      
)                   
As                               
                       
                                                               
BEGIN TRY                                                                                                                                   

DECLARE @EmailBody VARCHAR(MAX)                                                                                                                        
DECLARE @EmailSubject VARCHAR(100)                                                                            
DECLARE @TCSCustomerNumber VARCHAR(20)                                                                              
DECLARE @TCSCustomerName VARCHAR(100)  
DECLARE @TCSVersionNumber VARCHAR(15)                                  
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
DECLARE @TCSPreEditEmailFileFormatID int                                                                                    
DECLARE @strDisplayName VARCHAR(255)
DECLARE @bTCSLegalWarningON BIT = 0
DECLARE @bTCSLegalWarningCondition1 BIT = 0
DECLARE @bTCSLegalWarningCondition2 BIT = 0
                                                                                                         
SELECT  @strDisplayName = msa.[DisplayName]                                                                                                        
FROM mapJobs mj                                                                                                          
	INNER JOIN mapServerAddresses msa                                                                                                          
		ON msa.mapServerAddressesID = mj.SourceServerAddressID                                                                                                          
WHERE mj.[mapJobsID] = @intJobID                                                                                                      
                                                        
EXEC sp_mapGetDBRegValue @intClientID, @intJobID, 'TCSAuditLogID', @vcRegValue OUTPUT                                                        
SET  @TCSAuditLogID = @vcRegValue                                                                                                                                  
                                                           
select @NumberErrors = isnull(count(*),0)
from mapTCSErrorLog
where mapAuditLogID = @TCSAuditLogID

EXEC sp_mapGetDBRegValue @intClientID, @intJobID, 'TCSPreEditEmailFileFormatID', @vcRegValue OUTPUT                                                        
SET  @TCSPreEditEmailFileFormatID = @vcRegValue         

--- Temporary code by Jay 07/10/2019 for testing ICE wording changes.
--	Set	@strDisplayName	= '	Production Mapper'															  

---   Condition #1 - Error Severity: Warning  Record Type: UnKnown
IF(EXISTS
    (SELECT COUNT(*)                                                                  
		FROM mapTCSErrorLog ERR                                                       
			LEFT JOIN mapTCSValidationConfig CFG ON CFG.mapRecordType = ERR.mapRecordType                                                    
		WHERE ERR.mapAuditLogID=@TCSAuditLogID                               
		GROUP BY ERR.SEVERITY, ERR.ERRORDESCRIPTION,CFG.RecordName,CFG.MapRecordType
		Having ERR.SEVERITY = 2
			AND CFG.mapRecordType IS NULL 
			AND cfg.RecordName IS NULL
     ) 
  )
BEGIN
  SET @bTCSLegalWarningCondition1 = 1
END

---   Condition #2 - Total Number of Employees
SELECT @TotalNumberEmployees = TCSAUDIT.TotalNumberEmployees
FROM mapTCSAuditLog  TCSAUDIT                                                                                                    
  LEFT JOIN mapTCSCustomerConfig CUS ON CUS.CustomerNumber =TCSAUDIT.TCSCustomerNumber                                                                            
WHERE TCSAUDIT.mapAuditLogID=@TCSAuditLogID  

IF(@TotalNumberEmployees IS NULL)
BEGIN
  SET @bTCSLegalWarningCondition2 = 1
END

IF(
	(@bTCSLegalWarningCondition1 = 1) 
	AND (@bTCSLegalWarningCondition2 = 1)
	)
BEGIN
  SET @bTCSLegalWarningON = 1
END
                                                          
/***************Begin variance checking - Jay ****************/                                                      
DECLARE @ThreshRecordType VARCHAR(50)                                                          
DECLARE @ThreshPreEditReadRecords int                                                          
DECLARE @ThreshVariance float                                                          
DECLARE @VarianceResult int          --- Switch to determine if Variance columns & warning should be done                                                
DECLARE @DemoRecordsRead int                                                          
                                                          
Set @VarianceResult = 0                                           
                                                          
DECLARE csrThreshChk CURSOR FAST_FORWARD FOR                                
SELECT THSUM.mapRecordType,                                                          
  THSUM.PreEditReadRecords,                                                          
  THSUM.[Variance%]                                                                            
FROM mapTCSValidationConfig THCHK                                                          
LEFT JOIN mapTCSSummaryLog THSUM                                 
 ON THSUM.mapRecordType=THCHK.mapRecordType                                 
  and THSUM.mapAuditLogID=@TCSAuditLogID                                                          
WHERE THCHK.mapRecordType IN ('02','03','04','05','06')                                                       
                                                          
--populate the cursor   
OPEN csrThreshChk
FETCH NEXT FROM csrThreshChk into @ThreshRecordType,@ThreshPreEditReadRecords, @ThreshVariance                                                          
                                                                  
WHILE @@FETCH_STATUS=0                                                          
BEGIN                                                          
                                                                            
If @ThreshRecordType = '02'                                                          
 SET @DemoRecordsRead = @ThreshPreEditReadRecords                                                          
                                                          
If @DemoRecordsRead < 10000                                                          
 If @ThreshVariance < -10                                                          
  Set @VarianceResult = 1                                                          
                                                          
If @DemoRecordsRead >= 10000                     
 If @ThreshVariance < -5                                                          
  Set @VarianceResult = 1                                                          
                                                    
FETCH NEXT FROM csrThreshChk into @ThreshRecordType, @ThreshPreEditReadRecords, @ThreshVariance                                                          
                                                          
END                                                          
CLOSE  csrThreshChk                                                          
DEALLOCATE csrThreshChk                                                    
/********* End Variance check - @VarianceResult is now 1 if the threshold was met  ***********/                 
                                                      
/**************** SET FILE CREATOR FIELDS *******************************/                                                                                
--- SELECT @TCSCustomerNumber = ISNULL(TCSCustomerNumber,''), Jay modified due to new code below
SELECT @TCSCustomerNumber = ISNULL(TCSCustomerNumber,'         '),
 @TCSCustomerName = ISNULL(LEFT(REPLACE(TCSCustomerName,' ',''),5),''),          
 @TCSVersionNumber = ISNULL(TCSVersionNumber,'')
 FROM mapTCSAuditLog WHERE mapAuditLogID= @TCSAuditLogID
 
/***********************************************************************************
Added 3/9/2021 by Jay - getting csutomer number from file name when NULL from above 
***********************************************************************************/
If @TCSCustomerNumber = '         ' 
Begin
	Set @TCSCustomerNumber = (Select SUBSTRING(OriginalFileName,(CHARINDEX('330', OriginalFileName)),9)
								FROM mapTCSAuditLog WHERE mapAuditLogID= @TCSAuditLogID)
	Set @TCSCustomerName = (Select CustomerName from mapTCSCustomerConfig
								Where CustomerNumber = @TCSCustomerNumber)

	If @TCSCustomerNumber like '%330%'
	Begin
		UPDATE mapTCSAuditLog          
			SET TCSCustomerNumber = @TCSCustomerNumber,
				TCSCustomerName = @TCSCustomerName
		WHERE mapAuditLogID = @TCSAuditLogID 
	End
End
/******* End 3/9/2021 code ******/
                  
SET @FileName = CONVERT(VARCHAR(8) ,GETDATE(),112) + @TCSCustomerName +  ' TCSPreEdit ' 
					+ ISNULL(@TCSCustomerNumber, 'Unknown') + ' ' + @TCSAuditLogID          
          
UPDATE mapFileCreator SET [FileName] = @FileName 
WHERE mapJobsId = @intJobID
	AND mapFileFormatsID = @TCSPreEditEmailFileFormatID
                                                                                           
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
	AND mapFileFormatsID = @TCSPreEditEmailFileFormatID
                                                                                           
 UPDATE mapTCSAuditLog          
 SET PreEditReport = (SELECT TOP 1 FileDirectory + [FileName] + FileNameSuffix           
 FROM mapFileCreator WHERE mapJobsId = @intJobId
	AND mapFileFormatsID = @TCSPreEditEmailFileFormatID)
 WHERE mapAuditLogID = @TCSAuditLogID                                                                   
END      
ELSE                                                                                          
BEGIN                                                                                          
 UPDATE mapFileCreator                                     
 SET ActiveFileCreatorStep = 1                                                                                          
 WHERE mapJobsId = @intJobID
 AND mapFileFormatsID = @TCSPreEditEmailFileFormatID
END                                                                                           
/*******************************END*******************************************/
                   
/********************SET EMAIL RECIPIENTS AND REPORT PASSWORD************/           
DELETE FROM mapJobsEmailTo WHERE mapJobsID =  @intJobID                                                                                
                                                                                           
EXEC sp_mapGetDBRegValue @intClientID,@intJobID,'TCSDefaultEmailNotification',@vcRegValue OUTPUT                                                                                
SET @TCSDefaultEmailNotification = @vcRegValue                                                                                           
SET @bSendEmailWhenNoError = (SELECT ISNULL(SendEmailWhenNoError,0)           
								FROM mapTCSCustomerConfig           
								WHERE CustomerNumber = @TCSCustomerNumber)                           
                                                                                          
IF (@bSendEmailWhenNoError=1 
	AND @NumberErrors=0) 
	OR (@NumberErrors>0) 
	OR (@VarianceResult=1 
			AND @NumberErrors=0)                                                                                       

/********************SET EMAIL RECIPIENTS************/  
BEGIN                                                                                          
 SET @TCSCustomerEmailToInternal = (SELECT InternalEmailAddress           
 FROM mapTCSCustomerConfig           
 WHERE CustomerNumber = @TCSCustomerNumber)                                                                             

IF ( (@strDisplayName LIKE '%PROD%') OR (@strDisplayName LIKE '%RT%') )                         
BEGIN 
	IF(@bTCSLegalWarningON = 1)
	BEGIN
		SET @TCSCustomerEmailToExternal = ''
		SET @TCSCustomerEmailToInternal = 'TICTEAM@unum.com' 
	END
	ELSE
	BEGIN
		IF (@strDisplayName LIKE '%PROD%')                         
			BEGIN                                                                                    
				SET @TCSCustomerEmailToExternal= (SELECT ExternalEmailAddress 
													FROM mapTCSCustomerConfig 
													WHERE CustomerNumber = @TCSCustomerNumber 
														AND SendExtEmails=1)                                                                                          
			END 
	END
END

--- Jay added 3/15/2021 - this will direct emails to TICTeam when the number isn't in TCSCustomerConfig
If (@strDisplayName LIKE '%PROD%') OR (@strDisplayName LIKE '%RT%')
	AND @TCSCustomerEmailToInternal is NULL
Begin
	Set @TCSCustomerEmailToInternal = 'TICTeam@unum.com'
END
                                                                                       
INSERT INTO mapJobsEmailTo (mapJobsID,eeEmailTypesID,EmailAddress,Active)                                                                 
SELECT DISTINCT @intJobID,
				CASE 
					WHEN ISNULL(@NumberErrors,0) = 0 THEN 1 
					ELSE 6 
				END,*,1 FROM dbo.[Split] (@TCSDefaultEmailNotification,';')                                                                                          
	UNION                                        
SELECT DISTINCT @intJobID,
				CASE 
					WHEN ISNULL(@NumberErrors,0) = 0 THEN 1 
					ELSE 6 
				END,*,1 FROM dbo.[Split] (@TCSCustomerEmailToInternal,';')                                                                     
	UNION                                                                               
SELECT DISTINCT @intJobID,
				CASE 
					WHEN ISNULL(@NumberErrors,0) = 0 THEN 1 
					ELSE 6 END,*,1 FROM dbo.[Split] (@TCSCustomerEmailToExternal,';')                                                                                          
				END                                                                            
/*****************************END*********************************************/
                                                                                           
/********************SET EMAIL SUBJECT******************************/
SELECT @PreEditResult = TCSAUDIT.PreEditResult,                           
		@Status = 
			CASE 
				WHEN TCSAUDIT.PreEditResult=1 THEN 'Success. File will load' 
					+ CASE 
						WHEN @NumberErrors>0 THEN ' with exceptions' 
						ELSE '' 
					END 
				ELSE 'Fatal Error. File will not load' 
			END,                              
		@TCSCustomerNumber = TCSAUDIT.TCSCustomerNumber,                                                                                                                                 
		@TCSCustomerName = REPLACE(CUS.CustomerName, '  ', ''),
---		@TCSCustomerName = REPLACE(REPLACE(CUS.CustomerName, CHAR(13), ''), CHAR(10), ''),
		@TCSExtractDate = TCSAUDIT.ExtractDate,                                                                                                                
		@ArchiveFileName = TCSAUDIT.ArchiveFileName,                                                                                                                   
		@TotalNumberEmployees = TCSAUDIT.TotalNumberEmployees,                                                                                                                
		@EmployeesPassed = CASE 
							WHEN TCSAUDIT.PreEditResult=1 THEN TCSAUDIT.NumberEmployeesByPassed  
							ELSE  TCSAUDIT.TotalNumberEmployees 
						END                                 
FROM mapTCSAuditLog  TCSAUDIT                                                                                                    
	LEFT JOIN mapTCSCustomerConfig CUS 
		ON CUS.CustomerNumber = TCSAUDIT.TCSCustomerNumber                                                                            
WHERE TCSAUDIT.mapAuditLogID=@TCSAuditLogID           
                                                                                
SET @EmailSubject = ISNULL(@TCSCustomerName,'Unknown Customer') + ' ' + ISNULL(@Status,'FAIL')

If @NumberErrors>0
 BEGIN
	SET @EmailSubject =  @EmailSubject + ' EncryptMe'
 End
/*****************************END*********************************************/

/* 09/25/2013 - Start of language when sending to External contacts - Code added by Jay Buckley */                     
/* Code below commented out 7/10/2019 by Jay see above comment */
---IF LEN(@TCSCustomerEmailToExternal)>0 and @TCSCustomerEmailToExternal <> ''                      
--- Begin                    
---     SET @EmailSubject =  @EmailSubject + ' EncryptMe'                    
--- End
/********************SET EMAIL BODY******************************/              
Set @EmailBody=''                            
 
IF @bTCSLegalWarningON = 1
Begin
  SET @EmailBody=@EmailBody + '<span style=''font-size:16.0pt;font-family:"Verdana","sans-serif"''>A file was '
  SET @EmailBody=@EmailBody + 'received in the TCS FTP folder containing data that is not a TCS Formatted file. '
  SET @EmailBody=@EmailBody + 'This file may contain vital customer data or other personal information that has '
  SET @EmailBody=@EmailBody + 'been posted  to the wrong FTP folder.&nbsp; Immediate action should be by the '
  SET @EmailBody=@EmailBody + 'assigned Telephonic Consultant.<o:p></o:p></span></p><br><br>'
  PRINT (@EmailBody)              
End  

/* Message when the file contains errors */           
IF LEN(@TCSCustomerEmailToExternal)>0 
	and @TCSCustomerEmailToExternal <> '' 
	AND @NumberErrors>0 
	AND @bTCSLegalWarningON = 0         
Begin                            
  SET @EmailBody=@EmailBody + '<html><body>Dear Unum Customer,<br>'                            
  SET @EmailBody=@Emailbody + '<br>Below is a summary of your most recent eligibility file sent to Unum for the '
  SET @EmailBody=@Emailbody + 'purpose of Disability, Leave and/or Group Wellness Benefit administration. You are '
  SET @EmailBody=@Emailbody + 'receiving this report as there are records on your file that we were not able to '
  SET @EmailBody=@Emailbody + 'load into our system. The error descriptions are summarized below and are outlined '
  SET @EmailBody=@Emailbody + 'in more detail on the attached Excel document. Please make necessary corrections to '
  SET @EmailBody=@Emailbody + 'your next file. Should you have any questions, please contact your Unum Client Manager.'                  
  SET @EmailBody=@EmailBody + '<br><br>'
  SET @EmailBody=@EmailBody + 'Note: Some errors may be present if account structure changes have been made to the '
  SET @EmailBody=@EmailBody + 'file, but Unum has not completed its system updates. '
  SET @EmailBody=@EmailBody + '<span style=''color:red''><u>'
  SET @EmailBody=@EmailBody + 'If you have made changes to your account structure or have questions on this automated '
  SET @EmailBody=@EmailBody + 'error report, contact your your Client Manager. Please do not respond to this '
  SET @EmailBody=@EmailBody + 'automated email.'
  SET @EmailBody=@EmailBody + '</span></u><br><br>'
End            
                        
/* Message when no errors or varience but the pre-edit was requested when no errors */        
IF LEN(@TCSCustomerEmailToExternal) > 0
	AND @TCSCustomerEmailToExternal <> ''
	AND @NumberErrors = 0
	AND @VarianceResult <> 1
	AND @bTCSLegalWarningON = 0
Begin                            
  SET @EmailBody=@EmailBody + '<html><body>Dear Unum Customer,<br>'                            
  SET @EmailBody=@Emailbody + '<br>Per your request, you are receiving this email as notification that your Unum '                
  SET @EmailBody=@EmailBody + 'eligibility file has loaded successfully. No action is needed at this time. Should '                  
  SET @EmailBody=@EmailBody + 'you have any questions regarding this notification, please contact your Unum Client '                  
  SET @EmailBody=@EmailBody + 'Manager.<br>'                  
  SET @EmailBody=@EmailBody + '<br><br>'                  
End        
        
/* Message when no errors but there is a vairance */        
IF LEN(@TCSCustomerEmailToExternal) > 0
	AND @TCSCustomerEmailToExternal <> ''
	AND @NumberErrors = 0
	AND @VarianceResult = 1
	AND @bTCSLegalWarningON = 0
Begin                            
  SET @EmailBody=@EmailBody + '<html><body>Dear Unum Customer,<br>'                            
  SET @EmailBody=@Emailbody + '<br>Per your request, you are receiving this email as notification that your Unum '        
  SET @EmailBody=@EmailBody + 'eligibility file has loaded successfully. Please note that your eligibility file '        
  SET @EmailBody=@EmailBody + 'did load successfully, however, we noticed a significant variance in the number of '
  SET @EmailBody=@EmailBody + 'records, noted below, from your last file. Please research and correct your next file, '
  SET @EmailBody=@EmailBody + 'if necessary. Should you have any questions regarding this notification, please '
  SET @EmailBody=@EmailBody + 'contact your Unum Client Manager.<br><br><br>'        
End                                      
                            
SET @EmailBody=@EmailBody + '<html><body style=''font-size:9.0pt;font-family:Verdana;''>'
SET @EmailBody=@EmailBody + '<b><p align=center style=''text-align:center''><span style=''font-size:13.0pt;''>'
SET @EmailBody=@EmailBody + 'TELEPHONIC ELIGIBILITY FILE FEED</span>'
SET @EmailBody=@EmailBody + '<br><span style=''font-size:13.0pt;''>TCS Pre-Edit Report</span>'
                                                                                                        
If (@NumberErrors > 0)
BEGIN
	SET @EmailBody=@EmailBody + '<br><span style=''font-size:11.0pt;''>(see attached– may be multiple tabs)</span>'
END

SET @EmailBody=@EmailBody + '</b><table border=1  style=''background:#EEECE1;border-collapse:collapse;border:none;font-size:10.0pt;font-family:Verdana;''>'
SET @EmailBody=@EmailBody + '<tr><td style=''border:none''> <p><b>Customer Name: </b></p> </td>'  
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

SELECT Case When Product = '0824' Then 1 When Product = '0822' Then 2 When Product = '0825' Then 3 END as ProdRank, 
		Product, 
		Policy 
into #tmpProd
FROM DataIOTCSValidationCoverage
WHERE mapJobID = @intJobID
	AND Product IN ('0822', '0824', '0825')

Declare @PolicyNumber varchar(20)
Set @PolicyNumber = NULL
Set @PolicyNumber = (Select top(1) Policy from  #tmpProd Where ProdRank = 1)
If @PolicyNumber is NULL
BEGIN
	Set @PolicyNumber = (Select top(1) Policy from  #tmpProd Where ProdRank = 2)
END
If @PolicyNumber is NULL
BEGIN
	Set @PolicyNumber = (Select top(1) Policy from  #tmpProd Where ProdRank = 3)
END

If @PolicyNumber is NOT NULL
Begin
	SET @EmailBody=@EmailBody + '<tr><td style=''border:none''><p><b>For Internal Unum</b></p></td>'
	SET @EmailBody=@EmailBody + '<tr><td style=''border:none''> <p><b>tracking purposes:</b></p></td>'
	SET @EmailBody=@EmailBody + '<td style=''border:none''><p>'
	SET @EmailBody=@EmailBody + @PolicyNumber
END

IF (@TCSVersionNumber = '')
BEGIN
	SET @EmailBody=@EmailBody + '</p></tr></p>'
END
ELSE
BEGIN
	SET @EmailBody=@EmailBody + '</p></tr>'  
	SET @EmailBody=@EmailBody + '<tr><td style=''border:none''><p><b>Customer File Version:   </b></p>'                                                                                                                    
	SET @EmailBody=@EmailBody + '</td><td style=''border:none''><p>'                                                                                                                                
	SET @EmailBody=@EmailBody + ISNULL(@TCSVersionNumber,'Unknown')                                                  
	SET @EmailBody=@EmailBody + '</p></tr></p>'                                                                                                                               
END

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
                                                                                            
IF (@PreEditResult = 1)
BEGIN
	SET @EmailBody=@EmailBody + '</td><td style=''border:none;color:Green;''><p><b>'
END
ELSE
BEGIN
	SET @EmailBody=@EmailBody + '</td><td style=''border:none;color:red;''><p><b>'
END

SET @EmailBody=@EmailBody + @Status
SET @EmailBody=@EmailBody + '</b></p></tr></TABLE>'

/* Display Record Summary Counts */
SET @EmailBody=@EmailBody + '<p><b>RECORD SUMMARY:</b></p>'

IF @VarianceResult <> 1
Begin
  SET @EmailBody=@EmailBody + '<table border=1 style=''width:45%;border-collapse:collapse;border:none;font-size:9.0pt;font-family:Verdana;''>'
  SET @EmailBody=@EmailBody + '<tr><td style=''width:25%;border-top:solid windowtext 1.0pt;border-left:none;border-bottom:none;border-right:none;background:#8DB3E2;''>'
  SET @EmailBody=@EmailBody + '<p><b>Record Type  </b></p></td>'                                                     
  SET @EmailBody=@EmailBody + '<td style=''width:15%;border-left:none;border-top:solid windowtext 1.0pt;border-bottom:none;border-right:none;background:#8DB3E2;''><p align=center><b>Records Received  </b></p></td>'
  SET @EmailBody=@EmailBody + '<td style=''width:15%;border-left:none;border-top:solid windowtext 1.0pt;border-right:none;border-bottom:none;background:#8DB3E2;''><p align=center><b>Records ByPassed  </b></p></td>'
  SET @EmailBody=@EmailBody + '<td style=''width:15%;border-left:none;border-top:solid windowtext 1.0pt;border-right:none;border-bottom:none;background:#8DB3E2;''><p align=center><b>Records Written   </b></p></td></tr>'
  End                                                          
                                                              
If @VarianceResult = 1          
 Begin                                                          
  SET @EmailBody=@EmailBody + '<table border=1 style=''width:58%;border-collapse:collapse;border:none;font-size:9.0pt;font-family:Verdana;''>'                                                                                                      
  SET @EmailBody=@EmailBody + '<tr><td style=''width:25%;border-top:solid windowtext 1.0pt;border-left:none;border-bottom:none;border-right:none;background:#8DB3E2;''>'                                                                                       
  SET @EmailBody=@EmailBody + '<p><b>Record Type  </b></p></td>'                      
  SET @EmailBody=@EmailBody + '<td style=''width:15%;border-left:none;border-top:solid windowtext 1.0pt;border-bottom:none;border-right:none;background:#8DB3E2;''><p align=center><b>Records Received  </b></p></td>'                                         
  SET @EmailBody=@EmailBody + '<td style=''width:15%;border-left:none;border-top:solid windowtext 1.0pt;border-right:none;border-bottom:none;background:#8DB3E2;''><p align=center><b>Records ByPassed  </b></p></td>'          
  SET @EmailBody=@EmailBody + '<td style=''width:15%;border-left:none;border-top:solid windowtext 1.0pt;border-right:none;border-bottom:none;background:#8DB3E2;''><p align=center><b>Records Written   </b></p></td>'          
  SET @EmailBody=@EmailBody + '<td style=''width:15%;border-left:none;border-top:solid windowtext 1.0pt;border-right:none;border-bottom:none;background:#FF0000;''><p align=center><b>Prior Records Received   </b></p></td>'                                  
  SET @EmailBody=@EmailBody + '<td style=''width:14%;border-left:none;border-top:solid windowtext 1.0pt;border-right:none;border-bottom:none;background:#FF0000;''><p align=center><b>Record Variance</b></p></td></tr>'                                       
 End                                                  
                                                                              
DECLARE @SummaryRecordType VARCHAR(50)                                                                                                          
DECLARE @RecordsRead VARCHAR(50)                                                                                                   
DECLARE @RecordsByPassed VARCHAR(50)                                                                                                          
DECLARE @RecordsWritten VARCHAR(50)                                                                                         
DECLARE @PreviousRecordsRead VARCHAR(50)
 DECLARE @VarianceDiff VARCHAR(50)
                                                                 
/* Use a cursor to get the list of Summary Records*/                                                                                                          
DECLARE csrSummaryList CURSOR FAST_FORWARD FOR
SELECT CFG.mapRecordType + ' - ' + CFG.RecordName AS 'RecordType',
		SUMM.PreEditReadRecords,
		SUMM.PreEditReadRecords-SUMM.PreEditWrittenRecords AS 'NumberByPassed',
		SUMM.PreEditWrittenRecords,
		SUMM.PreviousPreEditReadRecords,
		SUMM.PreEditReadRecords-SUMM.PreviousPreEditReadRecords AS 'VarianceDiff'
FROM mapTCSValidationConfig CFG
	LEFT JOIN mapTCSSummaryLog SUMM
		ON SUMM.mapRecordType=CFG.mapRecordType
			and SUMM.mapAuditLogID=@TCSAuditLogID
WHERE CFG.mapRecordType IN ('02','03','04','05','06')                                                                    
                                                                                           
/* Populate the cursor */
OPEN csrSummaryList
FETCH NEXT
FROM csrSummaryList 
into @SummaryRecordType,@RecordsRead,@RecordsByPassed,@RecordsWritten, @PreviousRecordsRead, @VarianceDiff                                                                  
WHILE @@FETCH_STATUS=0                                                                                                                                      

BEGIN                                                                                                                                     
IF (@PreEditResult <> 1)
BEGIN
	SET @RecordsWritten = 0
END
                                                                            
SET @EmailBody=@EmailBody + '<tr>'
SET @EmailBody=@EmailBody + '<td style=''border:none;''>' +ISNULL(@SummaryRecordType,'') + '</td>'
SET @EmailBody=@EmailBody + '<td style=''border:none;''><p align=center> ' +  ISNULL(@RecordsRead,'0') +  '</p></td>'
SET @EmailBody=@EmailBody + '<td style=''border:none;''><p align=center> ' + ISNULL(@RecordsByPassed,'0') + '</p></td>'
SET @EmailBody=@EmailBody + '<td style=''border:none;''><p align=center> ' + ISNULL(@RecordsWritten,'0') + '</p></td>'

If @VarianceResult = 1
Begin
	If ISNULL(@VarianceDiff,'0') < 0
	Begin
		SET @EmailBody = @EmailBody  + '<td style=''border:none;color:Red;''><b><p align=center> '
						+ ISNULL(@PreviousRecordsRead,'0') + '</b></p></td>'
		SET @EmailBody = @EmailBody + '<td style=''border:none;color:Red;''><b><p align=center> '
						+ ISNULL(@VarianceDiff,'0') + '</b></p></td>'
    End
	Else
	Begin
		SET @EmailBody = @EmailBody  + '<td style=''border:none;''><p align=center> '
						+ ISNULL(@PreviousRecordsRead,'0') + '</p></td>'
		SET @EmailBody = @EmailBody  + '<td style=''border:none;''><p align=center> '
						+ ISNULL(@VarianceDiff,'0') + '</p></td>'
     End
End

SET @EmailBody=@EmailBody + '</tr>'

FETCH NEXT 
FROM csrSummaryList 
into @SummaryRecordType,@RecordsRead,@RecordsByPassed,@RecordsWritten, @PreviousRecordsRead, @VarianceDiff                                                                  
END
CLOSE csrSummaryList
DEALLOCATE csrSummaryList
                                                                                                          
SET @EmailBody=@EmailBody + '<tr>'                                                                      
SET @EmailBody=@EmailBody + '<td style=''border:none;border-bottom:solid windowtext 1.0pt''></td>'                                                                                  
SET @EmailBody=@EmailBody + '<td style=''border:none;border-bottom:solid windowtext 1.0pt''></td>'                                                                                  
SET @EmailBody=@EmailBody + '<td style=''border:none;border-bottom:solid windowtext 1.0pt''></td>'                                                                                  
SET @EmailBody=@EmailBody + '<td style=''border:none;border-bottom:solid windowtext 1.0pt''></td>'                                 

--- Jay 06/26/2020 look at combining these If statements into one
If @VarianceResult = 1                                                          
Begin                                              
	SET @EmailBody=@EmailBody + '<td style=''border:none;border-bottom:solid windowtext 1.0pt''></td>' --- Jay add                                                                                  
End                                               
If @VarianceResult = 1                                                          
Begin                                              
	SET @EmailBody=@EmailBody + '<td style=''border:none;border-bottom:solid windowtext 1.0pt''></td>' --- Jay add                                                                                  
End                                              

SET @EmailBody=@EmailBody + '</tr>'                                                                                               
SET @EmailBody=@EmailBody + '</table>'                                                                            
                                                                       
If @VarianceResult = 1                                   
Begin                     
	SET @EmailBody=@Emailbody + '<b style=''color:red;''>** Warning: There were significantly less records '
	SET @EmailBody=@Emailbody + 'received on this file than were on the previous file</b><b><br style='';''>If '
	SET @EmailBody=@Emailbody + 'these counts are not in line with what was intended to be sent, please correct '
	SET @EmailBody=@Emailbody + 'and send a new file feed</b>'                                        
 End                                        
                                                                           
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
    
    /* New Temp table to reomove dates from the message on rules 1007, 1035, 1041, 1051, 1052, 1107, 1108 AND 1109 */
	SELECT *
		INTO #TMPErrorLog
	FROM mapTCSErrorLog

	UPDATE #TMPT
			SET ErrorDescription = JDC.Field5
	FROM #TMPErrorLog #TMPT
		INNER JOIN mapJobDataConfig JDC
			ON JDC.mapJobID = @intJobID
				AND JDC.mapJobDataConfigDetailID = 337
				AND JDC.Field1 = #TMPT.RuleNumber
	WHERE JDC.Field5 IS NOT NULL
		                                                                                                                            
	/* Do the cursor to get the list of errors */                                                                 
	DECLARE csrErrorList CURSOR FAST_FORWARD FOR                                                                                                                                  
	SELECT                                                                                                               
		CASE (ERR.Severity) 
			WHEN 1 THEN 'Fatal' 
			WHEN 2 THEN 'ByPass' 
			WHEN 3 THEN 'Warning'
		END,                                               
		(ERR.ErrorDescription) + '  ' ,                
		ISNULL(CFG.MapRecordType + ' - ' + CFG.RecordName + ' ' ,
			CASE 
				WHEN ERR.Severity<>1 then 'UnKnown ' 
				else '' END) AS 'RecordType',                                                                                                                     
		COUNT(*)                                                                                                                     
---	FROM mapTCSErrorLog ERR
	FROM #TMPErrorLog ERR
		LEFT JOIN mapTCSValidationConfig CFG 
			ON CFG.mapRecordType = ERR.mapRecordType                                                    
	WHERE ERR.mapAuditLogID=@TCSAuditLogID                               
	GROUP BY ERR.SEVERITY, ERR.ERRORDESCRIPTION,CFG.RecordName,CFG.MapRecordType                                                                                                  
	ORDER BY ERR.Severity,CFG.RecordName ,ERR.ErrorDescription,CFG.MapRecordType                                                                                                                   
                                                                                                                                  
	OPEN csrErrorList    --populate the cursor                                                                                                                                      
	FETCH NEXT FROM csrErrorList into @Severity,@ErrDescription,@RecordType,@Count   --return row from result set                                                                                                   
	WHILE @@FETCH_STATUS=0                                                                                    
	BEGIN                                                                                    
                                                                                             
	If (@Severity='Fatal')                   
	BEGIN                                                                                                   
		SET @EmailBody=@EmailBody + '<b><tr><td style=''border:none;color:red;''>' + @Severity                                                                                                      
		SET @EmailBody=@EmailBody + '</td><td style=''border:none;color:red;''>' + @RecordType                                              
		SET @EmailBody=@EmailBody + '</td><td style=''border:none;color:red;''>' + @ErrDescription                                              
		SET @EmailBody=@EmailBody + '</td><td style=''border:none;color:red;''><p align=center>' 
								+ CAST(ISNULL(@Count,0) AS VARCHAR) + '</p></td></tr></b>'                                                                           
	END                                                                                 
	ELSE                                                                                                    
	BEGIN                                                                
		SET @EmailBody=@EmailBody + '<tr><td style=''border:none;''>' + @Severity                                                                                                       
		SET @EmailBody=@EmailBody + '</td><td style=''border:none;''>' + @RecordType                                                                                                     
		SET @EmailBody=@EmailBody + '</td><td style=''border:none;''>' + @ErrDescription                                                                                                     
		SET @EmailBody=@EmailBody + '</td><td style=''border:none;''><p align=center>' 
								+ CAST(ISNULL(@Count,0) AS VARCHAR) + '</p></td></tr>'                                                                                                                        
	END                                          
                   
	IF (@Severity='ByPass')
	begin
		SET @ByPassExists=1                                                                                       
    end
	                                                                                                                                                               
	FETCH NEXT FROM csrErrorList into @Severity,@ErrDescription,@RecordType,@Count                                                                                                                                 
	END                                                                                                                                      
	CLOSE  csrErrorList                                      
	DEALLOCATE csrErrorList                                                                                                                                 
                                                                                                        
	SET @EmailBody=@EmailBody + '<tr><td style=''border:none;border-bottom:solid windowtext 1.0pt''> </td>'                                                                  
	SET @EmailBody=@EmailBody + '<td style=''border:none;border-bottom:solid windowtext 1.0pt''></td>'                                                                 
	SET @EmailBody=@EmailBody + '<td style=''border:none;border-bottom:solid windowtext 1.0pt''></td>'                                                                                                    
	SET @EmailBody=@EmailBody + '<td style=''border:none;border-bottom:solid windowtext 1.0pt''></td></tr>'                                                                                                      
	SET @EmailBody=@EmailBody + '</table>'                                                                                                             
                                                                                                
	IF (@ByPassExists=1)
	begin
		SET @EmailBody=@EmailBody +'<b> ** ByPass: ALL Records for the EEID will be removed</b>'
	end

	IF EXISTS (SELECT RuleNumber FROM mapTCSErrorLog WHERE RuleNumber = '1916')
	BEGIN
		SET @EmailBody=@EmailBody + '<p><p><b> ** Invalid ASCII character information can be found using the '
		SET @EmailBody=@EmailBody + 'Excel spreadsheet. The “?” represents the location in the employee’s '
		SET @EmailBody=@EmailBody + 'record where the invalid character was found.</b>'
	END
END
                                                                                       
--Include the External Email Addresses in the Email               
DECLARE @ExternalEmailAddress Varchar(500)                                                                                   
SET @TCSCustomerEmailToExternal = (SELECT ExternalEmailAddress 
									FROM mapTCSCustomerConfig 
									WHERE CustomerNumber = @TCSCustomerNumber 
										AND ISNULL(SendExtEmails,'0')=0)                                                                                      
IF(@bTCSLegalWarningON = 1)
BEGIN
	SET @TCSCustomerEmailToExternal = ''
END

IF LEN(@TCSCustomerEmailToExternal)>0                                                                                  
BEGIN                                                                                  
	SET @EmailBody=@EmailBody +'<p><b> EXTERNAL EMAIL ADDRESSES: </b></p>'                                                    
	DECLARE csExternalMailList CURSOR FAST_FORWARD FOR                                                                                                                                  
	SELECT * 
	FROM dbo.[Split] (@TCSCustomerEmailToExternal,';')                                                                                         
	OPEN csExternalMailList    --populate the cursor                                                                                                                                      
	FETCH NEXT 
	FROM csExternalMailList 
	INTO @ExternalEmailAddress     --return row from result set                                                                                                                                  
	WHILE @@FETCH_STATUS=0                                                                                                                                      
		BEGIN                                                          
			SET @EmailBody=@EmailBody +'<b> ' + @ExternalEmailAddress + '</b><br>'                                                                                     
			FETCH NEXT FROM csExternalMailList INTO @ExternalEmailAddress                                                       
		END                                                                                                                                      
	CLOSE  csExternalMailList                                                                                                                                      
	DEALLOCATE csExternalMailList                                                                                         
END                    
                                                                                   
SET @EmailBody=@EmailBody + '</body></html>'                                                       
                                                                                                                  
UPDATE mapJobsEmailBody                                                                                   
	SET Content = @EmailBody                               
WHERE emailBodyID IN (SELECT emailBodyID 
						FROM mapJobsEmailBodySubjectToMappings 
						WHERE mapJobsId=@intJobID)                                                                                                                                
	
UPDATE mapJobsEmailSubject                                                       
	SET Content = @EmailSubject                                                                                      
WHERE emailSubjectID IN (SELECT emailSubjectID 
							FROM mapJobsEmailBodySubjectToMappings 
							WHERE mapJobsId=@intJobID)                                                                                      
/*****************************END*********************************************/                                                                             
/*****************************************************************************
	New code to add the Rule # to the message for ACPT and DEV
******************************************************************************/
IF ( (@strDisplayName LIKE '%ACPT%') OR (@strDisplayName LIKE '%DEV%') )                         
BEGIN 

	Update mapTCSErrorLog
		Set ErrorDescription = RuleNumber + ' ' + ErrorDescription

END
                                                 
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