create procedure stage.sp_JobLogic_bSwift_NISD_BAFF_Conversion                          
 (                            
  @intEmployersID   as int,                             
  @intJobsID      as int,                            
  @intLogLoadID    as int,                            
  @intTestMode    as int,                            
  @intAuditMode    as int,                            
  @intTrackChanges as int                            
 )                            
                          
AS                          
                          
/******************************************************************                          
Purpose : This proc will map BAFF EM data to the bSwift import spec                           
                          
Inputs  :   EmployersID                          
   JobID                          
   LoadLogID                          
   TestMode                          
   AuditMode                          
   TrackChanges                          
                            
Returns :   None                          
                          
Authors : Bobby Viall   02/14/2011                          
                          
History :                           
  Gaye Finn  06/01/2011                        
   - Change to 'Employment Status Effective Date','Employment Status','Term Reason','Term Date'  mappings (QC#125272)                     
   - Added [LocationEffectiveDate]                     
                          
                          
   Gaye Finn 09/08/2011 QC#135739    
       
   Patrick Killalea 05/15/2012    
 Enabled CompensationDate - QC:160904              
Notes :                          
                          
*******************************************************************/                          
                          
DECLARE @intError    int                          
DECLARE @varMessage    varchar(255)                          
DECLARE @varSPName    varchar(50)                          
                          
DECLARE @varStoredProc   varchar(200)                          
DECLARE @varLogMsg    varchar(200)                          
                          
                          
SET NOCOUNT ON                          
                          
SET @varStoredProc = 'sp_JobLogic_bSwift_NISD_BAFF_Conversion'                          
                          
DELETE                           
FROM bSwiftImport                          
WHERE mapJobID = @intJobsID                          
                          
                          
INSERT INTO bSwiftImport                          
   ([mapJobID]                          
   ,[mapJobRunLogID]                          
   ,[mapDirectionFlag]                          
   ,[mapSystemID]                          
   ,[mapClientID]                          
   ,[mapRecordType]                          
   ,[mapActionCode]                          
   ,[mapErrorCode]                          
   ,[ImportTypeCode]                          
   ,[GroupNumber]                          
   ,[UserID]                          
   ,[EmployeeID]                          
   ,[UserName]                          
   ,[Relation]                          
   ,[FirstName]                          
   ,[LastName]                          
   ,[BenefitClassCode]                          
   ,[BenefitClassDate]                          
   ,[CompensationDate]                          
   ,[Salary]                          
   ,[HoursPerWeek]                          
   ,[MiddleInitial]                          
   ,[Suffix]                          
   ,[SSN]                          
   ,[DateOfBirth]                          
   ,[Gender]                          
   ,[Disabled]                          
   ,[MaritalStatus]                      
   ,[RehireDate]                            
   ,[HireDate]                            
   ,[TimeStatus]                          
   ,[PayFrequency]                          
   ,[AddressEffectiveDate]                          
   ,[HomeAddress1]                          
   ,[HomeAddress2]                          
   ,[City]                          
   ,[State]                          
   ,[Zip]         
   ,[HomePhone]                          
   ,[LOAStartDate]                        
   ,[LOAEndDate]                          
   ,[DepartmentCode]                          
   ,[EmploymentStatus]                          
   ,[EmploymentStatusEffectiveDate]                          
   ,[TerminationReason]                          
   ,[TerminationDate]                          
   ,[Field1]                          
   ,[Field2]                          
   ,[DropDown1]                          
   ,[DropDown2]                          
   ,[LocationCode]                       
   ,[LocationEffectiveDate]               
   ,[EmploymentField1]              
   ,[EmploymentField2]              
   ,[TesterYN]                          
   ,[AutoEnroll]                          
   ,[ImportOption])                          
 SELECT @intJobsID,                -- [mapJobID]                          
  @intLogLoadID,               -- [mapJobRunLogID]                          
  1,                  -- [mapDirectionFlag]                          
  0,                  -- [mapSystemID]                          
  @intEmployersID,              -- [mapClientID]                          
  'EM',                 -- [mapRecordType]                          
  NULL,                 -- [mapActionCode]                          
  NULL,                 -- [mapErrorCode]                          
  '',               -- [ImportTypeCode]                          
  '18636',                -- [GroupNumber]                          
  REPLACE(REPLACE(EM.SSN,'-',''),',',' '),        -- [UserID]                          
  RIGHT(REPLACE(EM.InitialUserName,',',' '),6),       -- [EmployeeID]                         
  REPLACE(EM.InitialUserName,',',' '),         -- [UserName]                          
  'E',                 -- [Relation]                          
  REPLACE(EM.FirstName,',',' '),           -- [FirstName]                          
  REPLACE(EM.LastName,',',' '),           -- [LastName]                          
  CASE                          
  WHEN EM.ClassID IN ('1','4') THEN '1'                   
   WHEN EM.ClassID = '5'    THEN '5'                         
  WHEN EM.ClassID = '2'    THEN '2'                          
  END,                -- [BenefitClassCode]                          
  EM.ClassDate,               -- [BenefitClassDate]                          
  CONVERT(VARCHAR(12),GETDATE(),101),               -- [CompensationDate]                          
  REPLACE(EM.Salary1Value,',',' '),          -- [Salary]                          
  REPLACE(LEFT(EM.HoursWorkedPerWeek,2),',',' '),    -- [HoursPerWeek]                          
  REPLACE(EM.MiddleName,',',' '),           -- [MiddleInitial]                          
  REPLACE(EM.NameSuffix,',',' '),           -- [Suffix]                          
  REPLACE(REPLACE(EM.SSN,'-',''),',',' '),        -- [SSN]                          
  EM.DateOfBirth,               -- [DateOfBirth]                          
  CASE EM.GenderID                          
   WHEN '1' THEN 'M'                          
   WHEN '2' THEN 'F'                          
   ELSE EM.GenderID                          
  END,                -- [Gender]                          
  CASE EM.HandicapStatus                          
   WHEN 'Y' THEN '1'                          
   WHEN 'N' THEN '0'                          
   ELSE EM.HandicapStatus                          
  END,                -- [Disabled]                          
  CASE EM.MaritalStatusID                          
   WHEN '1' THEN '4'                          
   WHEN '2' THEN '3'                          
   ELSE ''                          
  END,      -- [MaritalStatus]                          
  EM.AdjustedHireDate,  -- [RehireDate]                  
  EM.HireDate,    -- [HireDate]                          
  '1',      -- [TimeStatus]        
  CASE EM.PayCycleID                          
   WHEN '30' THEN '1'                          
   WHEN '31' THEN '31'                          
   WHEN '35' THEN '35'                          
   ELSE ''                          
  END,                -- [PayFrequency]                          
  EM.AddressChangeDate,             -- [AddressEffectiveDate]                          
  REPLACE(EM.[Address],',',' '),           -- [HomeAddress1]                          
  REPLACE(EM.[Address2],',',' '),           -- [HomeAddress2]                          
  REPLACE(EM.City,',',' '),            -- [City]                          
  REPLACE(EM.[State],',',' '),           -- [State]                          
  REPLACE(EM.Zip,',',' '),            -- [Zip]                          
  REPLACE(EM.HomePhone,',',' '),           -- [HomePhone]                          
  EM.LeaveOfAbsenceDate,             -- [LOAStartDate]                          
  EM.LeaveOfAbsenceReturnDate,           -- [LOAEndDate]                          
  REPLACE(EM.OrgField1ID,',',' '),          -- [DepartmentCode]                          
  CASE                          
   WHEN EM.PersonStatusID = '14' THEN 'A'                          
   WHEN EM.PersonStatusID IN (1,2,5,6,13,15,16) THEN 'T'                          
   WHEN EM.PersonStatusID IN (3,9)    THEN 'R'                          
   ELSE EM.PersonStatusID                          
  END,                -- [EmploymentStatus]                          
  CASE                          
   WHEN EM.PersonStatusID = '14' THEN EM.HireDate                        
   WHEN EM.PersonStatusID IN (1,5,6,13,15,16) THEN EM.TerminationDate                        
   WHEN EM.PersonStatusID IN (3,9) THEN EM.RetirementDate                        
   WHEN EM.PersonStatusID ='2' THEN EM.DeathDate                            
  END,    -- [EmploymentStatusEffectiveDate]                                     
  CASE                          
   WHEN EM.PersonStatusID IN (1,5,6,13,15,16) THEN '1'                       
   WHEN EM.PersonStatusID ='2' THEN '4'                         
   ELSE ''                          
  END,                -- [TerminationReason]                          
  CASE                         
   WHEN EM.PersonStatusID ='2' THEN EM.DeathDate                      
   ELSE EM.TerminationDate                      
  END,       -- [TerminationDate]                                 
  REPLACE(EM.OrgField2ID,',',' '),          -- [Field1]                          
  REPLACE(EM.OrgField3ID,',',' '),          -- [Field2]                          
  REPLACE(EM.OrgField4ID,',',' '),          -- [DropDown1]                          
  REPLACE(EM.OrgField5ID,',',' '),          -- [DropDown2]                          
  REPLACE(EM.EmployersLocationName,',',' '),   -- [LocationCode]                          
  CASE            -- [Location Effective Date]    
   WHEN EM.EmployersLocationName = '999'     
   THEN ISNULL(CONVERT(VARCHAR(12),dbo.mapMax3Date(EM.TerminationDate,EM.RetirementDate,EM.DeathDate),101),CONVERT(VARCHAR(12),GETDATE(),101))                   
   ELSE CONVERT(VARCHAR(12),GETDATE(),101)                   
  END,                    
  LEFT(REPLACE(EM.InfoField1,',',''),4),    -- [EmploymentField1]             
  SUBSTRING(REPLACE(EM.InfoField1,',',' '),5,30),  -- [EmploymentField2]    
  '0',                 -- [TesterYN]                          
  '0',                 -- [AutoEnroll]                          
  '1'                -- [ImportOption]                          
 FROM BAFFInEmployees EM                          
 WHERE EM.mapJobsID = @intJobsID                          
  AND EM.ClassID  != '3'                          
                          
IF @@ERROR != 0                           
 BEGIN                          
  SET  @intError = 10                          
  GOTO  ERRORHANDLER                          
 END        
                          
EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg                          
                          
                          
                    
                           
                          
                          
RETURN                          
                          
           
                          
ERRORHANDLER:                          
 --Get the SP name                          
 SELECT @varSPName = object_name(@@procid)                          
                          
 -- Store the Error Message in the var                          
 SELECT @varMessage =                           
  CASE @intError                          
   WHEN 1 THEN 'Error: There was a problem with ' + @varLogMsg + '.'                          
   END                          
                          
 --This will Raise the Error with the SP Name :: Error Message Set Above                          
 SET @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')                          
 RAISERROR(@varMessage, 16, 1)                          
                          
 RETURN     
     


go
dba.stagetodbo
go
