create procedure stage.sp_TCSConfigureEmailSettings_V2  
/*                                                                                                                                      
Purpose:  This proc will set the email parameters for the PreEdit Report.                                                                                                                                 
Returns:    None                                                                                                                                      
Authors:  G FINN 09/17/2012                                                                                                                                   
History:                                                                                
                                                                              
G Finn 12/07/2012 Modified to remove CAPS on Email Subject/Status Line as requested by Rich Lappin                                                                       
                                                                      
J Buckley 01/22/2013 Modified to add threshold checking to email                                              
         remove check for enviroment to eliminate use of Intenral emails                                              
         remove CAPS on Email Error Summary                                                                      
                                 
J Buckley 09/25/2013 modified to add wording when the email will be sent to external email addresses.                
   One set for when there are errors and another if the email is generated even though there are no error                        
  
R Collins 01/18/2016 - QC #204958

R Collins 03/16/2016 - QC #204958 - Revision #2
    
    "TCS Legal Warning"

    Logic Change requested by Kate Miller and Legal to help prevent user error from exposing PI data
    
    When BOTH conditions #1 and #2 are met, execute Logic steps #1 and #2
    
    Condition #1
    Error: 
     Severity: Warning  Record Type: UnKnown (Description: Unknown Record Type. This row will be ignored)
     
    Condition #2 
    TCS Pre-edit report shows Total Number of Employees = 0
    
    
    Logic Steps
    
    #1 - Remove all EXTERNAL email addresses from the pre-edit report email
        
    #2 - Modify the Body of the email between the Subject Line and the Telephonic Eligibility Feed referred to as CUSTOMER MESSAGE as below
    
    CHANGE CUSTOMER MESSAGE FROM
    
    Dear Unum Customer,

    Per your request, you are receiving this email as notification that your Unum eligibility file has loaded successfully. 
    Please note that your eligibility file did load successfully, however, we noticed a significant variance in the number of records, 
    noted below, from your last file. Please research and correct your next file, if necessary. Should you have any questions 
    regarding this notification, please contact your Unum Operational Consultant or Client Manager.
    
    
    CUSTOMER MESSAGE NOW READS (QC #204958 - Revision #2)
    
    A file was received in the TCS FTP folder containing data that is not a TCS formatted file. This file may 
    contain vital customer data or other personal information that has been posted to the wrong FTP folder.  
    Immediate action should be taken by the assigned Telephonic Consultant. 
        
    This pre-edit reeport under conditions 1 and 2 above WILL NOT be sent externally per Logic #1 modification
    
    per QC #204958 - Revision #2
    now only be send to DL NCG TIC 
    
    #3 - Replace email from Internal sources TO DL NCG TIC
    
    per QC #204958 - Revision #3
    now only be send to TICTEAM@UNUM.COM
    
    #3 - Replace email from Internal sources TO TICTEAM@UNUM.COM

S.Powell  03/30/17.  QC 207293 - Add Version to the email body if exists. 

Jay Buckley 5/21/2019 ICE project adding and condition for mapFileCreator to only update ID 1881
						Also turning off FileCreator steps for any non 1881 FileFormats ID

Jay Buckley 7/1/2019 ICE project - updated Legal warning to check for Severity of 2 and NULL number of EEs
  
                                                                                                         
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
                                                           
SET @NumberErrors = ISNULL((SELECT COUNT(*) FROM mapTCSErrorLog WHERE mapJobID=@intJobID) ,0)       
                                                                                       

--- Temporary code by Jay 06/25/2020 for EVE rewrite testing wording changes.
	Set	@strDisplayName	= '	Production Mapper'															  




/* 

  QC #204958

  Check for Conditions #1 and #2 and if both present 
  
  Set @bTCSLegalWarningON = 1
  
  Each of the following boolean variables holds the true/false values of conditions #1 and #2
  
  @bTCSLegalWarningCondition1  -  Error Severity: Warning  Record Type: UnKnown
  @bTCSLegalWarningCondition2  -  Total Number of Employees = 0
  
  We will assume all conditions false until confirmed true

*/

-- NEW Variable declarations
DECLARE @bTCSLegalWarningON BIT = 0
DECLARE @bTCSLegalWarningCondition1 BIT = 0                                                                                         
DECLARE @bTCSLegalWarningCondition2 BIT = 0

/* 

   Condition #1 - Error Severity: Warning  Record Type: UnKnown
   
*/
IF(EXISTS
     (
       SELECT COUNT(*)                                                                  
       FROM mapTCSErrorLog ERR                                                       
         LEFT JOIN mapTCSValidationConfig CFG ON CFG.mapRecordType = ERR.mapRecordType                                                    
       WHERE ERR.mapAuditLogID=@TCSAuditLogID                               
       GROUP BY ERR.SEVERITY, ERR.ERRORDESCRIPTION,CFG.RecordName,CFG.MapRecordType
		Having ERR.SEVERITY = 2
       ---Having ERR.Severity = 3 Jay 7/1/19 
       AND CFG.mapRecordType IS NULL 
       AND cfg.RecordName IS NULL
     ) 
  )
BEGIN
  SET @bTCSLegalWarningCondition1 = 1
END


/* 

   Condition #2 - Total Number of Employees
   
*/


SELECT                                                                                              
 @TotalNumberEmployees = TCSAUDIT.TotalNumberEmployees
FROM mapTCSAuditLog  TCSAUDIT                                                                                                    
  LEFT JOIN mapTCSCustomerConfig CUS ON CUS.CustomerNumber =TCSAUDIT.TCSCustomerNumber                                                                            
WHERE TCSAUDIT.mapAuditLogID=@TCSAuditLogID  



---IF(@TotalNumberEmployees = 0)
IF(@TotalNumberEmployees IS NULL)	--- Jay 7/1/2019
BEGIN
  SET @bTCSLegalWarningCondition2 = 1
END


IF( (@bTCSLegalWarningCondition1 = 1) AND (@bTCSLegalWarningCondition2 = 1) )
BEGIN
  SET @bTCSLegalWarningON = 1
END



/* 

  END LOGIC FOR QC #204958

*/


                                                          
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
                                                          
OPEN csrThreshChk    --populate the cursor                                                          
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
SELECT @TCSCustomerNumber = ISNULL(TCSCustomerNumber,''),          
 @TCSCustomerName = ISNULL(LEFT(REPLACE(TCSCustomerName,' ',''),5),''),          
 @TCSVersionNumber = ISNULL(TCSVersionNumber,'')
 FROM mapTCSAuditLog WHERE mapAuditLogID= @TCSAuditLogID      
                                                                             
                  
SET @FileName = CONVERT(VARCHAR(8) ,GETDATE(),112) + @TCSCustomerName +           
 ' TCSPreEdit ' + ISNULL(@TCSCustomerNumber, 'Unknown') + ' ' + @TCSAuditLogID          
          
UPDATE mapFileCreator SET [FileName] = @FileName WHERE mapJobsId = @intJobID
						AND mapFileFormatsID = 1881		--- JayBuckley 5/21/19                                                                    
                                                                                           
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
	AND mapFileFormatsID = 1881		--- JayBuckley 5/21/19                                                                         
                                                                                           
 UPDATE mapTCSAuditLog          
 SET PreEditReport = (SELECT TOP 1 FileDirectory + [FileName] + FileNameSuffix           
 FROM mapFileCreator WHERE mapJobsId = @intJobId
	AND mapFileFormatsID = 1881)		--- JayBuckley 5/21/19)
 WHERE mapAuditLogID = @TCSAuditLogID                                                                   
END      
ELSE                                                                                          
BEGIN                                                                                          
 UPDATE mapFileCreator                                     
 SET ActiveFileCreatorStep = 1                                                                                          
 WHERE mapJobsId = @intJobID
 AND mapFileFormatsID = 1881		--- JayBuckley 5/21/19                                                              
END                                                                                           
/*******************************END*******************************************/
                   
 /********************SET EMAIL RECIPIENTS AND REPORT PASSWORD************/           
DELETE FROM mapJobsEmailTo WHERE mapJobsID =  @intJobID                                                                                
                                                                                           
EXEC sp_mapGetDBRegValue @intClientID,@intJobID,'TCSDefaultEmailNotification',@vcRegValue OUTPUT                                                                                
SET  @TCSDefaultEmailNotification = @vcRegValue                                                                                           
SET @bSendEmailWhenNoError =           
 (SELECT ISNULL(SendEmailWhenNoError,0)           
 FROM mapTCSCustomerConfig           
 WHERE CustomerNumber = @TCSCustomerNumber)                           
                                                                                          
IF (@bSendEmailWhenNoError=1 AND @NumberErrors=0) OR (@NumberErrors>0) OR (@VarianceResult=1 AND @NumberErrors=0)                                                                                       
BEGIN                                                                                          
 SET @TCSCustomerEmailToInternal = (SELECT InternalEmailAddress           
 FROM mapTCSCustomerConfig           
 WHERE CustomerNumber = @TCSCustomerNumber)                                                                             

 -- QC #204958
 -- TCS Legal Warning
 -- Do not send this email to External Addresses when TCS Legal Warning Flag is Set
IF ( (@strDisplayName LIKE '%PROD%') OR (@strDisplayName LIKE '%RT%') )                         
 BEGIN 
   IF(@bTCSLegalWarningON = 1)
   BEGIN
     SET @TCSCustomerEmailToExternal = ''
     -- Revision #2
     --  SET @TCSCustomerEmailToInternal = 'DLNGC@unum.com' 
     -- Revision #3
     -- Replace any internal emails with the TIC DL
     SET @TCSCustomerEmailToInternal = 'TICTEAM@unum.com' 
   END
   ELSE
   BEGIN
    IF (@strDisplayName LIKE '%PROD%')                         
     BEGIN                                                                                    
       SET @TCSCustomerEmailToExternal= (SELECT ExternalEmailAddress FROM mapTCSCustomerConfig WHERE CustomerNumber = @TCSCustomerNumber AND SendExtEmails=1)                                                                                          
     END 
   END
 END
-- QC #204958
-- TCS Legal Warning
-- Do not send this email to External Addresses when TCS Legal Warning Flag is Set 

 
 
 

                                                                                       
 INSERT INTO mapJobsEmailTo (mapJobsID,eeEmailTypesID,EmailAddress,Active)                                                                 
 SELECT DISTINCT @intJobID,CASE WHEN ISNULL(@NumberErrors,0) = 0 THEN 1 ELSE 6 END,*,1 FROM dbo.[Split] (@TCSDefaultEmailNotification,';')                                                                                          
 UNION                                        
 SELECT DISTINCT @intJobID,CASE WHEN ISNULL(@NumberErrors,0) = 0 THEN 1 ELSE 6 END,*,1 FROM dbo.[Split] (@TCSCustomerEmailToInternal,';')                                                                     
 UNION                                                                               
 SELECT DISTINCT @intJobID,CASE WHEN ISNULL(@NumberErrors,0) = 0 THEN 1 ELSE 6 END,*,1 FROM dbo.[Split] (@TCSCustomerEmailToExternal,';')                                                                                          
END                                                                            
                                                                                          
/* Below code commented out 7/10/2019 by Jay Excel willnolonger be password protected. Encryptme will be used in all regions
IF (@NumberErrors>0 AND @strDisplayName NOT LIKE '%PROD%')                                                                                          
 BEGIN                                                                                          
  UPDATE mapJobZip SET Active=1,[PassWord] =           
  LOWER(CONVERT(VARCHAR(8) ,GETDATE(),112) + @TCSCustomerName) WHERE mapJobsID = @intJobID                                                                                          
 END          
 ELSE                                                                                          
 BEGIN                                                                             
  UPDATE mapJobZip SET Active=0,[PassWord] = '' WHERE mapJobsID = @intJobID                                                                                          
 END
 ---End of commented out code 7/10/2019 Jay      */
/*****************************END*********************************************/                                                                                           
                                                                                           
/********************SET EMAIL BODY AND SUBJECT******************************/                                                      
                                                                           
SELECT                                                                                              
 @PreEditResult =  TCSAUDIT.PreEditResult,                           
 @Status = CASE WHEN TCSAUDIT.PreEditResult=1 THEN 'Success. File will load' + CASE WHEN @NumberErrors>0 THEN ' with exceptions' ELSE '' END ELSE 'Fatal Error. File will not load' END,                              
 @TCSCustomerNumber = TCSAUDIT.TCSCustomerNumber,                                                                                                                                 
 @TCSCustomerName = REPLACE(REPLACE(CUS.CustomerName, CHAR(13), ''), CHAR(10), ''),                                          
 ---@TCSCustomerName = CUS.CustomerName,   Jay switched to above statement 2/6/13                                                                                                           
 @TCSExtractDate = TCSAUDIT.ExtractDate,                                                                                                                
 @ArchiveFileName = TCSAUDIT.ArchiveFileName,                                                                                                                   
 @TotalNumberEmployees = TCSAUDIT.TotalNumberEmployees,                                                                                                                
 @EmployeesPassed   =CASE WHEN TCSAUDIT.PreEditResult=1 THEN TCSAUDIT.NumberEmployeesByPassed  ELSE  TCSAUDIT.TotalNumberEmployees END                                 
FROM mapTCSAuditLog  TCSAUDIT                                                                                                    
LEFT JOIN mapTCSCustomerConfig CUS ON CUS.CustomerNumber =TCSAUDIT.TCSCustomerNumber                                                                            
WHERE TCSAUDIT.mapAuditLogID=@TCSAuditLogID           

                                                                                
SET @EmailSubject = ISNULL(@TCSCustomerName,'Unknown Customer') + ' ' + ISNULL(@Status,'FAIL')                    
/* Added 7/10/2019 by Jay emails in all regions will generate with encryptme when there are errors */
/* Note: if this is ever changed back to only being in PROD password will need to be reactivated later on in this code */

If @NumberErrors>0
 BEGIN
	SET @EmailSubject =  @EmailSubject + ' EncryptMe'
 End

/* 09/25/2013 - Start of language when sending to External contacts - Code added by Jay Buckley */                     
/* Code below commented out 7/10/2019 ny Jay see above comment */
---IF LEN(@TCSCustomerEmailToExternal)>0 and @TCSCustomerEmailToExternal <> ''                      
--- Begin                    
---     SET @EmailSubject =  @EmailSubject + ' EncryptMe'                    
--- End
                    
Set @EmailBody=''                            

--QC #204958
/* Message when the file has TCS Legal Warning */  
IF @bTCSLegalWarningON = 1          
Begin                     
--TODO Rewrite wording 
/*      
  SET @EmailBody=@EmailBody + '<html><body>Dear Unum Customer,<br>'                            
  SET @EmailBody=@Emailbody + '<br>The file contains data that is not a TCS formatted file.  This file may   '        
  SET @EmailBody=@EmailBody + 'contain vital customer data or other personal information that has been  '                  
  SET @EmailBody=@EmailBody + 'posted to the wrong account.  Immediate action should be taken to address this issue.<br><br>'                  
  SET @EmailBody=@EmailBody + 'your Unum Operational Consultant or Client Manager.<br>'                  
  SET @EmailBody=@EmailBody + '<br><br>'  
  */
  
  /*
  SET @EmailBody=@EmailBody + '<span style=''font-size:16.0pt;font-family:"Verdana","sans-serif"''>The '
  SET @EmailBody=@EmailBody + 'file contains data that is not a TCS formatted file. This file may contain '
  SET @EmailBody=@EmailBody + 'vital customer data or other personal information that has been posted to the '
  SET @EmailBody=@EmailBody + 'wrong account.&nbsp; Immediate action should be taken to address this issue.<o:p></o:p></span></p>'
  SET @EmailBody=@EmailBody + '<br><br>'  
  */
  
  -- Revision #2
  SET @EmailBody=@EmailBody + '<span style=''font-size:16.0pt;font-family:"Verdana","sans-serif"''>A '
  SET @EmailBody=@EmailBody + 'file was received in the TCS FTP folder containing data that is not a TCS formatted file. '
  SET @EmailBody=@EmailBody + 'This file may contain vital customer data or other personal information that has been posted  '
  SET @EmailBody=@EmailBody + 'to the wrong FTP folder.&nbsp; Immediate action should be taken by the assigned Telephonic Consultant.<o:p></o:p></span></p>'
  SET @EmailBody=@EmailBody + '<br><br>'  
     
  
  PRINT (@EmailBody)              
End  

-- END QC #204958 
-- Reword warning for TCS Legal Warning

--IF (@TCSCustomerNumber = 330950999)
--	Begin
--		Set @TCSVersionNumber = '2017V0001-ADI'
--	End
--Else
--	Begin
--		Set @TCSVersionNumber = ''
--	End



/* Message when the file contains errors */           
-- QC #204958 -- Added clause for AND @bTCSLegalWarningON = 0
IF LEN(@TCSCustomerEmailToExternal)>0 and @TCSCustomerEmailToExternal <> '' AND @NumberErrors>0 AND @bTCSLegalWarningON = 0         
--IF LEN(@TCSCustomerEmailToExternal)>0 and @TCSCustomerEmailToExternal <> '' AND @NumberErrors>0
Begin                            
/*--- ICE Project wording changes this was comment out by Jay 7/9/19 and new wording added below
  SET @EmailBody=@EmailBody + '<html><body>Dear Unum Customer,<br>'                            
  SET @EmailBody=@Emailbody + '<br>Below is a summary of your most recent eligibility file sent to Unum for '        
  SET @EmailBody=@EmailBody + 'purpose of Disability/Leave administration. You are receiving this report as '                  
  SET @EmailBody=@EmailBody + 'there are records on your file that we were not able to load into our system. '                  
  SET @EmailBody=@EmailBody + 'The reason for the errors is summarized below and is outlined in more detail '
  SET @EmailBody=@EmailBody + 'on the attached Excel document. Please make corrections to your next file so '
  SET @EmailBody=@EmailBody + 'we can avoid any possible issues with an employee’s request to file a claim '                  
  SET @EmailBody=@EmailBody + 'with Unum. A new file can be submitted at any time before the next scheduled '                  
  SET @EmailBody=@EmailBody + 'run date. Should you have any questions regarding these errors, please contact '                  
  SET @EmailBody=@EmailBody + 'your Unum Operational Consultant or Client Manager.<br>'                  
  SET @EmailBody=@EmailBody + '<br><br>'
*/
  ---Begin new ICE wording
  SET @EmailBody=@EmailBody + '<html><body>Dear Unum Customer,<br>'                            
  SET @EmailBody=@Emailbody + '<br>Below is a summary of your most recent eligibility file sent to Unum for the purpose '
  SET @EmailBody=@Emailbody + 'of Disability, Leave and/or Group Wellness Benefit administration. You are receiving this '
  SET @EmailBody=@Emailbody + 'report as there are records on your file that we were not able to load into our system. '
  SET @EmailBody=@Emailbody + 'The error descriptions are summarized below and are outlined in more detail on the attached '
  SET @EmailBody=@Emailbody + 'Excel document. Please make necessary corrections to your next file. Should you have any '
  SET @EmailBody=@Emailbody + 'questions, please contact your Unum Client Manager.<br>'                  
  SET @EmailBody=@EmailBody + '<br>'
  SET @EmailBody=@EmailBody + 'Note: Some errors may be present if account structure changes have been made to the '
  SET @EmailBody=@EmailBody + 'file, but Unum has not completed its system updates. '
  SET @EmailBody=@EmailBody + '<span style=''color:red''><u>'
  SET @EmailBody=@EmailBody + 'If you have made changes to your account structure or have questions on this automated '
  SET @EmailBody=@EmailBody + 'error report, contact your your Client Manager. Please do not respond to this '
  SET @EmailBody=@EmailBody + 'automated email.'
  SET @EmailBody=@EmailBody + '</span></u><br><br>'
  ---End new ICE wording
  End            
                        
/* Message when no errors or varience but the pre-edit was requested when no errors */        
-- QC #204958 -- Added clause for AND @bTCSLegalWarningON = 0
IF LEN(@TCSCustomerEmailToExternal)>0 and @TCSCustomerEmailToExternal <> '' AND @NumberErrors=0                  
 and @VarianceResult <> 1  AND @bTCSLegalWarningON = 0           
Begin                            
  SET @EmailBody=@EmailBody + '<html><body>Dear Unum Customer,<br>'                            
  SET @EmailBody=@Emailbody + '<br>Per your request, you are receiving this email as notification that your Unum '                
  SET @EmailBody=@EmailBody + 'eligibility file has loaded successfully. No action is needed at this time. Should '                  
  SET @EmailBody=@EmailBody + 'you have any questions regarding this notification, please contact your Unum Client '                  
  SET @EmailBody=@EmailBody + 'Manager.<br>'                  
  SET @EmailBody=@EmailBody + '<br><br>'                  
End        
        
/* Message when no errors but there is a vairance */        
-- QC #204958 -- Added clause for AND @bTCSLegalWarningON = 0
IF LEN(@TCSCustomerEmailToExternal)>0 and @TCSCustomerEmailToExternal <> '' AND @NumberErrors=0              
 and @VarianceResult = 1   AND @bTCSLegalWarningON = 0          
Begin                            
  SET @EmailBody=@EmailBody + '<html><body>Dear Unum Customer,<br>'                            
  SET @EmailBody=@Emailbody + '<br>Per your request, you are receiving this email as notification that your Unum '        
  SET @EmailBody=@EmailBody + 'eligibility file has loaded successfully. Please note that your eligibility file did '        
  SET @EmailBody=@EmailBody + 'load successfully, however, we noticed a significant variance in the number of records, '        
  SET @EmailBody=@EmailBody + 'noted below, from your last file. Please research and correct your next file, if necessary. '        
  SET @EmailBody=@EmailBody + 'Should you have any questions regarding this notification, please contact your Unum Client Manager.<br>'                
  SET @EmailBody=@EmailBody + '<br><br>'        
End                                      
/* 09/25/2013 - End language when sending to External contacts */                            
                            
/* SET @EmailBody='<html><body style=''font-size:9.0pt;font-family:Verdana;''>' */                           
SET @EmailBody=@EmailBody + '<html><body style=''font-size:9.0pt;font-family:Verdana;''>'                            
SET @EmailBody=@EmailBody + '<b><p align=center style=''text-align:center''><span style=''font-size:13.0pt;''>TELEPHONIC ELIGIBILITY FILE FEED</span>'                                                                                                
SET @EmailBody=@EmailBody + '<br><span style=''font-size:13.0pt;''>TCS Pre-Edit Report</span>'                
                                                                                                        
If (@NumberErrors>0)           
BEGIN                                                                                                        
SET @EmailBody=@EmailBody + '<br><span style=''font-size:11.0pt;''>(see attached– may be multiple tabs)</span>'  END                                                                                                        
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
SET @EmailBody=@EmailBody + '</p></tr>'

 --bsg    
 SELECT Product, Policy into #tmpProd
 FROM DataIOTCSValidationCoverage
 WHERE mapJobID = @intJobID
 AND Product IN ('0822', '0824', '0825')
 GROUP BY Product, Policy
 ORDER BY Product, policy
 --bsg
 
---Jay

Declare @PolicyNumber varchar(20)
Set @PolicyNumber = (Select top(1) Policy from  #tmpProd)

If @PolicyNumber is NOT NULL
Begin
---Jay 6/24/2020
	SET @EmailBody=@EmailBody + '<tr><td style=''border:none;color:red''><p><b>For Internal Unum</b></p></td>'
	SET @EmailBody=@EmailBody + '<tr><td style=''border:none;color:red''> <p><b>tracking purposes:</b></p></td>'
	SET @EmailBody=@EmailBody + '<td style=''border:none;color:red''><p><b>'
	SET @EmailBody=@EmailBody + @PolicyNumber
END
---Jay 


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
DECLARE @PreviousRecordsRead VARCHAR(50)  --- Jay added                                              
DECLARE @VarianceDiff VARCHAR(50)            --- Jay added                                                           
                                                                 
 /* Use a cursor to get the list of Summary Records*/                                                                                                          
DECLARE csrSummaryList CURSOR FAST_FORWARD FOR                                                                                                                              
SELECT                                                                                                 
 CFG.mapRecordType + ' - ' + CFG.RecordName AS 'RecordType',                          
 SUMM.PreEditReadRecords,                          
 SUMM.PreEditReadRecords-SUMM.PreEditWrittenRecords AS 'NumberByPassed',                          
 SUMM.PreEditWrittenRecords,                          
 SUMM.PreviousPreEditReadRecords,   --- Jay added                          
 SUMM.PreEditReadRecords-SUMM.PreviousPreEditReadRecords AS 'VarianceDiff'                          
FROM                                                                                                         
 mapTCSValidationConfig CFG                                                                    
  LEFT JOIN mapTCSSummaryLog SUMM                          
   ON SUMM.mapRecordType=CFG.mapRecordType                          
    and SUMM.mapAuditLogID=@TCSAuditLogID                                                               
WHERE                                                                                                         
 CFG.mapRecordType IN ('02','03','04','05','06')                                                                    
                                                                                           
OPEN csrSummaryList    --populate the cursor                                                                                                                                      
FETCH NEXT FROM csrSummaryList into @SummaryRecordType,@RecordsRead,@RecordsByPassed,@RecordsWritten,   --return row from result set                                                                                     
 @PreviousRecordsRead, @VarianceDiff                                                                  
WHILE @@FETCH_STATUS=0                                                                                                                                      

BEGIN                                                                                                                                     
--- Jay here is where to set to 0 for fatal error
IF (@PreEditResult<>1)
	BEGIN
	SET @RecordsWritten = 0
	END                                                                            
SET @EmailBody=@EmailBody + '<tr>'                                                                                                            
SET @EmailBody=@EmailBody + '<td style=''border:none;''>' +ISNULL(@SummaryRecordType,'') + '</td>'                                                         
SET @EmailBody=@EmailBody  + '<td style=''border:none;''><p align=center> ' +  ISNULL(@RecordsRead,'0') +  '</p></td>'                                                                                                   
SET @EmailBody=@EmailBody  + '<td style=''border:none;''><p align=center> ' + ISNULL(@RecordsByPassed,'0') + '</p></td>'                                                                                                                                
SET @EmailBody=@EmailBody  + '<td style=''border:none;''><p align=center> ' + ISNULL(@RecordsWritten,'0') + '</p></td>'                                                                                  
If @VarianceResult = 1                                            
 Begin                 
 If ISNULL(@VarianceDiff,'0') < 0                                            
  Begin            
   SET @EmailBody=@EmailBody  + '<td style=''border:none;color:Red;''><b><p align=center> ' + ISNULL(@PreviousRecordsRead,'0') + '</b></p></td>'                                                                  
   SET @EmailBody=@EmailBody + '<td style=''border:none;color:Red;''><b><p align=center> ' + ISNULL(@VarianceDiff,'0') + '</b></p></td>'                                                                                  
    End                                              
 Else                                            
  Begin                                                          
   SET @EmailBody=@EmailBody  + '<td style=''border:none;''><p align=center> ' + ISNULL(@PreviousRecordsRead,'0') + '</p></td>'                                                                  
   SET @EmailBody=@EmailBody  + '<td style=''border:none;''><p align=center> ' + ISNULL(@VarianceDiff,'0') + '</p></td>'                                                                                  
     End                                         
 End                                            
                                                
SET @EmailBody=@EmailBody + '</tr>'                          
                                                                                        
FETCH NEXT FROM csrSummaryList into @SummaryRecordType,@RecordsRead,@RecordsByPassed,@RecordsWritten,                                            
 @PreviousRecordsRead, @VarianceDiff                                                                  
 END                                                                                                                                      
 CLOSE  csrSummaryList                                                                   
 DEALLOCATE csrSummaryList                      
                                                                                                          
 SET @EmailBody=@EmailBody + '<tr>'                                                                      
 SET @EmailBody=@EmailBody + '<td style=''border:none;border-bottom:solid windowtext 1.0pt''></td>'                                                                                  
 SET @EmailBody=@EmailBody + '<td style=''border:none;border-bottom:solid windowtext 1.0pt''></td>'                                                                                  
 SET @EmailBody=@EmailBody + '<td style=''border:none;border-bottom:solid windowtext 1.0pt''></td>'                                                                                  
 SET @EmailBody=@EmailBody + '<td style=''border:none;border-bottom:solid windowtext 1.0pt''></td>'                                 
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
                                                                       
 --- Jay start code                                                               
 If @VarianceResult = 1                                   
  Begin                     
 SET @EmailBody=@Emailbody + '<b style=''color:red;''>** Warning: There were significantly less records received on this file than were on the previous file</b>'                                        
 SET @EmailBody=@Emailbody + '<b><br style='';''>If these counts are not in line with what was intended to be sent, please correct and send a new file feed</b>'                                        
 End                                        
--- Jay end code                                          
                                                                           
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
---CASE (ERR.Severity) WHEN 1 THEN 'FATAL' WHEN 2 THEN 'ByPass' WHEN 3 THEN 'Warning' END,                                                                               
CASE (ERR.Severity) WHEN 1 THEN 'Fatal' WHEN 2 THEN 'ByPass' WHEN 3 THEN 'Warning' END,                                               
(ERR.ErrorDescription) + '  ' ,                
ISNULL(CFG.MapRecordType + ' - ' + CFG.RecordName + ' ' ,CASE WHEN ERR.Severity<>1 then 'UnKnown ' else '' end) AS 'RecordType',                                                                                                                     
COUNT(*)                                                                                                                     
FROM mapTCSErrorLog ERR                                                       
LEFT JOIN mapTCSValidationConfig CFG ON CFG.mapRecordType = ERR.mapRecordType                                                    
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
--- SET @EmailBody=@EmailBody +  '</td><td style=''border:none;color:red;''>' + UPPER(@RecordType)                                               
--- SET @EmailBody=@EmailBody +  '</td><td style=''border:none;color:red;''>' +  UPPER(@ErrDescription)                                                                
 SET @EmailBody=@EmailBody +  '</td><td style=''border:none;color:red;''>' + @RecordType                                              
 SET @EmailBody=@EmailBody +  '</td><td style=''border:none;color:red;''>' +  @ErrDescription                                              
 SET @EmailBody=@EmailBody + + '</td><td style=''border:none;color:red;''><p align=center>' + CAST(ISNULL(@Count,0) AS VARCHAR) + '</p></td></tr></b>'                                                                           
 END                                                                                 
 ELSE                                                                                                    
 BEGIN                                                                SET @EmailBody=@EmailBody + '<tr><td style=''border:none;''>' + @Severity                                                                                                       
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
                                                                                       
--Include the External Email Addresses in the Email               
DECLARE @ExternalEmailAddress Varchar(500)                                                                                   
SET @TCSCustomerEmailToExternal= (SELECT ExternalEmailAddress FROM mapTCSCustomerConfig WHERE CustomerNumber = @TCSCustomerNumber AND ISNULL(SendExtEmails,'0')=0)                                                                                      

-- QC #204958
-- TCS Legal Warning
-- Do not send this email to External Addresses when TCS Legal Warning Flag is Set

IF(@bTCSLegalWarningON = 1)
BEGIN
  SET @TCSCustomerEmailToExternal = ''
END

-- END
-- QC #204958
-- TCS Legal Warning
-- Do not send this email to External Addresses when TCS Legal Warning Flag is Set


IF LEN(@TCSCustomerEmailToExternal)>0                                                                                  
BEGIN                                                                                  
SET @EmailBody=@EmailBody +'<p><b> EXTERNAL EMAIL ADDRESSES: </b></p>'                                                    
DECLARE csExternalMailList CURSOR FAST_FORWARD FOR                                                                                                                                  
SELECT * FROM dbo.[Split] (@TCSCustomerEmailToExternal,';')                                                                                         
OPEN csExternalMailList    --populate the cursor                                                                                                                                      
 FETCH NEXT FROM csExternalMailList INTO @ExternalEmailAddress     --return row from result set                                                                                                                                  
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