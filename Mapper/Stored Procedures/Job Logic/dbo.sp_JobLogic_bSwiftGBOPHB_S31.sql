CREATE PROCEDURE [Stage].[sp_JobLogic_bSwiftGBOPHB_S31]                                                
  (                               
   @intClientID as int,                               
   @intJobID as int,                               
   @intSystemID as int,                               
   @intLogLoadID as int,                               
   @intTestMode as int,                               
   @intAuditMode as int,                               
   @intTrackChanges as int                               
  )                                                                                                                            
                                             
                                                
AS                                   
SET NOCOUNT ON                                                        
/******************************************************************                                                
Purpose : This proc will map GBOPHB data to the bSwift import spec                              
    Mapper Job : S31 OptLife - [2799]                                                  
                                                
Inputs  :                                 
   ClientID                                                
   JobID                                                
   LoadLogID                                                
   TestMode                                                
   AuditMode                                                
   TrackChanges                                                
                                                 
Returns :   None                                                
                                                
Authors : Daniel Eyre 23/Jan/2013                              
                                                
History :   Bobby Viall 26-Mar-2013                    
    added TermDate IS NULL condition to LS & LC Coverages                    
                              
            Patrick Killalea 02-April-2013                  
    Changed Phone to pull correctly QC# 175762                     
                    
   Patrick Killalea 05-April-2013                
 Modified join to DataIOSalary to only pull in BenefitBaseSalaries QC# 175958                 
 Modified join to DataIOMemberCoverage to ignore records with a ChoiceAmt = 0 and a NULL Term Date               
 Modified join to DataIOMemberCoverage to ignore records with a Term Date less than the current date   
 
   Patrick Killalea	22-May-2014
 Modified Spouse logic to only pull in 1 spouse to avoid duplicates QC# 192700           
                                                
Notes :                                                
                                                
*******************************************************************/                    
DECLARE @intError    int                                            
DECLARE @varMessage    varchar(255)                                            
DECLARE @varSPName    varchar(50)                                            
                                            
DECLARE @varStoredProc   varchar(200)                                            
DECLARE @varLogMsg    varchar(200)                     
                                                
BEGIN TRY                    
 SET @varStoredProc = 'sp_JobLogic_bSwiftGBOPHB_S31'                    
                     
 DECLARE @BenefitTable TABLE                              
  (                              
  MemberID VARCHAR(50),                              
  PlanID VARCHAR(50),                              
  CoverageEndDate VARCHAR(20),                              
  ChoiceAmount VARCHAR(100),                    
  CoverageChangeDate VARCHAR(20),                    
  ActiveBenefit BIT,                    
  TermDate VARCHAR(20)                           
  )                              
                               
 INSERT INTO @BenefitTable                               
                               
 SELECT  MC.MemberID  --MemberID                            
   ,MC.PlanID  --PlanID                             
   ,CONVERT(varchar(20),MC.CoverageEndDate, 101)  --CoverageEndDate                            
   ,MC.ChoiceAmt1  --ChoiceAmount                            
   ,CONVERT(varchar(20), MC.CoverageChangeDate, 101) --CoverageChangeDate                             
   ,CASE WHEN ISNULL(MC.CoverageEndDate,'12/31/9999') = '12/31/9999' THEN 1 ELSE 0 END  --ActiveBenefit                    
   ,CAST(ISNULL(MC.TerminationDate,'12/31/9999') AS DateTime) --TermDate                            
 FROM DataIOMemberCoverage MC                               
 INNER JOIN mapJobDataConfig Config                              
  ON MC.mapJobID  = Config.mapJobID                              
  AND MC.PlanID  = Config.Planid                              
 WHERE MC.mapJobID  = @intJobId                              
  AND MC.mapErrorCode IS NULL                              
  AND ISNULL(MC.TerminationDate,'12/31/9999') > GetDate()                             
                               
 DECLARE @employeeTable TABLE                              
 (                              
  SubscriberID VARCHAR(50)                              
  ,MemberID VARCHAR(50)                              
  ,SSN  VARCHAR(255)                              
  ,EEName VARCHAR(255)                              
  ,DOB VARCHAR(255)                              
  ,DOH VARCHAR(255)                              
  ,Gender VARCHAR(255)                        
  ,Salary VARCHAR(255)                              
  ,Address1 VARCHAR(255)                              
  ,Address2 VARCHAR(255)                              
  ,AddressCity VARCHAR(255)                              
  ,AddressState VARCHAR(255)                              
  ,AddressZip VARCHAR(255)                              
  ,Phone VARCHAR(255)                              
  ,TermDate VARCHAR(20)                              
  ,TermReason VARCHAR(255)                              
  ,EligbleDep1 VARCHAR(255)                              
  ,EligbleDep2 VARCHAR(255)                              
  ,EffectiveDate VARCHAR(20)                              
 )                              
                               
 INSERT INTO @EmployeeTable                               
 (                              
  SubscriberID                        
  ,MemberID                              
  ,SSN                              
  ,EEName                              
  ,DOB                              
  ,DOH                              
  ,Gender                              
  ,Salary                              
  ,Address1                              
  ,Address2                              
  ,AddressCity                              
  ,AddressState                              
  ,AddressZip                              
  ,Phone                              
  ,TermDate                              
  ,TermReason                              
  ,EligbleDep1                              
  ,EligbleDep2                              
  ,EffectiveDate                              
 )                              
                                
 SELECT distinct                              
 ME.SUBSCRIBERID                              
 ,ME.MemberID                              
 ,ME.SSN --SSN                              
 , REPLACE(ME.NameLast + ',' +ME.NameFirst , ' ', '')+ ' '+LEFT(ME.NameMiddle, 1)  --EEName                              
 , CONVERT(varchar(20),ME.BirthDate,101) --DOB                              
 , CONVERT(varchar(20),MA.SeniorityDate,101) --DOH                              
 , ME.GenderCode --Gender                              
 , CONVERT(DECIMAL(9,2), SAL.SalaryValue) --SALARY                              
 , ME.Address1 AS Address1--Address1                              
 , ME.Address2 AS Address2--Address2                               
 , ME.City AS AddressCity--AddressCity                              
 , ME.State AS AddressState--AddressState                              
 , left(ME.Zip,5) AS AddressZip--AddressZip                              
 , CASE WHEN ME.HomePhone IS NOT NULL THEN ME.HomePhone ELSE '' END --Phone                              
 , CASE ME.EmploymentStatusCode --TermDate                              
  WHEN '0'                               
  THEN CASE                              
  WHEN MA.TerminationReason = 1 THEN CONVERT(varchar(20),ME.TerminationDate,101)                              
  WHEN MA.TerminationReason = 2 THEN CONVERT(varchar(20),ME.RetirementDate,101)                              
  WHEN MA.TerminationReason = 4 THEN CONVERT(varchar(20),ME.DeathDate,101)                              
  ELSE ''                              
    END                               
  WHEN '3' THEN CONVERT(varchar(20),ME.RetirementDate,101)                              
  WHEN '1'                              
  THEN                         
CASE                         
   WHEN ME.ClassCode = '85032'                        
    THEN (SELECT CoverageEndDate FROM @BenefitTable WHERE PlanID=70621 AND MEMBERID = ME.MEMBERID)                               
   WHEN ME.ClassCode != '85032'                        
    THEN (SELECT CoverageEndDate FROM @BenefitTable WHERE ActiveBenefit=0 And PlanID=70621 AND MEMBERID = ME.MEMBERID)                        
  END                               
 ELSE ''                              
 END                              
 , CASE ME.EmploymentStatusCode --TermReason                              
  WHEN '0'                              
   THEN CASE                
  WHEN MA.TerminationReason = 1 THEN 'TE'                              
  WHEN MA.TerminationReason = 2 THEN 'RT'                              
  WHEN MA.TerminationReason = 4 THEN 'DT'                              
  ELSE ''                              
    END                               
  WHEN '1'                              
   THEN CASE                              
  WHEN ME.ClassCode = '85032' THEN 'IN'                             
  WHEN EXISTS (SELECT CoverageEndDate FROM @BenefitTable WHERE ActiveBenefit=0 And PlanID=70621 AND MEMBERID = ME.MEMBERID) THEN 'DC'                              
  END                               
  WHEN '3' THEN 'RT'                              
  ELSE ''                              
 END                               
 ,--TODO check if this is correct add to employee                              
 CASE                               
 WHEN EXISTS (SELECT CoverageEndDate FROM @BenefitTable WHERE ActiveBenefit=1 And PlanID=71284 AND MEMBERID = ME.MEMBERID)  THEN 'Y' --Eligble Dep 1                               
 WHEN EXISTS (SELECT CoverageEndDate FROM @BenefitTable WHERE ActiveBenefit=0 And PlanID=71284 AND MEMBERID = ME.MEMBERID)  THEN 'N'                               
 WHEN NOT EXISTS (SELECT CoverageEndDate FROM @BenefitTable WHERE PlanID=71284 AND MEMBERID = ME.MEMBERID) THEN 'N'                            
 ELSE ''                               
 END                              
                               
 ,--TODO check if this is correct add to employee                              
 CASE                               
 WHEN EXISTS (SELECT CoverageEndDate FROM @BenefitTable WHERE ActiveBenefit=1 And PlanID=75649 AND MEMBERID = ME.MEMBERID)  THEN 'Y' --Eligble Dep 2                               
 WHEN EXISTS (SELECT CoverageEndDate FROM @BenefitTable WHERE ActiveBenefit=0 And PlanID=75649 AND MEMBERID = ME.MEMBERID)  THEN 'N'                              
 WHEN NOT EXISTS (SELECT CoverageEndDate FROM @BenefitTable WHERE PlanID=756459 AND MEMBERID = ME.MEMBERID) THEN 'N'                            
                             
 ELSE ''                               
 END                              
 ,CASE WHEN (ME.EmploymentStatusCode = '1' AND ME.ClassCode != '85032' )                              
  THEN( SELECT MAX(CoverageChangeDate)                               
    FROM @BenefitTable                              
    WHERE MemberId = ME.MemberId)                              
  END                               
 FROM dbo.DataIOMember ME                              
 INNER JOIN dbo.DataIOMemberAdditionalInfo MA                               
 ON ME.mapJobID = MA.mapJobID                              
 AND ME.MemberID = MA.MemberID                              
 INNER JOIN @BenefitTable BenTable                              
 ON MA.MemberID = BenTable.MemberID                              
 INNER JOIN dbo.DataIOSalary SAL                              
 ON MA.mapJobID = SAL.mapJobID                              
 AND ME.MemberID = SAL.MemberID                              
 AND SAL.mapErrorCode IS NULL                  
 AND SAL.SalaryName = 'benefitBaseSalary'                            
 WHERE                               
 ME.mapJobId = @intJobId                         
 AND ME.RelationCode=1                              
 AND ME.ClassCode != '84745'      
 AND ME.MemberID != 6426092                             
                               
 --------------------------------------------------------------------------                              
 --Spouse                               
 --------------------------------------------------------------------------                              
                               
                               
 DECLARE @spouseTable TABLE                              
 (                              
  SubscriberID VARCHAR(50)                              
  ,MemberId VARCHAR(50)           ,SpouseName VARCHAR(255)                              
  ,Rel VARCHAR(255)                              
  ,Sex VARCHAR(255)                              
  ,SpouseDOB VARCHAR(20)                              
  ,SpouseStatus VARCHAR(255)                              
 )                              
                               
 INSERT INTO @SpouseTable                        (                              
  SubscriberID                              
  ,MemberId                              
  ,SpouseName                              
  ,Rel                              
  ,Sex                              
  ,SpouseDOB                              
  ,SpouseStatus                    
  )                              
 SELECT DISTINCT                               
  ME.SubscriberID,                              
  ME.MemberID,                              
  ME.NameFirst  --SpouseName                              
  ,CASE WHEN ME.GenderCode = 'M'--Rel                               
   THEN 'H'                               
   ELSE 'W'                               
   END                              
  ,ME.GenderCode --Sex                               
  ,CONVERT(varchar(20),ME.BirthDate,101)  --SpouseDOB                               
  , '' --SpouseStatus (populated by track changes)                              
 FROM DataIOMember ME                              
 INNER JOIN @employeeTable EE                     
  ON ME.SubscriberID=EE.MemberID                              
 INNER JOIN @BenefitTable BenTable                               
  ON BenTable.PlanId   = '71284'                     
  AND BenTable.ActiveBenefit = 1                     
  AND BenTable.MemberID  = ME.SubscriberID                              
 WHERE ME.mapJobId    = @intJobId                              
  AND ME.RelationCode   = 7                              
  AND ME.MemberID NOT IN (6446039,6758993)
  And (   ME.DependentStatusCode = 0	--P Killalea (May 22) QC#192700
   or (Select Count (*)   
   from DataIOMember DEP2  
   Where EE.MemberID=DEP2.SubscriberID  
   AND DEP2.mapJobID = @intJobID  
   AND DEP2.RelationCode = 7) <= 1)    
                               
                               
 ---------------------------------------------------------------------------------------------                              
 --INSERT INTO DataIOGenericBSWIFT                              
 ---------------------------------------------------------------------------------------------                              
                               
                               
                               
 INSERT INTO DataIOGenericBSWIFT                              
    ([mapDataChangeDate]                              
    ,[mapJobID]                          
    ,[mapJobRunLogID]                              
,[mapDirectionFlag]                              
    ,[mapSystemID]                              
    ,[mapClientID]                              
    ,[mapRecordType]                              
    ,[mapActionCode]                              
    ,[mapErrorCode]                              
    ,[KeyField1]                              
    ,[KeyField2]                              
    ,[KeyField3]                              
    ,[Field1]                              
    ,[Field2]                           
    ,[Field3]                              
    ,[Field4]                              
    ,[Field5]                              
    ,[Field6]                              
    ,[Field7]                              
    ,[Field8]                              
    ,[Field9]                              
    ,[Field10]                              
    ,[Field11]                              
    ,[Field12]                              
    ,[Field13]                              
    ,[Field14]                              
    ,[Field15]                              
 ,[Field16]                              
    ,[Field17]       
    ,[Field18]                              
    ,[Field19]                              
    ,[Field20]                              
    ,[Field21]                              
    ,[Field22]                              
    ,[Field23]                              
    ,[Field24]                              
    ,[Field25]                              
    ,[Field26]                              
    ,[Field27]                              
    ,[Field28]                              
    ,[Field29]                              
    ,[Field30]                              
    ,[Field31]                              
    ,[Field32]                              
    ,[Field33]                     
    ,[Field34]                              
    ,[Field35]                              
    ,[Field36]                              
    ,[Field37]                              
    ,[Field38]                              
    ,[Field39]                              
    ,[Field40]                              
    ,[Field41]                     
    ,[Field42])                              
                               
 SELECT DISTINCT                              
  getDate() --MapRecordChangeDate                              
 ,@intJobId --MapJobID                              
 ,@intLogLoadID -- MapJobRunLogID                              
 ,'0'--MapDirectionFlag                              
 ,@intSystemID --MapSystemID                 
 ,@intClientID --MapClientID                              
 ,'D' --MapRecordType                              
 ,null --MapActionCode                              
 ,null --MapErrorCode                              
 ,EETable.MemberId--keyField1                              
 ,EETable.MemberId--keyField2                              
 ,EETable.MemberId--keyField3                              
 ,'128890' as Policy                              
 ,'0601' as Div                               
 ,EETable.SSN                              
 , '' as AddressChange --TODO                              
 , '' as CoverageChange --TODO                               
 ,EETable.EEName                      
 ,EETable.DOB                       
 ,EETable.DOH                               
 ,EETable.EffectiveDate                                 
 ,EETable.Gender                               
 ,'1000' as Class                              
 ,EETable.Salary                               
 ,'A' as SalaryMode                              
 , EETable.EligbleDep1                               
 , EETable.EligbleDep2                               
 , CASE EETable.EligbleDep1 --Family Indicator                               
  WHEN 'Y' THEN                               
   CASE EETable.EligbleDep2                                
    WHEN 'Y' THEN 'A' --Entire Family                      
    WHEN 'N' THEN 'B' -- Employee And Spouse                              
   END                              
  WHEN 'N' THEN                               
   CASE EETable.EligbleDep2                               
    WHEN 'N' THEN 'C' --Employee Only                              
    WHEN 'Y' THEN 'D' --Empoyee and Children Only                              
   END                           
  END AS FamilyIndicator                               
 , CASE WHEN 'NEW RECORD OR' = 'FIRST TIME' THEN 'A' ELSE '' END AS Status --STATUS //TODO                              
 , 'B' AS RT_TP                              
 , SPTable.SpouseName                               
 , SPTable.Rel                              
 , SPTable.Sex                              
 , SPTable.SpouseDOB                               
 , SPTable.SpouseStatus                              
 ,(SELECT ActiveBenefit FROM @BenefitTable WHERE PlanId = '75649' AND MemberId = EETable.MemberId)AS Child  --CHILD                              
 , '04' AS BillMode--BILL MODE                              
 , CASE --SYNC MONTH                                
  WHEN DATEPART(month,EETable.EffectiveDate) <= '9' THEN convert(varchar(2),DATEPART(month,EETable.EffectiveDate))                              
   ELSE  --1-9 for January to Sep, O for October, N for November and D for December                              
   CASE DATEPART(month,EETable.EffectiveDate)                              
    WHEN '10' THEN 'O'                              
    WHEN '11' THEN 'N'                              
    WHEN '12' THEN 'D'                              
   END                               
  END AS SyncMonth                              
 ,(SELECT ChoiceAmount FROM @BenefitTable WHERE PlanID = '70621' AND MemberId = EETable.MemberId)AS LMCoverage --LM Coverage                              
 ,(SELECT ChoiceAmount FROM @BenefitTable WHERE PlanID = '71076' AND MemberId = EETable.MemberId)AS AMCoverage --AM Coverage                              
 ,(SELECT ChoiceAmount FROM @BenefitTable WHERE PlanID = '71284' AND MemberId = EETable.MemberId AND TermDate >= CAST('12/31/9999' AS datetime))AS LSCoverage --LS Coverage                              
 ,'' AS ASCoverage                               
 ,(SELECT ChoiceAmount FROM @BenefitTable WHERE PlanID = '75649' AND MemberId = EETable.MemberId AND TermDate >= CAST('12/31/9999' AS datetime))AS LCCoverage --LC Coverage                              
 ,'' AS ACCoverage                              
 ,'' AS AddressOptions                              
 ,EETable.Address1                         
 ,EETable.Address2                              
 ,EETable.AddressCity                              
 ,EETable.AddressState                              
 ,EETable.AddressZip                              
 ,'' AS Name2                              
 ,EETable.Phone                              
 ,EETable.TermDate                              
 ,EETable.TermReason                              
                               
 FROM @EmployeeTable EETABLE                              
 LEFT JOIN @SpouseTable SPTable                              
  ON EETable.subscriberId = SPTable.SubscriberId            
 LEFT JOIN @BenefitTable BenTable                              
  ON  EETable.MemberID = BenTable.MemberID        
                             
                                                      
                                  
END TRY                                                              
                                                              
 BEGIN CATCH                                                  
	--Get the SP Name
	Select @varSPName = OBJECT_NAME(@@PROCID)
                                                              
   -- Store the Error Message in the var               
   SELECT @varMessage = 'Error Number is:' + + Cast(ERROR_NUMBER()  as varchar) + ';Error Message is: ' + ERROR_MESSAGE() + ';Error At Line:' + Cast(ERROR_LINE()  as varchar)                                                              
                                                              
   --This will Raise the Error with the SP Name :: Error Message Set Above                                                              
   SET @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')                                                              
                                                           
   /*************************************************************************                                                              
    Log Error and Conclude Job Logging to mapDataProcessorMonitor                  
   *************************************************************************/                                          
   EXEC sp_dp_LogDataProcessorState @intJobID, @intLogLoadID, 0, 'Error', @varMessage, 0 ,0                                                              
                                                       
   RAISERROR(@varMessage, 16, 1)                                                              
                                                              
 END CATCH 