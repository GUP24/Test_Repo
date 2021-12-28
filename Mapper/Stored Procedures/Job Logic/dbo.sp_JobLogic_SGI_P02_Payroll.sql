CREATE PROCEDURE [stage].[sp_JobLogic_SGI_P02_Payroll]                                                                                                                                  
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
                                           
                                 
                                                                                  
--EXEC DBA.STAGETODBO                                                   
                                                
                                                
/******************************************************************                                                                                      
Purpose : This Proc will run job-specific  Logic for Bswift SGI P02 Payroll  (Job 2577)                                                       
                                                                                               
Returns : None                                                                                      
                                                                                      
Authors : Sean Dwyer 13/Sept/2012                                                                                     
                                                                                      
History:  P Killalea 16/December/2013            
   Updating PlanID's QC#187265         
    P Killalea 28/August/2014      
   Adding PlanID's 133626,133624 QC#196048  
     
   P Killalea 30/December/2014  
   Updated PlanID's QC#199366    
                                                
	Larry Huse 12/18/15 - QC 204805
		Replaced car tables with mapJobConfig tables.
		Updated Plan id's.
                                                                                      
Notes:                                                                   
                                                                                    
                                                                                      
*******************************************************************/                                                
                                                
DECLARE @varStoredProc   varchar(200)                                                                                      
DECLARE @varLogMsg    varchar(500)                                        
DECLARE @vcRegValue    varchar(255)               
DECLARE @varSPName  varchar(200)                                                                                      
DECLARE @varMessage  varchar(200)            
DECLARE @iRowCount INT                                
declare @intJobDataConfigDetailID int 


/*                                                                                      
 DECLARE @intClientID  int                                                
 DECLARE @intJobID   int                                                              
 DECLARE @intJobRunLogID  int                                                                             
 DECLARE @intTestMode  int                                                                      
 DECLARE @intAuditMode  int                                                                           
 DECLARE @intTrackChanges int                                                                
                                 
 SET  @intClientID  = 7037                                                                                     
 SET  @intJobID    = 2535                                                                                      
 SET  @intJobRunLogID  = -1                                                                                      
 SET  @intTestMode   = 0                                                                             
 SET  @intAuditMode  = 0                                                                                      
 SET  @intTrackChanges = 1                                                                                      
*/                                                                                   
                                                
BEGIN TRY                                                                                      
SET @varStoredProc = 'sp_JobLogic_SGI_P02_Payroll'                                                
                                                                                    

/******************************************************************                                                                    
	Set Job Data Config Detail ID                                                                   
*******************************************************************/                                                                     
SET @varLogMsg = 'Job Data Config Detail ID'                                                            
                                                          
EXEC sp_mapGetDBRegValue @intClientID,                                                           
		@intJobID,                                                           
		'JobDataConfigDetailID',                           
		@vcRegValue OUTPUT                                                          
    
IF (@vcRegValue IS NULL OR isnumeric(@vcRegValue) = 0)                                                          
BEGIN                                                          
	SET @intJobDataConfigDetailID = 90                                                    
END                                                
ELSE                                                          
BEGIN                                                       
	SET @intJobDataConfigDetailID = CONVERT(int, @vcRegValue)                                              
END     
                                                                
						                                          
--Update Pay Period Cost                                               
SET @varLogMsg = 'Update Field6 with the pay period cost'                                               
                                         
UPDATE                                               
 DataIOGenericBSWIFT                                             
 SET                                             
   Field6 =                                               
  (                                               
   CASE                                             
 WHEN GBS.Field5 IN ('ERC')                                               
    THEN JDC.Field3
    WHEN MC.PlanID IN ('78633', '78634', '78635', '78644', '78637', '78672', '78675', '78803', '133626', '133624' )  --QC#196048                                             
    THEN CAST(ROUND((((MC.SubscriberCost) * 12)/26),2)AS DECIMAL(12,2))                                                
    WHEN MC.PlanID = '173792'        
    THEN CAST(MC.PayPeriodCost1 AS DECIMAL(12,2))                                              
    WHEN MC.PlanID = '173790'                                               
    THEN CAST(MC.PayPeriodCost2 AS DECIMAL(12,2))                                              
    WHEN MC.PlanID IN ('78681', '78682', '78683', '78684')                                               
    THEN MC.SubscriberCost                                                            
  END                                              
  )                                              
                                  
FROM DataIOGenericBSWIFT GBS                                           
INNER JOIN DataIOMemberCoverage MC                                            
ON MC.MemberID = GBS.KeyField1 AND GBS.KeyField3 = MC.PlanID AND MC.mapJobID = @intJobID                       
LEFT JOIN mapJobDataConfig JDC                    
ON MC.PlanID = JDC.Field1 AND MC.TierID = JDC.Field2                     
and JDC.mapJobID = @intJobID
and JDC.mapJobDataConfigDetailID = @intJobDataConfigDetailID
WHERE GBS.mapJobID = @intJobID AND MC.MapErrorCode IS NULL                                     
                                     
                                                                        
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg                                                      
          
--Add the Final Record Set                                             
SET @varLogMsg = 'Add the Final Record Set'            
                                    
INSERT INTO DataIOGenericBSWIFT                                
([mapDataChangeDate],                                 
 [mapJobID],                                 
 [mapJobRunLogID],                     
 [mapDirectionFlag],                                 
 [mapSystemID],                                 
 [mapClientID],                                 
 [mapRecordType],                                 
 [KeyField1],                             
 [KeyField2],                                 
 [KeyField3],                                 
 [Field1],                                 
 [Field2],                                 
 [Field3],                                 
 [Field4],                                 
 [Field5],                       
 [Field6],                                 
 [Field7],                                 
 [Field8],                                 
 [Field9]                                   
)                              
(SELECT DISTINCT                                 
 GETDATE(),                                 
 [mapJobID],                                 
 [mapJobRunLogID],                               
 [mapDirectionFlag],                                 
 [mapSystemID],                                 
 [mapClientID],                                 
 'Total',                                 
 [KeyField1],                                 
 [KeyField2],                                 
 [KeyField2],                                
 [Field1],                                 
 [Field2],                                 
 [Field3],                         
 [Field4],                                 
 [Field5],                              
 [Field6],                            
 [Field7],                                 
 [Field8],                                 
 [Field9]                                
                              
 FROM  DataIOGenericBSWIFT                                
 WHERE MAPJOBID = 2577 AND  KeyField2 NOT IN ('700') AND mapRecordType = 'Detail'                                        
)                             
                              
INSERT INTO DataIOGenericBSWIFT                                
([mapDataChangeDate],                                 
 [mapJobID],                                 
 [mapJobRunLogID],                                 
 [mapDirectionFlag],                                 
 [mapSystemID],                                 
 [mapClientID],                                 
 [mapRecordType],                                 
 [KeyField1],                                 
 [KeyField2],                                 
 [KeyField3],                                 
 [Field1],                                 
 [Field2],                                 
 [Field3],                                 
 [Field4],                                 
 [Field5],                                 
 [Field6],                                 
 [Field7],                                 
 [Field8],                                 
 [Field9]                                   
)                              
(SELECT DISTINCT                                 
 GETDATE(),                                 
 [mapJobID],                                 
 [mapJobRunLogID],                                 
 [mapDirectionFlag],                                 
 [mapSystemID],                                 
 [mapClientID],                                 
 'Total',                                 
 [KeyField1],                                 
 [KeyField2],                                 
 [KeyField2],                                
 [Field1],                                 
 [Field2],                                 
 [Field3],       
 [Field4],                                 
 [Field5],                              
 ROUND(SUM (((CAST([Field6] AS DECIMAL(12,2)) * 12)/26)), 2),                              
 [Field7],                                 
 [Field8],                             
 [Field9]                                
                              
 FROM  DataIOGenericBSWIFT                                
 WHERE MAPJOBID = 2577 AND  KeyField2 = '700'  AND mapRecordType = 'Detail'                                
 GROUP BY                                    
 [mapJobID],                                 
 [mapJobRunLogID],                                 
 [mapDirectionFlag],                                 
 [mapSystemID],                      
 [mapClientID],                                 
 [mapRecordType],                       
 [KeyField1],                                 
 [KeyField2],                                 
 [KeyField2],                                
 [Field1],                                 
 [Field2],                                 
 [Field3],                                 
 [Field4],                                 
 [Field5],                                   
 [Field7],                                 
 [Field8],                     
 [Field9]                                
)                              
                             
SET @iRowCount = @@ROWCOUNT                                                                        
SET @varLogMsg = @varLogMsg + '(Rows Affected:' + CAST(@iRowCount AS VARCHAR) + ')'                                                                        
                                                                        
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg                             
                                                                                                         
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
   EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, 'Error', @varMessage, 0 ,0                                          
                              
   RAISERROR(@varMessage, 16, 1)                                                                                      
                                                                             
 END CATCH;