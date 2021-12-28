CREATE PROCEDURE [stage].[sp_CustomTrackChange_Belcan_P01_Payroll_2017]                                                                                                                        
      (                                                                                                                        
       @intClientID    as int,                                                                                                                        
       @intJobID      as int,                                                                                                                        
       @intJobRunLogID  as int,                                                                                                                        
       @intTestMode    as int,                                                                                                                        
       @intAuditMode    as int,                                                                                                                        
       @intTrackChanges as int                                                                                                                        
      )                                                                                                                        
                                                                                                                        
                                                                                                                        
AS                                                                                                                      
                                                                                                                    
                                                                                                                   
                                                                                                                        
/******************************************************************                                                                                                                        
Purpose : Error records which have a ChoiceAmt and SubscriberCost of 0                                                           
    Update term date on STOP (TC) records                                                         
                                                                                                                        
Returns : None                                                                                                                        
                                                                                                                        
Authors : Patrick Killalea 12/15/2014                                                                                                                       
                                                                                                                        
History:  Patrick Killalea 04/20/2015                                                
    Updated to error records who have a CoverageEndDate > 31 days in the future                                                 
    Update Field 3 for HSA where Tier changes to 1 or from 1 on MED                                           
                                        
          Richard W Collins   12/7/2015        QC #204721                                                                                                         
          Added logic to use Job Run Date for GETDATE()                                    
                                              
          INC0076814  1/7/2016                                    
          Fixed jr alias missing                   
          
    Larry Huse 2/3/16 - QC 205049                                    
   Add logic to assign KeyField3 to a unique value in the case that there was a TC mapActionCode.                                    
                                              
  Larry Huse 2/12/16 - QC 205080                                    
  Updated Converage End Date on TC records to be RunDate                                    
  Updated Coverage Start Date on C records to be RunDate + 1                                     
  Changed the Erroring of records where coverage begin date > run date + 31 days to covererage begin date > run date.                          
                              
  Ray Shannon 11/05/2016 QC 205344                            
  Updated for records where there is a new coverage record and a term record for the same benefit type plan                            
  Updated start date logic as requested by Client.                    
  EmployerCost and HSA duplicates logic added also                            
                           
                                                                                                          
Notes:                                                     
                                                                                                                        
*******************************************************************/                                                                                                                        
                                                                                                           
                                                                    
DECLARE @varStoredProc   varchar(200)                                                                                                             
DECLARE @varLogMsg    varchar(500)                                                                                                                        
Declare @vcRegValue   varchar(255)                                                                       
                                                                    
DECLARE @runDate DATETIME                                                                                                                        
DECLARE @varSPName  varchar(200)                                                                                                                        
DECLARE @varMessage  varchar(200)                                                                                                                        
DECLARE @iRowCount INT                                                                                                             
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
 SET @intTestMode   = 0                                                                            
 SET  @intAuditMode  = 0                                                 
 SET  @intTrackChanges = 1                                    
*/                                                                                  
                                                                 
                      
BEGIN TRY                                                                                                                  
SET @varStoredProc = object_name(@@procid)                                                                                               
      
/******************************************************************                                      
  QC #204721  Part #1                                    
  Set Run Date                                      
*******************************************************************/                                      
SET @varLogMsg = 'Set Run Date'                                      
                                  
EXEC sp_mapGetDBRegValue      @intClientID,                                      
                              @intJobID,                                      
                             'JobRunDate',                                      
      @vcRegValue OUTPUT                                      
                                      
IF (@vcRegValue IS NULL OR ISDATE(@vcRegValue) = 0)                                      
BEGIN                                      
 SET @runDate = GETDATE()                                     
END                                      
ELSE                                      
BEGIN                                      
 SET @runDate = CONVERT(datetime, @vcRegValue)                                      
END                                      
                                      
SELECT @varLogMsg = @varLogMsg + ' - ' + CONVERT(VARCHAR, @runDate, 120)                                      
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg                                      
                                    
/******************************************************************                                      
  END QC #204721 - PART #1                                    
*******************************************************************/                                      
                                   
IF (@intTrackChanges=1)                                                                                                                        
BEGIN                                        
                                    
/* LSH 2/12/16 - QC 205080 - For those employee records where there is a new coverage record and a term record for the same benefit type plan,                                    
then we need to set the coverage start date of the new record equal to Coverage Begin Date and the coverage end date of old record equal to Coverage Begin Date of new record - 1.                                    
*/                                    
                                    
--create table #EmployeeIDsWithNewAndTermsWithSameBenefitTypePlan                                    
--(                                    
-- EmployeeID   varchar(255) ,                                    
-- BenefitTypePlan  varchar(255),                              
                                     
--)       

/* lsh 5/4/18 - For those termination records that were added back, the Field4 (termination date)
was set to the assignment date through the standard track change process.

If there is a termination date in the coverage table, we need to update the Field4 to the termination
date.
*/

SET @varLogMsg = 'Update Term Date from coverage table if valid termination date'                                                                                                              


update DataIOGenTerm
set Field4 = convert(varchar,cov.TerminationDate,112)
from       DataIOGenericBSWIFT      DataIOGenTerm     
	inner join DataIOMemberCoverage cov
		on DataIOGenTerm.mapJobID = cov.mapJobID
			and DataIOGenTerm.KeyField1 = cov.MemberID
			and DataIOGenTerm.KeyField2 = cov.PlanID
			and DataIOGenTerm.field4 = convert(varchar,cov.AssignmentDate,112)
			and cov.TerminationDate != '99991231'  
where DataIOGenTerm.mapActionCode in ('T','TC')
and DataIOGenTerm.mapJobID = @intJobID   
                  
SET @iRowCount = @@ROWCOUNT                                                   
SET @varLogMsg = @varLogMsg + '(Rows Affected:' + CAST(@iRowCount AS VARCHAR) + ')'                                                                                                                        
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg                            
                                                    
      				  
				                    
--insert into #EmployeeIDsWithNewAndTermsWithSameBenefitTypePlan                                    
select distinct DataIOGenNew.KeyField1 as EmployeeID ,                                    
    DataIOGenNew.Field70 as BenefitTypePlan,                  
    DataIOGenNew.Field65 as NewTier,              
DataIOGenTerm.Field65 as OldTier,                              
    DataIOGenNew.Field50 as PlanID                               
                                  
INTO #EmployeeIDsWithNewAndTermsWithSameBenefitTypePlan                                  
FROM DataIOGenericBSWIFT DataIOGenNew                                                            
 inner join DataIOGenericBSWIFT DataIOGenTerm                                        
  on DataIOGenNew.KeyField1 = DataIOGenTerm.KeyField1                                    
   and DataIOGenNew.Field70 = DataIOGenTerm.Field70                                    
WHERE DataIOGenNew.mapActionCode in ('N','C')                                  
 AND DataIOGenNew.mapJobID = @intJobID                              
 and DataIOGenTerm.mapActionCode in ('T', 'TC')                                                              
 AND DataIOGenTerm.mapJobID = @intJobID                        
               
 UPDATE DataIOGen                                                                                                              
--SET Field3 =  CONVERT(VARCHAR(20),MC.SignatureDate,112) , field15 = '3'                                                      
SET Field3 =  CONVERT(VARCHAR(20),MC.AssignmentDate,112) , field15 = '3'         
FROM DataIOGenericBSWIFT DataIOGen                          
INNER JOIN #EmployeeIDsWithNewAndTermsWithSameBenefitTypePlan E                                     
 ON DataIOGen.Keyfield1 = E.EmployeeID                                  
  AND DataIOGen.Field70 = E.BenefitTypePlan                                  
  INNER Join DataIOMemberCoverage MC                      on MC.mapJobID = DataIOGen.mapJobID                                  
  and MC.SubscriberID = DataIOGen.KeyField1                              
  AND MC.PlanID = E.PlanID                                           
WHERE DataIOGen.mapActionCode in ('N','C')                                                              
 AND DataIOGen.mapJobID = @intJobID                        
 AND E.OldTier != E.NewTier                        
 AND MC.CoverageEndDate is Null                                      
                                    
UPDATE DataIOGen                        
SET Field3 =  CONVERT(VARCHAR(20),MC.CoverageBeginDate,112),                        
 Field4 = CONVERT(VARCHAR(20),DATEADD(DAY,-1,CAST(DataIOGenNew.Field3 as Date)),112),
 Field78 = '1'  , field15 = '4'                         
FROM DataIOGenericBSWIFT DataIOGen                                                            
INNER JOIN #EmployeeIDsWithNewAndTermsWithSameBenefitTypePlan E                                     
 ON DataIOGen.Keyfield1 = E.EmployeeID                                     
  AND DataIOGen.Field70 = E.BenefitTypePlan                                   
  INNER Join DataIOMemberCoverage MC                                  
  on MC.mapJobID = DataIOGen.mapJobID                                  
  and MC.SubscriberID = DataIOGen.KeyField1                              
  AND MC.PlanID = E.PlanID                        
  Inner Join DataIOGenericBSWIFT DataIOGenNew                        
  on DataIOGenNew.Keyfield1 = E.EmployeeID                                  
  AND DataIOGen.Field70 = E.BenefitTypePlan                                      
WHERE DataIOGen.mapActionCode in ('T', 'TC')                     
 AND DataIOGenNew.mapActionCode in ('C','N')                                                              
 AND DataIOGen.mapJobID = @intJobID                                
 AND E.OldTier != E.NewTier                                      
     
/* TASK0231133 - begin */
	 
UPDATE DataIOGenChange                        
SET Field4 = null
FROM DataIOGenericBSWIFT DataIOGenChange                                                            
  INNER Join DataIOMemberCoverage MC                                  
  on MC.mapJobID = DataIOGenChange.mapJobID                                  
  and MC.SubscriberID = DataIOGenChange.KeyField1                              
  AND MC.PlanID = DataIOGenChange.KeyField2                        
  Inner Join DataIOGenericBSWIFT DataIOGenTC                        
  on DataIOGenTC.Keyfield1 = DataIOGenChange.KeyField1                                  
  AND DataIOGenTC.Keyfield2 = DataIOGenChange.KeyField2                                 
	AND DataIOGenTC.mapActionCode = 'TC'                                                              
WHERE DataIOGenChange.mapActionCode = 'C'                     
 AND DataIOGenChange.mapJobID = @intJobID   
 and DataIOGenChange.KeyField2 = '219073'
	                                
UPDATE DataIOGenTC                        
SET Field4 = convert(varchar,dateadd(dd,-1,DataIOGenChange.Field3),112)
FROM DataIOGenericBSWIFT DataIOGenTC                                                            
  INNER Join DataIOMemberCoverage MC                                  
  on MC.mapJobID = DataIOGenTC.mapJobID                                  
  and MC.SubscriberID = DataIOGenTC.KeyField1                              
  AND MC.PlanID = DataIOGenTC.KeyField2                        
  Inner Join DataIOGenericBSWIFT DataIOGenChange                        
  on DataIOGenTC.Keyfield1 = DataIOGenChange.KeyField1                                  
  AND DataIOGenTC.Keyfield2 = DataIOGenChange.KeyField2                                 
	AND DataIOGenChange.mapActionCode = 'C'                                                              
WHERE DataIOGenTC.mapActionCode = 'TC'                     
 AND DataIOGenTC.mapJobID = @intJobID   
 and DataIOGenTC.KeyField2 = '219073'

/* TASK0231133 - end */

  --UPDATE DataIOGen                                                                                                              
  --SET Field3 =  CONVERT(VARCHAR(20),MC.SignatureDate,112)                               
  --FROM DataIOGenericBSWIFT DataIOGen 
  --INNER JOIN #EmployeeIDsWithNewAndTermsWithSameBenefitTypePlan E   
  -- ON DataIOGen.Keyfield1 = E.EmployeeID          
  --  AND DataIOGen.Field70 = E.BenefitTypePlan                                  
  --  INNER Join DataIOMemberCoverage MC                                  
  --  on MC.mapJobID = DataIOGen.mapJobID                                  
  --  and MC.SubscriberID = DataIOGen.KeyField1                              
 --  AND MC.PlanID = E.PlanID                                           
  --WHERE DataIOGen.mapActionCode in ('N','C')                                                              
  -- AND DataIOGen.mapJobID = @intJobID                                
  -- AND E.OldTier != E.NewTier               
                
  /*Added to solve the blank EndDate in the coverageTable 11/07 RS */                                     
                                      
  UPDATE DataIOGen                                                                                 
   SET Field4 = CASE WHEN DataIOGen.Field65 = DataIOGenNew.Field65 AND MC.CoverageEndDate is null THEN CONVERT(VARCHAR(20),DATEADD(DAY,-1,MC.AssignmentDate),112) ELSE CONVERT(VARCHAR(20),@runDate,112) END,
       Field14 = CASE WHEN DataIOGen.Field65 = DataIOGenNew.Field65 AND MC.CoverageEndDate is null THEN CONVERT(VARCHAR(20),DATEADD(DAY,-1,CAST(DataIOGenNew.Field3 as Date)),112) ELSE CONVERT(VARCHAR(20),@rundate,112) END,
		 Field78 = '2' , field15 = '5'                                    
 FROM DataIOGenericBSWIFT DataIOGen                                                        
  INNER JOIN DataIOGenericBSWIFT DataIOGenNew                                 
   ON DataIOGen.Keyfield1 = DataIOGenNew.Keyfield1                                 
  AND DataIOGen.Field65 = DataIOGenNew.Field65                               
    INNER Join DataIOMemberCoverage MC                              
    on MC.mapJobID = DataIOGen.mapJobID                              
    and MC.SubscriberID = DataIOGen.KeyField1                          
    AND MC.PlanID = DataIOGenNew.KeyField2                                 
  WHERE DataIOGen.mapActionCode in ('T', 'TC')               
  AND DataIOGenNew.Field65 = DataIOGen.Field65                                                    
  AND DataIOGen.mapJobID = @intJobID                            
  AND DataIOGen.Field4 is NULL                  
  --AND MC.PlanID = 84384                                                                                                                                 
                                                                  
/*****************************************************************            
// This code was commented out by unknown. I had a request to reinstate the logic as per            
// QC 206847 (11/28/2016)- Ray Shannon 11/29/2016            
*****************************************************************/                                  
      
--Error records which have a ChoiceAmt and SubscriberCost of 0                                                                                                  
      
SET @varLogMsg = 'Error records which have a ChoiceAmt and SubscriberCost of 0'                                                                                                              
                                                                                                            
UPDATE DataIOGen                                                
SET mapErrorCode = '49'                                                                
FROM DataIOGenericBSWIFT DataIOGen                                          
WHERE ISNULL(DataIOGen.Field62,'0.00') IN ('0','0.00') AND ISNULL(DataIOGen.Field63,'0.00') IN ('0','0.00')                                                              
 AND DataIOGen.Field50 IN ('84634','84636','84637','84638','84639','84632','84631','84642','84643','84641','84645','84646','84644','84384')           
 --AND DataIOGen.mapActionCode NOT IN ('T','TC')    --PK 1/5/2015   --Reversed 7/22/2015              
      
 AND DataIOGen.mapActionCode IS NOT NULL                       
 AND DataIOGen.mapJobID = @intJobID                              
               
SET @iRowCount = @@ROWCOUNT                                                   
SET @varLogMsg = @varLogMsg + '(Rows Affected:' + CAST(@iRowCount AS VARCHAR) + ')'                                                                                                                        
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg                            
                                                    
                                    
/******************************************************************/                                                 
                                                
                                                
--Update Field 3 and 4 for HSA where Tier changes to 1 or from 1 on MED                                
SET @varLogMsg = 'Update Field 3 and 4 for HSA where Tier changes to 1 or from 1 on MED'                                                    
                                                  
UPDATE HSA                                                                                                              
SET HSA.Field3 = MED.Field3,                                             
 HSA.Field4 = MED.Field4,                                            
 HSA.Field65 = 'TierChange' 
 , HSA.Field78 = '3' , HSA.field15 = '6'                                                      
                                                  
FROM DataIOGenericBSWIFT HSA                                                  
 INNER JOIN DataIOGenericBSWIFT MED ON HSA.KeyField1 = MED.KeyField1 AND MED.mapJobID = HSA.mapJobID AND MED.KeyField2 = '84383'                                                   
  AND MED.mapErrorCode IS NULL                                                   
 INNER JOIN ArchiveDataIOGenericBSWIFT ARC ON MED.KeyField1 = ARC.KeyField1 AND ARC.mapJobID = HSA.mapJobID                         
  AND ARC.KeyField2 = '84383' AND ARC.mapErrorCode IS NULL                              
                                              
                                              
WHERE HSA.mapActionCode IN ('C') AND HSA.mapRecordType = 'HSA' AND HSA.mapErrorCode IS NULL AND HSA.mapJobID = @intJobID                                                  
AND ((ARC.Field51 IN ('3','7','8') AND MED.Field51 = '1' AND MED.mapActionCode IN ('C'))                                      
 OR (MED.Field51 IN ('3','7','8') AND ARC.Field51 = '1' AND MED.mapActionCode IN ('C')))                                                       
                                                  
                                                  
UPDATE HSA                                                                                 
SET HSA.Field3 = MED.Field3,                                                  
 HSA.Field4 = MED.Field4 
 ,Field78 = '5' , field15 = '7'                                                 
                                                  
FROM DataIOGenericBSWIFT HSA                                                  
 INNER JOIN DataIOGenericBSWIFT MED ON HSA.KeyField1 = MED.KeyField1 AND MED.mapJobID = HSA.mapJobID AND MED.KeyField2 = '84383'                                                   
  AND MED.mapErrorCode IS NULL                                                   
 LEFT JOIN DataIOGenericBSWIFT TIER ON HSA.KeyField1 = TIER.KeyField1 AND TIER.mapJobID = HSA.mapJobID AND TIER.KeyField2 = '84384'                                                   
  AND MED.mapErrorCode IS NULL AND TIER.Field65 = 'TierChange'                                                  
 INNER JOIN ArchiveDataIOGenericBSWIFT ARC ON MED.KeyField1 = ARC.KeyField1 AND ARC.mapJobID = HSA.mapJobID                
  AND ARC.KeyField2 = '84383' AND ARC.mapErrorCode IS NULL                              
 INNER Join DataIOMemberCoverage MC                                  
  on MC.mapJobID = HSA.mapJobID               
  and MC.SubscriberID = HSA.KeyField1                                                   
                                                  
WHERE HSA.mapActionCode IN ('TC') AND HSA.mapRecordType = 'HSA'                                                 
AND HSA.mapErrorCode IS NULL AND HSA.mapJobID = @intJobID                                                  
AND MED.mapActionCode IN ('TC') AND TIER.mapRecordID IS NOT NULL                                                  
                                          
                                    
--/******************************************************************                                  
--  QC #204721 - PART #2 - replace all GETDATE() with @runDate                                    
--  END                                    
--*******************************************************************/                     
                                           
-- QC 205049 - Update the KeyField3 to include TC and the mapRecordID.                                    
                                    
UPDATE DataIOGen                                   
SET  DataIOGen.KeyField3 = 'TC' + convert(varchar(25),mapRecordID)                                                 
FROM DataIOGenericBSWIFT DataIOGen                                                           
WHERE DataIOGen.mapActionCode IN ('TC')                                    
AND DataIOGen.mapErrorCode IS NULL                                     
AND DataIOGen.mapJobID = @intJobID                          
                        
                        
                                           
                                          
/**********************************************************                                            
 ********** Update the effective Date and the once off                          
 ********** EmployerCost on HSA records                                            
***********************************************************/                         
                        
SET @varLogMsg = 'Update the effective Date and the once off EmployerCost'                         
                        
UPDATE BSF                                                                         
                                            
SET  BSF.Field3 = CONVERT(VARCHAR(8),CAST(BSF.Field100 AS DATETIME),112),                                    
     BSF.Field8 = CAST(BSF.Field101 AS Decimal(10,2))                              
   --BSF.MapActionCode = 'C'                                            
                                  
FROM DataIOGenericBSwift BSF                                            
 inner join DataIOGenericBSwift BST                                            
 on BST.mapJobID = BSF.mapJobID                                            
 AND BSF.KeyField1 = BST.KeyField1                                            
 AND BSF.KeyField2 = BST.KeyField2                        
 AND BSF.KeyField3 = BST.KeyField3                                                             
                                            
WHERE BSF.mapJobID = @intJobID                                    
 AND BSF.mapActionCode in ('TC','N')                                  
 and ISNULL(BST.Field1,'') = ISNULL(BSF.Field1,'')                              
 AND ISNULL(BST.Field2,'') = ISNULL(BSF.Field2,'')                        
 AND ISNULL(BST.Field4,'') = ISNULL(BSF.Field4,'')                                    
 AND ISNULL(BST.Field5,'') = ISNULL(BSF.Field5,'')                                    
 AND ISNULL(BST.Field6,'') = ISNULL(BSF.Field6,'')          
 AND ISNULL(BST.Field7,'') = ISNULL(BSF.Field7,'')                                    
 AND ISNULL(BST.Field8,'') = ISNULL(BSF.Field8,'')      
 AND ISNULL(BST.Field9,'') = ISNULL(BSF.Field9,'')                                    
 and BSF.mapErrorCode is null                               
 AND BSF.mapRecordType = 'HSA'                          
 AND BSF.Field3 != CONVERT(VARCHAR(8),CAST(BSF.Field100 AS DATETIME),112)     -- added                          
 AND BSF.Field101 is not null                        
                      
SET @iRowCount = @@ROWCOUNT                                                                                                                                                
SET @varLogMsg = @varLogMsg + '(Rows Affected:' + CAST(@iRowCount AS VARCHAR) + ')'                                                                                              
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg                       
                        
                         
SET @varLogMsg = 'Error out non termed HSA duplicate record'                         
            
------------------------------------------------------------            
                         
UPDATE BST                   
                                                       
SET BST.MapErrorCode = '90'                                            
                                  
FROM DataIOGenericBSwift BST                                            
 inner join DataIOGenericBSwift BSF                              
 on BST.mapJobID = BSF.mapJobID                                            
 AND BSF.KeyField1 = BST.KeyField1                                            
 AND BSF.KeyField2 = BST.KeyField2                         
 AND BSF.KeyField3 != BST.KeyField3                                                              
                                            
WHERE BST.mapJobID = @intJobID                                    
 AND BST.mapActionCode in ('C')                                    
 and ISNULL(BST.Field1,'') = ISNULL(BSF.Field1,'')                              
 AND ISNULL(BST.Field2,'') = ISNULL(BSF.Field2,'')                        
 AND ISNULL(BST.Field4,'') = ISNULL(BSF.Field4,'')                                    
 AND ISNULL(BST.Field5,'') = ISNULL(BSF.Field5,'')                          
 AND ISNULL(BST.Field6,'') = ISNULL(BSF.Field6,'')                                    
 AND ISNULL(BST.Field7,'') = ISNULL(BSF.Field7,'')                                                
 AND ISNULL(BST.Field9,'') = ISNULL(BSF.Field9,'')                                    
 and BST.mapErrorCode is null                                    
 AND BST.mapRecordType = 'HSA'                         
 AND BST.KeyField3 = 'HSA'                                  
                        
                        
SET @iRowCount = @@ROWCOUNT                                                                                                                                                
SET @varLogMsg = @varLogMsg + '(Rows Affected:' + CAST(@iRowCount AS VARCHAR) + ')'                                                                                              
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg                        
                        
/******************************************************************                                                                   
  Update Fields 3,4 for new and termed plan coverages on the same file   Special Logic Mapping - ISD  02.17.2017                                               
*******************************************************************/                                                        
    
SET @varLogMsg = 'Update Fields 3,4 for new and termed plan coverages on the same file'       
    
Select distinct mapJobID,mapActionCode,KeyField1, KeyField2,Field2    
into #DataIOGenC                                                                       
FROM DataIOGenericBSWIFT D    
INNER JOIN #EmployeeIDsWithNewAndTermsWithSameBenefitTypePlan E         
ON D.Keyfield1 = E.EmployeeID   
  AND D.Field70 = E.BenefitTypePlan    
Where D.mapActionCode in ('C')    
AND D.mapErrorCode is null        
    
    
Select distinct mapJobID,mapActionCode,KeyField1, KeyField2,Field2,Field70    
into #DataIOGenTC                        
FROM DataIOGenericBSWIFT D    
INNER JOIN #EmployeeIDsWithNewAndTermsWithSameBenefitTypePlan E                                   
 ON D.Keyfield1 = E.EmployeeID                                
  AND D.Field70 = E.BenefitTypePlan    
Where D.mapActionCode in ('TC')    
AND D.mapErrorCode is null        
    
select C.mapJobID, C.mapActionCode as ac1, TC.mapActionCode as ac2, c.KeyField1, C.KeyField2,C.Field2, MC.AssignmentDate    
into #combined     
from #DataIOGenC C    
inner join #DataIOGenTC TC    
on C.KeyField1 = TC.KeyField1    
and C.KeyField2 = TC.KeyField2    
and C.Field2 = TC.Field2    
  inner join DataIOMemberCoverage MC    
on MC.SubscriberID = TC.KeyField1    
and MC.PlanID = TC.KeyField2    
           
 UPDATE DataIOGen                                                                                                            
 SET Field3 =  CONVERT(VARCHAR(20),DC.AssignmentDate,112), field15 = '1'                                                
 FROM DataIOGenericBSWIFT DataIOGen                        
 INNER Join #EmployeeIDsWithNewAndTermsWithSameBenefitTypePlan E                                   
  ON DataIOGen.Keyfield1 = E.EmployeeID                                
  AND DataIOGen.Field70 = E.BenefitTypePlan    
 INNER Join #combined DC    
  on DC.mapJobID = DataIOGen.mapJobID                                
  AND DC.KeyField1 = DataIOGen.KeyField1      
  AND DC.KeyField2 = DataIOGen.KeyField2      
  AND DC.Field2 = DataIOGen.Field2      
  AND DC.ac1 = DataIOGen.mapActionCode    
     INNER Join DataIOMemberCoverage MC                          
  on MC.mapJobID = DataIOGen.mapJobID                                
  AND MC.SubscriberID = DataIOGen.KeyField1                            
  AND MC.PlanID = E.PlanID    
    
                                  
WHERE DataIOGen.mapJobID = @intJobID                      
 AND E.OldTier = E.NewTier                      
 AND MC.CoverageEndDate is Null    
 AND DataIOGen.mapErrorCode is null                                    
    
 UPDATE DataIOGen                                                                                                            
 SET Field4 = CONVERT(VARCHAR(20),DateADD(Day,-1,DC.AssignmentDate),112) , field15 = '2'  
                                                
 FROM DataIOGenericBSWIFT DataIOGen                        
 INNER Join #EmployeeIDsWithNewAndTermsWithSameBenefitTypePlan E                                   
  ON DataIOGen.Keyfield1 = E.EmployeeID                                
  AND DataIOGen.Field70 = E.BenefitTypePlan    
 INNER Join #combined DC    
  on DC.mapJobID = DataIOGen.mapJobID                                
  AND DC.KeyField1 = DataIOGen.KeyField1      
  AND DC.KeyField2 = DataIOGen.KeyField2      
  AND DC.Field2 = DataIOGen.Field2      
  AND DC.ac2 = DataIOGen.mapActionCode    
     INNER Join DataIOMemberCoverage MC                          
  on MC.mapJobID = DataIOGen.mapJobID                                
  AND MC.SubscriberID = DataIOGen.KeyField1                            
  AND MC.PlanID = E.PlanID    
    
                                  
WHERE DataIOGen.mapJobID = @intJobID                      
 AND E.OldTier = E.NewTier                      
 AND MC.CoverageEndDate is Null    
 AND DataIOGen.mapErrorCode is null 
 
 
/*******************************************
*** Add on code for missing update to
*** records with both term and new plans
*******************************************/ 

UPDATE OLD                                                                                                           
 SET OLD.Field4 = CONVERT(VARCHAR(20),DATEADD(day,-1,new.field3),112), field15 = '8'
	from DataIOGenericBSWIFT NEW
	inner join DataIOGenericBSWIFT OLD
		on new.mapJobID = old.mapJobID
		and New.Keyfield1 = old.keyfield1
		and New.keyfield2 = old.keyfield2
		and new.field1 = old.field1
	where new.field4 is null
		and old.field4 is not null
		and CAST(old.field4 as date) != DATEADD(day,-1,cast(new.field3 as date))
		and new.mapJobID = @intJobID

      
    
SET @iRowCount = @@ROWCOUNT                                                                                   
SET @varLogMsg = @varLogMsg + '(Rows Affected:' + CAST(@iRowCount AS VARCHAR) + ')'                    
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg    
 

         
/******************************************************************                                                                   
  Update mapActionCode for rehires with new coverage elections                                           
*******************************************************************/                                                        
    
		--SET @varLogMsg = 'Update mapActionCode for rehires with new coverage elections'    
 
		--Update G
		--Set mapActionCode = 'N'
		-- From DataIOGenericBSwift G
		-- inner join ArchiveDataIOGenericBSwiftHistory H
		-- on G.mapJobID = H.mapJobID
		-- and G.KeyField1 = H.KeyField1
		-- and G.KeyField2 = H.KeyField2
		-- and G.Field1 = H.Field1
		-- Where G.mapJobID = @intJobID

		-- and G.mapActionCode is null
		-- and H.mapActionCode = 'T'
		-- and G.field4 is null
		-- and H.field4 is not null 
 
		--SET @iRowCount = @@ROWCOUNT                                                   
		--SET @varLogMsg = @varLogMsg + '(Rows Affected:' + CAST(@iRowCount AS VARCHAR) + ')'                                                                                                                        
		--EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg    

    
/*    
----------------------------------------------------------------------------------------------------------    
----------------------------------------------------------------------------------------------------------    
----------------------------------------------------------------------------------------------------------    
*/                        
--/* Larry Huse 205080 - Replaced Coverage End Date > 31 days from Run date with Coverage Begin Date > Run Date + 1. */                                    
                                                    
----Error records which have a CoverageEndDate > 31 days into the future                                                                                                 
--SET @varLogMsg = 'Error records which have a CoverageBeginDate > Run Date + 1'                                                                      
----SET @varLogMsg = 'Error records which have a CoverageEndDate > 31 days into the future'                                                                                                              
                                    
                                               
--UPDATE DataIOGenericBSWIFT                                                       
--SET mapErrorCode = '18'                                                      
--WHERE ISNULL(CAST (Field3 AS DATE),@runDate) > dateadd(dd,1,@runDate)                                    
----WHERE ISNULL(CAST (Field4 AS DATE),@runDate) > DATEADD(DAY,31,@runDate)                                                      
-- --AND KeyField2 NOT IN ('142700','142699', '172368', '172372')                                     
-- AND mapActionCode IS NOT NULL                                                               
-- AND mapJobID = @intJobID                   
                                                            
--SET @iRowCount = @@ROWCOUNT                                                                                                                        
--SET @varLogMsg = @varLogMsg + '(Rows Affected:' + CAST(@iRowCount AS VARCHAR) + ')'                                                                                                                        
--EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg                         
                                                                       
END                                                
                                    
                            
-- QC 204721 Part #3 - set JobRunDate = NULL when running in testmode = 0                      
IF(@intTestMode = 0)                                    
BEGIN                                    
                                    
 update jr                              
 set [Value] = NULL                                    
 --INC0076814                                    
 --from mapJobsRegistry                                    
 from mapJobsRegistry jr                                    
 where mapJobsID = @intJobID                                    
 and KeyValue = 'JobRunDate'                                    
                              
 END                                   
                                                                         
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
 EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, 'Error', @varMessage, 0 ,0                                                            
   
 RAISERROR(@varMessage, 16, 1)                                                                                                       
                                                                                 
 END CATCH; 
 
GO
Exec Dba.StageToDbo
GO