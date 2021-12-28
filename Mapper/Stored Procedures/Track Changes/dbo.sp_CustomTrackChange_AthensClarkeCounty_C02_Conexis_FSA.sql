create procedure stage.sp_CustomTrackChange_AthensClarkeCounty_C02_Conexis_FSA  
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
Purpose : This proc will run job-specific post-trackchange logic  
  
Inputs  :   ClientID  
   JobID  
   LoadLogID  
   TestMode  
   AuditMode  
   TrackChanges  
    
Returns :   None  
  
Authors : Bobby Viall   05/27/2013  
  
History : P Killalea	06/11/2014
		  Updated PlanID 93369 to 122805 for QC#192989 
		  P Killalea	06/12/2015
		  Updated PlanID 122805 to 162986 for QC#203251 
		  Larry Huse 8/2/16
		  Updated PlanID 162986 to 179788 for QC #205687
		  Larry Huse 8/23/16
		  Updated PlanID to be retrieved from the job data config table instead of hard-coded.
  
Notes :  
  
*******************************************************************/  
  
DECLARE @intError    int  
DECLARE @varMessage    varchar(255)  
DECLARE @varSPName    varchar(50)  
  
DECLARE @varStoredProc   varchar(200)  
DECLARE @varLogMsg    varchar(200)  
DECLARE @vcRegValue varchar(255)  
declare @FSAPlanID varchar(255)

  
SET NOCOUNT ON  
  
SET @varStoredProc = OBJECT_NAME(@@PROCID)   


/******************************************************************                                                                  
  Set FSA Plan ID                                             
*******************************************************************
*/
                                
SET @varLogMsg = 'Set FSA Plan ID'                                                          
                                                        
EXEC sp_mapGetDBRegValue @intClientID,                                                         
       @intJobID,                                                         
       'DMR_AthensClarke_FSA_Plan_ID',                                                        
       @vcRegValue OUTPUT                                                        
          
select @FSAPlanID = @vcRegValue
		                                                       
SET @vcRegValue = NULL                                          
                                                        
EXEC sp_dp_LogDataProcessorState @intJobID, @intLogLoadID, 0, @varStoredProc, @varLogMsg    

  
-- Send Terms Once  
SET @varLogMsg = 'Error #99 - Send Terms Once'  
  
UPDATE DO  
SET  mapErrorCode   = '99'  
FROM DataIOGenericBSWIFT DO  
INNER JOIN ArchiveDataIOGenericBSWIFT ADO  
 ON  DO.mapJobID    = ADO.mapJobID  
 AND DO.KeyField1   = ADO.KeyField1    -- MemberID  
 AND DO.KeyField2   = ADO.KeyField2    -- PlanID  
 AND DO.mapActionCode  = ADO.mapActionCode  
 AND DO.mapActionCode  = 'T'  
WHERE DO.mapJobID    = @intJobID  
 AND DO.mapErrorCode   IS NULL  
  
IF @@ERROR != 0   
 BEGIN  
  SET  @intError = 10  
  GOTO  ERRORHANDLER  
 END  
  
EXEC sp_dp_LogDataProcessorState @intJobID, @intLogLoadID, 0, @varStoredProc, @varLogMsg  



-- Update mapErrorCode to exclude terminations before plan start date  
SET @varLogMsg = 'Update mapErrorCode to exclude terminations before plan start date '  
  
UPDATE do  
SET  do.mapErrorCode  = '95'  
FROM DataIOGenericBSWIFT do  
WHERE do.mapJobID   = @intJobID  
 AND do.mapErrorCode  IS NULL  
and (convert(datetime,isnull(do.Field47,'12/31/9999')) < convert(datetime,isnull(do.Field46,'12/31/9999'))
		or convert(datetime,isnull(do.Field55,'12/31/9999')) < convert(datetime,isnull(do.Field54,'12/31/9999'))
		or convert(datetime,isnull(do.Field63,'12/31/9999')) < convert(datetime,isnull(do.Field62,'12/31/9999'))
		or convert(datetime,isnull(do.Field71,'12/31/9999')) < convert(datetime,isnull(do.Field70,'12/31/9999'))
		or convert(datetime,isnull(do.Field79,'12/31/9999')) < convert(datetime,isnull(do.Field78,'12/31/9999')))



IF @@ERROR != 0   
 BEGIN  
  SET  @intError = 10  
  GOTO  ERRORHANDLER  
 END  
  
EXEC sp_dp_LogDataProcessorState @intJobID, @intLogLoadID, 0, @varStoredProc, @varLogMsg  


-- Update mapErrorCode to exclude terminations before plan start date  
SET @varLogMsg = 'Update mapErrorCode to exclude terminations before begin dates '  
  
UPDATE do  
SET  do.mapErrorCode  = '94'  
FROM DataIOGenericBSWIFT do  
WHERE do.mapJobID   = @intJobID  
 AND do.mapErrorCode  IS NULL  
 and (convert(datetime,isnull(do.Field47,'12/31/9999')) < convert(datetime,isnull(do.Field46,'12/31/9999'))
		or convert(datetime,isnull(do.Field55,'12/31/9999')) < convert(datetime,isnull(do.Field54,'12/31/9999'))
		or convert(datetime,isnull(do.Field63,'12/31/9999')) < convert(datetime,isnull(do.Field62,'12/31/9999'))
		or convert(datetime,isnull(do.Field71,'12/31/9999')) < convert(datetime,isnull(do.Field70,'12/31/9999'))
		or convert(datetime,isnull(do.Field79,'12/31/9999')) < convert(datetime,isnull(do.Field78,'12/31/9999'))
	)


IF @@ERROR != 0   
 BEGIN  
  SET  @intError = 10  
  GOTO  ERRORHANDLER  
 END  
  
EXEC sp_dp_LogDataProcessorState @intJobID, @intLogLoadID, 0, @varStoredProc, @varLogMsg  


-----------------------

-- Update mapErrorCode to exclude records where the plan name 1 is blank. 
SET @varLogMsg = 'Update mapErrorCode to exclude plan name 1 blank records for action code 69 records'  
  
UPDATE do  
SET  do.mapErrorCode  = '91'  
FROM DataIOGenericBSWIFT do  
WHERE do.mapJobID   = @intJobID  
 AND do.mapErrorCode  IS NULL  
 AND do.Field2   = '69'  
and do.Field44 is null


IF @@ERROR != 0   
 BEGIN  
  SET  @intError = 10  
  GOTO  ERRORHANDLER  
 END  
  
EXEC sp_dp_LogDataProcessorState @intJobID, @intLogLoadID, 0, @varStoredProc, @varLogMsg  


-----------------------

  
-- Update mapErrorCode to exclude non-add ActionCode 60s  
SET @varLogMsg = 'Update mapErrorCode to exclude non-add ActionCode 60s'  
  

UPDATE do  
SET  do.mapErrorCode  = '59'  
FROM DataIOGenericBSWIFT do  
WHERE do.mapJobID   = @intJobID  
 AND do.mapErrorCode  IS NULL  
 AND do.Field2   = '60'  

 AND DO.KeyField2 = @FSAPlanID -- QC #205687
-- AND DO.KeyField2 = '179788' -- QC #205687
 AND do.mapActionCode = 'C'  
  
IF @@ERROR != 0   
 BEGIN  
  SET  @intError = 10  
  GOTO  ERRORHANDLER  
 END  
  
EXEC sp_dp_LogDataProcessorState @intJobID, @intLogLoadID, 0, @varStoredProc, @varLogMsg  
  
  
-- Update mapErrorCode to exclude non-add ActionCode 60s  
SET @varLogMsg = 'Update mapErrorCode to exclude non-add ActionCode 60s'  
  
UPDATE do69  
SET  do69.mapErrorCode  = '59'  
FROM DataIOGenericBSWIFT do60  
INNER JOIN DataIOGenericBSWIFT do69  
 ON do60.mapJobID   = do69.mapJobID  
 AND do60.KeyField1   = do69.KeyField1  
WHERE do69.mapJobID   = @intJobID  
 AND do69.mapErrorCode  IS NULL  
 AND do69.Field2    = '69'  
 AND do60.Field2    = '60'  
 AND do60.mapErrorCode  = '59'  
  
IF @@ERROR != 0   
 BEGIN  
  SET  @intError = 10  
  GOTO  ERRORHANDLER  
 END  
  
EXEC sp_dp_LogDataProcessorState @intJobID, @intLogLoadID, 0, @varStoredProc, @varLogMsg  
  
  /* lsh 8/9/16 - Uncommented out the following section and updated it to include 66 an 67 action codes as well. */

-- Update mapErrorCode to exclude non-add ActionCode 60s  
SET @varLogMsg = 'Update mapErrorCode to exclude Action 69 records with no ActionCode 67 matching records'  
  
UPDATE do69  
SET  do69.mapErrorCode  = '58'  
FROM DataIOGenericBSWIFT do69  
LEFT JOIN DataIOGenericBSWIFT do60  
 ON do69.mapJobID   = do60.mapJobID  
 AND do69.KeyField1   = do60.KeyField1  
 AND do60.Field2 in ('60','66')
WHERE do69.mapJobID   = @intJobID  
 AND do69.mapErrorCode  IS NULL  
 AND do60.KeyField1   IS NULL  
 AND do69.Field2    = '69'  
  
  
-- Update mapActionCode to include ActionCode 69 records for matching ActionCode 67, 66, and 60 records  
SET @varLogMsg = 'Update mapActionCode to include ActionCode 69s for other ActionCodes'  
  
UPDATE do69  
SET  do69.mapActionCode = do67.mapActionCode  
FROM DataIOGenericBSWIFT do69  
INNER JOIN DataIOGenericBSWIFT do67  
 ON do69.mapJobID  = do67.mapJobID  
 AND do69.KeyField1  = do67.KeyField1  
 AND do69.Field2   = '69'  
 AND do67.Field2   IN ('67','66','60')  
 AND do69.mapErrorCode IS NULL  
 AND do67.mapErrorCode IS NULL  
WHERE do69.mapJobID  = @intJobID  
 AND do69.mapActionCode IS NULL  
 AND do67.mapActionCode IS NOT NULL  
   
IF @@ERROR != 0   
 BEGIN  
  SET  @intError = 10  
  GOTO  ERRORHANDLER  
 END  
  
EXEC sp_dp_LogDataProcessorState @intJobID, @intLogLoadID, 0, @varStoredProc, @varLogMsg  
  

SET @varLogMsg = 'Update mapActionCode for action code 69s with termination dates populated for the first time.'  
  
UPDATE DO  
SET  mapActionCode   = 'C'  
FROM DataIOGenericBSWIFT DO  
INNER JOIN ArchiveDataIOGenericBSWIFT ADO  
 ON  DO.mapJobID    = ADO.mapJobID  
 AND DO.KeyField1   = ADO.KeyField1    -- MemberID  
 AND DO.KeyField2   = ADO.KeyField2    -- PlanID  
 AND DO.mapActionCode is null
 and ADO.mapActionCode is null
 AND DO.Field2   = '69'  
 and (
	(DO.Field55 is not null and ADO.Field55 is null)
	or (DO.Field63 is not null and ADO.Field63 is null)
	or (DO.Field71 is not null and ADO.Field71 is null)
	or (DO.Field79 is not null and ADO.Field79 is null)
	)

WHERE DO.mapJobID    = @intJobID  
 AND DO.mapErrorCode   IS NULL  

   
IF @@ERROR != 0   
 BEGIN  
  SET  @intError = 10  
  GOTO  ERRORHANDLER  
 END  
  
EXEC sp_dp_LogDataProcessorState @intJobID, @intLogLoadID, 0, @varStoredProc, @varLogMsg  




RETURN  
  
  
  
ERRORHANDLER:  
 --Get the SP Name  
SELECT @varSPName = OBJECT_NAME(@@PROCID)


  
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
