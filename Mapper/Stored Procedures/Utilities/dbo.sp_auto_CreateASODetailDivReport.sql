CREATE PROCEDURE stage.sp_auto_CreateASODetailDivReport
       (
		@intEmployerID int,
		@varJobClientName varchar(22),		
		@varReportClientName varchar(255),
		@varEffectiveDate varchar(20),
		@varPolicy varchar(50),
		@varBenefitType varchar(20),	
		@varPayGroup varchar(20),
		@varDivisions varchar(255),
		@varFilePassword varchar(50) = NULL,
		@intPeriodEndOffset int = NULL,
		@intPeriodFrequency int = NULL,
		@intPeriodLength int = NULL,		
		@intNewJobID int = NULL output
       )  
  
AS  

/******************************************************************  
Purpose :	This Proc will setup a new ASO Payment Detail Report 
			that is broken out by Division

Inputs  :   			  
    
Returns :   None  
  
Authors :	Jeremy Gannaway		02/20/2012
  
History:    Felipe De Jesus 8/8/2012
 
Notes:  Added EffectiveDate to SP

DECLARE @intEmployerID		int

EXEC sp_auto_CreateASODetailDivReport @intEmployerID = 300,
		@varJobClientName = 'ACME',		
		@varReportClientName = 'ACME Incorporated',
		@varEffectiveDate = 01/23/4567
		@varPolicy = '12345678',
		@varBenefitType = 'SIS',
		@varPayGroup = '001',
		@varDivisions = NULL,
		@varFilePassword = 'Password',
		@intPeriodEndOffset = NULL,
		@intPeriodFrequency = NULL,
		@intPeriodLength = NULL	
*******************************************************************/  
  
DECLARE @intError			int  
DECLARE @varMessage			varchar(2000)  
DECLARE @varSPName			varchar(100)  
DECLARE @varLogMsg			varchar(255)

DECLARE @varJobName			varchar(50)

DECLARE @intTemplateJobId	int
DECLARE @intTemplateEmpId   int
DECLARE @intJobId			int
DECLARE @varDivDesc			varchar(255)

SET @intTemplateJobId = 1932
SET @intTemplateEmpId = 99999

SET @varSPName = 'sp_auto_CreateASODetailDivReport'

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
  Set Div Description to be used in JobName and Job File Path
*******************************************************************/
SET @varDivDesc = CASE 
					WHEN @varDivisions IS NULL THEN 'All'
					WHEN @varDivisions LIKE '%,%' THEN 'Multiple'
					ELSE REPLACE(@varDivisions,' ','')
				  END

/******************************************************************
  Update Job Name
*******************************************************************/
UPDATE mapJobs
SET JobName = @varJobClientName + ' ' + @varPolicy + ' ' +	@varPayGroup + ' Div ' + LEFT(@varDivDesc, 4) + ' - Dtl'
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

SET @varFileDirectory = 'D:\Interface\Out\ASO_Reports\' + 
						@tmpClientName + '_' + 
						@varPolicy + '_' + 
						@varPayGroup + 
						'\PaymentDetailByDiv_' +
						CASE WHEN @varDivDesc = 'Multiple' THEN 'Multiple_' + CONVERT(varchar, @intNewJobID) ELSE @varDivDesc END + 
						'\Data\'
						
SET @varFileName = 'ASO_' + @tmpClientName + '_' + @varPolicy + '_' + @varPayGroup + '_' + @varDivDesc + '_Detail'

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
SET Value = 'Unum ASO Banking Detail Report - Policy ' + @varPolicy + ', PayGroup ' + @varPayGroup + ', Div ' + @varDivDesc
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
SET Value = REPLACE(@varDivisions,' ','')
WHERE KeyValue = 'Divisions'
	AND mapJobsID = @intJobId

IF(@intPeriodLength IS NULL AND @intPeriodFrequency IS NOT NULL)
	EXEC sp_get_ASO_Report_Next_Period_Length @intJobId, @intEmployerID
	
RETURN  

GO

EXEC	dba.StageToDBO

GO