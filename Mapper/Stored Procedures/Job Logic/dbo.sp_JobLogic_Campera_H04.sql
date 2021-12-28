CREATE PROCEDURE [stage].[sp_JobLogic_Campera_H04]                                            
 (                                              
       @intClientID    as int,                                                                                                                                                         
       @intJobsID      as int,                                                                                                                                                      
       @intSystemID  as int,                                                                                                                                                      
       @intJobRunLogID  as int,                                                                                                                                                      
       @intTestMode    as int,                                                                                                                                                
       @intAuditMode    as int,                                                                                                                                                        
       @intTrackChanges as int                                            
 )                                              
                                           
AS                                            
            --EXEC DBA.STAGETODBO                                
/******************************************************************                                            
Purpose : This proc will update Demographic dates for Campera                                         
                                            
Inputs  : ClientID                      
   JobID                      
   LoadLogID                      
   TestMode                      
   AuditMode                      
   TrackChanges                      
                                              
Returns :   None                                            
                                            
Authors : Patrick Killalea 11/12/2012                                           
                                            
History :                       
                      
Notes :                                            
                                            
*******************************************************************/                                            
                                            
DECLARE @intError  int                                            
DECLARE @varMessage  varchar(255)                                            
DECLARE @varSPName  varchar(50)                                            
                                            
DECLARE @varStoredProc varchar(200)                                            
DECLARE @varLogMsg  varchar(200)                                            
                                            
                                            
SET NOCOUNT ON                                            
                                            
SET @varStoredProc = 'sp_JobLogic_Campera_H04'                                            
              
            
            
/*************************************************************************                      
 DemographicFields update                      
*************************************************************************/                      
SET @varLogMsg = 'Update DemographicFields'                      
                      
UPDATE bi                      
SET  DemographicField1 = CONVERT(VARCHAR(20),pc.PaidThroughDate,101)                        
FROM DataIOImportCamperaV2 bi                      
INNER JOIN PersonsCampus p                      
 ON bi.mapJobID  = p.mapJobsID                      
 AND bi.MemberID   = REPLACE(REPLACE(p.SSN,'-',''),',',' ')                      
INNER JOIN PersonCoverageCampus pc                    
 ON pc.mapJobsID  = p.mapJobsID                      
 AND pc.PersonsID  = p.PersonsID     
 AND pc.ProductsID  = 1245                 
WHERE bi.mapJobID  = @intJobsID                      
                      
UPDATE bi                
SET  DemographicField2 = CONVERT(VARCHAR(20),PC.PaidThroughDate,101)                        
FROM DataIOImportCamperaV2 bi                    
INNER JOIN PersonsCampus p                      
 ON bi.mapJobID  = p.mapJobsID                      
 AND bi.MemberID   = REPLACE(REPLACE(p.SSN,'-',''),',',' ')                      
INNER JOIN PersonCoverageCampus pc                      
 ON pc.mapJobsID  = p.mapJobsID                      
 AND pc.PersonsID  = p.PersonsID                      
 AND pc.ProductsID = 1250                      
WHERE bi.mapJobID  = @intJobsID                      
                      
UPDATE bi                      
SET  DemographicField3 = CONVERT(VARCHAR(20),PC.PaidThroughDate,101)                      
FROM DataIOImportCamperaV2 bi                      
INNER JOIN PersonsCampus p                      
 ON bi.mapJobID  = p.mapJobsID                      
 AND bi.MemberID   = REPLACE(REPLACE(p.SSN,'-',''),',',' ')                      
INNER JOIN PersonCoverageCampus pc                      
 ON pc.mapJobsID  = p.mapJobsID                      
 AND pc.PersonsID  = p.PersonsID                      
 AND pc.ProductsID  = 1251                      
WHERE bi.mapJobID  = @intJobsID                      
                      
                             
IF @@ERROR != 0                       
 BEGIN                      
  SET  @intError = 10                      
  GOTO  ERRORHANDLER                      
 END                      
                      
EXEC sp_dp_LogDataProcessorState @intJobsID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg                                             
                                            
                                            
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