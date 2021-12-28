CREATE PROCEDURE [stage].[sp_JobLogic_bSwift_Belcan_BAFF_Conversion]                      
 (                        
  @intClientID    as int,                         
  @intJobID      as int,                        
  @intLogLoadID    as int,                        
  @intTestMode    as int,                        
  @intAuditMode    as int,                        
  @intTrackChanges as int                        
 )                        
                      
AS                      
                      
/******************************************************************                    
Purpose : This proc will map BAFF EM data to the bSwift import spec                     
                    
Inputs  :   ClientID                    
   JobID                    
   LoadLogID                    
   TestMode                    
   AuditMode                    
   TrackChanges                    
                      
Returns :   None                    
                    
Authors : Bobby Viall   05/02/2011                    
                    
History : Patrick Killalea 16/January/2012      
   Changed CompensationDate logic (Added variable @JobHireDate) (QC:150359)        
       
   G FINN 21/Nov/2012      
   Changed Value in Auto-Enroll Field to 1 (QC:169991)    
     
   D EYRE 11/Jan/2013   
   Changed hire date to 12/31/2012 from 12/31/2011 (QC:171901)  
   
   P Killalea 15/Jan/2014
   Changed hire date to 12/31/2013 from 12/31/2012 (QC:188091)
             
                    
Notes :                    
                    
*******************************************************************/                        
                      
DECLARE @intError    int                      
DECLARE @varMessage    varchar(255)                      
DECLARE @varSPName    varchar(50)                      
                      
DECLARE @varStoredProc   varchar(200)                      
DECLARE @varLogMsg    varchar(200)                      
          
DECLARE @JobHireDate datetime          
          
SET @JobHireDate = '12/31/2013'                     
                      
SET NOCOUNT ON                      
                      
SET @varStoredProc = 'sp_JobLogic_bSwift_Belcan_BAFF_Conversion'                      
                      
                      
INSERT INTO DataIOImport                      
           ([mapJobID]                      
           ,[mapJobRunLogID]                      
           ,[mapDirectionFlag]                      
           ,[mapSystemID]                      
           ,[mapClientID]                      
           ,[mapRecordType]                      
           ,[mapActionCode]                      
           ,[mapErrorCode]                      
           ,[ClientGroupID]                      
           ,[ClientKey]                      
           ,[SubscriberID]                      
           ,[MemberID]                      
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
           ,[HourlyRate2]                      
           ,[BenefitsBaseSalary]                      
           ,[HoursPerWeek]                      
           ,[MiddleInitial]                      
           ,[Suffix]                      
           ,[SocialSecurityNumber]                      
           ,[DateofBirth]                      
           ,[Gender]                      
           ,[MaritalStatus]                     
			,[Disabled]                     
           ,[HireDate] ,[RehireDate]                      
           ,[SeniorityDate]                      
           ,[TimeStatus]                      
			,[PayFrequency]                      
           ,[AddressEffectiveDate]                      
           ,[HomeAddress1]                      
           ,[HomeAddress2] 
		   ,[City]                      
           ,[State]                      
           ,[Zip]                      
           ,[HomePhone]                      
           ,[CellPhone]                      
          ,[WorkPhone]                      
           ,[Homeemail]                      
           ,[EmploymentStatus]                      
           ,[EmploymentStatusEffectiveDate]                      
           ,[TerminationReason]                      
           ,[TerminationDate]                      
           ,[TermCode]                      
           ,[DivisionCode]                      
           ,[DivisionEffectiveDate]                      
           ,[EmploymentField1]                      
           ,[EmploymentField2]                      
           ,[EmploymentField3]                      
           ,[EmploymentField4]                      
           ,[EmploymentField5]                      
           ,[BenefitField1]                      
           ,[BenefitField1EffectiveDate]                      
           ,[TesterYN]                      
           ,[AutoEnroll]                      
           ,[ImportOption])                      
 SELECT @intJobID,         -- [mapJobID]                      
   @intLogLoadID,         -- [mapJobRunLogID]                      
   1,            -- [mapDirectionFlag]                      
   0,            -- [mapSystemID]                      
   @intClientID,         -- [mapClientID]                      
   'EM',           -- [mapRecordType]                   
   NULL,           -- [mapActionCode]                      
   NULL,           -- [mapErrorCode]                      
                         
   @intClientID,         -- [ClientGroupID]                      
   NULL,           -- [ClientKey]                      
   REPLACE(REPLACE(EM.SSN,'-',''),',',' '),   -- [SubscriberID]                      
   REPLACE(REPLACE(EM.SSN,'-',''),',',' '),         -- [MemberID]                      
                                 
   NULL,           -- [ImportTypeCode]                      
   '18146',           -- [GroupNumber]                      
   REPLACE(REPLACE(EM.SSN,'-',''),',',' '),         -- [UserID]                      
   EM.EmployerKey,                     -- [EmployeeID]                      
   EM.InitialUserName,        -- UserName                    
   CASE                      
    WHEN EM.RecordType = 'EM' THEN 'E'                      
    END,           -- [Relation]                      
   REPLACE(EM.FirstName,',',' '),     -- [FirstName]                      
   REPLACE(EM.LastName,',',' '),     -- [LastName]                      
   EM.ClassID,          -- [BenefitClassCode]                      
   EM.ClassDate,         -- [BenefitClassDate]                  
   CASE WHEN EM.HireDate > @JobHireDate THEN EM.HireDate ELSE '12/31/2013' END, -- [CompensationDate]                    
   EM.Salary2Value,         -- [Salary]                      
   EM.Salary3Value,         -- [HourlyRate2]                      
   EM.Salary1Value,            -- [BenefitsBaseSalary]                      
   EM.HoursWorkedPerWeek,       -- [HoursPerWeek]                      
   LEFT(EM.MiddleName,1),       -- [MiddleInitial]                      
   EM.NameSuffix,         -- [Suffix]                      
   REPLACE(REPLACE(EM.SSN,'-',''),',',' '),         -- [SocialSecurityNumber]                      
   EM.DateOfBirth,         -- [DateOfBirth]                      
   CASE EM.GenderID                      
    WHEN '1' THEN 'M'                      
    WHEN '2' THEN 'F'                      
    ELSE EM.GenderID                      
    END,           -- [Gender]                      
   CASE EM.MaritalStatusID                      
    WHEN '3' THEN '1'                      
    WHEN '2' THEN '3'          
    WHEN '5' THEN '5'                      
    ELSE '4'                      
    END,           -- [MaritalStatus]                      
    EM.HandicapStatus,        -- Disabled                    
   EM.OrgDate1,          -- [HireDate]                  
   CASE WHEN EM.HireDate <> EM.OrgDate1 THEN EM.HireDate  ELSE NULL END,          -- [RehireDate]                       
   EM.AdjustedHireDate,        -- [SeniorityDate]                      
   CASE EM.ClassID                      
    WHEN '2' THEN '6'                      
    WHEN '12' THEN '6'                      
    ELSE '1'                      
    END,          -- [TimeStatus]                      
   CASE EM.PayCycleID                
    WHEN '70' THEN '4'                      
    WHEN '61' THEN '61'                      
    WHEN '62' THEN '62'                      
    ELSE ''                      
    END,          -- [PayFrequency]                      
   EM.AddressChangeDate,      -- [AddressEffectiveDate]                      
   REPLACE(EM.[Address],',',' '),    -- [HomeAddress1]                      
   REPLACE(EM.[Address2],',',' '),    -- [HomeAddress2]                      
   REPLACE(EM.City,',',' '),     -- [City]                      
   REPLACE(EM.[State],',',' '),     -- [State]                      
   REPLACE(EM.Zip,',',' '),      -- [Zip]                      
   REPLACE(EM.HomePhone,',',' '),    -- [HomePhone]                      
   REPLACE(EM.CellularPhone,',',' '),    -- [CellPhone]                      
   REPLACE(EM.WorkPhone,',',' '),    -- [WorkPhone]                      
   REPLACE(EM.Email,',',' '),     -- [Homeemail]                      
   CASE                      
    WHEN EM.PersonStatusID = '14'   THEN 'A'                      
    WHEN EM.PersonStatusID IN ('1','2')  THEN 'T'                      
    ELSE EM.PersonStatusID                      
    END,          -- [EmploymentStatus]                      
   CASE                      
    WHEN EM.PersonStatusID = '14'   THEN EM.HireDate                      
    WHEN EM.PersonStatusID = '1'   THEN EM.TerminationDate                      
    WHEN EM.PersonStatusID = '2'   THEN EM.DeathDate                      
    END,          -- [EmploymentStatusEffectiveDate]                      
   CASE                      
    WHEN EM.OrgField1ID = 'V' THEN '14'                      
    WHEN EM.OrgField1ID = 'C' THEN '12'                      
    WHEN EM.OrgField1ID = '0' THEN '6'                      
    WHEN EM.OrgField1ID = 'N' THEN ''                      
    END,          -- [TerminationReason]                      
   EM.TerminationDate,       -- [TerminationDate]                      
   CASE                      
    WHEN EM.OrgField1ID = 'V' THEN '1'                      
    WHEN EM.OrgField1ID = 'C' THEN '2'                      
    WHEN EM.OrgField1ID = '0' THEN '2'                      
    ELSE ''                      
    END,          -- [TermCode]                      
   EM.EmployersLocationName,     -- [DivisionCode]                      
   EM.LocationChangeDate,      -- [DivisionEffectiveDate]                      
   REPLACE(EM.Title,',',' '),         -- [EmploymentField1]                       
   REPLACE(EM.Department,',',' '),         -- [EmploymentField2]                      
 REPLACE(EM.InfoField1,',',' '),         -- [EmploymentField3]                      
   REPLACE(EM.InfoField2,',',' '),         -- [EmploymentField4]                      
   REPLACE(EM.PayCheckFreq,',',' '),         -- [EmploymentField5]                      
   REPLACE(EM.InfoField3,',',' '),         -- [BenefitField1]                      
   EM.ClassDate,        -- [BenefitField1EffectiveDate]                      
   '0',              -- [TesterYN]                      
   '1',           -- [AutoEnroll]                      
   '1'           -- [ImportOption]                      
 FROM BAFFInEmployees EM                      
 WHERE EM.mapJobsID = @intJobID                      
                      
IF @@ERROR != 0                
 BEGIN                      
  SET  @intError = 10                      
  GOTO  ERRORHANDLER                      
 END                      
                      
EXEC sp_dp_LogDataProcessorState @intJobID, @intLogLoadID, 0, @varStoredProc, @varLogMsg                      
                      
                      
                       
                      
                      
RETURN                      
                      
                      
     
ERRORHANDLER:                      
	--Get the SP Name
	Select @varSPName = OBJECT_NAME(@@PROCID)

                     
                      
 -- Store the Error Message in the var                      
 SELECT @varMessage =                       
  CASE @intError                      
   WHEN 1 THEN 'Error: There was a problem with ' + @varLogMsg + '.'                      
   END                      
        
--This will Raise the Error with the SP Name :: Error Message Set Above                      
 SET @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')                      
 RAISERROR(@varMessage, 16, 1)                      
                      
 RETURN 