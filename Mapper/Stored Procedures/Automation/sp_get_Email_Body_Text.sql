CREATE PROCEDURE stage.sp_get_Email_Body_Text  
 (  
  @intmapJobsID as int,  
  @intEmailType as int,  
  @intActive  as int = 1,  
      @bodyID        as int  
 )  
  
AS  
  
/******************************************************************  
Purpose : This Proc will get Email Body Text  
  
Inputs  :   JobID  - intmapJobsID  
   Email Type - intEmailType. Successor Failure  
   Active  - intActive  
    
Returns :   None  
  
Authors : Hung Bui  02/28/2003  
  
History: Thuy Bui  09/02/2004 Modified code per Sharon request for EDI Summit Item D6  
  
   Thuy,  
      
   If we can add information to these failed emails, we would like to have something like the following in the body of the email.  
      
   Your FTP file ran for XXXXXX (client):  (name of file)  
     
   was not delivered to:     (delivery address)                                        
     
   because:    File is not on the designated server (error message/description)              
     
   What should you do?  
     
    (These 2 would be for file not found errors)  
     
     Validate that the file has been sent to the designated server and placed in the correct directory.  If not, upload and then send an email to EDIBA@unumprovident.com.  
     
     Validate that the file name (if the file is already on the server) is per specification.  
     
   (This one would be for Format incorrect)  
     
     Please correct the file format, upload the file again and then send an email to EDIBA@unumprovident.com.  
      
     
   If the email message has to be the same for both errors, then please change the last one to read:  
     
    Validate that the file format is correct.  If not, correct the file format, upload the file again and then send an email to EDIBA@unumprovident.com.  
  
  
   Nathan Johnson  1/5/2005 Added an OR in the where clause for mapJobsLog.ErrorDescription.  
           .NET Exception handling does not capture the SQL error number, just   
           the exception class.  Had to add this so the email body would   
           contain the error.   
  
   Richard W. Collins 5/12/2005 Added code to handle eeEmailType = 5   
     
   Thuy Bui   07/21/2006 Added code to use new body text format  
  
         Ben Knox       09/23/2011 Added ability to pull a specific body for a given type.  
         
         Gaye Finn       08/06/2012 ARemove reference to eeemailTypeID and mapJobID (QC# 161236) 

   QC #205125
   Richard W. Collins  6/10/2016  Added code to handle eeEmailTypes = 11,12

  
Notes:    
Salutation,
<CRLF><CRLF>
This is to inform you that your file has been processed successfully and is ready for retrieval.
<CRLF><CRLF><FILEINFO><CRLF><CRLF>
Please contact us at ediba@UnumProvident.com if you have any questions.
<CRLF><CRLF>Regards,<CRLF>
Client Data Management<CRLF>Enrollment Services<CRLF>UnumProvident  
  
Sample:  
  
exec  sp_get_Email_Body_Text 360, 2, 1  
*******************************************************************/  
  
DECLARE @intError  int  
  
DECLARE @varMessage  varchar(255)  
DECLARE @varSPName  varchar(50)  
  
DECLARE @intProcessOrder int  
DECLARE @intErrorCode  int  
DECLARE @intClientID  int  
  
DECLARE @varProcessDesc  varchar(100)  
DECLARE @varErrorDesc  varchar(255)  
  
-- TNB 20040902 CODECHANGE  
DECLARE @vcDirection  varchar(255)  
DECLARE @vcEmpName   varchar(255)  
DECLARE @vcFileName   varchar(255)  
DECLARE @vcFTPServerName varchar(255)  
DECLARE @vcFTPDirName  varchar(255)  
DECLARE @vcBAEmailAddress varchar(255)  
  
DECLARE @iJobType   int  
  
DECLARE @vcFileExt   varchar(4)  
  
/*  
DECLARE @intmapJobsID as int,  
  @intEmailType as int,  
  @intActive  as int  
  
SELECT @intmapJobsID = xxx,  
  @intEmailType = x,  
  @intActive  = 1  
*/  
  
SET NOCOUNT ON  
  
SET @vcBAEmailAddress = 'EDIBA@UnumProvident.com'  
  
  
SELECT @vcDirection   =  J.[Direction],  
  @vcEmpName   =  E.[EmployerName],  
  @vcFileName   = FTPI.[GetFileName],  
  @vcFTPServerName = FTPI.[URL],  
  @vcFTPDirName  = FTPI.[Path],  
  @iJobType   = J.[mapJobsTypeID]  
FROM mapEmployers AS E  
  INNER JOIN mapJobs  AS  J    ON  J.[mapEmployersID] = E.[mapEmployersID]  
  INNER JOIN mapJobsFTP AS FTPI ON FTPI.[mapJobsID] = J.[mapJobsID]  
           AND FTPI.[GetFileName] IS NOT NULL  
WHERE J.[mapJobsID] = @intmapJobsID  
  
  
SELECT TOP 1  
  @intProcessOrder  = ISNULL(JL.[ProcessOrder], 0),  
  @varProcessDesc  = ISNULL(JL.[ProcessDescription], ''),  
  @intErrorCode   = ISNULL(JL.[ErrorCode], 0),  
  @varErrorDesc   = ISNULL(JL.[ErrorDescription], '')  
FROM mapJobsLog AS JL  
WHERE JL.[mapJobsID] = @intmapJobsID  
AND  (  
   JL.[ErrorCode] IS NOT NULL OR   
   JL.[ErrorDescription] IS NOT NULL  
  )  
AND  CONVERT(varchar, JL.[DataChangeDate], 101) = CONVERT(varchar, GETDATE(), 101)  
ORDER BY  
  JL.mapJobsLogID DESC  


/****

 QC #205125

 emailType = 11

****/
-- ESO Final Action Email Type Success
IF @intEmailType = 11
BEGIN  
 DECLARE @varURL as varchar(5000)
 DECLARE @varESOCustomerAndICRM as varchar(5000)
 
 SELECT top 1 @varURL = [URL]      
 FROM mapJobsFTP AS FTP
 WHERE FTP.mapJobsID = @intmapJobsID

 select @varESOCustomerAndICRM = substring
 (
     FTPPath,CHARINDEX('\\Caedat05\ESOshare\ESO\',FTPPath,1)+23,
     CHARINDEX('\ongoing',FTPPath,1)-(CHARINDEX('\\Caedat05\ESOshare\ESO\',FTPPath,1)+23)
 )
 from mapBFVBHostingGroupConfig
 where mapJobId = @intmapJobsID 
 and  CHARINDEX('\ongoing',FTPPath,1) > 0
 
 
 SELECT  Top 1 @intEmailType AS [eeEmailTypesID],  
    ISNULL(EB.[Content], '')  + '<CRLF>' + ISNULL(@varURL ,'')
    AS [Content],  
    EB.[Active]  
 FROM    mapJobsEmailBody AS EB  
 WHERE   EB.Active = @intActive  
 AND    EB.emailBodyID = @bodyID  



END  




/****

 QC #205125

 emailType = 12

****/
-- ESO Final Action Email Type Failure
IF @intEmailType = 12
BEGIN  

 SELECT top 1 @varURL = [URL]      
 FROM mapJobsFTP AS FTP
 WHERE FTP.mapJobsID = @intmapJobsID

 select @varESOCustomerAndICRM = substring
 (
     FTPPath,CHARINDEX('\\Caedat05\ESOshare\ESO\',FTPPath,1)+23,
     CHARINDEX('\ongoing',FTPPath,1)-(CHARINDEX('\\Caedat05\ESOshare\ESO\',FTPPath,1)+23)
 )
 from mapBFVBHostingGroupConfig
 where mapJobId = @intmapJobsID 
 and  CHARINDEX('\ongoing',FTPPath,1) > 0
 
 SELECT  Top 1 @intEmailType AS [eeEmailTypesID],  
    ISNULL(EB.[Content], '')  + '<CRLF>' + ISNULL(@varURL ,'')
    AS [Content],  
    EB.[Active]  
 FROM    mapJobsEmailBody AS EB  
 WHERE   EB.Active = @intActive  
 AND    EB.emailBodyID = @bodyID  

END  







  
  
IF @intEmailType = 6  
 BEGIN  
  SELECT  Top 1 @intEmailType AS [eeEmailTypesID],  
    ISNULL(EB.[Content], '')  
    AS [Content],  
    EB.[Active]  
  FROM    mapJobsEmailBody AS EB  
  WHERE   EB.Active = @intActive  
      AND      EB.emailBodyID = @bodyID  

 END  

IF @intEmailType = 14  
 BEGIN  
  SELECT  Top 1 @intEmailType AS [eeEmailTypesID],  
    ISNULL(EB.[Content], '') +   
    '</br>' +  
    '</br>Process Order:          ' + CAST(@intProcessOrder AS varchar) +  
    '</br>Process Description:    ' + @varProcessDesc +  
    '</br>Error Description:      ' + @varErrorDesc  
    AS [Content],  
    EB.[Active]  
  FROM    mapJobsEmailBody AS EB  
  WHERE   EB.Active = @intActive  
      AND      EB.emailBodyID = @bodyID  

 END  
  
-- Added by RWC on 5/12/2005  
IF @intEmailType = 5  
 BEGIN  
  SELECT  Top 1 @intEmailType AS [eeEmailTypesID],  
    ISNULL(EB.[Content], '') +   
    '</br>' +  
    '</br>Process Order:          ' + CAST(@intProcessOrder AS varchar) +  
    '</br>Process Description:    ' + @varProcessDesc +  
    '</br>Error Code:             ' + CAST(@intErrorCode AS varchar) +  
    '</br>Error Description:      ' + @varErrorDesc  
    AS [Content],  
    EB.[Active]  
  FROM    mapJobsEmailBody AS EB  
  WHERE   EB.Active = @intActive  
      AND      EB.emailBodyID = @bodyID  
  
 END  
ELSE  
 BEGIN   
  IF @intEmailType = 1  
   BEGIN  
    DECLARE @vcText    varchar(2000)  
    DECLARE @ieeEmailTypesID int  
    DECLARE @vcContent   varchar(max)  
    DECLARE @iActive   int  
  
  
    SET @vcText = ''  
      
    EXEC sp_get_Email_Body_Text_File_Info @intmapJobsID,   
               @vcText   OUTPUT  
      
      
    SELECT  Top 1 @ieeEmailTypesID = @intEmailType,  
      @vcContent    = EB.[Content],  
      @iActive    = EB.[Active]  
    FROM    mapJobsEmailBody AS EB  
    WHERE   EB.Active = @intActive  
            AND      EB.emailBodyID = @bodyID  
   
  
    IF ISNULL(@iJobType, 0) = 997  
     BEGIN  
      SET @vcContent = REPLACE(@vcContent, '<FILEINFO><CRLF><CRLF>', '')  
     END  
    ELSE  
     BEGIN  
      SET @vcContent = REPLACE(@vcContent, '<FILEINFO>', @vcText)  
     END  
  
    SELECT  [eeEmailTypesID]  =  @ieeEmailTypesID,  
      [Content]   = @vcContent  ,  
      [Active]   = @iActive    
   END  
     
     
   /*  
   SELECT  EB.[eeEmailTypesID],  
     EB.[Content],  
     EB.[Active]  
   FROM    mapJobsEmailBody AS EB  
   WHERE   EB.eeEmailTypesID = @intEmailType  
   AND    EB.Active = @intActive  
   */  
  ELSE  
   BEGIN  
    IF @intEmailType = 2  
     BEGIN  
      SELECT TOP 1  
        @intProcessOrder  = ISNULL(JL.[ProcessOrder], 0),  
        @varProcessDesc  = ISNULL(JL.[ProcessDescription], ''),  
        @intErrorCode   = ISNULL(JL.[ErrorCode], 0),  
        @varErrorDesc   = ISNULL(JL.[ErrorDescription], '')  
      FROM mapJobsLog AS JL  
      WHERE JL.[mapJobsID] = @intmapJobsID  
      AND  (  
         JL.[ErrorCode] IS NOT NULL OR   
         JL.[ErrorDescription] IS NOT NULL  
        )  
      AND  CONVERT(varchar, JL.[DataChangeDate], 101) = CONVERT(varchar, GETDATE(), 101)  
      ORDER BY  
        JL.mapJobsLogID DESC  
      IF @vcDirection = 'IN'  
       IF @intErrorCode = 18   
        BEGIN  
         SELECT  Top 1 @intEmailType AS [eeEmailTypesID],  
           ISNULL(EB.[Content], '') +   
           '<CRLF><CRLF><CRLF>' +  
           '<CRLF>Error Description:      ' + @varErrorDesc +  
           '<CRLF><CRLF>What should you do?     ' +  
           '<CRLF><CRLF>Validate that the file has been sent to the designated server and placed in the correct directory.' +  
           '<CRLF>If not, upload and then send an email to ' + @vcBAEmailAddress +  
           '<CRLF><CRLF>Validate that the file name (if the file is already on the server) is per specification.'   
           AS [Content],  
           EB.[Active]  
         FROM    mapJobsEmailBody AS EB  
         WHERE   EB.Active = @intActive  
         AND      EB.emailBodyID = @bodyID  
       
        END  
       ELSE   
        IF @intErrorCode = 22874  
         BEGIN  
          SELECT  Top 1 @intEmailType AS [eeEmailTypesID],  
            ISNULL(EB.[Content], '') +   
            '<CRLF><CRLF><CRLF>' +  
            '<CRLF>Error Description:      ' + @varErrorDesc +  
            '<CRLF><CRLF>What should you do?     ' +  
            '<CRLF><CRLF>Please correct the file format, upload the file again and then send an email to ' + @vcBAEmailAddress   
            AS [Content],  
            EB.[Active]  
          FROM    mapJobsEmailBody AS EB  
          WHERE   EB.Active = @intActive  
          AND      EB.emailBodyID = @bodyID  
        
         END  
       ELSE  
        BEGIN  
         SELECT  Top 1 @intEmailType AS [eeEmailTypesID],  
           ISNULL(EB.[Content], '') +   
           '<CRLF><CRLF><CRLF>' +  
           '<CRLF>Process Order:          ' + CAST(@intProcessOrder AS varchar) +  
           '<CRLF>Process Description:    ' + @varProcessDesc +  
           '<CRLF>Error Code:             ' + CAST(@intErrorCode AS varchar) +  
           '<CRLF>Error Description:      ' + @varErrorDesc  
           AS [Content],  
           EB.[Active]  
         FROM    mapJobsEmailBody AS EB  
         WHERE  EB.Active = @intActive  
          AND      EB.emailBodyID = @bodyID  
      
        END  
      ELSE  
       BEGIN  
        SELECT  Top 1 @intEmailType AS [eeEmailTypesID],  
          ISNULL(EB.[Content], '') +   
          '<CRLF><CRLF><CRLF>' +  
          '<CRLF>Process Order:          ' + CAST(@intProcessOrder AS varchar) +  
          '<CRLF>Process Description:    ' + @varProcessDesc +  
          '<CRLF>Error Code:             ' + CAST(@intErrorCode AS varchar) +  
          '<CRLF>Error Description:      ' + @varErrorDesc  
          AS [Content],  
          EB.[Active]  
        FROM    mapJobsEmailBody AS EB  
        WHERE   EB.Active = @intActive  
        AND      EB.emailBodyID = @bodyID  
      
       END  
     END  
   END    
 END  
  
IF @@ERROR != 0   
 BEGIN  
  SET @intError = 1  
  
  GOTO ERRORHANDLER  
 END  
  
  
RETURN  
  
  
ERRORHANDLER:  
 --Get the SP Name  
SELECT @varSPName = OBJECT_NAME(@@PROCID)


  
 -- Store the Error Message in the var  
 SELECT @varMessage =   
  CASE @intError  
   WHEN 1 THEN 'Error There was a Problem Truncating the BAFF Tables'  
   WHEN 2 THEN 'Error There was a Problem Deleting the specified Employer in the BAFF Tables'  
   END  
  
 --This will Raise the Error with the SP Name :: Error Message Set Above  
 SET @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')  
 RAISERROR(@varMessage, 16, 1)  
  
 RETURN  


go
dba.stagetodbo
go
