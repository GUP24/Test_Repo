Create Procedure [stage].sp_CustomJobLogic_GBOPHB_S30                                                                                                                                                           
      (                                                                                                                                                                              
       @intClientID    as int,                                                                                                                                                                               
       @intJobID      as int,                                                                                                                                                                            
       @intSystemID  as int,                                                                                                                                                                            
       @intJobRunLogID  as int,                                                                                                                                                                            
       @intTestMode    as int,                                                                                                                                                                              
       @intAuditMode    as int,                                                                                                                                                                              
       @intTrackChanges as int                                                                                                                                                                              
      )                                                                                                                                                                              
                                                                                                                                                                            
As                                                                                                                       
                                                                                                                              
/******************************************************************                                                                                                                              
Purpose :                                                                                                   
Update S10 Fields                                                                                    
                                                                                                                            
Returns : None                                                                                                                              
                                                                                                                              
Authors : Gaye Finn 03/06/2013                                                                                                               
                                                                                                                              
History:                                                                                                                               
                                                                                        
  04/04/2013 Update to Salary Type (QC#175957)      
      
      
  06/19/2013 Modified to use CoverageBeginDatre instead of Change Date (QC#179207)                                 
  02/20/2017 S.Powell  Changed to use Job Data Config for class assignements (QC #207156) 
Notes:      
       
	                                
                                            
*******************************************************************/                                        
                                  
                       
 Declare @intError int                                                   
 Declare @varMessage varchar(255)                                                                          
 Declare @varSPName varchar(50)                                                                      
                                                                   
 Declare @varStoredProc varchar(200)                                                                                                
 Declare @varLogMsg  varchar(500)                                                                                                                     
 Declare @varDWGroupID varchar(20)                                                                                                                                 
 Declare @key   varchar(30)                                                                           
 Declare @DetailRecords int                                                                      
 DECLARE @iRowCount INT                                                                               
/*                                                                                                                              
 DECLARE @intClientID  int                                                                       
 DECLARE @intJobID   int                                                                       
 DECLARE @intJobRunLogID  int                                                                                     
 DECLARE @intTestMode  int                                                                                                                           
 DECLARE @intAuditMode  int                                                                                                                              
 DECLARE @intTrackChanges int                                                                                                                              
                                                                                             
 SET  @intClientID  = 7024                                                                                                                             
 SET  @intJobID    = 2884                                                                                                                        
 SET  @intJobRunLogID  = -1                                                                                                               
 SET  @intTestMode   = 0                                                                                                                           
 SET  @intAuditMode  = 0                                                                                                                              
 SET  @intTrackChanges = 1                                                                                                                 
*/                                                                                                                              
                                                                                                                                                                  
                                                                           
BEGIN TRY                                                                                     
                                                                                                                
SET @varStoredProc = 'sp_CustomJobLogic_GBOPHB_S30'                              
                          
                    
/******************************************************************                            
Create Temp Table to store Benefit List                          
*******************************************************************/                            
Set @varLogMsg = 'Create Temp Table to store Benefit List'                            
	IF OBJECT_ID('tempdb..#BenefitTable') IS NOT NULL 	DROP TABLE #BenefitTable;                            
                          
CREATE  TABLE #BenefitTable                                    
(                           
mapRecordID BIGINT,                    
MemberID VARCHAR(50),                                    
BenefitID VARCHAR(50),                                    
CoverageEndDate VARCHAR(20),                            
CoverageBeginDate VARCHAR(20),                     
ActiveBenefit BIT                                    
)                                    
                                    
INSERT INTO #BenefitTable                                     
                        
SELECT                            
 MC.mapRecordID                                  
,MC.MemberID                            
,MC.BenefitID                                  
,CONVERT(varchar(20),MC.CoverageEndDate, 101)  --CoverageEndDate                            
,CONVERT(varchar(20), MC.CoverageBeginDate, 101) --CoverageBeginDate                                   
,CASE WHEN ISNULL(MC.CoverageEndDate,'12/31/9999') < DATEADD(DAY,15,GetDate()) THEN 0 ELSE 1 END  --ActiveBenefit                                  
FROM                                    
DataIOMemberCoverage MC                                     
WHERE            MC.mapJobID = @intJobId                                    
AND                                    
MC.mapErrorCode IS NULL                                    
AND                          
MC.BenefitID IN (6,8,9,10,105,119)                              
                          
Set @varLogMsg = 'Create Temp Table to store Benefit List'                            

Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg                                   

IF OBJECT_ID('tempdb..#BenefitClass') IS NOT NULL
        DROP TABLE #BenefitClass;      
                          
CREATE  TABLE #BenefitClass                                    
(                           
mapRecordID BIGINT,                    
SubscriberID VARCHAR(50),                                    
RelationCode VARCHAR(50),                                    
ClassCode VARCHAR(20)                            
)                                    

INSERT INTO #BenefitClass                                     
                       
SELECT                            
 DM.mapRecordID                                  
,DM.SubscriberID                            
,DM.RelationCode
,DM.ClassCode                                  

FROM                                    
DataIOMember DM                                     
WHERE            DM.mapJobID = @intJobId                                    
and DM.Classcode is not NULL                                  
                            
Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg                                   
                                  
                                  
/******************************************************************                            
Create Temp Table to store EE List                          
*******************************************************************/                            
Set @varLogMsg = 'Create Temp Table to store EE List'               
	IF OBJECT_ID('tempdb..#EETable') IS NOT NULL	DROP TABLE #EETable;    
 
                                    
CREATE  TABLE #EETable                                     
(                                    
  SubscriberID VARCHAR(50)                                    
 ,MemberID VARCHAR(50)                                    
 ,SSN  VARCHAR(255)                                    
 ,FirstName VARCHAR(255)                            
 ,MiddleName VARCHAR(255)                             
 ,LastName VARCHAR(255)                           
 ,Suffix VARCHAR(255)                                     
 ,DOB DATETIME                                 
 ,DOH DATETIME                                   
 ,Gender VARCHAR(255)                           
 ,MaritalStatusCode VARCHAR(50)                                    
 ,Salary VARCHAR(255)                                    
 ,DeathDate DATETIME                          
 ,RetirementDate DATETIME                          
 ,TerminationDate DATETIME                                
 ,TermReason VARCHAR(255)                          
 ,LocationCode VARCHAR (255)                          
                             
)                                    
                                    
INSERT INTO #EETable                                     
(                                    
  SubscriberID                                   
 ,MemberID                                  
 ,SSN                                     
 ,FirstName                            
 ,MiddleName                            
 ,LastName                         
 ,Suffix                                   
 ,DOB                                  
 ,DOH                                  
 ,Gender                           
 ,MaritalStatusCode                      
 ,Salary                                   
 ,DeathDate                           
 ,RetirementDate                           
 ,TerminationDate                                
 ,TermReason                           
 ,LocationCode                                    
)                  
                                     
SELECT DISTINCT                                    
 ME.SubscriberID                            
,ME.MemberID                                    
,ME.SSN                           
,ME.NameFirst                          
,ME.NameMiddle                          
,ME.NameLast                        
,ME.NameSuffix                                
,ME.BirthDate                                  
,MA.SeniorityDate                                  
,ME.GenderCode                            
,ME.MaritalStatusCode                                
,CONVERT(DECIMAL(9,2), SAL.SalaryValue)                                    
,ME.DeathDate                                 
,ME.RetirementDate                                   
,ME.TerminationDate                                  
,CASE                                   
  WHEN                                             
  (ME.EmploymentStatusCode=0 AND                                             
   ME.RetirementDate < DATEADD(DAY,15,GetDate()) AND                            
   MA.TerminationReason=2 )                            
  THEN 'RT'                              
                              
  WHEN                                             
  (ME.EmploymentStatusCode=0 AND                                             
   ME.DeathDate < DATEADD(DAY,15,GetDate())   AND                            
   MA.TerminationReason=4 )                            
  THEN 'DT'                                 
                              
                              
  WHEN                                             
  (ME.EmploymentStatusCode=0 AND                                             
   ME.TerminationDate < DATEADD(DAY,15,GetDate()) AND                            
   ISNULL(MA.TerminationReason,'') NOT IN (2,4))                            
  THEN 'TE'                               
                              
   WHEN                                             
  (ME.EmploymentStatusCode=1 AND                             
   ME.ClassCode IN (85032 ,84746) AND                            
   MC8.ActiveBenefit=0 AND                            
   ISNULL(MA.TerminationReason,'') NOT IN (2,4))                            
  THEN 'IN'                                 
   END                                      
,ME.LocationCode2                          
                          
FROM dbo.DataIOMember ME                                    
INNER JOIN dbo.DataIOMemberAdditionalInfo MA                                     
ON ME.mapJobID = MA.mapJobID                                    
AND ME.MemberID = MA.MemberID                                    
LEFT JOIN #BenefitTable MC8                                    
ON MA.MemberID = MC8.MemberID AND MC8.BenefitID=8                                   
INNER JOIN #BenefitTable BEN                                   
ON MA.MemberID = BEN.MemberID                           
LEFT JOIN DataIOSalary SAL                            
 On ME.MemberID = SAL.MemberID                            
 And ME.mapJobID = SAL.mapJobID                            
 And SAL.mapErrorCode Is Null                            
 and SAL.SalaryName = 'benefitBaseSalary'                                     
WHERE                                     
ME.mapJobId = @intJobId                                    
AND                           
ME.RelationCode=1                                    
                          
                           
Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg                              
                             
                                  
                                  
/******************************************************************                            
Insert Data into eEnroll Table                          
*******************************************************************/                            
Set @varLogMsg = 'Insert Data into eEnroll Table'                                   
                             
                                                                                 
INSERT INTO DataIOeEnroll                            
 ([mapDataChangeDate],                             
 [mapJobID],                             
 [mapJobRunLogID],                             
 [mapDirectionFlag],                           
 [mapSystemID],                             
 [mapClientID],                             
 [mapRecordType],                             
 [SubscriberID],                             
 [MemberID],                             
 [PolicyNumber],                             
 [eeMemberID],                             
 [DOH],                             
 [Division],                             
 [Salary],                            
 [SalaryMode],                             
 [FirstName],                            
 [MiddleName],                             
 [LastName],                             
 [Suffix],                             
 [Gender],                             
 [MaritalStatus],                            
 [DOB],                             
 [Class],                            
 [SpouseCoverage],                            
 [SpouseFirstName],                            
 [SpouseGDR],                            
 [SpouseDOB],                            
 [ChildCoverage] ,                        
 [TermReason],                            
 [TermDate]                           
)                          
(                          
SELECT DISTINCT                             
 getDate(),                             
 @intJobID,                             
 @intJobRunLogID,                             
 '0',                             
 @intSystemID,                             
 @intClientID,                             
 'Ee',                             
 EE.SubscriberID,                             
 EE.MemberID,                             
 '128889',                             
 EE.[SSN],                             
 CONVERT(VARCHAR(10),EE.DOH,101),                            
 LEFT([CLO].[LocationSubCode1],10),                           
 EE.Salary,                             
 'A',                            
 LEFT(EE.FirstName,30),                             
 LEFT(EE.MiddleName, 30),                            
 LEFT(EE.LastName,   30),                          
 LEFT(EE.Suffix, 30),                            
 EE.Gender,                             
 CASE WHEN EE.[MaritalStatusCode]=3 THEN 'Y' ELSE 'N' END,                            
 CONVERT(varchar, EE.DOB, 101),    
 JDC.field2,                           
 --CASE                             
 -- WHEN                             
 -- (MC105.mapRecordID IS NULL) AND (MC10.ActiveBenefit=1) AND (MCE.Answer IN ('LAY','CLERGY')) AND                              
 -- (                          
 -- (MC8.ActiveBenefit=1) OR                          
 -- (MC8.mapRecordID IS NULL AND MC6.ActiveBenefit=1)                          
 -- )                             
 -- THEN '1001'                            
 -- WHEN                             
 -- (MC105.mapRecordID IS NULL) AND (MC10.ActiveBenefit=1) AND (MCE.Answer IN ('LAY','CLERGY')) AND                           
 -- (                            
 -- (MC8.mapRecordID IS NULL AND MC6.mapRecordID IS NULL) OR                            
 -- (MC8.ActiveBenefit=0  AND MC6.mapRecordID IS NULL) OR                      
 -- (MC8.mapRecordID IS NULL AND MC6.ActiveBenefit=0)                             
 -- )                            
 -- THEN '0001'                            
     
 -- WHEN                             
 -- (MC105.mapRecordID IS NULL) AND (MCE.Answer IN ('LAY','CLERGY')) AND                             
 -- (                            
 -- (MC8.ActiveBenefit=1  AND MC10.mapRecordID IS NULL) OR                            
 -- (MC8.ActiveBenefit=1  AND MC10.ActiveBenefit=0) OR                            
 -- (MC8.mapRecordID IS NULL AND MC6.ActiveBenefit=1 AND MC10.mapRecordID IS NULL) OR                            
 -- (MC8.mapRecordID IS NULL AND MC6.ActiveBenefit=1 AND MC10.ActiveBenefit=0 )                            
 -- )                           
 -- THEN '1000'                            
 -- WHEN                             
 -- (MC105.mapRecordID IS NOT NULL) AND (MCE.Answer ='LAY') AND                             
 -- (                            
 -- (MC105.ActiveBenefit=1 AND MC8.mapRecordID IS NULL AND MC6.mapRecordID IS NULL AND MC10.mapRecordID IS NULL) OR                            
 -- (MC105.ActiveBenefit=1 AND MC8.ActiveBenefit=0) OR                            
 -- (MC105.ActiveBenefit=1 AND MC8.mapRecordID IS NULL AND MC6.ActiveBenefit=0) OR                            
 -- (MC105.ActiveBenefit=1 AND MC8.mapRecordID IS NULL AND MC6.mapRecordID IS NULL AND MC10.ActiveBenefit=0 ) OR                            
 -- (MC105.ActiveBenefit=0)                              
 -- )                           
 -- THEN '2000'                            
 --WHEN                             
 -- (MC105.mapRecordID IS NOT NULL) AND (MCE.Answer ='CLERGY') AND                              
 -- (                            
 -- (MC105.ActiveBenefit=1 AND MC8.mapRecordID IS NULL AND MC6.mapRecordID IS NULL AND MC10.mapRecordID IS NULL) OR                            
 -- (MC105.ActiveBenefit=1 AND MC8.ActiveBenefit=0) OR                            
 -- (MC105.ActiveBenefit=1 AND MC8.mapRecordID IS NULL AND MC6.ActiveBenefit=0) OR                            
 -- (MC105.ActiveBenefit=1 AND MC8.mapRecordID IS NULL AND MC6.mapRecordID IS NULL AND MC10.ActiveBenefit=0 ) OR                            
 -- (MC105.ActiveBenefit=0)                              
 -- )                       
 -- THEN '3000'                            
 --END,                            
 CASE WHEN (MC119.ActiveBenefit=1) THEN 'Y' ELSE 'N' END,                            
 CASE WHEN (MC119.ActiveBenefit=1) THEN DEP.NameFirst END,                            
 CASE WHEN (MC119.ActiveBenefit=1) THEN DEP.GenderCode END,                            
 CASE WHEN (MC119.ActiveBenefit=1) THEN CONVERT(VARCHAR(10),DEP.BirthDate,101) END,                            
 CASE WHEN (MC9.ActiveBenefit=1) THEN 'Y' ELSE 'N' END,                            
 EE.TermReason,                          
 CONVERT(VARCHAR(10),CASE EE.TermReason                          
   WHEN 'RT' THEN CONVERT(VARCHAR(10),EE.RetirementDate,101)                          
   WHEN 'DT' THEN CONVERT(VARCHAR(10),EE.DeathDate,101)                          
   WHEN 'TE' THEN CONVERT(VARCHAR(10),EE.TerminationDate,101)                          
   WHEN 'IN' THEN CONVERT(VARCHAR(10),ISNULL(MC8.CoverageEndDate,MC6.CoverageEndDate) ,101)                          
   END,101)                              
                           
From #EETable EE                            
                      
LEFT JOIN DataIOClientLocation CLO  ON EE.LocationCode = CLO.LocationID AND CLO.mapJobID   =@intJobID                          
LEFT JOIN DataIOMemberCustomEmployment MCE ON MCE.MemberID = EE.MemberID AND MCE.mapJobID=@intJobID AND MCE.fieldID=2                          
LEFT JOIN DataIOMember DEP
	ON	EE.MemberID=DEP.SubscriberID
	AND DEP.mapJobID  = @intJobID  
	AND DEP.RelationCode IN (7,8)                                
	And (   DEP.DependentStatusCode = 0
		 or (Select Count (*) 
			from DataIOMember DEP2
			Where EE.MemberID=DEP2.SubscriberID
			AND DEP2.mapJobID = @intJobID
			AND DEP2.RelationCode IN (7,8)) <= 1)
	And Dep.mapRecordId = (Select Max (Dep2.MapRecordId)
							from DataIOMember DEP2
							Where EE.MemberID=DEP2.SubscriberID
								AND DEP2.mapJobID  = @intJobID  
								AND DEP2.RelationCode IN (7,8)                                
								And (   DEP2.DependentStatusCode = 0
									 or (Select Count (*) 
										from DataIOMember DEP3
										Where EE.MemberID=DEP3.SubscriberID
										AND DEP3.mapJobID = @intJobID
										AND DEP3.RelationCode IN (7,8)) <= 1))
LEFT JOIN #BenefitTable MC6                                            
ON MC6.MemberID = EE.MemberID AND MC6.BenefitID=6                              
LEFT JOIN #BenefitTable MC8                                            
ON MC8.MemberID = EE.MemberID AND MC8.BenefitID=8                             
LEFT JOIN #BenefitTable MC9      
ON MC9.MemberID = EE.MemberID AND MC9.BenefitID=9                             
--LEFT JOIN #BenefitTable MC10                                            
--ON MC10.MemberID = EE.MemberID AND MC10.BenefitID=10                            
LEFT JOIN #BenefitTable MC119                                            
ON MC119.MemberID = EE.MemberID AND MC119.BenefitID=119                              
--LEFT JOIN #BenefitTable MC105                                            
--ON MC105.MemberID = EE.MemberID AND MC105.BenefitID=105 
left join #BenefitClass BC
on EE.MemberID = BC.SubscriberID
and BC.RelationCode = 1    
left join mapJobDataConfig JDC                   
on JDC.mapJobID   =@intJobID
	and jdc.mapJobDataConfigDetailID = 130 
	and jdc.ActiveConfiguration = 1
	and MCE.Answer = JDC.Field3 
	and CLO.LocationSubCode1 = JDC.Field1 
	and BC.ClassCode = JDC.Field4                               
)                            
                       
                           
Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg                               
                  
                        
/******************************************************************                            
Update Effective Date Field                          
*******************************************************************/                            
Set @varLogMsg = 'Update Effective Date Field'                          
                              
UPDATE DataIOeEnroll                          
SET                          
EffectiveDate=CONVERT(VARCHAR(10),dbo.mapMaxDate(MC6.CoverageBeginDate,dbo.mapMax3Date(MC8.CoverageBeginDate,MC10.CoverageBeginDate,MC105.CoverageBeginDate)),101)                          
From DataIOeEnroll D                           
LEFT JOIN #BenefitTable MC6                                     
ON MC6.MemberID = D.MemberID  AND MC6.BenefitID=6                            
LEFT JOIN #BenefitTable MC8                                     
ON MC8.MemberID = D.MemberID  AND MC8.BenefitID=8                           
LEFT JOIN #BenefitTable MC10                                     
ON MC10.MemberID = D.MemberID  AND MC10.BenefitID=10                           
LEFT JOIN #BenefitTable MC105                                     
ON MC105.MemberID = D.MemberID  AND MC105.BenefitID=105                            
WHERE                          
D.mapJobID=@intJobID                                                                             
                           
                           
Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg                           
                                       
END TRY                                                                          
                                                       
BEGIN CATCH                                                                                                
                                                                                                                
                                                                                                                            
                                                                                                                               
                                                                                                                            
	--Get the SP Name
	Select @varSPName = OBJECT_NAME(@@PROCID)                                                                                       
                                    
 -- Store the Error Message in the var                                                                                                                            
   SELECT @varMessage = 'Error Number is:' + + Cast(ERROR_NUMBER()  as varchar) + ';Error Message is: ' + ERROR_MESSAGE() + ';Error At Line:' + Cast(ERROR_LINE()  as varchar)                                                                                
  
    
      
        
          
            
              
                
                  
                    
                      
                        
                          
                             
                             
                                
                                   
                                    
                                      
                                        
                                          


										  
      
--This will Raise the Error with the SP Name :: Error Message Set Above                                                                                                                   
   SET @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')                                                                                                                            
                                                                                    
   /*************************************************************************                                                                
    Log Error and Conclude Job Logging to mapDataProcessorMonitor                                 *************************************************************************/                                 
        
          
            
              
                
                  
                    
   EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, 'Error', @varMessage, 0 ,0                                                                             
                                                                                                         
                                                                           
   RAISERROR(@varMessage, 16, 1)                                                                                           
                                                                                                                  
 END CATCH
Go

exec dba.stagetodbo
go