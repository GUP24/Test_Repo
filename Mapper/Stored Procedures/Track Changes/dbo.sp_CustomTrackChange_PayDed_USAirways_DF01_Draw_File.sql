create procedure stage.sp_CustomTrackChange_PayDed_USAirways_DF01_Draw_File      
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
Purpose : This proc will map extracted data for PayDed       
      
Inputs  :   ClientID      
   JobID      
   LoadLogID      
   TestMode      
   AuditMode      
   TrackChanges      
        
Returns :   None      
      
Authors : Bobby Viall   04/08/2013      
      
History : Jay Buckley 02/21/2014 removed the addition of the leading zeroes    
    to Field4 as it was causing issues with all records showing as     
    changes following the standard track change      
      
Notes :      
      
*******************************************************************/      
      
DECLARE @intError    int      
DECLARE @varMessage    varchar(255)      
DECLARE @varSPName    varchar(50)      
      
DECLARE @varStoredProc   varchar(200)      
DECLARE @varLogMsg    varchar(200)      
      
      
SET NOCOUNT ON      
      
SET @varStoredProc = 'sp_CustomTrackChange_PayDed_USAirways_DF01_Draw_File'      
      
      
-- Send Terms Once      
/*      
SET @varLogMsg = 'Error #99 - Send Terms Once'      
      
UPDATE DO      
SET  mapErrorCode   = '99'      
FROM DataIOGenericPayDed DO      
INNER JOIN ArchiveDataIOGenericPayDed ADO      
 ON  DO.mapJobID    = ADO.mapJobID      
 AND DO.KeyField2   = ADO.KeyField2    -- InsuredSSN      
 AND DO.KeyField3   = ADO.KeyField3    -- EmployeeRecordIndicator      
 AND DO.mapDirectionFlag  = ADO.mapDirectionFlag      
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
*/      
      
-- Update PayrollRecordType to reflect mapActionCode      
SET @varLogMsg = 'Update Transaction Code to Reflect mapActionCode'      
      
UPDATE DataIOGenericPayDed        
SET  Field5   = CASE mapActionCode      
        WHEN 'N' THEN 'A'      
        WHEN 'T' THEN 'D'      
        WHEN 'C' THEN 'C'      
        ELSE 'N'      
       END      
WHERE mapJobID  = @intJobID        
 AND mapErrorCode IS NULL      
 AND mapRecordType = 'D'      
      
IF @@ERROR != 0       
 BEGIN      
  SET  @intError = 10      
  GOTO  ERRORHANDLER      
 END      
      
EXEC sp_dp_LogDataProcessorState @intJobID, @intLogLoadID, 0, @varStoredProc, @varLogMsg      
      
      
-- Update Field13 (EmployeeDrawAmount) to subtract termed SP amounts      
SET @varLogMsg = 'Update Field4 (Deduction Amount)'      
      
UPDATE EE      
SET  EE.Field4   = CAST(EE.Field4 AS int) - CAST(SP.Field4 AS int)      
FROM DataIOGenericPayDed EE      
INNER JOIN DataIOGenericPayDed SP      
 ON EE.mapJobID   = SP.mapJobID      
 AND EE.mapRecordType = SP.mapRecordType      
 AND EE.Field3   = SP.Field3      
 AND EE.KeyField3  = '1'      
 AND SP.KeyField3  = '2'      
 AND SP.mapActionCode = 'T'      
WHERE EE.mapJobID   = @intJobID      
 AND EE.mapRecordType = 'D'      
      
IF @@ERROR != 0       
 BEGIN      
  SET  @intError = 10      
  GOTO  ERRORHANDLER      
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
      
      
-- Update EmployeeDrawAmount to zero draw amount for terms      
SET @varLogMsg = 'Update Deduction Amount (Zero for Terms)'      
      
UPDATE DataIOGenericPayDed      
SET  Field4   = '0'      
WHERE mapJobID  = @intJobID      
 AND mapActionCode = 'T'      
 AND mapRecordType = 'D'      
      
IF @@ERROR != 0       
 BEGIN      
  SET  @intError = 10      
  GOTO  ERRORHANDLER      
 END      
      
EXEC sp_dp_LogDataProcessorState @intJobID, @intLogLoadID, 0, @varStoredProc, @varLogMsg      
      
      
-- Final Formatting and Trailer Processing      
/* this was moved to joblic to correct an issue with track chagnes jay 2/21/14    
SET @varLogMsg = 'Update Deduction Amount (Add leading zeros)'         
      
UPDATE DataIOGenericPayDed      
SET  Field4  = RIGHT(REPLICATE('0', 6) + Cast(Field4 AS varchar), 6)      
WHERE mapJobID = @intJobID      
      
IF @@ERROR != 0       
 BEGIN      
  SET @intError = 1      
  GOTO ERRORHANDLER      
 END      
      
EXEC sp_dp_LogDataProcessorState @intJobID, @intLogLoadID, 0, @varStoredProc, @varLogMsg  */    
      
      
-- Update Trailer record count      
SET @varLogMsg = 'Update Trailer record count'       
      
DECLARE @intTrRecordCnt  AS Int         
      
SELECT @intTrRecordCnt  = Count(*)      
FROM DataIOGenericPayDed      
WHERE mapJobID   = @intJobID      
 AND mapErrorCode  IS NULL        
 AND mapRecordType  = 'D'      
 AND KeyField3   = '1'      
      
UPDATE DataIOGenericPayDedTrailer      
SET  Field4    = RIGHT(REPLICATE('0', 7) + Cast(@intTrRecordCnt AS varchar), 7)      
WHERE mapJobID   = @intJobID      
 AND mapRecordType  = 'T'      
      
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
