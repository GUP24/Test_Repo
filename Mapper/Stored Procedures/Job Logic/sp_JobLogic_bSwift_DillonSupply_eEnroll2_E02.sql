create procedure stage.sp_JobLogic_bSwift_DillonSupply_eEnroll2_E02                       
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
                        
Authors : Larry Huse 6/16/17 - QC 207493                      
                        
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

declare @PlanIDsEmployeeAndExecutiveLifeRegistry varchar(max)
declare @PlanIDsSpouseLifeRegistry varchar(max)
declare @PlanIDsChildLifeRegistry varchar(max)

declare @PlanIDsEmployeeAndExecutiveADDRegistry varchar(max)
declare @PlanIDsSpouseADDRegistry varchar(max)
declare @PlanIDsChildADDRegistry varchar(max)

declare @PlanIDsDependentLifeRegistry varchar(max)
          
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
       'PlanIDsDependentBasicLife',                    
       @vcRegValue OUTPUT    

select @PlanIDsDependentLifeRegistry = @vcRegValue
  
SET @vcRegValue = NULL        

EXEC sp_mapGetDBRegValue @intClientID,                     
       @intJobID,        
       'PlanIDsEmployeeAndExecutiveLife',                    
       @vcRegValue OUTPUT    

select @PlanIDsEmployeeAndExecutiveLifeRegistry = @vcRegValue

SET @vcRegValue = NULL        

EXEC sp_mapGetDBRegValue @intClientID,                     
       @intJobID,                     
       'PlanIDsSpouseLife',                    
       @vcRegValue OUTPUT    

select @PlanIDsSpouseLifeRegistry = @vcRegValue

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
       'PlanIDsEmployeeAndExecutiveAD&D',                    
       @vcRegValue OUTPUT    

select @PlanIDsEmployeeAndExecutiveADDRegistry = @vcRegValue

SET @vcRegValue = NULL        

EXEC sp_mapGetDBRegValue @intClientID,                     
       @intJobID,                     
       'PlanIDsSpouseAD&D',                    
       @vcRegValue OUTPUT    

select @PlanIDsSpouseADDRegistry = @vcRegValue

SET @vcRegValue = NULL        

EXEC sp_mapGetDBRegValue @intClientID,                     
       @intJobID,                     
       'PlanIDsChildAD&D',                    
       @vcRegValue OUTPUT    

select @PlanIDsChildADDRegistry = @vcRegValue


SET @vcRegValue = NULL        

/* In the dynamic mapping, I am assigning the MC.PlanID to the PayrollDeductionStartDate field.
This will allow me to access it again in the following updates.  At the end of this procedure,
I am setting it to null again.
*/

UPDATE DataIO                  
SET                   
mapErrorCode = 90
FROM DataIOeEnrollV2 DataIO                  
where DataIO.mapJobID = @intJobID             
and exists (select *
			from DataIOeEnrollV2 DataIO2
			where DataIO.mapJobID = DataIO2.mapJobID
				and DataIO.MemberID = DataIO2.MemberID
				and DataIO2.TermDate is null)
and DataIO.TermDate is not null
                        
-- Update Data coming in from MemberCoverage to stop PlanID being used as a Keyfield                  
SET @varLogMsg = 'Update MemberCoverage Data'                  
                  
UPDATE DataIO                  
SET                   
DataIO.BenefitID1 = 'LM'                  
,DataIO.PlanCode1 = '5.0N22'                  
,DataIO.BenefitTermDate1 = CONVERT(varchar, MC.CoverageEndDate, 101)                  
,DataIO.BenefitSelectionAmount1 = MC.CoverageAmount1                  
,DataIO.BenefitQualifyingDate1 = CONVERT(varchar, MC.CoverageCostChangeDate, 101)                 
                
FROM DataIOeEnrollV2 DataIO
inner join DataIOeEnrollV2 DataIOCoverage
	on DataIO.mapJobID = DataIOCoverage.mapJobID
		and DataIO.MemberID = DataIOCoverage.MemberID
		and DataIO.PolicyNumber = DataIOCoverage.PolicyNumber
		and DataIO.Division = DataIOCoverage.Division
		and DataIO.Class = DataIOCoverage.Class
INNER JOIN DataIOMemberCoverage MC                  
	ON DataIOCoverage.MemberID = MC.MemberID                  
		AND DataIOCoverage.mapJobID = MC.mapJobID                  
		and DataIOCoverage.PayrollDeductionStartDate = MC.PlanID
where MC.PlanID in (SELECT * FROM Split(@PlanIDsEmployeeAndExecutiveLifeRegistry,','))
AND DataIO.mapJobID = @intJobID             
AND MC.mapErrorCode IS NULL             
                  
UPDATE DataIO                  
SET                  
DataIO.BenefitID2 = 'LS'                    
,DataIO.PlanCode2 = '5.AN47'                   
,DataIO.BenefitTermDate2 = CONVERT(varchar, MC.CoverageEndDate, 101)                   
,DataIO.BenefitSelectionAmount2 = MC.CoverageAmount1                  
,DataIO.BenefitQualifyingDate2 = CONVERT(varchar, MC.CoverageCostChangeDate, 101)     
                
FROM DataIOeEnrollV2 DataIO
inner join DataIOeEnrollV2 DataIOCoverage
	on DataIO.mapJobID = DataIOCoverage.mapJobID
		and DataIO.MemberID = DataIOCoverage.MemberID
		and DataIO.PolicyNumber = DataIOCoverage.PolicyNumber
		and DataIO.Division = DataIOCoverage.Division
		and DataIO.Class = DataIOCoverage.Class
INNER JOIN DataIOMemberCoverage MC                  
ON DataIOCoverage.MemberID = MC.MemberID   
AND DataIOCoverage.mapJobID = MC.mapJobID                  
and DataIOCoverage.PayrollDeductionStartDate = MC.PlanID
where MC.PlanID in (SELECT * FROM Split(@PlanIDsSpouseLifeRegistry,','))
AND DataIO.mapJobID = @intJobID          
AND MC.mapErrorCode IS NULL                     
                
UPDATE DataIO                  
SET                     
DataIO.BenefitID3 = 'LC'                  
,DataIO.PlanCode3 = '5.0M04'                  
,DataIO.BenefitTermDate3 = CONVERT(varchar, MC.CoverageEndDate, 101)                   
,DataIO.BenefitSelectionAmount3 = MC.CoverageAmount1                  
,DataIO.BenefitQualifyingDate3 = CONVERT(varchar, MC.CoverageCostChangeDate, 101)                  
                  
FROM DataIOeEnrollV2 DataIO
inner join DataIOeEnrollV2 DataIOCoverage
	on DataIO.mapJobID = DataIOCoverage.mapJobID
		and DataIO.MemberID = DataIOCoverage.MemberID
		and DataIO.PolicyNumber = DataIOCoverage.PolicyNumber
		and DataIO.Division = DataIOCoverage.Division
		and DataIO.Class = DataIOCoverage.Class
INNER JOIN DataIOMemberCoverage MC                  
ON DataIOCoverage.MemberID = MC.MemberID                  
AND DataIOCoverage.mapJobID = MC.mapJobID                  
and DataIOCoverage.PayrollDeductionStartDate = MC.PlanID
where MC.PlanID in (SELECT * FROM Split(@PlanIDsChildLifeRegistry,','))
AND DataIO.mapJobID = @intJobID           
AND MC.mapErrorCode IS NULL                 
                
UPDATE DataIO                  
SET                  
DataIO.BenefitID4 = 'AM'                  
,DataIO.PlanCode4 = '5.0S17'                  
,DataIO.BenefitTermDate4 = CONVERT(varchar, MC.CoverageEndDate, 101)                  
,DataIO.BenefitSelectionAmount4 = MC.CoverageAmount1                  
,DataIO.BenefitQualifyingDate4 = CONVERT(varchar, MC.CoverageCostChangeDate, 101)                  
                  
FROM DataIOeEnrollV2 DataIO
inner join DataIOeEnrollV2 DataIOCoverage
	on DataIO.mapJobID = DataIOCoverage.mapJobID
		and DataIO.MemberID = DataIOCoverage.MemberID
		and DataIO.PolicyNumber = DataIOCoverage.PolicyNumber
		and DataIO.Division = DataIOCoverage.Division
		and DataIO.Class = DataIOCoverage.Class
INNER JOIN DataIOMemberCoverage MC                  
ON DataIOCoverage.MemberID = MC.MemberID                  
AND DataIOCoverage.mapJobID = MC.mapJobID                  
and DataIOCoverage.PayrollDeductionStartDate = MC.PlanID
where MC.PlanID in (SELECT * FROM Split(@PlanIDsEmployeeAndExecutiveADDRegistry,','))
AND DataIO.mapJobID = @intJobID          
AND MC.mapErrorCode IS NULL                 
                
UPDATE DataIO                  
SET                  
DataIO.BenefitID5 = 'AS'                  
,DataIO.PlanCode5 = '5.0L02'                  
,DataIO.BenefitTermDate5 = CONVERT(varchar, MC.CoverageEndDate, 101)                  
,DataIO.BenefitSelectionAmount5 = MC.CoverageAmount1                  
,DataIO.BenefitQualifyingDate5 = CONVERT(varchar, MC.CoverageCostChangeDate, 101)                 
                
FROM DataIOeEnrollV2 DataIO
inner join DataIOeEnrollV2 DataIOCoverage
	on DataIO.mapJobID = DataIOCoverage.mapJobID
		and DataIO.MemberID = DataIOCoverage.MemberID
		and DataIO.PolicyNumber = DataIOCoverage.PolicyNumber
		and DataIO.Division = DataIOCoverage.Division
		and DataIO.Class = DataIOCoverage.Class
INNER JOIN DataIOMemberCoverage MC                  
ON DataIOCoverage.MemberID = MC.MemberID                  
AND DataIOCoverage.mapJobID = MC.mapJobID                  
and DataIOCoverage.PayrollDeductionStartDate = MC.PlanID
where MC.PlanID in (SELECT * FROM Split(@PlanIDsSpouseADDRegistry,','))
AND DataIO.mapJobID = @intJobID           
AND MC.mapErrorCode IS NULL                 
                
UPDATE DataIO                  
SET                    
DataIO.BenefitID6 = 'AC'                  
,DataIO.PlanCode6 = '5.0L23'                  
,DataIO.BenefitTermDate6 = CONVERT(varchar, MC.CoverageEndDate, 101)                  
,DataIO.BenefitSelectionAmount6 = MC.CoverageAmount1                  
,DataIO.BenefitQualifyingDate6 = CONVERT(varchar, MC.CoverageCostChangeDate, 101)                  
                  
FROM DataIOeEnrollV2 DataIO
inner join DataIOeEnrollV2 DataIOCoverage
	on DataIO.mapJobID = DataIOCoverage.mapJobID
		and DataIO.MemberID = DataIOCoverage.MemberID
		and DataIO.PolicyNumber = DataIOCoverage.PolicyNumber
		and DataIO.Division = DataIOCoverage.Division
		and DataIO.Class = DataIOCoverage.Class
INNER JOIN DataIOMemberCoverage MC                  
ON DataIOCoverage.MemberID = MC.MemberID                  
AND DataIOCoverage.mapJobID = MC.mapJobID                  
and DataIOCoverage.PayrollDeductionStartDate = MC.PlanID
where MC.PlanID in (SELECT * FROM Split(@PlanIDsChildADDRegistry,','))
AND DataIO.mapJobID = @intJobID           
AND MC.mapErrorCode IS NULL                
                        
-- Update Spouse Data              
SET @varLogMsg = 'Update Spouse Data'  
  
Update DataIO                    
SET               
DataIO.SpouseFirstName = ME.NameFirst              
,DataIO.SpouseGDR = ME.GenderCode              
,DataIO.SpouseDOB = CONVERT(varchar, ME.BirthDate, 101)               
FROM DataIOeEnrollV2 DataIO              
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
	MC.PlanID in (SELECT * FROM Split(@PlanIDsDependentLifeRegistry,','))
		or MC.PlanID in (SELECT * FROM Split(@PlanIDsSpouseADDRegistry,','))
		or MC.PlanID in (SELECT * FROM Split(@PlanIDsChildLifeRegistry,','))
		or MC.PlanID in (SELECT * FROM Split(@PlanIDsSpouseLifeRegistry,','))
		or MC.PlanID in (SELECT * FROM Split(@PlanIDsChildLifeRegistry,','))
)  
EXEC sp_dp_LogDataProcessorState @intJobID, @intLogLoadID, 0, @varSPName, @varLogMsg     

UPDATE DataIO                  
SET                  
DataIO.SpouseCoverage = 'N'      
,ChildCoverage = 'N'          
FROM DataIOeEnrollV2 DataIO                  
where DataIO.mapJobID = @intJobID          
AND mapErrorCode IS NULL                     

UPDATE DataIO                  
SET                  
DataIO.SpouseCoverage = 'Y'      
,ChildCoverage = 'Y'          
FROM DataIOeEnrollV2 DataIO                  
INNER JOIN DataIOMemberCoverage MC                  
ON DataIO.MemberID = MC.MemberID   
AND DataIO.mapJobID = MC.mapJobID                  
and DataIO.PayrollDeductionStartDate = MC.PlanID
where MC.PlanID in (SELECT * FROM Split(@PlanIDsDependentLifeRegistry,','))
AND DataIO.mapJobID = @intJobID          
AND MC.mapErrorCode IS NULL  
and DataIO.mapErrorCode is null                   

/* The dynamic mapping query only returns relationcode = 1 records.
If try to expand that, it does not return members whose class code
is in the DataIOClientBenefitClass table.
*/

/*
UPDATE DataIO                  
SET                  
DataIO.SpouseCoverage = 'Y'                    
FROM DataIOeEnrollV2 DataIO  
inner join DataIOMember ME
	on ME.mapJobID = @intJobID
		and DataIO.MemberID = ME.MemberID
		and ME.MemberID != ME.SubscriberID
		and ME.RelationCode in (7,8) -- spouse
	                
INNER JOIN DataIOMemberCoverage MC                  
ON DataIO.MemberID = MC.MemberID  
and ME.SubscriberID = MC.SubscriberID
AND DataIO.mapJobID = MC.mapJobID                  
and DataIO.PayrollDeductionStartDate = MC.PlanID
where MC.PlanID in (SELECT * FROM Split(@PlanIDsDependentLifeRegistry,','))
AND DataIO.mapJobID = @intJobID          
AND MC.mapErrorCode IS NULL   
AND MC.PendingCoverageFlag=0
AND ISNULL(MC.CoverageEndDate,'12/31/2099') > @dteCurrentDate
         
UPDATE DataIO                  
SET                  
DataIO.ChildCoverage = 'Y'                    
FROM DataIOeEnrollV2 DataIO  
inner join DataIOMember ME
	on ME.mapJobID = @intJobID
		and DataIO.MemberID = ME.MemberID
		and ME.MemberID != ME.SubscriberID
		and ME.RelationCode = 18 -- Child 
	                
INNER JOIN DataIOMemberCoverage MC                  
ON DataIO.MemberID = MC.MemberID  
and ME.SubscriberID = MC.SubscriberID
AND DataIO.mapJobID = MC.mapJobID                  
and DataIO.PayrollDeductionStartDate = MC.PlanID
where MC.PlanID in (SELECT * FROM Split(@PlanIDsDependentLifeRegistry,','))
AND DataIO.mapJobID = @intJobID          
AND MC.mapErrorCode IS NULL   
AND MC.PendingCoverageFlag=0
AND ISNULL(MC.CoverageEndDate,'12/31/2099') > @dteCurrentDate
*/

update DataIO                  
SET  PayrollDeductionStartDate = null
FROM DataIOeEnrollV2 DataIO  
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
FROM DataIOeEnrollV2 DataIO                          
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
from DataIOeEnrollV2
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
FROM DataIOeEnrollV2 DataIO                          
INNER JOIN #Duplicates D
	on DataIO.mapRecordID = d.maxRecordID
where DataIO.mapJobID = @intJobID  
and DataIO.mapErrorCode is null

/* for those duplicate records, set the errorCode to 95 where the mapRecordID is not the maxRecordID
for the same memberid, policy number, division and class */

update DataIO
set mapErrorCode = 95
FROM DataIOeEnrollV2 DataIO                          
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
	from DataIOeEnrollV2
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
	FROM DataIOeEnrollV2 DataIO                          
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
FROM DataIOeEnrollV2 DataIO                          
where DataIO.mapJobID = @intJobID                               
and mapErrorCode = 59

END TRY                                          
                                          
 BEGIN CATCH                                          
                                          
                                          
                                          
      --Get the SP Name                                          
   SELECT @varSPName = OBJECT_NAME(@@PROCID)                                          
                                          
   -- Store the Error Message in the var                             
   SELECT @varMessage = 'Error Number is:' + + Cast(ERROR_NUMBER()  as varchar) + ';Error Message is: ' + ERROR_MESSAGE() + ';Error At Line:' + Cast(ERROR_LINE()  as varchar)                                          
                                          
   --This will Raise the Error with the SP Name :: Error Message Set Above                                          
   SET @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')                                          
                                       
   /*************************************************************************                                          
    Log Error and Conclude Job Logging to mapDataProcessorMonitor
	*************************************************************************/                                          
   EXEC sp_dp_LogDataProcessorState @intJobID, @intLogLoadID, 0, 'Error', @varMessage, 0 ,0                                          
                                          
                                          
   RAISERROR(@varMessage, 16, 1)                                      
                                          
 END CATCH; 

go
dba.stagetodbo
go
