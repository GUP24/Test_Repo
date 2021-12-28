create procedure stage.sp_JobLogic_bSwift_RockyMountainCollege_eEnroll2_E02                       
 (                          
  @intClientID    as int,                           
  @intJobID      as int,                        
  @intSystemID  as int,                         
  @intLogLoadID    as int,                          
  @intTestMode    as int,                          
  @intAuditMode    as int,                          
  @intTrackChanges as int                        
 )                          
                        
AS                        
                        
/******************************************************************                        
Purpose : Update MemberID's and Data coming in from MemberCoverage to stop PlanID being used as a Keyfield                         
          Update Spouse information              
          Update PlanID information for a number of fields specific to each PlanID   
          Update AddType Field  
                     
Inputs  :   ClientID                        
   JobID                        
   LoadLogID                        
   TestMode                        
   AuditMode                        
   TrackChanges                        
                          
Returns :   None                        
                        
Authors : Larry Huse 6/16/17 - QC 207484                      
                        
History : 

Notes :                        
                        
*******************************************************************/                        
                        
DECLARE @intError    int                        
DECLARE @varMessage    varchar(255)                        
DECLARE @varSPName    varchar(50)                        
                        
DECLARE @varStoredProc   varchar(200)                        
DECLARE @varLogMsg    varchar(200)     
  
DECLARE @vcRegValue     varchar(255)                      
DECLARE @intArchiveLoadLogID  int     
  
DECLARE @dteLastRunDate  DATETIME                        
DECLARE @dteCurrentDate DATETIME                      

declare @PlanIDsEmployeeLifeRegistry varchar(max)
declare @PlanIDsSpouseAndDomesticPartnerLifeRegistry varchar(max)
declare @PlanIDsChildLifeRegistry varchar(max)

declare @PlanIDsEmployeeADDRegistry varchar(max)
declare @PlanIDsSpouseAndDomesticPartnerADDRegistry varchar(max)
declare @PlanIDsChildADDRegistry varchar(max)

declare @PlanIDsShortTermDisabilityRegistry varchar(max)
declare @JobConfigIDPlanIDsAndNamesRegistry varchar(255)
          
BEGIN TRY    
                                      
SET @varStoredProc = object_name(@@procid)                        
                        
SET NOCOUNT ON    


/******************************************************************                        
  Set Run Date                        
*******************************************************************/                         
SET @varLogMsg = 'Set Run Date'                         
                        
EXEC sp_mapGetDBRegValue @intClientID,                         
       @intJobID,                         
       'JobRunDate',                        
       @vcRegValue OUTPUT                        
                               
IF (@vcRegValue IS NULL OR ISDATE(@vcRegValue) = 0)                        
BEGIN                        
 set @dteCurrentDate = GetDate()
END                        
ELSE                        
BEGIN                        
 set @dteCurrentDate = convert(datetime,@vcRegValue)
END                        


SET @vcRegValue = NULL        

EXEC sp_mapGetDBRegValue @intClientID,                     
       @intJobID,                     
       'JobConfigIDPlanIDsAndNames',                    
       @vcRegValue OUTPUT    

select @JobConfigIDPlanIDsAndNamesRegistry = @vcRegValue


SET @vcRegValue = NULL        

EXEC sp_mapGetDBRegValue @intClientID,                     
       @intJobID,                     
       'PlanIDsShortTermDisability',                    
       @vcRegValue OUTPUT    

select @PlanIDsShortTermDisabilityRegistry = @vcRegValue
  
SET @vcRegValue = NULL        

EXEC sp_mapGetDBRegValue @intClientID,                     
       @intJobID,                     
       'PlanIDsEmployeeLife',                    
       @vcRegValue OUTPUT    

select @PlanIDsEmployeeLifeRegistry = @vcRegValue

SET @vcRegValue = NULL        

EXEC sp_mapGetDBRegValue @intClientID,                     
       @intJobID,                     
       'PlanIDsSpouseAndDomesticPartnerLife',                    
       @vcRegValue OUTPUT    

select @PlanIDsSpouseAndDomesticPartnerLifeRegistry = @vcRegValue

SET @vcRegValue = NULL        

EXEC sp_mapGetDBRegValue @intClientID,                     
       @intJobID,                     
       'PlanIDsChildLife',                    
       @vcRegValue OUTPUT    

select @PlanIDsChildLifeRegistry = @vcRegValue

SET @vcRegValue = NULL        

------------

EXEC sp_mapGetDBRegValue @intClientID,                     
       @intJobID,                     
       'PlanIDsEmployeeAD&D',                    
       @vcRegValue OUTPUT    

select @PlanIDsEmployeeADDRegistry = @vcRegValue

SET @vcRegValue = NULL        

EXEC sp_mapGetDBRegValue @intClientID,                     
       @intJobID,                     
       'PlanIDsSpouseAndDomesticPartnerAD&D',                    
       @vcRegValue OUTPUT    

select @PlanIDsSpouseAndDomesticPartnerADDRegistry = @vcRegValue

SET @vcRegValue = NULL        

EXEC sp_mapGetDBRegValue @intClientID,                     
       @intJobID,                     
       'PlanIDsChildAD&D',                    
       @vcRegValue OUTPUT    

select @PlanIDsChildADDRegistry = @vcRegValue


SET @vcRegValue = NULL        

create table #AssignmentDates
(
	MemberID varchar(50),
	PlanID varchar(50),
	AssignmentDate datetime
)

create table #PlanIDsAndPolicyNumbers
(
	MemberID varchar(50),
	PlanID varchar(50),
	PolicyNumber varchar(50)
)

insert into #PlanIDsAndPolicyNumbers
select DataIOMemberCoverage.MemberID, JDCPlans.Field1, JDCPlans.Field4
FROM   DataIOMemberCoverage 
		inner join mapJobsRegistry jobRPlanIDsAndNames
			on jobRPlanIDsAndNames.mapJobsID = @intJobID
					and jobRPlanIDsAndNames.KeyValue = 'JobConfigIDPlanIDsAndNames'
		inner join mapjobDataConfig JDCPlans
			on JDCPlans.mapJobID = @intJobID
				and JDCPlans.mapJobDataConfigDetailID = jobRPlanIDsAndNames.Value
				and DataIOMemberCoverage.PlanID = JDCPlans.Field1

WHERE   DataIOMemberCoverage.mapErrorCode IS NULL   
AND DataIOMemberCoverage.mapJobID =@intJobID

;with cte as
(
	select DataIOMemberCoverage.MemberID,#PlanIDsAndPolicyNumbers.PolicyNumber, max(DataIOMemberCoverage.AssignmentDate) as AssignmentDate
	FROM   DataIOMemberCoverage 
		inner join #PlanIDsAndPolicyNumbers
			on DataIOMemberCoverage.MemberID = #PlanIDsAndPolicyNumbers.MemberID
				and DataIOMemberCoverage.PlanID = #PlanIDsAndPolicyNumbers.PlanID

	WHERE   DataIOMemberCoverage.mapErrorCode IS NULL   
	AND DataIOMemberCoverage.mapJobID =@intJobID
	group by DataIOMemberCoverage.MemberID,#PlanIDsAndPolicyNumbers.PolicyNumber
)

insert into #AssignmentDates
select distinct DataIOMemberCoverage.MemberID, #PlanIDsAndPolicyNumbers.PlanID, cte.AssignmentDate
	FROM   DataIOMemberCoverage 
		inner join #PlanIDsAndPolicyNumbers
			on DataIOMemberCoverage.MemberID = #PlanIDsAndPolicyNumbers.MemberID
		inner join cte
			on cte.MemberID = DataIOMemberCoverage.MemberID
				and cte.PolicyNumber = #PlanIDsAndPolicyNumbers.PolicyNumber
	WHERE   DataIOMemberCoverage.mapErrorCode IS NULL   
	AND DataIOMemberCoverage.mapJobID =@intJobID

update DataIO
set DataIO.SignatureDate = convert(varchar,#AssignmentDates.AssignmentDate,101)
FROM DataIOeEnrollV3 DataIO
	inner join #AssignmentDates
		on DataIO.MemberID = #AssignmentDates.MemberID
			and DataIO.PayrollDeductionStartDate = #AssignmentDates.PlanID
where DataIO.mapJobID = @intJobID             


-- Update Data coming in from MemberCoverage to stop PlanID being used as a Keyfield                  
SET @varLogMsg = 'Update MemberCoverage Data'                  


UPDATE DataIO                  
SET                   
DataIO.BenefitID1 = jdc.Field5                
,DataIO.PlanCode1 = jdc.Field6                  
,DataIO.BenefitTermDate1 = CONVERT(varchar, MC.CoverageEndDate, 101)                  
,DataIO.BenefitSelectionAmount1 = MC.CoverageAmount1                  
,DataIO.BenefitQualifyingDate1 = CONVERT(varchar, MC.CoverageCostChangeDate, 101)                 
                
FROM DataIOeEnrollV3 DataIO
inner join DataIOeEnrollV3 DataIOCoverage
	on DataIO.mapJobID = DataIOCoverage.mapJobID
		and DataIO.MemberID = DataIOCoverage.MemberID
		and DataIO.PolicyNumber = DataIOCoverage.PolicyNumber
		and DataIO.Division = DataIOCoverage.Division
		and DataIO.Class = DataIOCoverage.Class
INNER JOIN DataIOMemberCoverage MC                  
	ON DataIOCoverage.MemberID = MC.MemberID                  
		AND DataIOCoverage.mapJobID = MC.mapJobID                  
		and DataIOCoverage.PayrollDeductionStartDate = MC.PlanID
inner join mapJobDataConfig jdc
	on jdc.mapJobDataConfigDetailID = @JobConfigIDPlanIDsAndNamesRegistry
		and jdc.mapJobID = @intJobID
		and MC.PlanID = jdc.Field1
where DataIO.mapJobID = @intJobID             
AND MC.mapErrorCode IS NULL  
and MC.PlanID in (SELECT * FROM Split(@PlanIDsEmployeeLifeRegistry,','))           


UPDATE DataIO                  
SET                   
DataIO.BenefitID2 = jdc.Field5                
,DataIO.PlanCode2 = jdc.Field6                  
,DataIO.BenefitTermDate2 = CONVERT(varchar, MC.CoverageEndDate, 101)                  
,DataIO.BenefitSelectionAmount2 = MC.CoverageAmount1                  
,DataIO.BenefitQualifyingDate2 = CONVERT(varchar, MC.CoverageCostChangeDate, 101)                 
                
FROM DataIOeEnrollV3 DataIO
inner join DataIOeEnrollV3 DataIOCoverage
	on DataIO.mapJobID = DataIOCoverage.mapJobID
		and DataIO.MemberID = DataIOCoverage.MemberID
		and DataIO.PolicyNumber = DataIOCoverage.PolicyNumber
		and DataIO.Division = DataIOCoverage.Division
		and DataIO.Class = DataIOCoverage.Class
INNER JOIN DataIOMemberCoverage MC                  
	ON DataIOCoverage.MemberID = MC.MemberID                  
		AND DataIOCoverage.mapJobID = MC.mapJobID                  
		and DataIOCoverage.PayrollDeductionStartDate = MC.PlanID
inner join mapJobDataConfig jdc
	on jdc.mapJobDataConfigDetailID = @JobConfigIDPlanIDsAndNamesRegistry
		and jdc.mapJobID = @intJobID
		and MC.PlanID = jdc.Field1
where DataIO.mapJobID = @intJobID             
AND MC.mapErrorCode IS NULL  
and MC.PlanID in (SELECT * FROM Split(@PlanIDsSpouseAndDomesticPartnerLifeRegistry,','))           



UPDATE DataIO                  
SET                   
DataIO.BenefitID3 = jdc.Field5                
,DataIO.PlanCode3 = jdc.Field6                  
,DataIO.BenefitTermDate3 = CONVERT(varchar, MC.CoverageEndDate, 101)                  
,DataIO.BenefitSelectionAmount3 = MC.CoverageAmount1                  
,DataIO.BenefitQualifyingDate3 = CONVERT(varchar, MC.CoverageCostChangeDate, 101)                 
                
FROM DataIOeEnrollV3 DataIO
inner join DataIOeEnrollV3 DataIOCoverage
	on DataIO.mapJobID = DataIOCoverage.mapJobID
		and DataIO.MemberID = DataIOCoverage.MemberID
		and DataIO.PolicyNumber = DataIOCoverage.PolicyNumber
		and DataIO.Division = DataIOCoverage.Division
		and DataIO.Class = DataIOCoverage.Class
INNER JOIN DataIOMemberCoverage MC                  
	ON DataIOCoverage.MemberID = MC.MemberID                  
		AND DataIOCoverage.mapJobID = MC.mapJobID                  
		and DataIOCoverage.PayrollDeductionStartDate = MC.PlanID
inner join mapJobDataConfig jdc
	on jdc.mapJobDataConfigDetailID = @JobConfigIDPlanIDsAndNamesRegistry
		and jdc.mapJobID = @intJobID
		and MC.PlanID = jdc.Field1
where DataIO.mapJobID = @intJobID             
AND MC.mapErrorCode IS NULL  
and MC.PlanID in (SELECT * FROM Split(@PlanIDsChildLifeRegistry,','))           



UPDATE DataIO                  
SET                   
DataIO.BenefitID4 = jdc.Field5                
,DataIO.PlanCode4 = jdc.Field6                  
,DataIO.BenefitTermDate4 = CONVERT(varchar, MC.CoverageEndDate, 101)                  
,DataIO.BenefitSelectionAmount4 = MC.CoverageAmount1                  
,DataIO.BenefitQualifyingDate4 = CONVERT(varchar, MC.CoverageCostChangeDate, 101)                 
                
FROM DataIOeEnrollV3 DataIO
inner join DataIOeEnrollV3 DataIOCoverage
	on DataIO.mapJobID = DataIOCoverage.mapJobID
		and DataIO.MemberID = DataIOCoverage.MemberID
		and DataIO.PolicyNumber = DataIOCoverage.PolicyNumber
		and DataIO.Division = DataIOCoverage.Division
		and DataIO.Class = DataIOCoverage.Class
INNER JOIN DataIOMemberCoverage MC                  
	ON DataIOCoverage.MemberID = MC.MemberID                  
		AND DataIOCoverage.mapJobID = MC.mapJobID                  
		and DataIOCoverage.PayrollDeductionStartDate = MC.PlanID
inner join mapJobDataConfig jdc
	on jdc.mapJobDataConfigDetailID = @JobConfigIDPlanIDsAndNamesRegistry
		and jdc.mapJobID = @intJobID
		and MC.PlanID = jdc.Field1
where DataIO.mapJobID = @intJobID             
AND MC.mapErrorCode IS NULL  
and MC.PlanID in (SELECT * FROM Split(@PlanIDsEmployeeADDRegistry,','))           



UPDATE DataIO                  
SET                   
DataIO.BenefitID5 = jdc.Field5                
,DataIO.PlanCode5 = jdc.Field6                  
,DataIO.BenefitTermDate5 = CONVERT(varchar, MC.CoverageEndDate, 101)                  
,DataIO.BenefitSelectionAmount5 = MC.CoverageAmount1                  
,DataIO.BenefitQualifyingDate5 = CONVERT(varchar, MC.CoverageCostChangeDate, 101)                 
                
FROM DataIOeEnrollV3 DataIO
inner join DataIOeEnrollV3 DataIOCoverage
	on DataIO.mapJobID = DataIOCoverage.mapJobID
		and DataIO.MemberID = DataIOCoverage.MemberID
		and DataIO.PolicyNumber = DataIOCoverage.PolicyNumber
		and DataIO.Division = DataIOCoverage.Division
		and DataIO.Class = DataIOCoverage.Class
INNER JOIN DataIOMemberCoverage MC                  
	ON DataIOCoverage.MemberID = MC.MemberID                  
		AND DataIOCoverage.mapJobID = MC.mapJobID                  
		and DataIOCoverage.PayrollDeductionStartDate = MC.PlanID
inner join mapJobDataConfig jdc
	on jdc.mapJobDataConfigDetailID = @JobConfigIDPlanIDsAndNamesRegistry
		and jdc.mapJobID = @intJobID
		and MC.PlanID = jdc.Field1
where DataIO.mapJobID = @intJobID             
AND MC.mapErrorCode IS NULL  
and MC.PlanID in (SELECT * FROM Split(@PlanIDsSpouseAndDomesticPartnerADDRegistry,','))           

              
			  

UPDATE DataIO                  
SET                   
DataIO.BenefitID6 = jdc.Field5                
,DataIO.PlanCode6 = jdc.Field6                  
,DataIO.BenefitTermDate6 = CONVERT(varchar, MC.CoverageEndDate, 101)                  
,DataIO.BenefitSelectionAmount6 = MC.CoverageAmount1                  
,DataIO.BenefitQualifyingDate6 = CONVERT(varchar, MC.CoverageCostChangeDate, 101)                 
                
FROM DataIOeEnrollV3 DataIO
inner join DataIOeEnrollV3 DataIOCoverage
	on DataIO.mapJobID = DataIOCoverage.mapJobID
		and DataIO.MemberID = DataIOCoverage.MemberID
		and DataIO.PolicyNumber = DataIOCoverage.PolicyNumber
		and DataIO.Division = DataIOCoverage.Division
		and DataIO.Class = DataIOCoverage.Class
INNER JOIN DataIOMemberCoverage MC                  
	ON DataIOCoverage.MemberID = MC.MemberID                  
		AND DataIOCoverage.mapJobID = MC.mapJobID                  
		and DataIOCoverage.PayrollDeductionStartDate = MC.PlanID
inner join mapJobDataConfig jdc
	on jdc.mapJobDataConfigDetailID = @JobConfigIDPlanIDsAndNamesRegistry
		and jdc.mapJobID = @intJobID
		and MC.PlanID = jdc.Field1
where DataIO.mapJobID = @intJobID             
AND MC.mapErrorCode IS NULL  
and MC.PlanID in (SELECT * FROM Split(@PlanIDsChildADDRegistry,','))           
			      



UPDATE DataIO                  
SET                   
DataIO.BenefitID7 = jdc.Field5                
,DataIO.PlanCode7 = jdc.Field6                  
,DataIO.BenefitTermDate7 = CONVERT(varchar, MC.CoverageEndDate, 101)  
,DataIO.BenefitSelection7 = 'Y'                
,DataIO.BenefitSelectionAmount7 = MC.CoverageAmount1                  
,DataIO.BenefitQualifyingDate7 = CONVERT(varchar, MC.CoverageCostChangeDate, 101)                 
                
FROM DataIOeEnrollV3 DataIO
inner join DataIOeEnrollV3 DataIOCoverage
	on DataIO.mapJobID = DataIOCoverage.mapJobID
		and DataIO.MemberID = DataIOCoverage.MemberID
		and DataIO.PolicyNumber = DataIOCoverage.PolicyNumber
		and DataIO.Division = DataIOCoverage.Division
		and DataIO.Class = DataIOCoverage.Class
INNER JOIN DataIOMemberCoverage MC                  
	ON DataIOCoverage.MemberID = MC.MemberID                  
		AND DataIOCoverage.mapJobID = MC.mapJobID                  
		and DataIOCoverage.PayrollDeductionStartDate = MC.PlanID
inner join mapJobDataConfig jdc
	on jdc.mapJobDataConfigDetailID = @JobConfigIDPlanIDsAndNamesRegistry
		and jdc.mapJobID = @intJobID
		and MC.PlanID = jdc.Field1
where DataIO.mapJobID = @intJobID             
AND MC.mapErrorCode IS NULL  
and MC.PlanID in (SELECT * FROM Split(@PlanIDsShortTermDisabilityRegistry,','))           
			      
                
                        
-- Update Spouse Data              
SET @varLogMsg = 'Update Spouse Data'  
  
Update DataIO                    
SET               
DataIO.SpouseFirstName = ME.NameFirst              
,DataIO.SpouseGDR = ME.GenderCode              
,DataIO.SpouseDOB = CONVERT(varchar, ME.BirthDate, 101)               
FROM DataIOeEnrollV3 DataIO              
INNER JOIN DataIOMemberCoverage MC                  
ON DataIO.MemberID = MC.MemberID   
AND DataIO.mapJobID = MC.mapJobID                  
and DataIO.PayrollDeductionStartDate = MC.PlanID
INNER JOIN DataIOMember ME              
ON DataIO.mapJobID = ME.mapJobID               
AND DataIO.SubscriberID = ME.SubscriberID              
WHERE DataIO.mapJobID = @intJobID              
AND ME.RelationCode IN (7,8)            
AND ME.mapErrorCode IS NULL      
and (
	MC.PlanID in (SELECT * FROM Split(@PlanIDsSpouseAndDomesticPartnerADDRegistry,','))
		or MC.PlanID in (SELECT * FROM Split(@PlanIDsChildLifeRegistry,','))
		or MC.PlanID in (SELECT * FROM Split(@PlanIDsSpouseAndDomesticPartnerLifeRegistry,','))
		or MC.PlanID in (SELECT * FROM Split(@PlanIDsChildLifeRegistry,','))
)  
EXEC sp_dp_LogDataProcessorState @intJobID, @intLogLoadID, 0, @varSPName, @varLogMsg     

UPDATE DataIO                  
SET                  
DataIO.SpouseCoverage = 'N'      
,ChildCoverage = 'N'          
FROM DataIOeEnrollV3 DataIO                  
where DataIO.mapJobID = @intJobID          
AND mapErrorCode IS NULL                     

UPDATE DataIO                  
SET                  
DataIO.SpouseCoverage = 'Y'      
,ChildCoverage = 'Y'          
FROM DataIOeEnrollV3 DataIO                  
INNER JOIN DataIOMemberCoverage MC                  
ON DataIO.MemberID = MC.MemberID   
AND DataIO.mapJobID = MC.mapJobID                  
and DataIO.PayrollDeductionStartDate = MC.PlanID
where MC.PlanID in (SELECT * FROM Split(@PlanIDsShortTermDisabilityRegistry,','))
AND DataIO.mapJobID = @intJobID          
AND MC.mapErrorCode IS NULL  
and DataIO.mapErrorCode is null                   

update e2
set SpouseFirstName = eSpouse.SpouseFirstName,
	SpouseGDR = eSpouse.SpouseGDR,
	SpouseDOB = eSpouse.SpouseDOB,
	SpouseCoverage = eSpouse.SpouseCoverage,
	ChildCoverage = eSpouse.ChildCoverage
from DataIOeEnrollV3 e2
	inner join DataIOeEnrollV3 eSpouse
		on eSpouse.mapJobID = @intJobID
			and eSpouse.mapErrorCode is null
			and eSpouse.SubscriberID = e2.SubscriberID
			and eSpouse.MemberID = e2.MemberID
			and eSpouse.PolicyNumber = e2.PolicyNumber
			and eSpouse.Division = e2.Division
			and eSpouse.Class = e2.Class
			and eSpouse.SpouseFirstName is not null
where e2.mapjobid = @intJobID
and e2.mapErrorCode is null 
and e2.SpouseFirstName is null

create table #MaxEffectiveDates
(
	SubscriberID		varchar(50),
	MemberID			varchar(50),
	PolicyNumber		varchar(20),
	Division			varchar(10),
	Class				varchar(20),
	EffectiveDate		varchar(25)
)

insert into #MaxEffectiveDates
select SubscriberID,
	MemberID,
	PolicyNumber,
	Division,
	Class,
	convert(varchar,max(convert(datetime,EffectiveDate)),101)
from DataIOeEnrollV3
where mapJobID = @intJobID
and mapErrorCode is null
group by SubscriberID,
	MemberID,
	PolicyNumber,
	Division,
	Class

update DataIOeEnrollV3
set EffectiveDate = #MaxEffectiveDates.EffectiveDate
from DataIOeEnrollV3
	inner join #MaxEffectiveDates
		on DataIOeEnrollV3.SubscriberID = #MaxEffectiveDates.SubscriberID
			and DataIOeEnrollV3.MemberID = #MaxEffectiveDates.MemberID
			and DataIOeEnrollV3.PolicyNumber = #MaxEffectiveDates.PolicyNumber
			and DataIOeEnrollV3.Division = #MaxEffectiveDates.Division
			and DataIOeEnrollV3.Class = #MaxEffectiveDates.Class

where mapJobID = @intJobID
and mapErrorCode is null

update eEnroll
set TermDate = null
	,TermReason = null
from DataIOeEnrollV3 eEnroll
	inner join DataIOeEnrollV3 eEnroll2
		on eEnroll.mapJobID = eEnroll2.mapJobID
			and eEnroll2.mapErrorCode is null
			and eEnroll.SubscriberID = eEnroll2.SubscriberID
			and eEnroll.MemberID = eEnroll2.MemberID
			and eEnroll.PolicyNumber = eEnroll2.PolicyNumber
			and eEnroll.Division = eEnroll2.Division
			and eEnroll.Class = eEnroll2.Class
			and eEnroll2.TermDate is null
where eEnroll.mapJobID = @intJobID
and eEnroll.mapErrorCode is null
and eEnroll.TermDate is not null

/* The dynamic mapping query only returns relationcode = 1 records.
If try to expand that, it does not return members whose class code
is in the DataIOClientBenefitClass table.
*/


update DataIO                  
SET  PayrollDeductionStartDate = null
FROM DataIOeEnrollV3 DataIO  
where DataIO.mapJobID = @intJobID
  
  
-- Update ADDType Field  
  
SET @varLogMsg = 'Update ADDType Field'                  
                  
EXEC sp_mapGetDBRegValue @intClientID,                     
       @intJobID,                     
       'RestoreArchiveFromLoadLogID',                    
       @vcRegValue OUTPUT                    
                           
SET  @intArchiveLoadLogID = ISNULL(@vcRegValue,-1)                                  
                  
SET @dteLastRunDate = ISNULL((SELECT loadDateTime FROM mapFileLoadLog WHERE mapfileloadlogid=@intArchiveLoadLogID),GETDATE())    
    
                  
UPDATE DataIO                                
SET                           
 DataIO.ADDType = CASE WHEN (ME.HireDate > @dteLastRunDate) THEN 'O' ELSE NULL END              
FROM DataIOeEnrollV3 DataIO                          
INNER JOIN DataIOMember ME                          
ON DataIO.mapJobID = ME.mapJobID                           
AND DataIO.SubscriberID = ME.SubscriberID           
                       
WHERE                 
DataIO.mapJobID = @intJobID                               
                 
EXEC sp_dp_LogDataProcessorState @intJobID, @intLogLoadID, 0, @varSPName, @varLogMsg          
     
create table #Duplicates(
maxRecordID bigint,
minRecordID bigint,
SubscriberID varchar(50),
MemberID varchar(50),
PolicyNumber varchar(20),
Division varchar(10),
Class varchar(20)
)
	 

insert into #Duplicates	                              
select max(mapRecordID) as maxRecordID,
	min(mapRecordID) as minRecordID,
	SubscriberID,
	MemberID,
	PolicyNumber,
	Division,
	Class
from DataIOeEnrollV3
where mapjobid = @intJobID
and mapErrorCode is null              
group by SubscriberID,
	MemberID,
	PolicyNumber,
	Division,
	Class
having count(*) > 1

/* where there is a duplicate record, we are temporarily setting the mapErrorCode to 59 where the mapRecordID
is the maxRecordID identified in the duplicates table.  We will change it back to null later.  We will be keeping
this duplicate record ultimately.  We will be erroring out the other duplicate records for that same memberid,
division, policynumber and class.

*/

update DataIO
set mapErrorCode = 59
FROM DataIOeEnrollV3 DataIO                          
INNER JOIN #Duplicates D
	on DataIO.mapRecordID = d.maxRecordID
where DataIO.mapJobID = @intJobID  
and DataIO.mapErrorCode is null

/* for those duplicate records, set the errorCode to 95 where the mapRecordID is not the maxRecordID
for the same memberid, policy number, division and class */

update DataIO
set mapErrorCode = 95
FROM DataIOeEnrollV3 DataIO                          
INNER JOIN #Duplicates D
	on DataIO.mapRecordID != d.maxRecordID
		and DataIO.MemberID = d.MemberID
		and DataIO.PolicyNumber = d.PolicyNumber
		and DataIO.Division = d.Division
		and DataIO.Class = d.Class
where DataIO.mapJobID = @intJobID                               
and DataIO.mapErrorCode is null

alter table #Duplicates
add mapErrorCode int

declare @DuplicateCount int

select @DuplicateCount = count(*)
from #Duplicates

while @DuplicateCount > 0
begin

	/* while we have duplicates, we have added a mapErrorCode field to the duplicates table and we are going to 
	reduce the mapErrorCode for the "duplicate" record.  We are going to keep the record where the mapRecordID
	is the maxRecordID.  We will continue looping until there are no duplicates.
	*/

	delete
	from #Duplicates

	insert into #Duplicates	                              

	select max(mapRecordID) as maxRecordID,
		min(mapRecordID) as minRecordID,
		SubscriberID,
		MemberID,
		PolicyNumber,
		Division,
		Class,
		mapErrorCode
	from DataIOeEnrollV3
	where mapjobid = @intJobID
	and isnull(mapErrorCode,-1) != 59            
	group by SubscriberID,
		MemberID,
		PolicyNumber,
		Division,
		Class,
		mapErrorCode
	having count(*) > 1

	update DataIO
	set mapErrorCode = DataIO.mapErrorCode - 1
	FROM DataIOeEnrollV3 DataIO                          
	INNER JOIN #Duplicates D
		on DataIO.mapRecordID != d.maxRecordID
			and DataIO.MemberID = d.MemberID
			and DataIO.PolicyNumber = d.PolicyNumber
			and DataIO.Division = d.Division
			and DataIO.Class = d.Class
			and DataIO.mapErrorCode = d.mapErrorCode
	where DataIO.mapJobID = @intJobID       
	and isnull(DataIO.mapErrorCode,-1) != 59                        


	select @DuplicateCount = count(*)
	from #Duplicates

end

/* restore the mapErrorCode to null where we had previoiusly set it to 59 temporarily */

update DataIO
set mapErrorCode = null
FROM DataIOeEnrollV3 DataIO                          
where DataIO.mapJobID = @intJobID                               
and mapErrorCode = 59

END TRY                                          
                                          
 BEGIN CATCH                                          
                                          
                                          
                                          
      --Get the SP name                                          
   SELECT @varSPName = object_name(@@procid)                                          
                                          
   -- Store the Error Message in the var                             
   SELECT @varMessage = 'Error Number is:' + + Cast(ERROR_NUMBER()  as varchar) + ';Error Message is: ' + ERROR_MESSAGE() + ';Error At Line:' + Cast(ERROR_LINE()  as varchar)                                          
                                          
   --This will Raise the Error with the SP Name :: Error Message Set Above                                          
   SET @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')                                          
                                       
   /*************************************************************************                                          
    Log Error and Conclude Job Logging to mapDataProcessorMonitor                                 *************************************************************************/                                          
   EXEC sp_dp_LogDataProcessorState @intJobID, @intLogLoadID, 0, 'Error', @varMessage, 0 ,0                                          
                                          
                                          
   RAISERROR(@varMessage, 16, 1)                                          
                                          
 END CATCH; 



go
dba.stagetodbo
go
