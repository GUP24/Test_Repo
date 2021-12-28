                                                                                                                                          
--                                                                                                                                     
CREATE PROCEDURE [stage].[sp_JobLogic_bSwift_BelcanP01_2015]                                                                                                                                          
      (                                                                                                                                            
       @intClientID    as int,                                                                                                                                             
       @intJobID      as int,                                                                                                                                          
       @intSystemID  as int,                                                                                                                                          
       @intJobRunLogID  as int,                                                                                                                                          
       @intTestMode    as int,                                                                                                                                            
       @intAuditMode    as int,                                                                                                                                            
       @intTrackChanges as int                                                                                                                                            
      )                  
                  
AS                  
                  
/******************************************************************                                                                                                                                          
Purpose :                  
                  
Returns : None                                                                                                                                          
                                                                                                                                          
Authors : P Killalea 06/Nov/2014                                                                                                                                         
                                                                                                                                          
History:  Richard W Collins    QC #204650     12/2/2015        
          Added logic to use PlanYear from Registry versus hard coding value                                          
          Added mapJobDataConfig tables to replace CAR tables.        
                             
    Larry Huse - QC 205049     
   Added registry keys for JobConfigDetail values.     
        
    Ray Shannon - QC206847 03/01/2017     
   Update Deduction Amount and Year Max for 2017 PlanIDs (206691,206692,206693)          
                               
Notes:                                                                                                     
                                                                               
Example: EXECUTE [sp_JobLogic_bSwift_BelcanP01_2015]   7006 ,3645  ,3  ,-1  ,0  ,0  ,1                                                                             
*******************************************************************/                                                     
                                                                                 
DECLARE @intError    int                                                                  
DECLARE @varMessage    varchar(255)                                                       
DECLARE @varSPName    varchar(50)                                                                                                 
DECLARE @varStoredProc   varchar(200)                              
DECLARE @varLogMsg    varchar(500)                                                                                                                                                                                                                       
          
DECLARE @vcRegValue VARCHAR(255)                            
               
/*                                           
 DECLARE @intClientID  int                                                              
 DECLARE @intJobID   int                                                                                                                                  
 DECLARE @intJobRunLogID  int                                                                                                                                        
 DECLARE @intTestMode  int                                                                                                              
 DECLARE @intAuditMode  int                                                                                                                                          
 DECLARE @intTrackChanges int                                                                                                                                          
                                                                                                   
 SET  @intClientID  = 7006                                                                                                                                       
 SET  @intJobID    = 3645                                                                                                                                  
 SET  @intJobRunLogID  = -1                                                                                                                                          
 SET  @intTestMode   = 1                                                                                                                                          
 SET  @intAuditMode  = 0                                                                                                     
 SET  @intTrackChanges = 0                                                                                                                                          
*/                                                                                                                                          
                                                                                                                                  
BEGIN TRY                                                                                                                                          
                                                                  
SET @varSPName = object_name(@@PROCID)                                             
                  
DECLARE @PlanYear varchar(25) = '2015'               
        
-- QC #204721        
        
SET @vcRegValue = NULL        
        
-- Return Plan Year if Defined in mapJobsRegistry        
EXEC sp_mapGetDBRegValue @intClientID,                                                                   
   @intJobID,                                                                   
   'PlanYear',                                                                  
   @vcRegValue OUTPUT            
                                                       
                                                                     
SET @PlanYear = ISNULL(@vcRegValue,'2015')        
        
        
             
EXEC sp_dp_LogDataProcessorState @intJobID,@intJobRunLogID,0,@varStoredProc,@varLogMsg                 

DECLARE @dteJobRunDate datetime              
        
-- QC #204721        
        
SET @vcRegValue = NULL        
        
-- Return Plan Year if Defined in mapJobsRegistry        
EXEC sp_mapGetDBRegValue @intClientID,                                                                   
   @intJobID,                                                                   
   'JobRunDate',                                                                  
   @vcRegValue OUTPUT            
        
set @dteJobRunDate = convert(datetime,convert(varchar(10),getdate(),112))

if @vcRegValue is not null
begin
	if ISDATE(@vcRegValue) = 1
	begin
		set @dteJobRunDate = convert(datetime,@vcRegValue)
	end
end		                          
                                                                     
        
        
             
EXEC sp_dp_LogDataProcessorState @intJobID,@intJobRunLogID,0,@varStoredProc,@varLogMsg                 




          
declare @JobConfigIDBelcanPlanMapping varchar(255) = '94'        
       
SET @vcRegValue = NULL        
        
-- Return Plan Year if Defined in mapJobsRegistry        
EXEC sp_mapGetDBRegValue @intClientID,                                                                   
   @intJobID,                                                                   
   'JobConfigIDBelcanPlanMapping',                                                                  
   @vcRegValue OUTPUT            
                                         
                                                                     
SET @JobConfigIDBelcanPlanMapping = ISNULL(@vcRegValue,'94')        
             
        
declare @JobConfigIDBelcanClassCode varchar(255) = '95'        
        
SET @vcRegValue = NULL        
        
-- Return Plan Year if Defined in mapJobsRegistry        
EXEC sp_mapGetDBRegValue @intClientID,                                                                   
   @intJobID,                                                                   
   'JobConfigIDBelcanClassCode',                                                                  
   @vcRegValue OUTPUT            
                                                       
                                                                     
SET @JobConfigIDBelcanClassCode = ISNULL(@vcRegValue,'95')        
        
declare @JobConfigIDBelcanGroupMapping varchar(255) = '96'        
        
SET @vcRegValue = NULL        
        
-- Return Plan Year if Defined in mapJobsRegistry        
EXEC sp_mapGetDBRegValue @intClientID,                                                                   
   @intJobID,                                                                   
   'JobConfigIDBelcanGroupMapping',                                                                  
   @vcRegValue OUTPUT            
                                                       
                                                                     
SET @JobConfigIDBelcanGroupMapping = ISNULL(@vcRegValue,'96')        
        

declare @FSADependentCarePlanID varchar(100)


/******************************************************************            
  Set FSADependentCarePlanID
*******************************************************************/            
SET @varLogMsg = 'Set FSADependentCarePlanID'            
            
EXEC sp_mapGetDBRegValue @intClientID, @intJobID, 'FSADependentCarePlanID', @vcRegValue OUTPUT            
            
IF (@vcRegValue IS NULL)
BEGIN            
 SET @FSADependentCarePlanID = '00000000'          
END            
ELSE            
BEGIN            
 SET @FSADependentCarePlanID = @vcRegValue
END        

select @varLogMsg = @varLogMsg + convert(varchar(10),' = ') + @FSADependentCarePlanID
            
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg            
            

	  
DECLARE @AttributeIDsXML AS XML    
    
SET @AttributeIDsXML = CAST('<root><x>' + REPLACE(@FSADependentCarePlanID,',','</x><x>') + '</x></root>' AS XML) ;    
    
create table #FSADependentCarePlanID    
( PlanID  varchar(20) )    
    
insert into #FSADependentCarePlanID    
SELECT root.x.value('.', 'varchar(20)') AS PlanID    
FROM @AttributeIDsXML.nodes('(/root/x)') as root(x)   



declare @FSAHealthcarePlanIDs varchar(100)


/******************************************************************            
  Set FSAHealthcarePlanIDs
*******************************************************************/            
SET @varLogMsg = 'Set FSAHealthcarePlanIDs'            
            
EXEC sp_mapGetDBRegValue @intClientID, @intJobID, 'FSAHealthcarePlanIDs', @vcRegValue OUTPUT            
            
IF (@vcRegValue IS NULL)
BEGIN            
 SET @FSAHealthcarePlanIDs = '00000000'          
END            
ELSE            
BEGIN            
 SET @FSAHealthcarePlanIDs = @vcRegValue
END        

select @varLogMsg = @varLogMsg + convert(varchar(10),' = ') + @FSAHealthcarePlanIDs
            
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg            

	  
select @AttributeIDsXML = null
   
    
SET @AttributeIDsXML = CAST('<root><x>' + REPLACE(@FSAHealthcarePlanIDs,',','</x><x>') + '</x></root>' AS XML) ;    
    
create table #FSAHealthcarePlanIDs    
( PlanID  varchar(20) )    
    
insert into #FSAHealthcarePlanIDs    
SELECT root.x.value('.', 'varchar(20)') AS PlanID    
FROM @AttributeIDsXML.nodes('(/root/x)') as root(x)   

       
declare @HSAPlanID varchar(100)


/******************************************************************            
  Set HSAPlanID
*******************************************************************/            
SET @varLogMsg = 'Set HSAPlanID'            
            
EXEC sp_mapGetDBRegValue @intClientID, @intJobID, 'HSAPlanID', @vcRegValue OUTPUT            
            
IF (@vcRegValue IS NULL)
BEGIN            
 SET @HSAPlanID = '00000000'          
END            
ELSE            
BEGIN            
 SET @HSAPlanID = @vcRegValue
END        

select @varLogMsg = @varLogMsg + convert(varchar(10),' = ') + @HSAPlanID
            
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg            

	  
select @AttributeIDsXML = null
   
    
SET @AttributeIDsXML = CAST('<root><x>' + REPLACE(@HSAPlanID,',','</x><x>') + '</x></root>' AS XML) ;    
    
create table #HSAPlanIDs    
( PlanID  varchar(20) )    
    
insert into #HSAPlanIDs    
SELECT root.x.value('.', 'varchar(20)') AS PlanID    
FROM @AttributeIDsXML.nodes('(/root/x)') as root(x)   
	   
	  
declare @MedicalPlanID varchar(100)


/******************************************************************            
  Set MedicalPlanID
*******************************************************************/            
SET @varLogMsg = 'Set MedicalPlanID'            
            
EXEC sp_mapGetDBRegValue @intClientID, @intJobID, 'MedicalPlanID', @vcRegValue OUTPUT            
            
IF (@vcRegValue IS NULL)
BEGIN            
 SET @MedicalPlanID = '00000000'          
END            
ELSE            
BEGIN            
 SET @MedicalPlanID = @vcRegValue
END        

select @varLogMsg = @varLogMsg + convert(varchar(10),' = ') + @MedicalPlanID
            
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg            
            
  
select @AttributeIDsXML = null
   
    
SET @AttributeIDsXML = CAST('<root><x>' + REPLACE(@MedicalPlanID,',','</x><x>') + '</x></root>' AS XML) ;    
    
create table #MedicalPlanIDs    
( PlanID  varchar(20) )    
    
insert into #MedicalPlanIDs    
SELECT root.x.value('.', 'varchar(20)') AS PlanID    
FROM @AttributeIDsXML.nodes('(/root/x)') as root(x)   
	   
	   
	                  
-- END QC #204721        
         
/* STANDARD */		  

INSERT INTO DataIOGenericBSWIFT
(
	 mapDataChangeDate
	,mapJobID
	,mapJobRunLogID
	,mapDirectionFlag
	,mapSystemID
	,mapClientID
	,mapRecordType
	,mapActionCode
	,KeyField1
	,KeyField2
	,KeyField3
	,Field1
	,Field2
	,Field3
	,Field4
	,Field5
	,Field6
	,Field7
	,Field8
	,Field9
	,Field50
	,Field51
	,Field52
	,Field53
	,Field54
	,Field55
	,Field60
	,Field61
	,Field62
	,Field63
	,Field64
	,Field65
	,Field70
)
SELECT DISTINCT 
	 GETDATE()
	,@intJobID
	,@intJobRunLogID
	,'0'
	,@intSystemID
	,@intClientID
	,'Standard'
	,NULL
	,ME.MemberID
	,MC.PlanID
	,'Standard'
	,MA.ClientKey
	,PM.Field4
	,CASE 
                WHEN MC.CoverageBeginDate >= MC.AssignmentDate 
                THEN CONVERT(VARCHAR(20),MC.CoverageBeginDate,112)
                ELSE CONVERT(VARCHAR(20),MC.AssignmentDate,112)
END
	,CASE WHEN PM.Field8 = 'FSA' AND CONVERT(VARCHAR(20),MC.CoverageEndDate,112) = @PlanYear + '1231'
                                THEN NULL
                                ELSE CONVERT(VARCHAR(20),MC.CoverageEndDate,112)
                END
	,PM.Field5
	,NULL
	,PM.Field6
	,NULL
	,NULL
	,PM.Field1
	,PM.Field2
	,PM.Field3
	,PM.Field4
	,PM.Field5
	,PM.Field6
	,CC.Field1
	,CC.Field2
	,MC.ChoiceAmt1
	,MC.SubscriberCost
	,MC.CoverageEndDate
	,MC.ElectionTypeCode
	,PM.Field9
FROM DataIOMember ME
  INNER JOIN DataIOMemberAdditionalInfo MA
    ON ME.MemberID = MA.MemberID 
    AND ME.mapJobID = MA.mapJobID
  INNER JOIN DataIOMemberCoverage MC
    ON ME.MemberID = MC.MemberID 
    AND ME.mapJobID = MC.mapJobID 
    AND MC.mapErrorCode IS NULL
  INNER JOIN mapJobDataConfig PM
    ON MC.PlanID = PM.Field1
    AND ISNULL(MC.TierID,'0') = ISNULL(PM.Field2,'0') 
    AND ME.ClassCode = PM.Field3 
    AND ME.mapJobID = PM.mapJobID
    AND PM.Field7 = @PlanYear
    AND PM.mapJobDataConfigDetailID = 94
    AND PM.ActiveConfiguration = 1
  INNER JOIN mapJobDataConfig CC
    ON  ME.ClassCode = CC.Field1 
    AND ME.mapJobID  = CC.mapJobID 
    AND PM.Field7 = CC.Field3
    AND CC.mapJobDataConfigDetailID = 95
    AND CC.ActiveConfiguration = 1



WHERE ME.mapJobID = @intJobID AND ME.DivisionCode != '00007' AND ME.EmploymentStatusCode = '1' 
AND ISNULL(ME.TerminationDate,'01/01/9999') > @dteJobRunDate 
AND ISNULL(MC.CoverageEndDate,'01/01/9999') > @dteJobRunDate 
AND ISNULL(MC.CoverageEndDate,'01/01/9999') >= '01/01/' + @PlanYear
--AND ISNULL(MC.CoverageBeginDate,'01/01/9999') < @dteJobRunDate 
--AND ISNULL(MC.CoverageChangeDate,'01/01/9999') <= @dteJobRunDate 
AND MC.PendingCoverageFlag != '1'
AND PM.Field7 = @PlanYear
and not exists (  select * 
					from DataIOMemberCoverage MC2
						INNER JOIN (SELECT mapJobID, MemberID, TierID 
									FROM DataIOMemberCoverage MCHDHP
										inner join #MedicalPlanIDs
											on MCHDHP.PlanID = #MedicalPlanIDs.PlanID
									WHERE MCHDHP.mapErrorCode IS NULL
										--AND MCHDHP.PlanID = '84383'
										) MCH  --HDHP
							ON MCH.MemberID = ME.MemberID
								AND MCH.mapJobID = ME.mapJobID
						inner join #HSAPlanIDs
							on MC2.PlanID = #HSAPlanIDs.PlanID
					where ME.MemberID = MC2.MemberID 
						AND ME.mapJobID = MC2.mapJobID 
						--AND MC2.PlanID = '84384'  -- HSA
						and MC.PlanID = MC2.PlanID
						AND MC2.mapErrorCode IS NULL
				)

/* HSA */

INSERT INTO DataIOGenericBSWIFT
(
	 mapDataChangeDate
	,mapJobID
	,mapJobRunLogID
	,mapDirectionFlag
	,mapSystemID
	,mapClientID
	,mapRecordType
	,mapActionCode
	,KeyField1
	,KeyField2
	,KeyField3
	,Field1
	,Field2
	,Field3
	,Field4
	,Field5
	,Field6
	,Field7
	,Field8
	,Field9
	,Field50
	,Field62
	,Field63
	,Field64
	,Field65
	,Field100
	,Field101
)
SELECT DISTINCT 
	 GETDATE()
	,@intJobID
	,@intJobRunLogID
	,'0'
	,@intSystemID
	,@intClientID
	,'HSA'
	,NULL
	,ME.MemberID
	,MC.PlanID
	,'HSA'
	,MA.ClientKey
	,NULL
	,CASE WHEN MC.CoverageBeginDate >= MC.CoverageChangeDate    
	 THEN CONVERT(VARCHAR(20),MC.CoverageBeginDate,112)   
	 ELSE CONVERT(VARCHAR(20),MC.CoverageChangeDate,112)  
END
	,CONVERT(VARCHAR(20),MC.CoverageEndDate,112)
	,NULL
	,NULL
	,NULL
	,NULL
	,NULL
	,#HSAPlanIDs.PlanID
	,MC.ChoiceAmt1
	,MC.SubscriberCost
	,MC.CoverageEndDate
	,MC.ElectionTypeCode
	,MC.CoverageBeginDate
	,(select Top 1 MC1.EmployerCost
from DataIOMemberCoverage MC1
	inner join DataIOMemberCoverage MC2
		on MC1.PlanID = MC2.PlanID
			AND MC1.TierID = MC2.TierID
			AND MC1.MemberID = MC2.MemberID
	inner join #HSAPlanIDs
		on MC1.PlanID = #HSAPlanIDs.PlanID
WHERE MC1.mapJobID = 4428
--AND MC1.PlanID in ('84384')
AND MC1.TierID is not null
and MC1.CoverageEndDate is not null
AND MC2.mapErrorCode is not null
And MC1.PlanID = MC.PlanID
AND MC1.TierID = MC.TierID
AND MC1.MemberID = MC.MemberID
Order By MC1.CoverageEndDate Desc)
FROM DataIOMember ME
  INNER JOIN DataIOMemberAdditionalInfo MA
    ON ME.MemberID = MA.MemberID 
    AND ME.mapJobID = MA.mapJobID
  INNER JOIN DataIOMemberCoverage MC
    ON ME.MemberID = MC.MemberID 
    AND ME.mapJobID = MC.mapJobID 
    --AND MC.PlanID = '84384'  -- HSA
    AND MC.mapErrorCode IS NULL
	inner join #HSAPlanIDs
		on MC.PlanID = #HSAPlanIDs.PlanID
  INNER JOIN (SELECT mapJobID, MemberID, TierID 
				FROM DataIOMemberCoverage MCHDHP
					inner join #MedicalPlanIDs
						on MCHDHP.PlanID = #MedicalPlanIDs.PlanID
				WHERE MCHDHP.mapErrorCode IS NULL
					--AND MCHDHP.PlanID = '84383'
					) MCH  --HDHP
					  ON MCH.MemberID = ME.MemberID
					  AND MCH.mapJobID = ME.mapJobID
  INNER JOIN mapJobDataConfig PM
    ON MC.PlanID = PM.Field1
    AND ISNULL(MCH.TierID,'0') = ISNULL(PM.Field2,'0') 
    AND ME.ClassCode = PM.Field3 
    AND ME.mapJobID = PM.mapJobID
    AND PM.Field7 = @PlanYear
    AND PM.mapJobDataConfigDetailID = 94
    AND PM.ActiveConfiguration = 1
  INNER JOIN mapJobDataConfig CC
    ON  ME.ClassCode = CC.Field1 
    AND ME.mapJobID  = CC.mapJobID 
    AND PM.Field7 = CC.Field3
    AND CC.mapJobDataConfigDetailID = 95
    AND CC.ActiveConfiguration = 1



WHERE ME.mapJobID = @intJobID AND ME.DivisionCode != '00007' AND ME.EmploymentStatusCode = '1' 
AND ISNULL(ME.TerminationDate,'01/01/9999') > @dteJobRunDate 
AND ISNULL(MC.CoverageEndDate,'01/01/9999') > @dteJobRunDate 
AND ISNULL(MC.CoverageEndDate,'01/01/9999') >= '01/01/' + @PlanYear
--AND ISNULL(MC.CoverageBeginDate,'01/01/9999') < @dteJobRunDate 
--AND ISNULL(MC.CoverageChangeDate,'01/01/9999') <= @dteJobRunDate 
AND MC.PendingCoverageFlag != '1'
AND PM.Field7 = @PlanYear

/******************************************************************                                                             
  Add Fields to HSA using MED Plans to obtain TierID                 
  -- QC #204650           
*******************************************************************/                                                  
                                                   
SET @varLogMsg = 'Add Fields to HSA using MED Plans to obtain TierID'               
          
          
UPDATE DI                      
             
SET DI.Field2 = HSA.Field4,                      
DI.Field5 = HSA.Field5,                      
DI.Field7 = HSA.Field6           
        
FROM DataIOGenericBSWIFT DI           
INNER JOIN DataIOGenericBSWIFT MED                      
 ON 
 --MED.KeyField2 = '84383' AND 
 DI.KeyField1 = MED.KeyField1                      
INNER JOIN mapJobDataConfig HSA                      
 ON ISNULL(HSA.Field2,0)  = ISNULL(MED.Field51,0)                   
 AND HSA.Field3 = MED.Field52                      
 --AND HSA.Field1 = '84384'    
 AND HSA.mapJobDataConfigDetailID = @JobConfigIDBelcanPlanMapping             
 and HSA.Field7 = @PlanYear                 
inner join #HSAPlanIDs
	on HSA.Field1 = #HSAPlanIDs.PlanID        
inner join #MedicalPlanIDs
	on MED.KeyField2 = #MedicalPlanIDs.PlanID   
WHERE DI.mapRecordType = 'HSA'         
AND MED.mapRecordType = 'Standard'         
AND DI.mapJobID = @intJobID          
        
           
EXEC sp_dp_LogDataProcessorState @intJobID,@intJobRunLogID,0,@varStoredProc,@varLogMsg                 
          
/******************************************************************                                                             
  Update Fields 6, 8, 9                                                  
*******************************************************************/                                                  
                                                   
SET @varLogMsg = 'Update Fields 6, 8, 9'                 
        
Update DI                                                    
        
SET                                                     
Field6 = CASE                  
 WHEN EEDED.Field2 = 1 AND ME.PayCycleCode IN ('533','534')                   
 THEN CAST(CAST(MC.SubscriberCost AS DECIMAL (10,2)) * 12 / 26 AS DECIMAL(12,2))                   
 WHEN EEDED.Field2 = 1 AND ME.PayCycleCode = '4'                   
 THEN CAST(CAST(MC.SubscriberCost AS DECIMAL (10,2)) * 12 / 52 AS DECIMAL(12,2))                
 WHEN EEDED.Field2 = 2                  
 THEN CAST(MC.PayPeriodCost1 AS DECIMAL(12,2))                     
 WHEN EEDED.Field2 = 3                  
 THEN CAST(MC.PayPeriodCost2 AS DECIMAL(12,2))                  
 WHEN EEDED.Field2 = 4                  
 THEN '0.00'                  
 ELSE '0.00'              
END,                                
                                                                                                      
Field8 = CASE                  
 WHEN ERDED.Field2 = 5 AND ME.PayCycleCode IN ('533','534')                   
 THEN CAST(CAST(MC.EmployerCost AS DECIMAL (10,2)) * 12 / 26 AS DECIMAL(12,2))                  
 WHEN ERDED.Field2 = 5 AND ME.PayCycleCode = '4'                   
 THEN CAST(CAST(MC.EmployerCost AS DECIMAL (10,2)) * 12 / 52 AS DECIMAL(12,2))                  
 WHEN ERDED.Field2 = 6                   
 THEN '0.00'               
 ELSE '0.00'                 
END,                                
                                                                                                   
Field9 = CASE                  
 WHEN YRMAX.Field2 = 7                   
 THEN '0.00'                  
 WHEN YRMAX.Field2 = 8                   
 THEN CAST(MC.ChoiceAmt1 AS DECIMAL(12,2))                  
 WHEN YRMAX.Field2 = 9                   
 THEN CAST(MC.ChoiceAmt2 AS DECIMAL(12,2))                
 ELSE '0.00'                
END                         
        
FROM DataIOGenericBSWIFT DI                               
INNER JOIN DataIOMember ME ON ME.MemberID = DI.KeyField1 AND DI.mapJobID = ME.mapJobID                            
INNER JOIN DataIOMemberCoverage MC ON MC.MemberID = DI.KeyField1 AND DI.KeyField2 = MC.PlanID AND DI.mapJobID = MC.mapJobID AND MC.mapErrorCode IS NULL                    
LEFT JOIN mapJobDataConfig EEDED ON DI.Keyfield2 = EEDED.Field1 AND DI.mapJobID = EEDED.MapJobID AND EEDED.Field2 IN ('1','2','3','4')  AND EEDED.Field3 = @PlanYear AND  EEDED.mapJobDataConfigDetailID = @JobConfigIDBelcanGroupMapping                     
LEFT JOIN mapJobDataConfig ERDED ON DI.Keyfield2 = ERDED.Field1 AND DI.mapJobID = ERDED.MapJobID AND ERDED.Field2 IN ('5','6')  AND ERDED.Field3 = @PlanYear AND  ERDED.mapJobDataConfigDetailID = @JobConfigIDBelcanGroupMapping               
LEFT JOIN mapJobDataConfig YRMAX ON DI.Keyfield2 = YRMAX.Field1 AND DI.mapJobID = YRMAX.MapJobID AND YRMAX.Field2 IN ('7','8','9') AND YRMAX.Field3 = @PlanYear AND  YRMAX.mapJobDataConfigDetailID = @JobConfigIDBelcanGroupMapping               
                 
WHERE DI.mapJobID = @intJobID AND DI.mapRecordType IN ('Standard','HSA')          
        
EXEC sp_dp_LogDataProcessorState @intJobID,@intJobRunLogID,0,@varStoredProc,@varLogMsg                                                                                  
                  
-- END QC #204650                
        
/*        
        
Update DI                                                    
                                                                                      
SET                                                     
Field6 = CASE                  
 WHEN EEDED.GroupID = 1 AND ME.PayCycleCode IN ('533','534')                   
 THEN CAST(CAST(MC.SubscriberCost AS DECIMAL (10,2)) * 12 / 26 AS DECIMAL(12,2))                   
 WHEN EEDED.GroupID = 1 AND ME.PayCycleCode = '4'                   
 THEN CAST(CAST(MC.SubscriberCost AS DECIMAL (10,2)) * 12 / 52 AS DECIMAL(12,2))                  
 WHEN EEDED.GroupID = 2                  
 THEN CAST(MC.PayPeriodCost1 AS DECIMAL(12,2))                     
 WHEN EEDED.GroupID = 3                  
 THEN CAST(MC.PayPeriodCost2 AS DECIMAL(12,2))                  
 WHEN EEDED.GroupID = 4                  
 THEN '0.00'                  
 ELSE '0.00'              
END,                                
                                                                                                      
Field8 = CASE                  
 WHEN ERDED.GroupID = 5 AND ME.PayCycleCode IN ('533','534')                   
 THEN CAST(CAST(MC.EmployerCost AS DECIMAL (10,2)) * 12 / 26 AS DECIMAL(12,2))                  
 WHEN ERDED.GroupID = 5 AND ME.PayCycleCode = '4'                   
 THEN CAST(CAST(MC.EmployerCost AS DECIMAL (10,2)) * 12 / 52 AS DECIMAL(12,2))                  
 WHEN ERDED.GroupID = 6                   
 THEN '0.00'               
 ELSE '0.00'                 
END,                                
                                                                                                   
Field9 = CASE                  
 WHEN YRMAX.GroupID = 7               
 THEN '0.00'                  
 WHEN YRMAX.GroupID = 8                   
 THEN CAST(MC.ChoiceAmt1 AS DECIMAL(12,2))                  
 WHEN YRMAX.GroupID = 9                   
 THEN CAST(MC.ChoiceAmt2 AS DECIMAL(12,2))                
 ELSE '0.00'                
END          
FROM DataIOGenericBSWIFT DI                               
INNER JOIN DataIOMember ME ON ME.MemberID = DI.KeyField1 AND DI.mapJobID = ME.mapJobID                            
INNER JOIN DataIOMemberCoverage MC ON MC.MemberID = DI.KeyField1 AND DI.KeyField2 = MC.PlanID AND DI.mapJobID = MC.mapJobID AND MC.mapErrorCode IS NULL                    
LEFT JOIN CARBelcanGroupMapping EEDED ON DI.Keyfield2 = EEDED.PlanID AND DI.mapJobID = EEDED.MapJobID AND EEDED.GroupID IN ('1','2','3','4')  AND EEDED.Year = @PlanYear                       
LEFT JOIN CARBelcanGroupMapping ERDED ON DI.Keyfield2 = ERDED.PlanID AND DI.mapJobID = ERDED.MapJobID AND ERDED.GroupID IN ('5','6')  AND ERDED.Year = @PlanYear               
LEFT JOIN CARBelcanGroupMapping YRMAX ON DI.Keyfield2 = YRMAX.PlanID AND DI.mapJobID = YRMAX.MapJobID AND YRMAX.GroupID IN ('7','8','9') AND YRMAX.Year = @PlanYear               
                  
WHERE DI.mapJobID = @intJobID AND DI.mapRecordType IN ('Standard','HSA')                                          
   */         
        
        
/**********************************      
********* BEGIN QC206847       
********* Ray Shannon 12/01/2016      
********* Update Deduction Amount and Year Max for 2017 PlanIDs (206691,206692,206693)      
**********************************/      
Update DI                                         
SET                                                
 DI.Field6 = MC.PayPeriodCost1,      
 DI.Field9 = MC.ChoiceAmt1                   
      
FROM DataIOGenericBSWIFT DI                               
INNER JOIN DataIOMember ME ON ME.MemberID = DI.KeyField1 AND DI.mapJobID = ME.mapJobID                            
INNER JOIN DataIOMemberCoverage MC ON MC.MemberID = DI.KeyField1 AND DI.KeyField2 = MC.PlanID AND DI.mapJobID = MC.mapJobID AND MC.mapErrorCode IS NULL                    
inner join #FSAHealthcarePlanIDs on DI.KeyField2 = #FSAHealthcarePlanIDs.PlanID
      
WHERE DI.mapJobID = @intJobID AND DI.mapRecordType IN ('Standard','HSA')           
AND ISNull(DI.Field6,'0.00') = '0.00' AND ISNull(DI.Field9,'0.00') = '0.00'      
--AND DI.KeyField2 in (206691,206693)      
      
Update DI                                         
SET                                                  
 DI.Field6 = MC.PayPeriodCost2,      
 DI.Field9 = MC.ChoiceAmt2                   
      
FROM DataIOGenericBSWIFT DI                               
INNER JOIN DataIOMember ME ON ME.MemberID = DI.KeyField1 AND DI.mapJobID = ME.mapJobID                            
INNER JOIN DataIOMemberCoverage MC ON MC.MemberID = DI.KeyField1 AND DI.KeyField2 = MC.PlanID AND DI.mapJobID = MC.mapJobID AND MC.mapErrorCode IS NULL                    
inner join #FSADependentCarePlanID on DI.KeyField2 = #FSADependentCarePlanID.PlanID      

WHERE DI.mapJobID = @intJobID AND DI.mapRecordType IN ('Standard','HSA')          
AND ISNull(DI.Field6,'0.00') = '0.00' AND ISNull(DI.Field9,'0.00') = '0.00'      
--AND DI.KeyField2 in (206692)      
      
/* END QC206847 */      
        
        
END TRY                                                                                                                               
                                                                                                                         
BEGIN CATCH                                                                                                                                          
 --Get the SP Name from the SysObjects Table                                                                                                                 
   SELECT @varSPName = Name FROM SysObjects WHERE ID = @@PROCID                                                                                                                                        
                  
   -- Store the Error Message in the var                                                                                                                                        
   SELECT @varMessage = 'Error Number is:' + + Cast(ERROR_NUMBER()  as varchar) + ';Error Message is: ' + ERROR_MESSAGE() + ';Error At Line:' + Cast(ERROR_LINE()  as varchar)                  
                  
   --This will Raise the Error with the SP Name :: Error Message Set Above                 
   SET @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')                                                                                
                  
   /*************************************************************************                                                                  
    Log Error and Conclude Job Logging to mapDataProcessorMonitor                                                                                                                                        
   *************************************************************************/                                                                                             
   EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, 'Error', @varMessage, 0 ,0                                                                                                                                        
                  
                  
   RAISERROR(@varMessage, 16, 1)                                                                             
                  
   END CATCH;      





go
dba.stagetodbo
go
