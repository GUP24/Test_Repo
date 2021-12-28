CREATE PROCEDURE [stage].[sp_JobLogic_PayDed_USAirways_DF01_Draw_File]      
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
Purpose : This proc will map extracted data for PayDed       
      
Inputs  :   ClientID      
   JobID      
   LoadLogID      
   TestMode      
   AuditMode      
   TrackChanges      
        
Returns :   None      
      
Authors : Bobby Viall   04/08/2013      
      
History :       
      
Notes :      
      
*******************************************************************/      
      
DECLARE @intError    int      
DECLARE @varMessage    varchar(255)      
DECLARE @varSPName    varchar(50)      
      
DECLARE @varStoredProc   varchar(200)      
DECLARE @varLogMsg    varchar(200)      
      
      
SET NOCOUNT ON      
      
SET @varStoredProc = 'sp_JobLogic_PayDed_USAirways_DF01_Draw_File'      
      
      
-- Update Field13 (EmployeeDrawAmount) to combine EE & SP amounts      
SET @varLogMsg = 'Update Field13 (EmployeeDrawAmount)'      
      
UPDATE EE      
SET  EE.Field4   = CAST(EE.Field4 AS int) + CAST(SP.Field4 AS int)      
FROM DataIOGenericPayDed EE      
INNER JOIN DataIOGenericPayDed SP      
 ON EE.mapJobID   = SP.mapJobID      
 AND EE.mapRecordType = SP.mapRecordType      
 AND EE.Field2   = SP.Field2      
 AND EE.KeyField3  = '1'      
 AND SP.KeyField3  = '2'      
WHERE EE.mapJobID   = @intJobID      
 AND EE.mapRecordType = 'D'      
      
IF @@ERROR != 0       
 BEGIN      
  SET  @intError = 10      
  GOTO  ERRORHANDLER      
 END      
      
EXEC sp_dp_LogDataProcessorState @intJobID, @intLogLoadID, 0, @varStoredProc, @varLogMsg      
      
-- Update Deduction Amount (Add leading zeros)     
    
SET @varLogMsg = 'Update Deduction Amount (Add leading zeros)'         
      
UPDATE DataIOGenericPayDed      
SET  Field4  = RIGHT(REPLICATE('0', 6) + Cast(Field4 AS varchar), 6)      
WHERE mapJobID = @intJobID      
      
IF @@ERROR != 0       
 BEGIN      
  SET @intError = 1      
  GOTO ERRORHANDLER      
 END      
      
EXEC sp_dp_LogDataProcessorState @intJobID, @intLogLoadID, 0, @varStoredProc, @varLogMsg    
    
    
-- Update mapErrorCode to omit spouse records      
SET @varLogMsg = 'Update mapErrorCode to omit spouse records'      
      
UPDATE SP      
SET  SP.mapErrorCode  = '2'      
FROM DataIOGenericPayDed EE      
INNER JOIN DataIOGenericPayDed SP      
 ON EE.mapJobID   = SP.mapJobID      
 AND EE.mapRecordType = SP.mapRecordType      
 AND EE.Field2   = SP.Field2      
 AND EE.KeyField3  = '1'      
 AND SP.KeyField3  = '2'      
WHERE EE.mapJobID   = @intJobID      
 AND EE.mapRecordType = 'D'      
 AND SP.mapErrorCode  IS NULL      
      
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