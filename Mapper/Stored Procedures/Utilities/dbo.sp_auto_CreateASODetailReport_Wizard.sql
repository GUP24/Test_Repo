CREATE PROCEDURE stage.sp_auto_CreateASODetailReport_Wizard 
       (  
  @intEmployerID int,  
  @varJobClientName varchar(27),    
  @varReportClientName varchar(255),
  @varEffectiveDate varchar(20), 
  @varPolicy varchar(50),  
  @varBenefitType varchar(20),  
  @varPayGroup varchar(20),  
  @varFilePassword varchar(50) = NULL,  
  @intPeriodEndOffset int = NULL,  
  @intPeriodFrequency int = NULL,  
  @intPeriodLength int = NULL,  
  @intHideSSN int = Null,
  @intNewJobID int = NULL output  
       )    
    
AS    
  
/******************************************************************    
Purpose : This Proc will setup a new ASO Payment Detail Report  
  
Inputs  :          
      
Returns :   None    
    
Authors :	Sean Macklin	22-Jan-2016
    
History:	

Notes:    Copied from sp_auto_CreateASODetailReport, needed to add HideSSN to Registry.
  
DECLARE @intEmployerID  int  
  
EXEC sp_auto_CreateASODetailReport @intEmployerID = 300,  
  @varJobClientName = 'ACME',    
  @varReportClientName = 'ACME Incorporated',  
  @varEffectiveDate = 01/23/4567
  @varPolicy = '12345678',  
  @varBenefitType = 'SIS',  
  @varPayGroup = '001',  
  @varFilePassword = 'Password',  
  @intPeriodEndOffset = NULL,  
  @intPeriodFrequency = NULL,  
  @intPeriodLength = NULL   
*******************************************************************/    
    
DECLARE @intError   int    
DECLARE @varMessage   varchar(2000)    
DECLARE @varSPName   varchar(100)    
DECLARE @varLogMsg   varchar(255)  
  
DECLARE @varJobName   varchar(50)  
  
DECLARE @intTemplateJobId int  
DECLARE @intTemplateEmpId   int  
DECLARE @intJobId   int  
  
SET @intTemplateJobId = 3074  
SET @intTemplateEmpId = 99999  
  
SET @varSPName = 'sp_auto_CreateASODetailReport'  
  
/******************************************************************  
  Copy Job  
*******************************************************************/  
EXEC sp_auto_CopyJob @intTemplateEmpId, @intTemplateJobId, @intEmployerID  
  
/******************************************************************  
  Get New Job Id  
*******************************************************************/  
SELECT @intJobId = MAX(mapJobsID)  
FROM mapJobs  
WHERE mapEmployersID = @intEmployerID  
 AND ActiveJob = 1  
  
SET @intNewJobID = @intJobId  
  
/******************************************************************  
  Clean Up Business Rule Names  
*******************************************************************/  
UPDATE mbr  
SET RuleName = REPLACE(RuleName,'COPY OF ','')  
FROM mapBusinessRules mbr  
WHERE mapJobsID = @intJobId  
 AND RuleName LIKE 'COPY OF %'  
  
/******************************************************************  
  Update Job Name  
*******************************************************************/  
UPDATE mapJobs  
SET JobName = @varJobClientName + ' ' + @varPolicy + ' ' + @varPayGroup + ' - Detail'  
WHERE mapJobsID = @intJobId  
  
/******************************************************************  
  Update File Password  
*******************************************************************/  
IF(@varFilePassword IS NOT NULL)  
BEGIN  
 UPDATE mapJobZip  
 SET Password = @varFilePassword  
 WHERE mapJobsID = @intJobId  
END  
  
/******************************************************************  
  Update File Creator Name And Folder  
*******************************************************************/  
DECLARE @intJobNum int  
DECLARE @tmpClientName varchar(255)  
DECLARE @varFileDirectory varchar(2000)  
DECLARE @varFileName varchar(255)  
  
SET @tmpClientName = @varJobClientName  
SET @intJobNum = 1  
  
SET @tmpClientName = REPLACE(@tmpClientName,'\','')  
SET @tmpClientName = REPLACE(@tmpClientName,'/','')  
SET @tmpClientName = REPLACE(@tmpClientName,':','')  
SET @tmpClientName = REPLACE(@tmpClientName,'"','')  
SET @tmpClientName = REPLACE(@tmpClientName,'*','')  
SET @tmpClientName = REPLACE(@tmpClientName,'?','')  
SET @tmpClientName = REPLACE(@tmpClientName,'<','')  
SET @tmpClientName = REPLACE(@tmpClientName,'>','')  
SET @tmpClientName = REPLACE(@tmpClientName,'|','')  
SET @tmpClientName = REPLACE(@tmpClientName,' ','')  
  
SET @varFileDirectory = 'D:\Interface\Out\ASO_Reports\' + @tmpClientName + '_' + @varPolicy + '_' + @varPayGroup + '\PaymentDetail\Data\'  
--SET @varFileDirectory = 'D:\Interface\Out\ASO_Reports\' + @tmpClientName + 'A0' + CONVERT(varchar, @intJobNum) + '\PaymentDetail\Data\'  
  
--WHILE EXISTS (SELECT FileDirectory FROM mapFileCreator WHERE FileDirectory = @varFileDirectory)  
--BEGIN  
-- SET @intJobNum = @intJobNum + 1  
   
-- IF(@intJobNum < 10)  
--  SET @varFileDirectory = 'D:\Interface\Out\ASO_Reports\' + @tmpClientName + 'A0' + CONVERT(varchar, @intJobNum) + '\PaymentDetail\Data\'  
-- ELSE  
--  SET @varFileDirectory = 'D:\Interface\Out\ASO_Reports\' + @tmpClientName + 'A' + CONVERT(varchar, @intJobNum) + '\PaymentDetail\Data\'  
--END  
  
SET @varFileName = 'ASO_' + @tmpClientName + '_' + @varPolicy + '_' + @varPayGroup + '_Detail'  
  
UPDATE mapFileCreator  
SET FileDirectory = @varFileDirectory,  
 FileName = @varFileName  
WHERE mapJobsID = @intJobId  
  
/******************************************************************  
  Update Job Registry Settings  
*******************************************************************/  
  
UPDATE mapJobsRegistry  
SET Value = @varBenefitType  
WHERE KeyValue = 'BenefitType'  
 AND mapJobsID = @intJobId  
  
UPDATE mapJobsRegistry  
SET Value = @varReportClientName  
WHERE KeyValue = 'ClientName'  
 AND mapJobsID = @intJobId  
 
 UPDATE mapJobsRegistry  
SET Value = @varEffectiveDate
WHERE KeyValue = 'EffectiveDate'  
 AND mapJobsID = @intJobId  
  
UPDATE mapJobsRegistry  
SET Value = 'Unum ASO Banking Detail Report - Policy ' + @varPolicy + ', PayGroup ' + @varPayGroup  
WHERE KeyValue = 'EmailJobName'  
 AND mapJobsID = @intJobId  
  
UPDATE mapJobsRegistry  
SET Value = '''' + @varPayGroup + ''''  
WHERE KeyValue = 'PayGroup'  
 AND mapJobsID = @intJobId  
  
UPDATE mapJobsRegistry  
SET Value = CASE WHEN CONVERT(varchar, @intPeriodEndOffset) IS NULL THEN '-1'  
     ELSE CONVERT(varchar, @intPeriodEndOffset) END  
WHERE KeyValue = 'PeriodEndOffset'  
 AND mapJobsID = @intJobId  
   
UPDATE mapJobsRegistry  
SET Value = CONVERT(varchar, @intPeriodFrequency)  
WHERE KeyValue = 'PeriodFrequency'  
 AND mapJobsID = @intJobId  
  
UPDATE mapJobsRegistry  
SET Value = CASE WHEN CONVERT(varchar, @intPeriodLength) IS NULL THEN '1'   
     ELSE CONVERT(varchar, @intPeriodLength) END  
WHERE KeyValue = 'PeriodLength'  
 AND mapJobsID = @intJobId  
  
UPDATE mapJobsRegistry  
SET Value = @varPolicy  
WHERE KeyValue = 'Policy'  
 AND mapJobsID = @intJobId  
  
UPDATE mapJobsRegistry  
SET Value = @intHideSSN
WHERE KeyValue = 'HideSSN'  
 AND mapJobsID = @intJobId  
  
IF(@intPeriodLength IS NULL AND @intPeriodFrequency IS NOT NULL)  
 EXEC sp_get_ASO_Report_Next_Period_Length @intJobId, @intEmployerID  
   
RETURN    
  

GO

EXEC	dba.StageToDBO

GO