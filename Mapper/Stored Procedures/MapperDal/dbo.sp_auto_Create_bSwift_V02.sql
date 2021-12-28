CREATE PROCEDURE [stage].[sp_auto_Create_bSwift_V02]      
(      
 @intClientID int,       
 @intNewbSwiftClientID int,      
 @varNewClientName varchar(50),      
 @varSafeClientName varchar(50),      
 @varFileNamePrefix varchar(255),      
 @varFileName varchar(255),      
 @varFileNameSuffix varchar(255),      
 @varFileNameFormat varchar(10),      
 @xmlPlans xml,      
 @intNewJobID int = NULL output      
)      
      
AS      
      
/*************************************************************************      
Purpose : Creates a bSwift V02 interface      
      
Created : 2/13/2014     
      
History :       
      
*************************************************************************/      
DECLARE @varMessage varchar(255)      
DECLARE @varSPName varchar(50)      
      
DECLARE @intTemplateJobID int = 3345    
DECLARE @intTemplateEmpID int = 99999      
      
BEGIN TRAN      
BEGIN TRY      
      
IF (@intClientID IS NULL)      
BEGIN      
 IF (@intNewbSwiftClientID IS NULL OR @varNewClientName IS NULL)      
  RAISERROR('Not enough information provided - the bSwift ClientID or Client Name was not provided!', 16, 1)      
       
 /*********************************************************************      
  Create New Employer      
 *********************************************************************/      
 EXEC sp_get_New_Employer_For_Business_Area         
   @intBusinessAreaID  = 3      
  ,@varEmployerName  = @varNewClientName      
  ,@intSourceExternalID = @intNewbSwiftClientID      
  ,@varExcludeEmpList  = '24,68,99999'      
  ,@intNewEmployerID  = @intClientID output      
END      
      
/*************************************************************************      
 Copy Template Job      
*************************************************************************/      
EXEC sp_auto_CopyJob @intTemplateEmpID, @intTemplateJobID, @intClientID, @intNewJobID output      
      
/******************************************************************        
  Clean Up Business Rule Names        
*******************************************************************/        
UPDATE mbr      
SET RuleName = REPLACE(RuleName,'COPY OF ','')      
FROM mapBusinessRules mbr      
WHERE mapJobsID = @intNewJobID      
 AND RuleName LIKE 'COPY OF %'      
      
/*************************************************************************      
 Update FileCreator      
*************************************************************************/      
UPDATE mfc      
SET  FileNamePrefix = @varFileNamePrefix      
 ,FileName = @varFileName      
 ,FileNameSuffix = @varFileNameSuffix      
 ,FileDirectory = REPLACE(FileDirectory,'Client',@varSafeClientName)       
 ,DataChangeDate = GETDATE()      
 ,AuditLogonID = SUSER_SNAME()      
FROM mapFileCreator mfc      
WHERE mapJobsID = @intNewJobID      
      
/*************************************************************************      
 Update mapJobsRegistry StaticFileName (if applicable)      
*************************************************************************/      
IF (ISNUMERIC(@varFileNameFormat) = 1)      
BEGIN      
 EXEC sp_update_Job_Registry_Value @intNewJobID, 'StaticFileName', @varFileNameFormat      
END      
      
 /*************************************************************************      
 Update Job Name      
*************************************************************************/      
UPDATE mapJobs      
SET JobName =  'V02-VB Demographic Updates'     
WHERE mapJobsID = @intNewJobID          
  
/*************************************************************************  
 Populate mapJobDataConfig  
*************************************************************************/   
INSERT INTO mapJobDataConfig  
(
 mapClientID
 ,mapJobID  
 ,BenefitID
 ,PlanID  
 ,TierID
 ,CoverageBeginDate
 ,CoverageEndDate
 ,ActiveConfiguration
 ,DataChangeDate  
 ,AuditLogonID  
)  
SELECT  
  @intClientID
 ,@intNewJobID  
 ,NULL
 ,tbl.col.value('@PlanID[1]', 'varchar(20)')  
 ,NULL
 ,NULL
 ,NULL
 ,1
 ,GETDATE()  
 ,SUSER_SNAME()  
FROM @xmlPlans.nodes('/rows/row') tbl(col)     
     
END TRY      
BEGIN CATCH      
 --Get the SP Name from the SysObjects Table      
 SELECT @varSPName = Name FROM SysObjects WHERE ID = @@PROCID      
       
 -- Store the Error Message in the var      
 SELECT @varMessage = 'Error Number is:' + + Cast(ERROR_NUMBER()  as varchar) + ';Error Message is: ' + ERROR_MESSAGE() + ';Error At Line:' + Cast(ERROR_LINE()  as varchar)      
       
 --This will Raise the Error with the SP Name :: Error Message Set Above      
 SET @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')      
      
 IF @@TRANCOUNT > 0      
  ROLLBACK TRANSACTION      
      
 RAISERROR(@varMessage, 16, 1)      
      
END CATCH      
      
IF @@TRANCOUNT > 0      
 COMMIT TRANSACTION; 